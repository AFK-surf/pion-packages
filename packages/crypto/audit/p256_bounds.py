#!/usr/bin/env python3
"""Interval check of the lazy reduction in packages/crypto/src/p256_point.pion.

`Fe52` additions and subtractions leave carries and multiples of p in place; `fe52_mul`, `fe52_sqr`, `fe52_sub`
and `fe52_sub_weak` state how much of that they accept. This script starts from the loosest coordinates an
accumulator may hold, runs the bounds (not values) through the point formulas until they stop growing, and
asserts every precondition on the way. The constants are read from `p256_field.pion` and checked too. The
formulas below repeat the source by hand: change both together.

Usage: python3 packages/crypto/audit/p256_bounds.py   (exit status 0 = pass)
"""
import math
import os
import re

SRC = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "src", "p256_field.pion")
TEXT = open(SRC, encoding="utf-8").read()
P = 2**256 - 2**224 + 2**192 + 2**96 - 1
N = 0xFFFFFFFF00000000FFFFFFFFFFFFFFFFBCE6FAADA7179E84F3B9CAC2FC632551
B = 0x5AC635D8AA3A93E7B3EBBD55769886BC651D06B0CC53B0F63BCE3C3E27D2604B
R = 2**260
M = 2**52 - 1
EPS = 2**-40


def body(name):
    s = TEXT[TEXT.index("fn %s(" % name):]
    return s[:s.index("\n}\n")]


def literals(name):
    return [int(x, 16) for x in re.findall(r"(0x[0-9A-F]+)UL", body(name))][:5]


def value(limbs):
    return sum(x << (52 * i) for i, x in enumerate(limbs))


TWO_P = literals("fe52_sub")
FOUR_P = [int(re.search(r"a\.l%d \+ (0x[0-9A-F]+)UL" % i, body("fe52_sub_weak")).group(1), 16) for i in range(5)]


class Bound:
    """Value below `v * p`; limb i at most `limbs[i]`."""

    def __init__(self, v, limbs):
        self.v, self.limbs = v, limbs


def tight(v):
    return Bound(v, [M] * 4 + [int(v * 2**48) + 1])


ZERO = Bound(0, [0] * 5)
seen = {"mul bits": 0.0, "mul x*y": 0.0, "mul column / 2^64": 0.0, "weak subtrahend / p": 0.0}


def add(a, b):
    return Bound(a.v + b.v, [x + y for x, y in zip(a.limbs, b.limbs)])


def sub(a, b):
    assert all(c >= y for c, y in zip(TWO_P, b.limbs)), "fe52_sub: a limb of b exceeds the limb of 2p"
    return Bound(a.v + 2, [x + y for x, y in zip(a.limbs, TWO_P)])


def sub_weak(a, b):
    assert a.v < 4 and b.v < 3.9, "fe52_sub_weak: a = %.3f p, b = %.3f p" % (a.v, b.v)
    q = (a.limbs[4] + FOUR_P[4]) >> 48
    taken = [0, q << 44, 0, q << 36, 0]
    assert q <= 8 and all(c >= y + t for c, y, t in zip(FOUR_P, b.limbs, taken)), "fe52_sub_weak: limb underflow"
    limbs = [x + c for x, c in zip(a.limbs, FOUR_P)]
    limbs[0] += q
    limbs[4] = 2**48 - 1 + (q << 16)
    seen["weak subtrahend / p"] = max(seen["weak subtrahend / p"], b.v)
    return Bound(value(limbs) / P + EPS, limbs)


def mul(a, b):
    ba, bb = (math.log2(max(x.limbs) + 1) for x in (a, b))
    assert max(ba, bb) <= 58 and ba + bb <= 113 and a.v * b.v <= 48, "fe52_mul: 2^%.2f, 2^%.2f, %.2f" % (ba, bb, a.v * b.v)
    cols = [0] * 10
    for i, x in enumerate(a.limbs):
        for j, y in enumerate(b.limbs):
            assert x << 6 < 2**64 and y << 6 < 2**64
            cols[i + j] += min(M, x * y)
            cols[i + j + 1] += (x << 6) * (y << 6) >> 64
    assert max(cols) + 2**55 < 2**64, "fe52_mul: column overflow"
    for key, val in (("mul bits", ba + bb), ("mul x*y", a.v * b.v), ("mul column / 2^64", max(cols) / 2**64)):
        seen[key] = max(seen[key], val)
    return tight(1 + a.v * b.v / 16 + EPS)


def sqr(a):
    assert max(a.limbs) < 2**57, "fe52_sqr: doubled limb overflows"
    return mul(a, a)


def neg(a):
    return sub(ZERO, a)


def dbl(x, y, z):
    zz, yy = sqr(z), sqr(y)
    yy2 = add(yy, yy)
    m1 = mul(sub(x, zz), add(x, zz))
    m = add(add(m1, m1), m1)
    s = mul(x, add(yy2, yy2))
    y4 = sqr(yy2)
    x3 = sub_weak(sqr(m), add(s, s))
    t = mul(m, sub(s, x3))
    return x3, sub_weak(t, add(y4, y4)), mul(add(y, y), z)


def add_tail(u1, s1, z, u2, s2):
    h, r = sub(u2, u1), sub(s2, s1)
    hh = sqr(h)
    hhh = mul(h, hh)
    v = mul(u1, hh)
    x3 = sub_weak(sqr(r), add(hhh, add(v, v)))
    return x3, sub_weak(mul(r, sub(v, x3)), mul(s1, hhh)), mul(z, h)


def add_affine(p, x2, y2):
    x, y, z = p
    zz = sqr(z)
    return add_tail(x, y, z, mul(x2, zz), mul(y2, mul(z, zz)))


def add_jac(p, q):
    (x1, y1, z1), (x2, y2, z2) = p, q
    zz1, zz2 = sqr(z1), sqr(z2)
    return add_tail(mul(x1, zz2), mul(y1, mul(z2, zz2)), mul(z1, z2), mul(x2, zz1), mul(y2, mul(z1, zz1)))


def join(*points):
    return tuple(Bound(max(q[c].v for q in points), [max(q[c].limbs[i] for q in points) for i in range(5)]) for c in range(3))


def main():
    assert value(TWO_P) == 2 * P and value(FOUR_P) == 4 * P
    for name, want in (
        ("fe52_p", P), ("fe52_one", R % P), ("fe52_r2", R * R % P), ("fe52_b", B * R % P),
        ("fn52_n", N), ("fn52_r2", R * R % N), ("fe52_p_minus_n", P - N),
    ):
        assert value(literals(name)) == want, name
    # An input point: Montgomery conversion of values below 2^256, or a canonical table entry; y may be negated.
    x, y = tight(1.1), tight(1.1)
    p = join((x, y, tight(1.1)), (x, neg(y), tight(1.1)))
    for _ in range(100):
        q = join(p, (p[0], neg(p[1]), p[2]))
        n = join(q, dbl(*p), add_affine(p, x, y), add_affine(p, x, neg(y)), add_jac(p, p), add_jac(p, q))
        done = all(n[c].v - p[c].v < 1e-9 and n[c].limbs[:4] == p[c].limbs[:4] for c in range(3))
        p = n
        if done:
            break
    else:
        raise AssertionError("bounds keep growing")
    for c, coord, limit, bits in zip("XYZ", p, (1.1001, 2.0001, 1.4), (55, 56.1, 52)):
        got = math.log2(max(coord.limbs))
        print("%s < %.4f p, limbs < 2^%.2f" % (c, coord.v, got))
        assert coord.v <= limit and got <= bits, "looser than the comment at P256Acc"
    for key, val in seen.items():
        print("largest %s: %.3f" % (key, val))
    print("RESULT: PASS")


if __name__ == "__main__":
    main()
