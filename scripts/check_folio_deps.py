#!/usr/bin/env python3
"""Dependency direction of the Folio packages (zero dependencies, Python 3.11+).

Scope: `packages/folio*` and the generic leaf packages they build on (`jpeg`,
`jpeg2000`, `ccitt`, `jbig2`, `sparse_strip`). The check reads every
`pion.toml` below those packages, including `red/` and `wasm_smoke/`, and the
manifest of every package they reach, and fails when:

  * a dependency is not a plain `path` dependency that resolves to a package
    inside this repository's `packages/` (no git, registry or version source;
    nothing from `AFK-surf/invar` or any other repository);
  * a scoped package declares a dependency outside its allow-list (`ALLOWED`:
    the arrows of the Folio design);
  * the dependency closure of a package contains a package it must stay free
    of (`CLOSURE_FORBIDDEN`), e.g. an image codec below `folio_text`;
  * a `packages/folio*` directory is missing from `ALLOWED`.

    python3 scripts/check_folio_deps.py [--root <repo>]
"""
import os
import sys
import tomllib

LEAVES = ("jpeg", "jpeg2000", "ccitt", "jbig2", "sparse_strip")

# Direct dependencies a package may declare ([dependencies] and [dev-dependencies]).
ALLOWED = {
    "jpeg": set(),
    "jpeg2000": set(),
    "ccitt": set(),
    "sparse_strip": set(),
    "jbig2": {"ccitt"},
    "folio_syntax": {"flate", "crypto"},
    "folio_font": {"folio_syntax", "opentype"},
    # Data packages: what is not in the PDF (predefined CMaps, standard font programs), injected through `folio_font::FontOptions`.
    "folio_cmaps": {"folio_font", "base64", "brotli"},
    "folio_std14": {"folio_font", "base64"},
    "folio_interpret": {"folio_syntax", "folio_font"},
    "folio_text": {"folio_syntax", "folio_interpret", "folio_font"},
    "folio_render": {"folio_syntax", "folio_interpret", "folio_font", "folio_cmaps", "folio_std14", "sparse_strip", "jpeg", "jpeg2000", "ccitt", "jbig2", "icc"},
    "folio": {"folio_syntax", "folio_text", "folio_render"},
}

# Packages that must not appear anywhere in a package's [dependencies] closure.
IMAGE_STACK = {"jpeg", "jpeg2000", "ccitt", "jbig2", "sparse_strip", "icc", "folio_render"}
CLOSURE_FORBIDDEN = {
    "folio_syntax": IMAGE_STACK | {"opentype", "folio_font", "folio_interpret", "folio_text", "folio"},
    "folio_font": IMAGE_STACK | {"folio_interpret", "folio_text", "folio", "folio_cmaps", "folio_std14", "brotli"},
    "folio_std14": IMAGE_STACK | {"folio_interpret", "folio_text", "folio"},
    "folio_cmaps": IMAGE_STACK | {"folio_interpret", "folio_text", "folio"},
    "folio_interpret": IMAGE_STACK | {"folio_text", "folio"},
    "folio_text": IMAGE_STACK | {"folio", "folio_cmaps", "folio_std14", "brotli"},
    "folio_render": {"folio_text", "folio"},
}

SECTIONS = ("dependencies", "dev-dependencies")
SOURCE_KEYS = ("git", "rev", "tag", "branch", "registry", "version", "url")
SKIP_DIRS = {".git"}


def load(path):
    with open(path, "rb") as handle:
        return tomllib.load(handle)


def scoped_packages(packages_dir):
    names = [n for n in sorted(os.listdir(packages_dir)) if n in LEAVES or n == "folio" or n.startswith("folio_")]
    return [n for n in names if os.path.isfile(os.path.join(packages_dir, n, "pion.toml"))]


def manifests_below(package_dir):
    found = []
    for base, dirs, files in os.walk(package_dir):
        dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS)
        if "pion.toml" in files:
            found.append(os.path.join(base, "pion.toml"))
    return found


def check_manifest(root, manifest, errors):
    """Checks the dependency sources of one manifest. Returns {section: {name: package directory name or None}}."""
    packages_dir = os.path.realpath(os.path.join(root, "packages"))
    rel = os.path.relpath(manifest, root)
    resolved = {}
    data = load(manifest)
    for section in SECTIONS:
        resolved[section] = {}
        for name, spec in data.get(section, {}).items():
            where = "%s: [%s] %s" % (rel, section, name)
            text = "%s %r" % (name, spec)
            if "invar" in text.lower():
                errors.append("%s: depends on invar; Folio packages must not" % where)
                continue
            if not isinstance(spec, dict) or "path" not in spec or any(k in spec for k in SOURCE_KEYS):
                errors.append("%s: must be a plain path dependency inside this repository, found %r" % (where, spec))
                continue
            target = os.path.realpath(os.path.join(os.path.dirname(manifest), spec["path"]))
            if os.path.commonpath([target, packages_dir]) != packages_dir or target == packages_dir:
                errors.append("%s: path %r leaves this repository's packages/" % (where, spec["path"]))
                continue
            if not os.path.isfile(os.path.join(target, "pion.toml")):
                errors.append("%s: path %r has no pion.toml" % (where, spec["path"]))
                continue
            inside = os.path.relpath(target, packages_dir).split(os.sep)
            resolved[section][name] = inside[0] if len(inside) == 1 else None
    return resolved


def check(root):
    errors = []
    packages_dir = os.path.join(root, "packages")
    scope = scoped_packages(packages_dir)
    direct = {}

    def production_deps(name):
        if name not in direct:
            manifest = os.path.join(packages_dir, name, "pion.toml")
            direct[name] = set()
            if os.path.isfile(manifest):
                found = check_manifest(root, manifest, errors)["dependencies"]
                direct[name] = {dep for dep in found.values() if dep}
        return direct[name]

    def closure(name):
        seen, stack = set(), [name]
        while stack:
            for dep in production_deps(stack.pop()):
                if dep not in seen:
                    seen.add(dep)
                    stack.append(dep)
        return seen

    for name in scope:
        if name not in ALLOWED:
            errors.append("packages/%s: add the package to ALLOWED in scripts/check_folio_deps.py" % name)
            continue
        package_dir = os.path.join(packages_dir, name)
        for manifest in manifests_below(package_dir):
            found = check_manifest(root, manifest, errors)
            if os.path.dirname(manifest) != package_dir:
                continue
            for section in SECTIONS:
                for dep_name, dep in sorted(found[section].items()):
                    if dep not in ALLOWED[name]:
                        errors.append(
                            "packages/%s/pion.toml: [%s] %s is not allowed; allowed: %s"
                            % (name, section, dep_name, ", ".join(sorted(ALLOWED[name])) or "none")
                        )
        reached = closure(name)
        for bad in sorted(reached & CLOSURE_FORBIDDEN.get(name, set())):
            errors.append("packages/%s: dependency closure contains %s" % (name, bad))
    for name in sorted(ALLOWED):
        if name not in scope:
            errors.append("packages/%s: listed in ALLOWED but the package does not exist" % name)
    # De-duplicate: a manifest reached twice reports its problems once.
    return scope, {n: sorted(closure(n)) for n in scope if n in ALLOWED}, sorted(set(errors))


def main(argv):
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if len(argv) == 3 and argv[1] == "--root":
        root = argv[2]
    elif len(argv) != 1:
        print(__doc__)
        return 2
    scope, closures, errors = check(root)
    for error in errors:
        print("FAIL %s" % error)
    for name in ("folio_syntax", "folio_text"):
        if name in closures:
            print("closure(%s) = %s" % (name, ", ".join(closures[name]) or "none"))
    print("folio deps: packages=%d errors=%d" % (len(scope), len(errors)))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
