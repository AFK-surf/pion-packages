"""Decide per-step path gates for `data-and-ctgrind` and `interop-and-vectors`.

Runs on `pull_request` and `merge_group` using `git diff --no-renames --name-only -z HEAD^1 HEAD`
and derives package transitive path-dependency closures straight from `pion.toml`.

Fail-open by design: on `push: main`, `workflow_dispatch`, missing `HEAD^1`, git errors,
manifest parse errors, or edits to global workflow/workspace files, every gate resolves to
`true` and exits 0 so checks are never silently skipped.
"""

from __future__ import annotations

import argparse
import os
import pathlib
import posixpath
import subprocess
import sys
import tomllib
from typing import Callable

GATED_EVENTS = ("pull_request", "merge_group")

GLOBAL_TRIGGERS: tuple[str, ...] = (
    ".github/workflows/ci.yml",
    "scripts/ci_path_gate.py",
    "pion.toml",
    "pion.lock",
)

WASM32_PACKAGES: tuple[tuple[str, str], ...] = (
    ("sqlite_storage", "packages/sqlite_storage"),
    ("sqlite", "packages/sqlite"),
    ("hpke", "packages/hpke"),
)


class GateError(Exception):
    """Fail-open error carrying a short diagnostic reason."""


def _normalize_repo_path(path: str) -> str:
    return posixpath.normpath(path.replace("\\", "/")).lstrip("./")


def _matches_any(changed_files: list[str], prefixes: set[str]) -> bool:
    for raw in changed_files:
        path = _normalize_repo_path(raw)
        for prefix in prefixes:
            norm = _normalize_repo_path(prefix).rstrip("/")
            if path == norm or path.startswith(norm + "/"):
                return True
    return False


def package_closure(repo_root: pathlib.Path, pkg_dir: str) -> set[str]:
    """Return `pkg_dir` plus every transitive `{ path = ... }` dependency directory."""
    start = _normalize_repo_path(pkg_dir).rstrip("/")
    visited: set[str] = set()
    stack = [start]
    while stack:
        cur = stack.pop()
        if cur in visited:
            continue
        manifest = repo_root / cur / "pion.toml"
        if not manifest.is_file():
            raise GateError(f"missing manifest `{cur}/pion.toml`")
        try:
            data = tomllib.loads(manifest.read_text(encoding="utf-8"))
        except (OSError, tomllib.TOMLDecodeError) as exc:
            raise GateError(f"failed to parse `{cur}/pion.toml`: {exc}") from exc
        visited.add(cur)
        for section in ("dependencies", "dev-dependencies"):
            deps = data.get(section)
            if deps is None:
                continue
            if not isinstance(deps, dict):
                raise GateError(f"invalid `{section}` table in `{cur}/pion.toml`")
            for dep_name, spec in deps.items():
                if not isinstance(spec, dict):
                    raise GateError(f"invalid dep `{dep_name}` in `{cur}/pion.toml`")
                rel = spec.get("path")
                if rel is None:
                    continue
                if not isinstance(rel, str) or not rel:
                    raise GateError(f"invalid path dep `{dep_name}` in `{cur}/pion.toml`")
                target = _normalize_repo_path(posixpath.join(cur, rel)).rstrip("/")
                if target == ".." or target.startswith("../") or posixpath.isabs(target):
                    raise GateError(f"path dep `{dep_name}` escapes repo root from `{cur}`: `{rel}`")
                if target not in visited:
                    stack.append(target)
    return visited


def _union_closures(repo_root: pathlib.Path, pkg_dirs: tuple[str, ...], extra_paths: tuple[str, ...] = ()) -> set[str]:
    out = set(extra_paths)
    for pkg_dir in pkg_dirs:
        out.update(package_closure(repo_root, pkg_dir))
    return out


def _git_changed_files(repo_root: pathlib.Path) -> list[str]:
    rev = subprocess.run(
        ["git", "-C", str(repo_root), "rev-parse", "--verify", "HEAD^1"],
        capture_output=True,
        text=True,
    )
    if rev.returncode != 0:
        raise GateError(f"HEAD^1 unavailable (rc={rev.returncode})")
    diff = subprocess.run(
        ["git", "-C", str(repo_root), "diff", "--no-renames", "--name-only", "-z", "HEAD^1", "HEAD"],
        capture_output=True,
    )
    if diff.returncode != 0:
        stderr = diff.stderr.decode("utf-8", errors="replace").strip()
        raise GateError(f"git diff failed (rc={diff.returncode}): {stderr[:120]}")
    raw = diff.stdout.decode("utf-8", errors="surrogateescape")
    return [entry for entry in raw.split("\0") if entry]


def _all_open(mode: str, reason: str) -> tuple[dict[str, str], dict[str, str]]:
    if mode == "data":
        keys = ("ctgrind", "unicode", "tzdb", "pinyin")
        return {k: "true" for k in keys}, {k: reason for k in keys}
    if mode == "interop":
        outputs = {
            "crypto_slow": "true",
            "x509_limbo": "true",
            "quic_tls_interop": "true",
            "sqlite_interop": "true",
            "wasm32_sqlite_storage": "true",
            "wasm32_sqlite": "true",
            "wasm32_hpke": "true",
            "wasm32_any": "true",
            "wasm32_paths": " ".join(path for _, path in WASM32_PACKAGES),
            "wasm32_names": ",".join(name for name, _ in WASM32_PACKAGES),
            "need_pion": "true",
        }
        reasons = {
            k: reason
            for k in (
                "crypto_slow",
                "x509_limbo",
                "quic_tls_interop",
                "sqlite_interop",
                "wasm32_sqlite_storage",
                "wasm32_sqlite",
                "wasm32_hpke",
            )
        }
        return outputs, reasons
    raise ValueError(f"unknown mode: {mode}")


def _build_gate_specs(mode: str, repo_root: pathlib.Path) -> dict[str, set[str]]:
    if mode == "data":
        return {
            "ctgrind": {"packages/crypto_accel"},
            "unicode": {"scripts/unicode_ucd.py", "packages/unicode_norm", "packages/unicode_props"},
            "tzdb": {"packages/tzdb"},
            "pinyin": {"packages/pinyin"},
        }
    if mode == "interop":
        specs: dict[str, set[str]] = {
            "crypto_slow": _union_closures(repo_root, ("packages/crypto/slow",)),
            "x509_limbo": _union_closures(repo_root, ("packages/tls13/limbo",)),
            "quic_tls_interop": _union_closures(
                repo_root,
                (
                    "packages/quic/interop/pion",
                    "packages/tls13/interop/pion",
                    "packages/quic/interop/pq/driver",
                ),
                extra_paths=("packages/quic/interop", "packages/tls13/interop"),
            ),
            "sqlite_interop": _union_closures(
                repo_root,
                (
                    "packages/sqlite/interop",
                    "packages/sqlite/interop/adversarial_driver",
                ),
                extra_paths=("packages/sqlite/interop", "scripts/ci_test_tmp.sh"),
            ),
        }
        for name, path in WASM32_PACKAGES:
            specs[f"wasm32_{name}"] = package_closure(repo_root, path)
        return specs
    raise ValueError(f"unknown mode: {mode}")


def evaluate_gates(
    mode: str,
    env: dict[str, str],
    repo_root: pathlib.Path,
    get_changed_files: Callable[[pathlib.Path], list[str]] = _git_changed_files,
) -> tuple[dict[str, str], dict[str, str]]:
    """Compute GitHub Actions outputs and per-gate reasons; always fail-open."""
    event = env.get("GITHUB_EVENT_NAME", "")
    if event not in GATED_EVENTS:
        return _all_open(mode, f"event={event!r} runs all checks")

    try:
        changed = get_changed_files(repo_root)
    except (GateError, OSError, ValueError) as exc:
        return _all_open(mode, f"fail-open: {exc}")

    if _matches_any(changed, set(GLOBAL_TRIGGERS)):
        return _all_open(mode, "global workflow/workspace file changed")

    try:
        specs = _build_gate_specs(mode, repo_root)
    except (GateError, OSError, ValueError) as exc:
        return _all_open(mode, f"fail-open: {exc}")

    outputs: dict[str, str] = {}
    reasons: dict[str, str] = {}
    for gate, prefixes in specs.items():
        matched = _matches_any(changed, prefixes)
        outputs[gate] = "true" if matched else "false"
        reasons[gate] = "matched changed paths" if matched else "no matching paths changed"

    if mode == "interop":
        selected = [(name, path) for name, path in WASM32_PACKAGES if outputs[f"wasm32_{name}"] == "true"]
        outputs["wasm32_any"] = "true" if selected else "false"
        outputs["wasm32_paths"] = " ".join(path for _, path in selected)
        outputs["wasm32_names"] = ",".join(name for name, _ in selected)
        need_pion = any(
            outputs[k] == "true"
            for k in ("crypto_slow", "x509_limbo", "quic_tls_interop", "sqlite_interop", "wasm32_any")
        )
        outputs["need_pion"] = "true" if need_pion else "false"

    return outputs, reasons


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Path-based CI step gate (fail-open).")
    parser.add_argument("--mode", choices=("data", "interop"), required=True)
    parser.add_argument("--repo-root", default=".")
    args = parser.parse_args(argv)

    env = dict(os.environ)
    outputs, reasons = evaluate_gates(args.mode, env, pathlib.Path(args.repo_root).resolve())

    out_path = env.get("GITHUB_OUTPUT", "")
    if out_path:
        with open(out_path, "a", encoding="utf-8") as fh:
            for key, val in outputs.items():
                fh.write(f"{key}={val}\n")

    for key, reason in reasons.items():
        state = "run" if outputs[key] == "true" else "skip"
        print(f"ci-path-gate[{args.mode}] {key}: {state} ({reason})")
    if args.mode == "interop":
        print(
            f"ci-path-gate[interop] summary: need_pion={outputs['need_pion']} "
            f"wasm32_names={outputs['wasm32_names'] or '<none>'}"
        )
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
