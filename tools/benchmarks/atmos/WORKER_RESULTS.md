# Horizon with a separate Rust solver process

On the same Ryzen 5 5600G and Windows build 26200, BYOND 516.1687 ran three fresh rounds with the worker implementation at `39d8be11ee` on 5 December 2026. Each round had 24 scripted crew, normal machinery and the established starboard stairwell scenario. One round covered each incident. The severe-fire round included an extra quiet minute at the same round age as the breach and standard fire.

The comparison uses archived measurements from the same workstation for ZAS at `2301694103` and the original MILLA port at `4bb7e441ca`. There were two baseline runs per incident per engine. Results are medians across each available set of rounds. These are early-round simulation measurements without connected players.

During the severe fire the 99th-percentile tick interval fell from 308.8 to 65.7 ms and completed air updates rose from 25.5 to 29 per minute. Combined CPU fell from 28.3% to 26.1% of one core. The new handoff and process isolation were measured together. This comparison cannot assign a share of the improvement to either change individually.

## Server latency and CPU

The tick target was 33 ms. Process CPU includes all threads and is expressed as a percentage of one logical core. The bridge I/O thread counts toward DreamDaemon. The child column measures the Rust solver executable directly using Windows process CPU counters. The earlier Rust thread is already included in the previous MILLA process total.

| Window | Engine | Rounds | DreamDaemon CPU | Rust child CPU | Combined CPU | P99 tick interval | Ticks over 100 ms per minute |
|---|---|---:|---:|---:|---:|---:|---:|
| First quiet minute | ZAS | 6 | 12.0% | — | 12.0% | 47.0 ms | 0 |
| First quiet minute | Previous MILLA | 6 | 20.7% | — | 20.7% | 225.4 ms | 21 |
| First quiet minute | Worker process | 3 | 20.4% | 2.7% | 23.1% | 46.9 ms | 0 |
| Second quiet minute | ZAS | 2 | 12.2% | — | 12.2% | 34.5 ms | 1 |
| Second quiet minute | Previous MILLA | 2 | 24.6% | — | 24.6% | 273.3 ms | 26 |
| Second quiet minute | Worker process | 1 | 21.1% | 3.0% | 24.2% | 64.4 ms | 1 |
| Standard fire | ZAS | 2 | 10.7% | — | 10.7% | 55.9 ms | 0.5 |
| Standard fire | Previous MILLA | 2 | 25.1% | — | 25.1% | 308.3 ms | 25.5 |
| Standard fire | Worker process | 1 | 22.2% | 3.3% | 25.6% | 47.1 ms | 1 |
| Severe three-deck fire | ZAS | 2 | 12.5% | — | 12.5% | 40.1 ms | 0 |
| Severe three-deck fire | Previous MILLA | 2 | 28.3% | — | 28.3% | 308.8 ms | 25 |
| Severe three-deck fire | Worker process | 1 | 23.1% | 3.0% | 26.1% | 65.7 ms | 0 |
| Three-deck hull breach | ZAS | 2 | 11.6% | — | 11.6% | 47.6 ms | 0 |
| Three-deck hull breach | Previous MILLA | 2 | 24.3% | — | 24.3% | 267.2 ms | 25.5 |
| Three-deck hull breach | Worker process | 1 | 21.4% | 2.6% | 24.0% | 47.5 ms | 1 |

A small background warehouse explosion occurred in the first minute of the standard-fire round. The three stairwell probes stayed at normal pressure during that minute. The second quiet minute in the severe-fire round had no logged explosion and provides the incident-free, same-age control for the standard fire and breach.

## Atmos work and throughput

Game-thread wall time includes the air subsystem and any pending frame completion or single-tile fetch performed by other game code. The worker implementation counts completed publications, including across resumed scheduler slices. Summed work per update can span several ticks.

| Window | Engine | Game-thread ms per air update | Game-thread ms per real second | Completed air updates per minute |
|---|---|---:|---:|---:|
| First quiet minute | ZAS | 4.8 | 2.4 | 30 |
| First quiet minute | Previous MILLA | 262.8 | 89.3 | 20 |
| First quiet minute | Worker process | 153.3 | 74.1 | 29 |
| Second quiet minute | ZAS | 4.9 | 2.5 | 30 |
| Second quiet minute | Previous MILLA | 287.6 | 122.2 | 25.5 |
| Second quiet minute | Worker process | 162.4 | 81.2 | 30 |
| Standard fire | ZAS | 6.1 | 3.0 | 30 |
| Standard fire | Previous MILLA | 311.5 | 132.2 | 25.5 |
| Standard fire | Worker process | 191.4 | 92.5 | 29 |
| Severe three-deck fire | ZAS | 7.5 | 3.7 | 29.5 |
| Severe three-deck fire | Previous MILLA | 324.8 | 138.0 | 25.5 |
| Severe three-deck fire | Worker process | 175.6 | 84.8 | 29 |
| Three-deck hull breach | ZAS | 4.8 | 2.4 | 29.5 |
| Three-deck hull breach | Previous MILLA | 292.9 | 124.2 | 25.5 |
| Three-deck hull breach | Worker process | 151.7 | 73.3 | 29 |

## What happened in the worker rounds

- The bottom-deck breach left decks one through three at 3.2, 7.1, 21.9 kPa after one minute. All three started at 101.3 kPa.
- Standard fire had peak visible hotspot counts of 1 / 0 / 0 on decks one through three. First visible flame by deck occurred at 0 / none / none seconds, sampled once per second.
- Severe three-deck fire had peak visible hotspot counts of 31 / 24 / 8 on decks one through three. First visible flame by deck occurred at 0 / 2 / 8 seconds, sampled once per second.

The new sample contains 12,544 tick intervals and 205 completed air frames across 7 one-minute windows. There were 0 frame replays due to overlapping withdrawals.

The [archived worker records](worker-results.jsonl.gz) contain each tick interval, CPU boundary reading and per-deck observation. Run `python tools/benchmarks/atmos/summarize.py tools/benchmarks/atmos/worker-results.jsonl.gz` to print the individual measurements. See the [benchmark method](README.md) and [original comparison](RESULTS.md).
