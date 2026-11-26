mod air;
use air::{Cell, Position, World};
use std::cell::RefCell;
use std::collections::VecDeque;
use std::ffi::{c_char, c_int, CStr, CString};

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
    if mode == "X" {
        world.remove(pos);
        return Some(());
    }
    let (fixed, neighbors) = match mode {
        "S" => {
            let Some(old) = world.cells.get(&pos) else {
                return Some(());
            };
            (old.fixed, old.neighbors)
        }
        "F" => (true, [None; 6]),
        "M" => {
            let mut neighbors = [None; 6];
            for neighbor in &mut neighbors {
                let field = fields.next()?;
                if field != "-" {
                    *neighbor = Some(position(field)?);
                }
            }
            (false, neighbors)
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
            neighbors,
            amounts,
        },
    );
    Some(())
}

#[derive(Default)]
struct Server {
    world: Option<World>,
    pages: VecDeque<String>,
    worker: Option<std::thread::JoinHandle<(World, Vec<String>)>>,
}
impl Server {
    fn request(&mut self, command: &str, data: &str) -> Result<String, &'static str> {
        if command == "init" {
            if self.worker.is_some() {
                return Err("unfinished frame");
            }
            let heats: Vec<f64> = data
                .split_ascii_whitespace()
                .map(str::parse)
                .collect::<Result<_, _>>()
                .map_err(|_| "invalid gas registry")?;
            if heats.is_empty() || heats.iter().any(|h| !h.is_finite() || *h <= 0.0) {
                return Err("invalid heat capacity");
            }
            self.world = Some(World::new(heats));
            self.pages.clear();
            return Ok("OK".into());
        }
        match command {
            "put" => {
                let world = self.world.as_mut().ok_or("solver busy or uninitialized")?;
                for row in data.lines() {
                    update(world, row).ok_or("invalid tile record")?;
                }
                Ok("OK".into())
            }
            "begin" => {
                if self.worker.is_some() || !self.pages.is_empty() {
                    return Err("previous frame not consumed");
                }
                let mut world = self.world.take().ok_or("uninitialized")?;
                self.worker = Some(std::thread::spawn(move || {
                    let rows = world.step();
                    (world, rows)
                }));
                Ok("OK".into())
            }
            "finish" => {
                let worker = self.worker.take().ok_or("no pending frame")?;
                let (world, rows) = worker.join().map_err(|_| "solver thread panicked")?;
                self.world = Some(world);
                let mut page = String::new();
                for row in rows {
                    if page.len() + row.len() > 24000 && !page.is_empty() {
                        self.pages.push_back(std::mem::take(&mut page));
                    }
                    if !page.is_empty() {
                        page.push('\n')
                    }
                    page.push_str(&row);
                }
                if !page.is_empty() {
                    self.pages.push_back(page)
                }
                Ok(self.pages.len().to_string())
            }
            "page" => self.pages.pop_front().ok_or("missing frame page"),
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
    #[test]
    fn three_decks_conserve_species_and_energy_then_seal_and_vent() {
        let mut w = World::new(vec![20., 40.]);
        tile(&mut w, "1,1,1 M - - - - 1,1,2 - 300 0:90");
        tile(&mut w, "1,1,2 M - - - - 1,1,3 1,1,1 300");
        tile(&mut w, "1,1,3 M - - - - - 1,1,2 600 1:30");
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
        tile(&mut w, "1,1,2 M - - - - - 1,1,1 300 0:50");
        let sealed = w.cells[&Position(1, 1, 3)].amounts.clone();
        tile(&mut w, "1,1,1 M 1,2,1 - - - 1,1,2 - 300 0:50");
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
        tile(&mut w, "1,1,1 M 1,2,1 - - - - - 300 0:100");
        tile(&mut w, "1,2,1 F 300 0:100");
        assert!(w.step().is_empty());
        tile(&mut w, "1,2,1 F 3");
        assert!(!w.step().is_empty());
        assert!(w.cells[&Position(1, 1, 1)].amounts[0] < 100.);
    }
    #[test]
    fn hull_breach_pushes_towards_space_on_the_first_frame() {
        let mut w = World::new(vec![20.]);
        tile(&mut w, "1,1,1 M - - 2,1,1 - - - 300 0:100");
        tile(&mut w, "2,1,1 F 3");
        let rows = w.step();
        let fields: Vec<_> = rows[0].split_whitespace().collect();
        assert_eq!(fields[2], "4"); // EAST
        assert!(fields[3].parse::<f64>().unwrap() > 65.);
    }
    #[test]
    fn absent_link_between_adjacent_decks_stays_sealed() {
        let mut w = World::new(vec![20.]);
        tile(&mut w, "3,3,1 M - - - - - - 300 0:100");
        tile(&mut w, "3,3,2 M - - - - - - 300");
        assert!(w.step().is_empty());
        assert_eq!(w.cells[&Position(3, 3, 1)].amounts[0], 100.);
    }
}
