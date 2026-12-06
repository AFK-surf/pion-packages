#!/usr/bin/env python3
"""Paired A/B timing of two oracle engines over the corpus manifest (A/A when both are the same build).

    aa_timing.py --a native:/path/A --b native:/path/B --cpu 5 --px 256,1024,4096 \
                 --warmup 5 --rounds 30 --out samples.tsv

Protocol: every (entry, size) scenario is run once per side in each round, each
run in a new process pinned to one core with `taskset -c`; the side that goes
first alternates with the round number, so the order is balanced; the first
`--warmup` rounds are recorded but flagged. The engines time themselves with a
monotonic clock (`--timing`), so process start-up is not part of the samples.
The stdout of both sides must be byte-identical in every run or the script
stops (an A/B comparison of different output is not a benchmark).

Output rows (TSV): round phase px id bucket side position kind page ns maxrss_kb
  kind = open | render (one row per page) | wall (whole process) | cpu (whole process, user+sys)
Zero dependencies (Python 3.8+, Linux for taskset and wait4).
"""
import argparse
import json
import os
import resource
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from oracle_run import DEFAULT_CACHE, DEFAULT_MANIFEST, engine_command, entry_path  # noqa: E402


def run_once(command, cpu, px, entry, path):
    argv = ["taskset", "-c", str(cpu), *command, "--timing", "--px", str(px),
            "--pages", f"{entry['pages']['first']}-{entry['pages']['last']}", path]
    before = resource.getrusage(resource.RUSAGE_CHILDREN)
    started = time.monotonic_ns()
    proc = subprocess.Popen(argv, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    out, err = proc.communicate()
    wall = time.monotonic_ns() - started
    after = resource.getrusage(resource.RUSAGE_CHILDREN)
    cpu = int(((after.ru_utime - before.ru_utime) + (after.ru_stime - before.ru_stime)) * 1e9)
    rows = []
    for line in err.decode("utf-8", "replace").split("\n"):
        parts = line.split("\t")
        if len(parts) == 6 and parts[0] == "timing":
            rows.append((parts[2], parts[3], int(parts[5])))
    rows.append(("wall", "-", wall))
    rows.append(("cpu", "-", cpu))
    return out, rows, proc.returncode


def peak_rss_kb(command, cpu, px, entry, path):
    """Peak resident set of one whole run, from the kernel's per-child accounting (wait4)."""
    argv = ["taskset", "-c", str(cpu), *command, "--px", str(px),
            "--pages", f"{entry['pages']['first']}-{entry['pages']['last']}", path]
    proc = subprocess.Popen(argv, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    _, status, usage = os.wait4(proc.pid, 0)
    proc.returncode = status
    return usage.ru_maxrss


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--a", required=True)
    parser.add_argument("--b", required=True)
    parser.add_argument("--cpu", type=int, required=True)
    parser.add_argument("--manifest", default=DEFAULT_MANIFEST)
    parser.add_argument("--cache", default=DEFAULT_CACHE)
    parser.add_argument("--px", default="256,1024,4096")
    parser.add_argument("--warmup", type=int, default=5)
    parser.add_argument("--rounds", type=int, default=30)
    parser.add_argument("--out", required=True)
    parser.add_argument("--rss-only", action="store_true", help="one run per scenario, peak RSS rows only")
    args = parser.parse_args()

    with open(args.manifest, encoding="utf-8") as handle:
        manifest = json.load(handle)
    manifest_dir = os.path.dirname(os.path.abspath(args.manifest))
    sides = {"A": engine_command(args.a), "B": engine_command(args.b)}
    sizes = [int(value) for value in args.px.split(",")]
    with open(args.out, "w", encoding="utf-8") as out:
        out.write("round\tphase\tpx\tid\tbucket\tside\tposition\tkind\tpage\tns\tmaxrss_kb\n")
        if args.rss_only:
            for px in sizes:
                for entry in manifest["entries"]:
                    path = entry_path(entry, manifest_dir, args.cache)
                    rss = peak_rss_kb(sides["A"], args.cpu, px, entry, path)
                    out.write(f"0\trss\t{px}\t{entry['id']}\t{entry['bucket']}\tA\t0\trss\t-\t0\t{rss}\n")
            return 0
        for round_index in range(args.warmup + args.rounds):
            phase = "warmup" if round_index < args.warmup else "measure"
            order = ("A", "B") if round_index % 2 == 0 else ("B", "A")
            with open("/proc/loadavg", encoding="ascii") as handle:
                load = handle.read().split()[0]
            sys.stderr.write(f"round {round_index} ({phase}) order {''.join(order)} load1 {load}\n")
            out.write(f"{round_index}\t{phase}\t0\t-\t-\t-\t0\tload1_x100\t-\t{int(float(load) * 100)}\t0\n")
            for px in sizes:
                for entry in manifest["entries"]:
                    path = entry_path(entry, manifest_dir, args.cache)
                    outputs = {}
                    for position, side in enumerate(order):
                        stdout, rows, code = run_once(sides[side], args.cpu, px, entry, path)
                        outputs[side] = (stdout, code)
                        for kind, page, ns in rows:
                            out.write(f"{round_index}\t{phase}\t{px}\t{entry['id']}\t{entry['bucket']}\t"
                                      f"{side}\t{position}\t{kind}\t{page}\t{ns}\t0\n")
                    if outputs["A"] != outputs["B"] or outputs["A"][1] != 0:
                        sys.stderr.write(f"engine failed or stdout differs between A and B: {entry['id']} px {px} "
                                         f"(exit codes {outputs['A'][1]} / {outputs['B'][1]})\n")
                        return 1
            out.flush()
    return 0


if __name__ == "__main__":
    sys.exit(main())
