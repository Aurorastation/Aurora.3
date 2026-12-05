# Horizon with Rust-owned gas and batched machinery reads

On 5–6 December 2026, nine fresh Windows DreamDaemon rounds compared ZAS (2301694103), the previous worker (a803f0242a), and Rust-owned gas with effects-only DM publication (3578fe0832). Each engine had one fresh round per incident. Runs used the full three-deck Horizon, ordinary machinery, 24 scripted crew, BYOND 516.1687, and the same Ryzen 5 5600G. Timed windows lasted 60 wall seconds after startup. Previous-worker and ZAS rounds alternated by incident. The new build ran after the controls. In the raw archive, repeat 5 identifies both controls and repeat 6 identifies the new worker.

During the severe three-deck fire, game-thread atmos time was 84.3 ms/s on the previous worker, 27.6 ms/s on the new worker and 3.5 ms/s on ZAS. The new build used 19.2% of a core in DreamDaemon and 2.9% in the Rust child. Its 99th-percentile tick interval was 71.1 ms.

## Server cost

CPU is a percentage of one logical core over each window. DreamDaemon includes its native bridge. Combined CPU also includes the solver child. P99 is the 99th-percentile interval between game ticks, with a 33 ms target. The first quiet minute is a median of three rounds per engine. All other rows are individual windows.

| Window | Engine | DreamDaemon CPU | Rust child CPU | Combined CPU | P99 tick | Ticks over 100 ms | Game-thread atmos ms/s | Air frames/min |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| First quiet minute | ZAS | 13.0% | — | 13.0% | 46.1 ms | 0 | 2.5 | 29 |
| First quiet minute | Previous worker | 24.7% | 2.7% | 27.4% | 69.8 ms | 0 | 83.2 | 29 |
| First quiet minute | Rust-owned gas | 17.7% | 2.8% | 20.5% | 48.6 ms | 1 | 22.5 | 30 |
| Second quiet minute | ZAS | 10.7% | — | 10.7% | 47.8 ms | 0 | 2.4 | 30 |
| Second quiet minute | Previous worker | 20.9% | 2.7% | 23.6% | 70.0 ms | 1 | 74.4 | 29 |
| Second quiet minute | Rust-owned gas | 16.7% | 3.0% | 19.7% | 70.5 ms | 2 | 21.1 | 29 |
| Single-spark fire | ZAS | 13.0% | — | 13.0% | 46.4 ms | 1 | 3.6 | 30 |
| Single-spark fire | Previous worker | 26.1% | 3.2% | 29.3% | 70.7 ms | 0 | 96.9 | 29 |
| Single-spark fire | Rust-owned gas | 18.1% | 3.0% | 21.2% | 71.2 ms | 2 | 21.8 | 29 |
| Severe three-deck fire | ZAS | 10.4% | — | 10.4% | 47.1 ms | 0 | 3.5 | 29 |
| Severe three-deck fire | Previous worker | 23.5% | 2.8% | 26.4% | 68.9 ms | 0 | 84.3 | 29 |
| Severe three-deck fire | Rust-owned gas | 19.2% | 2.9% | 22.1% | 71.1 ms | 0 | 27.6 | 29 |
| Three-deck hull breach | ZAS | 14.1% | — | 14.1% | 46.6 ms | 1 | 2.9 | 30 |
| Three-deck hull breach | Previous worker | 24.0% | 3.1% | 27.1% | 70.8 ms | 1 | 84.6 | 29 |
| Three-deck hull breach | Rust-owned gas | 15.5% | 3.2% | 18.8% | 68.1 ms | 0 | 24.2 | 29 |

## What crossed into BYOND

Native tile results count tiles processed in committed frames, including neutral changes. Effects are the unsolicited records DM receives for wind, overlay updates or fire. A batch requests the latest gas for distinct machinery tiles seen in the preceding frame. A request can use the existing DM view if no newer native reading is available. Individual callers can also fetch a tile directly. Figures are per minute.

| Window | Native tile results | Effect records | Machinery tiles requested in batches | Batch calls |
|---|---:|---:|---:|---:|
| First quiet minute | 216,688 | 2,046 | 19,835 | 918 |
| Second quiet minute | 229,670 | 1,158 | 19,303 | 892 |
| Single-spark fire | 232,435 | 2,320 | 18,357 | 850 |
| Severe three-deck fire | 241,619 | 3,351 | 17,847 | 829 |
| Three-deck hull breach | 232,583 | 1,496 | 20,240 | 935 |

## Deck outcomes

Fire probes sampled the stairwell once per second. The deck counts are independent peaks. Pressure is the final reading one minute after opening the lower hull.

| Engine | Single-spark peak burning tiles, decks 1 / 2 / 3 | Severe peak burning tiles | Severe first flames (s) | Hull breach end pressure (kPa) |
|---|---|---|---|---|
| ZAS | 6 / 9 / 1 | 14 / 13 / 0 | 0 / 44 / none | 0.0 / 0.0 / 0.0 |
| Previous worker | 1 / 0 / 0 | 31 / 24 / 8 | 0 / 1 / 8 | 3.2 / 7.2 / 22.2 |
| Rust-owned gas | 1 / 0 / 0 | 31 / 24 / 8 | 0 / 2 / 8 | 3.2 / 7.1 / 21.9 |

Both MILLA builds reached the upper deck in eight seconds. ZAS heated all three probe locations in this severe-fire run and showed visible flames on the first two decks during the measurement window.

The benchmark measures early-round headless simulation with moving, breathing crew. A live-player or late-round workload may give different results. CPU includes all systems, while the game-thread atmos timer covers the air subsystem and on-demand pulls. Baseline ZAS counts subsystem cycles and the two Rust builds count completed publications. The counters describe the Rust-to-DM boundary. The child still sends binary simulation results to the native bridge for nonblocking reads and concurrent-edit reconciliation.

The [raw phase records](effects-results.jsonl.gz) retain each tick interval, CPU boundary reading and deck observation. See the [benchmark method](README.md) and [previous worker measurements](WORKER_RESULTS.md).
