//! The long-lived child owns tile geometry, winds, gas transport and combustion.
//! Only the bridge I/O thread waits on the pipes. Gameplay reads published memory.
use crate::air::{Frame, Position, World};
use crate::chemistry::temperature;
use crate::{registry, update};
use std::collections::{HashMap, VecDeque};
use std::fmt::Write as _;
#[cfg(not(test))]
use std::io::BufReader;
use std::io::{self, BufRead, BufWriter, Read, Write};
#[cfg(not(test))]
use std::process::{Child, ChildStdin, ChildStdout, Command, Stdio};

pub struct TileResult {
    pub before: Vec<f64>,
    pub after: Vec<f64>,
    pub ignition: i8,
    pub after_ignition: i8,
    direction: u8,
    conducted_from: u8,
    force: f64,
    pub fire: f64,
    pub event: Option<String>,
}

impl TileResult {
    pub fn effect(
        &self,
        p: Position,
        heats: &[f64],
        visuals: &[f64],
        wind_limit: f64,
    ) -> Option<String> {
        let overlay = |gas: &[f64]| {
            let temp = temperature(heats, gas);
            let moles = gas[..heats.len()].iter().sum::<f64>();
            temp >= visuals[0]
                || (temp <= visuals[1] && moles * temp >= visuals[2])
                || gas
                    .iter()
                    .zip(&visuals[3..])
                    .any(|(n, limit)| *limit >= 0.0 && n > limit)
        };
        let visual = self.before != self.after
            && !visuals.is_empty()
            && (overlay(&self.before) || overlay(&self.after));
        if !visual
            && self.conducted_from == 0
            && self.fire <= 0.0
            && !(self.ignition > 0 && self.after_ignition == 0)
            && self.force < wind_limit
        {
            return None;
        }
        Some(format!(
            "[{},{},{},{},{:.6e},{:.6e},{},{}]",
            p.0,
            p.1,
            p.2,
            self.direction,
            self.force,
            if self.fire == 0.0 && self.ignition <= 0 {
                -1.0
            } else {
                self.fire
            },
            u8::from(visual),
            self.conducted_from
        ))
    }

    pub fn state_record(&self, p: Position, heats: &[f64]) -> String {
        let mut row = format!(
            "{},{},{} S {} {}",
            p.0,
            p.1,
            p.2,
            self.after_ignition,
            temperature(heats, &self.after)
        );
        for (i, n) in self.after[..heats.len()].iter().enumerate() {
            if *n > 0.0 {
                write!(row, " {}:{}", i, n).unwrap();
            }
        }
        row
    }
}

pub struct Batch {
    pub changes: HashMap<Position, TileResult>,
    pub order: VecDeque<Position>,
}

fn bytes<const N: usize>(reader: &mut impl Read) -> io::Result<[u8; N]> {
    let mut b = [0; N];
    reader.read_exact(&mut b)?;
    Ok(b)
}

impl Batch {
    fn read(
        reader: &mut impl Read,
        heats: &[f64],
        visuals: &[f64],
        wind_limit: f64,
    ) -> io::Result<Self> {
        let count = u32::from_le_bytes(bytes(reader)?) as usize;
        let mut changes = HashMap::with_capacity(count);
        let mut order = VecDeque::with_capacity(count);
        for _ in 0..count {
            let p = Position(
                u16::from_le_bytes(bytes(reader)?),
                u16::from_le_bytes(bytes(reader)?),
                u16::from_le_bytes(bytes(reader)?),
            );
            let [ignition, after_ignition, direction, conducted_from] = bytes(reader)?;
            let mut number = || -> io::Result<f64> { Ok(f64::from_le_bytes(bytes(reader)?)) };
            let force = number()?;
            let fire = number()?;
            let before = (0..=heats.len())
                .map(|_| number())
                .collect::<io::Result<_>>()?;
            let after = (0..=heats.len())
                .map(|_| number())
                .collect::<io::Result<_>>()?;
            let mut tile = TileResult {
                before,
                after,
                ignition: ignition as i8,
                after_ignition: after_ignition as i8,
                direction,
                conducted_from,
                force,
                fire,
                event: None,
            };
            tile.event = tile.effect(p, heats, visuals, wind_limit);
            changes.insert(p, tile);
            order.push_back(p);
        }
        Ok(Self { changes, order })
    }
}

struct Solver {
    initial: Option<World>,
    last: Option<Frame>,
}

impl Solver {
    fn new(config: &str) -> io::Result<Self> {
        let (heats, chemistry) = registry(config).map_err(io::Error::other)?;
        let mut world = World::new(heats);
        world.chemistry = Some(chemistry);
        Ok(Self {
            initial: Some(world),
            last: None,
        })
    }

    fn step(
        &mut self,
        rollback: bool,
        tuning: &str,
        reader: &mut impl BufRead,
        out: &mut impl Write,
    ) -> io::Result<()> {
        let mut world = match self.last.take() {
            Some(frame) if rollback => frame.rollback(),
            Some(frame) => frame.world,
            None => self
                .initial
                .take()
                .ok_or_else(|| io::Error::other("missing world"))?,
        };
        let mut tuning = tuning.split_ascii_whitespace().map(str::parse::<f64>);
        world.burn_fraction = tuning
            .next()
            .and_then(Result::ok)
            .ok_or_else(|| io::Error::other("missing fraction"))?
            .clamp(0.0, 1.0);
        world.fuel_energy = tuning
            .next()
            .and_then(Result::ok)
            .ok_or_else(|| io::Error::other("missing energy"))?
            .max(0.0);
        let mut line = String::new();
        loop {
            line.clear();
            if reader.read_line(&mut line)? == 0 {
                return Err(io::Error::other("incomplete frame"));
            }
            if line.trim_end().is_empty() {
                break;
            }
            update(&mut world, line.trim_end())
                .ok_or_else(|| io::Error::other("invalid tile record"))?;
        }
        let frame = Frame::solve(world);
        out.write_all(&(frame.changes.len() as u32).to_le_bytes())?;
        for (p, c) in &frame.changes {
            let cell = &frame.world.cells[p];
            for n in [p.0, p.1, p.2] {
                out.write_all(&n.to_le_bytes())?;
            }
            out.write_all(&[
                c.ignition as u8,
                cell.ignition as u8,
                c.direction,
                c.conducted_from,
            ])?;
            for n in [c.force, c.fire]
                .iter()
                .chain(&c.before)
                .chain(&cell.amounts)
            {
                out.write_all(&n.to_le_bytes())?;
            }
        }
        out.flush()?;
        self.last = Some(frame);
        Ok(())
    }
}

pub fn run_worker() -> io::Result<()> {
    let stdin = io::stdin();
    let mut input = stdin.lock();
    let mut output = BufWriter::with_capacity(65536, io::stdout().lock());
    let mut line = String::new();
    if input.read_line(&mut line)? == 0 {
        return Ok(());
    }
    let mut solver = Solver::new(line.trim_end())?;
    loop {
        line.clear();
        if input.read_line(&mut line)? == 0 {
            return Ok(());
        }
        let (mode, tuning) = line
            .trim_end()
            .split_once(' ')
            .ok_or_else(|| io::Error::other("missing frame header"))?;
        if !matches!(mode, "step" | "retry") {
            return Err(io::Error::other("invalid frame header"));
        }
        solver.step(mode == "retry", tuning, &mut input, &mut output)?;
    }
}

#[cfg(not(test))]
struct Pipes {
    child: Child,
    input: BufWriter<ChildStdin>,
    output: BufReader<ChildStdout>,
}

#[cfg(not(test))]
impl Drop for Pipes {
    fn drop(&mut self) {
        // Reinitializing a game replaces its solver. A server exit also closes stdin.
        let _ = self.child.kill();
        let _ = self.child.wait();
    }
}

pub struct Worker {
    #[cfg(not(test))]
    pipes: Pipes,
    #[cfg(test)]
    test_solver: Solver,
}

impl Worker {
    pub fn new(config: &str) -> io::Result<Self> {
        #[cfg(test)]
        {
            Ok(Self {
                test_solver: Solver::new(config)?,
            })
        }
        #[cfg(not(test))]
        {
            let name = format!("aurora-milla-worker{}", std::env::consts::EXE_SUFFIX);
            let mut command = Command::new(std::env::current_dir()?.join(name));
            #[cfg(windows)]
            {
                use std::os::windows::process::CommandExt;
                command.creation_flags(0x08000000); // CREATE_NO_WINDOW
            }
            let mut child = command
                .stdin(Stdio::piped())
                .stdout(Stdio::piped())
                .spawn()?;
            let mut input = BufWriter::with_capacity(65536, child.stdin.take().unwrap());
            let output = BufReader::with_capacity(65536, child.stdout.take().unwrap());
            writeln!(input, "{config}")?;
            Ok(Self {
                pipes: Pipes {
                    child,
                    input,
                    output,
                },
            })
        }
    }
    pub fn pid(&self) -> u32 {
        #[cfg(not(test))]
        {
            self.pipes.child.id()
        }
        #[cfg(test)]
        {
            0
        }
    }

    pub fn exchange(
        &mut self,
        rollback: bool,
        tuning: &str,
        inputs: Vec<String>,
        heats: &[f64],
        visuals: &[f64],
        wind_limit: f64,
    ) -> io::Result<Batch> {
        #[cfg(test)]
        {
            let mut request = inputs.join("\n").into_bytes();
            request.extend_from_slice(b"\n\n");
            let mut response = Vec::new();
            self.test_solver
                .step(rollback, tuning, &mut request.as_slice(), &mut response)?;
            Batch::read(&mut response.as_slice(), heats, visuals, wind_limit)
        }
        #[cfg(not(test))]
        {
            let mode = if rollback { "retry" } else { "step" };
            writeln!(self.pipes.input, "{mode} {tuning}")?;
            for chunk in inputs {
                writeln!(self.pipes.input, "{chunk}")?;
            }
            writeln!(self.pipes.input)?;
            self.pipes.input.flush()?;
            Batch::read(&mut self.pipes.output, heats, visuals, wind_limit)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn emits_effects_for_visible_gas_disappearing_fire_extinction_and_wind() {
        let pos = Position(1, 2, 3);
        let heats = [20.0];
        let visuals = [500.0, 200.0, 7600.0, 0.7];
        let mut tile = TileResult {
            before: vec![1.0, 6000.0],
            after: vec![0.5, 3000.0],
            ignition: 0,
            after_ignition: 0,
            direction: 4,
            conducted_from: 0,
            force: 0.0,
            fire: 0.0,
            event: None,
        };
        assert!(tile
            .effect(pos, &heats, &visuals, 10.0)
            .unwrap()
            .ends_with(",1,0]"));
        tile.before = tile.after.clone();
        assert!(tile.effect(pos, &heats, &visuals, 10.0).is_none());
        tile.conducted_from = 32;
        assert!(tile
            .effect(pos, &heats, &visuals, 10.0)
            .unwrap()
            .ends_with(",0,32]"));
        tile.conducted_from = 0;
        tile.ignition = 1;
        assert!(tile.effect(pos, &heats, &visuals, 10.0).is_some());
        tile.ignition = 0;
        tile.force = 10.0;
        assert!(tile.effect(pos, &heats, &visuals, 10.0).is_some());
    }
}
