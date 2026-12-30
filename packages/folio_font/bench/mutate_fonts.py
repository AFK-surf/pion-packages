#!/usr/bin/env python3
"""Writes damaged copies of fonts, the same ones for the same arguments (zero dependencies).

    mutate_fonts.py <out-dir> <count> <font>...

Each copy has 1 to 8 changed bytes: in an SFNT font mostly inside the tables that hinting reads, elsewhere anywhere.
"""
import os
import random
import sys

TABLES = [b"glyf", b"loca", b"cmap", b"GSUB", b"CFF ", b"head", b"maxp", b"hhea", b"hmtx", b"OS/2", b"name", b"GDEF"]


def ranges(data):
    """The byte ranges to damage, each as likely as any other."""
    if data[:4] not in (b"\0\1\0\0", b"true", b"OTTO"):
        return [(0, min(len(data), 2048)), (0, len(data))]
    out = [(0, min(len(data), 12 + int.from_bytes(data[4:6], "big") * 16))]
    for i in range(int.from_bytes(data[4:6], "big")):
        record = data[12 + i * 16:28 + i * 16]
        start, length = int.from_bytes(record[8:12], "big"), int.from_bytes(record[12:16], "big")
        if record[:4] in TABLES and length and start + length <= len(data):
            out.append((start, start + length))
            # The start of a table has its offsets and counts.
            out.append((start, start + min(length, 64)))
    return out


def main():
    out, count, fonts = sys.argv[1], int(sys.argv[2]), sorted(sys.argv[3:])
    os.makedirs(out, exist_ok=True)
    for i in range(count):
        rng = random.Random(i)
        path = fonts[i % len(fonts)]
        with open(path, "rb") as handle:
            data = bytearray(handle.read())
        places = ranges(data)
        for _ in range(rng.randint(1, 8)):
            start, end = rng.choice(places)
            if end > start:
                data[rng.randrange(start, end)] = rng.choice([0, 1, 0x7F, 0x80, 0xFF, rng.randrange(256)])
        with open(os.path.join(out, "mut%05d-%s" % (i, os.path.basename(path))), "wb") as handle:
            handle.write(data)


main()
