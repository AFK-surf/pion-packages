#!/usr/bin/env python3
"""Compare the compiled Unicode public APIs against the complete official Unicode 16 UCD."""

import argparse
import os
import struct
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import unicode_ucd as ucd

ROOT = Path(__file__).resolve().parents[1]


def norm_fixture(ucd_path, dest):
    counts = Counter()
    part1 = set()
    with dest.open("wb") as out:
        for part, vector in ucd.normalization_vectors(ucd_path):
            counts[part] += 1
            out.write(bytes([part]))
            for col in vector:
                utf8 = "".join(map(chr, col)).encode("utf-8")
                out.write(struct.pack("<H", len(utf8)))
                out.write(utf8)
            if part == 1:
                (cp,) = vector[0]
                part1.add(cp)
        out.write(b"\xff")
        # UAX #15 also requires single-codepoint strings omitted from Part 1
        # to remain unchanged in all four forms.
        listed = bytearray(ucd.CODEPOINTS)
        for cp in part1:
            listed[cp] = 1
        out.write(listed)
    assert set(counts) == set(range(6))
    print("NormalizationTest.txt:", dict(sorted(counts.items())), flush=True)


def props_fixture(ucd_path, dest):
    # Keep the oracle as direct per-codepoint arrays of UCD aliases, independent
    # of the generators' enum IDs, tries and sparse extension records.
    category = [b"Cn"] * ucd.CODEPOINTS
    scripts = [b"Zzzz"] * ucd.CODEPOINTS
    extensions = {}
    aliases = {long: short.encode("ascii") for prop, short, long, *_ in
               ucd.rows(ucd_path, "PropertyValueAliases.txt") if prop == "sc"}
    for lo, hi, (cat, *_) in ucd.unicode_data(ucd_path):
        category[lo:hi + 1] = [cat.encode("ascii")] * (hi - lo + 1)
    for lo, hi, (script,) in ucd.ranges(ucd_path, "Scripts.txt"):
        scripts[lo:hi + 1] = [aliases[script]] * (hi - lo + 1)
    for lo, hi, (ext,) in ucd.ranges(ucd_path, "ScriptExtensions.txt"):
        for cp in range(lo, hi + 1):
            extensions[cp] = ext.encode("ascii").split()
    with dest.open("wb") as out:
        for cp, (gc, script) in enumerate(zip(category, scripts)):
            scx = extensions.get(cp, [script])
            out.write(gc + script + bytes([len(scx)]) + b"".join(scx))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    ucd.add_ucd_arg(parser)
    parser.add_argument("--package", choices=("unicode_norm", "unicode_props"))
    args = parser.parse_args()
    pionc = os.environ.get("PIONC", "pionc")
    with tempfile.TemporaryDirectory(prefix="unicode-ucd-") as temp:
        work = Path(temp)
        for name, fixture in (("unicode_norm", norm_fixture), ("unicode_props", props_fixture)):
            if args.package not in (None, name):
                continue
            dest = work / f"{name}.bin"
            exe = work / name
            fixture(args.ucd, dest)
            subprocess.run([pionc, "build", "--release", "-o", exe, ROOT / "packages" / name / "audit"],
                           check=True, timeout=60)
            subprocess.run([exe, dest], check=True, timeout=120)


if __name__ == "__main__":
    main()
