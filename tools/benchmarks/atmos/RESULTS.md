# Horizon timing results

Measured on 5 December 2026 with BYOND 516.1687 on Windows build 26200, AMD Ryzen 5 5600G (6 cores, 12 logical CPUs). The baseline is Aurora ZAS at `2301694103` and the port is `codex/milla-atmos` at `4bb7e441ca`. Both instrumented DM builds compiled with zero errors and the same `loop_checks` warning.

In the second quiet minute, the port used 24.6% of one logical CPU against 12.2% for ZAS. The 99th-percentile tick interval rose from 34.5 ms to 273 ms. A hull breach produced similar MILLA timings to the quiet control. A severe fire with visible flames on all three decks raised the port to 28.3% of a core and a 309 ms 99th-percentile tick interval.

All 12 server runs passed. The archive covers 28 one-minute windows, 48,156 tick intervals and 742 completed air updates.

## Cost per scenario

Each entry is the median of the per-round measurements. CPU includes all DreamDaemon threads and uses one fully occupied logical core as 100%. Atmos time is game-thread wall time per completed air update, including external MILLA synchronizations. The tick column gives the per-window 99th percentile of scheduled tick intervals. The target was 33 ms.

| Window | Engine | Runs | Process CPU | DM-thread CPU | Atmos ms/update | Atmos ms/real second | Air updates/min¹ | P99 tick |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| First quiet minute | ZAS | 6 | 12.0% | 11.8% | 4.8 | 2.4 | 30 | 47 ms |
| First quiet minute | MILLA | 6 | 20.7% | 18.8% | 262.8 | 89.3 | 20 | 225 ms |
| Second quiet minute | ZAS | 2 | 12.2% | 11.9% | 4.9 | 2.5 | 30 | 34.5 ms |
| Second quiet minute | MILLA | 2 | 24.6% | 22.0% | 287.6 | 122.2 | 25.5 | 273 ms |
| Single spark | ZAS | 2 | 10.7% | 10.5% | 6.1 | 3.0 | 30 | 56 ms |
| Single spark | MILLA | 2 | 25.1% | 22.3% | 311.5 | 132.2 | 25.5 | 308 ms |
| Hull breach | ZAS | 2 | 11.6% | 11.5% | 4.8 | 2.4 | 29.5 | 48 ms |
| Hull breach | MILLA | 2 | 24.3% | 21.7% | 292.9 | 124.2 | 25.5 | 267 ms |
| Severe stairwell fire | ZAS | 2 | 12.5% | 12.3% | 7.5 | 3.7 | 29.5 | 40 ms |
| Severe stairwell fire | MILLA | 2 | 28.3% | 25.5% | 324.8 | 138.0 | 25.5 | 309 ms |

¹ Median count per 60-second window. A half update in this column is the midpoint of the two central counts.

## Variation across rounds

The two incident runs per engine are a small sample. The entries below give the observed minimum and maximum for each window.

| Window | Engine | Process CPU | Atmos ms/update | P99 tick |
|---|---|---:|---:|---:|
| First quiet minute | ZAS | 10.9–13.7% | 4.7–5.0 | 35–64 ms |
| First quiet minute | MILLA | 19.6–21.6% | 249.6–279.9 | 214–250 ms |
| Second quiet minute | ZAS | 10.4–14.0% | 4.9–5.0 | 34–35 ms |
| Second quiet minute | MILLA | 23.7–25.4% | 286.0–289.1 | 267–280 ms |
| Single spark | ZAS | 10.5–10.9% | 6.0–6.1 | 47–65 ms |
| Single spark | MILLA | 23.5–26.7% | 283.9–339.2 | 299–318 ms |
| Hull breach | ZAS | 11.2–12.0% | 4.8–4.8 | 47–48 ms |
| Hull breach | MILLA | 24.0–24.6% | 288.6–297.2 | 266–269 ms |
| Severe stairwell fire | ZAS | 11.0–14.0% | 7.3–7.6 | 35–46 ms |
| Severe stairwell fire | MILLA | 27.7–28.9% | 322.9–326.8 | 293–324 ms |

## What happened on the decks

In both severe-fire repeats MILLA showed flames on deck three after 9 seconds. ZAS first showed deck-three flames at 50 and 55 seconds. With the ordinary spark, ZAS ignited all three decks while MILLA warmed the upper decks and sustained visible flames only on deck one.

Hotspots count visible burning tiles within the mapped stairwell. Peaks on different decks can occur at different seconds. Pressures are the three probe readings at the end of the breach window.

| Incident and engine | Repeat | Peak burning tiles, decks 1 / 2 / 3 | Peak probe temperature, decks 1 / 2 / 3 | End pressure, decks 1 / 2 / 3 |
|---|---:|---|---|---|
| Single spark, ZAS | 1 | 6 / 4 / 4 | 3548 / 3548 / 3548 K | — |
| Single spark, ZAS | 2 | 6 / 4 / 1 | 3516 / 3516 / 3516 K | — |
| Single spark, MILLA | 1 | 1 / 0 / 0 | 663 / 413 / 327 K | — |
| Single spark, MILLA | 2 | 1 / 0 / 0 | 665 / 414 / 327 K | — |
| Severe stairwell fire, ZAS | 1 | 14 / 1 / 6 | 4110 / 4110 / 4110 K | — |
| Severe stairwell fire, ZAS | 2 | 14 / 1 / 1 | 4128 / 4128 / 4128 K | — |
| Severe stairwell fire, MILLA | 1 | 31 / 24 / 8 | 4146 / 3531 / 3208 K | — |
| Severe stairwell fire, MILLA | 2 | 31 / 24 / 8 | 4145 / 3530 / 3231 K | — |
| Hull breach, ZAS | 1 | — | — | 0.0 / 0.0 / 0.0 kPa |
| Hull breach, ZAS | 2 | — | — | 0.0 / 0.0 / 0.0 kPa |
| Hull breach, MILLA | 1 | — | — | 4.6 / 10.3 / 31.5 kPa |
| Hull breach, MILLA | 2 | — | — | 5.2 / 11.6 / 35.2 kPa |

## Workload and interpretation

Each incident had two fresh rounds per engine. Every round included the complete three-deck Horizon, ordinary machinery, mob life, the master controller, and 24 scripted crew. Each severe-fire round also included an incident-free second minute as a same-age control for the standard fire and breach. The severe fire began one minute later. The servers ran sequentially. Both used the default unit-test seed and the database-free configuration. The test environment skips away sites. Random background activity can still differ between rounds.

These measurements describe early-round server simulation with moving and breathing mobs. Live clients, network traffic, player-built machinery and long-running rounds were outside the workload. The whole-process CPU and tick measurements include other game systems. Direct atmos timing covers the instrumented SSair and synchronization paths. The test does not separately attribute the cost of solving, waiting, transferring tile data or applying tile effects.

See [method and reproduction](README.md), [all phase records](results.jsonl.gz) and [per-run statistics](summarize.py).
