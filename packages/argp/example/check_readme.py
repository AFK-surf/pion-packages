#!/usr/bin/env python3
"""The program in argp's README is exactly example/src/main.pion (which CI checks and tests)."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "src", "main.pion")).read()
readme = open(os.path.join(os.path.dirname(HERE), "README.md")).read()
if "```pion\n" + src + "```\n" not in readme:
    print("FAIL: README.md's example differs from example/src/main.pion")
    sys.exit(1)
print("README example == example/src/main.pion")
