mod air;
mod chemistry;
mod worker;
use air::{Cell, Position, World};
use chemistry::{temperature, Chemistry};
use std::cell::RefCell;
use std::collections::{HashMap, HashSet, VecDeque};
use std::ffi::{c_char, c_int, CStr, CString};
use std::fmt::Write;
pub use worker::run_worker;
use worker::{Batch, Worker};

fn position(s: &str) -> Option<Position> {
    let mut n = s.split(',');
    let p = Position(
        n.next()?.parse().ok()?,
        n.next()?.parse().ok()?,
        n.next()?.parse().ok()?,
    );
    n.next().is_none().then_some(p)
}

fn amounts(
    fields: &mut std::str::SplitAsciiWhitespace<'_>,
    temp: f64,
    heats: &[f64],
) -> Option<Vec<f64>> {
    let mut values = vec![0.0; heats.len() + 1];
    for pair in fields {
        let (key, amount) = pair.split_once(':')?;
        let index: usize = key.parse().ok()?;
        let moles: f64 = amount.parse().ok()?;
        if index >= heats.len() || !moles.is_finite() || moles < 0.0 {
            return None;
        }
        values[index] = moles;
    }
    values[heats.len()] = heats
        .iter()
        .zip(&values)
        .map(|(heat, moles)| heat * moles * temp)
        .sum();
    Some(values)
}

fn update(world: &mut World, line: &str) -> Option<()> {
    let mut fields = line.split_ascii_whitespace();
    let pos = position(fields.next()?)?;
    let mode = fields.next()?;
    if mode == "P" {
        let temp = fields.next()?.parse().ok()?;
        let target = amounts(&mut fields, temp, &world.heats)?;
        world.set_outdoor_air(pos, Some(target));
        return Some(());
    }
    if matches!(mode, "M" | "F" | "V") {
        world.set_outdoor_air(pos, None);
    }
    if mode == "X" {
        world.remove(pos);
        return Some(());
    }
    let mut barriers = [0.0; 6];
    let mut gravity = false;
    let mut ignition = 0;
    let (fixed, space, neighbors) = match mode {
        "S" => {
            let Some(old) = world.cells.get(&pos) else {
                return Some(());
            };
            ignition = fields.next()?.parse().ok()?;
            gravity = old.gravity;
            barriers = old.barriers;
            (old.fixed, old.space, old.neighbors)
        }
        "F" | "V" => (true, mode == "V", [None; 6]),
        "M" => {
            ignition = fields.next()?.parse().ok()?;
            gravity = fields.next()? == "1";
            let mut neighbors = [None; 6];
            for (d, neighbor) in neighbors.iter_mut().enumerate() {
                let mut field = fields.next()?;
                if let Some((k, pos)) = field.split_once('@') {
                    // Legacy maps may still describe a sealed deck as a heat-only port.
                    // Only open UP/DOWN ports can exchange energy between decks.
                    if d >= 4 {
                        continue;
                    }
                    barriers[d] = k.parse().ok()?;
                    field = pos;
                }
                if field != "-" {
                    *neighbor = Some(position(field)?);
                }
            }
            (false, false, neighbors)
        }
        _ => return None,
    };
    let temp: f64 = fields.next()?.parse().ok()?;
    if !temp.is_finite() || temp < 0.0 {
        return None;
    }
    let amounts = amounts(&mut fields, temp, &world.heats)?;
    world.set(
        pos,
        Cell {
            fixed,
            space,
            gravity,
            barriers,
            ignition,
            neighbors,
            amounts,
        },
    );
    Some(())
}

fn registry(data: &str) -> Result<(Vec<f64>, Chemistry), &'static str> {
    let mut fields = data.split_ascii_whitespace();
    let co2 = fields
        .next()
        .and_then(|s| s.parse().ok())
        .ok_or("invalid product")?;
    let number = |s: Option<&str>| {
        s.and_then(|v| v.parse::<f64>().ok())
            .filter(|v| v.is_finite() && *v > 0.0)
            .ok_or("invalid reaction constant")
    };
    let mut chemistry = Chemistry {
        co2,
        fuels: vec![],
        oxidizers: vec![],
        flashpoint: number(fields.next())?,
        oxygen_ratio: number(fields.next())?,
        minimum_burn: number(fields.next())?,
    };
    let mut heats = Vec::new();
    for (index, gas) in fields.enumerate() {
        let (heat, role) = gas.split_once(':').ok_or("invalid gas registry")?;
        heats.push(number(Some(heat))?);
        match role {
            "1" => chemistry.fuels.push(index),
            "2" => chemistry.oxidizers.push(index),
            "0" => (),
            _ => return Err("invalid combustion role"),
        }
    }
    if co2 >= heats.len() {
        return Err("unknown combustion product");
    }
    Ok((heats, chemistry))
}

#[derive(Default)]
struct Server {
    backend: Option<Worker>,
    inputs: Vec<String>,
    tuning: String,
    pid: u32,
    visuals: Vec<f64>,
    registry: Option<(Vec<f64>, Chemistry)>,
    // A DM mixture is a read-through view. Keep the latest unread result across frames.
    unread: HashMap<Position, Vec<f64>>,
    effects: HashMap<Position, String>,
    wind_limit: f64,
    committed_tiles: u64,
    order: VecDeque<Position>,
    worker: Option<std::thread::JoinHandle<Result<(Worker, Batch), String>>>,
    edits: Vec<String>,
    discarded: HashSet<Position>,
}

impl Server {
    fn start_frame(&mut self, rollback: bool) -> Result<(), &'static str> {
        let mut backend = self.backend.take().ok_or("solver busy or uninitialized")?;
        let inputs = std::mem::take(&mut self.inputs);
        let tuning = self.tuning.clone();
        let heats = self.registry.as_ref().ok_or("no registry")?.0.clone();
        let visuals = self.visuals.clone();
        let wind_limit = self.wind_limit;
        self.worker = Some(std::thread::spawn(move || {
            let frame = backend
                .exchange(rollback, &tuning, inputs, &heats, &visuals, wind_limit)
                .map_err(|e| e.to_string())?;
            Ok((backend, frame))
        }));
        Ok(())
    }

    // A compatible local edit and the worker's transport are additive in moles and joules.
    // If both consumed the same stock, replay from the edited snapshot instead of clamping
    // negative inventory (which would create gas or heat).
    fn publish(&mut self) -> Result<String, &'static str> {
        let worker = self.worker.take().ok_or("no pending frame")?;
        let (backend, mut frame) = worker
            .join()
            .map_err(|_| "solver I/O thread panicked")?
            .map_err(|e| {
                eprintln!("MILLA worker: {e}");
                "solver process failed"
            })?;
        self.pid = backend.pid();
        self.backend = Some(backend);
        let heats = &self.registry.as_ref().ok_or("no registry")?.0;
        let mut patches = Vec::new();
        let mut retry = false;
        for edit in &self.edits {
            let mut fields = edit.split_ascii_whitespace();
            let pos =
                position(fields.next().ok_or("missing position")?).ok_or("invalid position")?;
            if self.discarded.contains(&pos) {
                continue;
            }
            let Some(c) = frame.changes.get(&pos) else {
                continue;
            };
            if fields.next() != Some("S") {
                return Err("invalid edit");
            }
            let ignition: i8 = fields
                .next()
                .and_then(|x| x.parse().ok())
                .ok_or("invalid ignition")?;
            let temp = fields
                .next()
                .and_then(|x| x.parse().ok())
                .ok_or("invalid temperature")?;
            let live = amounts(&mut fields, temp, heats).ok_or("invalid gases")?;
            let merged: Vec<_> = live
                .iter()
                .zip(&c.after)
                .zip(&c.before)
                .map(|((live, new), old)| live + (new - old))
                .collect();
            if merged.iter().any(|n| *n < 0.0 || !n.is_finite())
                || (chemistry::capacity(heats, &merged) == 0.0 && merged[heats.len()] != 0.0)
            {
                retry = true;
                break;
            }
            patches.push((pos, live, merged, ignition));
        }
        if retry {
            for edit in self.edits.drain(..) {
                let pos = edit
                    .split_ascii_whitespace()
                    .next()
                    .and_then(position)
                    .ok_or("invalid retry record")?;
                if !self.discarded.contains(&pos) {
                    self.inputs.push(edit);
                }
            }
            self.start_frame(true)?;
            return Ok("retry".into());
        }
        for edit in self.edits.drain(..) {
            let pos = position(edit.split_ascii_whitespace().next().ok_or("missing edit")?)
                .ok_or("invalid edit")?;
            if !frame.changes.contains_key(&pos) && !self.discarded.contains(&pos) {
                self.inputs.push(edit);
            }
        }
        for (pos, live, merged, ignition) in patches {
            let c = frame.changes.get_mut(&pos).unwrap();
            c.before = live; // DM already applied the edit and its overlays.
            c.after = merged;
            if ignition != c.ignition {
                c.after_ignition = ignition;
                c.fire = if ignition > 0 { -1.0 } else { 0.0 };
            }
            c.event = c.effect(pos, heats, &self.visuals, self.wind_limit);
            // Tell the process about this committed correction before its next solve.
            self.inputs.push(c.state_record(pos, heats));
        }
        for p in self.discarded.drain() {
            frame.changes.remove(&p);
        }
        self.committed_tiles += frame.changes.len() as u64;
        for pos in frame.order {
            let Some(tile) = frame.changes.remove(&pos) else {
                continue;
            };
            if let Some(event) = tile.event {
                self.effects.insert(pos, event);
                self.order.push_back(pos);
            }
            self.unread.insert(pos, tile.after);
        }
        Ok("OK".into())
    }

    fn take_air(&mut self, pos: Position) -> Option<String> {
        let mix = self.unread.remove(&pos)?;
        let heats = &self.registry.as_ref()?.0;
        let mut row = format!(
            "[{},{},{},{:.9e}",
            pos.0,
            pos.1,
            pos.2,
            temperature(heats, &mix)
        );
        for (i, amount) in mix[..heats.len()].iter().enumerate() {
            if *amount > 0.0 {
                write!(row, ",{},{:.9e}", i + 1, amount).unwrap();
            }
        }
        row.push(']');
        Some(row)
    }

    fn request(&mut self, command: &str, data: &str) -> Result<String, &'static str> {
        if command == "init" {
            if self.worker.is_some() {
                return Err("unfinished frame");
            }
            self.registry = Some(registry(data)?);
            self.backend = Some(Worker::new(data).map_err(|e| {
                eprintln!("MILLA worker: {e}");
                "cannot start solver process"
            })?);
            self.pid = self.backend.as_ref().unwrap().pid();
            self.inputs.clear();
            self.unread.clear();
            self.effects.clear();
            self.order.clear();
            self.edits.clear();
            self.discarded.clear();
            return Ok("OK".into());
        }
        match command {
            "react" | "surface" => {
                // Sealed vessels and burning flooring use the same registry even while a tile frame runs.
                let (heats, r) = self.registry.as_ref().ok_or("no reaction registry")?;
                let mut fields = data.split_ascii_whitespace();
                let mut number = || {
                    fields
                        .next()
                        .and_then(|x| x.parse::<f64>().ok())
                        .filter(|x| x.is_finite() && *x >= 0.0)
                        .ok_or("invalid mixture")
                };
                let volume = number()?;
                let rate = number()?;
                let energy = number()?;
                let temp = number()?;
                let mut mix = amounts(&mut fields, temp, heats).ok_or("invalid mixture gases")?;
                let level = if command == "surface" {
                    r.burn_surface(&mut mix, rate, energy)
                } else {
                    r.burn(&mut mix, rate.min(1.0), energy, volume, false)
                };
                if level == 0.0 {
                    return Ok("0".into());
                }
                let mut row = format!("{:.9e} {:.9e}", level, temperature(heats, &mix));
                for (g, n) in mix[..heats.len()].iter().enumerate() {
                    if *n > 0.0 {
                        write!(row, " {}:{:.9e}", g, n).unwrap();
                    }
                }
                Ok(row)
            }
            "put" => {
                if self.backend.is_none() {
                    return Err("solver busy or uninitialized");
                }
                self.inputs.push(data.to_owned());
                Ok("OK".into())
            }
            "begin" => {
                if self.worker.is_some() || !self.order.is_empty() {
                    return Err("previous frame not consumed");
                }
                let (tuning, wind) = data.rsplit_once(' ').ok_or("missing wind threshold")?;
                self.wind_limit = wind.parse().map_err(|_| "invalid wind threshold")?;
                self.tuning = tuning.to_owned();
                self.start_frame(false)?;
                Ok("OK".into())
            }
            "visuals" => {
                let values: Vec<f64> = data
                    .split_ascii_whitespace()
                    .map(str::parse)
                    .collect::<Result<_, _>>()
                    .map_err(|_| "invalid overlay limit")?;
                if values.len() != self.registry.as_ref().ok_or("no registry")?.0.len() + 3 {
                    return Err("overlay registry mismatch");
                }
                self.visuals = values;
                Ok("OK".into())
            }
            "committed_tiles" => Ok(self.committed_tiles.to_string()),
            "pid" => Ok(self.pid.to_string()),
            "ready" => Ok(if self
                .worker
                .as_ref()
                .ok_or("no pending frame")?
                .is_finished()
            {
                "1"
            } else {
                "0"
            }
            .into()),
            "edit" => {
                if self.worker.is_none() {
                    return Err("no pending frame");
                }
                self.edits.extend(data.lines().map(str::to_owned));
                Ok("OK".into())
            }
            "discard" => {
                let pos = position(data).ok_or("invalid position")?;
                if self.worker.is_some() {
                    self.discarded.insert(pos);
                }
                self.unread.remove(&pos);
                self.effects.remove(&pos);
                Ok("OK".into())
            }
            "finish" => self.publish(),
            "pressure" => {
                let pos = position(data).ok_or("invalid position")?;
                let Some(mix) = self.unread.get(&pos) else {
                    return Ok("seed".into());
                };
                let heats = &self.registry.as_ref().ok_or("no registry")?.0;
                Ok(air::mixture_pressure(heats, mix).to_string())
            }
            "tile" => {
                let pos = position(data).ok_or("invalid position")?;
                Ok(self.take_air(pos).unwrap_or_else(|| "[]".into()))
            }
            "tiles" => {
                let mut rows = Vec::new();
                for key in data.split_ascii_whitespace() {
                    let pos = position(key).ok_or("invalid batch position")?;
                    if let Some(row) = self.take_air(pos) {
                        rows.push(row);
                    }
                }
                Ok(format!("[{}]", rows.join(",")))
            }
            "page" => {
                let mut page = String::from("[");
                while let Some(p) = self.order.front() {
                    if let Some(c) = self.effects.get(p) {
                        if page.len() + c.len() >= 16000 && page.len() > 1 {
                            break;
                        }
                        if page.len() > 1 {
                            page.push(',');
                        }
                        page.push_str(c);
                    }
                    self.effects.remove(p);
                    self.order.pop_front();
                    if page.len() >= 4096 {
                        break;
                    }
                }
                page.push(']');
                Ok(page)
            }
            _ => Err("unknown operation"),
        }
    }
}

// The classic BYOND call_ext string ABI needs no BYOND SDK and works on both
// supported server platforms. BYOND copies the result before the next call.
thread_local! {
    static SERVER: RefCell<Server> = RefCell::new(Server::default());
    static RESULT: RefCell<CString> = RefCell::new(CString::default());
}
#[no_mangle]
pub unsafe extern "C" fn milla(argc: c_int, argv: *const *const c_char) -> *const c_char {
    let result = std::panic::catch_unwind(|| {
        if argc != 2 || argv.is_null() {
            return Err("two arguments required");
        }
        let args = std::slice::from_raw_parts(argv, 2);
        if args.iter().any(|a| a.is_null()) {
            return Err("missing argument");
        }
        let cmd = CStr::from_ptr(args[0])
            .to_str()
            .map_err(|_| "invalid command")?;
        let data = CStr::from_ptr(args[1])
            .to_str()
            .map_err(|_| "invalid data")?;
        SERVER.with(|server| server.borrow_mut().request(cmd, data))
    })
    .unwrap_or(Err("native solver panicked"))
    .unwrap_or_else(|e| format!("ERR {e}"));
    RESULT.with(|slot| {
        let mut slot = slot.borrow_mut();
        *slot = CString::new(result).unwrap();
        slot.as_ptr()
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    fn tile(w: &mut World, record: &str) {
        update(w, record).unwrap();
    }
    fn running_pair() -> Server {
        let mut s = Server::default();
        s.request("init", "0 519 1.5 0.01 20:0 40:0").unwrap();
        s.request(
            "put",
            "1,1,1 M 0 1 - - 2,1,1 - - - 300 0:90\n2,1,1 M 0 1 - - - 1,1,1 - - 300",
        )
        .unwrap();
        s.request("begin", "0.25 866000 999999").unwrap();
        s
    }

    #[test]
    fn quiet_transport_is_conserved_and_available_to_readers_without_gameplay_events() {
        let mut s = running_pair();
        assert!(matches!(
            s.request("ready", "").unwrap().as_str(),
            "0" | "1"
        ));
        assert_eq!(s.request("tile", "1,1,1").unwrap(), "[]");
        s.request("edit", "1,1,1 S 0 300 0:90 1:3").unwrap();
        assert_eq!(s.request("finish", "").unwrap(), "OK");
        let cells = &s.unread;
        for (i, want) in [90.0, 3.0, 576000.0].into_iter().enumerate() {
            let total: f64 = cells.values().map(|c| c[i]).sum();
            assert!((total - want).abs() < 1e-6);
        }
        let pressure = s
            .request("pressure", "1,1,1")
            .unwrap()
            .parse::<f64>()
            .unwrap();
        let expected = &s.unread[&Position(1, 1, 1)];
        let moles = expected[0] + expected[1];
        let temp = expected[2] / (expected[0] * 20.0 + expected[1] * 40.0);
        assert!((pressure - moles * temp * 8.31 / 2500.0).abs() < 1e-6);
        let row = s.request("tile", "1,1,1").unwrap();
        assert_eq!(s.request("pressure", "1,1,1").unwrap(), "seed");
        assert_ne!(row, "[]");
        assert_ne!(s.request("tiles", "1,1,1 2,1,1").unwrap(), "[]");
        assert_eq!(s.request("page", "").unwrap(), "[]");
    }

    #[test]
    fn quiet_tile_remains_readable_after_a_later_frame_and_an_unrelated_read() {
        let mut s = running_pair();
        s.request("finish", "").unwrap();
        let expected = s.unread[&Position(1, 1, 1)].clone();
        s.request("tile", "2,1,1").unwrap();
        // Remove the face, keeping the solved gas. No later frame updates the left tile.
        let amount = expected[0];
        s.request(
            "put",
            &format!("1,1,1 M 0 1 - - - - - - 300 0:{amount}\n2,1,1 X"),
        )
        .unwrap();
        s.request("begin", "0.25 866000 999999").unwrap();
        s.request("finish", "").unwrap();
        assert_eq!(s.request("page", "").unwrap(), "[]");
        assert_eq!(s.unread[&Position(1, 1, 1)], expected);
        assert!(s
            .request("tiles", "1,1,1 2,1,1")
            .unwrap()
            .starts_with("[[1,1,1,"));
    }

    #[test]
    fn native_outdoor_air_replenishes_an_isolated_tile_and_survives_replay() {
        let mut world = World::new(vec![20.0]);
        tile(&mut world, "1,1,1 M 0 1 - - - - - - 300 0:10");
        tile(&mut world, "1,1,1 P 300 0:90");
        let frame = air::Frame::solve(world);
        let pos = Position(1, 1, 1);
        assert!((frame.world.cells[&pos].amounts[0] - 14.0).abs() < 1e-9);
        let mut world = frame.rollback();
        assert_eq!(world.cells[&pos].amounts[0], 10.0);
        world.step();
        assert!((world.cells[&pos].amounts[0] - 14.0).abs() < 1e-9);
        tile(&mut world, "1,1,1 X");
        tile(&mut world, "1,1,1 M 0 1 - - - - - - 300 0:10");
        assert!(world.step().is_empty());
    }

    #[test]
    fn draining_a_donor_during_transport_replays_without_creating_gas() {
        let mut s = running_pair();
        s.request("edit", "1,1,1 S 0 300").unwrap();
        assert_eq!(s.request("finish", "").unwrap(), "retry");
        assert_eq!(s.request("finish", "").unwrap(), "OK");
        assert!(s.unread.is_empty());
        assert_eq!(s.request("page", "").unwrap(), "[]");
    }

    #[test]
    fn replacing_a_turf_discards_only_its_obsolete_publication() {
        let mut s = running_pair();
        s.request("discard", "1,1,1").unwrap();
        assert_eq!(s.request("finish", "").unwrap(), "OK");
        assert_eq!(s.request("tile", "1,1,1").unwrap(), "[]");
        assert_ne!(s.request("tile", "2,1,1").unwrap(), "[]");
        s.request("discard", "2,1,1").unwrap();
        assert_eq!(s.request("page", "").unwrap(), "[]");
    }

    #[test]
    fn three_decks_conserve_species_and_energy_then_seal_and_vent() {
        let mut w = World::new(vec![20., 40.]);
        tile(&mut w, "1,1,1 M 0 1 - - - - 1,1,2 - 300 0:90");
        tile(&mut w, "1,1,2 M 0 1 - - - - 1,1,3 1,1,1 300");
        tile(&mut w, "1,1,3 M 0 1 - - - - - 1,1,2 600 1:30");
        for _ in 0..30 {
            w.step();
        }
        let totals: Vec<f64> = (0..3)
            .map(|i| w.cells.values().map(|c| c.amounts[i]).sum())
            .collect();
        for (got, want) in totals.iter().zip([90., 30., 1260000.]) {
            assert!((got - want).abs() < 1e-6);
        }
        assert!(w.cells[&Position(1, 1, 1)].amounts[1] > 5.);
        tile(&mut w, "1,1,2 M 0 1 - - - - - 1,1,1 300 0:50");
        let sealed = w.cells[&Position(1, 1, 3)].amounts.clone();
        tile(&mut w, "1,1,1 M 0 1 1,2,1 - - - 1,1,2 - 300 0:50");
        tile(&mut w, "1,2,1 F 2.725");
        for _ in 0..150 {
            w.step();
        }
        assert!(w.cells[&Position(1, 1, 2)].amounts[0] < 0.1);
        assert_eq!(w.cells[&Position(1, 1, 3)].amounts, sealed);
    }
    #[test]
    fn reservoir_change_wakes_a_sleeping_neighbor() {
        let mut w = World::new(vec![20.]);
        tile(&mut w, "1,1,1 M 0 1 1,2,1 - - - - - 300 0:100");
        tile(&mut w, "1,2,1 F 300 0:100");
        assert!(w.step().is_empty());
        tile(&mut w, "1,2,1 F 3");
        assert!(!w.step().is_empty());
        assert!(w.cells[&Position(1, 1, 1)].amounts[0] < 100.);
    }
    #[test]
    fn hull_breach_pushes_towards_space_on_the_first_frame() {
        let mut w = World::new(vec![20.]);
        tile(&mut w, "1,1,1 M 0 1 - - 2,1,1 - - - 300 0:100");
        tile(&mut w, "2,1,1 V 3");
        let rows = w.step();
        assert_eq!(rows[0].1.direction, 4); // EAST
        assert!(rows[0].1.force > 65.);
    }
    #[test]
    fn opened_hull_drains_immediately_and_keeps_sealed_compartments_pressurized() {
        fn test_room(boundary: &str) -> World {
            let mut w = World::new(vec![20.]);
            tile(&mut w, "1,1,1 M 0 1 - - 2,1,1 - - - 300 0:100");
            tile(&mut w, "2,1,1 M 0 1 - - 3,1,1 1,1,1 - - 300 0:100");
            tile(&mut w, "3,1,1 M 0 1 - - 4,1,1 2,1,1 - - 300 0:100");
            tile(&mut w, boundary);
            tile(&mut w, "2,2,1 M 0 1 - - - - - - 300 0:100");
            w
        }
        let mut breach = test_room("4,1,1 V 3");
        let mut reservoir = test_room("4,1,1 F 3");
        breach.step();
        reservoir.step();
        let near = Position(3, 1, 1);
        let far = Position(1, 1, 1);
        assert!(breach.cells[&near].amounts[0] < 20.);
        assert!(breach.cells[&far].amounts[0] < 50.);
        assert!(reservoir.cells[&near].amounts[0] > 40.);
        for _ in 0..4 {
            breach.step();
            reservoir.step();
        }
        assert!(breach.cells[&far].amounts[0] < 15.);
        assert!(breach.cells[&far].amounts[0] < reservoir.cells[&far].amounts[0]);
        assert_eq!(breach.cells[&Position(2, 2, 1)].amounts[0], 100.);
    }

    #[test]
    fn breach_push_follows_outgoing_gas_from_inside_the_room() {
        for (outlet_x, direction) in [(1, 8), (5, 4)] {
            let mut w = World::new(vec![20.]);
            for x in 2..=4 {
                let east = if x + 1 <= 4 || x + 1 == outlet_x {
                    format!("{},1,1", x + 1)
                } else {
                    "-".into()
                };
                let west = if x - 1 >= 2 || x - 1 == outlet_x {
                    format!("{},1,1", x - 1)
                } else {
                    "-".into()
                };
                tile(
                    &mut w,
                    &format!("{x},1,1 M 0 1 - - {east} {west} - - 300 0:100"),
                );
            }
            tile(&mut w, &format!("{outlet_x},1,1 V 3"));
            let inside = Position(3, 1, 1);
            let changes = w.step();
            let push = &changes.iter().find(|(p, _)| *p == inside).unwrap().1;
            assert_eq!(push.direction, direction);
            assert!(push.force > 20.);
        }
    }

    #[test]
    fn absent_link_between_adjacent_decks_stays_sealed() {
        let mut w = World::new(vec![20.]);
        tile(&mut w, "3,3,1 M 0 1 - - - - - - 300 0:100");
        tile(&mut w, "3,3,2 M 0 1 - - - - - - 300");
        assert!(w.step().is_empty());
        assert_eq!(w.cells[&Position(3, 3, 1)].amounts[0], 100.);
    }

    #[test]
    fn buoyancy_carries_hot_tracer_up_only_with_gravity() {
        // Two different gases at the same pressure; UP points to a smaller physical X.
        fn transfer(gravity: u8, hot_below: bool) -> (f64, f64) {
            let mut w = World::new(vec![20., 20.]);
            let (lower, upper) = if hot_below {
                ("600 0:50", "300 1:100")
            } else {
                ("300 1:100", "600 0:50")
            };
            tile(
                &mut w,
                &format!("80,3,7 M 0 {gravity} - - - - 2,9,7 - {lower}"),
            );
            tile(
                &mut w,
                &format!("2,9,7 M 0 {gravity} - - - - - 80,3,7 {upper}"),
            );
            w.step();
            let recipient = if hot_below {
                Position(2, 9, 7)
            } else {
                Position(80, 3, 7)
            };
            let total: f64 = w.cells.values().map(|c| c.amounts[2]).sum();
            assert!((total - 1200000.).abs() < 1e-6);
            (
                w.cells[&recipient].amounts[0],
                temperature(&w.heats, &w.cells[&recipient].amounts),
            )
        }
        let weightless = transfer(0, true);
        let upward = transfer(1, true);
        assert!(upward.0 > weightless.0 + 1. && upward.1 > weightless.1);
        let stable = transfer(1, false);
        assert!((stable.0 - weightless.0).abs() < 1e-8);
    }

    #[test]
    fn chemistry_uses_registered_species_and_conserves_reaction_energy() {
        let mut s = Server::default();
        s.request("init", "2 519 1.5 0.01 20:2 100:1 30:0 40:2 200:1")
            .unwrap();
        let (heat, r) = s.registry.as_ref().unwrap();
        let mut mix = vec![3., 4., 0., 3., 4., 0.];
        let initial = chemistry::capacity(heat, &mix) * 300.;
        mix[5] = initial;
        assert!(r.burn(&mut mix, 1., 866000., 2500., true) > 0.);
        let used = 8. - mix[1] - mix[4];
        assert!((mix[5] - initial - used * 866000.).abs() < 1e-7);
        assert!((mix[2] - used * 1.5).abs() < 1e-9 && (mix[0] - mix[3]).abs() < 1e-9);
        assert!((mix[1] - mix[4]).abs() < 1e-9);
        for (f, o) in [(8., 0.), (0., 5.)] {
            let mut inert = vec![o, f, 0., 0., 0., 100000.];
            let before = inert.clone();
            assert_eq!(r.burn(&mut inert, 1., 866000., 2500., true), 0.);
            assert_eq!(inert, before);
        }
    }

    #[test]
    fn sealed_decks_do_not_exchange_heat_or_gas() {
        let mut w = World::new(vec![20., 40.]);
        // Legacy heat-only ports on two reserved decks sharing a physical z.
        tile(&mut w, "1,1,1 M 0 1 - - - - 0.04@7,1,1 - 1000 0:50");
        tile(&mut w, "7,1,1 M 0 1 - - - - - 0.04@1,1,1 300 1:100");
        for _ in 0..20 {
            assert!(w.step().is_empty());
        }
        assert_eq!(w.cells[&Position(1, 1, 1)].amounts, [50., 0., 1000000.]);
        assert_eq!(w.cells[&Position(7, 1, 1)].amounts, [0., 100., 1200000.]);
    }

    #[test]
    fn horizontal_glass_conducts_heat_without_mixing_gas() {
        let mut w = World::new(vec![20., 40.]);
        tile(&mut w, "1,1,1 M 0 1 - - 0.1@2,1,1 - - - 1000 0:50");
        tile(&mut w, "2,1,1 M 0 1 - - - 0.1@1,1,1 - - 300 1:100");
        for _ in 0..20 {
            w.step();
        }
        let hot = &w.cells[&Position(1, 1, 1)].amounts;
        let cold = &w.cells[&Position(2, 1, 1)].amounts;
        assert_eq!(&hot[..2], &[50., 0.]);
        assert_eq!(&cold[..2], &[0., 100.]);
        assert!(temperature(&w.heats, cold) > 300.);
        assert!(temperature(&w.heats, hot) > temperature(&w.heats, cold));
        assert!((hot[2] + cold[2] - 2200000.).abs() < 1e-6);
    }

    #[test]
    fn surface_fire_converts_only_available_oxidizer_to_product_and_heat() {
        let mut server = Server::default();
        server
            .request("init", "2 519 1.5 0.01 20:2 100:1 30:0")
            .unwrap();
        let row = server
            .request("surface", "2500 3 12000 300 0:2 1:1")
            .unwrap();
        let mut fields = row.split_ascii_whitespace();
        let used: f64 = fields.next().unwrap().parse().unwrap();
        let temp: f64 = fields.next().unwrap().parse().unwrap();
        let mix = amounts(&mut fields, temp, &[20., 100., 30.]).unwrap();
        assert_eq!(used, 2.);
        assert_eq!(&mix[..3], &[0., 1., 2.]);
        assert!((mix[3] - (300. * 140. + 2. * 12000.)).abs() < 1e-4);
        assert_eq!(
            server.request("surface", "2500 3 12000 300 1:10").unwrap(),
            "0"
        );
    }
}
