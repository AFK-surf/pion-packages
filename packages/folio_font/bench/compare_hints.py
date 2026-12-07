#!/usr/bin/env python3
"""Compares the dumps of run_hint_parity.sh (zero dependencies).

    compare_hints.py --max <glyphs> <dir> <reference> <candidate>... [--json report.json]

Each of them is a directory of `<dir>` with one `<font>.txt` for each file of `<dir>/fonts`, no more and no fewer. A dump
is `no font`, or `glyphs <count>` and a complete line for every glyph that `--max` (as given to the dump programs, 0: all)
selects from that count. Anything else, a trap among them, is an error, in the reference as well. Prints, per candidate
and kind of font, fonts, glyphs and outlines (hinted, not hinted by hayro, unhinted) with the number that differ, and the
first differences; exits with status 1 on any. Fonts with a `CFF2` or `VARC` table, which no PDF embeds and folio_font
does not draw, are the kind `unsupported`: their differences are counted but do not fail, their errors do.
"""
import argparse
import json
import os
import re
import sys

# The 17 sizes of hint-oracle/src/lib.rs, then the unhinted outline.
SIZES = ["3", "3.9999999", "4", "6", "9", "9.96264", "11.5", "12", "16", "21.3333333", "24", "33.4", "48", "96", "128",
         "128.0000001", "129", "unhinted"]
OUTLINE = re.compile(r"-|[0-9]+:[0-9a-f]{16}")


def read(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read().splitlines()


def kind(path):
    """What the font program is, by its first bytes and its tables."""
    with open(path, "rb") as handle:
        data = handle.read()
    head = data[:4]
    if head in (b"\0\1\0\0", b"true", b"OTTO"):
        tags = [data[12 + i * 16:16 + i * 16] for i in range(int.from_bytes(data[4:6], "big"))]
        if b"CFF2" in tags or b"VARC" in tags:
            return "unsupported"
    if head in (b"\0\1\0\0", b"true", b"ttcf"):
        return "truetype"
    if head == b"OTTO":
        return "opentype-cff"
    if head[:2] in (b"%!", b"\x80\x01"):
        return "type1"
    return "cff" if head[:1] == b"\1" else "other"


def group_of(directory, name):
    """Damaged copies are apart: `mutated-<kind of the original>`."""
    original = os.path.join(directory, name.split("-", 1)[-1])
    if name.startswith("mut") and os.path.exists(original):
        original = kind(original)
        return original if original == "unsupported" else "mutated-" + original
    return kind(os.path.join(directory, name))


def problem(dump, limit):
    """Why the lines are not a complete dump, or `None`."""
    if dump == ["no font"]:
        return None
    header = re.fullmatch(r"glyphs ([0-9]+)", dump[0]) if dump else None
    if not header:
        return "not a dump: %s" % (dump[0][:100] if dump else "(empty)")
    count = int(header[1])
    shown = count if limit == 0 else min(count, limit)
    if len(dump) != shown + 1:
        return "%d glyph lines, expected %d of %d glyphs" % (len(dump) - 1, shown, count)
    for i, line in enumerate(dump[1:]):
        fields = line.split("\t")
        if fields[0] != str(i * count // shown):
            return "glyph %s in place of %d" % (fields[0][:100], i * count // shown)
        if len(fields) != len(SIZES) + 1 or not all(map(OUTLINE.fullmatch, fields[1:])) or fields[-1] == "-":
            return "malformed line: %s" % line[:100]
    return None


def load(directory, names, limit):
    """`{font: lines}` of a directory of complete dumps, and what is wrong with it."""
    present = set(os.listdir(directory)) if os.path.isdir(directory) else set()
    wanted = {name + ".txt" for name in names}
    problems = ["%s: no dump" % name for name in names if name + ".txt" not in present]
    problems += ["%s: no such font" % name for name in sorted(present - wanted)]
    dumps = {}
    for name in names:
        if name + ".txt" in present:
            dump = read(os.path.join(directory, name + ".txt"))
            wrong = problem(dump, limit)
            if wrong:
                problems.append("%s: %s" % (name, wrong))
            else:
                dumps[name] = dump
    return dumps, problems


def compare_font(name, reference, candidate, stats, differences):
    """Both are complete dumps with the same limit: the same header means the same glyphs."""
    stats["fonts"] += 1
    stats["no_font"] += reference[0] == "no font"
    if reference[0] != candidate[0]:
        stats["fonts_different"] += 1
        differences.append("%s: %s, reference %s" % (name, candidate[0], reference[0]))
        return
    different = False
    for a, b in zip(reference[1:], candidate[1:]):
        want, got = a.split("\t"), b.split("\t")
        stats["glyphs"] += 1
        for size, w, g in zip(SIZES, want[1:], got[1:]):
            group = "unhinted" if size == "unhinted" else "not_hinted" if w == "-" else "hinted"
            stats[group] += 1
            if w != g:
                different = True
                stats[group + "_different"] += 1
                if len(differences) < 200:
                    differences.append("%s: glyph %s at %s: %s, reference %s" % (name, want[0], size, g, w))
    stats["fonts_different"] += different


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("dir")
    parser.add_argument("reference")
    parser.add_argument("candidates", nargs="+")
    parser.add_argument("--max", type=int, required=True)
    parser.add_argument("--json")
    args = parser.parse_args(argv)
    if args.max < 0 or len({args.reference, *args.candidates}) != 1 + len(args.candidates):
        raise SystemExit("a negative --max, or the same dumps twice")
    fonts = os.path.join(args.dir, "fonts")
    names = sorted(os.listdir(fonts))
    if not names:
        raise SystemExit("no fonts")
    groups = {name: group_of(fonts, name) for name in names}
    references, problems = load(os.path.join(args.dir, args.reference), names, args.max)
    if problems:
        raise SystemExit("\n".join(["%s: %d errors" % (args.reference, len(problems))] + problems[:20]))
    failed = False
    report = {}
    for candidate in args.candidates:
        dumps, problems = load(os.path.join(args.dir, candidate), names, args.max)
        totals = {}
        differences = []
        for name in dumps:
            stats = totals.setdefault(groups[name], dict.fromkeys(
                ["fonts", "fonts_different", "no_font", "glyphs", "hinted", "hinted_different", "not_hinted", "not_hinted_different",
                 "unhinted", "unhinted_different"], 0))
            compare_font(name, references[name], dumps[name], stats, [] if groups[name] == "unsupported" else differences)
        print("%s against %s: %d fonts, %d errors" % (candidate, args.reference, len(names), len(problems)))
        for group, stats in sorted(totals.items()):
            print("  %-20s %s" % (group, " ".join("%s=%d" % item for item in stats.items())))
            failed |= group != "unsupported" and any(stats[key] for key in stats if key.endswith("_different"))
        if not any(stats["glyphs"] for group, stats in totals.items() if group != "unsupported"):
            problems.append("no glyphs compared")
        failed |= bool(problems)
        for line in (problems + differences)[:20]:
            print("  " + line)
        report[candidate] = {"totals": totals, "errors": problems, "differences": differences}
    if args.json:
        with open(args.json, "w", encoding="utf-8") as handle:
            json.dump(report, handle, indent=1)
    unsupported = max(r["totals"].get("unsupported", {}).get("fonts_different", 0) for r in report.values())
    print("DIFFERENT" if failed else "identical, except %d unsupported fonts (CFF2, VARC)" % unsupported)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
