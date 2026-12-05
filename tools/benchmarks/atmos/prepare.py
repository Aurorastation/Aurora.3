"""Generate the instrumented DME and, optionally, configure a disposable benchmark checkout."""
import argparse
import json
import shutil
from pathlib import Path


def instrument(root, out, dme, path, signature, replacement):
    text = (root / path).read_text()
    if text.count(signature) != 1:
        raise ValueError(f"Expected one {signature} in {path}")
    dest = out / Path(path).name
    dest.write_text(text.replace(signature, replacement))
    old_path = path.replace("/", "\\")
    new_path = str(dest.relative_to(root)).replace("/", "\\")
    if dme.count(old_path) != 1:
        raise ValueError(f"Expected one include for {path}")
    return dme.replace(old_path, new_path)


def prepare(root, engine, configure, profile_ticks=False):
    out = root / "tmp" / "atmos-benchmark"
    out.mkdir(exist_ok=True, parents=True)
    shutil.copyfile(Path(__file__).with_name("benchmark.dm"), out / "benchmark.dm")
    dme = (root / "aurorastation.dme").read_text()
    prefix = "/datum/controller/subsystem/air/"
    dme = instrument(root, out, dme, "code/controllers/subsystems/air.dm",
                     prefix + "fire(resumed", prefix + "proc/bench_original_fire(resumed")
    defines = '#define CIBUILDING\n#define CBT\n#define DEFAULT_MAP "sccv_horizon"\n'
    if profile_ticks:
        defines += "#define BENCH_PROFILE_TICKS\n"
        ignite = "var/state = queue_node.ignite(queue_node_paused)"
        dme = instrument(root, out, dme, "code/controllers/master.dm", ignite,
                         "var/profile_start = bench_tick_start()\n\t\t\t" + ignite +
                         "\n\t\t\tbench_tick_end(queue_node.name, profile_start)")
    if engine == "milla":
        defines += "#define BENCH_MILLA\n"
        path = "code/modules/atmospherics/milla.dm"
        if prefix + "proc/milla_pull(" in (root / path).read_text():
            defines += "#define BENCH_MILLA_WORKER\n"
            if "proc/milla_prefetch_machines(" in (root / path).read_text():
                defines += "#define BENCH_MILLA_EFFECTS\n"
            dme = instrument(root, out, dme, path, prefix + "proc/milla_pull(",
                             prefix + "proc/bench_original_pull(")
        else:
            dme = instrument(root, out, dme, path, prefix + "proc/milla_finish()",
                             prefix + "proc/bench_original_finish()")
    (root / "atmos.bench.test.dme").write_text(
        defines + dme + '\n#include "tmp\\atmos-benchmark\\benchmark.dm"\n'
    )
    if configure:
        config = root / "config"
        pod = config / "unit_test" / "ut_pods_configuration.json"
        pods = json.loads(pod.read_text())
        pods["benchmark"] = dict(pods["generic"], unit_test_groups=["atmos-benchmark"])
        pod.write_text(json.dumps(pods))
        (pod.parent / "identifier.txt").write_bytes(b"benchmark")
        shutil.copyfile(config / "ut" / "config-nodb.txt", config / "config.txt")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("engine", choices=["milla", "zas"])
    parser.add_argument("--configure", action="store_true",
                        help="Replace config/config.txt and unit test pod settings in this disposable checkout")
    parser.add_argument("--profile-ticks", action="store_true",
                        help="Attribute probe intervals to synchronous subsystem slices")
    args = parser.parse_args()
    prepare(args.root.resolve(), args.engine, args.configure, args.profile_ticks)
