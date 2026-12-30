#!/usr/bin/env python3
"""Deterministic header corpus: `gen_corpus.py <dir>`. Prints the total byte count.

One file per layout, with the metadata a camera or phone writes before the size:
a JPEG with a 24 KB EXIF segment (thumbnail included) and an ICC profile, a HEIC of
48 grid tiles plus a thumbnail (the layout of iPhone photos), and an AVIF with an
alpha item. Pixel data is filler: neither implementation reads it.
"""
import pathlib
import struct
import sys

OUT = pathlib.Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)
FILL = bytes((i * 37 + 11) & 0x7F for i in range(4096))


def riff(kind, body):
    padded = body + b"\0" * (len(body) % 2)
    return b"RIFF" + struct.pack("<I", 12 + len(padded)) + b"WEBP" + kind + struct.pack("<I", len(body)) + padded


def segment(marker, body):
    return struct.pack(">BBH", 0xFF, marker, len(body) + 2) + body


def sof(width, height):
    return segment(0xC0, struct.pack(">BHHB", 8, height, width, 3) + bytes([1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1]))


def jpeg():
    tags = sorted([0x010E, 0x010F, 0x0110, 0x0112, 0x011A, 0x011B, 0x0128, 0x0131, 0x0132, 0x0213, 0x8769, 0x8825])
    ifd = struct.pack("<H", len(tags))
    for tag in tags:
        ifd += struct.pack("<HHIHH", tag, 3, 1, 6 if tag == 0x0112 else 1, 0)
    tiff = b"II*\0" + struct.pack("<I", 8) + ifd + struct.pack("<I", 0)
    exif = b"Exif\0\0" + tiff + FILL * 4 + b"\xff\xd8" + sof(160, 120) + FILL * 2 + b"\xff\xd9"
    return b"\xff\xd8" + segment(0xE1, exif) + segment(0xE2, b"ICC_PROFILE\0\1\1" + FILL[:546]) + segment(0xDB, b"\0" * 65) \
        + sof(4032, 3024) + segment(0xDA, b"\3" + b"\0" * 9) + FILL


def box(kind, body):
    return struct.pack(">I", 8 + len(body)) + kind + body


def full(kind, body, version=0, flags=0):
    return box(kind, struct.pack(">I", version << 24 | flags) + body)


def ispe(width, height):
    return full(b"ispe", struct.pack(">II", width, height))


def heif(brand, codec, items, primary, properties):
    """items: (id, type, property indices)"""
    infe = b"".join(full(b"infe", struct.pack(">HH", i, 0) + kind + b"\0", 2) for i, kind, _ in items)
    iloc = b"".join(struct.pack(">HHHII", i, 0, 1, 4096 + i * 64, 64) for i, _, _ in items)
    ipma = b"".join(struct.pack(">HB", i, len(p)) + bytes(p) for i, _, p in items)
    meta = full(b"meta", b"".join([
        full(b"hdlr", b"\0\0\0\0pict" + b"\0" * 13),
        full(b"pitm", struct.pack(">H", primary)),
        full(b"iinf", struct.pack(">H", len(items)) + infe),
        box(b"iprp", box(b"ipco", b"".join(properties)) + full(b"ipma", struct.pack(">I", len(items)) + ipma)),
        full(b"iloc", b"\x44\0" + struct.pack(">H", len(items)) + iloc),
    ]))
    return box(b"ftyp", brand + b"\0\0\0\0mif1miaf" + brand) + meta + box(b"mdat", FILL)


def heic():
    tiles = [(i, b"hvc1", [0x81, 2]) for i in range(1, 49)]
    items = tiles + [(49, b"grid", [3, 0x84]), (50, b"hvc1", [0x85, 6, 0x84])]
    properties = [box(b"hvcC", FILL[:112]), ispe(512, 512), ispe(4032, 3024), box(b"irot", b"\3"), box(b"hvcC", FILL[:112]), ispe(320, 240)]
    return heif(b"heic", b"hvc1", items, 49, properties)


def avif():
    properties = [ispe(1920, 1080), full(b"pixi", b"\3\x08\x08\x08"), box(b"av1C", b"\x81\0\x0c\0"), box(b"colr", b"nclx" + b"\0" * 7)]
    return heif(b"avif", b"av01", [(1, b"av01", [1, 2, 0x83, 4]), (2, b"av01", [1, 0x83])], 1, properties)


files = {
    "a.png": b"\x89PNG\r\n\x1a\n" + struct.pack(">I4sIIBBBBB", 13, b"IHDR", 1000, 1500, 8, 2, 0, 0, 0) + b"\0" * 4 + FILL,
    "b.gif": b"GIF89a" + struct.pack("<HH", 640, 480) + b"\0\0\0" + FILL,
    "c_vp8x.webp": riff(b"VP8X", b"\x10\0\0\0" + (1919).to_bytes(3, "little") + (1079).to_bytes(3, "little")) + FILL,
    "d_vp8l.webp": riff(b"VP8L", b"\x2f" + struct.pack("<I", 799 | 1199 << 14) + FILL),
    "e_vp8.webp": riff(b"VP8 ", b"\x30\1\0\x9d\1\x2a" + struct.pack("<HH", 176, 144) + FILL),
    "f.jpg": jpeg(),
    "g.heic": heic(),
    "h.avif": avif(),
}
for name, data in files.items():
    (OUT / name).write_bytes(data)
print(sum(map(len, files.values())))
