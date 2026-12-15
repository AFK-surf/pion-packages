#!/usr/bin/env python3
"""Head-to-head Pion vs Rust (`ttf-parser`) benchmark for `packages/texmath_outline`.

Generates an identical minimal TrueType font and identical positioned math layout batch
in a temporary directory, then runs `scripts/bench_compare.py` with mandatory byte-for-byte
full-SVG stdout SHA-256 verification (--warmup 1 --rounds 5, strictly alternating order).
"""
import os
import struct
import subprocess
import sys
import tempfile


def build_simple_glyph(pts):
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    g = bytearray()
    g += struct.pack(">hhhhhHH", 1, min(xs), min(ys), max(xs), max(ys), len(pts) - 1, 0)
    for _, _, on_curve in pts:
        g.append(1 if on_curve else 0)
    px = 0
    for x, _, _ in pts:
        g += struct.pack(">h", x - px)
        px = x
    py = 0
    for _, y, _ in pts:
        g += struct.pack(">h", y - py)
        py = y
    while len(g) % 4 != 0:
        g.append(0)
    return bytes(g)


def build_bench_ttf():
    g0 = b""
    g1 = b""
    g2 = build_simple_glyph([
        (50, 0, True), (450, 0, True), (450, 650, True), (250, 750, False), (50, 650, True),
    ])
    g3 = build_simple_glyph([
        (100, -150, True), (350, -150, True), (420, 350, False),
        (350, 850, True), (100, 850, True), (40, 350, False),
    ])
    glyphs = [g0, g1, g2, g3]
    num_glyphs = len(glyphs)
    glyf = bytearray()
    loca = bytearray()
    for g in glyphs:
        loca += struct.pack(">I", len(glyf))
        glyf += g
    loca += struct.pack(">I", len(glyf))

    head = struct.pack(
        ">IIIIHH16shhhhHHhhh",
        0x00010000, 0x00010000, 0, 0x5F0F3CF5, 0x000B, 1000,
        b"\x00" * 16, 0, -200, 800, 900, 0, 8, 2, 1, 0,
    )
    maxp = struct.pack(">IH26s", 0x00010000, num_glyphs, b"\x00" * 26)
    hhea = struct.pack(">IhhhH22sH", 0x00010000, 850, -200, 0, 800, b"\x00" * 22, num_glyphs)
    hmtx = b"".join(struct.pack(">Hh", adv, 0) for adv in (500, 250, 500, 450))

    segs = [
        (0x0020, 0x0020, 1),
        (0x0021, 0x007E, 2),
        (0x0391, 0x03C9, 3),
        (0x2211, 0x2212, 3),
        (0x221A, 0x221A, 3),
        (0x221E, 0x221E, 3),
        (0x222B, 0x222B, 3),
        (0xFFFF, 0xFFFF, 0),
    ]
    seg_count = len(segs)
    seg_count_x2 = seg_count * 2
    search_range = 2
    entry_selector = 0
    while search_range * 2 <= seg_count_x2:
        search_range *= 2
        entry_selector += 1
    range_shift = seg_count_x2 - search_range

    glyph_id_array = []
    id_deltas = []
    id_range_offsets = []
    for si, (sc, ec, gid) in enumerate(segs):
        if sc == ec:
            id_deltas.append((gid - sc) & 0xFFFF)
            id_range_offsets.append(0)
        else:
            byte_off = (seg_count - si) * 2 + len(glyph_id_array) * 2
            id_deltas.append(0)
            id_range_offsets.append(byte_off)
            glyph_id_array.extend([gid] * (ec - sc + 1))

    sub_len = 16 + seg_count * 8 + len(glyph_id_array) * 2
    sub = bytearray()
    sub += struct.pack(">HHHHHHH", 4, sub_len, 0, seg_count_x2, search_range, entry_selector, range_shift)
    for _, ec, _ in segs:
        sub += struct.pack(">H", ec)
    sub += struct.pack(">H", 0)
    for sc, _, _ in segs:
        sub += struct.pack(">H", sc)
    for d in id_deltas:
        sub += struct.pack(">H", d)
    for ro in id_range_offsets:
        sub += struct.pack(">H", ro)
    for g in glyph_id_array:
        sub += struct.pack(">H", g)
    cmap = struct.pack(">HHHH I", 0, 1, 3, 1, 12) + bytes(sub)

    tables = sorted([
        (b"cmap", cmap),
        (b"glyf", bytes(glyf)),
        (b"head", head),
        (b"hhea", hhea),
        (b"hmtx", hmtx),
        (b"loca", bytes(loca)),
        (b"maxp", maxp),
    ])
    sfnt = bytearray(struct.pack(">IHHHH", 0x00010000, len(tables), 0, 0, 0))
    off = 12 + len(tables) * 16
    offsets = []
    for tag, data in tables:
        offsets.append(off)
        sfnt += tag + struct.pack(">III", 0, off, len(data))
        off += len(data)
        while off % 4 != 0:
            off += 1
    for i, (_, data) in enumerate(tables):
        sfnt += b"\x00" * (offsets[i] - len(sfnt))
        sfnt += data
    sfnt += b"\x00" * (off - len(sfnt))
    return bytes(sfnt)


def build_layout_ops_tsv():
    """10 representative math formula layouts (glyphs + fraction/vinculum/overline rules)."""
    lines = []
    # 1. Quadratic formula
    lines += [
        "F\t8.5\t1.4\t0.7",
        "G\t120\t0.0\t0.0\t1.0\t",
        "G\t61\t0.8\t0.0\t1.0\t",
        "G\t8722\t1.8\t0.65\t0.85\t",
        "G\t98\t2.5\t0.65\t0.85\t",
        "G\t43\t3.2\t0.65\t0.85\t",
        "G\t8730\t4.0\t0.65\t0.85\t",
        "R\t4.7\t1.35\t3.2\t0.04\t",
        "G\t98\t4.8\t0.65\t0.85\t",
        "G\t50\t5.3\t0.95\t0.6\t",
        "G\t8722\t5.8\t0.65\t0.85\t",
        "G\t52\t6.4\t0.65\t0.85\t",
        "G\t97\t6.9\t0.65\t0.85\t",
        "G\t99\t7.4\t0.65\t0.85\t",
        "R\t1.7\t0.23\t6.3\t0.04\t",
        "G\t50\t4.2\t-0.65\t0.85\t",
        "G\t97\t4.8\t-0.65\t0.85\t",
    ]
    # 2. Summation with Greek
    lines += [
        "F\t6.2\t1.6\t1.1",
        "G\t8721\t0.0\t0.0\t1.4\t",
        "G\t105\t0.1\t-0.95\t0.7\t",
        "G\t61\t0.4\t-0.95\t0.7\t",
        "G\t49\t0.8\t-0.95\t0.7\t",
        "G\t110\t0.4\t1.15\t0.7\t",
        "G\t945\t1.6\t0.0\t1.0\t",
        "G\t105\t2.2\t-0.25\t0.7\t",
        "G\t50\t2.2\t0.45\t0.7\t",
        "G\t61\t3.0\t0.0\t1.0\t",
        "G\t960\t3.9\t0.0\t1.0\t",
    ]
    # 3. 2x2 Matrix
    lines += [
        "F\t4.5\t1.4\t0.9",
        "G\t40\t0.0\t0.0\t1.6\t",
        "G\t97\t0.8\t0.6\t1.0\t",
        "G\t98\t2.4\t0.6\t1.0\t",
        "G\t99\t0.8\t-0.6\t1.0\t",
        "G\t100\t2.4\t-0.6\t1.0\t",
        "G\t41\t3.6\t0.0\t1.6\t",
    ]
    # 4. Colored polynomial + overline
    lines += [
        "F\t5.8\t1.1\t0.2",
        "G\t102\t0.0\t0.0\t1.0\t#e11d48",
        "G\t40\t0.5\t0.0\t1.0\t#e11d48",
        "G\t120\t0.9\t0.0\t1.0\t#e11d48",
        "G\t41\t1.5\t0.0\t1.0\t#e11d48",
        "G\t61\t2.2\t0.0\t1.0\t",
        "G\t945\t3.0\t0.0\t1.0\tblue",
        "G\t120\t3.7\t0.0\t1.0\tblue",
        "R\t3.0\t0.88\t1.2\t0.04\tblue",
    ]
    # 5-10: replicate varied scaled formulas for 10-formula corpus
    for k in range(6):
        lines += [
            f"F\t5.0\t1.2\t0.6",
            f"G\t{97 + k}\t0.0\t0.0\t1.0\t",
            f"G\t43\t0.7\t0.0\t1.0\t",
            f"G\t{98 + k}\t1.5\t0.55\t0.7\t",
            f"R\t1.4\t0.23\t1.5\t0.04\t",
            f"G\t{99 + k}\t1.5\t-0.55\t0.7\t",
            f"G\t61\t3.2\t0.0\t1.0\t",
            f"G\t{945 + k}\t4.0\t0.0\t1.0\t",
        ]
    return "\n".join(lines) + "\n"


def main():
    pionc = os.environ.get("PIONC", "pionc")
    bench_dir = os.path.dirname(os.path.abspath(__file__))
    repo_root = os.path.dirname(os.path.dirname(os.path.dirname(bench_dir)))
    bench_compare = os.path.join(repo_root, "scripts", "bench_compare.py")
    pion_pkg = os.path.join(bench_dir, "pion_bench")
    rust_pkg = os.path.join(bench_dir, "rust_bench")

    with tempfile.TemporaryDirectory() as tmp:
        font_path = os.path.join(tmp, "bench.ttf")
        ops_path = os.path.join(tmp, "layout_ops.tsv")
        with open(font_path, "wb") as f:
            f.write(build_bench_ttf())
        with open(ops_path, "w", encoding="utf-8") as f:
            f.write(build_layout_ops_tsv())

        pion_bin = os.path.join(tmp, "pion_bench")
        subprocess.run([pionc, "build", "--release", "-o", pion_bin, pion_pkg], check=True)

        rust_target = os.path.join(tmp, "rust_target")
        env = dict(os.environ)
        env["CARGO_TARGET_DIR"] = rust_target
        subprocess.run(
            ["cargo", "build", "--release", "--manifest-path", os.path.join(rust_pkg, "Cargo.toml")],
            check=True,
            env=env,
        )
        rust_bin = os.path.join(rust_target, "release", "texmath_outline_rust_bench")

        iters = 500
        ops = 10 * iters
        print("=== Head-to-head: Pion texmath_outline vs Rust ttf-parser (5,000 outline+SVG renders) ===")
        subprocess.run(
            [
                sys.executable,
                bench_compare,
                "--title",
                "texmath_outline vs Rust ttf-parser (10 layouts x 500 -> SVG)",
                "--warmup",
                "1",
                "--rounds",
                "5",
                "--ops",
                str(ops),
                "--baseline",
                "rust",
                "--impl",
                f"rust={rust_bin} {font_path} {ops_path} {iters}",
                "--impl",
                f"pion={pion_bin} compare {font_path} {ops_path} {iters}",
            ],
            check=True,
        )

        print("\n=== End-to-end Pion tex_to_svg (parse + layout + outline + SVG, 10 formulas x 500) ===")
        subprocess.run(
            [
                sys.executable,
                bench_compare,
                "--title",
                "texmath_outline end-to-end tex_to_svg (10 formulas x 500)",
                "--warmup",
                "1",
                "--rounds",
                "5",
                "--ops",
                str(ops),
                "--impl",
                f"pion_e2e={pion_bin} e2e {font_path} {iters}",
            ],
            check=True,
        )


if __name__ == "__main__":
    main()
