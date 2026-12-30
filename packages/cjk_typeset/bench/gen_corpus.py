#!/usr/bin/env python3
"""Deterministic Chinese prose corpus for the cjk_typeset benchmark.

One paragraph per line. Original sentences only; characters are limited to CJK
unified ideographs, full-width CJK punctuation, curly quotes, ASCII letters,
digits, a few ASCII marks and spaces, so every code point is its own grapheme.
"""
import sys

CLAUSES = [
    "夜里下过一场小雨", "街灯把影子拉得很长", "她把信折好放进抽屉", "风从河面上吹过来",
    "图书馆的窗台积了一层薄灰", "他终于想起那封没寄出的信", "我们沿着石桥慢慢走回去",
    "桌上的茶早就凉了", "远处传来几声犬吠", "雨停以后空气变得清新", "老人坐在门口晒太阳",
    "孩子们在操场上追逐", "新书摆满了整整三排书架", "车站的钟敲了十一下",
]
LATIN = ["Kotlin", "Swift", "Rust", "PDF", "HTTP", "Unicode", "Typeset", "OpenType", "Preview"]
NUMS = ["2026", "35%", "1200", "3.14", "12", "1234567"]
QUOTES = [("“", "”"), ("（", "）"), ("《", "》"), ("「", "」")]


def lcg(s):
    return (s * 6364136223846793005 + 1442695040888963407) & 0x7FFFFFFFFFFFFFFF


def paragraph(seed):
    s = seed
    out = []
    n = 4 + (s >> 40) % 9
    for _ in range(n):
        s = lcg(s)
        r = (s >> 33) % 100
        c = CLAUSES[(s >> 20) % len(CLAUSES)]
        if r < 15:
            o, cl = QUOTES[(s >> 12) % len(QUOTES)]
            out.append(o + c + cl)
        elif r < 25:
            out.append(c[:3] + LATIN[(s >> 10) % len(LATIN)] + c[3:])
        elif r < 33:
            out.append(c[:2] + NUMS[(s >> 14) % len(NUMS)] + c[2:])
        elif r < 37:
            out.append(c + "——" + CLAUSES[(s >> 7) % len(CLAUSES)][:4])
        elif r < 40:
            out.append(c + "……")
        else:
            out.append(c)
        s = lcg(s)
        p = (s >> 35) % 10
        out.append("，" if p < 6 else "。" if p < 8 else "；" if p < 9 else "！")
    if out[-1] != "。":
        out[-1] = "。"
    return "".join(out)


def main():
    path = sys.argv[1]
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 400
    seed = 20261217
    rows = []
    for _ in range(count):
        seed = lcg(seed)
        rows.append(paragraph(seed))
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(rows) + "\n")


if __name__ == "__main__":
    main()
