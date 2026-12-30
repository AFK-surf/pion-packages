#!/usr/bin/env python3
"""Large `.pion` files under `packages/` must be registered (zero dependencies, Python 3.8+).

`scripts/check_fixture_budget.py` does not count `.pion` files: they are source. A data table or a
test corpus written as a `.pion` file would otherwise pass any size. Every tracked `.pion` file
above `LIMIT` bytes must be listed in `REGISTERED` with its kind and a size cap:

  * `data`:    a data table a package ships (fonts, CMaps, Unicode or encoding tables, ...). New
               entries name the generator whose `--check` reproduces the file (AGENTS.md §1.3:
               lookup micro-benchmark, `.rodata` / Wasm32 size probe and redistribution licence too).
  * `vectors`: upstream test vectors ported as a `*_test.pion` file (AGENTS.md §1.1).

A registered file may shrink; growing past its cap, or a listed file that no longer exists or is no
longer above `LIMIT`, fails: change the entry in the same reviewed commit.

    python3 scripts/check_data_packages.py              # check, exit 1 on a violation
    python3 scripts/check_data_packages.py --self-test  # regression tests of the rules
"""
import os
import subprocess
import sys

KIB = 1024
LIMIT = 256 * KIB

# path: (kind, cap in bytes, generator script or None). Caps are the sizes when the gate came in.
REGISTERED = {
    "packages/brotli/src/tables.pion": ("data", 1146177, "packages/brotli/scripts/gen_tables.py"),
    "packages/psl/src/psl_index.pion": ("data", 577644, "packages/psl/scripts/gen_psl_index.py"),
    "packages/encoding/src/tables.pion": ("data", 434342, None),
    "packages/folio_std14/src/data.pion": ("data", 355464, "scripts/gen_folio_data.py"),
    "packages/folio_cmaps/src/data.pion": ("data", 334670, "scripts/gen_folio_data.py"),
    "packages/mldsa87/acvp_test.pion": ("vectors", 928660, None),
    "packages/mldsa65/acvp_test.pion": ("vectors", 788258, None),
    "packages/strs/src/go_diff_test.pion": ("vectors", 777610, None),
    "packages/crypto/rsa_pss_wycheproof_test.pion": ("vectors", 569194, None),
    "packages/ansi/src/vectors_strip_test.pion": ("vectors", 432133, None),
    "packages/mlkem1024/acvp_test.pion": ("vectors", 330879, None),
    "packages/crypto/p384_wycheproof_test.pion": ("vectors", 327263, None),
    "packages/ansi/src/vectors_slice_test.pion": ("vectors", 321407, None),
    "packages/jbig2/upstream_suite_test.pion": ("vectors", 293460, None),
    "packages/crypto/rsa_pkcs1_wycheproof_test.pion": ("vectors", 285981, None),
}

KINDS = ("data", "vectors")

# Data tables registered before the generator rule; every other `data` entry must name its generator.
LEGACY_NO_GENERATOR = {
    "packages/encoding/src/tables.pion",
}


def problems(sizes, registered, exists, legacy=LEGACY_NO_GENERATOR):
    """Violations for tracked `.pion` files `sizes` (path -> bytes) against `registered`;
    `exists(path)` tells whether a generator script is present."""
    out = []
    for path, size in sorted(sizes.items()):
        entry = registered.get(path)
        if entry is None:
            if size > LIMIT:
                out.append("%s: %d bytes > %d and not registered: list it in scripts/check_data_packages.py "
                           "as a reviewed data table or vector file (corpora belong outside git)" % (path, size, LIMIT))
            continue
        kind, cap, generator = entry
        if kind not in KINDS:
            out.append("%s: unknown kind %r" % (path, kind))
        if kind == "vectors" and not path.endswith("_test.pion"):
            out.append("%s: a vector file must be a *_test.pion file" % path)
        if kind == "data" and generator is None and path not in legacy:
            out.append("%s: a data table must name the generator whose --check reproduces it" % path)
        if generator is not None and not exists(generator):
            out.append("%s: generator %s does not exist" % (path, generator))
        if size > cap:
            out.append("%s: %d bytes > registered cap %d: raise the cap in a reviewed change" % (path, size, cap))
        elif size <= LIMIT:
            out.append("%s: %d bytes is no longer above %d: remove its entry" % (path, size, LIMIT))
    for path in sorted(set(registered) - set(sizes)):
        out.append("%s is registered but not tracked: remove its entry" % path)
    return out


def is_pion(name):
    """A Pion source path, whatever the case of its suffix (as `check_fixture_budget.py` compares suffixes)."""
    return name.lower().endswith(".pion")


def tracked_sizes(root):
    listing = subprocess.run(["git", "-C", root, "ls-files", "-z", "--", "packages"],
                             check=True, stdout=subprocess.PIPE).stdout
    out = {}
    for name in listing.decode("utf-8", "surrogateescape").split("\0"):
        full = os.path.join(root, name)
        if is_pion(name) and os.path.isfile(full) and not os.path.islink(full):
            out[name] = os.path.getsize(full)
    return out


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    sizes = tracked_sizes(root)
    found = problems(sizes, REGISTERED, lambda p: os.path.isfile(os.path.join(root, p)))
    for p in found:
        print("data packages: " + p, file=sys.stderr)
    big = sum(1 for s in sizes.values() if s > LIMIT)
    print("data packages: %d .pion files, %d above %d bytes, %d registered, %d violation(s)"
          % (len(sizes), big, LIMIT, len(REGISTERED), len(found)))
    return 1 if found else 0


def self_test():
    reg = {"packages/a/src/data.pion": ("data", 300 * KIB, "packages/a/gen.py"),
           "packages/b/vec_test.pion": ("vectors", 400 * KIB, None)}
    yes = lambda p: True
    ok = {"packages/a/src/data.pion": 300 * KIB, "packages/b/vec_test.pion": 390 * KIB, "packages/c/x.pion": LIMIT}
    assert problems(ok, reg, yes) == [], problems(ok, reg, yes)
    big = dict(ok)
    big["packages/c/corpus.pion"] = LIMIT + 1
    p = problems(big, reg, yes)
    assert len(p) == 1 and "packages/c/corpus.pion" in p[0] and "not registered" in p[0], p
    grown = dict(ok)
    grown["packages/a/src/data.pion"] = 300 * KIB + 1
    assert len(problems(grown, reg, yes)) == 1, "growing past the cap fails"
    small = dict(ok)
    small["packages/b/vec_test.pion"] = 10
    assert len(problems(small, reg, yes)) == 1, "an entry no longer above the limit is stale"
    gone = dict(ok)
    del gone["packages/b/vec_test.pion"]
    assert len(problems(gone, reg, yes)) == 1, "an untracked entry is stale"
    assert len(problems(ok, reg, lambda p: False)) == 1, "a missing generator fails"
    bad = {"packages/b/vectors.pion": ("vectors", 400 * KIB, None)}
    assert len(problems({"packages/b/vectors.pion": 300 * KIB}, bad, yes)) == 1, "vectors live in *_test.pion"
    assert is_pion("packages/c/CORPUS.PION") and is_pion("a/b.Pion") and not is_pion("a/b.pion.txt")
    upper = dict(ok)
    upper["packages/c/CORPUS.PION"] = LIMIT + 1
    assert len(problems(upper, reg, yes)) == 1, "an upper-case .PION file is checked too"
    nogen = {"packages/d/src/data.pion": ("data", 300 * KIB, None)}
    p = problems({"packages/d/src/data.pion": 300 * KIB}, nogen, yes)
    assert len(p) == 1 and "generator" in p[0], p
    assert problems({"packages/d/src/data.pion": 300 * KIB}, nogen, yes, {"packages/d/src/data.pion"}) == []
    for path, (kind, cap, _) in REGISTERED.items():
        assert kind in KINDS and cap > LIMIT, path
    assert LEGACY_NO_GENERATOR <= set(REGISTERED), "legacy entries stay registered"
    print("self-test ok")


if __name__ == "__main__":
    if "--self-test" in sys.argv[1:]:
        self_test()
        sys.exit(0)
    sys.exit(main())
