#!/usr/bin/env python3
"""Summarizes aa_timing.py samples: per bucket and size, absolute times and the paired A/B ratio.

    aa_stats.py samples.tsv[.gz] [--pages pages.tsv] [--steady-start N] > summary.md

Before anything is aggregated the file is checked exactly (expected.py, the
validation path shared by all drivers): its `#plan` line says what was to be
measured; every expected row (round, size, document, side, phase, page,
iteration) must be there once, with its status, bucket and a valid value, and
no other row may be there. A file where one side has a row twice, lacks one,
measured another document, another size or another iteration count, or carries
a zero, negative or non-numeric value is an error (exit status 1), never a
ratio.

For each cell (bucket x size, plus ALL per size) over the measured rounds:
  total p50 / p95   bucket total per round, side A, in ms
  CV                coefficient of variation of that total across rounds
  ratio             geometric mean over rounds of total_A / total_B (paired by round)
  UB95 / LB95       one-sided 95% bounds of that mean (Student t on the log ratios)
  eps               max(UB95 - 1, 1 - LB95): the smallest tolerance this run could have resolved
  pair sd           standard deviation of the per-round log ratio, in percent
One table per metric that has data: cold render (iteration 0), steady-state
render (iterations 1.. for native, or iterations 2.. for wasm with repeat >= 8
to skip V8 Liftoff->TurboFan tier-up, overridable via `--steady-start`), open,
copy in, frame copy, compile, instantiate (wasm only) and whole-process CPU time. Wasm
linear-memory high-water marks and peak RSS are listed when present. `--pages`
writes per-page p50/p95 (side A), cold and steady separately.
Zero dependencies (Python 3.8+).
"""
import argparse
import collections
import gzip
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import expected  # noqa: E402

METRICS = [
    ("render_cold", "Render, cold (iteration 0; sum over the bucket's pages, per round)"),
    ("render_steady", "Render, steady state (iterations 1..; sum over the bucket's pages and iterations, per round)"),
    ("open", "Open (sum over the bucket's documents, per round)"),
    ("copy_in", "Copy of the document into the worker (per round)"),
    ("copy", "Copy of the frames out of the worker (all iterations, per round)"),
    ("compile", "Wasm compile (per round; not applicable natively)"),
    ("instantiate", "Wasm instantiate (per round; not applicable natively)"),
    ("cpu", "Process CPU time, user + system, whole process including start-up (per round)"),
]
def quantile(values, q):
    ordered = sorted(values)
    if not ordered:
        return float("nan")
    position = (len(ordered) - 1) * q
    low = int(math.floor(position))
    high = min(low + 1, len(ordered) - 1)
    return ordered[low] + (ordered[high] - ordered[low]) * (position - low)


def t_quantile_95(dof):
    """One-sided 95% Student t quantile (Cornish-Fisher expansion; exact to 3 digits for dof >= 5)."""
    z = 1.6448536269514722
    g1 = (z ** 3 + z) / 4
    g2 = (5 * z ** 5 + 16 * z ** 3 + 3 * z) / 96
    g3 = (3 * z ** 7 + 19 * z ** 5 + 17 * z ** 3 - 15 * z) / 384
    return z + g1 / dof + g2 / dof ** 2 + g3 / dof ** 3


def paired(total_a, total_b):
    if set(total_a) != set(total_b):
        raise ValueError("sides A and B have totals for different rounds")
    rounds = sorted(total_a)
    if len(rounds) < 2:
        return None
    if any(total_a[r] <= 0 or total_b[r] <= 0 for r in rounds):
        return {"n": len(rounds), "zero": sum(1 for r in rounds if total_a[r] <= 0 or total_b[r] <= 0)}
    logs = [math.log(total_a[r] / total_b[r]) for r in rounds]
    n = len(logs)
    mean = sum(logs) / n
    sd = math.sqrt(sum((value - mean) ** 2 for value in logs) / (n - 1))
    half = t_quantile_95(n - 1) * sd / math.sqrt(n)
    a_values = [total_a[r] for r in rounds]
    a_mean = sum(a_values) / len(a_values)
    a_sd = math.sqrt(sum((value - a_mean) ** 2 for value in a_values) / (len(a_values) - 1))
    upper, lower = math.exp(mean + half), math.exp(mean - half)
    return {
        "n": n, "p50": quantile(a_values, 0.5) / 1e6, "p95": quantile(a_values, 0.95) / 1e6,
        "cv": a_sd / a_mean * 100 if a_mean else float("nan"),
        "ratio": math.exp(mean), "ub": upper, "lb": lower, "eps": max(upper - 1, 1 - lower),
        "sd": sd * 100, "worst": max(abs(math.exp(value) - 1) for value in logs) * 100,
    }


def table(title, cells, order):
    rows = [(key, paired(cells[key]["A"], cells[key]["B"])) for key in order if key in cells]
    rows = [(key, stats) for key, stats in rows if stats is not None]
    if not rows:
        return
    print(f"\n### {title}\n")
    print("| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |")
    print("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
    for key, stats in rows:
        if "zero" in stats:  # never dropped silently: a zero total has no ratio
            print(f"| {key[0]} | {key[1]} | {stats['n']} | no ratio: the total is zero in {stats['zero']} round(s) "
                  "| | | | | | | | |")
            continue
        print(f"| {key[0]} | {key[1]} | {stats['n']} | {stats['p50']:.3f} | {stats['p95']:.3f} | {stats['cv']:.2f} | "
              f"{stats['ratio']:.4f} | {stats['lb']:.4f} | {stats['ub']:.4f} | {stats['eps'] * 100:.2f} | "
              f"{stats['sd']:.2f} | {stats['worst']:.2f} |")


def steady_start_iter(plan, override=None):
    """First iteration included in steady-state render statistics."""
    if override is not None:
        return override
    if "wasm" in plan.get("kinds", {}).values() and plan.get("repeat", 1) >= 8:
        return 2
    return 1


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("samples", help="sample TSV produced by aa_timing.py")
    parser.add_argument("--pages", default=None, help="optional per-page summary TSV output path")
    parser.add_argument("--steady-start", type=int, default=None,
                        help="first iteration included in render_steady (default: 2 for wasm with repeat >= 8, else 1)")
    args = parser.parse_args()
    if args.steady_start is not None and args.steady_start < 1:
        parser.error("--steady-start must be at least 1")
    pages_out = args.pages
    opener = gzip.open if args.samples.endswith(".gz") else open
    with opener(args.samples, "rt", encoding="utf-8") as handle:
        first = handle.readline()
        header = handle.readline().rstrip("\n").split("\t")
        body = handle.readlines()
    if not first.startswith("#plan ") or header != expected.SAMPLE_COLUMNS:
        sys.stderr.write("aa_stats: not an aa_timing.py file of this version (no #plan line or other columns)\n")
        return 1
    try:
        plan = json.loads(first[len("#plan "):])
        wanted = expected.expected_rows(plan)
        accepted, problems = expected.parse_rows(body, plan)
    except (ValueError, KeyError, TypeError) as error:
        sys.stderr.write(f"aa_stats: unusable #plan line: {error}\n")
        return 1
    if problems:
        for problem in problems[:10]:
            sys.stderr.write(f"aa_stats: {problem}\n")
        sys.stderr.write(f"aa_stats: {len(problems)} problem(s): the file is not the planned measurement; "
                         "no statistics computed\n")
        return 1

    new = lambda: {"A": collections.Counter(), "B": collections.Counter()}  # noqa: E731
    metrics = {name: collections.defaultdict(new) for name, _title in METRICS}
    per_page = collections.defaultdict(list)
    memory = collections.Counter()
    rss = {}
    loads = []
    sizes = list(plan["px"])
    buckets = list(dict.fromkeys(entry["bucket"] for entry in plan["entries"]))
    steady_start = steady_start_iter(plan, args.steady_start)
    for (rnd, px, ident, side, kind, page, iteration), value in accepted.items():
        phase, bucket, _status = wanted[(rnd, px, ident, side, kind, page, iteration)]
        if kind == "load1_x100":
            loads.append(value / 100)
        elif kind == "rss_kb":
            rss[(bucket, px, side)] = max(rss.get((bucket, px, side), 0), value)
        elif phase != "measure":
            continue
        elif kind == "memory_pages":
            memory[(bucket, px, side)] = max(memory[(bucket, px, side)], value)
        else:
            name = kind
            if kind == "render":
                if iteration == 0:
                    name = "render_cold"
                    if side == "A":
                        per_page[(px, ident, page, "cold")].append(value)
                elif iteration >= steady_start:
                    name = "render_steady"
                    if side == "A":
                        per_page[(px, ident, page, "steady")].append(value)
                else:
                    name = None
            if name in metrics:
                for key in ((bucket, px), ("ALL", px), ("ALL", "all")):
                    metrics[name][key][side][rnd] += value
    order = [(bucket, px) for px in sizes for bucket in buckets] + [("ALL", px) for px in sizes] + [("ALL", "all")]
    if loads:
        print(f"load average (1 min) at round starts: min {min(loads):.2f}, median {quantile(loads, 0.5):.2f}, "
              f"max {max(loads):.2f} over {len(loads)} rounds")
    for name, title in METRICS:
        if name == "render_steady":
            title = f"Render, steady state (iterations {steady_start}..; sum over the bucket's pages and iterations, per round)"
        table(title, metrics[name], order)
    for title, data, scale in (("Wasm linear memory high-water mark, MiB (64 KiB pages x 64 / 1024)", memory, 1 / 16),
                               ("Peak RSS, MiB (process maximum of one run)", rss, 1 / 1024)):
        if not data:
            continue
        print(f"\n### {title}\n\n| bucket | side | " + " | ".join(str(px) for px in sizes) + " |")
        print("|---|---|" + "---:|" * len(sizes))
        for bucket in buckets:
            for side in ("A", "B"):
                if any((bucket, px, side) in data for px in sizes):
                    print(f"| {bucket} | {side} | " + " | ".join(
                        f"{data.get((bucket, px, side), 0) * scale:.1f}" for px in sizes) + " |")
    if pages_out:
        with open(pages_out, "w", encoding="utf-8") as out:
            out.write("px\tid\tpage\tstate\tn\tp50_ms\tp95_ms\tmin_ms\tmax_ms\n")
            for (px, ident, page, state), values in sorted(per_page.items()):
                out.write(f"{px}\t{ident}\t{page}\t{state}\t{len(values)}\t{quantile(values, 0.5) / 1e6:.4f}\t"
                          f"{quantile(values, 0.95) / 1e6:.4f}\t{min(values) / 1e6:.4f}\t{max(values) / 1e6:.4f}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
