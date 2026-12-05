# MILLA in Aurora

Aurora uses Paradise MILLA’s pressure-bias wind and implicit advection and diffusion equations. The solver transports each gas registered by XGM and its thermal energy. Each turf supplies up to six neighbors. Mapping reservations can connect decks with different physical XY coordinates. Unsimulated atmospheres supply fixed boundary conditions.

DreamDaemon starts a local Rust process named `aurora-milla-worker` with private stdin/stdout pipes. The child owns the tile geometry, atmospheric simulation and reaction state. An I/O thread in the bridge transfers inputs, receives each completed frame and prepares tile records. The air subsystem polls readiness and publishes pages within the master controller's tick budget. During publication, a gameplay read can materialize its own tile from bridge memory. The game thread applies BYOND lighting, damage and movement. Tank and surface reactions use the bridge's local copy of the gas registry for immediate results.

Machinery continues to edit Aurora XGM mixtures. During a solve, an edit to a changing tile is reconciled in moles and thermal energy. If a machine and the simulation consumed the same available gas or heat, the child replays that frame from the edited snapshot. Replacing a tile with new air discards its stale publication. The child exits when DreamDaemon closes its pipe.

Warm gas below cooler gas exchanges places through a gravity-enabled shaft. The calculation uses the logical up and down ports, including decks packed on one physical z-level. Open faces exchange thermal energy. A solid deck stops gas transfer and limits heat exchange using the upper turf's thermal conductivity. Glass windows can conduct heat across an airtight face. Closed doors and solid walls insulate. A sufficiently hot, sustained fire can eventually heat the other side of conductive plating.

The upstream equations are in [Paradise's simulation](https://github.com/ParadiseSS13/Paradise/blob/master/rust/src/milla/simulate.rs). This port uses a conservative iterative solver and Aurora's gas registry, map topology and gas reaction settings.

## Building

Run `cargo test --manifest-path rust/milla/Cargo.toml` to exercise the transport solver. DreamDaemon loads the release bridge and starts the worker from the game directory. Keep both artifacts beside the DMB.

| Host | Cargo target | Release artifacts |
| --- | --- | --- |
| Windows | `i686-pc-windows-msvc` | `aurora_milla.dll` and `aurora-milla-worker.exe` |
| Linux | `i686-unknown-linux-gnu` | `libaurora_milla.so` and executable `aurora-milla-worker` |

Install the target with `rustup target add <target>`, then run `cargo build --locked --release --manifest-path rust/milla/Cargo.toml --target <target>`. Copy both artifacts from `rust/milla/target/<target>/release/` beside the DMB. TGS rebuilds both Linux binaries during precompile. The DM map unit tests cover a three-deck reservation, a rebuilt floor, a breach to space, a two-deck fire and a sealed canister.
