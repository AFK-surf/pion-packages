"""Require published packages to name in-repo dependencies with `path`, never `workspace = true`.

`pionc` pins a git dependency's same-repo `{ path = "../x" }` deps to the downstream root's
pin of `x`, but resolves `{ workspace = true }` against this repo's root at the dependency's
own tag, so a downstream lock can silently pull in a second, older copy of `x`.
"""

from pathlib import Path
import sys
import tomllib


ROOT = Path(__file__).resolve().parents[1]


def workspace_deps(value, keys=()):
    if isinstance(value, dict):
        if value.get("workspace") is True and keys:
            yield ".".join(keys)
        for key, child in value.items():
            yield from workspace_deps(child, (*keys, key))


def main():
    bad = []
    for manifest in sorted(ROOT.glob("packages/*/pion.toml")):
        with manifest.open("rb") as f:
            for dep in workspace_deps(tomllib.load(f)):
                bad.append(f"{manifest.relative_to(ROOT)}: {dep} uses `workspace = true`; "
                           f'use {{ path = "../<pkg>" }}')
    if bad:
        sys.exit("\n".join(bad))
    print(f"path deps ok ({len(list(ROOT.glob('packages/*/pion.toml')))} packages)")


if __name__ == "__main__":
    main()
