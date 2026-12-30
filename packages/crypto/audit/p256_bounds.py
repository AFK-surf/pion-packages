#!/usr/bin/env python3
"""Interval check of the lazy reduction in packages/crypto/src/p256_{field,point}.pion and p256.pion.

`Fe52` additions and subtractions leave carries and multiples of the modulus in place; the functions of
`p256_field.pion` state how much of that they accept. This script starts from the loosest inputs a caller may
pass, runs the bounds (not values) through the point formulas, the inversions, the square root, the curve
equation, the conversions and the ECDSA scalar arithmetic, and asserts every precondition on the way. Loops run
until their bounds stop growing. Bounds are exact integers. The constants are read from `p256_field.pion` and
checked too. The formulas below repeat the source by hand: change both together.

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
GRAIN = 2**208  # Results are rounded up to a multiple of this, so that loops settle.


def body(name):
    s = TEXT[TEXT.index("fn %s(" % name):]
    return s[:s.index("\n}\n")]


def literals(name):
    return [int(x, 16) for x in re.findall(r"(0x[0-9A-F]+)UL", body(name))][:5]


def value(limbs):
    return sum(x << (52 * i) for i, x in enumerate(limbs))


TWO_P = literals("fe52_sub")
FOUR_P = [int(re.search(r"a\.l%d \+ (0x[0-9A-F]+)UL" % i, body("fe52_sub_weak")).group(1), 16) for i in range(5)]
N_LIMBS = literals("fn52_n")


class Bound:
    """A value at most `top` whose limb i is at most `limbs[i]`."""

    def __init__(self, top, limbs):
        self.top, self.limbs = top, limbs


def tight(top):
    return Bound(top, [min(M, top)] + [min(M, top >> (52 * i)) for i in (1, 2, 3)] + [top >> 208])


def is_tight(a):
    return max(a.limbs[:4]) <= M


ZERO = Bound(0, [0] * 5)
ONE = tight(1)
WORDS = tight(2**256 - 1)  # any 32 bytes
FIELD = tight(P - 1)  # canonical
SCALAR = tight(N - 1)  # canonical
seen = {"mul bits": 0.0, "mul x*y": 0.0, "mul column / 2^64": 0.0, "weak subtrahend / p": 0.0}


def fits(x):
    assert x < 2**64, "a sum of 64-bit words overflows"
    return x


def add(a, b):
    return Bound(a.top + b.top, [fits(x + y) for x, y in zip(a.limbs, b.limbs)])


def sub(a, b):
    assert all(c >= y for c, y in zip(TWO_P, b.limbs)), "fe52_sub: a limb of b exceeds the limb of 2p"
    limbs = [fits(x + y) for x, y in zip(a.limbs, TWO_P)]
    assert math.log2(max(limbs)) < 56.6, "fe52_sub: limbs looser than its comment"
    return Bound(a.top + 2 * P, limbs)


def neg(a):
    return sub(ZERO, a)


def sub_weak(a, b):
    assert a.top < 4 * P and 10 * b.top < 39 * P, "fe52_sub_weak: a = %.3f p, b = %.3f p" % (a.top / P, b.top / P)
    assert max(a.limbs) < 2**53, "fe52_sub_weak: a limb of a reaches 2^53"
    q = fits(a.limbs[4] + FOUR_P[4]) >> 48
    taken = [0, q << 44, 0, q << 36, 0]
    assert q <= 7 and all(c >= y + t for c, y, t in zip(FOUR_P, b.limbs, taken)), "fe52_sub_weak: limb underflow"
    limbs = [x + c for x, c in zip(a.limbs, FOUR_P)]
    limbs[0] += q
    limbs[4] = 2**48 - 1 + (q << 16)
    seen["weak subtrahend / p"] = max(seen["weak subtrahend / p"], b.top / P)
    return Bound(value(limbs), limbs)


def mont(a, b, m):
    """`fe52_mul` for m = P, `fn52_mul` for m = N; the squarings have the same columns."""
    ba, bb = (math.log2(max(x.limbs) + 1) for x in (a, b))
    assert max(ba, bb) <= 58 and ba + bb <= 113, "mul: limbs 2^%.2f, 2^%.2f" % (ba, bb)
    assert a.top * b.top <= 48 * m * m, "mul: x y = %.2f" % (a.top * b.top / m**2)
    col = [0] * 10
    for i, x in enumerate(a.limbs):
        for j, y in enumerate(b.limbs):
            col[i + j] += min(M, x * y)
            col[i + j + 1] += fits(x << 6) * fits(y << 6) >> 64
    # Reduction, line by line as in the source. The multiplier `k` of the modulus is at most M.
    for i in range(5):
        if m == P:
            col[i + 1] += (col[i] >> 52) + (0xFF << 44)
            col[i + 2] += M >> 8
            col[i + 3] += 0xFFFF << 36
            col[i + 4] += (M >> 16) + M
            col[i + 5] += (M << 12) * 0xFFFFFFFF0000 >> 64
        else:
            col[i + 1] += fits(col[i] + M) >> 52
            for j, limb in enumerate(N_LIMBS):
                if j:
                    col[i + j] += M
                col[i + j + 1] += (M << 12) * limb >> 64
        fits(max(col))
    for i in range(5, 9):
        col[i + 1] += col[i] >> 52
        fits(col[i + 1])
    for key, val in (("mul bits", ba + bb), ("mul x*y", a.top * b.top / m**2), ("mul column / 2^64", max(col) / 2**64)):
        seen[key] = max(seen[key], val)
    return (a.top * b.top + (R - 1) * m) // R


def grain(top):
    return tight(-(-top // GRAIN) * GRAIN)


def mul(a, b):
    return grain(mont(a, b, P))


def nmul(a, b):
    return grain(mont(a, b, N))


def sqr(a):
    assert max(a.limbs) < 2**57, "sqr: a doubled limb overflows"
    return mul(a, a)


def nsqr(a):
    assert max(a.limbs) < 2**57, "sqr: a doubled limb overflows"
    return nmul(a, a)


def join(*bounds):
    return Bound(max(b.top for b in bounds), [max(b.limbs[i] for b in bounds) for i in range(5)])


def power(a, times):
    """Any chain of squarings and multiplications of `a`: `fe52_inv`, `fe52_sqrt`, `fn52_inv`."""
    square = sqr if times is mul else nsqr
    t = a
    for _ in range(300):
        n = join(t, times(t, t), square(t))
        if n.top == t.top and n.limbs == t.limbs:
            return times(t, t)
        t = n
    raise AssertionError("bounds of a power keep growing")


def cond_sub(a, m):
    assert is_tight(a) and a.top < 2 * m, "fe52_cond_sub: %.3f m" % (a.top / m)
    return tight(m - 1)


def less(a):
    assert is_tight(a) and a.top < 2**259, "fe52_lt: not tight"


def to_be(a):
    assert is_tight(a) and a.top < 2**256, "fe52_to_be: not tight or too long"


def limbs_zero(a):
    assert max(a.limbs) < 2**63, "fe52_limbs_zero"


def to_mont(a):
    assert a.top < 2**256 and max(a.limbs) < 2**53, "fe52_to_mont"
    return mul(a, tight(R * R % P))


def from_mont(a):
    assert a.top < 16 * P, "fe52_from_mont: %.3f p" % (a.top / P)
    top = mont(a, ONE, P)
    assert top <= P
    return cond_sub(tight(top), P)


def is_zero(a):
    limbs_zero(from_mont(a))


def is_zero_vartime(a):
    fits(a.limbs[0] + 15)
    is_zero(a)


def n_to_mont(a):
    assert is_tight(a) and a.top < 2**256, "fn52_to_mont"
    return nmul(a, tight(R * R % N))


def n_canon(a):
    return cond_sub(a, N)


def n_in_range(a):
    less(a)
    limbs_zero(a)


# ── p256_point.pion ──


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


def join_points(*points):
    return tuple(join(*(q[c] for q in points)) for c in range(3))


def affine_x(p):
    zi = power(p[2], mul)
    return from_mont(mul(p[0], sqr(zi)))


def affine(p):
    zi = power(p[2], mul)
    zi2 = sqr(zi)
    to_be(from_mont(mul(p[0], zi2)))
    to_be(from_mont(mul(p[1], mul(zi2, zi))))


def curve_rhs(x):
    return sub_weak(add(mul(sqr(x), x), tight(B * R % P)), add(add(x, x), x))


def on_curve(x, y):
    is_zero(sub(sqr(y), curve_rhs(x)))


# ── p256.pion ──


def x_is_r(p, r):
    is_zero_vartime(p[2])
    zz = sqr(p[2])
    is_zero_vartime(sub(mul(to_mont(r), zz), p[0]))
    # Reached for r < p - n only, so r + n < p; the limbs are those of the plain sum.
    less(r)
    r_plus_n = Bound(P - 1, add(tight(P - N - 1), tight(N)).limbs)
    is_zero_vartime(sub(mul(to_mont(r_plus_n), zz), p[0]))


def sign(p):
    """`p256_sign_es256` and `p256_sign_with_nonce`."""
    n_in_range(WORDS)
    d, k = SCALAR, SCALAR
    z = n_canon(WORDS)
    to_be(z)
    r = n_canon(affine_x(p))
    k_inv = power(n_to_mont(k), nmul)
    s = n_canon(nmul(k_inv, add(nmul(n_to_mont(r), d), z)))
    for x in (r, s):
        to_be(x)
        limbs_zero(x)


def verify():
    """The scalars of `p256_ecdsa_verify_digest`."""
    n_in_range(WORDS)
    r, s = SCALAR, SCALAR
    w = power(n_to_mont(s), nmul)
    to_be(n_canon(nmul(WORDS, w)))
    to_be(n_canon(nmul(r, w)))


def parse():
    """`p256_parse_affine`, `p256_parse_sec1_pubkey`, `p256_decompress_pubkey`: the loosest affine point."""
    less(WORDS)
    x, y = to_mont(FIELD), to_mont(FIELD)
    on_curve(x, y)
    root = power(curve_rhs(x), mul)
    on_curve(x, root)
    is_zero(root)
    from_mont(root)
    y = join(y, root, neg(root))
    to_be(from_mont(x))
    to_be(from_mont(y))
    return x, y


def main():
    assert value(TWO_P) == 2 * P and value(FOUR_P) == 4 * P
    for name, want in (
        ("fe52_p", P), ("fe52_one", R % P), ("fe52_r2", R * R % P), ("fe52_b", B * R % P),
        ("fn52_n", N), ("fn52_r2", R * R % N), ("fe52_p_minus_n", P - N),
    ):
        assert value(literals(name)) == want, name
    minus_inverse = -pow(N, -1, 2**52) % 2**52
    for name in ("fn52_mul", "fn52_sqr"):
        used = [int(x, 16) for x in re.findall(r"(0x[0-9A-F]+)UL", body(name))]
        want = sorted([minus_inverse] * 5 + [limb for limb in N_LIMBS for _ in range(10)])
        assert sorted(used) == want, "%s: constants of the reduction" % name

    # Affine points: a parsed key, or a canonical entry of the base table; the ladder negates either.
    x, y = parse()
    x, y = join(x, FIELD), join(y, FIELD)
    y = join(y, neg(y))
    one = tight(R % P)
    p = (join(ZERO, x), join(ZERO, y), join(ZERO, one))
    for _ in range(1000):
        q = join_points(p, (p[0], neg(p[1]), p[2]))
        n = join_points(q, dbl(*p), add_affine(p, x, y), add_jac(p, p), add_jac(p, q))
        done = all(n[c].top == p[c].top and n[c].limbs == p[c].limbs for c in range(3))
        p = n
        if done:
            break
    else:
        raise AssertionError("bounds keep growing")
    for c, coord, limit in zip("XYZ", p, (1.1, 2, 1.4)):
        print("%s <= %.4f p, limbs < 2^%.2f" % (c, coord.top / P, math.log2(max(coord.limbs) + 1)))
        assert coord.top <= limit * P, "looser than the comment at P256Acc"
    assert max(p[0].limbs) < 2**55 and all(a <= b for a, b in zip(p[1].limbs, TWO_P)) and is_tight(p[2])

    affine_x(p)
    affine(p)
    for c in (0, 2):
        is_zero_vartime(p[c])  # p256_acc_fix_sum_vartime
    is_zero(p[2])  # p256_ecdh
    sign(p)
    verify()
    x_is_r(p, SCALAR)
    for key, val in seen.items():
        print("largest %s: %.3f" % (key, val))
    print("RESULT: PASS")


if __name__ == "__main__":
    main()
