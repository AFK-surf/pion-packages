#!/usr/bin/env python3
"""Generate compact O(1) 2-level Unicode 16.0.0 width tables for packages/unicode_width.

Reads UCD 16.0.0 data already vendored in this workspace:
  - packages/unicode_linebreak/audit/ucd/DerivedEastAsianWidth.txt.gz (including @missing ranges)
  - packages/unicode_segment/audit/ucd/16.0.0/DerivedCoreProperties.txt.gz (DICP + Grapheme_Extend)
  - packages/unicode_segment/audit/ucd/16.0.0/UnicodeData.txt.gz (General_Category)
  - packages/unicode_segment/audit/ucd/16.0.0/emoji-data.txt.gz (Emoji + Emoji_Presentation)

Generates packages/unicode_width/src/tables.pion using a single immutable pure-ASCII
String `width_table_blob` with zero heap initialization and O(1) lookup for 0x0000..=0x1FFFF
(Planes 2-16 are handled by compact range checks in lookup_props).
"""

import gzip
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
DEAW_PATH = ROOT / "packages/unicode_linebreak/audit/ucd/DerivedEastAsianWidth.txt.gz"
DCP_PATH = ROOT / "packages/unicode_segment/audit/ucd/16.0.0/DerivedCoreProperties.txt.gz"
UD_PATH = ROOT / "packages/unicode_segment/audit/ucd/16.0.0/UnicodeData.txt.gz"
EMOJI_PATH = ROOT / "packages/unicode_segment/audit/ucd/16.0.0/emoji-data.txt.gz"
OUT_PATH = ROOT / "packages/unicode_width/src/tables.pion"

# Packed 4-bit property per codepoint (0..15), stored as ASCII byte (48 + props):
#   bits 0..1: base width class
#     0 = zero-width (Mn, Me, Cf except visible subset, DICP, Mc+Grapheme_Extend, Hangul Jamo V/T)
#     1 = narrow / neutral (width 1)
#     2 = ambiguous (width 1 normal, width 2 CJK)
#     3 = wide / fullwidth (width 2)
#   bit 2 (4): Emoji
#   bit 3 (8): Emoji_Presentation
BLOCK_SIZE = 256
TABLE_LIMIT = 0x20000  # BMP + SMP (131,072 codepoints -> 512 blocks)
ASCII_BASE = 48  # '0'..'?' (48..63) avoids '"' (34) and '\\' (92)

EAW_LONG_TO_SHORT = {
    "Neutral": "N",
    "Wide": "W",
    "Fullwidth": "F",
    "Halfwidth": "H",
    "Narrow": "Na",
    "Ambiguous": "A",
}

# Visible Cf characters (Prepended_Concatenation_Mark visible subset, Interlinear Annotation,
# Egyptian Hieroglyph Format Controls) aligned with Rust `unicode-width`.
VISIBLE_CF = {
    0x0600, 0x0601, 0x0602, 0x0603, 0x0604, 0x06DD, 0x110BD, 0x110CD,
    0xFFF9, 0xFFFA, 0xFFFB,
    *range(0x13430, 0x13440),
}


def build_props():
    # 1. DerivedEastAsianWidth with @missing defaults
    eaw = ["N"] * 0x110000
    deaw_lines = gzip.decompress(DEAW_PATH.read_bytes()).decode("utf-8").splitlines()
    for line in deaw_lines:
        m = re.match(r"#\s*@missing:\s*([0-9A-Fa-f]+)\.\.([0-9A-Fa-f]+);\s*(\w+)", line)
        if m:
            lo, hi, prop = int(m.group(1), 16), int(m.group(2), 16), m.group(3)
            p = EAW_LONG_TO_SHORT.get(prop, prop)
            for cp in range(lo, hi + 1):
                eaw[cp] = p
    for line in deaw_lines:
        fields, _, _ = line.partition("#")
        if not fields.strip():
            continue
        interval, prop = (f.strip() for f in fields.split(";"))
        lo_s, _, hi_s = interval.partition("..")
        lo, hi = int(lo_s, 16), int(hi_s or lo_s, 16)
        for cp in range(lo, hi + 1):
            eaw[cp] = prop

    # 2. General_Category from UnicodeData.txt
    gc = {}
    prev_cp = None
    ud_lines = gzip.decompress(UD_PATH.read_bytes()).decode("utf-8").splitlines()
    for line in ud_lines:
        if not line.strip():
            continue
        parts = line.split(";")
        cp = int(parts[0], 16)
        name, cat = parts[1], parts[2]
        if name.endswith(", Last>") and prev_cp is not None:
            for c in range(prev_cp, cp + 1):
                gc[c] = cat
            prev_cp = None
        elif name.endswith(", First>"):
            prev_cp = cp
        else:
            gc[cp] = cat

    # 3. Default_Ignorable_Code_Point & Grapheme_Extend from DerivedCoreProperties.txt
    dicp = set()
    gext = set()
    dcp_lines = gzip.decompress(DCP_PATH.read_bytes()).decode("utf-8").splitlines()
    for line in dcp_lines:
        fields, _, _ = line.partition("#")
        if not fields.strip():
            continue
        parts = [p.strip() for p in fields.split(";")]
        if len(parts) < 2:
            continue
        prop = parts[1]
        if prop not in ("Default_Ignorable_Code_Point", "Grapheme_Extend"):
            continue
        lo_s, _, hi_s = parts[0].partition("..")
        lo, hi = int(lo_s, 16), int(hi_s or lo_s, 16)
        target = dicp if prop == "Default_Ignorable_Code_Point" else gext
        target.update(range(lo, hi + 1))

    # 4. Combine into base width class
    vals = [1] * 0x110000
    for cp in range(0x110000):
        if cp == 0x115F:
            # U+115F HANGUL CHOSEONG FILLER is wide (2) even though it is DICP.
            vals[cp] = 3
        elif cp == 0xA8FA:
            # U+A8FA DEVANAGARI CARET has width 0.
            vals[cp] = 0
        elif cp == 0x2D7F:
            # U+2D7F TIFINAGH CONSONANT JOINER has width 1.
            vals[cp] = 1
        elif cp in VISIBLE_CF:
            vals[cp] = 1
        else:
            cat = gc.get(cp, "Cn")
            if (
                cat in ("Mn", "Me", "Cf")
                or cp in dicp
                or (cat == "Mc" and cp in gext)
                or (0x1160 <= cp <= 0x11FF)
                or (0xD7B0 <= cp <= 0xD7FF)
            ):
                vals[cp] = 0
            elif eaw[cp] in ("W", "F"):
                vals[cp] = 3
            elif eaw[cp] == "A":
                vals[cp] = 2
            else:
                vals[cp] = 1

    # 5. Emoji and Emoji_Presentation flags from Unicode 16.0.0 emoji-data.txt.
    emoji_lines = gzip.decompress(EMOJI_PATH.read_bytes()).decode("utf-8").splitlines()
    for line in emoji_lines:
        fields, _, _ = line.partition("#")
        if not fields.strip():
            continue
        interval, prop = (f.strip() for f in fields.split(";"))
        if prop not in ("Emoji", "Emoji_Presentation"):
            continue
        lo_s, _, hi_s = interval.partition("..")
        lo, hi = int(lo_s, 16), int(hi_s or lo_s, 16)
        bit = 4 if prop == "Emoji" else 8
        for cp in range(lo, hi + 1):
            vals[cp] |= bit

    return vals


def verify_high_planes(vals):
    """Ensure Planes 2..16 match our exact compact branch logic."""
    for cp in range(TABLE_LIMIT, 0x110000):
        if (0x20000 <= cp <= 0x2FFFD) or (0x30000 <= cp <= 0x3FFFD):
            exp = 3
        elif 0xE0000 <= cp <= 0xE0FFF:
            exp = 0
        elif (0xF0000 <= cp <= 0xFFFFD) or (0x100000 <= cp <= 0x10FFFD):
            exp = 2
        else:
            exp = 1
        if vals[cp] != exp:
            raise SystemExit(f"High-plane mismatch at U+{cp:04X}: got {vals[cp]}, expected {exp}")


def generate():
    vals = build_props()
    verify_high_planes(vals)

    blocks = {}
    index_chars = []
    block_list = []

    for start in range(0, TABLE_LIMIT, BLOCK_SIZE):
        chunk = tuple(vals[start : start + BLOCK_SIZE])
        if chunk not in blocks:
            blocks[chunk] = len(block_list)
            block_list.append(chunk)
        idx = blocks[chunk]
        if idx >= 1024:
            raise SystemExit(f"Too many unique blocks ({idx})")
        index_chars.append(chr(ASCII_BASE + (idx >> 5)))
        index_chars.append(chr(ASCII_BASE + (idx & 31)))

    data_chars = []
    for chunk in block_list:
        for v in chunk:
            data_chars.append(chr(ASCII_BASE + (v & 15)))

    blob = "".join(index_chars) + "".join(data_chars)
    data_offset = len(index_chars)

    for ch in blob:
        o = ord(ch)
        if o < 48 or o > 90:
            raise SystemExit(f"Unsafe char in blob: {o}")

    out = f"""///| Auto-generated by `tools/gen_tables.py` from official Unicode 16.0.0 UCD data.
///| Sources: DerivedEastAsianWidth.txt, DerivedCoreProperties.txt, UnicodeData.txt, emoji-data.txt.
///| Single immutable pure-ASCII String `width_table_blob` ({len(blob)} bytes: {data_offset} index + {len(data_chars)} data, {len(block_list)} unique blocks).

let width_data_offset : Int = {data_offset}

let width_table_blob : String = "{blob}"

///| O(1) packed property lookup for any Unicode scalar value 0x0000..=0x10FFFF.
///| Bits 0..1: 0=zero, 1=narrow, 2=ambiguous, 3=wide.
///| Bit 2 (4): Emoji. Bit 3 (8): Emoji_Presentation.
fn lookup_props(cp : Int) -> Int {{
  if cp < 0x20000 {{
    let idx_pos = (cp >> 8) << 1
    let blk = ((width_table_blob.code_unit_at(idx_pos) - 48) << 5) |
    (width_table_blob.code_unit_at(idx_pos + 1) - 48)
    width_table_blob.code_unit_at(width_data_offset + (blk << 8) + (cp & 255)) - 48
  }} else if (cp >= 0x20000 && cp <= 0x2FFFD) || (cp >= 0x30000 && cp <= 0x3FFFD) {{
    3
  }} else if cp >= 0xE0000 && cp <= 0xE0FFF {{
    0
  }} else if (cp >= 0xF0000 && cp <= 0xFFFFD) || (cp >= 0x100000 && cp <= 0x10FFFD) {{
    2
  }} else {{
    1
  }}
}}
"""
    return out


def main():
    text = generate()
    if "--check" in sys.argv[1:]:
        if not OUT_PATH.is_file() or OUT_PATH.read_text(encoding="utf-8") != text:
            raise SystemExit("tables.pion is out of date; run tools/gen_tables.py")
        print("tables.pion is up to date")
        return 0
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(text, encoding="utf-8")
    print(f"wrote {OUT_PATH} ({len(text)} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
