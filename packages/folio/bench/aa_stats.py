#!/usr/bin/env python3
"""Summarizes aa_timing.py samples: per bucket and size, absolute times and the paired A/B ratio.

    aa_stats.py samples.tsv [--pages pages.tsv] > summary.md

Before anything is paired, sides A and B must have exactly the same membership
in every measured round and size: the same set of (document, phase, page,
iteration, status). A file where A measured one document and B another, or
where one side lost a page or got another status, is an error (exit status 1),
never a ratio.

For each cell (bucket x size, plus ALL per size) over the measured rounds:
  total p50 / p95   bucket total per round, side A, in ms
  CV                coefficient of variation of that total across rounds
  ratio             geometric mean over rounds of total_A / total_B (paired by round)
  UB95 / LB95       one-sided 95% bounds of that mean (Student t on the log ratios)
  eps               max(UB95 - 1, 1 - LB95): the smallest tolerance this run could have resolved
  pair sd           standard deviation of the per-round log ratio, in percent
One table per metric that has data: cold render (iteration 0), steady-state
render (iterations 1.., only with `aa_timing.py --repeat`), open, copy in,
frame copy, compile, instantiate (wasm only) and whole-process CPU time. Wasm
linear-memory high-water marks and peak RSS are listed when present. `--pages`
writes per-page p50/p95 (side A), cold and steady separately.
Zero dependencies (Python 3.8+).
"""
import collections
import math
import sys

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
TIMED = {"render", "open", "copy_in", "copy", "compile", "instantiate", "memory_pages"}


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
    rounds = sorted(set(total_a) & set(total_b))
    logs = [math.log(total_a[r] / total_b[r]) for r in rounds if total_a[r] > 0 and total_b[r] > 0]
    n = len(logs)
    if n < 2:
        return None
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
        print(f"| {key[0]} | {key[1]} | {stats['n']} | {stats['p50']:.3f} | {stats['p95']:.3f} | {stats['cv']:.2f} | "
              f"{stats['ratio']:.4f} | {stats['lb']:.4f} | {stats['ub']:.4f} | {stats['eps'] * 100:.2f} | "
              f"{stats['sd']:.2f} | {stats['worst']:.2f} |")


def main():
    args = sys.argv[1:]
    pages_out = None
    if "--pages" in args:
        index = args.index("--pages")
        pages_out = args[index + 1]
        del args[index:index + 2]
    if len(args) != 1:
        sys.stderr.write(__doc__)
        return 2
    new = lambda: {"A": collections.Counter(), "B": collections.Counter()}  # noqa: E731
    metrics = {name: collections.defaultdict(new) for name, _title in METRICS}
    membership = collections.defaultdict(lambda: {"A": set(), "B": set()})
    per_page = collections.defaultdict(list)
    memory = collections.Counter()
    rss = {}
    buckets, sizes, loads = [], [], []
    with open(args[0], encoding="utf-8") as handle:
        header = next(handle).rstrip("\n").split("\t")
        if header[-3:] != ["iter", "value", "status"]:
            sys.stderr.write("aa_stats: not an aa_timing.py file of this version (iter/value/status columns missing)\n")
            return 1
        for line in handle:
            rnd, phase, px, ident, bucket, side, _pos, kind, page, iteration, value, status = \
                line.rstrip("\n").split("\t")
            value = int(value)
            if kind == "load1_x100":
                loads.append(value / 100)
                continue
            px = int(px)
            if bucket not in buckets:
                buckets.append(bucket)
            if px not in sizes:
                sizes.append(px)
            if kind == "rss_kb":
                rss[(bucket, px, side)] = max(rss.get((bucket, px, side), 0), value)
                continue
            if phase != "measure":
                continue
            rnd, iteration = int(rnd), int(iteration)
            if kind in TIMED:
                membership[(rnd, px)][side].add((ident, kind, page, iteration, status))
            if kind == "memory_pages":
                memory[(bucket, px, side)] = max(memory[(bucket, px, side)], value)
                continue
            name = kind
            if kind == "render":
                name = "render_cold" if iteration == 0 else "render_steady"
                if side == "A":
                    per_page[(px, ident, int(page), "cold" if iteration == 0 else "steady")].append(value)
            if name not in metrics:
                continue
            for key in ((bucket, px), ("ALL", px), ("ALL", "all")):
                metrics[name][key][side][rnd] += value
    bad = [(key, sides) for key, sides in sorted(membership.items()) if sides["A"] != sides["B"]]
    if bad:
        for (rnd, px), sides in bad[:5]:
            only_a = sorted(sides["A"] - sides["B"])[:3]
            only_b = sorted(sides["B"] - sides["A"])[:3]
            sys.stderr.write(f"aa_stats: round {rnd} px {px}: A and B did not measure the same work; "
                             f"only in A: {only_a}; only in B: {only_b}\n")
        sys.stderr.write(f"aa_stats: {len(bad)} round/size cell(s) with different membership; no statistics computed\n")
        return 1
    order = [(bucket, px) for px in sizes for bucket in buckets] + [("ALL", px) for px in sizes] + [("ALL", "all")]
    if loads:
        print(f"load average (1 min) at round starts: min {min(loads):.2f}, median {quantile(loads, 0.5):.2f}, "
              f"max {max(loads):.2f} over {len(loads)} rounds")
    for name, title in METRICS:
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
