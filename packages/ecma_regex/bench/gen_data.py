#!/usr/bin/env python3
"""Deterministic synthetic corpus generator for packages/ecma_regex benchmarks."""
import random
import sys


def gen_lookaround(path: str, lines: int):
    rng = random.Random(1001)
    levels = ["INFO", "WARN", "ERROR"]
    mods = ["auth-gw", "kv_store", "http2", "scheduler", "cache-l1", "parser"]
    with open(path, "w", encoding="utf-8") as f:
        for i in range(lines):
            lvl = levels[i % 3]
            mod = mods[(i * 7) % len(mods)]
            req = f"{rng.randrange(0, 1 << 32):08x}"
            ms = rng.randrange(1, 950)
            f.write(f"2026-12-16T00:00:00Z [{lvl}] {mod}: req={req} latency={ms}ms\n")


def gen_html(path: str, lines: int):
    rng = random.Random(2002)
    tags = ["div", "span", "p", "section", "em", "strong", "code", "li"]
    words = ["alpha", "beta", "gamma", "delta", "epsilon", "theta", "lambda", "omega"]
    with open(path, "w", encoding="utf-8") as f:
        for i in range(lines):
            t1 = tags[i % len(tags)]
            t2 = tags[(i + 3) % len(tags)]
            w1 = words[rng.randrange(len(words))]
            w2 = words[rng.randrange(len(words))]
            t1_close = t1.upper() if (i % 2 == 0) else t1
            f.write(f"<{t1}>item-{i} {w1} <{t2}>{w2}</{t2}> end</{t1_close}>\n")


def gen_unicode(path: str, lines: int):
    han = ["天地玄黄", "宇宙洪荒", "日月盈昃", "辰宿列张", "寒来暑往", "秋收冬藏"]
    greek = ["Αλφα", "Βητα", "Γαμμα", "Δελτα", "Ωμεγα", "Σιγμα"]
    latin = ["quick", "brown", "engine", "unicode", "pattern", "match"]
    with open(path, "w", encoding="utf-8") as f:
        for i in range(lines):
            h = han[i % len(han)]
            g = greek[(i * 3) % len(greek)]
            l = latin[(i * 5) % len(latin)]
            f.write(f"{i:04d}: {l} {h} {g} {l.upper()} 123\n")


def main():
    if len(sys.argv) < 3:
        print("usage: gen_data.py <mode> <out_file> [lines]", file=sys.stderr)
        sys.exit(1)
    mode = sys.argv[1]
    out_file = sys.argv[2]
    lines = int(sys.argv[3]) if len(sys.argv) > 3 else 4000
    if mode == "lookaround":
        gen_lookaround(out_file, lines)
    elif mode == "backref":
        gen_html(out_file, lines)
    elif mode == "unicode":
        gen_unicode(out_file, lines)
    else:
        print(f"unknown mode: {mode}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
