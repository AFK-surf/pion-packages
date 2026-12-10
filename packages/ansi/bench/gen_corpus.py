#!/usr/bin/env python3
"""Write the deterministic ansi benchmark corpus (about 1 MiB): colored log
lines mixing ASCII, CJK and emoji words with SGR styles (16 / 256 / true
color, bold, underline), the way CLI output looks. Only SGR is used: Rust
`console` does not recognize OSC sequences (hyperlinks), so with them its
output would differ; OSC handling is covered by the unit tests instead. No
text needs Unicode normalization."""
import random
import sys

WORDS = ("info warn error GET POST /api/v1/items 200 404 500 12ms 3.4s user=alice id=42 "
         "build test deploy cache hit miss retry ok failed done "
         "数据 同步 完成 失败 名前 状態 東京 한국어 "
         "🚀 ✅ 🎉 ⚠ ★").split()
STYLES = ["31", "32", "33", "34", "36", "1", "2", "4", "38;5;208", "38;2;95;135;175", "48;5;236", "1;31"]
CLOSES = {"31": "39", "32": "39", "33": "39", "34": "39", "36": "39", "1": "22", "2": "22", "4": "24",
          "38;5;208": "39", "38;2;95;135;175": "39", "48;5;236": "49", "1;31": "22;39"}


def main():
    rnd = random.Random(20261210)
    out = []
    size = 0
    while size < 1 << 20:
        parts = []
        for _ in range(rnd.randint(3, 18)):
            w = rnd.choice(WORDS)
            r = rnd.random()
            if r < 0.3:
                s = rnd.choice(STYLES)
                w = "\x1b[" + s + "m" + w + "\x1b[" + CLOSES[s] + "m"
            parts.append(w)
        line = " ".join(parts)
        out.append(line)
        size += len(line.encode()) + 1
    open(sys.argv[1], "w", encoding="utf-8").write("\n".join(out) + "\n")


main()
