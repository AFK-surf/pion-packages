#!/usr/bin/env python3
"""Deterministic benchmark input for packages/djvu/bench (Python 3.8+, standard library only).

Draws five synthetic pages from the glyph table and the generator below, encodes them with the
DjVu command-line encoders installed on the machine (`cjb2`, `c44`, `cpaldjvu`, `djvm`, called
as black boxes) and bundles them into one multi-page document:

  page 1  2480x3508  bilevel text page                      Sjbz
  page 2  1600x1200  colour photo, three wavelet chunks     BG44
  page 3  1654x2339  text over paper, wavelet foreground    Sjbz + FG44 + BG44
  page 4  1240x1754  coloured text, palette foreground      Sjbz + FGbz + BG44
  page 5  1024x1024  grayscale photo                        BG44

    gen_inputs.py OUT.djvu          write the bundle
    gen_inputs.py --check FILE      regenerate and compare with FILE byte for byte
    gen_inputs.py --shared OUT      bundle ten pages using one original JB2 fixture dictionary
    gen_inputs.py --shared --check FILE  verify the shared-dictionary bundle

No external image, font or document is used. The committed `inputs/mixed_5p.djvu` was written
by this script with the encoder version recorded in docs/data/djvu_bench.json; another encoder
version may produce different bytes, in which case `--check` fails and the committed file stays
the benchmark input.
"""
import os
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile

GLYPHS = {
    "A": ("01110", "10001", "10001", "11111", "10001", "10001", "10001"),
    "B": ("11110", "10001", "10001", "11110", "10001", "10001", "11110"),
    "C": ("01111", "10000", "10000", "10000", "10000", "10000", "01111"),
    "D": ("11110", "10001", "10001", "10001", "10001", "10001", "11110"),
    "E": ("11111", "10000", "10000", "11110", "10000", "10000", "11111"),
    "F": ("11111", "10000", "10000", "11110", "10000", "10000", "10000"),
    "H": ("10001", "10001", "10001", "11111", "10001", "10001", "10001"),
    "I": ("111", "010", "010", "010", "010", "010", "111"),
    "K": ("10001", "10010", "10100", "11000", "10100", "10010", "10001"),
    "L": ("10000", "10000", "10000", "10000", "10000", "10000", "11111"),
    "M": ("10001", "11011", "10101", "10101", "10001", "10001", "10001"),
    "N": ("10001", "11001", "10101", "10011", "10001", "10001", "10001"),
    "O": ("01110", "10001", "10001", "10001", "10001", "10001", "01110"),
    "P": ("11110", "10001", "10001", "11110", "10000", "10000", "10000"),
    "R": ("11110", "10001", "10001", "11110", "10100", "10010", "10001"),
    "S": ("01111", "10000", "10000", "01110", "00001", "00001", "11110"),
    "T": ("11111", "00100", "00100", "00100", "00100", "00100", "00100"),
    "U": ("10001", "10001", "10001", "10001", "10001", "10001", "01110"),
    "V": ("10001", "10001", "10001", "10001", "10001", "01010", "00100"),
    "X": ("10001", "01010", "00100", "00100", "00100", "01010", "10001"),
    "Z": ("11111", "00001", "00010", "00100", "01000", "10000", "11111"),
    "g": ("00000", "00000", "01111", "10001", "01111", "00001", "01110"),
    "p": ("00000", "00000", "11110", "10001", "11110", "10000", "10000"),
    ".": ("0", "0", "0", "0", "0", "0", "1"),
    "-": ("0000", "0000", "0000", "1111", "0000", "0000", "0000"),
}
DESCENDERS = {"g": 2, "p": 2}
LETTERS = "ABCDEFHIKLMNOPRSTUVXZgp"


class Lcg:
    def __init__(self, seed):
        self.state = seed & 0xFFFFFFFF

    def below(self, n):
        self.state = (self.state * 1664525 + 1013904223) & 0xFFFFFFFF
        return (self.state >> 8) % n


def text_layout(width, height, scale, seed, margin):
    """Yields (char, x, y, noise_pixels) for a page filled with pseudo-random words."""
    rng = Lcg(seed)
    y = margin
    while y + 10 * scale < height - margin:
        x = margin
        while True:
            word = [LETTERS[rng.below(len(LETTERS))] for _ in range(2 + rng.below(7))]
            if rng.below(6) == 0:
                word.append(".-"[rng.below(2)])
            need = sum((len(GLYPHS[c][0]) + 1) * scale for c in word)
            if x + need > width - margin:
                break
            for c in word:
                flips = ()
                if rng.below(7) == 0:
                    flips = tuple((rng.below(len(GLYPHS[c][0]) * scale), rng.below(7 * scale))
                                  for _ in range(1 + rng.below(2)))
                yield c, x, y, flips
                x += (len(GLYPHS[c][0]) + 1) * scale
            x += 3 * scale
        y += 10 * scale + (scale if rng.below(9) == 0 else 0)


def draw_text(rows, layout, scale, value=1):
    """rows: list of bytearray, one byte per pixel. Returns the list of (x, y, w, h) glyph boxes."""
    one = bytes([value])
    boxes = []
    for c, x, y, flips in layout:
        glyph = GLYPHS[c]
        top = y + DESCENDERS.get(c, 0) * scale
        for r, line in enumerate(glyph):
            for col, bit in enumerate(line):
                if bit == "1":
                    x0 = x + col * scale
                    for yy in range(top + r * scale, top + (r + 1) * scale):
                        rows[yy][x0:x0 + scale] = one * scale
        for fx, fy in flips:
            rows[top + fy][x + fx] = 0 if rows[top + fy][x + fx] else value
        boxes.append((x, top, len(glyph[0]) * scale, 7 * scale))
    return boxes


def pbm(rows, width):
    out = bytearray(b"P4\n%d %d\n" % (width, len(rows)))
    pad = (-width) % 8
    table = bytes(48 + (1 if i else 0) for i in range(256))
    for row in rows:
        bits = row.translate(table) + b"0" * pad
        out += int(bits, 2).to_bytes(len(bits) // 8, "big")
    return bytes(out)


def bilevel_page(width, height, scale, seed):
    rows = [bytearray(width) for _ in range(height)]
    margin = 12 * scale
    draw_text(rows, text_layout(width, height, scale, seed, margin), scale)
    rng = Lcg(seed ^ 0x5EED)
    for y in (margin // 2, height - margin // 2):                    # two rules
        for yy in range(y, y + scale):
            rows[yy][margin:width - margin] = b"\x01" * (width - 2 * margin)
    bx, by = width - margin - 40 * scale, height // 2                # a block of non-text noise
    for yy in range(by, by + 24 * scale):
        rows[yy][bx:bx + 40 * scale] = bytes(1 if rng.below(3) == 0 else 0 for _ in range(40 * scale))
    return pbm(rows, width)


def photo_rows(width, height, seed):
    """Gradients, soft discs, flat boxes, a grid and grain; yields one RGB row (bytes) at a time."""
    rng = Lcg(seed)
    discs = [(rng.below(width), rng.below(height), width // 12 + rng.below(width // 4),
              rng.below(256), rng.below(256), rng.below(256)) for _ in range(7)]
    boxes = [(rng.below(width), rng.below(height), 8 + rng.below(width // 6), 8 + rng.below(height // 6),
              rng.below(256), rng.below(256), rng.below(256)) for _ in range(9)]
    tile = bytes(rng.below(7) for _ in range(4096))
    red = [(x * 255) // (width - 1) for x in range(width)]
    for y in range(height):
        green = (y * 255) // (height - 1)
        r = list(red)
        g = [green] * width
        b = [((x + y) * 255) // (width + height - 2) for x in range(width)]
        for cx, cy, rad, cr, cg, cb in discs:
            dy2 = (y - cy) * (y - cy)
            if dy2 >= rad * rad:
                continue
            half = int((rad * rad - dy2) ** 0.5)
            while half * half > rad * rad - dy2:                     # exact integer square root
                half -= 1
            while (half + 1) * (half + 1) <= rad * rad - dy2:
                half += 1
            for x in range(max(0, cx - half), min(width, cx + half + 1)):
                k = 256 - (((x - cx) * (x - cx) + dy2) * 256) // (rad * rad)
                r[x] += ((cr - r[x]) * k) >> 8
                g[x] += ((cg - g[x]) * k) >> 8
                b[x] += ((cb - b[x]) * k) >> 8
        for bx, by, bw, bh, cr, cg, cb in boxes:
            if by <= y < by + bh:
                for x in range(bx, min(width, bx + bw)):
                    r[x], g[x], b[x] = cr, cg, cb
        grid = 45 if y % 64 < 2 else 0
        off = (y * 37) % 4096
        row = bytearray(width * 3)
        for x in range(width):
            t = tile[(off + x * 7) & 4095] - 3 - (grid if grid else 45 if x % 64 < 2 else 0)
            v = r[x] + t
            row[3 * x] = 0 if v < 0 else 255 if v > 255 else v
            v = g[x] + t
            row[3 * x + 1] = 0 if v < 0 else 255 if v > 255 else v
            v = b[x] - t
            row[3 * x + 2] = 0 if v < 0 else 255 if v > 255 else v
        yield bytes(row)


def ppm_photo(width, height, seed):
    return b"P6\n%d %d\n255\n" % (width, height) + b"".join(photo_rows(width, height, seed))


def pgm_photo(width, height, seed):
    out = bytearray(b"P5\n%d %d\n255\n" % (width, height))
    for row in photo_rows(width, height, seed):
        out += bytes((row[i] * 77 + row[i + 1] * 150 + row[i + 2] * 29) >> 8 for i in range(0, len(row), 3))
    return bytes(out)


def palette_page(width, height, scale, seed):
    """Cream paper with text lines in six flat colours, as an RGB picture."""
    inks = ((0, 0, 0), (170, 20, 20), (20, 60, 160), (10, 110, 50), (120, 40, 130), (150, 90, 10))
    index = [bytearray(width) for _ in range(height)]
    margin = 10 * scale
    line_ink = {}
    layout = []
    rng = Lcg(seed ^ 0xC0105)
    for item in text_layout(width, height, scale, seed, margin):
        if item[2] not in line_ink:
            line_ink[item[2]] = 1 + rng.below(len(inks))
        layout.append(item)
    for item in layout:
        draw_text(index, (item,), scale, line_ink[item[2]])
    table = bytearray()
    for value in range(256):
        table += bytes(inks[value - 1]) if 0 < value <= len(inks) else bytes((250, 244, 228))
    out = bytearray(b"P6\n%d %d\n255\n" % (width, height))
    for row in index:
        out += b"".join(table[3 * v:3 * v + 3] for v in row)
    return bytes(out)


def run(*argv):
    result = subprocess.run(argv, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if result.returncode != 0:
        raise SystemExit("%s failed: %s" % (argv[0], result.stdout.decode("utf-8", "replace")))


def chunks_of(path):
    """Chunks (id, payload) of a single-page file written by an encoder."""
    data = open(path, "rb").read()
    if data[:8] != b"AT&TFORM" or data[12:16] != b"DJVU":
        raise SystemExit("unexpected encoder output: " + path)
    end = 12 + struct.unpack(">I", data[8:12])[0]
    pos, out = 16, []
    while pos + 8 <= end:
        size = struct.unpack(">I", data[pos + 4:pos + 8])[0]
        out.append((data[pos:pos + 4], data[pos + 8:pos + 8 + size]))
        pos += 8 + size + (size & 1)
    return out


def single_page(chunks):
    body = b"DJVU"
    for cid, payload in chunks:
        body += cid + struct.pack(">I", len(payload)) + payload + (b"\0" if len(payload) & 1 else b"")
    return b"AT&TFORM" + struct.pack(">I", len(body)) + body


def build(out_path):
    for tool in ("cjb2", "c44", "cpaldjvu", "djvm"):
        if shutil.which(tool) is None:
            raise SystemExit("missing encoder on PATH: " + tool)
    tmp = tempfile.mkdtemp(prefix="djvu-bench-inputs-")
    try:
        def path(name):
            return os.path.join(tmp, name)

        def write(name, data):
            with open(path(name), "wb") as handle:
                handle.write(data)

        # page 1: bilevel text
        write("p1.pbm", bilevel_page(2480, 3508, 5, 101))
        run("cjb2", "-dpi", "300", path("p1.pbm"), path("p1.djvu"))
        # page 2: colour photo
        write("p2.ppm", ppm_photo(1600, 1200, 202))
        run("c44", "-dpi", "150", path("p2.ppm"), path("p2.djvu"))
        # page 3: mask + wavelet foreground (1/12) + wavelet background (1/3)
        width, height = 1654, 2339
        write("p3.pbm", bilevel_page(width, height, 4, 303))
        run("cjb2", "-dpi", "200", path("p3.pbm"), path("p3m.djvu"))
        write("p3b.ppm", ppm_photo(-(-width // 3), -(-height // 3), 304))
        run("c44", path("p3b.ppm"), path("p3b.djvu"))
        write("p3f.ppm", ppm_photo(-(-width // 12), -(-height // 12), 305))
        run("c44", "-slice", "100", path("p3f.ppm"), path("p3f.djvu"))
        mask = dict(chunks_of(path("p3m.djvu")))
        info = struct.pack(">HHBB", width, height, 24, 0) + struct.pack("<H", 200) + bytes((22, 1))
        layers = [(b"INFO", info), (b"Sjbz", mask[b"Sjbz"])]
        layers += [(b"FG44", data) for cid, data in chunks_of(path("p3f.djvu")) if cid == b"BG44"]
        layers += [(cid, data) for cid, data in chunks_of(path("p3b.djvu")) if cid == b"BG44"]
        write("p3.djvu", single_page(layers))
        # page 4: palette foreground
        write("p4.ppm", palette_page(1240, 1754, 3, 404))
        run("cpaldjvu", "-dpi", "150", "-colors", "16", path("p4.ppm"), path("p4.djvu"))
        # page 5: grayscale photo
        write("p5.pgm", pgm_photo(1024, 1024, 505))
        run("c44", "-dpi", "100", path("p5.pgm"), path("p5.djvu"))
        run("djvm", "-c", path("bundle.djvu"), *[path("p%d.djvu" % n) for n in range(1, 6)])
        data = open(path("bundle.djvu"), "rb").read()
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    if out_path is not None:
        with open(out_path, "wb") as handle:
            handle.write(data)
    return data


def build_shared():
    """Alternate the two original glyph pages that reference the fixture dictionary."""
    fixtures = Path(__file__).resolve().parent.parent / "fixtures" / "m1" / "indirect"
    with tempfile.TemporaryDirectory(prefix="djvu-shared-bench-") as directory:
        tmp = Path(directory)
        shutil.copyfile(fixtures / "shared.iff", tmp / "shared.iff")
        pages = []
        for i in range(10):
            page = tmp / ("shared-%02d.djvu" % (i + 1))
            shutil.copyfile(fixtures / ("p000%d.djvu" % (1 if i % 2 == 0 else 3)), page)
            pages.append(str(page))
        bundle = tmp / "shared_djbz_10p.djvu"
        run("djvm", "-c", str(bundle), *pages)
        return bundle.read_bytes()


def main(argv):
    if argv[1:2] == ["--shared"]:
        if len(argv) == 3:
            data = build_shared()
            Path(argv[2]).write_bytes(data)
            print("%d bytes" % len(data))
            return 0
        if len(argv) == 4 and argv[2] == "--check":
            if build_shared() != Path(argv[3]).read_bytes():
                raise SystemExit("regenerated shared bundle differs from " + argv[3])
            print("ok: regenerated shared bundle is byte-identical")
            return 0
    if len(argv) == 3 and argv[1] == "--check":
        if build(None) != open(argv[2], "rb").read():
            raise SystemExit("regenerated bundle differs from " + argv[2])
        print("ok: regenerated bundle is byte-identical")
        return 0
    if len(argv) == 2 and not argv[1].startswith("-"):
        print("%d bytes" % len(build(argv[1])))
        return 0
    sys.stderr.write(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
