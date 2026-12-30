#!/usr/bin/env python3
"""Deterministic generator for >=20,000 ECMA-262 RegExp differential test cases.

Output TSV format:
  mode<TAB>flags<TAB>start_idx<TAB>pattern_hex<TAB>input_hex
where:
  mode = 0: Latin-1 input bytes (hex-encoded)
  mode = 1: UTF-16 input code units (comma-separated 4-hex-digit u16 values)
"""
import random
import sys


def to_utf16_units(s: str):
    b = s.encode("utf-16-le")
    return [b[i] | (b[i + 1] << 8) for i in range(0, len(b), 2)]


def fmt_u16(units):
    return ",".join(f"{u:04x}" for u in units)


def fmt_latin1(s: str):
    return s.encode("latin-1").hex()


def add_utf16(cases, flags, start, pat, units):
    cases.append((1, flags, start, pat.encode("utf-8").hex(), fmt_u16(units)))


def add_str(cases, flags, start, pat, text):
    if all(ord(c) < 256 for c in text):
        cases.append((0, flags, start, pat.encode("utf-8").hex(), fmt_latin1(text)))
    add_utf16(cases, flags, start, pat, to_utf16_units(text))


def main():
    out_path = sys.argv[1] if len(sys.argv) > 1 else "diff_cases.tsv"
    rng = random.Random(20261216)
    cases = []

    # 1. Core literals, escapes, classes, quantifiers, captures, capture reset, zero-width guards
    core_pats = [
        "(b+)c", "(a+)(b+)(c+)", "(a+?)(a+)", "(a+)(a+?)", "(z)((a+)?(b+)?(c))*",
        "(\\.(?=com|org)|/)", "(\\.(?!com|org)|/)", "(?=(a+))",
        "()*?a", "(?:(?=(abc)))a", "(?:(?=(abc)))?a", "(?:(?=(abc))){0,2}a",
        "(?:|[\\w])+([0-9])", "a{1+", "{1a}", "[a-]", "[\\-]",
        "\\x61", "\\u0061", "\\ca", "\\\\a", "\\c0", "\\0", "\\01", "\\12",
        "a{0}", "a{0,0}", "a{2,4}", "a{2,4}?", "a{2,}", "a{2,}?", "(a?){2,4}",
        "(a*)*b", "((a?)?){0,3}b", "^abc$", "\\bword\\b", "\\Bword\\B",
        "[a-z0-9_]+", "[^a-z]+", "[\\d\\s\\w]+", "[\\D\\S\\W]+",
        "[\\d-a]", "[a-\\d]", "[-a]", "[a-z-]", "[]", "[^]",
        "(a|ab)c", "(ab|a)c", "a|ab", "ab|a", "(a)|(b)", "(a)?(b)?",
        "\\d+\\.\\d+", "\\s+\\S+\\s+", "foo\\nbar", "foo\\r\\nbar",
        # Invalid syntax cases to test error agreement too
        "[z-a]", "(unclosed", "*abc", "+abc", "?abc", "a{5,2}", "\\", "[abc",
        "(?<1bad>a)", "(?<x>a)(?<x>b)", "(?z:a)", "(?ii:a)", "(?i-i:a)", "(?-:a)",
    ]
    core_inputs = [
        "", "a", "ab", "abc", "abbbbbc", "ah.com", "baaabac", "zaacbbbcac",
        "a{11", "{1a}", ",", "123a23", "aaa", "aaab", "   foo\nbar\r\nbaz  ",
        "word sword words", "A-Z_09", "\x01", "\\a", "\\c0", "\x00a", "x\x00y",
        "12.34", "foo\u2028bar\u2029baz", "caf\xe9", "CAF\xc9",
    ]
    for pat in core_pats:
        for fl in ("", "i", "m", "s", "y", "im", "is", "ms", "u", "iu"):
            for inp in core_inputs:
                add_str(cases, fl, 0, pat, inp)
                if len(inp) > 1 and ("y" in fl or rng.random() < 0.15):
                    add_str(cases, fl, 1, pat, inp)

    # 2. Four-way lookaround (positive/negative lookahead & lookbehind)
    la_pats = [
        "(?<=\\$)\\d+", "(?<!\\$)\\b\\d+\\b", "(?<=a+)b", "(?<=a+?)b",
        "(?<=(\\d+))x", "(?<=(\\d+?))x", "(?<=\\1(\\w+))!", "(?<=(\\w+)\\1)!",
        "(?<!foo)bar", "(?<=foo|foobar)baz", "(?<=foobar|foo)baz",
        "(?<=(a)(b))c", "(?<=(?:a|ab))c", "(?<!(a+))b",
        "(?=(a+))\\1b", "(?!a+b)a+", "(?<=(?=a)a)b", "(?=(?<=a)b)",
        "(?<=^abc)def", "(?<=^abc)def", "(?<!^a)b",
        "(?<=\\b\\w+)!", "(?<=\\s)\\w+", "(?<=.)a", "(?<=.{2,4})x",
    ]
    la_inputs = [
        "price: $420", "$100 and 200", "aaab", "1053x", "abab!", "foobar",
        "bar", "foobarbaz", "foobaz", "abc", "abbc", "aaabbb", "abcdef",
        "a\nabcdef", "hello world!", "  foo  bar", "12345x", "xy",
    ]
    for pat in la_pats:
        for fl in ("", "i", "m", "s", "u", "iu", "y"):
            for inp in la_inputs:
                add_str(cases, fl, 0, pat, inp)

    # 3. Named captures, backreferences, duplicate named groups, inline modifiers
    named_pats = [
        "(?<year>\\d{4})-(?<month>\\d{2})-(?<day>\\d{2})",
        "(?<tag>[a-z]+)>(.*)</\\k<tag>>",
        "(?<x>a)|(?<x>b)",
        "(?:(?<x>a)|(?<x>b))\\k<x>",
        "(?:(?<x>a)|(?<x>b))\\k<x>+",
        "\\k<foo>",
        "(?<a_1>\\w+)-\\k<a_1>",
        "(?<$x>\\d+)\\k<$x>",
        "(?i:abc)(?-i:def)",
        "(?m:^bar$)",
        "(?s:a.b)",
        "(?im-s:^a.b$)",
        "(\\w+)\\s+\\1",
        "(a)(b)(c)\\3\\2\\1",
        "(?:(a)|(b))\\1\\2",
        "\\1(a)",
    ]
    named_inputs = [
        "date=2026-12-16", "<div>hello</DIV>", "a", "b", "aa", "bb", "ab",
        "k<foo>", "abc-abc", "ABC-abc", "123123", "ABCdef", "ABCDEF",
        "foo\nbar\nbaz", "a\nb", "hello HELLO", "abccba", "aa", "bb",
    ]
    for pat in named_pats:
        for fl in ("", "i", "u", "iu"):
            for inp in named_inputs:
                add_str(cases, fl, 0, pat, inp)

    # 4. UTF-16 lone surrogates, surrogate pairs, astral code points, Unicode case folding
    u16_pats = [
        "^.$", "^..$", ".", "\\uD800", "\\uDC00", "\\uD800\\uDC00",
        "[\\uD800-\\uDFFF]", "[\\uD800-\\uDBFF]", "[\\uDC00-\\uDFFF]",
        "\\u{10000}", "\\u{1F600}", "[\\u{10000}-\\u{10FFFF}]",
        "[^a]", "k", "s", "\\b\\w+\\b", "\\B\\w+\\B",
        "[a-z]", "[A-Z]", "\\w+", "\\W+", "\\s+", "\\S+",
        "(?<=\\uD800)a", "(?<=.)a", "(?<=\\u{1F600})x",
        "\\u{10400}", "[\\u{10400}-\\u{10427}]",  # Deseret astral case folding
    ]
    u16_inputs = [
        [],
        [0x0061],
        [0xD800],
        [0xDC00],
        [0xD800, 0xDC00],
        [0xD83D, 0xDE00],
        [0x0061, 0xD800, 0x0062],
        [0x0061, 0xDC00, 0x0062],
        [0x0061, 0xD83D, 0xDE00, 0x0078],
        [0xDC00, 0xD800],
        [0xD800, 0xD800, 0xDC00],
        [0x212A],  # Kelvin sign
        [0x017F],  # Long S
        [0x0061, 0x212A, 0x017F, 0x0062],
        [0x0391, 0x03B1, 0x03C2, 0x03C3],  # Greek Alpha/alpha/final sigma/sigma
        [0xD801, 0xDC00],  # U+10400 Deseret Capital Long I
        [0xD801, 0xDC28],  # U+10428 Deseret Small Long I
        [0x0020, 0x00A0, 0x1680, 0x2000, 0x2028, 0x2029, 0x3000, 0xFEFF],
    ]
    for pat in u16_pats:
        for fl in ("", "i", "u", "iu", "s", "su", "y", "yu"):
            for units in u16_inputs:
                add_utf16(cases, fl, 0, pat, units)
                if len(units) >= 2:
                    # Test starting on index 1 (including mid-surrogate pair!)
                    add_utf16(cases, fl, 1, pat, units)

    # 5. Unicode property escapes \p{...} / \P{...}
    prop_pats = [
        "\\p{Lu}+", "\\p{Ll}+", "\\p{L}+", "\\p{Nd}+", "\\p{P}+", "\\p{Zs}+",
        "\\p{General_Category=Letter}+", "\\p{gc=Nd}+",
        "\\p{Script=Han}+", "\\p{sc=Greek}+", "\\p{sc=Latin}+",
        "\\p{Script_Extensions=Han}+", "\\p{scx=Common}+",
        "\\p{ASCII}+", "\\P{ASCII}+", "\\p{ASCII_Hex_Digit}+",
        "\\p{White_Space}+", "\\p{Alphabetic}+", "\\p{Lowercase}+",
        "\\p{Uppercase}+", "\\p{Math}+", "\\p{Emoji}+",
        "\\p{ID_Start}\\p{ID_Continue}*", "\\p{Assigned}+",
        "[\\p{Lu}\\p{Nd}]+", "[^\\p{ASCII}]+",
        # Invalid property names
        "\\p{NotAProperty}", "\\p{Script=NoSuchScript}", "\\p{gc=NoSuchGC}",
    ]
    prop_inputs = [
        "abc123XYZ", "abΩΔcd", "abc汉字123", "Hello 世界 42!",
        "zz09AFff!", "αβγ+∑=∞", "😀🚀abc", "  \t\u3000a", "_var123 $foo",
    ]
    for pat in prop_pats:
        for fl in ("u", "iu"):
            for inp in prop_inputs:
                add_str(cases, fl, 0, pat, inp)

    # 6. Randomized combinatorial patterns to exceed 22,000 cases
    atoms = ["a", "b", "c", ".", "\\d", "\\w", "\\s", "[ab]", "[^a]", "(a)", "(?:ab)", "(?=a)", "(?!b)", "(?<=a)", "(?<!b)"]
    quants = ["", "?", "*", "+", "{1,2}", "*?", "+?", "??"]
    rand_inputs = ["", "a", "ab", "aba", "aabb", "baba", "12a b", "abc123", "aaabbb", "cab"]
    for _ in range(1200):
        k = rng.randint(1, 4)
        parts = []
        for _ in range(k):
            a = rng.choice(atoms)
            q = rng.choice(quants) if not a.startswith("(?<") else ""
            parts.append(a + q)
        pat = "".join(parts)
        if rng.random() < 0.25:
            pat = pat + "|" + rng.choice(atoms)
        fl = rng.choice(["", "i", "m", "s", "u", "iu", "y"])
        inp = rng.choice(rand_inputs)
        add_str(cases, fl, 0, pat, inp)

    with open(out_path, "w", encoding="utf-8") as f:
        for mode, fl, start, pat_h, inp_h in cases:
            f.write(f"{mode}\t{fl}\t{start}\t{pat_h}\t{inp_h}\n")
    print(f"Generated {len(cases)} differential test cases -> {out_path}")


if __name__ == "__main__":
    main()
