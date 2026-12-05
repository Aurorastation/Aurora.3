"""Print per-round CPU, tick timing, and deck outcomes from archived measurements."""
import argparse
import csv
import gzip
import json
import math
import sys
from collections import Counter
from pathlib import Path


def percentile(values, fraction):
    """Nearest-rank percentile."""
    return sorted(values)[math.ceil(fraction * len(values)) - 1]


def summarize(row):
    duration = row["duration_us"] / 1e6
    cpu_start = list(map(float, row["cpu_begin_ms"].split()))
    cpu_end = list(map(float, row["cpu_end_ms"].split()))
    assert all(b >= a >= 0 for a, b in zip(cpu_start, cpu_end))
    cpu, dm = [(b - a) / (10 * duration) for a, b in zip(cpu_start, cpu_end)]
    assert len(cpu_start) == len(cpu_end) == 2 and cpu > 0
    worker = 0.0
    if "worker_cpu_begin_ms" in row:
        start, end = float(row["worker_cpu_begin_ms"]), float(row["worker_cpu_end_ms"])
        if not 0 <= start <= end:
            raise ValueError("Invalid Rust process CPU counter")
        worker = (end - start) / (10 * duration)
    ticks = [t / 1000 for t in row["ticks_us"]]
    samples = row["deck_samples"]
    frames = row["air_frames"]

    def deck_stat(key, fn):
        return "/".join(f"{fn(s[key][i] for s in samples):.1f}" for i in range(3))

    result = {
        "run": row["run"], "phase": row["phase"], "seconds": round(duration, 2),
        "cpu_pct_core": round(cpu, 2), "dm_thread_pct_core": round(dm, 2),
        "worker_pct_core": round(worker, 2), "combined_pct_core": round(cpu + worker, 2),
        "retries": row.get("retries", 0),
        "air_ms_per_frame": round(row["air_us"] / 1000 / frames, 3),
        "air_ms_per_second": round(row["air_us"] / 1000 / duration, 3),
        "air_frames": frames, "tick_samples": len(ticks),
        "tick_p50_ms": round(percentile(ticks, .50), 2),
        "tick_p95_ms": round(percentile(ticks, .95), 2),
        "tick_p99_ms": round(percentile(ticks, .99), 2),
        "tick_max_ms": round(max(ticks), 2),
        "crew_steps": row["crew_steps"], "stair_tiles": row["stair_tiles"],
        "peak_flame_tiles_d1_d2_d3": deck_stat("fires", max),
        "peak_K_d1_d2_d3": deck_stat("k", max), "min_kPa_d1_d2_d3": deck_stat("p", min),
    }

    for key in ("native_tiles", "effects", "machine_tiles", "machine_batches"):
        if key in row:
            result[key] = row[key]
    return result


def slow_tick_profile(row):
    """Attribute the slowest one percent of probe intervals to synchronous work."""
    ticks = row["ticks_us"]
    profile = row.get("profile")
    if profile is None or len(profile) != len(ticks):
        raise ValueError(f"Incomplete profile for {row['run']} {row['phase']}")
    threshold = percentile(ticks, .99)
    work = Counter()
    leaders = Counter()
    count = 0
    for tick, (_, _, slices) in zip(ticks, profile):
        if tick < threshold:
            continue
        count += 1
        # BYOND encodes an empty associative list as [].
        work.update(dict(slices))
        if slices:
            leaders[max(slices, key=slices.get)] += 1
    for name, elapsed in work.most_common():
        yield {
            "run": row["run"], "phase": row["phase"], "p99_ms": threshold / 1000,
            "tail_intervals": count, "subsystem": name, "led_intervals": leaders[name],
            "mean_ms_per_tail_interval": round(elapsed / count / 1000, 3),
        }


def collect(directories, archive):
    lines = []
    seen = set()
    for directory in directories:
        for path in sorted(directory.glob("bench-*.jsonl")):
            run = path.stem.removeprefix("bench-")
            phases = [json.loads(line) for line in path.read_text().splitlines()]
            incident = run.split("-")[1]
            expected = ["normal", "normal_late", "hotfire"] if incident == "hotfire" else ["normal", incident]
            if run in seen or [row["phase"] for row in phases] != expected:
                raise ValueError(f"Duplicate run or incomplete phase records in {path}")
            seen.add(run)
            for row in phases:
                row["run"] = run
                lines.append(json.dumps(row, separators=(",", ":")))
    if not lines:
        raise ValueError("No completed measurements")
    archive.write_bytes(gzip.compress(("\n".join(lines) + "\n").encode(), mtime=0))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path, nargs="?", default=Path(__file__).with_name("results.jsonl.gz"))
    parser.add_argument("--collect", type=Path, nargs="+", metavar="DATA_DIR",
                        help="Gather phase records from these data directories into the named archive first")
    parser.add_argument("--slow-ticks", action="store_true",
                        help="Show subsystem attribution for each phase's slowest one percent (requires --profile-ticks data)")
    args = parser.parse_args()
    if args.collect:
        collect(args.collect, args.archive)
    with gzip.open(args.archive, "rt", encoding="utf8") as f:
        records = (json.loads(line) for line in f)
        if args.slow_ticks:
            rows = [entry for record in records for entry in slow_tick_profile(record)]
        else:
            rows = [summarize(record) for record in records]
    fields = dict.fromkeys(key for row in rows for key in row)
    writer = csv.DictWriter(sys.stdout, fieldnames=fields)
    writer.writeheader()
    writer.writerows(rows)
