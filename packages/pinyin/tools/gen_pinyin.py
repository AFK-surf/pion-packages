#!/usr/bin/env python3
"""Generate the embedded single-character readings from pinned pinyin-data."""

import argparse
import hashlib
from http.client import HTTPException
from pathlib import Path
import re
import struct
import time
import unicodedata
import urllib.request

REV = "fa9761fff402f8560196b1ba085c437c52b56d7c"
URL = f"https://raw.githubusercontent.com/mozillazg/pinyin-data/{REV}/pinyin.txt"
SHA256 = "6170ab4ff7c9740fe765b1d35e6d3ad43554dd02874199388db513c44dcddf9d"
DATA = Path(__file__).resolve().parents[1] / "data"
BASIC_OUTPUT = DATA / "pinyin_basic.bin"
EXT_OUTPUT = DATA / "pinyin_ext.bin"
BASIC_FIRST = 0x4E00
BASIC_LAST = 0x9FFF
PAGE_SIZE = 64
LIST = 0x8000
TONES = dict(zip("\u0304\u0301\u030c\u0300", range(1, 5)))


def read_source(path):
    if path is None:
        for retries_left in range(3, -1, -1):
            try:
                with urllib.request.urlopen(URL, timeout=20) as response:
                    data = response.read()
                break
            except (OSError, HTTPException):
                if retries_left == 0:
                    raise
                time.sleep(1)
    else:
        data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != SHA256:
        raise ValueError(f"SHA-256 mismatch for {path or URL}")
    result = {}
    for line in data.decode("utf-8").splitlines():
        entry = line.split("#", 1)[0].strip()
        if not entry:
            continue
        cp, raw = entry.split(": ")
        cp = int(cp.removeprefix("U+"), 16)
        if cp in result or not 0 <= cp <= 0x10FFFF or 0xD800 <= cp <= 0xDFFF:
            raise ValueError(f"invalid or duplicate scalar U+{cp:04X}")
        result[cp] = tuple(dict.fromkeys(raw.split(",")))
    return result


def spelling(marked):
    """Return the plain spelling and byte position of the upstream tone mark."""
    plain = []
    tone = 0
    cut = 0
    for ch in unicodedata.normalize("NFD", marked):
        if ch in TONES:
            if tone:
                raise ValueError(f"multiple tones on {marked!r}")
            tone = TONES[ch]
            cut = len(unicodedata.normalize("NFC", "".join(plain)).encode("utf-8"))
        else:
            plain.append(ch)
    plain = unicodedata.normalize("NFC", "".join(plain))
    if not re.fullmatch("[a-züê]+", plain):
        raise ValueError(f"invalid reading {marked!r}")
    return plain, tone, cut


def pack_words(values):
    return struct.pack(f"<{len(values)}H", *values)


def pack_bits(values, width):
    out = bytearray()
    bits = buffer = 0
    for value in values:
        if not 0 <= value < 1 << width:
            raise ValueError(f"{value} exceeds {width} bits")
        buffer |= value << bits
        bits += width
        while bits >= 8:
            out.append(buffer & 0xFF)
            buffer >>= 8
            bits -= 8
    if bits:
        out.append(buffer)
    return out


def encode_lookup(data, ids):
    pages = {}
    for cp, readings in sorted(data.items()):
        pages.setdefault(cp // PAGE_SIZE, []).append((cp % PAGE_SIZE, readings))

    first_page = min(pages)
    directory = [0] * (max(pages) - first_page + 1)
    blocks = bytearray()
    primary = []
    alt_blocks = bytearray()
    alt_index = []
    tail_offsets = {}
    tails = []
    for i, (page, entries) in enumerate(pages.items(), 1):
        directory[page - first_page] = i
        mask = sum(1 << slot for slot, _ in entries)
        alternate = [(slot, readings[1:]) for slot, readings in entries if len(readings) > 1]
        alt_block = len(alt_blocks) // 10 + 1 if alternate else 0
        blocks.extend(struct.pack("<QHH", mask, len(primary), alt_block))
        primary.extend(ids[rs[0]] for _, rs in entries)
        if alternate:
            alt_mask = sum(1 << slot for slot, _ in alternate)
            alt_blocks.extend(struct.pack("<QH", alt_mask, len(alt_index)))
        for _, tail in alternate:
            if tail not in tail_offsets:
                tail_offsets[tail] = len(tails)
                tails.extend(ids[r] for r in tail[:-1])
                tails.append(ids[tail[-1]] | LIST)
            alt_index.append(tail_offsets[tail])
    return first_page, (
        pack_words(directory), blocks, pack_bits(primary, 11), alt_blocks,
        pack_bits(alt_index, 13), pack_words(tails),
    )


def encode_spellings(syllables):
    pool = bytearray()
    offsets = {}
    rows = bytearray()
    for marked in syllables:
        plain, tone, cut = spelling(marked)
        rows.append(tone | (cut << 3))
        for text in (plain, marked):
            encoded = text.encode("utf-8")
            if encoded not in offsets:
                offsets[encoded] = len(pool)
                pool.extend(encoded)
            if len(encoded) > 7 or offsets[encoded] >= 8192:
                raise ValueError("pinyin spelling pool span exceeds 16 bits")
            rows.extend(struct.pack("<H", offsets[encoded] << 3 | len(encoded)))
    return rows, pool


HEADER = 32


def build_part(data, ids, spellings):
    """Encode one lookup table: header, directory, blocks and sections.

    Header: u32 directory length, u32 first 64-scalar page, then the absolute
    offsets of the primary IDs, alternate blocks, alternate indexes, alternate
    lists, spelling rows and spelling pool. Reading IDs are shared by both
    tables, so only the basic table carries the spelling rows and pool; in the
    extension table those two sections are empty.
    """
    first_page, (directory, blocks, primary, alt_blocks, alt_index, tails) = encode_lookup(data, ids)
    rows, pool = spellings
    header = [len(directory) // 2, first_page]
    start = HEADER + len(directory) + len(blocks)
    for section in (primary, alt_blocks, alt_index, tails, rows, pool):
        header.append(start)
        start += len(section)
    blob = b"".join((struct.pack("<8I", *header), directory, blocks, primary,
                     alt_blocks, alt_index, tails, rows, pool))
    if len(blob) > 256 * 1024:
        raise ValueError("table exceeds the 256 KiB data budget")
    return blob


def build_tables(data):
    syllables = sorted({reading for readings in data.values() for reading in readings})
    ids = {reading: i for i, reading in enumerate(syllables)}
    basic = {cp: rs for cp, rs in data.items() if BASIC_FIRST <= cp <= BASIC_LAST}
    ext = {cp: rs for cp, rs in data.items() if not BASIC_FIRST <= cp <= BASIC_LAST}
    basic_blob = build_part(basic, ids, encode_spellings(syllables))
    ext_blob = build_part(ext, ids, (b"", b""))
    print(f"{len(data)} scalars ({len(basic)} basic, {len(ext)} extension), "
          f"{len(ids)} tonal readings, {len(basic_blob)} + {len(ext_blob)} bytes")
    return {BASIC_OUTPUT: basic_blob, EXT_OUTPUT: ext_blob}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="compare table with checked-in data")
    parser.add_argument("--source", type=Path, help="use a local copy of the pinned source")
    args = parser.parse_args()
    try:
        tables = build_tables(read_source(args.source))
        if args.check:
            stale = [path.name for path, blob in tables.items()
                     if not path.is_file() or path.read_bytes() != blob]
            if stale:
                parser.exit(1, f"{', '.join(stale)} stale; run tools/gen_pinyin.py\n")
        else:
            DATA.mkdir(parents=True, exist_ok=True)
            for path, blob in tables.items():
                path.write_bytes(blob)
    except (OSError, HTTPException, ValueError) as exc:
        parser.exit(1, f"gen_pinyin: {exc}\n")


if __name__ == "__main__":
    main()
