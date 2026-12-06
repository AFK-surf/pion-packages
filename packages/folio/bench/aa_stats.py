#!/usr/bin/env python3
"""Summarizes aa_timing.py samples: per bucket and size, absolute times and the paired A/B ratio.

    aa_stats.py samples.tsv [--pages pages.tsv] > summary.md

For each cell (bucket x size, plus ALL per size) over the measured rounds:
  total p50 / p95   bucket total render time per round, side A, in ms
  CV                coefficient of variation of that total across rounds
  ratio             geometric mean over rounds of total_A / total_B (paired by round)
  UB95 / LB95       one-sided 95% bounds of that mean (Student t on the log ratios)
  eps               max(UB95 - 1, 1 - LB95): the smallest tolerance this run could have resolved
  pair sd           standard deviation of the per-round log ratio, in percent
The same is printed for the document open time and for the whole-process CPU time
(user + system, which does not count time spent descheduled). `--pages` writes per-page
p50/p95 (side A). Zero dependencies (Python 3.8+).
"""
import collections
import math
import sys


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
    print(f"\n### {title}\n")
    print("| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |")
    print("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
    for key in order:
        stats = paired(cells[key]["A"], cells[key]["B"]) if key in cells else None
        if stats is None:
            continue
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
    render, opening, cpu = collections.defaultdict(new), collections.defaultdict(new), collections.defaultdict(new)
    per_page = collections.defaultdict(list)
    buckets, sizes, loads = [], [], []
    with open(args[0], encoding="utf-8") as handle:
        next(handle)
        for line in handle:
            rnd, phase, px, ident, bucket, side, _pos, kind, page, ns, _rss = line.rstrip("\n").split("\t")
            if kind == "load1_x100":
                loads.append(int(ns) / 100)
                continue
            if phase != "measure" or kind not in ("open", "render", "cpu"):
                continue
            px, rnd, ns = int(px), int(rnd), int(ns)
            if bucket not in buckets:
                buckets.append(bucket)
            if px not in sizes:
                sizes.append(px)
            target = {"render": render, "open": opening, "cpu": cpu}[kind]
            for key in ((bucket, px), ("ALL", px), ("ALL", "all")):
                target[key][side][rnd] += ns
            if kind == "render" and side == "A":
                per_page[(px, ident, int(page))].append(ns)
    order = [(bucket, px) for px in sizes for bucket in buckets] + [("ALL", px) for px in sizes] + [("ALL", "all")]
    if loads:
        print(f"load average (1 min) at round starts: min {min(loads):.2f}, median {quantile(loads, 0.5):.2f}, "
              f"max {max(loads):.2f} over {len(loads)} rounds")
    table("Render time (sum over the bucket's pages, per round)", render, order)
    table("Open time (sum over the bucket's documents, per round)", opening, order)
    table("Process CPU time, user + system, whole process including start-up (per round)", cpu, order)
    if pages_out:
        with open(pages_out, "w", encoding="utf-8") as out:
            out.write("px\tid\tpage\tn\tp50_ms\tp95_ms\tmin_ms\tmax_ms\n")
            for (px, ident, page), values in sorted(per_page.items()):
                out.write(f"{px}\t{ident}\t{page}\t{len(values)}\t{quantile(values, 0.5) / 1e6:.4f}\t"
                          f"{quantile(values, 0.95) / 1e6:.4f}\t{min(values) / 1e6:.4f}\t{max(values) / 1e6:.4f}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
