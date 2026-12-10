#!/usr/bin/env python3
"""Write the deterministic strs benchmark corpus (about 1 MiB of valid UTF-8).

Mixed-script prose lines (ASCII, Latin-1 accents, Greek, Cyrillic, CJK, emoji),
runs of spaces/tabs and Unicode white space, LF and CRLF line ends. It avoids
the scalars whose Unicode full case mapping differs from the simple mapping
(capital sigma, U+0130, U+00DF, ligatures), so Rust's `to_lowercase` and Go's
`strings.ToLower` give the same bytes as `strs::to_lower`.
"""
import random
import sys

WORDS = (
    "the quick brown fox jumps over lazy dog Pion Strings Slices Maps CLI parse "
    "Café naïve Résumé Über Straße Ångström Øresund "
    "αλφα βήτα γάμμα ΔΕΛΤΑ Ωμέγα λόγος "
    "Москва ПРИВЕТ мир Строка "
    "東京 中文 日本語 한국어 漢字 "
    "🙂 🚀 ✓ ★ "
    "HTTP/1.1 key=value a,b,c 0x1F 42 -17 3.14"
).split()
SPACES = [" ", " ", " ", "  ", "\t", " \t ", " ", "　", " "]


def main():
    out = sys.argv[1]
    rnd = random.Random(20261210)
    lines = []
    size = 0
    while size < 1 << 20:
        n = rnd.randint(0, 18)
        parts = []
        for _ in range(n):
            parts.append(rnd.choice(WORDS))
            parts.append(rnd.choice(SPACES))
        line = "".join(parts)
        if rnd.random() < 0.1:
            line = "  " + line
        lines.append(line)
        size += len(line.encode()) + 1
    with open(out, "w", encoding="utf-8", newline="") as f:
        for i, line in enumerate(lines):
            f.write(line + ("\r\n" if i % 5 == 0 else "\n"))


if __name__ == "__main__":
    main()
