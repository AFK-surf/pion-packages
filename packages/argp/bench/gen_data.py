#!/usr/bin/env python3
"""Command lines for the argp / pico-args / Go flag benchmark: one per line, words separated by
spaces. Only what the three parse the same way: long options before positionals (Go flag stops at
the first positional), values and positionals never starting with `-`. A line that parses has
`--name`, `--count` and `--verbose` at most once (pico-args takes the first and leaves the rest).
About one line in eight is a usage error: an unknown option, a bad number appended as a second
`--count x`, or a missing value as a final bare `--name` (so in 20,000 lines about 400 have
`--count` twice and about 400 `--name` twice; all of them are errors for the three parsers)."""
import random, sys
out, n = sys.argv[1], int(sys.argv[2])
rng = random.Random(20261211)
words = ["alpha", "beta", "gamma", "file.txt", "src/main.pion", "héllo", "x=y", "42", "µ"]
def line():
    groups = []
    opts = ["name", "count", "verbose"] + ["tag"] * rng.randint(0, 3)
    rng.shuffle(opts)
    for o in opts[: rng.randint(0, len(opts))]:
        if o == "verbose":
            groups.append(["--verbose"])
        elif o == "count":
            groups.append(["--count", str(rng.randint(0, 99999))])
        else:
            groups.append(["--" + o, rng.choice(words) + str(rng.randint(0, 9))])
    r = rng.random()
    if r < 0.04:
        groups.insert(rng.randint(0, len(groups)), ["--bogus"])
    w = [x for g in groups for x in g]
    if 0.04 <= r < 0.08:
        w += ["--count", "x" + str(rng.randint(0, 9))]
    elif 0.08 <= r < 0.12:
        return " ".join(w + ["--name"])
    w += [rng.choice(words) + str(rng.randint(0, 99)) for _ in range(rng.randint(0, 4))]
    return " ".join(w)
with open(out, "w") as f:
    for _ in range(n):
        f.write(line() + "\n")
