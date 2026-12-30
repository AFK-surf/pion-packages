#!/usr/bin/env python3
"""Deterministic Unicode 16.0.0 UAX #29 lookup table generator for packages/unicode_segment.

    python3 -I -B packages/unicode_segment/tools/gen_tables.py            # write src/tables.pion
    python3 -I -B packages/unicode_segment/tools/gen_tables.py --check    # exit 1 if src/tables.pion is stale
    python3 -I -B packages/unicode_segment/tools/gen_tables.py --ucd <dir> --out <file> [--check]

Reads the official Unicode 16.0.0 UCD data files (gzip, vendored in audit/ucd/16.0.0 by default):
  - GraphemeBreakProperty.txt
  - WordBreakProperty.txt
  - SentenceBreakProperty.txt
  - emoji-data.txt (Extended_Pictographic)
  - DerivedCoreProperties.txt (InCB=Linker/Consonant/Extend, Alphabetic)
  - UnicodeData.txt (General_Category Nd/Nl/No for unicode_words)

Generates a pure-Pion `src/tables.pion` using ONLY immutable `String` and `Int` constants (0 `FixedArray`,
0 module-level `let mut`). Three independent byte Strings, so a program links only the ones it uses:
  - `g_blob`: Grapheme_Cluster_Break + Extended_Pictographic + InCB, packed per code point;
  - `w_blob`: word combo id (Word_Break + Extended_Pictographic + alphanumeric) and its ASCII / decode tables;
  - `s_blob`: Sentence_Break and its ASCII table.
Each is a multi-level trie over U+0000..U+1FFFF with deduplicated blocks (O(1), one load per level);
Planes 2..16 are generated range checks. The hot loops of grapheme.pion / word.pion / sentence.pion walk
the tries inline; those regions are generated too (`// BEGIN generated ...`) and checked by `--check`.
The script decodes everything it emits for all 1,114,112 code points and fails on any mismatch.

License of generated Unicode data: Unicode-3.0 (Unicode, Inc.).
"""

import gzip
import os
import sys
from pathlib import Path

PKG = Path(__file__).resolve().parents[1]
DEFAULT_UCD = PKG / "audit/ucd/16.0.0"
DEFAULT_OUT = PKG / "src/tables.pion"
TABLE_LIMIT = 0x20000  # tries cover U+0000..U+1FFFF; Planes 2..16 are range checks

# Trie shapes, block size log2 from the leaves up (the root is indexed by cp >> sum(shape)). Measured on the
# 16.0.0 data (smallest table per number of loads) and on the bench corpora (README.md "Lookup tables"):
G_SHAPE = (2, 1, 4)  # 4,484 B: 4 cp leaves, 2-entry, 16-entry blocks, root cp >> 7; 4 loads
W_SHAPE = (3, 4)  # 12,096 B: 8 cp leaves, 16-entry blocks of 2-byte ids, root cp >> 7; 4 loads
S_SHAPE = (2, 5)  # 8,840 B: 4 cp leaves, 32-entry blocks, root cp >> 7; 3 loads
# No range-check fast paths before the walks: in mixed CJK text the extra branch mispredicts and cost more than
# the loads it saves (measured). Table still supports them (fast_cps) for a future data set.
SEGMENTER_SOURCES = ["grapheme.pion", "word.pion", "sentence.pion"]

GCB_NAMES = [
    "Other",
    "CR",
    "LF",
    "Control",
    "Extend",
    "ZWJ",
    "Regional_Indicator",
    "Prepend",
    "SpacingMark",
    "L",
    "V",
    "T",
    "LV",
    "LVT",
]
GCB_ID = {name: i for i, name in enumerate(GCB_NAMES)}

INCB_NAMES = ["None", "Linker", "Consonant", "Extend"]
INCB_ID = {name: i for i, name in enumerate(INCB_NAMES)}

WB_NAMES = [
    "Other",
    "CR",
    "LF",
    "Newline",
    "Extend",
    "ZWJ",
    "Regional_Indicator",
    "Format",
    "Katakana",
    "Hebrew_Letter",
    "ALetter",
    "Single_Quote",
    "Double_Quote",
    "MidNumLet",
    "MidLetter",
    "MidNum",
    "Numeric",
    "ExtendNumLet",
    "WSegSpace",
]
WB_ID = {name: i for i, name in enumerate(WB_NAMES)}

SB_NAMES = [
    "Other",
    "CR",
    "LF",
    "Extend",
    "Sep",
    "Format",
    "Sp",
    "Lower",
    "Upper",
    "OLetter",
    "Numeric",
    "ATerm",
    "SContinue",
    "STerm",
    "Close",
]
SB_ID = {name: i for i, name in enumerate(SB_NAMES)}


def parse_ucd_ranges(path, prop_filter=None):
    res = {}
    with gzip.open(path, "rt", encoding="utf-8") as f:
        for line in f:
            line = line.split("#", 1)[0].strip()
            if not line:
                continue
            parts = [p.strip() for p in line.split(";")]
            if len(parts) < 2:
                continue
            if prop_filter is not None:
                if parts[1] != prop_filter:
                    continue
                val = parts[2] if len(parts) > 2 else True
            else:
                val = parts[1]
            r = parts[0]
            if ".." in r:
                lo_s, hi_s = r.split("..")
                lo, hi = int(lo_s, 16), int(hi_s, 16)
            else:
                lo = hi = int(r, 16)
            for cp in range(lo, hi + 1):
                res[cp] = val
    return res


def parse_numeric_gc(path):
    num = set()
    with gzip.open(path, "rt", encoding="utf-8") as f:
        first = None
        for line in f:
            line = line.strip()
            if not line:
                continue
            parts = line.split(";")
            cp = int(parts[0], 16)
            name = parts[1]
            cat = parts[2]
            if name.endswith(", First>"):
                first = (cp, cat)
                continue
            if name.endswith(", Last>"):
                lo, lcat = first
                if lcat in ("Nd", "Nl", "No"):
                    for c in range(lo, cp + 1):
                        num.add(c)
                first = None
                continue
            if cat in ("Nd", "Nl", "No"):
                num.add(cp)
    return num


def build_trie(vals, shape):
    """Deduplicated multi-level trie over vals[0:TABLE_LIMIT].

    Returns (levels, root) where levels[0] are the leaves: each level is (blocks, width) with `blocks` a list of
    tuples (leaf values, or ids of the level below) and `width` the bytes per entry (1 or 2)."""
    cur = list(vals[:TABLE_LIMIT])
    levels = []
    width = 1
    for s in shape:
        size = 1 << s
        d = {}
        ids = []
        for st in range(0, len(cur), size):
            ids.append(d.setdefault(tuple(cur[st : st + size]), len(d)))
        levels.append((list(d), width))
        if len(d) > 0xFFFF:
            raise SystemExit("trie level too large")
        width = 1 if len(d) <= 256 else 2
        cur = ids
    return levels, (cur, width)


def entries_bytes(entries, width):
    out = []
    for e in entries:
        if width == 1:
            assert 0 <= e <= 255
            out.append(e)
        else:
            out += [e >> 8, e & 255]
    return out


def lay_out(levels, root):
    """Blob = root, then the levels from the top down to the leaves. Returns (bytes, offsets per level, root_w)."""
    root_ids, root_w = root
    blob = entries_bytes(root_ids, root_w)
    offs = [0] * len(levels)
    for i in range(len(levels) - 1, -1, -1):
        blocks, w = levels[i]
        offs[i] = len(blob)
        for b in blocks:
            blob += entries_bytes(b, w)
    return blob, offs, root_w


def emit_trie_walk(blob_name, prefix, shape, offs, levels, root_w, indent, cp="cp", tmp="t", out=None):
    """Pion statements walking the trie for `cp` (0 <= cp < TABLE_LIMIT); the last line is the value expression."""
    pad = " " * indent
    lines = []
    total = sum(shape)
    widths = [w for _, w in levels]

    def read(off, idx, w, var):
        base = f"{prefix}_off{off}" if off is not None else None
        if w == 1:
            pos = f"{base} + ({idx})" if base else f"{idx}"
            return [f"let {var} = {blob_name}.code_unit_at({pos})"]
        pos = f"{base} + (({idx}) << 1)" if base else f"({idx}) << 1"
        return [
            f"let {var}_p = {pos}",
            f"let {var} = ({blob_name}.code_unit_at({var}_p) << 8) | {blob_name}.code_unit_at({var}_p + 1)",
        ]

    lines += read(None, f"{cp} >> {total}", root_w, "%s%d" % (tmp, len(shape)))
    below = total
    for i in range(len(shape) - 1, -1, -1):
        below -= shape[i]
        mask = (1 << shape[i]) - 1
        sub = f"({cp} >> {below}) & {mask}" if below else f"{cp} & {mask}"
        idx = f"({tmp}{i + 1} << {shape[i]}) | ({sub})"
        if i == 0:
            w = widths[0]
            assert w == 1
            last = f"{blob_name}.code_unit_at({prefix}_off0 + ({idx}))"
            lines.append(f"let {out} = {last}" if out else last)
        else:
            lines += read(i, idx, widths[i], "%s%d" % (tmp, i))
    return [pad + l for l in lines]


def decode_trie(blob, shape, offs, levels, root_w, cp):
    def rd(off, idx, w):
        return blob[off + idx] if w == 1 else (blob[off + 2 * idx] << 8) | blob[off + 2 * idx + 1]

    widths = [w for _, w in levels]
    total = sum(shape)
    t = rd(0, cp >> total, root_w)
    below = total
    for i in range(len(shape) - 1, -1, -1):
        below -= shape[i]
        t = rd(offs[i], (t << shape[i]) | ((cp >> below) & ((1 << shape[i]) - 1)), widths[i])
    return t


def max_run(vals, cp):
    lo = hi = cp
    while lo > 0 and vals[lo - 1] == vals[cp]:
        lo -= 1
    while hi + 1 < len(vals) and vals[hi + 1] == vals[cp]:
        hi += 1
    return lo, hi


def high_groups(vals):
    """Planes 2..16: (default value, {value: [(lo, hi), ...]}) with the most common value as the default."""
    runs = []
    cp = TABLE_LIMIT
    while cp < 0x110000:
        _, hi = max_run(vals, cp)
        hi = min(hi, 0x10FFFF)
        runs.append((cp, hi, vals[cp]))
        cp = hi + 1
    count = {}
    for lo, hi, v in runs:
        count[v] = count.get(v, 0) + hi - lo + 1
    default = max(count, key=lambda v: (count[v], -v))
    groups = {}
    for lo, hi, v in runs:
        if v != default:
            groups.setdefault(v, []).append((lo, hi))
    return default, groups


def emit_range(lo, hi):
    if lo == TABLE_LIMIT:
        return f"cp <= 0x{hi:X}"
    if lo == hi:
        return f"cp == 0x{lo:X}"
    return f"(cp - 0x{lo:X}).reinterpret_as_uint() <= 0x{hi - lo:X}U"


def pion_bytes(bs):
    return "".join("\\x%02X" % b for b in bs)


class Table:
    """One trie (plus fast paths and Planes 2..16 ranges) and the Pion function that reads it."""

    def __init__(self, name, vals, shape, fast_cps):
        self.name, self.vals, self.shape = name, vals, shape
        self.levels, root = build_trie(vals, shape)
        self.blob, self.offs, self.root_w = lay_out(self.levels, root)
        self.fast = []
        for c in fast_cps:
            lo, hi = max_run(vals, c)
            hi = min(hi, TABLE_LIMIT - 1)
            self.fast.append((lo, hi, vals[c]))
        self.default, self.groups = high_groups(vals)

    def get(self, cp):
        if cp < TABLE_LIMIT:
            for lo, hi, v in self.fast:
                if lo <= cp <= hi:
                    return v
            return decode_trie(self.blob, self.shape, self.offs, self.levels, self.root_w, cp)
        for v, rs in self.groups.items():
            for lo, hi in rs:
                if lo <= cp <= hi:
                    return v
        return self.default

    def verify(self):
        for cp in range(0x110000):
            if self.get(cp) != self.vals[cp]:
                raise SystemExit(f"{self.name}: encoding self-check failed at U+{cp:04X}")
            if cp < TABLE_LIMIT and decode_trie(self.blob, self.shape, self.offs, self.levels, self.root_w, cp) != self.vals[cp]:
                raise SystemExit(f"{self.name}: trie self-check failed at U+{cp:04X}")

    def describe(self):
        parts = [f"root {len(self.blob) - (len(self.blob) - self.offs[-1])} B"]
        for i in range(len(self.levels) - 1, -1, -1):
            blocks, w = self.levels[i]
            kind = "leaves" if i == 0 else "level-%d blocks" % i
            parts.append(f"{len(blocks)} {kind} x {1 << self.shape[i]}" + (" x 2 B" if w == 2 else ""))
        return ", ".join(parts)

    def region_lines(self, blob_name, prefix, cp, out, indent):
        """Inline BMP / SMP-below-0x20000 walk (no fast path) for a generated region in the segmenters."""
        return emit_trie_walk(blob_name, prefix, self.shape, self.offs, self.levels, self.root_w, indent, cp=cp, tmp=out + "_t", out=out)

    def offset_lets(self, prefix, base):
        return [f"let {prefix}_off{i} : Int = {base + self.offs[i]}" for i in range(len(self.levels))]

    def emit_fn(self, fn_name, blob_name, prefix, doc):
        out = [f"///| {doc}", f"///| Valid for 0 <= cp <= 0x10FFFF (callers check the range).", f"fn {fn_name}(cp : Int) -> Int {{"]
        out.append(f"  if cp < 0x{TABLE_LIMIT:X} {{")
        for lo, hi, v in self.fast:
            out.append(f"    if (cp - 0x{lo:X}).reinterpret_as_uint() <= 0x{hi - lo:X}U {{")
            out.append(f"      return {v}")
            out.append("    }")
        out += emit_trie_walk(blob_name, prefix, self.shape, self.offs, self.levels, self.root_w, 4)
        for v, rs in self.groups.items():
            out.append("  } else if " + " || ".join(emit_range(lo, hi) for lo, hi in rs) + " {")
            out.append(f"    {v}")
        out.append("  } else {")
        out.append(f"    {self.default}")
        out.append("  }")
        out.append("}")
        out.append("")
        if not self.fast:
            return out
        out.append(f"///| The bare trie walk without the fast paths (tests compare it with `{fn_name}`).")
        out.append(f"fn {fn_name}_trie(cp : Int) -> Int {{")
        out += emit_trie_walk(blob_name, prefix, self.shape, self.offs, self.levels, self.root_w, 2)
        out.append("}")
        out.append("")
        out.append(f"///| Inclusive bounds of the fast-path ranges in `{fn_name}`: [lo0, hi0, lo1, hi1, ...].")
        out.append(f"fn {fn_name}_fast_ranges() -> Array[Int] {{")
        out.append("  [" + ", ".join(f"0x{lo:X}, 0x{hi:X}" for lo, hi, _ in self.fast) + "]")
        if not self.fast:
            out[-1] = "  []"
        out.append("}")
        out.append("")
        return out


def generate(ucd_dir, g_shape=G_SHAPE, w_shape=W_SHAPE, s_shape=S_SHAPE, verify=True):
    j = lambda name: os.path.join(ucd_dir, name + ".gz")
    gcb = parse_ucd_ranges(j("GraphemeBreakProperty.txt"))
    wb = parse_ucd_ranges(j("WordBreakProperty.txt"))
    sb = parse_ucd_ranges(j("SentenceBreakProperty.txt"))
    extpict = parse_ucd_ranges(j("emoji-data.txt"), "Extended_Pictographic")
    incb = parse_ucd_ranges(j("DerivedCoreProperties.txt"), "InCB")
    alpha = parse_ucd_ranges(j("DerivedCoreProperties.txt"), "Alphabetic")
    num = parse_numeric_gc(j("UnicodeData.txt"))
    N = 0x110000

    # Grapheme: packed gcb | (extpict << 4) | (incb << 5) stored directly (0 = Other).
    g_vals = [
        GCB_ID[gcb.get(cp, "Other")] | ((1 if cp in extpict else 0) << 4) | (INCB_ID[incb.get(cp, "None")] << 5)
        for cp in range(N)
    ]

    # Word combo ids (cid): sorted (wb, extpict, alnum) tuples with the all-zero tuple first.
    w_tuple = [
        (WB_ID[wb.get(cp, "Other")], 1 if cp in extpict else 0, 1 if (cp in alpha or cp in num) else 0)
        for cp in range(N)
    ]
    w_combos = sorted(set(w_tuple))
    assert len(w_combos) <= 256, f"too many WB combos: {len(w_combos)}"
    w_combos.remove((0, 0, 0))
    w_combos.insert(0, (0, 0, 0))
    w_id = {t: i for i, t in enumerate(w_combos)}
    w_cid = [w_id[t] for t in w_tuple]
    s_vals = [SB_ID[sb.get(cp, "Other")] for cp in range(N)]

    g = Table("grapheme", g_vals, g_shape, [])
    w = Table("word", w_cid, w_shape, [])
    st = Table("sentence", s_vals, s_shape, [])
    # Self-check when writing; --check only compares bytes with what was verified and committed.
    for t in (g, w, st) if verify else ():
        t.verify()

    # w_blob tail: ASCII word cids, cid -> Word_Break, cid -> flags (extpict | alnum << 1); s_blob tail: ASCII sb.
    c2wb = [x for (x, _ep, _al) in w_combos]
    c2fl = [ep | (al << 1) for (_x, ep, al) in w_combos]
    off_w_ascii = len(w.blob)
    off_w_c2wb = off_w_ascii + 128
    off_w_c2fl = off_w_c2wb + len(c2wb)
    w_blob = w.blob + [w_cid[cp] for cp in range(128)] + c2wb + c2fl
    off_s_ascii = len(st.blob)
    s_blob = st.blob + [s_vals[cp] for cp in range(128)]

    L = []
    L.append("///| Auto-generated by `tools/gen_tables.py` from official Unicode 16.0.0 UCD data.")
    L.append("///| Sources: GraphemeBreakProperty.txt, WordBreakProperty.txt, SentenceBreakProperty.txt,")
    L.append("///| emoji-data.txt (Extended_Pictographic), DerivedCoreProperties.txt (InCB, Alphabetic),")
    L.append("///| UnicodeData.txt (General_Category Nd/Nl/No). License: Unicode-3.0.")
    L.append("///| Zero FixedArray, zero mutable globals: three immutable byte Strings, so a program links only the")
    L.append("///| tables of the segmenters it calls (graphemes only: `g_blob` alone).")
    L.append(f"///| `g_blob` ({len(g.blob)} B): {g.describe()}.")
    L.append(f"///| `w_blob` ({len(w_blob)} B): {w.describe()}; then 128 B ASCII cid, 2 x {len(c2wb)} B cid -> Word_Break / flags.")
    L.append(f"///| `s_blob` ({len(s_blob)} B): {st.describe()}; then 128 B ASCII Sentence_Break.")
    L.append("")
    for i, name in enumerate(GCB_NAMES):
        L.append(f"let gcb_{name.lower()} : Int = {i}")
    L.append("")
    for i, name in enumerate(INCB_NAMES):
        L.append(f"let incb_{name.lower()} : Int = {i}")
    L.append("")
    for i, name in enumerate(WB_NAMES):
        L.append(f"let wb_{name.lower()} : Int = {i}")
    L.append("")
    for i, name in enumerate(SB_NAMES):
        L.append(f"let sb_{name.lower()} : Int = {i}")
    L.append("")
    L.append(f"let w_cid_other : Int = {w_id[(WB_ID['Other'], 0, 0)]}")
    L.append(f"let w_cid_other_alnum : Int = {w_id[(WB_ID['Other'], 0, 1)]}")
    L.append(f"let w_cid_aletter_alnum : Int = {w_id[(WB_ID['ALetter'], 0, 1)]}")
    L.append(f"let w_cid_numeric_alnum : Int = {w_id[(WB_ID['Numeric'], 0, 1)]}")
    L.append(f"let w_cid_katakana_alnum : Int = {w_id[(WB_ID['Katakana'], 0, 1)]}")
    L.append("")
    L += g.offset_lets("g", 0)
    L += w.offset_lets("w", 0)
    L += st.offset_lets("s", 0)
    L.append(f"let off_w_ascii : Int = {off_w_ascii}")
    L.append(f"let off_w_c2wb : Int = {off_w_c2wb}")
    L.append(f"let off_w_c2fl : Int = {off_w_c2fl}")
    L.append(f"let off_s_ascii : Int = {off_s_ascii}")
    L.append("")
    L.append(f'let g_blob : String = "{pion_bytes(g.blob)}"')
    L.append("")
    L.append(f'let w_blob : String = "{pion_bytes(w_blob)}"')
    L.append("")
    L.append(f'let s_blob : String = "{pion_bytes(s_blob)}"')
    L.append("")
    L += g.emit_fn("g_lookup", "g_blob", "g", "Packed `gcb | (extpict << 4) | (incb << 5)` of `cp`.")
    L += w.emit_fn("w_lookup", "w_blob", "w", "Word combo id (cid) of `cp`; Word_Break = w_blob[off_w_c2wb + cid].")
    L += st.emit_fn("s_lookup", "s_blob", "s", "Sentence_Break of `cp`.")
    for fn, look, body in (
        ("lookup_grapheme_packed", "g_lookup(cp)", None),
        ("lookup_word_packed", None, "  let cid = w_lookup(cp)\n  w_blob.code_unit_at(off_w_c2wb + cid) | (w_blob.code_unit_at(off_w_c2fl + cid) << 5)"),
        ("lookup_sentence_prop", "s_lookup(cp)", None),
    ):
        if fn == "lookup_word_packed":
            L.append("///| Packed `wb | (extpict << 5) | (alnum << 6)`.")
        L.append(f"fn {fn}(cp : Int) -> Int {{")
        L.append("  if cp.reinterpret_as_uint() > 0x10FFFFU {")
        L.append("    return 0")
        L.append("  }")
        L.append(body if body else "  " + look)
        L.append("}")
        L.append("")
    return "\n".join(L), {"g": (g, "g_blob", "g"), "w": (w, "w_blob", "w"), "s": (st, "s_blob", "s")}


def rewrite_regions(text, tables):
    """Replace every `// BEGIN generated: <table> walk <cp> -> <out>` ... `// END generated` region."""
    import re

    pat = re.compile(
        r"^(?P<ind> *)// BEGIN generated by tools/gen_tables.py: (?P<t>\w+) trie walk of (?P<cp>\w+) -> (?P<out>\w+)\n"
        r"(?:.*\n)*?"
        r"(?P=ind)// END generated\n",
        re.M,
    )

    def sub(m):
        t, blob, prefix = tables[m["t"]]
        ind = len(m["ind"])
        body = t.region_lines(blob, prefix, m["cp"], m["out"], ind)
        return (
            m.group(0).split("\n", 1)[0]
            + "\n"
            + "\n".join(body)
            + "\n"
            + m["ind"]
            + "// END generated\n"
        )

    new, n = pat.subn(sub, text)
    return new, n


def main():
    args = sys.argv[1:]
    check_only = "--check" in args
    args = [a for a in args if a != "--check"]
    opts = {"--ucd": str(DEFAULT_UCD), "--out": str(DEFAULT_OUT), "--g-shape": None, "--w-shape": None, "--s-shape": None}
    while args:
        k = args.pop(0)
        if k not in opts or not args:
            print(f"usage: {sys.argv[0]} [--ucd <dir of *.txt.gz>] [--out <tables.pion>] [--g-shape a,b,..] [--w-shape ..] [--s-shape ..] [--check]", file=sys.stderr)
            sys.exit(2)
        opts[k] = args.pop(0)
    shape = lambda v, d: tuple(int(x) for x in v.split(",")) if v else d
    content, tables = generate(
        opts["--ucd"], shape(opts["--g-shape"], G_SHAPE), shape(opts["--w-shape"], W_SHAPE), shape(opts["--s-shape"], S_SHAPE), not check_only
    )
    out_path = opts["--out"]
    outputs = [(out_path, content)]
    src_dir = os.path.dirname(os.path.abspath(out_path))
    for name in SEGMENTER_SOURCES:
        path = os.path.join(src_dir, name)
        with open(path, "r", encoding="utf-8") as f:
            text = f.read()
        new, n = rewrite_regions(text, tables)
        if n == 0:
            print(f"FAIL: {path} has no generated trie-walk region", file=sys.stderr)
            sys.exit(1)
        outputs.append((path, new))
    stale = []
    for path, text in outputs:
        existing = open(path, "r", encoding="utf-8").read() if os.path.exists(path) else None
        if existing != text:
            stale.append(path)
            if not check_only:
                with open(path, "w", encoding="utf-8") as f:
                    f.write(text)
    if check_only:
        if stale:
            for path in stale:
                print(f"FAIL: {path} differs from generated output", file=sys.stderr)
            sys.exit(1)
        print(f"OK: {out_path} and the segmenters' trie-walk regions match deterministic Unicode 16.0.0 generation")
    else:
        print(f"Wrote {len(stale)} file(s): " + ", ".join(os.path.basename(p) for p in stale))


if __name__ == "__main__":
    main()
