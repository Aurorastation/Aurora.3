//! Aurora port of Paradise MILLA's pressure-bias wind and implicit gas-flow equations.
//! Upstream: ParadiseSS13/Paradise, rust/src/milla/{simulate,constants}.rs (AGPL-3.0).
//! Faces are supplied by the map, including vertical links between reservation decks.
use crate::chemistry::{capacity, temperature, Chemistry};
use std::collections::{BTreeMap, BTreeSet, HashMap, VecDeque};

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
// Vacuum is an open outlet. Rate 16 leaves one seventeenth of an isolated tile's
// gas after one implicit update through one open face.
const VACUUM_OUTFLOW: f64 = 16.0;
// Let the pressure gradient feed that outlet through nearby open faces.
const BREACH_FLOW: f64 = 8.0;
const BREACH_REACH: u8 = 8;
// Only show the visual when a hot source is measurably warming the sealed side.
const CONDUCTED_HEAT_SOURCE_K: f64 = 473.15;
const CONDUCTED_HEAT_MIN_WARMING_K: f64 = 0.1;

#[derive(Clone)]
pub struct Cell {
    pub neighbors: [Option<Position>; 6],
    pub fixed: bool,
    pub space: bool,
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
    pub conducted_from: u8,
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
        self.mixture_pressure(&cell.amounts)
    }

    fn mixture_pressure(&self, amounts: &[f64]) -> f64 {
        amounts[..self.heats.len()].iter().sum::<f64>()
            * temperature(&self.heats, amounts)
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
                && old.space == cell.space
                && old.amounts == cell.amounts
            {
                return;
            }
            // Reservoirs do not have outgoing ports. A change to their boundary
            // condition must wake even a previously equilibrated neighbor.
            if old.fixed && (old.amounts != cell.amounts || old.space != cell.space) {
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

    /// Open routes near a live hull breach participate in this step even when
    /// they were in equilibrium before the breach opened.
    fn open_breach_faces(
        &self,
        faces: &mut BTreeMap<(Position, Position), usize>,
    ) -> HashMap<Position, u8> {
        let mut distances = HashMap::new();
        let mut frontier = VecDeque::new();
        for (&(p, q), &dir) in faces.iter() {
            let a = &self.cells[&p];
            let b = &self.cells[&q];
            if a.barriers[dir] > 0.0 || b.barriers[dir ^ 1] > 0.0 {
                continue;
            }
            let room = match (a.space, b.space) {
                (true, false) => q,
                (false, true) => p,
                _ => continue,
            };
            let cell = &self.cells[&room];
            if !cell.fixed && self.pressure(cell) > 0.002 && distances.insert(room, 0).is_none() {
                frontier.push_back(room);
            }
        }
        while let Some(p) = frontier.pop_front() {
            let distance = distances[&p];
            if distance >= BREACH_REACH {
                continue;
            }
            let room = &self.cells[&p];
            for (dir, neighbor) in room.neighbors.iter().enumerate() {
                let Some(q) = *neighbor else { continue };
                let Some(other) = self.cells.get(&q) else {
                    continue;
                };
                if other.fixed
                    || other.neighbors[dir ^ 1] != Some(p)
                    || room.barriers[dir] > 0.0
                    || other.barriers[dir ^ 1] > 0.0
                {
                    continue;
                }
                if let std::collections::hash_map::Entry::Vacant(entry) = distances.entry(q) {
                    entry.insert(distance + 1);
                    frontier.push_back(q);
                }
                let (key, direction) = if p < q {
                    ((p, q), dir)
                } else {
                    ((q, p), dir ^ 1)
                };
                faces.entry(key).or_insert(direction);
            }
        }
        distances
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

        let breach_distance = self.open_breach_faces(&mut faces);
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
                    thermal_faces.push((index(p), index(q), barrier, Some(dir)));
                    self.active.extend([p, q]);
                }
                continue;
            }
            let pa = self.pressure(a);
            let pb = self.pressure(b);
            if a.space || b.space {
                let room = if a.space { b } else { a };
                if room.amounts[..self.heats.len()].iter().all(|n| *n < 1e-6) {
                    continue;
                }
                let i = index(p);
                let j = index(q);
                let (forward, reverse, flux) = if b.space {
                    (VACUUM_OUTFLOW, 0.0, pa)
                } else {
                    (0.0, VACUUM_OUTFLOW, -pb)
                };
                transfers.push((i, j, dir, forward, reverse, flux));
                self.active.extend([p, q]);
                continue;
            }
            let last = self.winds.get(&(p, q)).copied().unwrap_or_default();
            let bias = if pa + pb > 0.0 {
                (pa - pb) / (pa + pb)
            } else {
                0.0
            };
            let wind = last + WIND_RESPONSE * (8.0 * bias - last);
            let toward_b = matches!((breach_distance.get(&p), breach_distance.get(&q)), (Some(a), Some(b)) if a > b)
                && pa >= pb
                && pa > 0.002;
            let toward_a = matches!((breach_distance.get(&p), breach_distance.get(&q)), (Some(a), Some(b)) if b > a)
                && pb >= pa
                && pb > 0.002;
            if !toward_a
                && !toward_b
                && wind.abs() < MIN_WIND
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
            // A pressure wave can reach all these open faces within one update.
            // Give equal-pressure faces an initial outward flow along the open path.
            if toward_b {
                forward += BREACH_FLOW * ((pa - pb) / pa).max(0.5);
            } else if toward_a {
                reverse += BREACH_FLOW * ((pb - pa) / pb).max(0.5);
            }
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
            thermal_faces.push((i, j, 0.4, None));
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
        // During decompression, push along the gas actually leaving a tile on
        // its way to space. A pressure pulse from a different face can point
        // away from the breach even while the room is draining through it.
        let mut breach_pushes = Vec::new();
        if !breach_distance.is_empty() {
            breach_pushes.resize(nodes.len(), (0, 0.0));
            let settled_pressure: Vec<_> = result
                .chunks_exact(width)
                .map(|mix| self.mixture_pressure(mix))
                .collect();
            for &(i, j, dir, forward, reverse, _) in &transfers {
                let a = &self.cells[&nodes[i]];
                let b = &self.cells[&nodes[j]];
                let a_distance = breach_distance.get(&nodes[i]);
                let b_distance = breach_distance.get(&nodes[j]);
                let (donor, direction, force) = if b.space {
                    (i, dir, self.pressure(a))
                } else if a.space {
                    (j, dir ^ 1, self.pressure(b))
                } else if matches!((a_distance, b_distance), (Some(a), Some(b)) if a > b) {
                    let flux = forward * settled_pressure[i] - reverse * settled_pressure[j];
                    (i, dir, flux.min(self.pressure(a)))
                } else if matches!((a_distance, b_distance), (Some(a), Some(b)) if b > a) {
                    let flux = reverse * settled_pressure[j] - forward * settled_pressure[i];
                    (j, dir ^ 1, flux.min(self.pressure(b)))
                } else {
                    continue;
                };
                if force > breach_pushes[donor].1 {
                    breach_pushes[donor] = (DIR[direction], force);
                }
            }
        }

        let mut heat_delta = vec![0.0; nodes.len()];
        let mut conducted = vec![(0, CONDUCTED_HEAT_MIN_WARMING_K); nodes.len()];
        for (i, j, k, sealed_direction) in thermal_faces {
            let a = &result[i * width..(i + 1) * width];
            let b = &result[j * width..(j + 1) * width];
            let ca = capacity(&self.heats, a);
            let cb = capacity(&self.heats, b);
            if ca > 0.0 && cb > 0.0 {
                let heat = k.min(1.0) / 6.0 * (b[width - 1] * ca - a[width - 1] * cb) / (ca + cb);
                heat_delta[i] += heat;
                heat_delta[j] -= heat;
                if let Some(dir) = sealed_direction {
                    let (recipient, source_temp, increase, from) = if heat > 0.0 {
                        (i, b[width - 1] / cb, heat / ca, DIR[dir])
                    } else {
                        (j, a[width - 1] / ca, -heat / cb, DIR[dir ^ 1])
                    };
                    if source_temp >= CONDUCTED_HEAT_SOURCE_K && increase > conducted[recipient].1 {
                        conducted[recipient] = (from, increase);
                    }
                }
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
            let (direction, force) = if breach_distance.contains_key(&p) {
                breach_pushes[i]
            } else {
                (DIR[axis * 2 + usize::from(*force < 0.0)], force.abs())
            };
            let change = Change {
                before,
                ignition,
                direction,
                force,
                fire,
                conducted_from: conducted[i].0,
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
