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
import re
import subprocess
import sys
import tomllib
from typing import Callable

GATED_EVENTS = ("pull_request", "merge_group")

ROOT_MANIFEST_PATH = "pion.toml"

GLOBAL_TRIGGERS: tuple[str, ...] = (
    ".github/workflows/ci.yml",
    "scripts/ci_path_gate.py",
    "pion.lock",
)

_ROOT_MANIFEST_TOP_KEYS = frozenset({"workspace", "registry"})
_ROOT_MANIFEST_WORKSPACE_KEYS = frozenset({"members", "dependencies"})
_GLOB_CHARS = ("*", "?", "[")
_MANIFEST_PATH_RE = re.compile(r"^[A-Za-z0-9._/-]+$")
_CANON_HEADERS = frozenset({"[workspace]", "[workspace.dependencies]", "[registry]"})
_CANON_MEMBERS_START_RE = re.compile(r"^members\s*=\s*\[(.*)$")
_CANON_DEP_RE = re.compile(r'^([A-Za-z0-9_-]+)\s*=\s*\{\s*path\s*=\s*"([^"]+)"\s*\}$')
_CANON_REG_URL_RE = re.compile(r'^url\s*=\s*"([^"]*)"$')
_CANON_MEMBER_ELEM_RE = re.compile(r'^"([^"]+)"$')

WASM32_PACKAGES: tuple[tuple[str, str], ...] = (
    ("sqlite_storage", "packages/sqlite_storage"),
    ("sqlite", "packages/sqlite"),
    ("hpke", "packages/hpke"),
)


class GateError(Exception):
    """Fail-open error carrying a short diagnostic reason."""


def _normalize_repo_path(path: str) -> str:
    norm = posixpath.normpath(path.replace("\\", "/"))
    while norm.startswith("./"):
        norm = norm[2:]
    return "" if norm == "." else norm


def _validate_manifest_rel_path(raw: object) -> str | None:
    if not isinstance(raw, str) or not raw:
        return None
    if "\\" in raw or ":" in raw or any(ch in raw for ch in _GLOB_CHARS):
        return None
    if raw.startswith("/") or posixpath.isabs(raw):
        return None
    if not _MANIFEST_PATH_RE.match(raw):
        return None
    stripped = raw
    while stripped.startswith("./"):
        stripped = stripped[2:]
    if stripped.endswith("/"):
        stripped = stripped[:-1]
    if not stripped:
        return None
    parts = stripped.split("/")
    if any(p in ("", ".", "..") for p in parts):
        return None
    norm = "/".join(parts)
    if not _MANIFEST_PATH_RE.match(norm):
        return None
    return norm


def _strip_toml_comment_strict(line: str) -> str | None:
    """Strip `#` comments while rejecting single quotes, triple quotes, and backslashes."""
    in_str = False
    i = 0
    n = len(line)
    while i < n:
        ch = line[i]
        if ch == "\\" or ch == "'":
            return None
        if ch == '"':
            if line[i : i + 3] == '"""':
                return None
            in_str = not in_str
            i += 1
            continue
        if ch == "#" and not in_str:
            return line[:i]
        i += 1
    if in_str:
        return None
    return line


def _parse_canonical_root_manifest(text: str) -> tuple[set[str], dict[str, str], str | None] | None:
    """Parse the canonical root `pion.toml` subset matching `pionc`'s manifest parser.

    Returns `(members_set, deps_map, registry_url)` or `None` to trigger fail-open.
    """
    if not isinstance(text, str):
        return None
    current_section: str | None = None
    seen_sections: set[str] = set()
    members_seen = False
    in_members = False
    members_buf: list[str] = []
    members: set[str] = set()
    deps: dict[str, str] = {}
    registry_url: str | None = None
    registry_url_seen = False

    def _finish_members(array_body: str) -> bool:
        nonlocal members_seen
        raw_items = [item.strip() for item in array_body.split(",")]
        for idx, item in enumerate(raw_items):
            if not item:
                # Allow empty array or trailing comma only.
                if len(raw_items) == 1 or idx == len(raw_items) - 1:
                    continue
                return False
            m_elem = _CANON_MEMBER_ELEM_RE.match(item)
            if m_elem is None:
                return False
            norm = _validate_manifest_rel_path(m_elem.group(1))
            if norm is None or norm in members:
                return False
            members.add(norm)
        members_seen = True
        return True

    for raw_line in text.splitlines():
        clean = _strip_toml_comment_strict(raw_line)
        if clean is None:
            return None
        stripped = clean.strip()
        if not stripped:
            continue

        if in_members:
            if "]" in stripped:
                before_close, after_close = stripped.split("]", 1)
                if after_close.strip():
                    return None
                members_buf.append(before_close)
                if not _finish_members("".join(members_buf)):
                    return None
                members_buf.clear()
                in_members = False
            else:
                members_buf.append(stripped + " ")
            continue

        if stripped.startswith("["):
            if stripped not in _CANON_HEADERS or stripped in seen_sections:
                return None
            seen_sections.add(stripped)
            current_section = stripped
            continue

        if current_section is None:
            return None

        if current_section == "[workspace]":
            if members_seen:
                return None
            m_start = _CANON_MEMBERS_START_RE.match(stripped)
            if m_start is None:
                return None
            rest = m_start.group(1)
            if "]" in rest:
                before_close, after_close = rest.split("]", 1)
                if after_close.strip():
                    return None
                if not _finish_members(before_close):
                    return None
            else:
                members_buf.append(rest + " ")
                in_members = True
            continue

        if current_section == "[workspace.dependencies]":
            m_dep = _CANON_DEP_RE.match(stripped)
            if m_dep is None:
                return None
            dep_key, dep_path = m_dep.group(1), m_dep.group(2)
            if dep_key in deps:
                return None
            norm_path = _validate_manifest_rel_path(dep_path)
            if norm_path is None:
                return None
            deps[dep_key] = norm_path
            continue

        if current_section == "[registry]":
            if registry_url_seen:
                return None
            m_reg = _CANON_REG_URL_RE.match(stripped)
            if m_reg is None:
                return None
            registry_url = m_reg.group(1)
            registry_url_seen = True
            continue

        return None

    if in_members or "[workspace]" not in seen_sections or not members_seen:
        return None
    if "[registry]" in seen_sections and not registry_url_seen:
        return None

    # Cross-check canonical parse against stdlib tomllib.
    try:
        doc = tomllib.loads(text)
    except (tomllib.TOMLDecodeError, TypeError, ValueError):
        return None
    if not isinstance(doc, dict) or not (set(doc.keys()) <= _ROOT_MANIFEST_TOP_KEYS):
        return None
    ws = doc.get("workspace")
    if not isinstance(ws, dict) or not (set(ws.keys()) <= _ROOT_MANIFEST_WORKSPACE_KEYS):
        return None
    raw_members = ws.get("members")
    if not isinstance(raw_members, list) or len(raw_members) != len(members):
        return None
    t_members = _parse_member_set(raw_members)
    if t_members != members:
        return None
    t_deps_raw = ws.get("dependencies")
    t_deps = {} if t_deps_raw is None else t_deps_raw
    if not isinstance(t_deps, dict) or set(t_deps.keys()) != set(deps.keys()):
        return None
    for key, val in t_deps.items():
        if not isinstance(val, dict) or set(val.keys()) != {"path"}:
            return None
        if _validate_manifest_rel_path(val.get("path")) != deps[key]:
            return None
    t_reg = doc.get("registry")
    if registry_url is None:
        if t_reg is not None:
            return None
    else:
        if t_reg != {"url": registry_url}:
            return None

    return members, deps, registry_url


def _parse_member_set(raw_members: object) -> set[str] | None:
    if not isinstance(raw_members, list):
        return None
    out: set[str] = set()
    for item in raw_members:
        norm = _validate_manifest_rel_path(item)
        if norm is None or norm in out:
            return None
        out.add(norm)
    return out


def changed_root_manifest_targets(before_text: str, after_text: str) -> set[str] | None:
    """Return normalized repo paths affected by a root `pion.toml` diff, or `None` to fail open."""
    parsed_before = _parse_canonical_root_manifest(before_text)
    parsed_after = _parse_canonical_root_manifest(after_text)
    if parsed_before is None or parsed_after is None:
        return None

    before_members, before_deps, before_reg = parsed_before
    after_members, after_deps, after_reg = parsed_after
    if before_reg != after_reg:
        return None

    targets: set[str] = before_members ^ after_members
    for key in set(before_deps.keys()) | set(after_deps.keys()):
        b_path = before_deps.get(key)
        a_path = after_deps.get(key)
        if b_path == a_path:
            continue
        if b_path is not None:
            targets.add(b_path)
        if a_path is not None:
            targets.add(a_path)

    return targets


def _git_show_file(repo_root: pathlib.Path, rev: str, path: str) -> str:
    proc = subprocess.run(
        ["git", "-C", str(repo_root), "show", f"{rev}:{path}"],
        capture_output=True,
    )
    if proc.returncode != 0:
        stderr = proc.stderr.decode("utf-8", errors="replace").strip()
        raise GateError(f"git show {rev}:{path} failed (rc={proc.returncode}): {stderr[:120]}")
    try:
        return proc.stdout.decode("utf-8")
    except UnicodeDecodeError as exc:
        raise GateError(f"git show {rev}:{path} non-UTF-8 content: {exc}") from exc


def _matches_any(changed_files: list[str], prefixes: set[str]) -> bool:
    for raw in changed_files:
        path = _normalize_repo_path(raw)
        for prefix in prefixes:
            norm = _normalize_repo_path(prefix).rstrip("/")
            if path == norm or path.startswith(norm + "/"):
                return True
    return False


def _matches_any_or_parent(targets: list[str], prefixes: set[str]) -> bool:
    for raw in targets:
        path = _normalize_repo_path(raw).rstrip("/")
        if not path:
            continue
        for prefix in prefixes:
            norm = _normalize_repo_path(prefix).rstrip("/")
            if path == norm or path.startswith(norm + "/") or norm.startswith(path + "/"):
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
    get_file_at_rev: Callable[[pathlib.Path, str, str], str] = _git_show_file,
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

    norm_changed = [_normalize_repo_path(p) for p in changed]
    manifest_targets: list[str] = []
    if ROOT_MANIFEST_PATH in norm_changed:
        try:
            before_manifest = get_file_at_rev(repo_root, "HEAD^1", ROOT_MANIFEST_PATH)
            after_manifest = get_file_at_rev(repo_root, "HEAD", ROOT_MANIFEST_PATH)
        except (GateError, OSError, ValueError) as exc:
            return _all_open(mode, f"fail-open: {exc}")
        parsed_targets = changed_root_manifest_targets(before_manifest, after_manifest)
        if parsed_targets is None:
            return _all_open(mode, "global/unrecognized root pion.toml change")
        manifest_targets = sorted(parsed_targets)
        changed = [p for p in changed if _normalize_repo_path(p) != ROOT_MANIFEST_PATH]

    try:
        specs = _build_gate_specs(mode, repo_root)
    except (GateError, OSError, ValueError) as exc:
        return _all_open(mode, f"fail-open: {exc}")

    outputs: dict[str, str] = {}
    reasons: dict[str, str] = {}
    for gate, prefixes in specs.items():
        matched = _matches_any(changed, prefixes) or _matches_any_or_parent(manifest_targets, prefixes)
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
