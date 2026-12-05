# Slow ticks during the Horizon stairwell fire

The severe-fire p99 fell from 70.3 to 51.3 ms in the first comparison and from 68.6 to 51.4 ms in the repeat. Across the two severe minutes per version, the number of intervals over 60 ms fell from 132 to 3. The Rust solver and its gas state used the same native binaries throughout.

## What ran during those intervals

In each control fire the slowest one percent comprised 18 intervals. Every one advanced the simulation by one 33 ms tick. The DreamDaemon thread used an average of 33 ms of CPU in those intervals in each run. The wall interval also includes the time between scheduled wakeups. The minute-wide atmos average includes only the air subsystem and on-demand gas pulls and cannot attribute a slow tick to its caller.

| Largest measured contributor in each slow interval | Control A | Control B |
|---|---:|---:|
| Mob life | 7 | 11 |
| Machinery | 6 | 2 |
| Mob AI | 3 | 4 |
| Lighting | 1 | 1 |
| Air | 1 | 0 |

The master controller could give a newly due batch almost the entire tick. Different subsystems repeatedly used around 30–32 ms before the probe woke. The first control also spent 51.8 ms in one Air dispatch. The heaviest outlier in the second control was a 143.0 ms mob AI dispatch.

## Changes on the game thread

After initialization, the controller starts newly queued work with a 35% tick budget (about 11.6 ms at Horizon’s tick rate). A queue that stays occupied for 0.2 seconds starts gaining 15 percentage points of budget per decisecond until it reaches the existing ceiling. The existing priorities decide who gets the time. A subsystem or individual action that cannot yield can still overrun its allocation.

MILLA can also yield between individual fire, wind and overlay effects in a Rust result page. It resumes at the next tile. Replacing a turf removes that coordinate from any unread part of the current page, as well as from the native queue. Explicit synchronous frame drains still consume the outstanding work.

## Severe-fire measurements

Each row is one 60-second window on the full Horizon map with 24 moving, breathing crew. CPU is a percentage of one logical core. The tick figures are wall intervals between scheduled probe wakeups. The CPU and atmos columns are averages over the whole minute.

| Round | P95 | P99 | Maximum | Intervals >60 / >100 ms | Atmos ms/s | DreamDaemon / Rust CPU | Atmos frames |
|---|---:|---:|---:|---:|---:|---:|---:|
| Control A | 58.2 ms | 70.3 ms | 78.3 ms | 72 / 0 | 28.3 | 21.30% / 3.05% | 29 |
| Fix A | 44.6 ms | 51.3 ms | 63.4 ms | 2 / 0 | 23.3 | 19.29% / 2.97% | 30 |
| Control B | 53.1 ms | 68.6 ms | 168.1 ms | 60 / 1 | 31.0 | 22.12% / 4.97% | 29 |
| Final fix | 45.3 ms | 51.4 ms | 69.1 ms | 1 / 0 | 26.1 | 21.58% / 3.33% | 30 |

All four runs recorded 1,320 successful crew moves and peak stairwell fires of 31 / 24 / 8 tiles on decks one through three. The top deck first burned at 7–8 seconds. In the repeat, completed machinery, mob life, mob AI and lighting cycles were 29 / 29 / 29 / 253 before and 30 / 30 / 28 / 253 afterward. The longest interval in the final severe run included 38.7 ms in Air.

## Other Horizon windows

| Window | Control p99 | Revised p99 |
|---|---:|---:|
| First quiet minute, comparison A | 67.1 ms | 46.8 ms |
| First quiet minute, comparison B | 48.1 ms | 51.2 ms |
| Second quiet minute, comparison A | 70.8 ms | 51.9 ms |
| Second quiet minute, comparison B | 70.9 ms | 51.0 ms |
| Single-spark fire | 71.2 ms | 53.1 ms |
| Three-deck breach | 68.1 ms | 53.1 ms |

Quiet-round results varied. In the revised single-spark run, one timer dispatch took 201.6 ms in a 245.7 ms interval. The single-spark fire peaked at one burning tile on deck one in both versions. End-of-minute breach pressures were 3.19 / 7.09 / 21.92 kPa in the earlier control and 3.25 / 7.22 / 22.24 kPa in the rerun. Each breach completed 29 atmosphere frames.

## Gameplay verification

Dream Maker compiled the production project with zero errors and zero warnings. The benchmark build emitted the existing CI loop-check warning. All six MILLA tests passed in a separate Horizon round. In the constructed-shaft test, the upper deck reached 301.4 K with no combustion while sealed and 781.9 K with active fire after reopening. A separate test forced a result page to yield, rebuilt the middle tile, and verified that each surviving tile received its effect once and that the rebuilt tile stayed clear.

## Reading and reproducing the measurements

The six fresh headless DreamDaemon rounds ran sequentially on Windows with BYOND 516.1687 on 6 December 2026. Runs 7 and 9 use the game code from 0317898d6b. Run 8 is the first scheduler and resumable-effect build. Run 10 uses the final implementation, including invalidation of a buffered effect on turf replacement. Completed subsystem-cycle counters were added after run 7. All six runs recorded per-tick subsystem timing and CPU boundaries. They cover early-round Horizon with scripted crew. Saturated late rounds and connected-player latency were outside the measurement.

The single-spark and breach controls are the earlier worker measurements (run 6) with the original probe. The severe-fire controls above ran fresh with the same per-tick profiling as the revised build. The earlier ZAS severe-fire reference was 47.1 ms p99. [Earlier measurements](EFFECTS_RESULTS.md)

Generate the benchmark with `prepare.py --profile-ticks` as described in the [benchmark method](README.md). The [raw phase records](tick-results.jsonl.gz) include the ordered intervals, subsystem timings, process counters, crew steps and deck observations. To print the per-subsystem tail attribution, run `python tools/benchmarks/atmos/summarize.py tools/benchmarks/atmos/tick-results.jsonl.gz --slow-ticks`.
