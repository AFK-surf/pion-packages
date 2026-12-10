#!/usr/bin/env python3
"""Error types convert to `String` (zero dependencies, Python 3.8+).

Every type a package returns as the error of a public `Result` (the return type of a
`pub fn`, `-> Result[T, E]`, with `E` declared in that package; `Result` types
among the parameters do not count) must have

    #into
    pub fn E::to_string(self : E) -> String

so that `?` applies it directly inside a function returning `Result[_, String]`
(what command-line programs write), and so that every error prints the same way.

Types that predate the rule are listed in `scripts/error_strings_baseline.txt`
(`<package> <type>` per line). The list may only shrink: a new package or a new
error type without the conversion fails, and so does a listed type that now has
it (remove its line).

    python3 scripts/check_error_strings.py             # check
    python3 scripts/check_error_strings.py --report    # print every error type and its state
    python3 scripts/check_error_strings.py --self-test # regression tests of the scanner
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASELINE = os.path.join(ROOT, "scripts", "error_strings_baseline.txt")


def result_error_types(sig):
    """Error type names of every `Result[A, B]` in a signature line (top-level comma)."""
    out = []
    for m in re.finditer(r"Result\[", sig):
        i, depth, cur, parts = m.end(), 1, "", []
        while i < len(sig) and depth > 0:
            c = sig[i]
            if c == "[":
                depth += 1
            elif c == "]":
                depth -= 1
                if depth == 0:
                    break
            if c == "," and depth == 1:
                parts.append(cur)
                cur = ""
            else:
                cur += c
            i += 1
        parts.append(cur)
        parts = [x for x in parts if x.strip()]  # a trailing comma leaves an empty part
        if len(parts) == 2:
            out.append(parts[1].strip())
    return out


def public_return_types(text):
    """Return-type text of every `pub fn` (after the parameter list, up to its body `{`)."""
    out = []
    for m in re.finditer(r"^pub fn [\w:\[\], ]*\(", text, re.M):
        i, depth = m.end(), 1
        while i < len(text) and depth > 0:
            if text[i] == "(":
                depth += 1
            elif text[i] == ")":
                depth -= 1
            i += 1
        body = text.find("{", i)
        if body < 0:
            continue
        ret = text[i:body]
        if "->" in ret:
            out.append(ret.split("->", 1)[1])
    return out


def package_sources(src):
    """Every non-test `.pion` file under `src`, subdirectories included."""
    files = []
    for root, dirs, names in os.walk(src):
        dirs.sort()
        for name in sorted(names):
            if name.endswith(".pion") and not name.endswith("_test.pion"):
                files.append(os.path.join(root, name))
    return files


def scan():
    rows = []
    pkgs = os.path.join(ROOT, "packages")
    for pkg in sorted(os.listdir(pkgs)):
        src = os.path.join(pkgs, pkg, "src")
        if not os.path.isdir(src):
            continue
        text = ""
        for path in package_sources(src):
            with open(path, encoding="utf-8") as f:
                text += f.read() + "\n"
        declared = set(re.findall(r"^pub (?:val )?(?:struct|enum) (\w+)", text, re.M))
        errs = set()
        for ret in public_return_types(text):
            for e in result_error_types(ret):
                if e in declared:
                    errs.add(e)
        for t in sorted(errs):
            ok = re.search(r"#into\s+(?:///[^\n]*\n\s*)*pub fn " + t + r"::to_string\(self : " + t + r"\) -> String", text)
            rows.append((pkg, t, ok is not None))
    return rows


def self_test():
    text = (
        "pub fn a(f : (String) -> Result[Int, ParamErr]) -> Int {\n}\n"
        "pub fn b(x : Int) -> Result[Int, RetErr] { Ok(x) }\n"
        "pub fn C::c(\n  self : C,\n) -> Result[\n  Int,\n  MultiErr,\n] {\n}\n"
        "pub fn d(r : Result[Int, Ignored]) -> Unit {}\n"
    )
    got = sorted(e for r in public_return_types(text) for e in result_error_types(r))
    assert got == ["MultiErr", "RetErr"], got
    import tempfile
    with tempfile.TemporaryDirectory() as d:
        os.makedirs(os.path.join(d, "sub"))
        for p in ("a.pion", "a_test.pion", os.path.join("sub", "b.pion")):
            open(os.path.join(d, p), "w").close()
        names = [os.path.relpath(p, d) for p in package_sources(d)]
        assert names == ["a.pion", os.path.join("sub", "b.pion")], names
    print("self-test ok")


def main():
    if "--self-test" in sys.argv:
        self_test()
        return
    rows = scan()
    with open(BASELINE, encoding="utf-8") as f:
        base = {tuple(l.split()) for l in f if l.strip() and not l.startswith("#")}
    fails = []
    for pkg, t, ok in rows:
        if "--report" in sys.argv:
            print("%-20s %-28s %s" % (pkg, t, "ok" if ok else ("baseline" if (pkg, t) in base else "MISSING")))
        if not ok and (pkg, t) not in base:
            fails.append("%s: %s has no `#into pub fn %s::to_string(self : %s) -> String`" % (pkg, t, t, t))
        if ok and (pkg, t) in base:
            fails.append("%s: %s converts now; remove it from scripts/error_strings_baseline.txt" % (pkg, t))
    known = {(p, t) for p, t, _ in rows}
    for entry in sorted(base - known):
        fails.append("baseline entry %s %s names no public error type; remove it" % entry)
    done = sum(1 for r in rows if r[2])
    print("error types: %d, with #into to_string: %d, baseline: %d" % (len(rows), done, len(base)))
    for f in fails:
        print("FAIL " + f)
    sys.exit(1 if fails else 0)


if __name__ == "__main__":
    main()
