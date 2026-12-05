mod air;
mod chemistry;
use air::{Cell, Position, World};
use chemistry::{temperature, Chemistry};
use std::cell::RefCell;
use std::collections::VecDeque;
use std::ffi::{c_char, c_int, CStr, CString};
use std::fmt::Write;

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
    let mut barriers = [0.0; 6];
    let mut gravity = false;
    let mut ignition = 0;
    let (fixed, neighbors) = match mode {
        "S" => {
            let Some(old) = world.cells.get(&pos) else {
                return Some(());
            };
            ignition = fields.next()?.parse().ok()?;
            gravity = old.gravity;
            barriers = old.barriers;
            (old.fixed, old.neighbors)
        }
        "F" => (true, [None; 6]),
        "M" => {
            ignition = fields.next()?.parse().ok()?;
            gravity = fields.next()? == "1";
            let mut neighbors = [None; 6];
            for (d, neighbor) in neighbors.iter_mut().enumerate() {
                let mut field = fields.next()?;
                if let Some((k, pos)) = field.split_once('@') {
                    barriers[d] = k.parse().ok()?;
                    field = pos;
                }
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
            gravity,
            barriers,
            ignition,
            neighbors,
            amounts,
        },
    );
    Some(())
}

#[derive(Default)]
struct Server {
    world: Option<World>,
    registry: Option<(Vec<f64>, Chemistry)>,
    pages: VecDeque<String>,
    worker: Option<std::thread::JoinHandle<(World, Vec<String>)>>,
}
impl Server {
    fn request(&mut self, command: &str, data: &str) -> Result<String, &'static str> {
        if command == "init" {
            if self.worker.is_some() {
                return Err("unfinished frame");
            }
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
            let mut world = World::new(heats.clone());
            world.chemistry = Some(chemistry.clone());
            self.registry = Some((heats, chemistry));
            self.world = Some(world);
            self.pages.clear();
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
                let mut tuning = data.split_ascii_whitespace().map(str::parse::<f64>);
                world.burn_fraction = tuning
                    .next()
                    .and_then(Result::ok)
                    .ok_or("missing burn fraction")?
                    .clamp(0.0, 1.0);
                world.fuel_energy = tuning
                    .next()
                    .and_then(Result::ok)
                    .ok_or("missing fuel energy")?
                    .max(0.0);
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
        tile(&mut w, "2,1,1 F 3");
        let rows = w.step();
        let fields: Vec<_> = rows[0].split_whitespace().collect();
        assert_eq!(fields[2], "4"); // EAST
        assert!(fields[3].parse::<f64>().unwrap() > 65.);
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
    fn sealed_deck_moves_only_heat_and_balances_both_sides() {
        let mut w = World::new(vec![20., 40.]);
        tile(&mut w, "1,1,1 M 0 1 - - - - 0.04@7,1,1 - 1000 0:50");
        tile(&mut w, "7,1,1 M 0 1 - - - - - 0.04@1,1,1 300 1:100");
        let a = Position(1, 1, 1);
        let b = Position(7, 1, 1);
        for _ in 0..20 {
            w.step();
        }
        let hot = &w.cells[&a].amounts;
        let cold = &w.cells[&b].amounts;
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
