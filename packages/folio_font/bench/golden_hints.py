#!/usr/bin/env python3
"""Prints the golden lines of `hint_test.pion` from dumps of the oracle (zero dependencies).

    node run_oracle.mjs <oracle.wasm> <dir> 0 <font>... && python3 golden_hints.py <dir>/<font>.txt...

One line per font: its name, then for each size of hint-oracle/src/lib.rs and for the unhinted outlines the 64-bit
FNV-1a hash of the column of that size, one `elements:hash` (or `-`) and a line break per glyph.
"""
import os
import sys


def fnv(data):
    value = 0xCBF29CE484222325
    for byte in data:
        value = ((value ^ byte) * 0x100000001B3) & 0xFFFFFFFFFFFFFFFF
    return value


for path in sys.argv[1:]:
    with open(path, encoding="utf-8") as handle:
        rows = [line.split("\t") for line in handle.read().splitlines()[1:]]
    columns = ["".join(row[i] + "\n" for row in rows) for i in range(1, len(rows[0]))]
    print(os.path.basename(path)[:-4], *("%016x" % fnv(column.encode()) for column in columns))
