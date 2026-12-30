#!/usr/bin/env python3
"""Check `WEIGHT_BITS` in src/estimator.pion: every entry must be
0.1 ^ (2^k / 15000) correctly rounded (error at most 0.5 ULP), computed with
60-digit decimal arithmetic. Prints the error of each entry in ULP.

    python3 packages/progress/tools/check_weights.py
"""
import math
import os
import re
import struct
import sys
from decimal import Decimal, getcontext

getcontext().prec = 60
src = open(os.path.join(os.path.dirname(__file__), "..", "src", "estimator.pion")).read()
table = src[src.index("let WEIGHT_BITS"):]
table = table[table.index("= ["):]
table = table[:table.index("\n]")]
bits = re.findall(r"0x([0-9a-f]{16})L", table)
assert len(bits) == 23, len(bits)
worst = 0.0
for k, b in enumerate(bits):
    v = struct.unpack(">d", bytes.fromhex(b))[0]
    exact = (Decimal("0.1").ln() * Decimal(2 ** k) / Decimal(15000)).exp()
    err = float((Decimal(v) - exact) / Decimal(math.ulp(v)))
    worst = max(worst, abs(err))
    print("k=%2d  %-24r %+.3f ULP" % (k, v, err))
print("worst %.3f ULP" % worst)
sys.exit(0 if worst <= 0.5 else 1)
