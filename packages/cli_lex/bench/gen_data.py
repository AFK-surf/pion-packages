#!/usr/bin/env python3
"""Command lines for the cli_lex vs lexopt benchmark: one per line, words separated by spaces."""
import random, sys
out, n = sys.argv[1], int(sys.argv[2])
rng = random.Random(20261210)
shorts = list("abcdnoqvx")
longs = ["out", "jobs", "verbose", "name", "level", "dry-run", "color", "x"]
def word():
    r = rng.random()
    if r < 0.25:
        return "-" + "".join(rng.choice(shorts) for _ in range(rng.randint(1, 4)))
    if r < 0.30:
        return "-" + rng.choice("on") + rng.choice(["v", "=v", "12", "=", "-3"])
    if r < 0.55:
        return "--" + rng.choice(longs) + rng.choice(["", "", "=1", "=a=b", "="])
    if r < 0.60:
        return rng.choice(["-", "--", "-5", "-1.5", "µ", "-µa"])
    return rng.choice(["file", "a.txt", "src/main.pion", "42", "héllo", "x=y"]) + str(rng.randint(0, 99))
with open(out, "w") as f:
    for _ in range(n):
        f.write(" ".join(word() for _ in range(rng.randint(1, 12))) + "\n")
