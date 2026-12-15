#!/usr/bin/env python3
"""Registry consistency of path dependencies (zero dependencies, Python 3.8+).

A downstream project resolves every package of this repository to the version `index/<name>.toml`
names, and the package graph keeps one copy per package name. So for every package Q in the index
and every path dependency P of Q (as `packages/Q/pion.toml` reads at Q's released tag), the version
of P that Q was released against (`packages/P/pion.toml` at that same commit) must be compatible
with the version of P the index serves now: same major version from 1.0 on, same minor version
before 1.0 (Cargo's rule). Otherwise Q's release does not build against today's P, and Q must be
released again.

Known inconsistencies of packages other teams release are listed in
`scripts/index_compat_baseline.txt` (`<Q> <Q version> <P> <P version Q was released against>` per
line): they are reported but do not fail. The list may only shrink: an inconsistency not listed
fails, and so does a listed one that no longer exists (remove its line).

Families: packages that share large dependencies (the Unicode width and segmentation tables) must
also be released on one commit. A package takes its path dependencies from its own release commit,
so two packages released on different commits bring two copies of a shared dependency into a
downstream build (both linked) unless the downstream pins it at its root. Every member of a family
that depends on another member must have its tag on the same commit (or all be released by the
change being checked); members nothing else in the family is needed for (leaves such as
`unicode_width`) are exempt: their own tag is not what the others build with.

A package whose tag does not exist yet (released by the change being checked) is read from the
working tree.

    python3 scripts/check_index_compat.py              # check
    python3 scripts/check_index_compat.py --self-test  # regression tests of the rules
"""
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASELINE = os.path.join(ROOT, "scripts", "index_compat_baseline.txt")


FAMILIES = [
    ["unicode_width", "unicode_segment", "ansi", "vt100", "prompt", "table", "progress", "cellbuf", "cli",
     "cli_lex"],
    # Folio: the PDF stack shares folio_syntax / folio_font. The image decoders it uses (ccitt, jbig2,
    # jpeg, jpeg2000) are not members: nothing else in the family is needed for them, so they release
    # on their own.
    ["folio_syntax", "folio_font", "folio_interpret", "folio_text", "folio_render", "folio_cmaps",
     "folio_std14", "folio"],
]


def family_problems(commit_of, deps_of=None):
    """Families whose members that depend on another member are not all released on one commit
    (`commit_of[name]`: a commit, or "NEW" for a tag this change creates; `deps_of[name]`: its path
    dependencies)."""
    out = []
    for fam in FAMILIES:
        members = [p for p in fam if p in commit_of and (deps_of is None or set(deps_of.get(p, [])) & set(fam))]
        commits = sorted(set(commit_of[p] for p in members))
        if len(commits) > 1:
            out.append("family %s is released on %d commits (%s): release them together"
                       % ("/".join(fam), len(commits), ", ".join(
                           "%s: %s" % (c, " ".join(p for p in members if commit_of.get(p) == c)) for c in commits)))
    return out


def read_baseline():
    if not os.path.exists(BASELINE):
        return set()
    out = set()
    for line in open(BASELINE):
        line = line.strip()
        if line and not line.startswith("#"):
            out.add(" ".join(line.split()))
    return out


def classify_edges(edges, baseline):
    """Split inconsistent edges `(key, message)` into known ones (in the baseline) and new failures;
    baseline lines whose edge no longer exists fail too."""
    keys = set(k for k, _ in edges)
    notes = [m for k, m in edges if k in baseline]
    fails = [m for k, m in edges if k not in baseline]
    stale = ["%s is listed in scripts/index_compat_baseline.txt but is no longer inconsistent: "
             "remove the line" % k for k in sorted(baseline - keys)]
    return notes, fails, stale


def toml_value(text, key):
    m = re.search(r'^%s\s*=\s*"([^"]*)"' % re.escape(key), text, re.M)
    return m.group(1) if m else None


def path_deps(text):
    """Path dependencies of a package manifest ([dependencies] only, not dev-dependencies)."""
    out = []
    section = None
    for line in text.splitlines():
        s = line.strip()
        if s.startswith("["):
            section = s
            continue
        if section == "[dependencies]":
            m = re.match(r'^([A-Za-z0-9_]+)\s*=\s*\{[^}]*path\s*=\s*"\.\./([A-Za-z0-9_]+)"', s)
            if m:
                out.append(m.group(2))
    return out


def parse_version(v):
    parts = v.split("-")[0].split("+")[0].split(".")
    return tuple(int(x) for x in (parts + ["0", "0"])[:3])


def compatible(released_against, served):
    """Cargo-style compatibility: same major (>= 1), same minor (0.x), same patch (0.0.x)."""
    a, b = parse_version(released_against), parse_version(served)
    if a[0] != b[0]:
        return False
    if a[0] > 0:
        return True
    if a[1] != b[1]:
        return False
    if a[1] > 0:
        return True
    return a[2] == b[2]


class Git:
    """`git cat-file --batch` over one process (a `git show` per file is too slow for CI)."""

    def __init__(self):
        self.p = subprocess.Popen(["git", "-C", ROOT, "cat-file", "--batch"], stdin=subprocess.PIPE,
                                  stdout=subprocess.PIPE)

    def show(self, rev, path):
        if rev == "HEAD":
            # Not released yet: the working tree is what the release will hold.
            full = os.path.join(ROOT, path)
            return open(full).read() if os.path.exists(full) else None
        self.p.stdin.write(("%s:%s\n" % (rev, path)).encode())
        self.p.stdin.flush()
        header = self.p.stdout.readline().decode().split()
        if len(header) < 3 or header[1] != "blob":
            return None
        data = self.p.stdout.read(int(header[2]))
        self.p.stdout.read(1)
        return data.decode()


def main():
    tags = set(subprocess.run(["git", "-C", ROOT, "tag", "--list"], stdout=subprocess.PIPE).stdout.decode().split())
    if not tags:
        # A shallow checkout without tags would read every package from the working tree and pass.
        print("FAIL no git tags: fetch them first (git fetch --tags --depth=1 origin)")
        sys.exit(1)
    index = {}
    for f in sorted(os.listdir(os.path.join(ROOT, "index"))):
        if f.endswith(".toml"):
            text = open(os.path.join(ROOT, "index", f)).read()
            index[toml_value(text, "name")] = (toml_value(text, "version"), toml_value(text, "tag"))
    git = Git()
    fails = []
    missing = []
    edges = []
    deps_of = {}
    for q, (qv, qtag) in sorted(index.items()):
        rev = qtag if qtag in tags else "HEAD"
        if rev == "HEAD" and qtag:
            missing.append(qtag)
        manifest = git.show(rev, "packages/%s/pion.toml" % q)
        if manifest is None:
            continue
        deps_of[q] = path_deps(manifest)
        for p in path_deps(manifest):
            if p not in index:
                continue
            dep = git.show(rev, "packages/%s/pion.toml" % p)
            against = toml_value(dep, "version") if dep else None
            served = index[p][0]
            if against and not compatible(against, served):
                edges.append(("%s %s %s %s" % (q, qv, p, against),
                              "%s %s (%s) was released against %s %s; the index serves %s %s: "
                              "%s moved to an incompatible version, so %s must be released again"
                              % (q, qv, rev, p, against, p, served, p, q)))
    commit_of = {}
    for q, (_, qtag) in index.items():
        if qtag in tags:
            r = subprocess.run(["git", "-C", ROOT, "rev-list", "-n1", qtag], stdout=subprocess.PIPE)
            commit_of[q] = r.stdout.decode().strip()[:10]
        else:
            commit_of[q] = "NEW"
    baseline = read_baseline()
    notes, new_fails, stale = classify_edges(edges, baseline)
    fails += new_fails + stale
    fails += family_problems({p: commit_of[p] for fam in FAMILIES for p in fam if p in commit_of}, deps_of)
    for n in notes:
        print("known (baseline) " + n)
    for f in fails:
        print("FAIL " + f)
    print("index packages: %d, read from the working tree (tag not created yet): %s, known (baseline): %d, "
          "failures: %d" % (len(index), ", ".join(missing) or "none", len(notes), len(fails)))
    sys.exit(1 if fails else 0)


def self_test():
    assert compatible("0.1.0", "0.1.5") and not compatible("0.1.0", "0.2.0")
    assert compatible("1.2.0", "1.9.3") and not compatible("1.2.0", "2.0.0")
    assert compatible("0.0.3", "0.0.3") and not compatible("0.0.3", "0.0.4")
    assert not compatible("0.2.0", "0.1.9")
    m = '[package]\nname = "q"\n\n[dependencies]\nansi = { path = "../ansi" }\nx = { path = "../xx", version = "1" }\n\n[dev-dependencies]\nvt100 = { path = "../vt100" }\n'
    assert path_deps(m) == ["ansi", "xx"], path_deps(m)
    m_std = '[package]\nname = "q"\n\n[dependencies]\njson = { std = true }\nsemver = { path = "../semver" }\n'
    assert path_deps(m_std) == ["semver"], path_deps(m_std)
    assert toml_value('name = "a"\nversion = "0.3.1"\n', "version") == "0.3.1"
    assert family_problems({p: "NEW" for p in FAMILIES[0]}) == []
    mixed = {p: "NEW" for p in FAMILIES[0]}
    mixed["ansi"] = "abc123"
    assert len(family_problems(mixed)) == 1
    deps = {"ansi": ["unicode_width"], "table": ["ansi"], "unicode_width": []}
    leaf_old = {"ansi": "NEW", "table": "NEW", "unicode_width": "abc123"}
    assert family_problems(leaf_old, deps) == [], "a leaf on an older commit is fine"
    assert len(family_problems({"ansi": "abc", "table": "NEW", "unicode_width": "abc"}, deps)) == 1
    folio = FAMILIES[1]
    folio_deps = {"folio_syntax": ["flate", "crypto"], "folio_font": ["folio_syntax", "opentype"],
                  "folio_interpret": ["folio_syntax", "folio_font"],
                  "folio_text": ["folio_syntax", "folio_interpret", "folio_font"],
                  "folio_cmaps": ["base64", "brotli", "folio_font"], "folio_std14": ["base64", "folio_font"],
                  "folio_render": ["folio_syntax", "folio_interpret", "folio_font", "folio_cmaps",
                                   "folio_std14", "jpeg", "jpeg2000", "ccitt", "jbig2"],
                  "folio": ["folio_syntax", "folio_text", "folio_render"],
                  "ccitt": [], "jbig2": ["ccitt"], "jpeg2000": []}
    together = {p: "317c967b6b" for p in folio}
    assert family_problems(together, folio_deps) == [], "folio released on one commit"
    split = dict(together)
    split["folio_text"] = "NEW"
    probs = family_problems(split, folio_deps)
    assert len(probs) == 1 and "folio_syntax/" in probs[0] and "folio_text" in probs[0], probs
    split = dict(together)
    split["folio_render"] = "abc123"
    assert len(family_problems(split, folio_deps)) == 1, "folio_render on its own commit fails"
    syntax_old = dict(together)
    syntax_old["folio_syntax"] = "abc123"
    assert family_problems(syntax_old, folio_deps) == [], "folio_syntax (a family leaf) may be older"
    leaves = dict(together)
    leaves.update({"ccitt": "NEW", "jbig2": "NEW", "jpeg2000": "abc123"})
    assert family_problems(leaves, folio_deps) == [], "ccitt / jbig2 / jpeg2000 release on their own"
    assert not set(["ccitt", "jbig2", "jpeg", "jpeg2000"]) & set(p for fam in FAMILIES for p in fam)
    e = [("q 0.1.0 p 0.1.0", "m1"), ("r 0.2.0 p 0.1.0", "m2")]
    notes, fails, stale = classify_edges(e, {"q 0.1.0 p 0.1.0"})
    assert notes == ["m1"] and fails == ["m2"] and stale == [], "known edge noted, new edge fails"
    notes, fails, stale = classify_edges([], {"q 0.1.0 p 0.1.0"})
    assert notes == [] and fails == [] and len(stale) == 1, "a fixed edge left in the baseline fails"
    print("self-test ok")


if __name__ == "__main__":
    if "--self-test" in sys.argv:
        self_test()
    else:
        main()
