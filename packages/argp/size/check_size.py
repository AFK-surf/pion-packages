#!/usr/bin/env python3
"""`argp` size budget, public surface and misuse check (zero dependencies, Python 3.8+).

Builds the probes of this directory with `pionc build --release` and fails when
- `argp`'s code bytes in `min` (a small program) or `relman` (the relman-min command line) exceed
  the budget in `budget.json` for the binary format, or are 0 (no code attributed to `argp`);
- `min` / `relman` do not answer a few command lines as they should (`RUNS`): the size measured is
  that of a program that really parses;
- `import_only` (`hello` with `argp` imported, nothing called) has more code + read-only data +
  data than `hello` plus `import_only_max_delta`;
- a function the probe never uses is linked (`absent`: the declaration check and the spelling
  tips, which only `check` / `parse_suggest` reach);
- `misuse` (reading an undeclared name, a builder modifier with no row of its command before it,
  help of an unknown subcommand) does not stop with the message naming the mistake;
- the public items of the package (their signatures from `pionc doc --json`, struct fields and
  `priv` marks included) differ from `public_api`.
It also prints how much larger each probe is than `hello` (code + read-only data + data).

    PIONC=/path/to/pionc python3 packages/argp/size/check_size.py
"""
import json
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
PKG = os.path.dirname(HERE)
SECTIONS = ("__TEXT,__text", "__TEXT,__const", "__TEXT,__cstring", "__DATA,__data", "__DATA,__const", ".text",
            ".rodata", ".data", ".data.rel.ro", ".rela.dyn")


def build(pionc, prog, out_dir):
    out = os.path.join(out_dir, "argp-size-" + prog)
    subprocess.run([pionc, "build", "--release", "-o", out, os.path.join(HERE, prog)], check=True,
                   stdout=subprocess.DEVNULL)
    return out


def measure(pionc, prog, out_dir):
    out = build(pionc, prog, out_dir)
    raw = subprocess.run([pionc, "diag", "native-size", out, "--json", "--top", "100000"], check=True,
                         stdout=subprocess.PIPE).stdout
    d = json.loads(raw)
    code = sum(p["code_bytes"] for p in d["packages"] if p.get("base_name") == "argp")
    loaded = sum(s["bytes"] for s in d.get("sections", []) if s["name"] in SECTIONS)
    return d["format"], code, loaded, [s["name"] for s in d["top_symbols"]], out


# Command lines each parsing probe must answer (argv, exit code, start of stdout / stderr).
RUNS = {
    "min": [
        (["--name", "ann", "-n", "2", "T"], 0, "hello ann T\nhello ann T\n"),
        (["-v", "T"], 0, "HELLO world T\n"),
        (["--count=x", "T"], 2, "error: invalid value 'x' for '--count': not an integer"),
        (["--help"], 0, "Usage: hello [OPTIONS] <TARGET>"),
    ],
    "relman": [
        (["api", "u", "--token", "t"], 0, "api u t\n"),
        (["--json", "download", "u", "-o", "f"], 0, "download u -> f (json)\n"),
        (["config", "k"], 0, "config k = -\n"),
        (["run", "--", "ls", "-l"], 0, "run ls -l\n"),
        (["download", "u"], 2, "error: the following required argument was not provided: '-o'"),
        (["-V"], 0, "relman-min 0.1.0\n"),
    ],
}


def public_items(pionc):
    """Every public item as its signature (`pionc doc --json`): functions with their parameter and
    result types, structs with their fields and which of them are `priv`."""
    raw = subprocess.run([pionc, "doc", "--json", PKG], check=True, stdout=subprocess.PIPE).stdout
    d = json.loads(raw)
    sigs = set()
    for p in d["packages"]:
        for it in p["items"]:
            sigs.add(it["sig"])
    return sigs


def main():
    pionc = os.environ.get("PIONC", "pionc")
    budget = json.load(open(os.path.join(HERE, "budget.json")))
    fails = []
    with tempfile.TemporaryDirectory() as tmp:
        fmt, _, hloaded, _, _ = measure(pionc, "hello", tmp)
        _, icode, iloaded, _, _ = measure(pionc, "import_only", tmp)
        cap = budget["import_only_max_delta"]
        print("import_only %-8s sections=+%d over hello (budget %d) argp code=%d %s" % (
            fmt, iloaded - hloaded, cap, icode, "ok" if iloaded - hloaded <= cap else "OVER"))
        if iloaded - hloaded > cap:
            fails.append("importing argp adds %d B > %d B" % (iloaded - hloaded, cap))
        for prog in ("min", "relman"):
            fmt, code, loaded, syms, exe = measure(pionc, prog, tmp)
            # the probe must really parse: argp code is there, and it answers its command lines
            if code <= 0:
                fails.append("%s: no code attributed to argp (%d B): the probe does not use the parser" % (prog, code))
            for argv, rc, out in RUNS[prog]:
                p = subprocess.run([exe] + argv, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env={})
                got = (p.stdout if rc == 0 else p.stderr).decode("utf-8", "replace")
                if p.returncode != rc or not got.startswith(out):
                    fails.append("%s %s: exit %d, %r; want exit %d, %r" % (prog, argv, p.returncode, got[:200], rc, out))
            cap = budget["programs"][prog]["argp_code_bytes"].get(fmt)
            print("%-11s %-8s sections=+%d over hello argp code=%d budget=%s %s" % (
                prog, fmt, loaded - hloaded, code, cap, "ok" if cap is None or code <= cap else "OVER"))
            if cap is not None and code > cap:
                fails.append("%s: argp code %d B > budget %d B (%s)" % (prog, code, cap, fmt))
            for frag in budget["programs"][prog].get("absent", []):
                hit = [s for s in syms if frag in s]
                if hit:
                    fails.append("%s links %s although it never calls it" % (prog, hit[0]))
        exe = build(pionc, "misuse", tmp)
        for case, want in (("name", "argp: mismatch between definition and access: argument 'tokn' is not defined for 'p'"),
                           ("after_sub", "argp: required() needs a flag / opt / pos before it in the command being declared ('s')"),
                           ("empty", "argp: required() needs a flag / opt / pos before it in the command being declared ('p')"),
                           ("help", "argp: the declaration has no subcommand 't'")):
            p = subprocess.run([exe, case], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            ok = p.returncode != 0 and want in p.stderr.decode("utf-8", "replace") and not p.stdout
            print("misuse %-9s exit=%d %s" % (case, p.returncode, "ok" if ok else "NOT STOPPED"))
            if not ok:
                fails.append("misuse %s did not stop the program with %r (exit %d, stdout %r, stderr %r)" % (
                    case, want, p.returncode, p.stdout[:200], p.stderr[:200]))
    got = public_items(pionc)
    want = set(budget["public_api"])
    if got != want:
        fails.append("public API changed: added %s, removed %s (update public_api in budget.json on purpose)" % (
            sorted(got - want), sorted(want - got)))
    else:
        print("public API  %d items as listed" % len(got))
    for f in fails:
        print("FAIL " + f)
    sys.exit(1 if fails else 0)


if __name__ == "__main__":
    main()
