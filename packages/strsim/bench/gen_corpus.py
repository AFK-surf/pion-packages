#!/usr/bin/env python3
"""Write the deterministic strsim benchmark corpora (LF-terminated lines).

  gen_corpus.py ascii   <out>   # 20,000 ASCII words/names/phrases, 3-40 bytes
  gen_corpus.py unicode <out>   # 20,000 mixed-script lines (Latin-1, Greek,
                                # Cyrillic, CJK, emoji), 2-24 scalars

Lines are random variants of a base vocabulary (typos: substitutions,
transpositions, insertions, deletions), the typical fuzzy-search shape.
"""
import random
import sys

ASCII_WORDS = (
    "kitten sitting saturday sunday rosettacode raisethysword martha marhta dixon "
    "dicksonx jellyfish smellyfish search engine optimization levenshtein damerau "
    "winkler jaro sorensen dice coefficient roaring bitmap container compression "
    "the quick brown fox jumps over lazy dog hello world pion packages registry"
).split()
UNI_WORDS = (
    "Café naïve Résumé Über Straße Ångström Øresund αλφα βήτα γάμμα ΔΕΛΤΑ Ωμέγα "
    "λόγος Москва ПРИВЕТ мир Строка 東京 中文 日本語 한국어 漢字 東京都庁 🙂 🚀 ✓ ★ 😀😃"
).split()


def mutate(rnd, s):
    cs = list(s)
    for _ in range(rnd.randint(0, 3)):
        if not cs:
            break
        op = rnd.randint(0, 3)
        i = rnd.randrange(len(cs))
        if op == 0:
            cs[i] = rnd.choice(s)
        elif op == 1 and i + 1 < len(cs):
            cs[i], cs[i + 1] = cs[i + 1], cs[i]
        elif op == 2:
            cs.insert(i, rnd.choice(s))
        else:
            del cs[i]
    return "".join(cs)


def main():
    kind, out = sys.argv[1], sys.argv[2]
    rnd = random.Random(20261215)
    words = ASCII_WORDS if kind == "ascii" else UNI_WORDS
    lines = []
    for _ in range(20000):
        k = rnd.randint(1, 3)
        base = " ".join(rnd.choice(words) for _ in range(k))
        line = mutate(rnd, base)
        limit = 40 if kind == "ascii" else 24
        lines.append(line[:limit])
    with open(out, "w", encoding="utf-8", newline="") as f:
        for line in lines:
            f.write(line + "\n")


if __name__ == "__main__":
    main()
