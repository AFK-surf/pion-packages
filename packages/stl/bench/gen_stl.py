#!/usr/bin/env python3
"""Generate deterministic binary and ASCII STL grids for head-to-head benchmarking."""
import math
import struct
import sys


def grid_triangles(n: int):
    for y in range(n):
        for x in range(n):
            x0, x1 = float(x), float(x + 1)
            y0, y1 = float(y), float(y + 1)
            z00 = math.sin(x * 0.1) * math.cos(y * 0.1)
            z10 = math.sin((x + 1) * 0.1) * math.cos(y * 0.1)
            z11 = math.sin((x + 1) * 0.1) * math.cos((y + 1) * 0.1)
            z01 = math.sin(x * 0.1) * math.cos((y + 1) * 0.1)
            yield (0.0, 0.0, 1.0, x0, y0, z00, x1, y0, z10, x1, y1, z11)
            yield (0.0, 0.0, 1.0, x0, y0, z00, x1, y1, z11, x0, y1, z01)


def write_binary(path: str, n: int) -> None:
    count = n * n * 2
    header = b"solid binary-grid-benchmark" + b"\x00" * (80 - len(b"solid binary-grid-benchmark"))
    pack = struct.Struct("<12fH").pack
    with open(path, "wb") as f:
        f.write(header)
        f.write(struct.pack("<I", count))
        for tri in grid_triangles(n):
            f.write(pack(*tri, 0))


def write_ascii(path: str, n: int) -> None:
    lines = ["solid grid\n"]
    for nx, ny, nz, x0, y0, z0, x1, y1, z1, x2, y2, z2 in grid_triangles(n):
        lines.append(
            f"  facet normal {nx:.6g} {ny:.6g} {nz:.6g}\n"
            f"    outer loop\n"
            f"      vertex {x0:.6g} {y0:.6g} {z0:.6g}\n"
            f"      vertex {x1:.6g} {y1:.6g} {z1:.6g}\n"
            f"      vertex {x2:.6g} {y2:.6g} {z2:.6g}\n"
            f"    endloop\n"
            f"  endfacet\n"
        )
    lines.append("endsolid grid\n")
    with open(path, "w", encoding="ascii") as f:
        f.writelines(lines)


def main() -> None:
    mode = sys.argv[1]
    out = sys.argv[2]
    n = int(sys.argv[3])
    if mode == "binary":
        write_binary(out, n)
    elif mode == "ascii":
        write_ascii(out, n)
    else:
        raise SystemExit(f"unknown mode: {mode}")


if __name__ == "__main__":
    main()
