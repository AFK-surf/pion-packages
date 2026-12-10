#!/usr/bin/env python3
"""Generates `src/tables_gen.pion` from hayro-font 0.5.0 `src/generated/*.rs` (zero dependencies).

    python3 packages/folio_font/tools/gen_tables.py <hayro-font-0.5.0 dir> > packages/folio_font/src/tables_gen.pion

Name maps become sorted records `key\\tvalue\\n` in one string literal (static data), searched by `tbl_find` (no start-up work);
Unicode values are written as space-separated hexadecimal scalars. Code maps become 256-entry arrays.
"""
import os
import re
import sys

UNI = re.compile(r"\\u\{([0-9A-Fa-f]+)\}")


def unesc(s):
    out = []
    i = 0
    while i < len(s):
        m = UNI.match(s, i)
        if m:
            out.append(chr(int(m.group(1), 16)))
            i = m.end()
        elif s[i] == "\\":
            out.append({"n": "\n", "t": "\t", "\\": "\\", '"': '"', "'": "'", "0": "\0"}[s[i + 1]])
            i += 2
        else:
            out.append(s[i])
            i += 1
    return "".join(out)


def hexs(u):
    return " ".join("%04X" % ord(c) for c in u)


def section(src, name):
    m = re.search(r"static " + name + r"[^=]*= phf_map! \{(.*?)\n\};", src, re.S)
    if not m:
        raise SystemExit("missing " + name)
    return m.group(1)


def entries(body, found):
    """Every `key => value` entry of a phf_map body must be matched (the last one has no trailing comma)."""
    assert len(found) == body.count("=>"), (len(found), body.count("=>"))
    return found


def str_map(body):
    return [(unesc(k), unesc(v)) for k, v in
            entries(body, re.findall(r'"((?:[^"\\]|\\.)*)" => "((?:[^"\\]|\\.)*)",?\s*$', body, re.M))]


def int_lit(v):
    return int(v[2:], 8) if v.startswith("0o") else int(v)


def code_map(body):
    return {int_lit(c): unesc(v) for c, v in
            entries(body, re.findall(r'(0o[0-7]+|\d+)_u8 => "((?:[^"\\]|\\.)*)",?\s*$', body, re.M))}


def inverse_map(body):
    return [(unesc(k), str(int_lit(v))) for k, v in
            entries(body, re.findall(r'"((?:[^"\\]|\\.)*)" => (0o[0-7]+|\d+)_u8,?\s*$', body, re.M))]


def lit(s):
    out = []
    for c in s:
        o = ord(c)
        if c == "\\":
            out.append("\\\\")
        elif c == '"':
            out.append('\\"')
        elif c == "\n":
            out.append("\\n")
        elif c == "\t":
            out.append("\\t")
        elif o < 0x20 or o > 0x7E:
            out.append("\\u{%X}" % o)
        else:
            out.append(c)
    return '"' + "".join(out) + '"'


def records(pairs):
    pairs = sorted(pairs, key=lambda kv: kv[0].encode())
    keys = [k for k, _ in pairs]
    assert len(set(keys)) == len(keys)
    for k, v in pairs:
        assert "\t" not in k and "\n" not in k and "\t" not in v and "\n" not in v
    return "".join(k + "\t" + v + "\n" for k, v in pairs)


def digits2(v):
    assert 0 <= v < 4096
    return chr(48 + ((v >> 6) & 63)) + chr(48 + (v & 63))


def digits3(v):
    assert 0 <= v < 1 << 18
    return "".join(chr(48 + ((v >> sh) & 63)) for sh in (12, 6, 0))


def esc_val(u):
    out = []
    for ch in u:
        o = ord(ch)
        if o < 0x20:
            out.append("\x01" + chr(0x40 + o))
        else:
            out.append(ch)
    return "".join(out)


def front_encode(pairs, is_uni=True, block=16):
    pairs = sorted(pairs, key=lambda kv: kv[0].encode())
    keys = [k for k, _ in pairs]
    assert len(set(keys)) == len(keys)
    buf = []
    idx = []
    pos = 0
    prev = b""
    for i, (k, v) in enumerate(pairs):
        val = esc_val(v) if is_uni else v
        assert "\t" not in k and "\n" not in k and "\t" not in val and "\n" not in val
        kb = k.encode("utf-8")
        if i % block == 0:
            idx.append(pos)
            lcp = 0
        else:
            lcp = 0
            m = min(len(prev), len(kb), 90)
            while lcp < m and prev[lcp] == kb[lcp]:
                lcp += 1
        prev = kb
        suf = kb[lcp:].decode("utf-8")
        rec = chr(32 + lcp) + suf + "\t" + val + "\n"
        buf.append(rec)
        pos += len(rec.encode("utf-8"))
    return "".join(buf), "".join(digits3(p) for p in idx)


def emit_records(out, name, doc, pairs, is_uni=False):
    text, idx = front_encode(pairs, is_uni=is_uni, block=16)
    out.append("///| " + doc)
    out.append("let " + name + " : String = " + lit(text))
    out.append("")
    out.append("///| Record starts of `" + name + "` (`tbl_num3`).")
    out.append("let " + name + "_IDX : String = " + lit(idx))
    out.append("")


def emit_codes(out, name, doc, codes):
    out.append("///| " + doc)
    buf = ["\n"]
    pos = 1
    offs = []
    seen = {}
    for i in range(256):
        item = codes.get(i, "")
        if item == "":
            offs.append(digits2(0))
        else:
            if item not in seen:
                seen[item] = pos
                buf.append(item + "\n")
                pos += len(item.encode("utf-8")) + 1
            offs.append(digits2(seen[item]))
    out.append("let " + name + " : String = " + lit("".join(buf)))
    out.append("")
    out.append("let " + name + "_OFF : String = " + lit("".join(offs)))
    out.append("")


def main():
    root = sys.argv[1]
    g = os.path.join(root, "src", "generated")
    read = lambda n: open(os.path.join(g, n + ".rs"), encoding="utf-8").read()
    out = [
        "///| Generated by `tools/gen_tables.py` from hayro-font 0.5.0 `src/generated` (glyph lists, simple-font",
        "///| encodings, Standard 14 metrics). Do not edit.",
        "///|",
        "///| Derived from hayro-font 0.5.0, Copyright The Hayro Authors, Apache-2.0 OR MIT; tables from the Adobe Glyph",
        "///| List (BSD-3-Clause), Apache PDFBox (Apache-2.0) and the Adobe Core 14 AFM files (modified extract of the",
        "///| widths); full licence texts in `licenses/`, see `THIRD_PARTY_NOTICES.md`.",
        "",
    ]
    src = read("glyph_names")
    emit_records(out, "TBL_GLYPH_NAMES", "AGL + AGLFN: glyph name to Unicode (`glyph_names::get`).",
                 str_map(section(src, "GLYPH_NAMES")), is_uni=True)
    fwd = sorted(str_map(section(src, "GLYPH_NAMES")), key=lambda kv: kv[0].encode())
    rank = {k: i for i, (k, _) in enumerate(fwd)}
    rbody = section(src, "REVERSE_GLYPH_NAMES")
    rev = [(unesc(c), n) for c, n in entries(rbody, re.findall(r"'((?:[^'\\]|\\.)*)' => \"([^\"]*)\",?\s*$", rbody, re.M))]
    for c, n in rev:
        assert dict(fwd)[n] == c
    rev.sort(key=lambda cn: ord(cn[0]))
    out.append("///| `glyph_names::get_reverse`: the records of `TBL_GLYPH_NAMES` hayro's reverse map names, sorted by their")
    out.append("///| (single) scalar, as 3-digit record numbers.")
    out.append("let TBL_GLYPH_NAMES_BY_SCALAR : String = " + lit("".join(digits3(rank[n]) for _, n in rev)))
    out.append("")
    emit_records(out, "TBL_TEX_GLYPH_NAMES", "TeX glyph names to Unicode (`tex_glyph_names::get`).",
                 str_map(section(read("tex_glyph_names"), "TEX_GLYPH_NAMES")), is_uni=True)
    zsrc = read("zapf_dings")
    zbody = section(zsrc, "GLYPH_NAMES")
    zn = [(unesc(k), unesc(v)) for k, v in
          entries(zbody, re.findall(r"\"((?:[^\"\\]|\\.)*)\" => '((?:[^'\\]|\\.)*)',?\s*$", zbody, re.M))]
    emit_records(out, "TBL_ZAPF_GLYPH_NAMES", "ZapfDingbats glyph name to Unicode (`zapf_dings::glyph_name_to_unicode`).",
                 zn, is_uni=True)
    emit_codes(out, "TBL_ZAPF_DINGBATS", "ZapfDingbats built-in encoding (`zapf_dings::get`); empty is no entry.",
               code_map(section(zsrc, "ZAPF_DING_BATS")))
    emit_codes(out, "TBL_STANDARD", "StandardEncoding (`standard::get`).", code_map(section(read("standard"), "STANDARD")))
    emit_codes(out, "TBL_SYMBOL", "Symbol built-in encoding (`symbol::get`).", code_map(section(read("symbol"), "SYMBOL")))
    emit_codes(out, "TBL_WIN_ANSI", "WinAnsiEncoding (`win_ansi::get` before its `bullet` fallback).",
               code_map(section(read("win_ansi"), "WIN_ANSI")))
    emit_codes(out, "TBL_MAC_ROMAN", "MacRomanEncoding (`mac_roman::get`).", code_map(section(read("mac_roman"), "MAC_ROMAN")))
    emit_codes(out, "TBL_MAC_OS_ROMAN", "Mac OS Roman additions (`mac_os_roman::get`).",
               code_map(section(read("mac_os_roman"), "MAC_OS_ROMAN")))
    emit_codes(out, "TBL_MAC_EXPERT", "MacExpertEncoding (`mac_expert::get`).", code_map(section(read("mac_expert"), "MAC_EXPERT")))
    for inv, sname in (("mac_roman", "MAC_ROMAN_INVERSE"), ("mac_os_roman", "MAC_OS_ROMAN_INVERSE")):
        emit_records(out, "TBL_" + sname, "`" + inv + "::get_inverse`: glyph name to code.", inverse_map(section(read(inv), sname)))
    msrc = read("metrics")
    latin = ("COURIER", "COURIER_BOLD", "COURIER_BOLD_OBLIQUE", "COURIER_OBLIQUE", "HELVETICA", "HELVETICA_BOLD",
             "HELVETICA_BOLD_OBLIQUE", "HELVETICA_OBLIQUE", "TIMES_BOLD", "TIMES_BOLD_ITALIC", "TIMES_ITALIC",
             "TIMES_ROMAN")
    widths = {}
    for font in latin + ("SYMBOL", "ZAPF_DING_BATS"):
        body = section(msrc, font)
        pairs = entries(body, re.findall(r'"((?:[^"\\]|\\.)*)" => ([0-9]+)_f32,?\s*$', body, re.M))
        widths[font] = {unesc(k): int(v) for k, v in pairs}
    names = sorted(widths["HELVETICA"], key=lambda k: k.encode())
    for font in latin:
        assert sorted(widths[font]) == sorted(names), font
    emit_records(out, "TBL_LATIN_NAMES", "The glyph names of the 12 Latin standard fonts (all have the same 315).",
                 [(n, "") for n in names])
    for font in latin:
        out.append("///| AFM widths of " + font + " (`metrics::" + font + "`) in `TBL_LATIN_NAMES` order, 2 digits each.")
        out.append("let TBL_WIDTHS_" + font + " : String = " +
                   lit("".join(digits3(widths[font][n])[1:] for n in names)))
        out.append("")
    for font in ("SYMBOL", "ZAPF_DING_BATS"):
        emit_records(out, "TBL_METRICS_" + font, "AFM widths of " + font + " (`metrics::" + font + "`).",
                     [(k, str(v)) for k, v in widths[font].items()])
    sys.stdout.write("\n".join(out).rstrip("\n") + "\n")


main()
