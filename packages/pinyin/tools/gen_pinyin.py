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
    if any(not 0 <= value <= 0xFFFF for value in values):
        raise ValueError("word exceeds unsigned 16-bit range")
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


def encode_basic(data, ids):
    """Low 11 bits are the primary ID. High bits are a one-based rank
    among polyphonic scalars in this group of 16 (zero for a singleton).
    The separate side table is unreachable from primary-only programs.
    """
    words, groups, offsets, tails = [], [], [], []
    seen = {}
    for cp in range(BASIC_FIRST, BASIC_LAST + 1):
        if cp % 16 == 0:
            groups.append(len(offsets))
        readings = data.get(cp, ())
        word = ids[readings[0]] if readings else 0x7FF
        tail = readings[1:]
        if tail:
            if len(tail) == 1:
                offsets.append((True, ids[tail[0]]))
            else:
                if tail not in seen:
                    if len(tail) >= 32:
                        raise ValueError("too many alternate readings")
                    seen[tail] = len(tails)
                    tails.append(ids[tail[0]] | (len(tail) << 11))
                    tails.extend(ids[r] for r in tail[1:])
                offsets.append((False, seen[tail]))
            word |= (len(offsets) - groups[-1]) << 11
        words.append(word)
    # Each group points just before its first offset (rank starts at 1).
    side = [len(groups) + i - 1 for i in groups]
    start = len(groups) + len(offsets)
    if start < 2048:
        raise ValueError("alternate offsets overlap singleton IDs")
    if start + len(tails) > 0xFFFF:
        raise ValueError("alternate table exceeds 16-bit word offsets")
    side.extend(i if single else start + i for single, i in offsets)
    return pack_words(words), pack_words(side + tails)


def spelling_bytes(values):
    """Eight-byte Pascal strings for direct indexing without relocations."""
    if any(len(r.encode()) > 7 for r in values):
        raise ValueError("reading exceeds seven bytes")
    return b"".join(struct.pack("<8p", r.encode()) for r in values)


def encode_spellings(syllables):
    """Separate literal arrays let the linker drop unused formats."""
    rows = [spelling(r) for r in syllables]
    plain = sorted({r for r, _, _ in rows})
    indexes = {r: i for i, r in enumerate(plain)}
    if len(plain) > 512:
        raise ValueError("plain spelling index exceeds nine bits")
    initials = sorted({r[0] for r in plain})
    if len(initials) * 5 > 128:
        raise ValueError("initial and tone exceed seven bits")
    # Low 9 bits index plain spellings. The upper 7 encode initial and tone.
    meta = pack_words([indexes[r] | ((initials.index(r[0]) * 5 + tone) << 9)
                       for r, tone, _ in rows])
    numbered, suffixed = [], []
    for r, tone, cut in rows:
        digit = str(tone) if tone else ""
        raw = r.encode("utf-8")
        numbered.append(raw[:cut].decode() + digit + raw[cut:].decode())
        suffixed.append(r + digit)
    lines = ["// Generated by tools/gen_pinyin.py. Do not edit."]
    # Repeated spellings share static strings. Only plain() references this
    # pointer table. Bulk transliteration retains the compact byte dictionary.
    plain_by_id = [r for r, _, _ in rows]
    for name, values in (("initial_names", initials), ("plain_names", plain_by_id),
                         ("suffix_names", suffixed)):
        lines.extend(["", f"let {name} : ImmArray[String] = ["])
        lines.extend(f'  "{v}",' for v in values)
        lines.append("]")
    return {
        DATA / "pinyin_plain.bin": spelling_bytes(plain),
        DATA / "pinyin_marked.bin": spelling_bytes(syllables),
        DATA / "pinyin_numbered.bin": spelling_bytes(numbered),
        DATA / "pinyin_meta.bin": meta,
        DATA.parent / "src" / "spellings.pion": ("\n".join(lines) + "\n").encode("utf-8"),
    }


HEADER = 32


def build_extension(data, ids):
    """Keep the v0.2 extension format, including its two reserved offsets."""
    first_page, (directory, blocks, primary, alt_blocks, alt_index, tails) = encode_lookup(data, ids)
    header = [len(directory) // 2, first_page]
    start = HEADER + len(directory) + len(blocks)
    for section in (primary, alt_blocks, alt_index, tails, b"", b""):
        header.append(start)
        start += len(section)
    blob = b"".join((struct.pack("<8I", *header), directory, blocks, primary,
                     alt_blocks, alt_index, tails))
    return blob


def build_tables(data):
    syllables = sorted({reading for readings in data.values() for reading in readings})
    ids = {reading: i for i, reading in enumerate(syllables)}
    basic = {cp: rs for cp, rs in data.items() if BASIC_FIRST <= cp <= BASIC_LAST}
    ext = {cp: rs for cp, rs in data.items() if not BASIC_FIRST <= cp <= BASIC_LAST}
    # Keep this generation check in sync with may_have_extension in src/pinyin.pion.
    # A future upstream expansion must never generate unreachable readings.
    for cp in ext:
        if not (cp == 0x3007 or 0x3400 <= cp <= 0x4DFF or
                0xE000 <= cp <= 0xFAFF or cp >= 0x20000):
            raise ValueError(f"U+{cp:04X} is outside may_have_extension")
    if len(ids) > 0x7FF:
        raise ValueError("reading ID collides with the missing sentinel")
    basic_blob, side = encode_basic(basic, ids)
    outputs = encode_spellings(syllables)
    outputs[BASIC_OUTPUT] = basic_blob
    outputs[DATA / "pinyin_alt.bin"] = side
    outputs[EXT_OUTPUT] = build_extension(ext, ids)
    for path, blob in outputs.items():
        if len(blob) > 256 * 1024:
            raise ValueError(f"{path.name} exceeds the 256 KiB data budget")
    print(f"{len(data)} scalars ({len(basic)} basic, {len(ext)} extension), "
          f"{len(ids)} tonal readings, {sum(map(len, outputs.values()))} generated bytes")
    return outputs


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
