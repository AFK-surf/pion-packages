#!/usr/bin/env python3
"""Checks that the proofs of a package notice the faults of its `packages/<pkg>/proofs/mutants.toml`.

Each fault is put into a copy of the repository, and `build.py` has to fail there in a proof: in
`Ref/<Pkg>.lean`, since the program does not do what its model does any more. The environment is
that of build.py. A Lean build runs for every fault, so this is for a change of the proofs or of
Pion, not for every pull request.
"""

import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import tomllib

REPO = pathlib.Path(__file__).resolve().parent.parent


def main():
    for pkg in sys.argv[1:] or sys.exit("usage: mutate.py <package>..."):
        mutants = tomllib.loads((REPO / "packages" / pkg / "proofs" / "mutants.toml").read_text())["mutant"]
        with tempfile.TemporaryDirectory() as tmp:
            copy = pathlib.Path(tmp, "repo")
            files = subprocess.run(["git", "ls-files", "-z", "pion.toml", "pion.lock", "proofs", "packages/*.pion",
                                    "packages/*.toml", "packages/*.lean", "packages/*.c", "packages/*.h"],
                                   cwd=REPO, check=True, capture_output=True, text=True).stdout.split("\0")
            for name in filter(None, files):
                (copy / name).parent.mkdir(parents=True, exist_ok=True)
                shutil.copy(REPO / name, copy / name)
            build = [sys.executable, "-BI", str(copy / "proofs" / "build.py"), "--work", str(pathlib.Path(tmp, "work")), pkg]
            subprocess.run(build, check=True, stdout=subprocess.DEVNULL)
            missed = []
            for m in mutants:
                path = copy / "packages" / pkg / m["file"]
                source = path.read_text()
                parts = source.split(m["old"])
                nth = m.get("occurrence", 1)
                if len(parts) <= nth:
                    sys.exit(f"FAIL: {pkg}: {m['file']} has no occurrence {nth} of {m['old']!r}")
                path.write_text(m["old"].join(parts[:nth]) + m["new"] + m["old"].join(parts[nth:]))
                run = subprocess.run(build, capture_output=True, text=True)
                path.write_text(source)
                noticed = run.returncode != 0 and re.search(r"Ref/\S+\.lean:\d+", run.stdout)
                if run.returncode != 0 and not noticed:
                    sys.exit(f"FAIL: {pkg}: {m['what']}: not a proof that failed:\n{run.stdout}{run.stderr}")
                print("noticed" if noticed else "MISSED ", pkg, m["what"], flush=True)
                if not noticed:
                    missed.append(m["what"])
        if missed:
            sys.exit(f"FAIL: {pkg}: {len(missed)} of {len(mutants)} faults not noticed")


main()
