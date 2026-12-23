#!/usr/bin/env python3
"""Tests keep their meaning under `pionc test --release` (zero dependencies, Python 3.8+).

`--release` erases `debug_assert(cond, "msg")` whole, `cond` included. A test that
does work inside `cond` (`debug_assert(server.accept_finished(rec), "Finished")`)
then skips a step and fails later or, worse, passes without checking anything.
Two rules for `packages/**/*_test.pion`:

1. The transport packages in STRICT run in CI with `--release` as well, so their
   tests contain no `debug_assert` at all. Write
   `if !(cond) { panic("msg") }`, which both build modes evaluate.
2. In every other package no `debug_assert` may contain a visible write: a `mut`
   argument, an assignment, or a mutating built-in method (`push`, `pop`, ...).
   Counts that predate the rule are in `scripts/release_asserts_baseline.txt`
   (`<package> <count>` per line); they may only shrink. With `--base-ref <commit>`
   or RELEASE_ASSERTS_BASE (required in CI), no count may exceed that commit's.

Rule 2 reads the text only: it does not see a write inside a called function.
Rule 1 has no such gap, which is why it is not a list of allowed calls.

    python3 -B scripts/check_release_asserts.py             # check
    python3 -B scripts/check_release_asserts.py --base-ref origin/main
    python3 -B scripts/check_release_asserts.py --report    # also print every rule 2 site
    python3 -B scripts/check_release_asserts.py --self-test # regression tests
"""
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
BASELINE = ROOT / "scripts" / "release_asserts_baseline.txt"
STRICT = ("iroh_endpoint", "iroh_relay", "quic", "tls13")

CALL = re.compile(r"(?<![\w.])debug_assert\s*\(")
TOKEN = re.compile(r"//|#\||[\"'{}]")
PLAIN = re.compile(r'[^"\\]+')
CHAR = re.compile(r"'(?:\\u\{[0-9a-fA-F]+\}|\\x[0-9a-fA-F]{2}|\\.|[^\\'\n])'")
MUT_ARG = re.compile(r"(?<!\w)mut\s+\w+(?!\w*\s*:)")  # not a closure parameter, `fn(mut x : T)`
COMPOUND = re.compile(r"[-+*/%&|^]=(?!=)|<<=|>>=")
EQUALS = re.compile(r"(?<![-+*/%&|^=!<>])=(?![=>])")
STATEMENT = re.compile(r"[{};\n]|=>")
MUTATING = re.compile(
    r"\.(?:push|pop|insert|remove|clear|append|extend|truncate|swap|sort|sort_by|reverse|fill|set"
    r"|store|exchange|fetch_\w+|compare_exchange\w*|compare_and_swap|write_\w+|blit_to|take_\w+|copy_from_\w+)\s*\("
)


def blank(text):
    """`text` with comments and literals blanked: same length, same lines.

    Code interpolated into a string (`"\\{f(x)}"`) is kept, because it runs.
    """
    out = list(text)
    n = len(text)

    def erase(a, b):
        for k in range(a, min(b, n)):
            if out[k] != "\n":
                out[k] = " "

    def code(i, nested):
        """Scan code from `i`; with `nested`, stop at the `}` closing an interpolation."""
        depth = 0
        while True:
            m = TOKEN.search(text, i)
            if not m:
                return n
            i, token = m.start(), m.group()
            if token in ("//", "#|"):  # a comment, or a line of a multi-line string
                end = text.find("\n", i)
                end = n if end < 0 else end
                erase(i, end)
                i = end
            elif token == '"':
                i = string(i)
            elif token == "'":
                char = CHAR.match(text, i)
                if char:
                    erase(i, char.end())
                i = char.end() if char else i + 1
            else:
                if nested and token == "}" and depth == 0:
                    return i
                depth += 1 if token == "{" else -1
                i += 1

    def string(i):
        erase(i, i + 1)
        i += 1
        while i < n and text[i] != '"':
            if text.startswith("\\{", i):
                erase(i, i + 2)
                i = code(i + 2, True)
                erase(i, i + 1)
                i += 1
            elif text[i] == "\\":
                erase(i, i + 2)
                i += 2
            else:
                end = PLAIN.match(text, i).end()
                erase(i, end)
                i = end
        erase(i, i + 1)
        return i + 1

    code(0, False)
    return "".join(out)


def asserts(text):
    """`(line, arguments)` of every `debug_assert(...)`, literals and comments blanked."""
    if "debug_assert" not in text:
        return []
    clean = blank(text)
    found = []
    for m in CALL.finditer(clean):
        i, depth = m.end(), 1
        while i < len(clean) and depth:
            depth += (clean[i] in "([{") - (clean[i] in ")]}")
            i += 1
        found.append((clean.count("\n", 0, m.start()) + 1, clean[m.end() : i - 1]))
    return found


def assigns(args):
    """Whether `args` holds an assignment statement.

    A statement sits directly in a `{` block. Directly in `(` a lone `=` names an
    argument, and after `let` it binds a new name.
    """
    if COMPOUND.search(args):
        return True
    for m in EQUALS.finditer(args):
        open_brackets = []
        for c in args[: m.start()]:
            if c in "([{":
                open_brackets.append(c)
            elif c in ")]}" and open_brackets:
                open_brackets.pop()
        statement = STATEMENT.split(args[: m.start()])[-1]
        if open_brackets[-1:] == ["{"] and not re.match(r"\s*let\b", statement):
            return True
    return False


def writes(args):
    """The kinds of write visible in the arguments of one `debug_assert`."""
    kinds = []
    if MUT_ARG.search(re.sub(r"\blet\s+mut\b", "let", args)):
        kinds.append("`mut` argument")
    if assigns(args):
        kinds.append("assignment")
    if MUTATING.search(args):
        kinds.append("mutating method")
    return kinds


def scan(root):
    """`(strict sites, {package: [(path, line, kinds)]})` over `root/packages`."""
    strict, other = [], {}
    for path in sorted((root / "packages").glob("**/*_test.pion")):
        name = path.relative_to(root).as_posix()
        pkg = name.split("/")[1]
        for line, args in asserts(path.read_text(encoding="utf-8")):
            if pkg in STRICT:
                strict.append((name, line))
            elif writes(args):
                other.setdefault(pkg, []).append((name, line, writes(args)))
    return strict, other


def read_baseline(text):
    rows = [line.split() for line in text.splitlines() if line.strip() and not line.startswith("#")]
    return {pkg: int(count) for pkg, count in rows}


def verdict(strict, other, base):
    fails = [
        '%s:%d: `debug_assert` is erased under --release; write `if !(cond) { panic("msg") }`' % site for site in strict
    ]
    for pkg in sorted(set(other) | set(base)):
        sites, allowed = other.get(pkg, []), base.get(pkg, 0)
        if len(sites) > allowed:
            fails.append("%s: %d `debug_assert` with a write, baseline %d; move the write out:" % (pkg, len(sites), allowed))
            fails.extend("  %s:%d: %s" % (name, line, ", ".join(kinds)) for name, line, kinds in sites)
        elif len(sites) < allowed:
            fails.append("%s: %d left, baseline %d; lower it in %s" % (pkg, len(sites), allowed, BASELINE.name))
    return fails


def growth(now, before):
    """Baseline entries above the base commit's; `before` is None if it has no such file."""
    if before is None:
        return []
    return [
        "%s: baseline raised from %d to %d; move the write out of `debug_assert` instead" % (pkg, before.get(pkg, 0), count)
        for pkg, count in sorted(now.items())
        if count > before.get(pkg, 0)
    ]


def baseline_at(root, commit):
    """The baseline in `commit`, or None if that commit predates the file. Raises ValueError if unreadable."""

    def git(*args):
        done = subprocess.run(
            ["git", "-C", str(root)] + list(args), stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True
        )
        if done.returncode:
            raise ValueError("cannot read the baseline at %s: %s" % (commit, done.stderr.strip()))
        return done.stdout

    name = "scripts/" + BASELINE.name
    sha = git("rev-parse", "--verify", "--end-of-options", commit + "^{commit}").strip()
    if not git("ls-tree", sha, "--", name).strip():
        return None
    return read_baseline(git("show", sha + ":" + name))


def self_test():
    import tempfile

    # Fixtures that broke `--release`: one shape each from quic, tls13, iroh_relay and iroh_endpoint.
    broken = [
        'debug_assert(c.conn.keys[2].install(CipherSuite::Aes128GcmSha256, Bytes::new(32), true), "keys")',
        'debug_assert(take(r.vec8()).length() == 0, "empty session id")',
        'Ok(v) => debug_assert(srv.accept_finished(sent_bytes(o)), "Finished")',
        'debug_assert(\n  net.server.accept(net.now, conn, None) == Ok(()),\n  "accept",\n)',
        'for x in xs { debug_assert(s.eps[0].write_stream(h, id, x, true) == Ok(1), "request") }',
        "debug_assert(a == b, \"a pure one\")",
    ]
    clean = [
        'if !(c.install(k)) { panic("keys") }',
        '// debug_assert(q.push(1), "comment")',
        'let s = "debug_assert(q.push(1))"',
        'let s =\n  #|debug_assert(q.push(1))\n',
        'my_debug_assert(q.push(1))',
    ]
    for code in broken:
        assert len(asserts(code)) == 1, code
    for code in clean:
        assert asserts(code) == [], code
    assert asserts('let q = \'"\'\n\nlet p = \'\\\'\'\ndebug_assert(a, "x")')[0][0] == 4

    def kinds(code):
        found = asserts(code)
        assert len(found) == 1, code
        return writes(found[0][1])

    assert kinds('debug_assert(read(mut cur) == 1, "m")') == ["`mut` argument"]
    assert kinds('debug_assert({ n = n + 1; n } > 0, "m")') == ["assignment"]
    assert kinds('debug_assert({ n += 1; n } > 0, "m")') == ["assignment"]
    for code in (
        'debug_assert({ xs[i + 1] = 0; true }, "m")',
        'debug_assert({ a.b[f(i, 2)].c = 0; true }, "m")',
        'debug_assert(f({\n  n = 1\n  n\n}), "m")',
        'debug_assert(match r { Ok(v) => n = v; Err(_) => () } == (), "m")',
        'debug_assert({ let mut n = 0; n = 1; n } == 1, "m")',
        'debug_assert({ n <<= 1; n } > 0, "m")',
    ):
        assert kinds(code) == ["assignment"], code
    for call in ("fetch_add(1)", "fetch_sub(1)", "fetch_and(1)", "fetch_or(1)", "fetch_xor(1)", "store(1)", "swap(1)",
                 "compare_exchange(0, 1)"):
        assert kinds('debug_assert(a.%s == 0, "m")' % call) == ["mutating method"], call
    assert kinds('debug_assert({ let mut n = 0; read(mut n) } == 1, "m")') == ["`mut` argument"]
    assert kinds('debug_assert(xs.pop() == Some(1), "m")') == ["mutating method"]
    assert kinds('debug_assert(ok, "left: \\{xs.pop()}")') == ["mutating method"]
    for code in (
        'debug_assert(a == b && c != d && e <= f && g >= h, "x = 1, mut y, .pop()")',
        'debug_assert(find("fox", limit=2) == { let n = 2; n }, "named argument and binding")',
        'debug_assert({ let mut n = 0; n } == 0, "local declaration")',
        'debug_assert(f(\n  a,\n  limit=2,\n) == 1, "named argument on its own line")',
        'debug_assert({ f(limit=2) } == 1, "named argument in a block")',
        'debug_assert(each(fn(mut x : Int) { x }), "closure parameter")',
        'debug_assert(a.load() == 0 && s.stored() && s.restore() == 1, "atomic read")',
        'debug_assert(a.compare_precedence(b) == 0, "comparison")',
        'debug_assert(match r { Ok(v) => v == 1; Err(_) => false }, "m")',
        'debug_assert(xs.length() == 1 && mutable && m.settings(), "m")',
    ):
        assert kinds(code) == [], code

    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        for pkg in STRICT + ("other",):
            (root / "packages" / pkg / "src").mkdir(parents=True)
            (root / "packages" / pkg / "src" / "lib.pion").write_text('debug_assert(xs.pop(), "src is not a test")')
        assert verdict(*scan(root), {}) == []
        for pkg in STRICT:
            test = root / "packages" / pkg / "a_test.pion"
            for code in broken:
                test.write_text(code)
                assert len(verdict(*scan(root), {})) == 1, (pkg, code)
            test.write_text("\n".join(clean))
            assert verdict(*scan(root), {}) == [], pkg
        test = root / "packages" / "other" / "a_test.pion"
        test.write_text('debug_assert(a == b, "pure")\ndebug_assert(xs.pop() is None, "write")')
        assert len(verdict(*scan(root), {})) == 2
        assert verdict(*scan(root), {"other": 1}) == []
        assert len(verdict(*scan(root), {"other": 2})) == 1
        assert len(verdict(*scan(root), {"other": 1, "gone": 1})) == 1
    assert growth({"a": 2, "b": 1}, {"a": 2, "b": 3, "c": 1}) == []
    assert len(growth({"a": 3}, {"a": 2})) == 1, "raised"
    assert len(growth({"a": 2, "new": 1}, {"a": 2})) == 1, "new package"
    assert len(growth({"a": 1}, {})) == 1, "an empty baseline still counts"
    assert growth({"a": 1}, None) == [], "the commit that introduces the file"
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)

        def commit(message):
            identity = ["-c", "user.name=t", "-c", "user.email=t@example.com", "-c", "commit.gpgsign=false"]
            for args in (["add", "-A"], identity + ["commit", "-q", "--allow-empty", "-m", message]):
                subprocess.run(["git", "-C", tmp] + args, check=True)

        subprocess.run(["git", "init", "-q", tmp], check=True)
        commit("before the file")
        assert baseline_at(root, "HEAD") is None
        (root / "scripts").mkdir()
        (root / "scripts" / BASELINE.name).write_text("other 1\n")
        commit("introduce")
        (root / "scripts" / BASELINE.name).write_text("other 2\n")
        assert baseline_at(root, "HEAD") == {"other": 1}
        assert baseline_at(root, "HEAD^1") is None
        try:
            baseline_at(root, "no-such-commit")
        except ValueError:
            pass
        else:
            raise AssertionError("an unreadable base must not pass")
    assert read_baseline("# comment\n\nother 3\n") == {"other": 3}
    print("self-test ok")


def main():
    if "--self-test" in sys.argv:
        self_test()
        return 0
    strict, other = scan(ROOT)
    if "--report" in sys.argv:
        for sites in other.values():
            for name, line, kinds in sites:
                print("%s:%d: %s" % (name, line, ", ".join(kinds)))
    now = read_baseline(BASELINE.read_text(encoding="utf-8"))
    fails = verdict(strict, other, now)
    if "--base-ref" in sys.argv:
        base = sys.argv[sys.argv.index("--base-ref") + 1]
    else:
        base = os.environ.get("RELEASE_ASSERTS_BASE", "")
    if base:
        try:
            before = baseline_at(ROOT, base)
            fails += growth(now, before)
            print("baseline compared with %s%s" % (base, "" if before is not None else ", which has none yet"))
        except ValueError as e:
            fails.append(str(e))
    elif os.environ.get("GITHUB_ACTIONS"):
        fails.append("no base commit to compare the baseline with; set RELEASE_ASSERTS_BASE")
    print(
        "debug_assert in %s tests: %d; with a visible write elsewhere: %d in %d packages"
        % ("/".join(STRICT), len(strict), sum(map(len, other.values())), len(other))
    )
    for line in fails:
        print("FAIL " + line if not line.startswith(" ") else line)
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
