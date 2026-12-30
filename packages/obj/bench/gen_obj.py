#!/usr/bin/env python3
"""Writes an N x N grid OBJ for the packages/obj benchmark: a wavy surface with
`v` (6 decimals), `vt`, `vn`, three groups with materials, and quads written
as `f v/vt/vn` corners (every 4th row as two triangles with negative indices).

    python3 gen_obj.py out.obj N
"""
import math
import sys


def main():
    out, n = sys.argv[1], int(sys.argv[2])
    rows = []
    w = rows.append
    w("# generated grid %d x %d\nmtllib grid.mtl\no grid\n" % (n, n))
    for j in range(n + 1):
        for i in range(n + 1):
            x, z = i / n * 2.0 - 1.0, j / n * 2.0 - 1.0
            y = 0.1 * math.sin(7.0 * x) * math.cos(5.0 * z)
            w("v %.6f %.6f %.6f\n" % (x, y, z))
    for j in range(n + 1):
        for i in range(n + 1):
            w("vt %.6f %.6f\n" % (i / n, j / n))
    for j in range(n + 1):
        for i in range(n + 1):
            x, z = i / n * 2.0 - 1.0, j / n * 2.0 - 1.0
            dx = 0.7 * math.cos(7.0 * x) * math.cos(5.0 * z)
            dz = -0.5 * math.sin(7.0 * x) * math.sin(5.0 * z)
            l = math.sqrt(dx * dx + 1.0 + dz * dz)
            w("vn %.6f %.6f %.6f\n" % (-dx / l, 1.0 / l, -dz / l))
    total = (n + 1) * (n + 1)
    for j in range(n):
        if j % (n // 3 + 1) == 0:
            w("g band%d\nusemtl m%d\ns %d\n" % (j, j % 3, j % 2))
        for i in range(n):
            a = j * (n + 1) + i + 1
            b, c, d = a + 1, a + n + 2, a + n + 1
            if j % 4 == 3:
                ra, rb, rc, rd = (k - total - 1 for k in (a, b, c, d))
                w("f %d/%d/%d %d/%d/%d %d/%d/%d\n" % (ra, ra, ra, rb, rb, rb, rc, rc, rc))
                w("f %d/%d/%d %d/%d/%d %d/%d/%d\n" % (ra, ra, ra, rc, rc, rc, rd, rd, rd))
            else:
                w("f %d/%d/%d %d/%d/%d %d/%d/%d %d/%d/%d\n" % (a, a, a, b, b, b, c, c, c, d, d, d))
    with open(out, "w") as f:
        f.write("".join(rows))


main()
