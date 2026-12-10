#!/usr/bin/env python3
"""`cli` code-size budget (zero dependencies, Python 3.8+).

Builds the programs in this directory with `pionc build --release`, reads
`pionc diag native-size --json`, and fails when:

  * the `cli` package's code bytes exceed the budget in `budget.json` for the
    binary format (`macho64` = macOS ARM64, `elf64` = Linux x86-64), or
  * a function of an optional feature is linked into a program that never turns
    that feature on. Optional features (subcommands, help layout, value checks,
    `num_args`, groups, inference, env prefix, deprecations, completion and
    docs) are registered as function values by the builders that enable them,
    so a program that never calls those builders must contain none of their
    functions: `absent` in `budget.json` lists them per program.

    PIONC=/path/to/pionc python3 packages/cli/size/check_size.py [--report]
"""
import json
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))


def measure(pionc, prog, out_dir):
    out = os.path.join(out_dir, "cli-size-" + prog)
    subprocess.run([pionc, "build", "--release", "-o", out, os.path.join(HERE, prog)], check=True,
                   stdout=subprocess.DEVNULL)
    raw = subprocess.run([pionc, "diag", "native-size", out, "--json", "--top", "100000"], check=True,
                         stdout=subprocess.PIPE).stdout
    d = json.loads(raw)
    cli = [p for p in d["packages"] if p.get("base_name") == "cli"]
    syms = [s["name"] for s in d["top_symbols"]]
    return d["format"], d["total_bytes"], (cli[0]["code_bytes"] if cli else 0), syms


def main():
    pionc = os.environ.get("PIONC", "pionc")
    report = "--report" in sys.argv
    budget = json.load(open(os.path.join(HERE, "budget.json")))
    fails = []
    with tempfile.TemporaryDirectory() as tmp:
        for prog, spec in budget["programs"].items():
            fmt, total, code, syms = measure(pionc, prog, tmp)
            cap = spec["cli_code_bytes"].get(fmt)
            status = "no budget" if cap is None else ("ok" if code <= cap else "OVER")
            print("%-7s %-8s file=%d cli=%d budget=%s %s" % (prog, fmt, total, code, cap, status))
            if cap is not None and code > cap:
                fails.append("%s: cli code %d B > budget %d B (%s)" % (prog, code, cap, fmt))
            for frag in spec.get("absent", []):
                hit = [s for s in syms if frag in s]
                if hit:
                    fails.append("%s: links %s although it never enables that feature" % (prog, hit[0]))
            if report:
                for s in sorted(x for x in syms if "_cli_" in x):
                    print("    " + s)
    for f in fails:
        print("FAIL " + f)
    sys.exit(1 if fails else 0)


if __name__ == "__main__":
    main()
