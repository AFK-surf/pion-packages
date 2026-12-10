#!/usr/bin/env python3
"""Generate compact O(1) 3-level Unicode 16.0.0 width tables for packages/unicode_width.

Reads UCD 16.0.0 data already vendored in this workspace:
  - packages/unicode_linebreak/audit/ucd/DerivedEastAsianWidth.txt.gz (including @missing ranges)
  - packages/unicode_segment/audit/ucd/16.0.0/DerivedCoreProperties.txt.gz (DICP + Grapheme_Extend)
  - packages/unicode_segment/audit/ucd/16.0.0/UnicodeData.txt.gz (General_Category)
  - packages/unicode_segment/audit/ucd/16.0.0/emoji-data.txt.gz (Emoji + Emoji_Presentation)

Generates packages/unicode_width/src/tables.pion: one immutable byte String `width_trie` (a three-level
trie, `\\xHH` escapes, zero heap initialization) with O(1) lookup for 0x0000..=0x1FFFF; Planes 2-16 are
generated range checks. The script decodes what it emits for every code point and fails on any mismatch.

    python3 -I -B packages/unicode_width/tools/gen_tables.py            # write src/tables.pion
    python3 -I -B packages/unicode_width/tools/gen_tables.py --check    # exit 1 if src/tables.pion is stale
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

# Packed 4-bit property per codepoint (0..15), stored as one byte:
#   bits 0..1: base width class
#     0 = zero-width (Mn, Me, Cf except visible subset, DICP, Mc+Grapheme_Extend, Hangul Jamo V/T)
#     1 = narrow / neutral (width 1)
#     2 = ambiguous (width 1 normal, width 2 CJK)
#     3 = wide / fullwidth (width 2)
#   bit 2 (4): Emoji
#   bit 3 (8): Emoji_Presentation
TABLE_LIMIT = 0x20000  # BMP + SMP (131,072 codepoints) in the trie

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


LEAF_SHIFT = 2  # 4 code points per leaf (one byte each)
MID_SHIFT = 4  # 16 leaf ids per middle block
ROOT_SHIFT = LEAF_SHIFT + MID_SHIFT  # root indexed by cp >> 6 (2,048 entries for 0..0x1FFFF)


def max_run(vals, cp):
    lo = hi = cp
    while lo > 0 and vals[lo - 1] == vals[cp]:
        lo -= 1
    while hi + 1 < len(vals) and vals[hi + 1] == vals[cp]:
        hi += 1
    return lo, hi


def build_trie(vals):
    """Three-level trie over 0..TABLE_LIMIT-1: root[cp >> 6] -> mid block, mid[...] -> leaf, leaf[...] -> props."""
    leaf_size, mid_size = 1 << LEAF_SHIFT, 1 << MID_SHIFT
    leaves, leaf_ids = {}, []
    for start in range(0, TABLE_LIMIT, leaf_size):
        chunk = tuple(vals[start : start + leaf_size])
        leaf_ids.append(leaves.setdefault(chunk, len(leaves)))
    mids, root = {}, []
    for start in range(0, len(leaf_ids), mid_size):
        chunk = tuple(leaf_ids[start : start + mid_size])
        root.append(mids.setdefault(chunk, len(mids)))
    if len(leaves) > 256 or len(mids) > 256:
        raise SystemExit(f"trie ids no longer fit one byte: {len(leaves)} leaves, {len(mids)} middle blocks")
    mid_bytes = [i for chunk in mids for i in chunk]
    leaf_bytes = [v for chunk in leaves for v in chunk]
    return root, mid_bytes, leaf_bytes, len(mids), len(leaves)


def trie_get(blob, mid_off, leaf_off, cp):
    m = blob[cp >> ROOT_SHIFT]
    l = blob[mid_off + ((m << MID_SHIFT) | ((cp >> LEAF_SHIFT) & ((1 << MID_SHIFT) - 1)))]
    return blob[leaf_off + ((l << LEAF_SHIFT) | (cp & ((1 << LEAF_SHIFT) - 1)))]


def high_runs(vals):
    """Maximal runs of equal values over TABLE_LIMIT..0x10FFFF as (last_cp, value)."""
    runs = []
    cp = TABLE_LIMIT
    while cp < 0x110000:
        _, hi = max_run(vals, cp)
        hi = min(hi, 0x10FFFF)
        runs.append((hi, vals[cp]))
        cp = hi + 1
    return runs


def pion_bytes(bs):
    return "".join("\\x%02X" % b for b in bs)


def generate(verify=True):
    vals = build_props()
    root, mid_bytes, leaf_bytes, n_mid, n_leaf = build_trie(vals)
    blob = root + mid_bytes + leaf_bytes
    mid_off, leaf_off = len(root), len(root) + len(mid_bytes)
    runs = high_runs(vals)

    # Planes 2..16: the most common value is the default; every other value gets one `||` group of ranges.
    default = max({v for _, v in runs}, key=lambda v: sum(1 for cp in range(TABLE_LIMIT, 0x110000) if vals[cp] == v))
    groups = {}
    lo = TABLE_LIMIT
    for hi, v in runs:
        if v != default:
            groups.setdefault(v, []).append((lo, hi))
        lo = hi + 1
    high = "\n".join(
        "  } else if "
        + " || ".join(f"cp <= 0x{b:X}" if a == TABLE_LIMIT else f"(cp - 0x{a:X}).reinterpret_as_uint() <= 0x{b - a:X}U" for a, b in rs)
        + f" {{\n    {v}"
        for v, rs in groups.items()
    )
    # Self-check (when writing; --check only compares bytes with what was verified and committed):
    # the emitted encoding reproduces every code point.
    for cp in range(0x110000 if verify else 0):
        if cp < TABLE_LIMIT:
            got = trie_get(blob, mid_off, leaf_off, cp)
        else:
            got = next((v for v, rs in groups.items() for a, b in rs if a <= cp <= b), default)
        if got != vals[cp]:
            raise SystemExit(f"encoding self-check failed at U+{cp:04X}: {got} != {vals[cp]}")

    out = f"""///| Auto-generated by `tools/gen_tables.py` from official Unicode 16.0.0 UCD data.
///| Sources: DerivedEastAsianWidth.txt, DerivedCoreProperties.txt, UnicodeData.txt, emoji-data.txt.
///| Three-level trie over U+0000..U+1FFFF in one immutable byte String `width_trie` ({len(blob)} bytes):
///| root {len(root)} (cp >> {ROOT_SHIFT}) + {n_mid} middle blocks x {1 << MID_SHIFT} + {n_leaf} leaves x {1 << LEAF_SHIFT} code points.
///| Planes 2..16 are generated range checks ({sum(len(r) for r in groups.values())} ranges, default {default}).

let width_mid_offset : Int = {mid_off}

let width_leaf_offset : Int = {leaf_off}

let width_trie : String = "{pion_bytes(blob)}"

///| O(1) packed property lookup for any Unicode scalar value 0x0000..=0x10FFFF.
///| Bits 0..1: 0=zero, 1=narrow, 2=ambiguous, 3=wide.
///| Bit 2 (4): Emoji. Bit 3 (8): Emoji_Presentation.
fn lookup_props(cp : Int) -> Int {{
  if cp < 0x{TABLE_LIMIT:X} {{
    let m = width_trie.code_unit_at(cp >> {ROOT_SHIFT})
    let l = width_trie.code_unit_at(width_mid_offset + ((m << {MID_SHIFT}) | ((cp >> {LEAF_SHIFT}) & {(1 << MID_SHIFT) - 1})))
    width_trie.code_unit_at(width_leaf_offset + ((l << {LEAF_SHIFT}) | (cp & {(1 << LEAF_SHIFT) - 1})))
{high}
  }} else {{
    {default}
  }}
}}

"""
    return out.rstrip("\n") + "\n"


def main():
    text = generate(verify="--check" not in sys.argv[1:])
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
