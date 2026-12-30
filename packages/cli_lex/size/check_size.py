#!/usr/bin/env python3
"""`cli_lex` code-size budget (zero dependencies, Python 3.8+).

Builds `size/lex` (a small program's whole argument handling with `cli_lex::Parser`) and
`size/hello` (the same output without argument parsing) with `pionc build --release`, and fails
when `cli_lex`'s code bytes exceed the budget in `budget.json` for the binary format, or when a
function of a feature the program never turns on is linked (`absent`). It also prints how much
larger `lex` is than `hello` (code + read-only data + data sections), the cost of adding argument
parsing to a program.

    PIONC=/path/to/pionc python3 packages/cli_lex/size/check_size.py
"""
import json
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SECTIONS = ("__TEXT,__text", "__TEXT,__const", "__TEXT,__cstring", "__DATA,__data", ".text", ".rodata", ".data")


def measure(pionc, prog, out_dir):
    out = os.path.join(out_dir, "cli-lex-size-" + prog)
    subprocess.run([pionc, "build", "--release", "-o", out, os.path.join(HERE, prog)], check=True,
                   stdout=subprocess.DEVNULL)
    raw = subprocess.run([pionc, "diag", "native-size", out, "--json", "--top", "100000"], check=True,
                         stdout=subprocess.PIPE).stdout
    d = json.loads(raw)
    code = sum(p["code_bytes"] for p in d["packages"] if p.get("base_name") == "cli_lex")
    loaded = sum(s["bytes"] for s in d.get("sections", []) if s["name"] in SECTIONS)
    return d["format"], d["total_bytes"], code, loaded, [s["name"] for s in d["top_symbols"]]


def main():
    pionc = os.environ.get("PIONC", "pionc")
    budget = json.load(open(os.path.join(HERE, "budget.json")))
    fails = []
    with tempfile.TemporaryDirectory() as tmp:
        fmt, total, code, loaded, syms = measure(pionc, "lex", tmp)
        _, htotal, _, hloaded, _ = measure(pionc, "hello", tmp)
        cap = budget["cli_lex_code_bytes"].get(fmt)
        print("lex     %-8s file=%d (hello %d) sections=+%d over hello cli_lex=%d budget=%s %s" % (
            fmt, total, htotal, loaded - hloaded, code, cap, "ok" if cap is None or code <= cap else "OVER"))
        if cap is not None and code > cap:
            fails.append("cli_lex code %d B > budget %d B (%s)" % (code, cap, fmt))
        for frag in budget.get("absent", []):
            hit = [s for s in syms if frag in s]
            if hit:
                fails.append("links %s although the program never enables it" % hit[0])
    for f in fails:
        print("FAIL " + f)
    sys.exit(1 if fails else 0)


if __name__ == "__main__":
    main()
