//! Aurora port of Paradise MILLA's pressure-bias wind and implicit gas-flow equations.
//! Upstream: ParadiseSS13/Paradise, rust/src/milla/{simulate,constants}.rs (AGPL-3.0).
//! Faces are supplied by the map, including vertical links between reservation decks.
use crate::chemistry::{capacity, temperature, Chemistry};
use std::collections::{BTreeMap, BTreeSet, HashMap};

#[derive(Clone, Copy, Debug, Eq, PartialEq, Ord, PartialOrd, Hash)]
pub struct Position(pub u16, pub u16, pub u16);

// BYOND direction bits in opposite pairs.
const DIR: [u8; 6] = [1, 2, 4, 8, 16, 32];
const R_OVER_VOLUME: f64 = 8.31 / 2500.0;
const DIFFUSION: f64 = 0.2;
const MIN_WIND: f64 = 0.001;
// Each one-second update covers two of the 0.5-second playtest intervals.
const TRANSPORT_STEP_SCALE: f64 = 2.0;
// Two updates at 5% leave 0.95 squared of the initial wind error.
const WIND_RESPONSE: f64 = 0.0975;

#[derive(Clone)]
pub struct Cell {
    pub neighbors: [Option<Position>; 6],
    pub fixed: bool,
    // Positive coefficients identify heat-only ports through a solid deck.
    pub barriers: [f64; 6],
    pub gravity: bool,
    pub ignition: i8, // -1 suppressed, 0 ambient, 1 sparked or already burning
    // Moles of each registered gas followed by thermal energy (joules).
    pub amounts: Vec<f64>,
}

pub struct Change {
    pub before: Vec<f64>,
    pub ignition: i8,
    pub direction: u8,
    pub force: f64,
    pub fire: f64,
}

pub struct Frame {
    pub world: World,
    pub changes: Vec<(Position, Change)>,
    active_before: BTreeSet<Position>,
    winds_before: HashMap<(Position, Position), f64>,
}

impl Frame {
    pub fn solve(mut world: World) -> Self {
        let active_before = world.active.clone();
        let winds_before = world.winds.clone();
        let changes = world.step();
        Self {
            world,
            changes,
            active_before,
            winds_before,
        }
    }

    pub fn rollback(mut self) -> World {
        for (p, c) in self.changes {
            let cell = self.world.cells.get_mut(&p).unwrap();
            cell.amounts = c.before;
            cell.ignition = c.ignition;
        }
        self.world.active = self.active_before;
        self.world.winds = self.winds_before;
        self.world
    }
}

pub struct World {
    pub heats: Vec<f64>,
    pub chemistry: Option<Chemistry>,
    pub burn_fraction: f64,
    pub fuel_energy: f64,
    pub cells: HashMap<Position, Cell>,
    outdoor_air: HashMap<Position, Vec<f64>>,
    active: BTreeSet<Position>,
    winds: HashMap<(Position, Position), f64>,
}

impl World {
    pub fn new(heats: Vec<f64>) -> Self {
        Self {
            heats,
            chemistry: None,
            burn_fraction: 0.25,
            fuel_energy: 866000.0,
            cells: HashMap::new(),
            outdoor_air: HashMap::new(),
            active: BTreeSet::new(),
            winds: HashMap::new(),
        }
    }

    fn pressure(&self, cell: &Cell) -> f64 {
        cell.amounts[..self.heats.len()].iter().sum::<f64>()
            * temperature(&self.heats, &cell.amounts)
            * R_OVER_VOLUME
    }

    pub fn set_outdoor_air(&mut self, pos: Position, target: Option<Vec<f64>>) {
        if let Some(target) = target {
            self.outdoor_air.insert(pos, target);
            self.active.insert(pos);
        } else {
            self.outdoor_air.remove(&pos);
        }
    }

    pub fn remove(&mut self, pos: Position) {
        if let Some(old) = self.cells.remove(&pos) {
            for peer in old.neighbors.into_iter().flatten() {
                self.winds.remove(&(pos.min(peer), pos.max(peer)));
                self.active.insert(peer);
            }
        }
        self.active.remove(&pos);
        self.outdoor_air.remove(&pos);
    }

    pub fn set(&mut self, pos: Position, cell: Cell) {
        if let Some(old) = self.cells.get(&pos) {
            if old.neighbors == cell.neighbors
                && old.barriers == cell.barriers
                && old.gravity == cell.gravity
                && old.ignition == cell.ignition
                && old.fixed == cell.fixed
                && old.amounts == cell.amounts
            {
                return;
            }
            // Reservoirs do not have outgoing ports. A change to their boundary
            // condition must wake even a previously equilibrated neighbor.
            if old.fixed && old.amounts != cell.amounts {
                self.active.extend(
                    self.cells
                        .iter()
                        .filter_map(|(peer, c)| c.neighbors.contains(&Some(pos)).then_some(*peer)),
                );
            }
            for (before, after) in old.neighbors.iter().zip(&cell.neighbors) {
                if before != after || old.barriers != cell.barriers {
                    if let Some(peer) = before {
                        self.winds.remove(&(pos.min(*peer), pos.max(*peer)));
                        self.active.insert(*peer);
                    }
                }
            }
        }
        self.active.extend(cell.neighbors.iter().flatten().copied());
        self.active.insert(pos);
        self.cells.insert(pos, cell);
    }

    pub fn step(&mut self) -> Vec<(Position, Change)> {
        // Only inspect faces incident to disturbed cells. Fixed reservoirs never initiate flow.
        let mut faces = BTreeMap::new();
        let mut local_reactions = Vec::new();
        for p in std::mem::take(&mut self.active) {
            let Some(c) = self.cells.get(&p) else {
                continue;
            };
            if c.fixed {
                continue;
            }
            if c.ignition > 0
                || self.chemistry.as_ref().is_some_and(|r| {
                    c.ignition == 0
                        && temperature(&self.heats, &c.amounts) >= r.flashpoint
                        && r.fuels.iter().any(|&g| c.amounts[g] > 0.0)
                })
            {
                local_reactions.push(p);
            }
            if self
                .outdoor_air
                .get(&p)
                .is_some_and(|target| needs_replenishment(&self.heats, &c.amounts, target))
            {
                local_reactions.push(p);
            }
            for (d, peer) in c.neighbors.iter().enumerate() {
                let Some(q) = *peer else { continue };
                let Some(other) = self.cells.get(&q) else {
                    continue;
                };
                if !other.fixed && other.neighbors[d ^ 1] != Some(p) {
                    continue;
                }
                let (key, dir) = if p < q { ((p, q), d) } else { ((q, p), d ^ 1) };
                faces.entry(key).or_insert(dir);
            }
        }

        let mut nodes = Vec::new();
        let mut indices = HashMap::new();
        let mut transfers = Vec::new();
        let mut thermal_faces = Vec::new();
        let mut index = |pos| {
            *indices.entry(pos).or_insert_with(|| {
                nodes.push(pos);
                nodes.len() - 1
            })
        };
        for p in local_reactions {
            index(p);
        }
        for ((p, q), dir) in faces {
            let a = &self.cells[&p];
            let b = &self.cells[&q];
            let ta = temperature(&self.heats, &a.amounts);
            let tb = temperature(&self.heats, &b.amounts);
            let barrier = a.barriers[dir].max(b.barriers[dir ^ 1]);
            if barrier > 0.0 {
                self.winds.remove(&(p, q));
                if (ta - tb).abs() >= 0.05
                    && capacity(&self.heats, &a.amounts) > 0.0
                    && capacity(&self.heats, &b.amounts) > 0.0
                {
                    thermal_faces.push((index(p), index(q), barrier));
                    self.active.extend([p, q]);
                }
                continue;
            }
            let pa = self.pressure(a);
            let pb = self.pressure(b);
            let last = self.winds.get(&(p, q)).copied().unwrap_or_default();
            let bias = if pa + pb > 0.0 {
                (pa - pb) / (pa + pb)
            } else {
                0.0
            };
            let wind = last + WIND_RESPONSE * (8.0 * bias - last);
            if wind.abs() < MIN_WIND
                && (pa - pb).abs() < 0.002
                && (ta - tb).abs() < 0.02
                && a.amounts[..self.heats.len()]
                    .iter()
                    .zip(&b.amounts)
                    .all(|(a, b)| (a - b).abs() < 0.0001)
            {
                self.winds.remove(&(p, q));
                continue;
            }
            // Leave sub-micromole vacuum tails in place until a face wakes.
            if pa + pb < 1e-7
                && a.amounts[..self.heats.len()]
                    .iter()
                    .chain(&b.amounts[..self.heats.len()])
                    .all(|n| *n < 1e-6)
            {
                self.winds.remove(&(p, q));
                continue;
            }
            self.winds.insert((p, q), wind);
            self.active.extend([p, q]);
            let i = index(p);
            let j = index(q);
            let advect = 1.5_f64.powf(wind.abs()) - 1.0;
            let mut forward = DIFFUSION + if wind > 0.0 { advect } else { 0.0 };
            let mut reverse = DIFFUSION + if wind < 0.0 { advect } else { 0.0 };
            // The gameplay push uses the instantaneous flux, before scaling the gas moved per frame.
            let pressure_flux = forward * pa - reverse * pb;
            forward *= TRANSPORT_STEP_SCALE;
            reverse *= TRANSPORT_STEP_SCALE;
            if dir >= 4 && a.gravity && b.gravity && pa > 0.0 && pb > 0.0 {
                // Displace equal moles in both directions when warm gas lies below cold gas.
                // Use the logical port direction, since stacked reservations can share a BYOND z.
                let unstable = if dir == 4 { ta - tb } else { tb - ta };
                let na: f64 = a.amounts[..self.heats.len()].iter().sum();
                let nb: f64 = b.amounts[..self.heats.len()].iter().sum();
                let exchange = 0.8 * na.min(nb) * unstable.max(0.0) / (ta + tb);
                forward += exchange / na;
                reverse += exchange / nb;
            }
            thermal_faces.push((i, j, 0.4));
            transfers.push((i, j, dir, forward, reverse, pressure_flux));
        }
        let width = self.heats.len() + 1;
        let mut remaining = Vec::with_capacity(nodes.len() * width);
        let mut outgoing = vec![1.0; nodes.len()];
        let mut velocity = vec![[0.0; 3]; nodes.len()];
        for p in &nodes {
            remaining.extend_from_slice(&self.cells[p].amounts)
        }
        for &(i, j, dir, f, r, flux) in &transfers {
            outgoing[i] += f;
            outgoing[j] += r;
            // A fresh breach imparts a pressure impulse before the wind has
            // accelerated. The advective term continues to push as pressures settle.
            let pa = self.pressure(&self.cells[&nodes[i]]);
            let pb = self.pressure(&self.cells[&nodes[j]]);
            let gradient = pa - pb;
            let impulse = if gradient.abs() > flux.abs() {
                gradient
            } else {
                flux
            };
            let net = impulse * if dir % 2 == 0 { 1.0 } else { -1.0 };
            velocity[i][dir / 2] += net;
            velocity[j][dir / 2] += net;
        }

        // Solve (1 + out) * new = old + incoming * new by distributing the
        // undelivered part of each parcel. Keep the final residual on its tile.
        // Thus truncation cannot create/destroy gas or energy, even at a three-deck junction.
        let fixed: Vec<_> = nodes.iter().map(|p| self.cells[p].fixed).collect();
        for &(i, j, _, f, r, _) in &transfers {
            for (from, to, rate) in [(i, j, f), (j, i, r)] {
                if fixed[from] && !fixed[to] {
                    let source = &self.cells[&nodes[from]].amounts;
                    for k in 0..width {
                        remaining[to * width + k] += rate * source[k]
                    }
                }
            }
        }
        let mut result = vec![0.0; remaining.len()];
        let mut next = vec![0.0; remaining.len()];
        for _ in 0..100 {
            let mut max_remaining = 0.0_f64;
            for i in 0..nodes.len() {
                if fixed[i] {
                    continue;
                }
                for k in 0..width {
                    let n = i * width + k;
                    max_remaining = max_remaining.max(remaining[n].abs());
                    remaining[n] /= outgoing[i];
                    result[n] += remaining[n];
                }
            }
            next.fill(0.0);
            for &(i, j, _, f, r, _) in &transfers {
                if fixed[i] || fixed[j] {
                    continue;
                }
                for k in 0..width {
                    next[j * width + k] += remaining[i * width + k] * f;
                    next[i * width + k] += remaining[j * width + k] * r;
                }
            }
            std::mem::swap(&mut remaining, &mut next);
            if max_remaining < 0.000001 {
                break;
            }
        }
        // Finish gas transport first. Compute conduction from a common snapshot;
        // limiting each face to 1/6 of equilibration prevents overshoot at junctions.
        for (value, residual) in result.iter_mut().zip(&remaining) {
            *value += residual;
        }
        for (i, p) in nodes.iter().enumerate() {
            if fixed[i] {
                result[i * width..(i + 1) * width].copy_from_slice(&self.cells[p].amounts);
            }
        }
        let mut heat_delta = vec![0.0; nodes.len()];
        for (i, j, k) in thermal_faces {
            let a = &result[i * width..(i + 1) * width];
            let b = &result[j * width..(j + 1) * width];
            let ca = capacity(&self.heats, a);
            let cb = capacity(&self.heats, b);
            if ca > 0.0 && cb > 0.0 {
                let heat = k.min(1.0) / 6.0 * (b[width - 1] * ca - a[width - 1] * cb) / (ca + cb);
                heat_delta[i] += heat;
                heat_delta[j] -= heat;
            }
        }
        let mut output = Vec::new();
        for (i, p) in nodes.into_iter().enumerate() {
            if fixed[i] {
                continue;
            }
            let values = &mut result[i * width..(i + 1) * width];
            values[width - 1] += heat_delta[i];
            let cell = self.cells.get_mut(&p).unwrap();
            let ignition = cell.ignition;
            let mut fire = 0.0;
            if let Some(reaction) = &self.chemistry {
                if cell.ignition > 0
                    || (cell.ignition == 0
                        && temperature(&self.heats, values) >= reaction.flashpoint)
                {
                    fire =
                        reaction.burn(values, self.burn_fraction, self.fuel_energy, 2500.0, true);
                    cell.ignition = i8::from(fire > 0.0);
                    if fire > 0.0 {
                        self.active.extend(cell.neighbors.iter().flatten());
                        self.active.insert(p);
                    }
                }
            }
            if let Some(outside) = self.outdoor_air.get(&p) {
                if needs_replenishment(&self.heats, values, outside) {
                    for (amount, target) in values.iter_mut().zip(outside) {
                        *amount = *amount * 0.95 + target * 0.05;
                    }
                    self.active.insert(p);
                    self.active.extend(cell.neighbors.iter().flatten());
                }
            }
            let before = std::mem::replace(&mut cell.amounts, values.to_vec());
            let (axis, force) = velocity[i]
                .iter()
                .enumerate()
                .max_by(|a, b| a.1.abs().total_cmp(&b.1.abs()))
                .unwrap();
            let direction = DIR[axis * 2 + usize::from(*force < 0.0)];
            let change = Change {
                before,
                ignition,
                direction,
                force: force.abs(),
                fire,
            };
            output.push((p, change));
        }
        output
    }
}

// Same suspension tolerances as XGM gas_mixture.compare for a standard turf volume.
fn needs_replenishment(heats: &[f64], air: &[f64], reference: &[f64]) -> bool {
    const T20C: f64 = 293.15;
    const PRESSURE_DELTA: f64 = 101.325 * 0.05;
    const MOLES_DELTA: f64 = PRESSURE_DELTA / (T20C * R_OVER_VOLUME);
    let gases = &air[..heats.len()];
    let targets = &reference[..heats.len()];
    if gases
        .iter()
        .zip(targets)
        .any(|(a, b)| (a - b).abs() > MOLES_DELTA && (a - b).abs() > 0.05 * b)
    {
        return true;
    }
    let temp = temperature(heats, air);
    let target_temp = temperature(heats, reference);
    let moles = gases.iter().sum::<f64>();
    let pressure_delta = (moles * temp - targets.iter().sum::<f64>() * target_temp) * R_OVER_VOLUME;
    pressure_delta.abs() > PRESSURE_DELTA
        || (moles > MOLES_DELTA
            && (temp - target_temp).abs() > 4.0
            && (temp - target_temp).abs() > 0.012 * target_temp)
}
