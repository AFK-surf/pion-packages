"""Mutation proof for the RT-unicode-segment audit (stdlib only).

    python3 -I -B inject.py <pkg_dir> <out_dir>

Copies packages/unicode_segment (src without its unit tests, pion.toml) once per mutant into
<out_dir>/m<N>/pkg, applies ONE realistic defect and prints `<N> <dir> <description>`. A mutant whose target
text does not occur the expected number of times (once unless the entry says otherwise) prints `<N> SKIP ...` and makes the script exit 1 after listing the others: a
gate that silently stops covering code it was written for must fail, not pass. run_audit.sh `inject` rebuilds the audit
binary and the table probe against each mutant and requires that the gate fails on it.
"""

import os
import shutil
import sys

skipped = 0

MUTANTS = [
    ("grapheme.pion", "if incb_state == 2 && curr_incb == incb_consonant {",
     "if incb_state == 3 && curr_incb == incb_consonant {", "GB9c Indic conjunct rule disabled"),
    ("grapheme.pion", "if ep_state == 2 && curr_ep == 1 {", "if ep_state == 1 && curr_ep == 1 {",
     "GB11 keyed on EP Extend* instead of EP Extend* ZWJ"),
    ("grapheme.pion", "curr_gcb == gcb_regional_indicator && ri_odd {", "curr_gcb == gcb_regional_indicator {",
     "GB12/GB13 regional-indicator parity ignored (odd RI runs)"),
    ("word.pion", "      brk = false\n      is_wb4_ignored = true", "      brk = false\n      is_wb4_ignored = false",
     "WB4 Extend/Format/ZWJ no longer transparent"),
    ("sentence.pion", "if curr_sb == sb_lower {\n          matched_sb8 = true",
     "if curr_sb == sb_lower {\n          matched_sb8 = false", "SB8 ATerm ... x Lower disabled (sentence_bounds)", 2, 1),
    ("types.pion", "if limits.max_input_bytes < 0 || limits.max_segments < 0 {",
     "if limits.max_input_bytes < -1 && limits.max_segments < -1 {", "negative SegmentLimits accepted"),
    ("utf8.pion", "      if (b1 & 0xC0) == 0x80 {\n        return ((((b0 & 0x1F) << 6)",
     "      if b1 >= 0 {\n        return ((((b0 & 0x1F) << 6)",
     "2-byte UTF-8 decode (utf8_decode_non_ascii) no longer checks the continuation byte (C3 '(' swallows the next byte)",
     2, 2),
    # Tried and dropped as an EQUIVALENT mutant (REPORT.md INFO-7): removing the mid-UTF-8 lead-byte alignment
    # loop of find_safe_grapheme_anchor changes nothing, because the backward walk re-synchronises through its
    # `start + clen != cur` path; every cursor result at every byte offset of the 9,727 inputs stays identical.
    ("grapheme.pion", "    if pos > byte_offset {\n      return false", "    if pos > byte_offset {\n      return true",
     "is_grapheme_boundary reports mid-cluster / mid-UTF-8 offsets as boundaries"),
    ("tables.pion", "    let t2 = g_blob.code_unit_at(g_off2 + ((t3 << 4) | ((cp >> 3) & 15)))",
     "    let t2 = g_blob.code_unit_at(g_off2 + ((t3 << 4) | ((cp >> 4) & 15)))",
     "grapheme trie lookup (g_lookup) reads the wrong level-2 slot"),
    ("word.pion", "      w_bmp\n    } else {", "      w_bmp & 15\n    } else {",
     "inline word trie walk in word_bounds drops a bit of the word class id"),
    ("tables.pion", "    let t1 = s_blob.code_unit_at(s_off1 + ((t2 << 5) | ((cp >> 2) & 31)))",
     "    let t1 = s_blob.code_unit_at(s_off1 + ((t2 << 5) | ((cp >> 2) & 15)))",
     "sentence trie lookup (s_lookup) masks the level-1 index to 4 bits"),
    ("sentence.pion", "out.length() + 1 >= max_seg", "out.length() + 1 > max_seg",
     "sentence max_segments off by one (accepts k + 1 segments)"),
    ("utf8.pion", "(b0 != 0xED || b1 < 0xA0)", "(b0 != 0xED || b1 < 0xC0)",
     "UTF-8 decoder (utf8_decode_non_ascii) accepts encoded surrogates (ED A0..BF)", 2, 2),
    ("word.pion", "wb_is_ahletter(wb_peek_next_non_ignored_tbl(s, pos + clen, n, tbl)) {",
     "wb_is_ahletter(wb_peek_next_non_ignored_tbl(s, pos, n, tbl)) {", "WB6 lookahead starts at the MidLetter itself",
     2, 1),
    ("grapheme.pion", "  // GB9b: Prepend x\n  if prev_gcb == gcb_prepend {",
     "  // GB9b: Prepend x\n  if prev_gcb == gcb_spacingmark {", "GB9b Prepend rule keyed on SpacingMark"),
]


def main():
    global skipped
    pkg, out = sys.argv[1], sys.argv[2]
    for i, m in enumerate(MUTANTS, 1):
        # (file, old, new, description[, occurrences of old in the file, which one to mutate]); the code has
        # fast / with-limits twins, so some anchors occur twice and name the occurrence they mutate.
        fname, old, new, desc = m[:4]
        count, nth = (m[4], m[5]) if len(m) > 4 else (1, 1)
        d = os.path.join(out, "m%d" % i, "pkg")
        src = open(os.path.join(pkg, "src", fname), encoding="utf-8").read()
        if src.count(old) != count:
            print("%d SKIP %s" % (i, desc))
            skipped += 1
            continue
        shutil.rmtree(os.path.dirname(d), ignore_errors=True)
        os.makedirs(os.path.join(d, "src"))
        shutil.copy(os.path.join(pkg, "pion.toml"), d)
        for f in os.listdir(os.path.join(pkg, "src")):
            if f.endswith(".pion") and not f.endswith("_test.pion"):
                shutil.copy(os.path.join(pkg, "src", f), os.path.join(d, "src", f))
        with open(os.path.join(d, "src", fname), "w", encoding="utf-8") as f:
            at = -1
            for _ in range(nth):
                at = src.index(old, at + 1)
            f.write(src[:at] + new + src[at + len(old):])
        print("%d %s %s: %s" % (i, d, fname, desc))


if __name__ == "__main__":
    main()
    if skipped:
        print("inject.py: %d mutant(s) no longer apply; update MUTANTS to the current source" % skipped, file=sys.stderr)
        sys.exit(1)
