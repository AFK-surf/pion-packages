#!/usr/bin/env python3
"""Compares the dumps of run_hint_parity.sh (zero dependencies).

    compare_hints.py <dir> <reference> <candidate>... [--json report.json]

Each of them is a directory of `<dir>` with one `<font>.txt` per font. A missing reference dump is an error, a missing
candidate dump a difference. Fonts on which the Rust code panics have no outlines to compare and are only counted. Prints,
per candidate and kind of font, fonts, glyphs and outlines (hinted, not hinted by hayro, unhinted) with the number that
differ, and the first differences; exits with status 1 on any. Fonts with a `CFF2` or `VARC` table, which no PDF embeds
and folio_font does not draw, are the kind `unsupported`: they are counted but do not fail.
"""
import argparse
import json
import os
import sys

# The 17 sizes of hint-oracle/src/lib.rs, then the unhinted outline.
SIZES = ["3", "3.9999999", "4", "6", "9", "9.96264", "11.5", "12", "16", "21.3333333", "24", "33.4", "48", "96", "128",
         "128.0000001", "129", "unhinted"]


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


def compare_font(name, reference, candidate, stats, differences):
    if reference[0].startswith("trap"):
        stats["reference_panics"] += 1
        return
    stats["fonts"] += 1
    if reference[0] != candidate[0] or len(reference) != len(candidate):
        stats["fonts_different"] += 1
        differences.append("%s: %s (%d lines), reference %s (%d lines)" % (
            name, candidate[0], len(candidate), reference[0], len(reference)))
        return
    different = False
    for a, b in zip(reference[1:], candidate[1:]):
        want, got = a.split("\t"), b.split("\t")
        if len(want) != len(SIZES) + 1:
            raise SystemExit("%s: malformed reference line: %s" % (name, a))
        stats["glyphs"] += 1
        for size, w, g in zip(SIZES, want[1:], got[1:] + [""] * (len(want) - len(got))):
            group = "unhinted" if size == "unhinted" else "not_hinted" if w == "-" else "hinted"
            stats[group] += 1
            if w != g:
                different = True
                stats[group + "_different"] += 1
                if len(differences) < 200:
                    differences.append("%s: glyph %s at %s: %s, reference %s" % (name, want[0], size, g, w))
        if want[0] != got[0]:
            raise SystemExit("%s: glyph ids differ: %s, %s" % (name, want[0], got[0]))
    stats["fonts_different"] += different


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("dir")
    parser.add_argument("reference")
    parser.add_argument("candidates", nargs="+")
    parser.add_argument("--json")
    args = parser.parse_args()
    names = sorted(os.listdir(os.path.join(args.dir, "fonts")))
    if not names:
        raise SystemExit("no fonts")
    failed = False
    report = {}
    for candidate in args.candidates:
        totals = {}
        differences = []
        for name in names:
            reference = read(os.path.join(args.dir, args.reference, name + ".txt"))
            path = os.path.join(args.dir, candidate, name + ".txt")
            group = totals.setdefault(group_of(os.path.join(args.dir, "fonts"), name), dict.fromkeys(
                ["reference_panics", "fonts", "fonts_different", "glyphs", "hinted", "hinted_different", "not_hinted", "not_hinted_different",
                 "unhinted", "unhinted_different"], 0))
            if not os.path.exists(path):
                group["fonts"] += 1
                group["fonts_different"] += 1
                differences.append("%s: no dump" % name)
                continue
            compare_font(name, reference, read(path) or [""], group,
                         differences if group is not totals.get("unsupported") else [])
        print("%s against %s" % (candidate, args.reference))
        for group, stats in sorted(totals.items()):
            print("  %-20s %s" % (group, " ".join("%s=%d" % item for item in stats.items())))
            failed |= group != "unsupported" and any(stats[key] for key in stats if key.endswith("_different"))
        for line in differences[:20]:
            print("  " + line)
        report[candidate] = {"totals": totals, "differences": differences}
    if args.json:
        with open(args.json, "w", encoding="utf-8") as handle:
            json.dump(report, handle, indent=1)
    unsupported = max(r["totals"].get("unsupported", {}).get("fonts_different", 0) for r in report.values())
    print("DIFFERENT" if failed else "identical, except %d unsupported fonts (CFF2, VARC)" % unsupported)
    return 1 if failed else 0


sys.exit(main())
