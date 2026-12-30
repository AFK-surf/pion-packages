#!/usr/bin/env python3
"""Paired A/B timing of two oracle engines over the corpus manifest (A/A when both are the same build).

    aa_timing.py --a native:/path/A --b native:/path/B --cpu 5 --px 256,1024,4096 \
                 --warmup 5 --rounds 30 [--repeat 20] [--wasm-tier steady] --out samples.tsv
    aa_timing.py --a ... --b ... --cpu 5 --rss-only --out rss.tsv

Protocol: every (entry, size) scenario is run once per side in each round, each
run in a new process pinned to one core with `taskset -c`; the side that goes
first alternates with the round number, so the order is balanced; the first
`--warmup` rounds are recorded but flagged. The engines time themselves with a
monotonic clock (`--timing`), so process start-up is not part of the samples.

Cold start and steady state are separate measurements. Without `--repeat` a
sample is a cold process: one render per page. With `--repeat N` each process
renders its page range N times in the one instance (native process / wasm
instance): iteration 0 is the cold render, later iterations are steady state
(for Wasm32, use `--repeat >= 8` so `aa_stats.py` discards iterations 0..1 to
skip V8's Liftoff->TurboFan tier-up jitter, and `--wasm-tier steady` to pass
`--no-liftoff` for pure TurboFan steady state).
Phases recorded per run (`kind`): `compile` and `instantiate` (wasm only; not
applicable natively), `copy_in` (document into the worker), `open`, `render`
and `copy` (frame out of the worker) per page and iteration, `memory_pages`
(wasm linear memory in 64 KiB pages after each render; wasm only), plus `wall`
and `cpu` (user + system) of the whole process.

A run is only a sample if it is exactly the expected one (expected.py, the
validation path shared by all drivers): the engine exits 0; its page lines are
the manifest's key set with the expected statuses; its timing lines are exactly
the phases of its engine kind for every document, page and iteration
0..repeat-1, each once, each a positive integer; and both sides print
byte-identical stdout. Anything else stops the script with status 1, also when
both sides are wrong in the same way. `--rss-only` measures the peak resident
set (kB, from wait4) of one run per scenario for both sides under the same
checks.

The output file starts with a `#plan` line (the expected work as JSON), from
which aa_stats.py rebuilds the exact expected rows, then a header and the rows:
round phase px id bucket side position kind page iter value status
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
import expected  # noqa: E402
from oracle_run import DEFAULT_CACHE, DEFAULT_MANIFEST, engine_command, entry_path  # noqa: E402


WASM_TIER_FLAGS = {
    "default": (),
    "steady": ("--no-liftoff",),
    "liftoff": ("--liftoff-only",),
}


def side_command(spec, wasm_tier="default"):
    """Builds the engine command for `spec`, injecting V8 tier flags for `wasm:` engines."""
    command = engine_command(spec)
    if expected.engine_kind(spec) == "wasm":
        flags = WASM_TIER_FLAGS[wasm_tier]
        if flags:
            return [command[0], *flags, *command[1:]]
    return command


def engine_argv(command, cpu, px, entry, path, extra):
    pin = ["taskset", "-c", str(cpu)] if cpu >= 0 else []
    return [*pin, *command, *extra, "--px", str(px),
            "--pages", f"{entry['pages']['first']}-{entry['pages']['last']}", path]


def checked(kind, entry, stdout, stderr, code, repeat, what):
    """The run's (page lines, timings) if it is exactly the expected run; raises ValueError otherwise."""
    lines, timings, problems = expected.check_run(
        kind, entry, stdout.decode("utf-8", "replace"),
        None if stderr is None else stderr.decode("utf-8", "replace"), code, repeat)
    if problems:
        raise ValueError(f"{what}: " + "; ".join(problems[:6])
                         + (f"; and {len(problems) - 6} more" if len(problems) > 6 else ""))
    return lines, timings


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
    return out, err, proc.returncode, wall, cpu_ns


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
    parser.add_argument("--wasm-tier", choices=tuple(WASM_TIER_FLAGS), default="default",
                        help="V8 Wasm compiler tier for wasm: engines (steady=--no-liftoff, liftoff=--liftoff-only)")
    parser.add_argument("--out", required=True)
    parser.add_argument("--rss-only", action="store_true", help="one run per scenario and side, peak RSS rows only")
    args = parser.parse_args()

    with open(args.manifest, encoding="utf-8") as handle:
        manifest = json.load(handle)
    manifest_dir = os.path.dirname(os.path.abspath(args.manifest))
    if args.repeat < 1 or args.rounds < 0 or args.warmup < 0:
        parser.error("--repeat must be at least 1; --rounds and --warmup cannot be negative")
    try:
        sides = {"A": side_command(args.a, args.wasm_tier), "B": side_command(args.b, args.wasm_tier)}
        kinds = {"A": expected.engine_kind(args.a), "B": expected.engine_kind(args.b)}
        sizes = expected.plan_sizes(args.px)
        expected.check_manifest(manifest)
    except ValueError as error:
        parser.error(str(error))
    plan = expected.sample_plan(manifest, kinds, sizes, args.warmup, args.rounds, args.repeat,
                                "rss" if args.rss_only else "timing")
    if "wasm" in kinds.values() and args.wasm_tier != "default":
        plan["wasm_tier"] = args.wasm_tier
    wanted = expected.expected_rows(plan)
    written = {}

    def write(out, key, position, value):
        problems = []
        if key not in wanted or not expected.insert(written, key, value, problems, "row"):
            raise ValueError(f"internal error: row {expected.key_text(key)} is not an expected new row")
        round_index, px, ident, side, kind, page, iteration = key
        phase, bucket, status = wanted[key]
        out.write(f"{round_index}\t{phase}\t{px}\t{ident}\t{bucket}\t{side}\t{position}\t{kind}\t{page}\t"
                  f"{iteration}\t{value}\t{status}\n")

    try:
        with open(args.out, "w", encoding="utf-8") as out:
            out.write("#plan " + json.dumps(plan, sort_keys=True) + "\n")
            out.write("\t".join(expected.SAMPLE_COLUMNS) + "\n")
            if args.rss_only:
                for px in sizes:
                    for entry in manifest["entries"]:
                        path = entry_path(entry, manifest_dir, args.cache)
                        outputs = {}
                        for position, side in enumerate(expected.SIDES):
                            stdout, code, rss = peak_rss(sides[side], args.cpu, px, entry, path)
                            checked(kinds[side], entry, stdout, None, code, 1, f"{entry['id']} px {px} side {side}")
                            outputs[side] = stdout
                            write(out, (0, px, entry["id"], side, "rss_kb", expected.DOCUMENT, 0), position, rss)
                        if outputs["A"] != outputs["B"]:
                            raise ValueError(f"{entry['id']} px {px}: stdout differs between A and B")
            else:
                for round_index in range(args.warmup + args.rounds):
                    phase = "warmup" if round_index < args.warmup else "measure"
                    order = ("A", "B") if round_index % 2 == 0 else ("B", "A")
                    load = "0"
                    if os.path.exists("/proc/loadavg"):
                        with open("/proc/loadavg", encoding="ascii") as handle:
                            load = handle.read().split()[0]
                    sys.stderr.write(f"round {round_index} ({phase}) order {''.join(order)} load1 {load}\n")
                    write(out, (round_index, 0, expected.DOCUMENT, expected.DOCUMENT, "load1_x100",
                                expected.DOCUMENT, 0), 0, int(float(load) * 100))
                    for px in sizes:
                        for entry in manifest["entries"]:
                            path = entry_path(entry, manifest_dir, args.cache)
                            outputs = {}
                            for position, side in enumerate(order):
                                stdout, stderr, code, wall, cpu_ns = run_once(
                                    sides[side], args.cpu, px, entry, path, args.repeat)
                                _, timings = checked(kinds[side], entry, stdout, stderr, code, args.repeat,
                                                     f"{entry['id']} px {px} side {side}")
                                outputs[side] = stdout
                                timings[("wall", expected.DOCUMENT, 0)] = wall
                                timings[("cpu", expected.DOCUMENT, 0)] = cpu_ns
                                for (kind, page, iteration), value in sorted(timings.items(), key=str):
                                    write(out, (round_index, px, entry["id"], side, kind, page, iteration),
                                          position, value)
                            if outputs["A"] != outputs["B"]:
                                raise ValueError(f"{entry['id']} px {px}: stdout differs between A and B")
                    out.flush()
            missing = [key for key in wanted if key not in written]
            if missing:
                raise ValueError(f"internal error: {len(missing)} expected rows were not written")
    except ValueError as error:
        sys.stderr.write(f"aa_timing: invalid run, stopping: {error}\n")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
