"""Require published packages to name every dependency as a sibling `{ path = "../<name>" }`,
or as the Pion standard library package of that name, `{ std = true }`.

`pionc` pins a git dependency's same-repo deps to the downstream root's pin of the same name
only for a plain local path dep: not `workspace = true` (resolved against this repo's root at
the dependency's own tag), not `git` (fetched as its own source) and without `package = "..."`.
Any of those lets a downstream lock silently pull in a second, older copy of the package.
A `{ std = true }` dependency resolves to the compiler's own `std/<name>`, the one copy every
package in a graph shares.

`python3 scripts/check_path_deps.py --self-test` runs the checker's own regression cases.
"""

from pathlib import Path
import sys
import tempfile
import tomllib


ROOT = Path(__file__).resolve().parents[1]
DEP_TABLES = {"dependencies", "dev-dependencies"}
ALLOWED_KEYS = {"path", "version"}


def dep_tables(value, keys=()):
    """Yield (dotted table name, table) for every dependency table, top-level or nested."""
    if isinstance(value, dict):
        for key, child in value.items():
            if key in DEP_TABLES and isinstance(child, dict):
                yield ".".join((*keys, key)), child
            else:
                yield from dep_tables(child, (*keys, key))


def check_manifest(manifest, packages_dir):
    with manifest.open("rb") as f:
        data = tomllib.load(f)
    rel = manifest.relative_to(packages_dir.parent)
    for table, deps in dep_tables(data):
        for name, spec in deps.items():
            reasons = dep_problems(name, spec, packages_dir)
            if reasons:
                yield f"{rel}: {table}.{name}: " + "; ".join(reasons)


def dep_problems(name, spec, packages_dir):
    want = f'{{ path = "../{name}" }}'
    if not isinstance(spec, dict):
        return [f"must be {want}, not {spec!r}"]
    if "std" in spec:
        if spec == {"std": True}:
            return []
        return [f"a standard library dependency must be exactly {{ std = true }}, not {spec!r}"]
    reasons = []
    if spec.get("workspace") is True:
        reasons.append("uses `workspace = true`")
    if "git" in spec:
        reasons.append("uses `git`; same-repo deps must be a local path")
    if "package" in spec:
        reasons.append("has `package = ...`, which disables downstream root pins")
    path = spec.get("path")
    if path is None:
        reasons.append(f"must be {want}")
    elif path != f"../{name}":
        reasons.append(f"path is {path!r}, must be \"../{name}\"")
    elif not (packages_dir / name / "pion.toml").is_file():
        reasons.append(f"no package at packages/{name}")
    extra = sorted(set(spec) - ALLOWED_KEYS - {"workspace", "git", "package"})
    if extra and "git" not in spec:
        reasons.append(f"unexpected keys {extra}")
    return reasons


def check(root):
    packages_dir = root / "packages"
    manifests = sorted(packages_dir.glob("*/pion.toml"))
    errors = [e for m in manifests for e in check_manifest(m, packages_dir)]
    return manifests, errors


def self_test():
    cases = {
        "ok": ('[dependencies]\ncrypto = { path = "../crypto" }\n'
               '[dev-dependencies]\njson = { path = "../json", version = "0.1.1" }\n', None),
        "workspace": ("[dependencies]\ncrypto = { workspace = true }\n", "dependencies.crypto: uses `workspace = true`"),
        "target workspace": ("[target.wasm32.dependencies]\ncrypto = { workspace = true }\n",
                             "target.wasm32.dependencies.crypto: uses `workspace = true`"),
        "dev git": ('[dev-dependencies]\njson = { git = "../..", subdir = "packages/json" }\n', "uses `git`"),
        "git tag": ('[dependencies]\ncrypto = { git = "https://github.com/AFK-surf/pion-packages.git",'
                    ' tag = "crypto-v0.7.1", subdir = "packages/crypto" }\n', "uses `git`"),
        "package rename": ('[dependencies]\ncrypto = { path = "../crypto", package = "crypto" }\n', "has `package = ...`"),
        "registry version": ('[dependencies]\ncrypto = "0.7.1"\n', "must be { path"),
        "wrong path": ('[dependencies]\ncrypto = { path = "../json" }\n', "must be \"../crypto\""),
        "missing package": ('[dependencies]\nnope = { path = "../nope" }\n', "no package at packages/nope"),
        "std": ('[dependencies]\njson = { std = true }\nterm = { std = true }\n', None),
        "std false": ('[dependencies]\njson = { std = false }\n', "must be exactly { std = true }"),
        "std with path": ('[dependencies]\njson = { std = true, path = "../json" }\n', "must be exactly { std = true }"),
    }
    failed = 0
    for label, (deps, want) in cases.items():
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for pkg in ("crypto", "json"):
                (root / "packages" / pkg).mkdir(parents=True)
                (root / "packages" / pkg / "pion.toml").write_text(f'[package]\nname = "{pkg}"\n')
            (root / "packages" / "app").mkdir()
            (root / "packages" / "app" / "pion.toml").write_text('[package]\nname = "app"\n' + deps)
            _, errors = check(root)
            ok = errors == [] if want is None else len(errors) == 1 and want in errors[0]
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {label}: {errors or 'no errors'}")
    if failed:
        sys.exit(f"self-test: {failed} case(s) failed")
    print(f"self-test ok ({len(cases)} cases)")


def main():
    if sys.argv[1:] == ["--self-test"]:
        self_test()
        return
    manifests, errors = check(ROOT)
    if errors:
        sys.exit("\n".join(errors))
    print(f"path deps ok ({len(manifests)} packages)")


if __name__ == "__main__":
    main()
