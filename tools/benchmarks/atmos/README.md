# Horizon atmos benchmark

The [original Horizon results](RESULTS.md) compare MILLA with the revision of ZAS it replaced. The [separate-process results](WORKER_RESULTS.md) compare the Rust worker against both baselines. The [Rust-owned gas benchmark](EFFECTS_RESULTS.md) compares fresh rounds of ZAS, the previous worker, and effects-only publication. The [slow-tick profile](TICK_RESULTS.md) attributes severe-fire latency and compares the revised scheduler and effect delivery against that build.

This benchmark boots the full SCCV Horizon on Windows in a fresh DreamDaemon process for each incident. The game ticker starts a round, and the normal master controller schedules machinery, atmos and mob life. The test creates eight human mobs in primary hallways on each deck and attempts one step per mob per wall-clock second. After a 15-game-second warm-up it records 60 wall seconds of ordinary operation and 60 wall seconds from the onset of the incident. Test setup and ignition or turf replacement fall outside the timed windows.

Both engines receive the same incident in the mapped starboard stairwell. The fire test adds 8 mol of phoron to each air-permeable simulated turf in the three-deck stairwell, then applies one ignition on deck one at (115,111,1). The severe fire variant first records an additional quiet minute as a time-matched control for the ordinary fire and breach. It then delivers the same fuel at 6,000 K on deck one and room temperature upstairs, with the same single spark. The breach test replaces one hull turf at (116,110,1) with space. Each second, the test counts visible stairwell hotspots on each deck and samples gas at (115,111,1), (115,111,2) and (114,111,3). It samples the exposed tile or zone mixture. With Rust-owned gas the observer reads the last committed state of its three probes on demand.

## Metrics

- **Process CPU** is the difference in Windows user and kernel CPU time over the measurement window, including the worker threads. A value of 100% represents one logical CPU fully occupied. The DM-thread counter uses the same units. With a separate Rust worker the harness also reads its process CPU across the same window. Combined CPU adds DreamDaemon and the Rust child.
- **Atmos wall time** sums time inside SSair fire calls and resumed slices. For MILLA it also includes pending frame completions triggered by machinery, breathing or other callers outside SSair. It includes synchronous waits and work applying worker output on the game thread. Background computation that overlaps with unrelated work appears in process CPU. The separate-process build counts single-tile cache pulls outside SSair and counts a frame only when its publication finishes. Its archive also contains the number of replays due to conflicting gas withdrawals. The effects build counts native tile results, unsolicited gameplay effect rows, tile requests grouped for machinery, and batch calls. One tile may contribute in multiple frames.
- **Tick interval** is wall time between wakeups of a probe sleeping for one world tick. It measures the cadence experienced by scheduled game code. The 99th percentile is the nearest-rank statistic over the ticks in each window.

Optional per-tick profiling uses `--profile-ticks` with `prepare.py`. Each `profile` entry aligns with the same index in `ticks_us` and stores the advance in BYOND world time (deciseconds), cumulative DreamDaemon process and thread CPU (milliseconds), and microseconds inside each master-controller subsystem dispatch. The scripted walk and probe work has its own label. Work after a sleeping proc resumes outside the dispatch, engine work, and time waiting for the next tick are outside the subsystem timers. The Windows CPU counters are quantized, so use them across multiple intervals. `subsystem_cycles` counts completed subsystem firings over the window.

Print the attribution for the slowest one percent of intervals in each phase with `python tools/benchmarks/atmos/summarize.py tick-results.jsonl.gz --slow-ticks`.

## Reproduction

Use two disposable Aurora directories with the same ordinary runtime dependencies, including built TGUI bundles. Put the baseline revision in one and the port in the other, with the matching native binaries in the game directory. The configuration step replaces the test pod settings and local server configuration in each directory.

1. From a 32-bit MSVC build environment with the i686 Rust target installed, build the timing DLL with this command. Copy the DLL into the root of both checkouts.

   ~~~powershell
   rustc --edition 2021 --target i686-pc-windows-msvc -O -C target-feature=+crt-static --crate-type cdylib tools/benchmarks/atmos/cpu.rs -o bench_cpu.dll
   ~~~

2. Generate each benchmark DME using the scripts in the port checkout. The generator copies the relevant procs into the benchmark build so a production DME never includes instrumentation.

   ~~~powershell
   python tools/benchmarks/atmos/prepare.py $ZasRoot zas --configure
   python tools/benchmarks/atmos/prepare.py $MillaRoot milla --configure
   ~~~

3. In the configured Windows BYOND profile, compile `atmos.bench.test.dme` with Dream Maker from each checkout, then run the following command from the port checkout. The runner alternates engines and incident order over two repetitions and runs one server at a time. Each process writes its phase records to `data/bench-<run>.jsonl`. Use fresh directories or a new repetition number for subsequent runs.

   ~~~powershell
   ./tools/benchmarks/atmos/run.ps1 -MillaRoot $MillaRoot -ZasRoot $ZasRoot
   ~~~

4. Run `python tools/benchmarks/atmos/summarize.py` to print per-run statistics from the archived measurements. To archive a repeat, use `python tools/benchmarks/atmos/summarize.py repeat.jsonl.gz --collect "$MillaRoot/data" "$ZasRoot/data"`. Each archived JSON line is an original phase record with its run identifier added.

To reproduce the three-engine comparison, build a third disposable checkout at the previous worker revision and instrument it as `milla` as well. Run one fire, hotfire and breach round per checkout sequentially. Give the two MILLA builds distinct repeat numbers when collecting them into one archive. The generator selects each revision's instrumentation from its air subsystem source.
