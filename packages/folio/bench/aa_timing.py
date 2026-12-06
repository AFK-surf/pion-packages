#!/usr/bin/env python3
"""Paired A/B timing of two oracle engines over the corpus manifest (A/A when both are the same build).

    aa_timing.py --a native:/path/A --b native:/path/B --cpu 5 --px 256,1024,4096 \
                 --warmup 5 --rounds 30 [--repeat 20] --out samples.tsv
    aa_timing.py --a ... --b ... --cpu 5 --rss-only --out rss.tsv

Protocol: every (entry, size) scenario is run once per side in each round, each
run in a new process pinned to one core with `taskset -c`; the side that goes
first alternates with the round number, so the order is balanced; the first
`--warmup` rounds are recorded but flagged. The engines time themselves with a
monotonic clock (`--timing`), so process start-up is not part of the samples.

Cold start and steady state are separate measurements. Without `--repeat` a
sample is a cold process: one render per page. With `--repeat N` each process
renders its page range N times in the one instance (native process / wasm
instance): iteration 0 is the cold render, iterations 1..N-1 are steady state.
Phases recorded per run (`kind`): `compile` and `instantiate` (wasm only; not
applicable natively), `copy_in` (document into the worker), `open`, `render`
and `copy` (frame out of the worker) per page and iteration, `memory_pages`
(wasm linear memory in 64 KiB pages after each render; wasm only), plus `wall`
and `cpu` (user + system) of the whole process.

A run is only a sample if it is a valid one: both sides must exit 0, print
byte-identical stdout, cover exactly the manifest's pages with the expected
statuses (the checks of oracle_run.py) and report the same set of timed
phases. Otherwise the script stops with status 1. `--rss-only` measures the
peak resident set (kB, from wait4) of one run per scenario for both sides under
the same checks.

Output rows (TSV): round phase px id bucket side position kind page iter value status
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
from oracle_run import DEFAULT_CACHE, DEFAULT_MANIFEST, FIELDS, engine_command, entry_path, validate  # noqa: E402

HEADER = "round\tphase\tpx\tid\tbucket\tside\tposition\tkind\tpage\titer\tvalue\tstatus\n"


def engine_argv(command, cpu, px, entry, path, extra):
    pin = ["taskset", "-c", str(cpu)] if cpu >= 0 else []
    return [*pin, *command, *extra, "--px", str(px),
            "--pages", f"{entry['pages']['first']}-{entry['pages']['last']}", path]


def check_output(entry, stdout, code, what):
    """Returns {page or '-': status} for a valid run, or raises ValueError saying what is wrong."""
    if code != 0:
        raise ValueError(f"{what}: engine exited with status {code}")
    lines = [line for line in stdout.decode("utf-8", "replace").split("\n") if line.count("\t") == FIELDS - 1]
    _, problems = validate(entry, lines)
    if problems:
        raise ValueError(f"{what}: " + "; ".join(problems))
    return {line.split("\t")[1]: line.split("\t")[7] for line in lines}


def run_once(command, cpu, px, entry, path, repeat):
    extra = ["--timing"] + (["--repeat", str(repeat)] if repeat > 1 else [])
    before = resource.getrusage(resource.RUSAGE_CHILDREN)
    started = time.monotonic_ns()
    proc = subprocess.Popen(engine_argv(command, cpu, px, entry, path, extra),
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    out, err = proc.communicate()
    wall = time.monotonic_ns() - started
    after = resource.getrusage(resource.RUSAGE_CHILDREN)
    cpu_ns = int(((after.ru_utime - before.ru_utime) + (after.ru_stime - before.ru_stime)) * 1e9)
    rows = []
    for line in err.decode("utf-8", "replace").split("\n"):
        parts = line.split("\t")
        if len(parts) == 6 and parts[0] == "timing":
            rows.append((parts[2], parts[3], int(parts[4]), int(parts[5])))
    rows.append(("wall", "-", 0, wall))
    rows.append(("cpu", "-", 0, cpu_ns))
    return out, rows, proc.returncode


def peak_rss(command, cpu, px, entry, path):
    """(stdout, exit code, peak resident set in kB) of one whole run, from the kernel's per-child accounting."""
    proc = subprocess.Popen(engine_argv(command, cpu, px, entry, path, []),
                            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    out = proc.stdout.read()
    proc.stdout.close()
    _, status, usage = os.wait4(proc.pid, 0)
    code = os.waitstatus_to_exitcode(status) if hasattr(os, "waitstatus_to_exitcode") else (
        os.WEXITSTATUS(status) if os.WIFEXITED(status) else -os.WTERMSIG(status))
    proc.returncode = code
    return out, code, usage.ru_maxrss


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--a", required=True)
    parser.add_argument("--b", required=True)
    parser.add_argument("--cpu", type=int, required=True, help="core to pin to; -1 runs unpinned (tests)")
    parser.add_argument("--manifest", default=DEFAULT_MANIFEST)
    parser.add_argument("--cache", default=DEFAULT_CACHE)
    parser.add_argument("--px", default="256,1024,4096")
    parser.add_argument("--warmup", type=int, default=5)
    parser.add_argument("--rounds", type=int, default=30)
    parser.add_argument("--repeat", type=int, default=1, help="renders of the page range per process")
    parser.add_argument("--out", required=True)
    parser.add_argument("--rss-only", action="store_true", help="one run per scenario and side, peak RSS rows only")
    args = parser.parse_args()

    with open(args.manifest, encoding="utf-8") as handle:
        manifest = json.load(handle)
    manifest_dir = os.path.dirname(os.path.abspath(args.manifest))
    sides = {"A": engine_command(args.a), "B": engine_command(args.b)}
    sizes = [int(value) for value in args.px.split(",")]
    try:
        with open(args.out, "w", encoding="utf-8") as out:
            out.write(HEADER)
            if args.rss_only:
                for px in sizes:
                    for entry in manifest["entries"]:
                        path = entry_path(entry, manifest_dir, args.cache)
                        outputs = {}
                        for position, side in enumerate(("A", "B")):
                            stdout, code, rss = peak_rss(sides[side], args.cpu, px, entry, path)
                            check_output(entry, stdout, code, f"{entry['id']} px {px} side {side}")
                            outputs[side] = stdout
                            out.write(f"0\trss\t{px}\t{entry['id']}\t{entry['bucket']}\t{side}\t{position}\t"
                                      f"rss_kb\t-\t0\t{rss}\t-\n")
                        if outputs["A"] != outputs["B"]:
                            raise ValueError(f"{entry['id']} px {px}: stdout differs between A and B")
                return 0
            for round_index in range(args.warmup + args.rounds):
                phase = "warmup" if round_index < args.warmup else "measure"
                order = ("A", "B") if round_index % 2 == 0 else ("B", "A")
                load = "0"
                if os.path.exists("/proc/loadavg"):
                    with open("/proc/loadavg", encoding="ascii") as handle:
                        load = handle.read().split()[0]
                sys.stderr.write(f"round {round_index} ({phase}) order {''.join(order)} load1 {load}\n")
                out.write(f"{round_index}\t{phase}\t0\t-\t-\t-\t0\tload1_x100\t-\t0\t{int(float(load) * 100)}\t-\n")
                for px in sizes:
                    for entry in manifest["entries"]:
                        path = entry_path(entry, manifest_dir, args.cache)
                        outputs, keys = {}, {}
                        for position, side in enumerate(order):
                            stdout, rows, code = run_once(sides[side], args.cpu, px, entry, path, args.repeat)
                            statuses = check_output(entry, stdout, code, f"{entry['id']} px {px} side {side}")
                            document = statuses.get("-", "ok")
                            outputs[side] = stdout
                            keys[side] = set()
                            for kind, page, iteration, value in rows:
                                status = statuses.get(page, document)
                                if kind not in ("wall", "cpu"):
                                    keys[side].add((kind, page, iteration, status))
                                out.write(f"{round_index}\t{phase}\t{px}\t{entry['id']}\t{entry['bucket']}\t{side}\t"
                                          f"{position}\t{kind}\t{page}\t{iteration}\t{value}\t{status}\n")
                        if outputs["A"] != outputs["B"]:
                            raise ValueError(f"{entry['id']} px {px}: stdout differs between A and B")
                        if keys["A"] != keys["B"]:
                            raise ValueError(f"{entry['id']} px {px}: A and B timed different phases: "
                                             f"{sorted(keys['A'] ^ keys['B'])[:4]}")
                out.flush()
    except ValueError as error:
        sys.stderr.write(f"aa_timing: invalid run, stopping: {error}\n")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
