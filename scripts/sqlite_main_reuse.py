"""Decide whether `sqlite-platforms.yml` can skip a PR or `push: main` run.

Confirmed-irrelevant PRs and single-commit `push: main` commits (where `PUSH_BEFORE == HEAD^1`
and no SQLite-relevant path changed, matching the workflow `paths:` filter semantics) skip
with zero GitHub API calls. Multi-commit `push: main` pushes (where `PUSH_BEFORE` is a valid
non-zero SHA differing from `HEAD^1`) stay `relevant` and require a matching PR reuse proof
against the full `HEAD` SQLite scope hash. Other unsafe or ambiguous states (`must_run`,
including missing/malformed `PUSH_BEFORE`, non-2-parent PRs, non-1-parent `push: main`,
missing manifests, git errors, or non-canonical `pion.toml`) fail closed to `skip_all=false`
with zero API calls and never enter PR reuse.

Relevant PR runs emit a `sqlite-scope-proof` artifact containing
`v1 <GITHUB_RUN_ID> <PR_HEAD_SHA> <SCOPE_HASH>`. Relevant `push: main` commits skip only
when a same-repo first-attempt PR run passed all 4 jobs with either an exact base+tree match
(only when `PUSH_BEFORE == HEAD^1`) or a verified `sqlite-scope-proof` matching `HEAD`'s
scope hash, AND the current 4-hour main CAS bucket is warm (3 CAS slots) plus both exact SQLite
3.55.0 oracle cache keys reported by the matched PR run exist on `refs/heads/main`.
"""

from __future__ import annotations

import base64
from datetime import datetime, timedelta, timezone
import hashlib
import http.client
import io
import json
import os
import pathlib
import re
import stat
import subprocess
import sys
import time
import tomllib
from typing import Any, Callable
import urllib.error
import urllib.parse
import urllib.request
import zipfile
import zlib

_SCRIPTS_DIR = pathlib.Path(__file__).resolve().parent
if str(_SCRIPTS_DIR) not in sys.path:
    sys.path.insert(0, str(_SCRIPTS_DIR))

import ci_path_gate  # noqa: E402

SQLITE_WORKFLOW_PATH = ".github/workflows/sqlite-platforms.yml"
CI_WORKFLOW_PATH = ".github/workflows/ci.yml"
DEFAULT_BRANCH_REF = "refs/heads/main"
SCOPE_HASH_VERSION = "sqlite-scope-v1"
PROOF_ARTIFACT_NAME = "sqlite-scope-proof"
PROOF_FILE_NAME = "proof.txt"
MAX_PROOF_ZIP_BYTES = 16384
MAX_PROOF_TEXT_BYTES = 4096
ORACLE_KEY_FILE_NAME = "oracle-key.txt"
MAX_ORACLE_KEY_ZIP_BYTES = 4096
MAX_ORACLE_KEY_TEXT_BYTES = 256
MAX_REDIRECTS = 5
FALLBACK_RUNS_LIMIT = 15
MAX_FALLBACK_ARTIFACTS = 5
MAX_COMPARE_COMMITS = 250
MAX_COMPARE_FILES = 300

SQLITE_ROOT_PACKAGES: tuple[str, ...] = (
    "packages/sqlite",
    "packages/sqlite_storage",
    "packages/sqlite_sql",
    "packages/sqlite_crypto",
    "packages/sqlite_ext",
    "packages/sqlite_verify_core",
    "packages/sqlite/interop",
    "packages/sqlite/interop/adversarial_driver",
    "packages/sqlite/interop/win_lock",
)

PROTECTED_WORKFLOW_FILES: frozenset[str] = frozenset({
    SQLITE_WORKFLOW_PATH,
    "scripts/sqlite_main_reuse.py",
    "scripts/ci_path_gate.py",
    "scripts/run_sqlite_win_suite.py",
})

SQLITE_INFRA_FILES: frozenset[str] = frozenset({
    *PROTECTED_WORKFLOW_FILES,
    "scripts/ci_test_tmp.sh",
    "pion.lock",
})

TARGET_JOB_IDS: tuple[str, ...] = (
    "linux-arm64",
    "windows-storage-and-lock",
    "windows-sqlite-even",
    "windows-sqlite-odd",
)

CAS_SLOTS: tuple[tuple[str, str], ...] = (
    ("sqlite-platforms", "linux-arm64"),
    ("sqlite-win-storage", "win32-x64"),
    ("sqlite-win-sqlite", "win32-x64"),
)

ORACLE_KEY_TARGETS: tuple[tuple[str, re.Pattern[str]], ...] = tuple(
    (artifact_name, re.compile(rf"^{re.escape(prefix)}[0-9a-f]{{12}}\Z"))
    for artifact_name, prefix in (
        (
            "sqlite-oracle-key-linux-arm64",
            "sqlite-oracle-v1-Linux-ARM64-3550000-c3408626159420e3-",
        ),
        (
            "sqlite-oracle-key-windows-x64",
            "sqlite-oracle-v1-Windows-X64-3550000-c3408626159420e3-",
        ),
    )
)

_SHA_RE = re.compile(r"^[0-9a-f]{40}\Z")
_SHA256_RE = re.compile(r"^[0-9a-f]{64}\Z")
_ZERO_SHA = "0" * 40
_RUN_ID_RE = re.compile(r"^[1-9][0-9]*\Z")
_REPO_RE = re.compile(r"^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+\Z")
_PION_REV_RE = re.compile(r"^  PION_REV: ([0-9a-f]{40})$", re.M)
_JOB_HEADER_RE = re.compile(r"^  ([A-Za-z0-9_-]+):\s*(?:#.*)?$")
_PROOF_LINE_RE = re.compile(r"^v1 ([1-9][0-9]*) ([0-9a-f]{40}) ([0-9a-f]{64})\n?\Z")

ApiGetter = Callable[[str], Any]
ApiBytesGetter = Callable[[str, int], bytes]
GitInfoGetter = Callable[[], tuple[str, str, bool]]
ScopeHashGetter = Callable[[pathlib.Path, str], str]


class ReuseError(Exception):
    """Fail-closed error carrying a short diagnostic reason."""


class BudgetExceededError(ReuseError):
    """Raised immediately when the global API time budget is exhausted."""


class _NoRedirectHandler(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req: Any, fp: Any, code: int, msg: str, headers: Any, newurl: str) -> None:
        _ = (req, fp, code, msg, headers, newurl)
        return None


def _is_exact_int(val: Any, expected: int) -> bool:
    return type(val) is int and val == expected


def _unquote_yaml_scalar(raw: str) -> str:
    val = raw.strip()
    if val.startswith(("'", '"')):
        quote = val[0]
        end = val.find(quote, 1)
        if end != -1:
            return val[1:end]
        return val
    if " #" in val:
        val = val.split(" #", 1)[0].strip()
    elif val.startswith("#"):
        return ""
    return val


def parse_job_names(workflow_text: str, job_ids: tuple[str, ...] = TARGET_JOB_IDS) -> list[str]:
    """Extract literal `jobs.<id>.name` strings for every target job."""
    lines = workflow_text.splitlines()
    in_jobs = False
    current_id: str | None = None
    found: dict[str, str] = {}
    for line in lines:
        if not in_jobs:
            if line.strip() == "jobs:" and not line.startswith(" "):
                in_jobs = True
            continue
        if line and not line[0].isspace() and not line.startswith("#"):
            break
        m = _JOB_HEADER_RE.match(line)
        if m:
            current_id = m.group(1)
            continue
        if current_id in job_ids and line.startswith("    name:"):
            if current_id in found:
                raise ReuseError(f"duplicate name for job `{current_id}`")
            name = _unquote_yaml_scalar(line.split(":", 1)[1])
            if not name or "${{" in name:
                raise ReuseError(f"job `{current_id}` has missing or dynamic name")
            found[current_id] = name
    missing = [jid for jid in job_ids if jid not in found]
    if missing:
        raise ReuseError(f"missing job name(s) in workflow: {', '.join(missing)}")
    return [found[jid] for jid in job_ids]


def parse_pion_rev(ci_workflow_text: str) -> str:
    matches = _PION_REV_RE.findall(ci_workflow_text)
    if len(matches) != 1:
        raise ReuseError(f"expected exactly 1 PION_REV in {CI_WORKFLOW_PATH}, found {len(matches)}")
    return matches[0]


def _collect_closure_ws_dep_refs(
    repo_root: pathlib.Path,
    closure: set[str],
    *,
    ws_only: bool = False,
) -> set[str]:
    """Collect dependency names (and `package` aliases) referenced inside `closure`."""
    refs: set[str] = set()
    for pkg_dir in sorted(closure):
        manifest = repo_root / pkg_dir / "pion.toml"
        if not manifest.is_file():
            raise ReuseError(f"missing manifest `{pkg_dir}/pion.toml`")
        try:
            data = tomllib.loads(manifest.read_text(encoding="utf-8"))
        except (OSError, UnicodeDecodeError, tomllib.TOMLDecodeError) as exc:
            raise ReuseError(f"failed to parse `{pkg_dir}/pion.toml`: {exc}") from exc
        for section in ("dependencies", "dev-dependencies", "build-dependencies"):
            deps = data.get(section)
            if deps is None:
                continue
            if not isinstance(deps, dict):
                raise ReuseError(f"invalid `{section}` table in `{pkg_dir}/pion.toml`")
            for dep_name, spec in deps.items():
                if not isinstance(dep_name, str) or not isinstance(spec, dict):
                    raise ReuseError(f"invalid dep `{dep_name}` in `{pkg_dir}/pion.toml`")
                if ws_only and spec.get("workspace") is not True:
                    continue
                refs.add(dep_name)
                pkg_alias = spec.get("package")
                if isinstance(pkg_alias, str) and pkg_alias:
                    refs.add(pkg_alias)
    return refs


def _read_canonical_root_manifest(repo_root: pathlib.Path) -> tuple[set[str], dict[str, str], str | None]:
    root_manifest_path = repo_root / ci_path_gate.ROOT_MANIFEST_PATH
    try:
        root_toml_text = root_manifest_path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        raise ReuseError(f"failed to read root pion.toml: {exc}") from exc
    parsed_root = ci_path_gate._parse_canonical_root_manifest(root_toml_text)
    if parsed_root is None:
        raise ReuseError("non-canonical root pion.toml")
    return parsed_root


def _read_package_name(repo_root: pathlib.Path, pkg_dir: str) -> str:
    manifest = repo_root / pkg_dir / "pion.toml"
    if not manifest.is_file():
        raise ReuseError(f"missing manifest `{pkg_dir}/pion.toml`")
    try:
        data = tomllib.loads(manifest.read_text(encoding="utf-8"))
    except (OSError, UnicodeDecodeError, tomllib.TOMLDecodeError) as exc:
        raise ReuseError(f"failed to parse `{pkg_dir}/pion.toml`: {exc}") from exc
    pkg = data.get("package")
    if not isinstance(pkg, dict):
        raise ReuseError(f"missing `[package]` table in `{pkg_dir}/pion.toml`")
    name = pkg.get("name")
    if not isinstance(name, str) or not name:
        raise ReuseError(f"missing `[package].name` in `{pkg_dir}/pion.toml`")
    return name


def _resolve_ws_dep(
    repo_root: pathlib.Path,
    pkg_dir: str,
    dep_name: str,
    spec: dict[str, Any],
    root_deps: dict[str, str],
) -> str:
    """Resolve a `workspace = true` dependency matching Pion's key and package-name rules."""
    pkg_alias: str | None = None
    if "package" in spec:
        raw_alias = spec["package"]
        if not isinstance(raw_alias, str) or not raw_alias:
            raise ReuseError(f"invalid package alias for `{dep_name}` in `{pkg_dir}/pion.toml`")
        pkg_alias = raw_alias

    if dep_name in root_deps:
        selected_key = dep_name
    elif pkg_alias is not None and pkg_alias in root_deps:
        selected_key = pkg_alias
    else:
        missing_label = (
            f"`{dep_name}` (or alias `{pkg_alias}`)" if pkg_alias is not None else f"`{dep_name}`"
        )
        raise ReuseError(
            f"workspace dep {missing_label} referenced by `{pkg_dir}/pion.toml` missing from root pion.toml"
        )

    if pkg_alias is not None and selected_key != pkg_alias:
        raise ReuseError(
            f"workspace dep `{dep_name}` in `{pkg_dir}/pion.toml` expects package "
            f"`{pkg_alias}` but matched root key `{selected_key}`"
        )

    target_path = root_deps[selected_key]
    norm_target = ci_path_gate._normalize_repo_path(target_path).rstrip("/")
    if not norm_target or norm_target == ".." or norm_target.startswith("../"):
        raise ReuseError(
            f"workspace dep `{selected_key}` points to invalid path `{target_path}`"
        )

    actual_name = _read_package_name(repo_root, norm_target)
    if actual_name != selected_key:
        raise ReuseError(
            f"workspace dep `{selected_key}` in `{pkg_dir}/pion.toml` resolves to "
            f"`{norm_target}/pion.toml` with package name `{actual_name}`"
        )
    return norm_target


def _sqlite_closure(repo_root: pathlib.Path) -> set[str]:
    """Return SQLite's transitive closure, expanding `workspace = true` path deps."""
    closure = set(ci_path_gate._union_closures(repo_root, SQLITE_ROOT_PACKAGES))
    root_deps: dict[str, str] | None = None
    queue = sorted(closure)
    inspected: set[str] = set()
    while queue:
        pkg_dir = queue.pop(0)
        if pkg_dir in inspected:
            continue
        inspected.add(pkg_dir)
        manifest = repo_root / pkg_dir / "pion.toml"
        if not manifest.is_file():
            raise ReuseError(f"missing manifest `{pkg_dir}/pion.toml`")
        try:
            data = tomllib.loads(manifest.read_text(encoding="utf-8"))
        except (OSError, UnicodeDecodeError, tomllib.TOMLDecodeError) as exc:
            raise ReuseError(f"failed to parse `{pkg_dir}/pion.toml`: {exc}") from exc
        for section in ("dependencies", "dev-dependencies", "build-dependencies"):
            deps = data.get(section)
            if deps is None:
                continue
            if not isinstance(deps, dict):
                raise ReuseError(f"invalid `{section}` table in `{pkg_dir}/pion.toml`")
            for dep_name, spec in deps.items():
                if not isinstance(dep_name, str) or not isinstance(spec, dict):
                    raise ReuseError(f"invalid dep `{dep_name}` in `{pkg_dir}/pion.toml`")
                if spec.get("workspace") is not True:
                    continue
                if root_deps is None:
                    _members, root_deps, _reg_url = _read_canonical_root_manifest(repo_root)
                norm_target = _resolve_ws_dep(repo_root, pkg_dir, dep_name, spec, root_deps)
                if norm_target not in closure:
                    for expanded in sorted(ci_path_gate.package_closure(repo_root, norm_target)):
                        if expanded not in closure:
                            closure.add(expanded)
                            queue.append(expanded)
    return closure


def compute_sqlite_scope_hash(repo_root: pathlib.Path, ci_workflow_text: str) -> str:
    """Compute a deterministic SHA-256 hex digest over HEAD's SQLite closure scope."""
    pion_rev = parse_pion_rev(ci_workflow_text)
    sqlite_closure = _sqlite_closure(repo_root)
    sorted_closure = sorted(sqlite_closure)

    root_members, root_deps, registry_url = _read_canonical_root_manifest(repo_root)

    referenced_ws_deps = _collect_closure_ws_dep_refs(repo_root, sqlite_closure)
    proj_members = sorted(
        member
        for member in root_members
        if ci_path_gate._matches_any_or_parent([member], sqlite_closure)
    )
    proj_deps = sorted(
        [dep_name, dep_path]
        for dep_name, dep_path in root_deps.items()
        if dep_name in referenced_ws_deps
        or ci_path_gate._matches_any_or_parent([dep_path], sqlite_closure)
    )

    proc = subprocess.run(
        ["git", "-C", str(repo_root), "ls-tree", "-r", "-z", "HEAD"],
        capture_output=True,
    )
    if proc.returncode != 0:
        stderr = proc.stderr.decode("utf-8", errors="replace").strip()
        raise ReuseError(f"git ls-tree failed (rc={proc.returncode}): {stderr[:120]}")

    tree_entries: list[list[str]] = []
    seen_paths: set[str] = set()
    for raw_rec in proc.stdout.split(b"\0"):
        if not raw_rec:
            continue
        tab = raw_rec.find(b"\t")
        if tab == -1:
            raise ReuseError("malformed git ls-tree record")
        try:
            meta = raw_rec[:tab].decode("ascii")
        except UnicodeDecodeError as exc:
            raise ReuseError(f"non-ASCII git ls-tree metadata: {exc}") from exc
        meta_parts = meta.split(" ")
        if len(meta_parts) != 3:
            raise ReuseError(f"malformed git ls-tree metadata: {meta!r}")
        mode, obj_type, obj_sha = meta_parts
        if not mode or not obj_type or not _SHA_RE.fullmatch(obj_sha):
            raise ReuseError(f"invalid git ls-tree entry: {meta!r}")
        path_bytes = raw_rec[tab + 1 :]
        raw_path = path_bytes.decode("utf-8", errors="surrogateescape")
        norm_path = ci_path_gate._normalize_repo_path(raw_path)
        if (
            norm_path in SQLITE_INFRA_FILES
            or ci_path_gate._matches_any([norm_path], sqlite_closure)
        ):
            try:
                path_bytes.decode("utf-8")
            except UnicodeDecodeError as exc:
                raise ReuseError(f"non-UTF-8 path in SQLite scope: {norm_path!r}") from exc
            if norm_path in seen_paths:
                raise ReuseError(f"duplicate normalized path in SQLite scope: {norm_path!r}")
            seen_paths.add(norm_path)
            tree_entries.append([mode, obj_type, obj_sha, norm_path])

    tree_entries.sort(key=lambda item: (item[3], item[0], item[1], item[2]))

    payload = {
        "version": SCOPE_HASH_VERSION,
        "pion_rev": pion_rev,
        "closure": sorted_closure,
        "tree_entries": tree_entries,
        "root_manifest": {
            "registry_url": registry_url,
            "members": proj_members,
            "dependencies": proj_deps,
        },
    }
    canonical = f"{SCOPE_HASH_VERSION}\n" + json.dumps(
        payload, sort_keys=True, separators=(",", ":"), ensure_ascii=True
    )
    return hashlib.sha256(canonical.encode("utf-8")).hexdigest()


def format_scope_proof(run_id: int, pr_head_sha: str, scope_hash: str) -> str:
    if type(run_id) is not int or run_id <= 0:
        raise ReuseError(f"invalid run_id for scope proof: {run_id!r}")
    if not isinstance(pr_head_sha, str) or not _SHA_RE.fullmatch(pr_head_sha):
        raise ReuseError(f"invalid pr_head_sha for scope proof: {pr_head_sha!r}")
    if not isinstance(scope_hash, str) or not _SHA256_RE.fullmatch(scope_hash):
        raise ReuseError(f"invalid scope_hash for scope proof: {scope_hash!r}")
    return f"v1 {run_id} {pr_head_sha} {scope_hash}\n"


def _read_single_ascii_zip_file(
    zip_bytes: bytes,
    expected_filename: str,
    max_zip_bytes: int,
    max_text_bytes: int,
    label: str,
) -> tuple[str | None, str]:
    """Extract and validate a single regular ASCII file from a bounded zip archive."""
    if not zip_bytes or len(zip_bytes) > max_zip_bytes:
        return None, f"{label} zip size invalid ({len(zip_bytes)} bytes)"
    try:
        with zipfile.ZipFile(io.BytesIO(zip_bytes), "r") as zf:
            infos = zf.infolist()
            if len(infos) != 1:
                return None, f"{label} zip must contain exactly 1 entry, found {len(infos)}"
            info = infos[0]
            if info.is_dir() or info.filename != expected_filename:
                return None, f"unexpected {label} zip entry {info.filename!r}"
            if info.flag_bits & 0x1:
                return None, f"{label} zip entry is encrypted"
            mode = (info.external_attr >> 16) & 0o170000
            if mode != 0 and not stat.S_ISREG(mode):
                return None, f"{label} zip entry is not a regular file (mode={oct(mode)})"
            if info.file_size <= 0 or info.file_size > max_text_bytes:
                return None, f"{label} entry size invalid ({info.file_size} bytes)"
            with zf.open(info, "r") as member:
                data = member.read(max_text_bytes + 1)
    except (zipfile.BadZipFile, OSError, ValueError, RuntimeError, zlib.error) as exc:
        return None, f"malformed {label} zip: {exc}"

    if len(data) == 0 or len(data) > max_text_bytes:
        return None, f"decompressed {label} size invalid ({len(data)} bytes)"
    try:
        text = data.decode("ascii")
    except UnicodeDecodeError:
        return None, f"{label} file is not ASCII"
    return text, "ok"


def parse_scope_proof_zip(
    zip_bytes: bytes,
    expected_run_id: int,
    expected_head_sha: str,
    expected_scope_hash: str,
) -> tuple[bool, str]:
    """Validate a downloaded `sqlite-scope-proof` zip against exact expected values."""
    text, reason = _read_single_ascii_zip_file(
        zip_bytes, PROOF_FILE_NAME, MAX_PROOF_ZIP_BYTES, MAX_PROOF_TEXT_BYTES, "proof"
    )
    if text is None:
        return False, reason
    match = _PROOF_LINE_RE.fullmatch(text)
    if match is None:
        return False, "malformed proof line"
    got_run_id = int(match.group(1))
    got_head_sha = match.group(2)
    got_scope_hash = match.group(3)
    if got_run_id != expected_run_id:
        return False, f"proof run_id mismatch ({got_run_id} != {expected_run_id})"
    if got_head_sha != expected_head_sha:
        return False, f"proof head_sha mismatch ({got_head_sha[:8]} != {expected_head_sha[:8]})"
    if got_scope_hash != expected_scope_hash:
        return False, f"proof scope_hash mismatch ({got_scope_hash[:8]} != {expected_scope_hash[:8]})"
    return True, "scope proof matched"


def parse_oracle_key_zip(
    zip_bytes: bytes,
    key_re: re.Pattern[str],
    label: str,
) -> tuple[str | None, str]:
    """Validate a downloaded oracle cache key artifact zip and return the exact key."""
    text, reason = _read_single_ascii_zip_file(
        zip_bytes, ORACLE_KEY_FILE_NAME, MAX_ORACLE_KEY_ZIP_BYTES, MAX_ORACLE_KEY_TEXT_BYTES, label
    )
    if text is None:
        return None, reason
    if text.endswith("\n"):
        text = text[:-1]
    if key_re.fullmatch(text) is None:
        return None, f"malformed {label} key"
    return text, "ok"


def _utc_now() -> datetime:
    return datetime.now(timezone.utc)


def bucket_info(now_utc: datetime) -> tuple[str, datetime]:
    """Return `(YYYY-MM-DD-hHH, bucket_start_utc)` for setup-pion's 4-hour UTC bucket."""
    utc = now_utc.astimezone(timezone.utc)
    start_hour = (utc.hour // 4) * 4
    start = datetime(utc.year, utc.month, utc.day, start_hour, 0, 0, tzinfo=timezone.utc)
    return f"{start.strftime('%Y-%m-%d')}-h{start_hour:02d}", start


def _parse_iso_utc(raw: str) -> datetime:
    if not isinstance(raw, str) or not raw:
        raise ReuseError(f"invalid timestamp {raw!r}")
    dt = datetime.fromisoformat(raw.replace("Z", "+00:00"))
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def default_git_info(repo_root: pathlib.Path | None = None) -> tuple[str, str, bool]:
    """Return `(head_tree, first_parent_sha, workflow_changed)` from local checkout."""
    git_prefix = ["git"] if repo_root is None else ["git", "-C", str(repo_root)]
    parents_out = subprocess.run(
        git_prefix + ["rev-list", "--parents", "-n", "1", "HEAD"],
        capture_output=True,
        text=True,
    )
    if parents_out.returncode != 0:
        raise ReuseError("failed to inspect HEAD parents")
    parts = parents_out.stdout.strip().split()
    if len(parts) != 2 or not _SHA_RE.fullmatch(parts[1]):
        raise ReuseError(f"expected exactly 1 parent on HEAD, got {len(parts) - 1}")
    parent_sha = parts[1]

    tree_out = subprocess.run(
        git_prefix + ["rev-parse", "HEAD^{tree}"],
        capture_output=True,
        text=True,
    )
    tree_sha = tree_out.stdout.strip()
    if tree_out.returncode != 0 or not _SHA_RE.fullmatch(tree_sha):
        raise ReuseError("failed to inspect HEAD tree")

    wf_diff = subprocess.run(
        git_prefix + ["diff", "--quiet", parent_sha, "HEAD", "--", *sorted(PROTECTED_WORKFLOW_FILES)],
        capture_output=True,
    )
    if wf_diff.returncode not in (0, 1):
        raise ReuseError(f"workflow diff failed (rc={wf_diff.returncode})")
    return tree_sha, parent_sha, wf_diff.returncode == 1


def _check_batch_workflow_changed(
    repo_root: pathlib.Path,
    push_before: str,
    head_sha: str,
    repo: str,
    get_json: ApiGetter,
) -> tuple[bool, str]:
    """Check whether the net diff `push_before..HEAD` touched a protected workflow file.

    Matches final-tree reuse semantics rather than intermediate reverted commits.
    Returns `(wf_changed, reason)` and fails closed (`wf_changed=True`) on any error,
    non-`ahead` status, or truncated compare response.
    """
    if not _SHA_RE.fullmatch(push_before) or push_before == _ZERO_SHA:
        return True, f"invalid PUSH_BEFORE `{push_before}`"

    git_prefix = ["git", "-C", str(repo_root)]
    has_before = subprocess.run(
        git_prefix + ["rev-parse", "--verify", f"{push_before}^{{commit}}"],
        capture_output=True,
    )
    if has_before.returncode == 0:
        is_anc = subprocess.run(
            git_prefix + ["merge-base", "--is-ancestor", push_before, "HEAD"],
            capture_output=True,
        )
        if is_anc.returncode != 0:
            return True, f"PUSH_BEFORE {push_before[:8]} is not an ancestor of HEAD"
        wf_diff = subprocess.run(
            git_prefix + ["diff", "--quiet", push_before, "HEAD", "--", *sorted(PROTECTED_WORKFLOW_FILES)],
            capture_output=True,
        )
        if wf_diff.returncode == 0:
            return False, "local batch diff clean"
        if wf_diff.returncode == 1:
            return True, f"protected workflow file changed in {push_before[:8]}..HEAD"
        return True, f"local batch workflow diff failed (rc={wf_diff.returncode})"

    cmp_data = get_json(f"repos/{repo}/compare/{push_before}...{head_sha}")
    if not isinstance(cmp_data, dict):
        return True, "malformed compare response"
    if cmp_data.get("status") != "ahead":
        return True, f"compare status={cmp_data.get('status')!r} (expected 'ahead')"
    total_commits = cmp_data.get("total_commits")
    if type(total_commits) is not int or total_commits < 1 or total_commits > MAX_COMPARE_COMMITS:
        return True, f"compare total_commits={total_commits!r} out of bounds"
    files = cmp_data.get("files")
    if not isinstance(files, list) or len(files) >= MAX_COMPARE_FILES:
        return True, "compare files missing or truncated"
    for entry in files:
        if not isinstance(entry, dict):
            return True, "malformed file entry in compare response"
        filename = entry.get("filename")
        if not isinstance(filename, str) or not filename:
            return True, "missing filename in compare response"
        if ci_path_gate._normalize_repo_path(filename) in PROTECTED_WORKFLOW_FILES:
            return True, f"protected workflow file `{filename}` changed in batch push"
        prev_name = entry.get("previous_filename")
        if prev_name is not None:
            if not isinstance(prev_name, str) or not prev_name:
                return True, "malformed previous_filename in compare response"
            if ci_path_gate._normalize_repo_path(prev_name) in PROTECTED_WORKFLOW_FILES:
                return True, f"protected workflow file `{prev_name}` renamed/deleted in batch push"
    return False, f"compare {push_before[:8]}...{head_sha[:8]} clean ({total_commits} commits, {len(files)} files)"


def _git_head_parents(repo_root: pathlib.Path) -> list[str]:
    proc = subprocess.run(
        ["git", "-C", str(repo_root), "rev-list", "--parents", "-n", "1", "HEAD"],
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        raise ReuseError(f"failed to inspect HEAD parents (rc={proc.returncode})")
    parts = proc.stdout.strip().split()
    if not parts or not _SHA_RE.fullmatch(parts[0]):
        raise ReuseError("malformed rev-list --parents output")
    parents = parts[1:]
    for sha in parents:
        if not _SHA_RE.fullmatch(sha):
            raise ReuseError(f"invalid parent sha `{sha}`")
    return parents


def evaluate_relevance(
    env: dict[str, str],
    repo_root: pathlib.Path,
    get_changed_files: Callable[[pathlib.Path], list[str]] | None = None,
    get_file_at_rev: Callable[[pathlib.Path, str, str], str] | None = None,
    get_parents: Callable[[pathlib.Path], list[str]] | None = None,
) -> tuple[str, str]:
    """Return `("irrelevant" | "relevant" | "must_run", reason)`; strictly fail-closed."""
    event = env.get("GITHUB_EVENT_NAME", "")
    ref = env.get("GITHUB_REF", "")
    if event == "pull_request":
        is_pr = True
    elif event == "push" and ref == DEFAULT_BRANCH_REF:
        is_pr = False
    else:
        return "must_run", f"event={event!r} ref={ref!r} always runs"

    changed_fn = ci_path_gate._git_changed_files if get_changed_files is None else get_changed_files
    show_fn = ci_path_gate._git_show_file if get_file_at_rev is None else get_file_at_rev
    parents_fn = _git_head_parents if get_parents is None else get_parents

    try:
        parents = parents_fn(repo_root)
        if is_pr:
            if len(parents) != 2:
                return "must_run", f"expected 2 parents on PR merge commit, got {len(parents)}"
        else:
            if len(parents) != 1:
                return "must_run", f"expected 1 parent on push:main commit, got {len(parents)}"
            push_before = env.get("PUSH_BEFORE", "")
            if not _SHA_RE.fullmatch(push_before) or push_before == _ZERO_SHA:
                return (
                    "must_run",
                    f"invalid PUSH_BEFORE ({push_before[:8] or '<missing>'})",
                )
            if push_before != parents[0]:
                return (
                    "relevant",
                    f"PUSH_BEFORE mismatch; require PR reuse proof (before={push_before[:8]}, parent={parents[0][:8]})",
                )

        changed = changed_fn(repo_root)
        sqlite_closure = _sqlite_closure(repo_root)
        relevant_reason: str | None = None

        for raw in changed:
            p = ci_path_gate._normalize_repo_path(raw)
            if p in SQLITE_INFRA_FILES or ci_path_gate._matches_any([p], sqlite_closure):
                if relevant_reason is None:
                    relevant_reason = f"matched {p}"
                continue
            if p == CI_WORKFLOW_PATH:
                before_ci = show_fn(repo_root, "HEAD^1", CI_WORKFLOW_PATH)
                after_ci = show_fn(repo_root, "HEAD", CI_WORKFLOW_PATH)
                try:
                    before_rev = parse_pion_rev(before_ci)
                    after_rev = parse_pion_rev(after_ci)
                except ReuseError as exc:
                    return "must_run", f"PION_REV check failed in {CI_WORKFLOW_PATH}: {exc}"
                if before_rev != after_rev and relevant_reason is None:
                    relevant_reason = f"PION_REV changed in {CI_WORKFLOW_PATH}"
                continue
            if p == ci_path_gate.ROOT_MANIFEST_PATH:
                before_toml = show_fn(repo_root, "HEAD^1", ci_path_gate.ROOT_MANIFEST_PATH)
                after_toml = show_fn(repo_root, "HEAD", ci_path_gate.ROOT_MANIFEST_PATH)
                targets = ci_path_gate.changed_root_manifest_targets(before_toml, after_toml)
                if targets is None:
                    return "must_run", "root pion.toml global/unrecognized change"
                if ci_path_gate._matches_any_or_parent(sorted(targets), sqlite_closure):
                    if relevant_reason is None:
                        relevant_reason = "root pion.toml touched SQLite closure"
                else:
                    parsed_before = ci_path_gate._parse_canonical_root_manifest(before_toml)
                    parsed_after = ci_path_gate._parse_canonical_root_manifest(after_toml)
                    if parsed_before is None or parsed_after is None:
                        return "must_run", "root pion.toml global/unrecognized change"
                    _bm, before_deps, _br = parsed_before
                    _am, after_deps, _ar = parsed_after
                    ws_keys = _collect_closure_ws_dep_refs(repo_root, sqlite_closure, ws_only=True)
                    for key in sorted(ws_keys):
                        if before_deps.get(key) != after_deps.get(key):
                            if relevant_reason is None:
                                relevant_reason = f"root pion.toml changed workspace dep `{key}`"
                            break
                continue

        if relevant_reason is not None:
            return "relevant", relevant_reason
        return "irrelevant", "no SQLite-relevant paths changed (ignoring unrelated pion.toml / non-PION_REV ci.yml edits)"
    except (ci_path_gate.GateError, ReuseError, subprocess.SubprocessError, OSError, ValueError, TypeError) as exc:
        return "must_run", f"relevance check error: {exc}"


def _origin_key(parsed: urllib.parse.SplitResult) -> tuple[str, int]:
    return (parsed.hostname or "").lower(), parsed.port or 443


def _validate_https_url(url: str) -> urllib.parse.SplitResult:
    parsed = urllib.parse.urlsplit(url)
    if (
        parsed.scheme.lower() != "https"
        or not parsed.hostname
        or parsed.username is not None
        or parsed.password is not None
    ):
        raise ReuseError(f"unsafe URL {url!r}")
    return parsed


def make_github_client(
    token: str,
    timeout_s: float = 10.0,
    budget_s: float = 25.0,
    clock: Callable[[], float] = time.monotonic,
    opener: Callable[..., Any] | None = None,
) -> tuple[ApiGetter, ApiBytesGetter]:
    """Return `(get_json, get_bytes)` sharing a single deadline budget."""
    deadline = clock() + budget_s
    json_opener = urllib.request.urlopen if opener is None else opener
    bytes_opener = (
        urllib.request.build_opener(_NoRedirectHandler()).open if opener is None else opener
    )

    def _remaining_timeout() -> float:
        remaining = deadline - clock()
        if remaining <= 0:
            raise BudgetExceededError("API request budget exhausted")
        return max(0.05, min(timeout_s, remaining))

    def get_json(path: str) -> Any:
        req_timeout = _remaining_timeout()
        url = f"https://api.github.com/{path.lstrip('/')}"
        req = urllib.request.Request(
            url,
            headers={
                "Accept": "application/vnd.github+json",
                "Authorization": f"Bearer {token}",
                "X-GitHub-Api-Version": "2022-11-28",
                "User-Agent": "pion-packages-sqlite-main-reuse",
            },
        )
        with json_opener(req, timeout=req_timeout) as resp:
            raw = resp.read()
        if deadline - clock() <= 0:
            raise BudgetExceededError("API request budget exhausted")
        return json.loads(raw.decode("utf-8"))

    def get_bytes(path: str, max_bytes: int) -> bytes:
        url = f"https://api.github.com/{path.lstrip('/')}"
        send_auth = True
        for hop in range(MAX_REDIRECTS + 1):
            req_timeout = _remaining_timeout()
            parsed = _validate_https_url(url)
            headers = {"User-Agent": "pion-packages-sqlite-main-reuse"}
            if send_auth:
                headers["Accept"] = "application/vnd.github+json"
                headers["Authorization"] = f"Bearer {token}"
                headers["X-GitHub-Api-Version"] = "2022-11-28"
            req = urllib.request.Request(url, headers=headers)
            try:
                with bytes_opener(req, timeout=req_timeout) as resp:
                    status = getattr(resp, "status", 200)
                    if status in (301, 302, 303, 307, 308):
                        location = resp.headers.get("Location") if resp.headers is not None else None
                        if not location:
                            raise ReuseError("redirect missing Location header")
                        next_url = urllib.parse.urljoin(url, location)
                        next_parsed = _validate_https_url(next_url)
                        if _origin_key(next_parsed) != _origin_key(parsed):
                            send_auth = False
                        if hop == MAX_REDIRECTS:
                            raise ReuseError("too many redirects")
                        url = next_url
                        continue
                    cl_raw = resp.headers.get("Content-Length") if resp.headers is not None else None
                    if cl_raw is not None:
                        try:
                            cl_val = int(cl_raw)
                        except ValueError as exc:
                            raise ReuseError(f"invalid Content-Length {cl_raw!r}") from exc
                        if cl_val < 0 or cl_val > max_bytes:
                            raise ReuseError(f"artifact zip Content-Length {cl_val} exceeds {max_bytes}")
                    data = resp.read(max_bytes + 1)
                    if deadline - clock() <= 0:
                        raise BudgetExceededError("API request budget exhausted")
                    if len(data) > max_bytes:
                        raise ReuseError(f"artifact zip exceeds {max_bytes} bytes")
                    return data
            except urllib.error.HTTPError as exc:
                if exc.code in (301, 302, 303, 307, 308):
                    location = exc.headers.get("Location") if exc.headers is not None else None
                    exc.close()
                    if not location:
                        raise ReuseError("redirect missing Location header") from exc
                    next_url = urllib.parse.urljoin(url, location)
                    next_parsed = _validate_https_url(next_url)
                    if _origin_key(next_parsed) != _origin_key(parsed):
                        send_auth = False
                    if hop == MAX_REDIRECTS:
                        raise ReuseError("too many redirects") from exc
                    url = next_url
                    continue
                raise
        raise ReuseError("too many redirects")

    return get_json, get_bytes


def _require_all_jobs_succeeded(
    get_json: ApiGetter,
    repo: str,
    run_id: int,
    expected_sha: str,
    job_names: list[str],
    require_attempt_one: bool,
) -> None:
    jobs_data = get_json(f"repos/{repo}/actions/runs/{run_id}/jobs?per_page=100")
    if not isinstance(jobs_data, dict):
        raise ReuseError(f"malformed jobs response for run {run_id}")
    jobs = jobs_data.get("jobs")
    total = jobs_data.get("total_count")
    if not isinstance(jobs, list) or type(total) is not int:
        raise ReuseError(f"missing fields in jobs response for run {run_id}")
    if total > len(jobs):
        raise ReuseError(f"jobs list truncated ({len(jobs)}/{total}) for run {run_id}")

    for name in job_names:
        matched = [j for j in jobs if isinstance(j, dict) and j.get("name") == name]
        if len(matched) != 1:
            raise ReuseError(f"expected 1 job named `{name}` in run {run_id}, found {len(matched)}")
        job = matched[0]
        if job.get("status") != "completed" or job.get("conclusion") != "success":
            raise ReuseError(f"job `{name}` in run {run_id} not successful ({job.get('status')}/{job.get('conclusion')})")
        if job.get("head_sha") != expected_sha:
            raise ReuseError(f"job `{name}` head_sha mismatch in run {run_id}")
        if require_attempt_one and not _is_exact_int(job.get("run_attempt"), 1):
            raise ReuseError(f"job `{name}` run_attempt={job.get('run_attempt')!r} in run {run_id}")


def _list_run_artifacts(
    get_json: ApiGetter,
    repo: str,
    run_id: int,
    artifacts_cache: dict[int, list[dict[str, Any]]],
) -> tuple[list[dict[str, Any]] | None, str]:
    if run_id in artifacts_cache:
        return artifacts_cache[run_id], "ok"
    data = get_json(f"repos/{repo}/actions/runs/{run_id}/artifacts?per_page=100")
    if not isinstance(data, dict):
        return None, "malformed artifacts response"
    artifacts = data.get("artifacts")
    total = data.get("total_count")
    if not isinstance(artifacts, list) or type(total) is not int:
        return None, "missing fields in artifacts response"
    if total != len(artifacts):
        return None, f"artifacts list count mismatch ({len(artifacts)}/{total})"
    artifacts_cache[run_id] = artifacts
    return artifacts, "ok"


def _download_named_artifact_zip(
    artifacts: list[dict[str, Any]],
    name: str,
    max_zip_bytes: int,
    get_bytes: ApiBytesGetter,
    repo: str,
) -> tuple[bytes | None, str]:
    named = [
        a
        for a in artifacts
        if isinstance(a, dict)
        and a.get("name") == name
        and a.get("expired") is False
    ]
    if len(named) != 1:
        return None, f"expected 1 unexpired {name} artifact, found {len(named)}"
    artifact = named[0]
    artifact_id = artifact.get("id")
    size = artifact.get("size_in_bytes")
    if type(artifact_id) is not int or artifact_id <= 0:
        return None, f"invalid {name} artifact id {artifact_id!r}"
    if type(size) is not int or size <= 0 or size > max_zip_bytes:
        return None, f"invalid {name} artifact size {size!r}"

    try:
        zip_bytes = get_bytes(f"repos/{repo}/actions/artifacts/{artifact_id}/zip", max_zip_bytes)
    except urllib.error.HTTPError as exc:
        if exc.code in (404, 410):
            exc.close()
            return None, f"{name} artifact zip unavailable (HTTP {exc.code})"
        raise
    except BudgetExceededError:
        raise
    except ReuseError as exc:
        return None, str(exc)
    return zip_bytes, "ok"


def _verify_run_scope_proof(
    get_json: ApiGetter,
    get_bytes: ApiBytesGetter | None,
    repo: str,
    run_id: int,
    pr_head_sha: str,
    main_scope_hash: str,
    artifacts_cache: dict[int, list[dict[str, Any]]] | None = None,
) -> tuple[bool, str]:
    if get_bytes is None:
        return False, "artifact downloader unavailable"
    cache = {} if artifacts_cache is None else artifacts_cache
    artifacts, art_reason = _list_run_artifacts(get_json, repo, run_id, cache)
    if artifacts is None:
        return False, art_reason
    zip_bytes, dl_reason = _download_named_artifact_zip(
        artifacts, PROOF_ARTIFACT_NAME, MAX_PROOF_ZIP_BYTES, get_bytes, repo
    )
    if zip_bytes is None:
        return False, dl_reason
    return parse_scope_proof_zip(zip_bytes, run_id, pr_head_sha, main_scope_hash)


def _fetch_pion_rev_at_ref(get_json: ApiGetter, repo: str, ref: str) -> str:
    doc = get_json(f"repos/{repo}/contents/{CI_WORKFLOW_PATH}?ref={urllib.parse.quote(ref, safe='')}")
    if not isinstance(doc, dict) or doc.get("encoding") != "base64" or not isinstance(doc.get("content"), str):
        raise ReuseError(f"malformed contents response for {CI_WORKFLOW_PATH} at {ref}")
    raw = base64.b64decode(doc["content"]).decode("utf-8")
    return parse_pion_rev(raw)


def _check_cas_bucket_warm(
    get_json: ApiGetter,
    repo: str,
    sha: str,
    current_run_id: int | None,
    pion_rev: str,
    job_names: list[str],
    bucket_tag: str,
    bucket_start: datetime,
) -> tuple[bool, str]:
    query = urllib.parse.urlencode(
        {"event": "push", "branch": "main", "status": "success", "per_page": 30}
    )
    runs_data = get_json(f"repos/{repo}/actions/workflows/sqlite-platforms.yml/runs?{query}")
    if not isinstance(runs_data, dict):
        return False, "malformed push workflow_runs response"
    runs = runs_data.get("workflow_runs")
    if not isinstance(runs, list):
        return False, "missing workflow_runs in push response"

    bucket_end = bucket_start + timedelta(hours=4)
    warmer_id: int | None = None
    for run in runs:
        if not isinstance(run, dict):
            continue
        rid = run.get("id")
        rsha = run.get("head_sha")
        if (
            type(rid) is not int
            or rid == current_run_id
            or not isinstance(rsha, str)
            or not _SHA_RE.fullmatch(rsha)
            or rsha == sha
            or run.get("event") != "push"
            or run.get("status") != "completed"
            or run.get("conclusion") != "success"
            or run.get("path") != SQLITE_WORKFLOW_PATH
        ):
            continue
        try:
            created = _parse_iso_utc(run.get("created_at", ""))
            if not (bucket_start <= created < bucket_end):
                continue
            _require_all_jobs_succeeded(get_json, repo, rid, rsha, job_names, require_attempt_one=False)
            if _fetch_pion_rev_at_ref(get_json, repo, rsha) != pion_rev:
                continue
        except BudgetExceededError:
            raise
        except (
            urllib.error.URLError,
            http.client.HTTPException,
            TimeoutError,
            OSError,
            ValueError,
            KeyError,
            TypeError,
            ReuseError,
        ):
            continue
        warmer_id = rid
        break

    if warmer_id is None:
        return False, f"no prior full push:main run in bucket {bucket_tag} for PION_REV {pion_rev[:8]}"

    for slot, platform in CAS_SLOTS:
        prefix = f"pion-packages-cas-{slot}-{platform}-"
        cq = urllib.parse.urlencode({"key": prefix, "ref": DEFAULT_BRANCH_REF, "per_page": 100})
        data = get_json(f"repos/{repo}/actions/caches?{cq}")
        if not isinstance(data, dict):
            return False, f"malformed caches response for slot {slot}"
        entries = data.get("actions_caches")
        total = data.get("total_count")
        if not isinstance(entries, list) or type(total) is not int:
            return False, f"missing fields in caches response for slot {slot}"
        hit = any(
            isinstance(entry, dict)
            and entry.get("ref") == DEFAULT_BRANCH_REF
            and isinstance(entry.get("key"), str)
            and entry["key"].startswith(prefix)
            and entry["key"].endswith(f"-{bucket_tag}")
            and type(entry.get("size_in_bytes")) is int
            and entry["size_in_bytes"] > 0
            for entry in entries
        )
        if not hit:
            if total > len(entries):
                return False, f"cache lookup truncated ({len(entries)}/{total}) for slot {slot}"
            return False, f"main CAS cold for slot {slot} in bucket {bucket_tag}"

    return True, f"bucket {bucket_tag} warmed by push:main run {warmer_id} (3 CAS slots present)"


def _check_oracle_caches_warm(
    get_json: ApiGetter,
    get_bytes: ApiBytesGetter | None,
    repo: str,
    pr_run_id: int,
    artifacts_cache: dict[int, list[dict[str, Any]]],
) -> tuple[bool, str]:
    if get_bytes is None:
        return False, "artifact downloader unavailable for oracle keys"
    artifacts, art_reason = _list_run_artifacts(get_json, repo, pr_run_id, artifacts_cache)
    if artifacts is None:
        return False, art_reason

    for artifact_name, key_re in ORACLE_KEY_TARGETS:
        zip_bytes, dl_reason = _download_named_artifact_zip(
            artifacts, artifact_name, MAX_ORACLE_KEY_ZIP_BYTES, get_bytes, repo
        )
        if zip_bytes is None:
            return False, dl_reason
        exact_key, parse_reason = parse_oracle_key_zip(zip_bytes, key_re, artifact_name)
        if exact_key is None:
            return False, parse_reason

        cq = urllib.parse.urlencode({"key": exact_key, "ref": DEFAULT_BRANCH_REF, "per_page": 100})
        data = get_json(f"repos/{repo}/actions/caches?{cq}")
        if not isinstance(data, dict):
            return False, f"malformed oracle caches response for {artifact_name}"
        entries = data.get("actions_caches")
        total = data.get("total_count")
        if not isinstance(entries, list) or type(total) is not int:
            return False, f"missing fields in oracle caches response for {artifact_name}"
        hit = any(
            isinstance(entry, dict)
            and entry.get("key") == exact_key
            and entry.get("ref") == DEFAULT_BRANCH_REF
            and type(entry.get("size_in_bytes")) is int
            and entry["size_in_bytes"] > 0
            for entry in entries
        )
        if not hit:
            if total > len(entries):
                return False, f"oracle cache lookup truncated ({len(entries)}/{total}) for {exact_key}"
            return False, f"main sqlite oracle cache cold for {exact_key}"

    return True, "2 exact oracle caches present"


def _repo_url_matches(repo_obj: Any, repo: str) -> bool:
    if not isinstance(repo_obj, dict):
        return False
    has_evidence = False
    full_name = repo_obj.get("full_name")
    if full_name is not None:
        if not isinstance(full_name, str) or not full_name or full_name != repo:
            return False
        has_evidence = True
    repo_url = repo_obj.get("url")
    if repo_url is not None:
        if not isinstance(repo_url, str) or not repo_url:
            return False
        if urllib.parse.urlsplit(repo_url).path.rstrip("/") != f"/repos/{repo}":
            return False
        has_evidence = True
    return has_evidence


def _is_same_repo_run(
    run: dict[str, Any],
    repo: str,
    expected_sha: str | None = None,
    expected_pr_num: int | None = None,
) -> bool:
    head_repo = run.get("head_repository")
    run_sha = run.get("head_sha")
    if (
        run.get("event") != "pull_request"
        or run.get("status") != "completed"
        or run.get("conclusion") != "success"
        or not _is_exact_int(run.get("run_attempt"), 1)
        or run.get("path") != SQLITE_WORKFLOW_PATH
        or not isinstance(head_repo, dict)
        or head_repo.get("full_name") != repo
        or type(run.get("id")) is not int
        or not isinstance(run_sha, str)
        or not _SHA_RE.fullmatch(run_sha)
    ):
        return False
    if expected_sha is not None and run_sha != expected_sha:
        return False
    pull_requests = run.get("pull_requests")
    if not isinstance(pull_requests, list) or not pull_requests:
        return False
    matching_prs = [
        p
        for p in pull_requests
        if isinstance(p, dict)
        and isinstance(p.get("head"), dict)
        and p["head"].get("sha") == run_sha
    ]
    if not matching_prs:
        return False
    for p in matching_prs:
        base = p.get("base")
        if not isinstance(base, dict) or base.get("ref") != "main":
            return False
        if not _repo_url_matches(base.get("repo"), repo):
            return False
    if expected_pr_num is not None:
        if not any(_is_exact_int(p.get("number"), expected_pr_num) for p in matching_prs):
            return False
    return True


def evaluate_reuse(
    env: dict[str, str],
    sqlite_workflow_text: str,
    ci_workflow_text: str,
    get_json: ApiGetter,
    get_git_info: GitInfoGetter | None = None,
    now_utc: datetime | None = None,
    check_relevance: Callable[[dict[str, str], pathlib.Path], tuple[str, str]] | None = None,
    repo_root: pathlib.Path | None = None,
    get_bytes: ApiBytesGetter | None = None,
    get_scope_hash: ScopeHashGetter | None = None,
) -> tuple[bool, str]:
    """Return `(skip_all, reason)`, always fail-closed."""
    event = env.get("GITHUB_EVENT_NAME", "")
    ref = env.get("GITHUB_REF", "")
    rel_fn = evaluate_relevance if check_relevance is None else check_relevance
    root = pathlib.Path(".") if repo_root is None else repo_root
    git_info_fn = (lambda: default_git_info(root)) if get_git_info is None else get_git_info
    scope_hash_fn = compute_sqlite_scope_hash if get_scope_hash is None else get_scope_hash

    rel_status, rel_reason = rel_fn(env, root)
    if rel_status == "must_run":
        return False, f"must run: {rel_reason}"

    if event == "pull_request":
        if rel_status == "irrelevant":
            return True, f"irrelevant PR: {rel_reason}"
        return False, f"SQLite-relevant PR: {rel_reason}"

    if event != "push" or ref != DEFAULT_BRANCH_REF:
        return False, f"not push to {DEFAULT_BRANCH_REF}"

    if rel_status == "irrelevant":
        return True, f"irrelevant main push: {rel_reason}"

    sha = env.get("GITHUB_SHA", "")
    if not _SHA_RE.fullmatch(sha):
        return False, f"invalid GITHUB_SHA `{sha}`"
    repo = env.get("GITHUB_REPOSITORY", "")
    if not _REPO_RE.fullmatch(repo):
        return False, f"invalid GITHUB_REPOSITORY `{repo}`"

    current_run_id: int | None = None
    raw_run_id = env.get("GITHUB_RUN_ID", "")
    if _RUN_ID_RE.fullmatch(raw_run_id):
        current_run_id = int(raw_run_id)

    try:
        job_names = parse_job_names(sqlite_workflow_text)
        pion_rev = parse_pion_rev(ci_workflow_text)
        head_tree, parent_sha, wf_changed = git_info_fn()
        if wf_changed:
            return False, f"{SQLITE_WORKFLOW_PATH} changed in commit"

        main_scope_hash = scope_hash_fn(root, ci_workflow_text)
        if not isinstance(main_scope_hash, str) or not _SHA256_RE.fullmatch(main_scope_hash):
            return False, f"invalid main scope hash {main_scope_hash!r}"

        push_before = env.get("PUSH_BEFORE", "")
        exact_base_allowed = bool(_SHA_RE.fullmatch(push_before) and push_before == parent_sha)
        if not exact_base_allowed:
            batch_wf_changed, batch_wf_reason = _check_batch_workflow_changed(
                root, push_before, sha, repo, get_json
            )
            if batch_wf_changed:
                return False, batch_wf_reason

        now = _utc_now() if now_utc is None else now_utc
        bucket_tag, bucket_start = bucket_info(now)
        cas_warm, cas_reason = _check_cas_bucket_warm(
            get_json, repo, sha, current_run_id, pion_rev, job_names, bucket_tag, bucket_start
        )
        if not cas_warm:
            return False, cas_reason

        seen_run_ids: set[int] = set()
        artifacts_cache: dict[int, list[dict[str, Any]]] = {}
        matched_pr_run: tuple[int | None, int, str] | None = None
        last_reason = "no matching pull_request run with exact base+tree or scope proof"

        pulls = get_json(f"repos/{repo}/commits/{sha}/pulls")
        if isinstance(pulls, list):
            for pr in pulls:
                if not isinstance(pr, dict):
                    continue
                pr_num = pr.get("number")
                base = pr.get("base")
                head = pr.get("head")
                if not isinstance(base, dict) or not isinstance(head, dict):
                    continue
                head_repo = head.get("repo")
                pr_head_sha = head.get("sha", "")
                if (
                    type(pr_num) is not int
                    or base.get("ref") != "main"
                    or not isinstance(head_repo, dict)
                    or head_repo.get("full_name") != repo
                    or not isinstance(pr_head_sha, str)
                    or not _SHA_RE.fullmatch(pr_head_sha)
                ):
                    continue

                runs_query = urllib.parse.urlencode(
                    {"event": "pull_request", "head_sha": pr_head_sha, "status": "success", "per_page": 100}
                )
                runs_data = get_json(f"repos/{repo}/actions/workflows/sqlite-platforms.yml/runs?{runs_query}")
                if not isinstance(runs_data, dict):
                    last_reason = f"malformed workflow_runs response for PR #{pr_num}"
                    continue
                runs = runs_data.get("workflow_runs")
                runs_total = runs_data.get("total_count")
                if not isinstance(runs, list) or type(runs_total) is not int:
                    last_reason = f"missing fields in workflow_runs for PR #{pr_num}"
                    continue
                if runs_total > len(runs):
                    last_reason = f"workflow_runs truncated ({len(runs)}/{runs_total}) for PR #{pr_num}"
                    continue

                candidates = [
                    r
                    for r in runs
                    if isinstance(r, dict)
                    and _is_same_repo_run(r, repo, pr_head_sha, expected_pr_num=pr_num)
                ]
                if not candidates:
                    last_reason = f"no successful first-attempt pull_request run for PR #{pr_num} ({pr_head_sha[:8]})"
                    continue

                run_id = max(r["id"] for r in candidates)
                if run_id in seen_run_ids:
                    continue
                seen_run_ids.add(run_id)

                try:
                    _require_all_jobs_succeeded(get_json, repo, run_id, pr_head_sha, job_names, require_attempt_one=True)
                except BudgetExceededError:
                    raise
                except ReuseError as exc:
                    last_reason = str(exc)
                    continue

                if exact_base_allowed and base.get("sha") == parent_sha:
                    commit_doc = get_json(f"repos/{repo}/git/commits/{pr_head_sha}")
                    pr_tree = ((commit_doc.get("tree") if isinstance(commit_doc, dict) else None) or {}).get("sha", "")
                    if pr_tree == head_tree:
                        matched_pr_run = (pr_num, run_id, "exact base+tree")
                        break
                    last_reason = f"PR #{pr_num} tree mismatch ({pr_tree[:8]} != {head_tree[:8]})"

                ok, proof_reason = _verify_run_scope_proof(
                    get_json, get_bytes, repo, run_id, pr_head_sha, main_scope_hash, artifacts_cache
                )
                if ok:
                    matched_pr_run = (pr_num, run_id, "scope proof")
                    break
                last_reason = f"PR #{pr_num} run {run_id}: {proof_reason}"
        else:
            last_reason = f"no associated pull request list for {sha}"

        if matched_pr_run is None:
            fb_query = urllib.parse.urlencode(
                {"event": "pull_request", "status": "success", "per_page": FALLBACK_RUNS_LIMIT}
            )
            fb_data = get_json(f"repos/{repo}/actions/workflows/sqlite-platforms.yml/runs?{fb_query}")
            if isinstance(fb_data, dict) and isinstance(fb_data.get("workflow_runs"), list):
                fb_checked = 0
                for run in fb_data["workflow_runs"]:
                    if fb_checked >= MAX_FALLBACK_ARTIFACTS:
                        break
                    if not isinstance(run, dict) or not _is_same_repo_run(run, repo):
                        continue
                    rid = run["id"]
                    rsha = run["head_sha"]
                    if rid in seen_run_ids:
                        continue
                    seen_run_ids.add(rid)
                    fb_checked += 1

                    ok, proof_reason = _verify_run_scope_proof(
                        get_json, get_bytes, repo, rid, rsha, main_scope_hash, artifacts_cache
                    )
                    if not ok:
                        last_reason = f"recent run {rid}: {proof_reason}"
                        continue
                    try:
                        _require_all_jobs_succeeded(get_json, repo, rid, rsha, job_names, require_attempt_one=True)
                    except BudgetExceededError:
                        raise
                    except ReuseError as exc:
                        last_reason = str(exc)
                        continue
                    matched_pr_run = (None, rid, "recent-run scope proof")
                    break

        if matched_pr_run is None:
            return False, last_reason

        pr_num, run_id, match_kind = matched_pr_run
        oracle_warm, oracle_reason = _check_oracle_caches_warm(
            get_json, get_bytes, repo, run_id, artifacts_cache
        )
        if not oracle_warm:
            return False, oracle_reason

        label = f"PR #{pr_num} run {run_id}" if pr_num is not None else f"run {run_id}"
        return True, f"reused {label} ({match_kind}, attempt 1, all 4 jobs green; {cas_reason}; {oracle_reason})"
    except (
        urllib.error.URLError,
        http.client.HTTPException,
        TimeoutError,
        OSError,
        ValueError,
        KeyError,
        TypeError,
        ReuseError,
        ci_path_gate.GateError,
        subprocess.SubprocessError,
    ) as exc:
        return False, f"API/git error: {exc}"


def _write_pr_scope_proof(env: dict[str, str], repo_root: pathlib.Path, ci_wf: pathlib.Path) -> tuple[bool, str]:
    raw_run_id = env.get("GITHUB_RUN_ID", "")
    pr_head_sha = env.get("PR_HEAD_SHA", "")
    proof_out = env.get("PROOF_OUT", "")
    if not proof_out:
        return False, "PROOF_OUT unset"
    if not _RUN_ID_RE.fullmatch(raw_run_id):
        return False, f"invalid GITHUB_RUN_ID {raw_run_id!r}"
    if not _SHA_RE.fullmatch(pr_head_sha):
        return False, f"invalid PR_HEAD_SHA {pr_head_sha!r}"
    try:
        ci_text = ci_wf.read_text(encoding="utf-8")
        scope_hash = compute_sqlite_scope_hash(repo_root, ci_text)
        line = format_scope_proof(int(raw_run_id), pr_head_sha, scope_hash)
        out_file = pathlib.Path(proof_out)
        out_file.parent.mkdir(parents=True, exist_ok=True)
        out_file.write_text(line, encoding="ascii")
    except (ReuseError, ci_path_gate.GateError, subprocess.SubprocessError, OSError, ValueError, TypeError) as exc:
        return False, f"scope proof skipped: {exc}"
    return True, f"scope proof written ({scope_hash[:12]})"


def main(argv: list[str] | None = None) -> int:
    _ = argv
    env = dict(os.environ)
    repo_root = pathlib.Path(env.get("REPO_ROOT", ".")).resolve()
    sqlite_wf = pathlib.Path(env.get("SQLITE_WORKFLOW_PATH") or (repo_root / SQLITE_WORKFLOW_PATH))
    ci_wf = pathlib.Path(env.get("CI_WORKFLOW_PATH") or (repo_root / CI_WORKFLOW_PATH))

    skip_all = False
    write_proof = False
    reason = "uninitialized"
    event = env.get("GITHUB_EVENT_NAME", "")
    ref = env.get("GITHUB_REF", "")
    rel_status, rel_reason = evaluate_relevance(env, repo_root)

    if rel_status == "must_run":
        skip_all = False
        reason = f"must run: {rel_reason}"
    elif event == "pull_request":
        if rel_status == "irrelevant":
            skip_all = True
            reason = f"irrelevant PR: {rel_reason}"
        else:
            skip_all = False
            write_proof, proof_note = _write_pr_scope_proof(env, repo_root, ci_wf)
            reason = f"SQLite-relevant PR: {rel_reason}; {proof_note}"
    elif event == "push" and ref == DEFAULT_BRANCH_REF:
        if rel_status == "irrelevant":
            skip_all = True
            reason = f"irrelevant main push: {rel_reason}"
        else:
            token = env.get("GITHUB_TOKEN", "")
            if not token:
                reason = "missing GITHUB_TOKEN"
            else:
                try:
                    sqlite_text = sqlite_wf.read_text(encoding="utf-8")
                    ci_text = ci_wf.read_text(encoding="utf-8")
                    get_json, get_bytes = make_github_client(token)
                    skip_all, reason = evaluate_reuse(
                        env,
                        sqlite_text,
                        ci_text,
                        get_json,
                        check_relevance=lambda _e, _r: (rel_status, rel_reason),
                        repo_root=repo_root,
                        get_bytes=get_bytes,
                    )
                except OSError as exc:
                    reason = f"failed to read workflow file: {exc}"
    else:
        reason = f"not push to {DEFAULT_BRANCH_REF}"

    out_path = env.get("GITHUB_OUTPUT", "")
    if out_path:
        with open(out_path, "a", encoding="utf-8") as fh:
            fh.write(f"skip_all={'true' if skip_all else 'false'}\n")
            fh.write(f"write_proof={'true' if write_proof else 'false'}\n")

    msg = f"sqlite-platforms: {'skip' if skip_all else 'run'} ({reason})"
    print(msg if skip_all else f"::notice title=sqlite-main-reuse::{msg}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
