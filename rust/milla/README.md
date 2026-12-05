# MILLA in Aurora

Aurora uses Paradise MILLA’s pressure-bias wind and implicit advection and diffusion equations. The solver transports each gas registered by XGM and its thermal energy. Each turf supplies up to six neighbors. Mapping reservations can connect decks with different physical XY coordinates. Unsimulated atmospheres supply fixed boundary conditions.

DM owns the live turf mixtures and atmospheric machinery. The native worker receives dirty tiles and returns the resulting mixtures and local pressure impulses. Reading a turf or changing its geometry completes any outstanding frame. The worker burns registered fuels with registered oxidizers, returns carbon dioxide and heat, and reports fire intensity. BYOND applies the resulting light, damage and movement. Tanks and surface fires use the native reaction entry point with their own timing.

Warm gas below cooler gas exchanges places through a gravity-enabled shaft. The calculation uses the logical up and down ports, including decks packed on one physical z-level. Open faces exchange thermal energy. A solid deck stops gas transfer and limits heat exchange using the upper turf's thermal conductivity. Glass windows can conduct heat across an airtight face. Closed doors and solid walls insulate. A sufficiently hot, sustained fire can eventually heat the other side of conductive plating.

The upstream equations are in [Paradise's simulation](https://github.com/ParadiseSS13/Paradise/blob/master/rust/src/milla/simulate.rs). This port uses a conservative iterative solver and Aurora's gas registry, map topology and gas reaction settings.

## Building

Run `cargo test --manifest-path rust/milla/Cargo.toml` to exercise the transport solver. DreamDaemon uses the 32-bit release library alongside the DMB.

| Host | Cargo target | Release artifact |
| --- | --- | --- |
| Windows | `i686-pc-windows-msvc` | `aurora_milla.dll` |
| Linux | `i686-unknown-linux-gnu` | `libaurora_milla.so` |

Install the target with `rustup target add <target>`, then run `cargo build --locked --release --manifest-path rust/milla/Cargo.toml --target <target>`. Copy the corresponding artifact from `rust/milla/target/<target>/release/` beside the DMB. TGS rebuilds the Linux library during precompile. The DM map unit tests cover a three-deck reservation, a rebuilt floor, a breach to space, a two-deck fire and a sealed canister.
