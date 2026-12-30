#!/usr/bin/env python3
"""Write the deterministic table benchmark input: 2,000 rows x 6 columns of
`kubectl get pods`-like ASCII text, tab-separated (ASCII so Go's tabwriter,
which counts runes, lines up the same way)."""
import random
import sys

rnd = random.Random(20261210)
status = ["Running", "Pending", "CrashLoopBackOff", "Completed", "Error", "ContainerCreating"]
words = "api web worker cache db queue metrics ingress auth billing search frontend".split()
rows = ["NAME\tREADY\tSTATUS\tRESTARTS\tAGE\tNODE"]
for i in range(2000):
    name = "-".join(rnd.choice(words) for _ in range(rnd.randint(1, 3))) + "-" + "%010x" % rnd.getrandbits(40)
    ready = "%d/%d" % (rnd.randint(0, 3), 3)
    note = " ".join(rnd.choice(words) for _ in range(rnd.randint(0, 6)))
    rows.append("\t".join([name, ready, rnd.choice(status), str(rnd.randint(0, 999)), "%dd" % rnd.randint(0, 400), "node-%d %s" % (rnd.randint(1, 64), note)]))
open(sys.argv[1], "w").write("\n".join(rows) + "\n")
