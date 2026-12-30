#!/usr/bin/env python3
"""Deterministic 1024 x 768 TIFF files for the benchmark (zero dependencies).

usage: gen_corpus.py <out_dir>

One picture (smooth gradients, a grid and pseudo-random grain) in the layouts common
writers produce: 64 rows a strip, little-endian, one file per compression.
"""
import array
import struct
import sys
import zlib
from pathlib import Path

W, H, ROWS = 1024, 768, 64


def picture():
    out = bytearray(W * H * 3)
    seed = 0x9E3779B9
    p = 0
    for y in range(H):
        for x in range(W):
            seed = (seed * 1664525 + 1013904223) & 0xFFFFFFFF
            grain = seed >> 30
            edge = 60 if x % 64 < 2 or y % 64 < 2 else 0
            out[p] = min(255, x // 5 + edge + grain)
            out[p + 1] = min(255, y // 4 + edge)
            out[p + 2] = min(255, (x + y) // 8 + grain)
            p += 3
    return bytes(out)


def difference(strip, stride, back):
    out = bytearray(strip)
    for start in range(0, len(strip), stride):
        for i in range(start + stride - 1, start + back - 1, -1):
            out[i] = (out[i] - out[i - back]) & 255
    return bytes(out)


def packbits(strip, stride):
    out = bytearray()
    for start in range(0, len(strip), stride):
        row = strip[start:start + stride]
        i = 0
        while i < stride:
            run = 1
            while run < 128 and i + run < stride and row[i + run] == row[i]:
                run += 1
            if run > 1:
                out += bytes((257 - run, row[i]))
                i += run
                continue
            j = i + 1
            while j < stride and j - i < 128 and not (j + 1 < stride and row[j] == row[j + 1]):
                j += 1
            out.append(j - i - 1)
            out += row[i:j]
            i = j
    return bytes(out)


def lzw(strip):
    out = bytearray()
    acc = bits = 0

    def put(code, width):
        nonlocal acc, bits
        acc = (acc << width) | code
        bits += width
        while bits >= 8:
            bits -= 8
            out.append(acc >> bits)
            acc &= (1 << bits) - 1

    table, following, width = {}, 258, 9
    put(256, 9)
    code = strip[0]
    for v in strip[1:]:
        key = (code << 8) | v
        known = table.get(key)
        if known is not None:
            code = known
            continue
        put(code, width)
        table[key] = following
        following += 1
        if following == 4095:
            put(256, width)
            table, following, width = {}, 258, 9
        elif following in (512, 1024, 2048):
            width += 1
        code = v
    put(code, width)
    # The reader adds an entry for that code too, and may widen.
    if following + 1 in (512, 1024, 2048):
        width += 1
    put(257, width)
    if bits:
        out.append((acc << (8 - bits)) & 255)
    return bytes(out)


def write(path, pixels, samples, bits, compression, predictor, pack):
    stride = W * samples * bits // 8
    strips = [pack(pixels[y * stride:(y + ROWS) * stride], stride) for y in range(0, H, ROWS)]
    data = bytearray(b"II*\0\0\0\0\0")
    offsets = []
    for s in strips:
        offsets.append(len(data))
        data += s + b"\0" * (len(s) % 2)
    tags = [(256, 4, [W]), (257, 4, [H]), (258, 3, [bits] * samples), (259, 3, [compression]),
            (262, 3, [2 if samples == 3 else 1]), (273, 4, offsets), (277, 3, [samples]), (278, 4, [ROWS]),
            (279, 4, [len(s) for s in strips]), (317, 3, [predictor])]
    fields = []
    for tag, kind, values in tags:
        raw = struct.pack("<%d%s" % (len(values), "H" if kind == 3 else "I"), *values)
        if len(raw) > 4:
            at = len(data)
            data += raw
            raw = struct.pack("<I", at)
        fields.append(struct.pack("<HHI", tag, kind, len(values)) + raw.ljust(4, b"\0"))
    data[4:8] = struct.pack("<I", len(data))
    data += struct.pack("<H", len(fields)) + b"".join(fields) + b"\0" * 4
    path.write_bytes(data)


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    rgb = picture()
    gray16 = array.array("H", (rgb[i] * 257 for i in range(0, len(rgb), 3)))
    if sys.byteorder == "big":
        gray16.byteswap()
    write(out / "rgb8_raw.tiff", rgb, 3, 8, 1, 1, lambda s, _: s)
    write(out / "rgb8_packbits.tiff", rgb, 3, 8, 32773, 1, packbits)
    write(out / "rgb8_lzw_predictor.tiff", rgb, 3, 8, 5, 2, lambda s, stride: lzw(difference(s, stride, 3)))
    write(out / "rgb8_deflate_predictor.tiff", rgb, 3, 8, 8, 2,
          lambda s, stride: zlib.compress(difference(s, stride, 3), 6))
    write(out / "gray16_lzw.tiff", gray16.tobytes(), 1, 16, 5, 1, lambda s, _: lzw(s))


if __name__ == "__main__":
    main()
