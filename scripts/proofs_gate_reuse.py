"""Per-job path gating, scope hashing, and `push: main` PR proof reuse for `proofs.yml`.

Design:
- `proofs` (`Lean proof and axiom check`) owns the packages listed in
  `proofs/run_proofs.sh` (`packages=(...)`) and their transitive path-dependency
  closure (via `scripts/ci_path_gate.py`), plus `proofs/**` excluding
  `proofs/sqlite/**`.
- `sqlite-proofs` (`SQLite Lean proof and axiom check`) owns
  `packages/sqlite_verify_core` and its transitive path-dependency closure, plus
  `proofs/sqlite/**`.
- Shared infrastructure triggers both jobs: `.github/workflows/proofs.yml`,
  `scripts/proofs_gate_reuse.py`, `scripts/ci_path_gate.py`, `pion.lock`,
  `PION_REV` changes in `.github/workflows/ci.yml` (ignoring all other lines),
  and canonical root `pion.toml` edits hitting a job's scope (non-canonical
  root `pion.toml` edits fail closed and trigger both jobs).
- Workspace member integrity and bare `--pkg` name uniqueness are verified for
  `proofs`: every member in root `pion.toml` must have a readable manifest with
  `[package].name`, and no non-proof member may share a `[package].name` with
  any `proofs/run_proofs.sh` root package.
- On `pull_request`, a single `proof.txt` artifact records
  `v1 <run_id> <pr_head_sha> <job_id> <scope_hash>` lines for the jobs that
  will execute.
- On `push: main`, invalid/zero `PUSH_BEFORE` or non-single-parent `HEAD` fail
  closed with zero API calls. Single-commit pushes skip unrelated jobs with zero
  API calls. Multi-commit batch pushes check the full `PUSH_BEFORE..HEAD` range
  (locally if available, else via GitHub compare API) for reuse-invalidating
  edits and still allow per-job scope proof reuse. A job is skipped on `main`
  only when its exact `refs/heads/main` caches (`pionc` and full-hash
  `proofs-packages-v4-...`) are warm (backed by a prior successful `push: main`
  run for the same `PION_REV`, `AENEAS_REV`, and `lean-toolchain`) and a
  same-repo, `main`-targeted, first-attempt, green `pull_request` run carries a
  matching `proofs-scope-proof` entry.
- Any error, ambiguity, or budget exhaustion fails closed (`run=true`, exit 0).
"""

from __future__ import annotations

import base64
import hashlib
import http.client
import io
import json
import os
import pathlib
import posixpath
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

_SCRIPTS_DIR = pathlib.Path(__file__).resolve().parent
if str(_SCRIPTS_DIR) not in sys.path:
    sys.path.insert(0, str(_SCRIPTS_DIR))

import ci_path_gate  # noqa: E402

WORKFLOW_PATH = ".github/workflows/proofs.yml"
WORKFLOW_NAME = "proofs.yml"
CI_WORKFLOW_PATH = ".github/workflows/ci.yml"
PION_REPO = "AFK-surf/pion"
PION_LAKE_MANIFEST_PATH = "lean/lake-manifest.json"
RUN_PROOFS_PATH = "proofs/run_proofs.sh"
DEFAULT_BRANCH_REF = "refs/heads/main"
ARTIFACT_NAME = "proofs-scope-proof"
PROOF_FILE_NAME = "proof.txt"
PROOF_VERSION = "v1"
ZERO_SHA = "0" * 40

JOB_SPECS: tuple[tuple[str, str, str, str], ...] = (
    ("proofs", "run_proofs", "Lean proof and axiom check", "proofs/lean-toolchain"),
    (
        "sqlite-proofs",
        "run_sqlite_proofs",
        "SQLite Lean proof and axiom check",
        "proofs/sqlite/lean-toolchain",
    ),
)
JOB_IDS: tuple[str, ...] = tuple(spec[0] for spec in JOB_SPECS)
JOB_OUTPUT_KEYS: dict[str, str] = {jid: out_key for jid, out_key, _, _ in JOB_SPECS}
JOB_NAMES: dict[str, str] = {jid: name for jid, _, name, _ in JOB_SPECS}
JOB_TOOLCHAINS: dict[str, str] = {jid: tc for jid, _, _, tc in JOB_SPECS}

SQLITE_ROOT_PACKAGES: tuple[str, ...] = ("packages/sqlite_verify_core",)

REUSE_INVALIDATING_FILES: frozenset[str] = frozenset({
    WORKFLOW_PATH,
    "scripts/proofs_gate_reuse.py",
    "scripts/ci_path_gate.py",
})

SHARED_INFRA_FILES: frozenset[str] = REUSE_INVALIDATING_FILES | frozenset({"pion.lock"})

AENEAS_ENV_KEYS: tuple[str, ...] = (
    "AENEAS_REV",
    "AENEAS_RELEASE",
    "AENEAS_ARCHIVE_SHA256",
)

FALLBACK_RUN_LIMIT = 15
MAX_ARTIFACT_DOWNLOADS = 5
MAX_COMPARE_COMMITS = 250
MAX_COMPARE_FILES = 300
MAX_REDIRECTS = 5
MAX_ARTIFACT_ZIP_BYTES = 1 * 1024 * 1024
MAX_PROOF_FILE_BYTES = 16 * 1024
MAX_ZIP_ENTRIES = 4
DEFAULT_API_BUDGET_S = 25.0
DEFAULT_REQUEST_TIMEOUT_S = 10.0
MIN_REQUEST_TIMEOUT_S = 0.05

_SHA_RE = re.compile(r"\A[0-9a-f]{40}\Z")
_SHA256_RE = re.compile(r"\A[0-9a-f]{64}\Z")
_REPO_RE = re.compile(r"\A[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+\Z")
_SAFE_TOKEN_RE = re.compile(r"\A[A-Za-z0-9._-]+\Z")
_PKG_NAME_RE = re.compile(r"\A[A-Za-z0-9_-]+\Z")
_POS_INT_RE = re.compile(r"\A[1-9][0-9]*\Z")
_PION_REV_RE = re.compile(r"^  PION_REV: ([0-9a-f]{40})$", re.M)
_PACKAGES_MUTATION_RE = re.compile(r"\bpackages(?:\[[^\n\]]*\])?\+?=")
_PACKAGES_DECL_WRITE_RE = re.compile(
    r"\b(?:declare|typeset|local|readonly|export|unset|printf[ \t]+-v|mapfile|readarray)\b[^\n;|&]*\bpackages\b"
)
_PACKAGES_ARRAY_RE = re.compile(r"\Apackages=\(([^)\n]+)\)[ \t]*\Z")
_JOB_HEADER_RE = re.compile(r"^  ([A-Za-z0-9_-]+):\s*(?:#.*)?$")

class GateReuseError(Exception):
    """Fail-closed error carrying a short diagnostic reason."""


_API_EXCEPTIONS = (
    urllib.error.URLError,
    http.client.HTTPException,
    TimeoutError,
    OSError,
    ValueError,
    KeyError,
    TypeError,
    GateReuseError,
)

ApiGetter = Callable[[str], Any]
BytesDownloader = Callable[[str, int], bytes]
RangeChangedGetter = Callable[[pathlib.Path, str], "list[str] | None"]
ProofPkgInspector = Callable[[pathlib.Path, str, "tuple[str, ...]"], "dict[str, list[str]]"]


class BudgetExceededError(GateReuseError):
    """Raised immediately when the global API time budget is exhausted."""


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


def _extract_job_block(workflow_text: str, job_id: str) -> str:
    """Return the raw YAML text of `jobs.<job_id>` (2-space indented block)."""
    lines = workflow_text.splitlines()
    in_jobs = False
    start: int | None = None
    end = len(lines)
    for idx, line in enumerate(lines):
        if not in_jobs:
            if line.strip() == "jobs:" and not line.startswith(" "):
                in_jobs = True
            continue
        if line and not line[0].isspace() and not line.startswith("#"):
            if start is not None:
                end = idx
            break
        match = _JOB_HEADER_RE.match(line)
        if match:
            if start is not None:
                end = idx
                break
            if match.group(1) == job_id:
                start = idx + 1
    if start is None:
        raise GateReuseError(f"job `{job_id}` not found in {WORKFLOW_PATH}")
    return "\n".join(lines[start:end])


def parse_job_names(workflow_text: str) -> dict[str, str]:
    """Extract literal `jobs.<id>.name` strings for every proof job."""
    out: dict[str, str] = {}
    for job_id in JOB_IDS:
        block = _extract_job_block(workflow_text, job_id)
        found: str | None = None
        for line in block.splitlines():
            if line.startswith("    name:"):
                if found is not None:
                    raise GateReuseError(f"duplicate name for job `{job_id}`")
                name = _unquote_yaml_scalar(line.split(":", 1)[1])
                if not name or "${{" in name:
                    raise GateReuseError(f"job `{job_id}` has missing or dynamic name")
                found = name
        if found is None:
            raise GateReuseError(f"missing name for job `{job_id}`")
        out[job_id] = found
    return out


def parse_job_aeneas_env(workflow_text: str, job_id: str) -> dict[str, str]:
    """Extract and validate AENEAS_* env vars from `jobs.<job_id>.env`."""
    block = _extract_job_block(workflow_text, job_id)
    lines = block.splitlines()
    env_start: int | None = None
    for idx, line in enumerate(lines):
        if line == "    env:" or line.startswith("    env: #"):
            if env_start is not None:
                raise GateReuseError(f"duplicate env block in job `{job_id}`")
            env_start = idx + 1
    if env_start is None:
        raise GateReuseError(f"missing env block in job `{job_id}`")

    env_map: dict[str, str] = {}
    for line in lines[env_start:]:
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        indent = len(line) - len(line.lstrip(" "))
        if indent < 6:
            break
        if indent != 6 or ":" not in stripped:
            continue
        key, raw_val = stripped.split(":", 1)
        key = key.strip()
        if key in AENEAS_ENV_KEYS:
            if key in env_map:
                raise GateReuseError(f"duplicate `{key}` in job `{job_id}` env")
            env_map[key] = _unquote_yaml_scalar(raw_val)

    missing = [k for k in AENEAS_ENV_KEYS if not env_map.get(k)]
    if missing:
        raise GateReuseError(f"job `{job_id}` missing env var(s): {', '.join(missing)}")
    if not _SHA_RE.fullmatch(env_map["AENEAS_REV"]):
        raise GateReuseError(f"job `{job_id}` has invalid AENEAS_REV")
    if "${{" in env_map["AENEAS_RELEASE"] or not _SAFE_TOKEN_RE.fullmatch(env_map["AENEAS_RELEASE"]):
        raise GateReuseError(f"job `{job_id}` has invalid AENEAS_RELEASE")
    if not _SHA256_RE.fullmatch(env_map["AENEAS_ARCHIVE_SHA256"]):
        raise GateReuseError(f"job `{job_id}` has invalid AENEAS_ARCHIVE_SHA256")
    return {k: env_map[k] for k in AENEAS_ENV_KEYS}


def parse_pion_rev(ci_workflow_text: str) -> str:
    matches = _PION_REV_RE.findall(ci_workflow_text)
    if len(matches) != 1:
        raise GateReuseError(f"expected exactly 1 PION_REV in {CI_WORKFLOW_PATH}, found {len(matches)}")
    return matches[0]


def _strip_shell_comments(script_text: str) -> str:
    """Strip full-line and inline shell `#` comments outside quotes."""
    out_lines: list[str] = []
    for line in script_text.splitlines():
        in_sq = False
        in_dq = False
        escaped = False
        cut: int | None = None
        for idx, ch in enumerate(line):
            if escaped:
                escaped = False
                continue
            if ch == "\\" and not in_sq:
                escaped = True
                continue
            if ch == "'" and not in_dq:
                in_sq = not in_sq
                continue
            if ch == '"' and not in_sq:
                in_dq = not in_dq
                continue
            if ch == "#" and not in_sq and not in_dq and (idx == 0 or line[idx - 1].isspace() or line[idx - 1] in ";|&()"):
                cut = idx
                break
        out_lines.append(line if cut is None else line[:cut])
    return "\n".join(out_lines)


def parse_proof_packages(repo_root: pathlib.Path, script_text: str | None = None) -> tuple[str, ...]:
    """Parse `packages=(...)` from `proofs/run_proofs.sh` and reject any mutation."""
    if script_text is None:
        script_path = repo_root / RUN_PROOFS_PATH
        try:
            script_text = script_path.read_text(encoding="utf-8")
        except OSError as exc:
            raise GateReuseError(f"failed to read {RUN_PROOFS_PATH}: {exc}") from exc
    stripped = _strip_shell_comments(script_text)
    if _PACKAGES_DECL_WRITE_RE.search(stripped):
        raise GateReuseError(f"unsupported packages declaration/write in {RUN_PROOFS_PATH}")
    mut_matches = list(_PACKAGES_MUTATION_RE.finditer(stripped))
    if len(mut_matches) != 1:
        raise GateReuseError(
            f"expected exactly 1 packages= assignment in {RUN_PROOFS_PATH}, found {len(mut_matches)}"
        )
    hit = mut_matches[0]
    line_start = stripped.rfind("\n", 0, hit.start()) + 1
    line_end = stripped.find("\n", hit.end())
    if line_end == -1:
        line_end = len(stripped)
    decl_line = stripped[line_start:line_end]
    match = _PACKAGES_ARRAY_RE.fullmatch(decl_line)
    if match is None:
        raise GateReuseError(f"unsupported packages assignment in {RUN_PROOFS_PATH}: {decl_line!r}")
    names = match.group(1).split()
    if not names:
        raise GateReuseError(f"empty packages=(...) array in {RUN_PROOFS_PATH}")
    seen: set[str] = set()
    pkgs: list[str] = []
    for name in names:
        if not _PKG_NAME_RE.fullmatch(name):
            raise GateReuseError(f"invalid package name `{name}` in {RUN_PROOFS_PATH}")
        if name in seen:
            raise GateReuseError(f"duplicate package name `{name}` in {RUN_PROOFS_PATH}")
        seen.add(name)
        pkgs.append(f"packages/{name}")
    return tuple(pkgs)


def _is_sqlite_proof_path(path: str) -> bool:
    norm = ci_path_gate._normalize_repo_path(path).rstrip("/")
    return norm == "proofs/sqlite" or norm.startswith("proofs/sqlite/")


def _is_non_sqlite_proof_path(path: str) -> bool:
    norm = ci_path_gate._normalize_repo_path(path).rstrip("/")
    return (norm == "proofs" or norm.startswith("proofs/")) and not _is_sqlite_proof_path(norm)


def compute_job_closures(repo_root: pathlib.Path) -> dict[str, set[str]]:
    """Compute transitive path-dependency closures for both proof jobs."""
    proof_roots = parse_proof_packages(repo_root)
    return {
        "proofs": ci_path_gate._union_closures(repo_root, proof_roots),
        "sqlite-proofs": ci_path_gate._union_closures(repo_root, SQLITE_ROOT_PACKAGES),
    }


def inspect_proof_pkg_names(
    repo_root: pathlib.Path,
    manifest_text: str,
    proof_root_dirs: tuple[str, ...],
) -> dict[str, list[str]]:
    """Validate all workspace member manifests and bare `--pkg` name uniqueness for `proofs`.

    Returns `{bare_pkg_name: sorted_member_dirs}` for the `proofs` root packages.
    Raises `GateReuseError` if root `pion.toml` is non-canonical, any member
    manifest is missing/unparseable/lacks `[package].name`, or any member collides
    with a `proofs` root package name.
    """
    parsed = ci_path_gate._parse_canonical_root_manifest(manifest_text)
    if parsed is None:
        raise GateReuseError("non-canonical root pion.toml")
    members, _, _ = parsed

    resolved_root = repo_root.resolve()
    name_to_dirs: dict[str, list[str]] = {}
    for member in sorted(members):
        pkg_manifest = repo_root / member / "pion.toml"
        try:
            resolved_manifest = pkg_manifest.resolve(strict=True)
            if not resolved_manifest.is_relative_to(resolved_root) or not resolved_manifest.is_file():
                raise GateReuseError(f"member manifest escapes repo root or is not a file: `{member}/pion.toml`")
            doc = tomllib.loads(resolved_manifest.read_text(encoding="utf-8"))
        except GateReuseError:
            raise
        except (OSError, UnicodeDecodeError, tomllib.TOMLDecodeError) as exc:
            raise GateReuseError(f"invalid or missing member manifest `{member}/pion.toml`: {exc}") from exc
        pkg_tbl = doc.get("package") if isinstance(doc, dict) else None
        pkg_name = pkg_tbl.get("name") if isinstance(pkg_tbl, dict) else None
        if not isinstance(pkg_name, str) or not pkg_name:
            raise GateReuseError(f"missing [package].name in `{member}/pion.toml`")
        name_to_dirs.setdefault(pkg_name, []).append(member)

    out: dict[str, list[str]] = {}
    for root_dir in proof_root_dirs:
        norm_dir = ci_path_gate._normalize_repo_path(root_dir).rstrip("/")
        bare_name = posixpath.basename(norm_dir)
        dirs = sorted(name_to_dirs.get(bare_name, []))
        if dirs != [norm_dir]:
            raise GateReuseError(
                f"proofs package `{bare_name}` member mapping mismatch/collision: expected [{norm_dir}], got {dirs}"
            )
        out[bare_name] = dirs
    return dict(sorted(out.items()))


def _path_matches_job(job_id: str, raw_path: str, closure: set[str]) -> bool:
    norm = ci_path_gate._normalize_repo_path(raw_path).rstrip("/")
    if not norm:
        return False
    if norm in SHARED_INFRA_FILES:
        return True
    if job_id == "proofs":
        return _is_non_sqlite_proof_path(norm) or ci_path_gate._matches_any([norm], closure)
    if job_id == "sqlite-proofs":
        return _is_sqlite_proof_path(norm) or ci_path_gate._matches_any([norm], closure)
    raise ValueError(f"unknown job_id: {job_id}")


def _manifest_target_matches_job(job_id: str, target: str, closure: set[str]) -> bool:
    norm = ci_path_gate._normalize_repo_path(target).rstrip("/")
    if not norm:
        return False
    if ci_path_gate._matches_any_or_parent([norm], closure | set(SHARED_INFRA_FILES)):
        return True
    if job_id == "proofs":
        return _is_non_sqlite_proof_path(norm)
    if job_id == "sqlite-proofs":
        return ci_path_gate._matches_any_or_parent([norm], {"proofs/sqlite"})
    raise ValueError(f"unknown job_id: {job_id}")


def _git_head_parents(repo_root: pathlib.Path) -> list[str]:
    proc = subprocess.run(
        ["git", "-C", str(repo_root), "rev-list", "--parents", "-n", "1", "HEAD"],
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        raise GateReuseError(f"failed to inspect HEAD parents (rc={proc.returncode})")
    parts = proc.stdout.strip().split()
    if not parts or not _SHA_RE.fullmatch(parts[0]):
        raise GateReuseError("malformed rev-list --parents output")
    parents = parts[1:]
    for sha in parents:
        if not _SHA_RE.fullmatch(sha):
            raise GateReuseError(f"invalid parent sha `{sha}`")
    return parents


def _git_show_file_bytes(repo_root: pathlib.Path, rev: str, path: str) -> bytes:
    proc = subprocess.run(
        ["git", "-C", str(repo_root), "show", f"{rev}:{path}"],
        capture_output=True,
    )
    if proc.returncode != 0:
        stderr = proc.stderr.decode("utf-8", errors="replace").strip()
        raise GateReuseError(f"git show {rev}:{path} failed (rc={proc.returncode}): {stderr[:120]}")
    return proc.stdout


def _git_range_changed_files(repo_root: pathlib.Path, base_sha: str) -> list[str] | None:
    """Return changed paths in `base_sha..HEAD` if `base_sha` exists locally, else `None`."""
    verify = subprocess.run(
        ["git", "-C", str(repo_root), "rev-parse", "--verify", f"{base_sha}^{{commit}}"],
        capture_output=True,
        text=True,
    )
    if verify.returncode != 0:
        return None
    diff = subprocess.run(
        ["git", "-C", str(repo_root), "diff", "--no-renames", "--name-only", "-z", base_sha, "HEAD"],
        capture_output=True,
    )
    if diff.returncode != 0:
        stderr = diff.stderr.decode("utf-8", errors="replace").strip()
        raise GateReuseError(f"git diff {base_sha}..HEAD failed (rc={diff.returncode}): {stderr[:120]}")
    raw = diff.stdout.decode("utf-8", errors="surrogateescape")
    return [entry for entry in raw.split("\0") if entry]


def _git_ls_tree(repo_root: pathlib.Path, rev: str = "HEAD") -> list[tuple[str, str, str, str]]:
    proc = subprocess.run(
        ["git", "-C", str(repo_root), "ls-tree", "-r", "-z", rev],
        capture_output=True,
    )
    if proc.returncode != 0:
        stderr = proc.stderr.decode("utf-8", errors="replace").strip()
        raise GateReuseError(f"git ls-tree {rev} failed (rc={proc.returncode}): {stderr[:120]}")
    entries: list[tuple[str, str, str, str]] = []
    for raw_entry in proc.stdout.split(b"\0"):
        if not raw_entry:
            continue
        try:
            text = raw_entry.decode("utf-8")
        except UnicodeDecodeError as exc:
            raise GateReuseError(f"non-UTF-8 path in git tree {rev}: {exc}") from exc
        if "\t" not in text:
            raise GateReuseError("malformed git ls-tree entry")
        meta, path = text.split("\t", 1)
        meta_parts = meta.split(" ")
        if len(meta_parts) != 3 or not _SHA_RE.fullmatch(meta_parts[2]):
            raise GateReuseError(f"malformed git ls-tree metadata: {meta!r}")
        entries.append((meta_parts[0], meta_parts[1], meta_parts[2], path))
    return entries


def project_root_manifest(job_id: str, manifest_text: str, closure: set[str]) -> dict[str, Any]:
    """Build a canonical root `pion.toml` projection for `job_id`; fail closed if non-canonical."""
    parsed = ci_path_gate._parse_canonical_root_manifest(manifest_text)
    if parsed is None:
        raise GateReuseError("non-canonical root pion.toml")
    members, deps, registry_url = parsed
    rel_members = sorted(m for m in members if _manifest_target_matches_job(job_id, m, closure))
    rel_deps = sorted(
        [key, path]
        for key, path in deps.items()
        if _manifest_target_matches_job(job_id, path, closure)
    )
    return {
        "members": rel_members,
        "deps": rel_deps,
        "registry_url": registry_url,
    }


def compute_scope_hash(
    job_id: str,
    closure: set[str],
    tree_entries: list[tuple[str, str, str, str]],
    pion_rev: str,
    aeneas_env: dict[str, str],
    root_manifest_text: str,
    *,
    proof_pkg_members: dict[str, list[str]] | None = None,
) -> str:
    """Compute a 64-char SHA-256 scope hash for `job_id`."""
    if not _SHA_RE.fullmatch(pion_rev):
        raise GateReuseError(f"invalid PION_REV `{pion_rev}`")
    manifest_proj = project_root_manifest(job_id, root_manifest_text, closure)
    scoped_tree = sorted(
        [mode, obj_type, obj_sha, ci_path_gate._normalize_repo_path(path)]
        for mode, obj_type, obj_sha, path in tree_entries
        if _path_matches_job(job_id, path, closure)
    )
    payload: dict[str, Any] = {
        "version": PROOF_VERSION,
        "job_id": job_id,
        "pion_rev": pion_rev,
        "aeneas": {k: aeneas_env[k] for k in AENEAS_ENV_KEYS},
        "root_manifest": manifest_proj,
        "tree": scoped_tree,
    }
    if job_id == "proofs":
        if proof_pkg_members is None:
            raise GateReuseError("missing proof_pkg_members projection for proofs scope hash")
        payload["proof_pkg_members"] = proof_pkg_members
    encoded = json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


def compute_lean_cache_hash(toolchain_bytes: bytes, lake_manifest_bytes: bytes) -> str:
    """Match GitHub Actions `hashFiles(tc_path, '.proof-deps/pion/lean/lake-manifest.json')`."""
    return hashlib.sha256(
        hashlib.sha256(toolchain_bytes).digest() + hashlib.sha256(lake_manifest_bytes).digest()
    ).hexdigest()


def format_proof_line(run_id: str, pr_head_sha: str, job_id: str, scope_hash: str) -> str:
    if not _POS_INT_RE.fullmatch(run_id):
        raise GateReuseError(f"invalid run_id `{run_id}`")
    if not _SHA_RE.fullmatch(pr_head_sha):
        raise GateReuseError(f"invalid pr_head_sha `{pr_head_sha}`")
    if job_id not in JOB_IDS:
        raise GateReuseError(f"invalid job_id `{job_id}`")
    if not _SHA256_RE.fullmatch(scope_hash):
        raise GateReuseError(f"invalid scope_hash `{scope_hash}`")
    return f"{PROOF_VERSION} {run_id} {pr_head_sha} {job_id} {scope_hash}"


def parse_proof_text(text: str) -> dict[str, tuple[int, str, str]]:
    """Strictly parse `proof.txt` into `{job_id: (run_id, pr_head_sha, scope_hash)}`."""
    if "\r" in text:
        raise GateReuseError("proof file contains CR characters")
    if len(text.encode("utf-8")) > MAX_PROOF_FILE_BYTES:
        raise GateReuseError("proof file exceeds size cap")
    out: dict[str, tuple[int, str, str]] = {}
    lines = [line for line in text.split("\n") if line != ""]
    if not lines:
        raise GateReuseError("proof file is empty")
    for line in lines:
        parts = line.split(" ")
        if len(parts) != 5 or parts[0] != PROOF_VERSION:
            raise GateReuseError(f"malformed proof line: {line[:80]!r}")
        _, run_id_raw, pr_head_sha, job_id, scope_hash = parts
        if not _POS_INT_RE.fullmatch(run_id_raw):
            raise GateReuseError("invalid run_id in proof line")
        if not _SHA_RE.fullmatch(pr_head_sha):
            raise GateReuseError("invalid pr_head_sha in proof line")
        if job_id not in JOB_IDS:
            raise GateReuseError("unknown job_id in proof line")
        if not _SHA256_RE.fullmatch(scope_hash):
            raise GateReuseError("invalid scope_hash in proof line")
        if job_id in out:
            raise GateReuseError(f"duplicate job_id `{job_id}` in proof file")
        out[job_id] = (int(run_id_raw), pr_head_sha, scope_hash)
    return out


def parse_proof_artifact_zip(data: bytes) -> dict[str, tuple[int, str, str]]:
    """Safely parse a `proofs-scope-proof` zip in memory without extracting to disk."""
    if len(data) > MAX_ARTIFACT_ZIP_BYTES:
        raise GateReuseError("artifact zip exceeds compressed size cap")
    try:
        zf = zipfile.ZipFile(io.BytesIO(data), "r")
    except (zipfile.BadZipFile, OSError, ValueError) as exc:
        raise GateReuseError(f"invalid artifact zip: {exc}") from exc

    with zf:
        infos = zf.infolist()
        if not infos or len(infos) > MAX_ZIP_ENTRIES:
            raise GateReuseError(f"unexpected zip entry count: {len(infos)}")
        total_uncompressed = 0
        matched: list[zipfile.ZipInfo] = []
        for info in infos:
            name = info.filename
            if (
                not name
                or "\0" in name
                or "\\" in name
                or name.startswith("/")
                or ":" in name
            ):
                raise GateReuseError(f"unsafe zip member name: {name!r}")
            parts = posixpath.normpath(name).split("/")
            if any(p in ("..", "") for p in name.split("/")) or any(p == ".." for p in parts):
                raise GateReuseError(f"zip path traversal rejected: {name!r}")
            mode = info.external_attr >> 16
            if stat.S_ISLNK(mode):
                raise GateReuseError("zip symlink member rejected")
            if info.flag_bits & 0x1:
                raise GateReuseError("encrypted zip member rejected")
            if info.file_size < 0 or info.file_size > MAX_PROOF_FILE_BYTES:
                raise GateReuseError("zip member exceeds uncompressed size cap")
            total_uncompressed += info.file_size
            if total_uncompressed > MAX_PROOF_FILE_BYTES:
                raise GateReuseError("zip total uncompressed size exceeds cap")
            if name != PROOF_FILE_NAME:
                raise GateReuseError(f"unexpected zip member `{name}`")
            matched.append(info)
        if len(matched) != 1:
            raise GateReuseError(f"expected 1 `{PROOF_FILE_NAME}` entry, found {len(matched)}")
        with zf.open(matched[0], "r") as member:
            raw = member.read(MAX_PROOF_FILE_BYTES + 1)
        if len(raw) > MAX_PROOF_FILE_BYTES:
            raise GateReuseError("proof file stream exceeds uncompressed size cap")
    try:
        text = raw.decode("utf-8")
    except UnicodeDecodeError as exc:
        raise GateReuseError(f"proof file is not valid UTF-8: {exc}") from exc
    return parse_proof_text(text)


def _validate_https_url(
    url: str,
    *,
    require_host: str | None = None,
    path_prefix: str | None = None,
) -> urllib.parse.ParseResult:
    parsed = urllib.parse.urlparse(url)
    if parsed.scheme.lower() != "https" or not parsed.hostname:
        raise GateReuseError(f"blocked non-https URL scheme: {parsed.scheme!r}")
    if parsed.username is not None or parsed.password is not None:
        raise GateReuseError("blocked URL containing credentials")
    if require_host is not None and parsed.hostname.lower() != require_host.lower():
        raise GateReuseError(f"unexpected host {parsed.hostname!r}")
    if path_prefix is not None and not parsed.path.startswith(path_prefix):
        raise GateReuseError(f"unexpected URL path prefix: {parsed.path[:80]!r}")
    return parsed


def _origin(parsed: urllib.parse.ParseResult) -> tuple[str, int]:
    return ((parsed.hostname or "").lower(), parsed.port or 443)


class _SafeHttpsRedirectHandler(urllib.request.HTTPRedirectHandler):
    """Allow HTTPS-only redirects and strip auth headers on cross-origin hops."""

    def __init__(self, max_redirects: int = MAX_REDIRECTS) -> None:
        super().__init__()
        self._max_redirects = max_redirects

    def redirect_request(
        self,
        req: urllib.request.Request,
        fp: Any,
        code: int,
        msg: str,
        headers: Any,
        newurl: str,
    ) -> urllib.request.Request | None:
        if code not in (301, 302, 303, 307, 308):
            raise urllib.error.HTTPError(req.full_url, code, msg, headers, fp)
        resolved = urllib.parse.urljoin(req.full_url, newurl)
        old_parsed = _validate_https_url(req.full_url)
        new_parsed = _validate_https_url(resolved)
        hops = getattr(req, "_proofs_redirect_hops", 0)
        if hops >= self._max_redirects:
            raise GateReuseError(f"too many redirects (>{self._max_redirects})")

        new_req = super().redirect_request(req, fp, code, msg, headers, resolved)
        if new_req is None:
            return None
        setattr(new_req, "_proofs_redirect_hops", hops + 1)

        if _origin(new_parsed) != _origin(old_parsed):
            for hdr_map in (new_req.headers, new_req.unredirected_hdrs):
                for key in list(hdr_map.keys()):
                    if key.lower() in ("authorization", "cookie"):
                        del hdr_map[key]
        return new_req


def make_github_client(
    token: str,
    timeout_s: float = DEFAULT_REQUEST_TIMEOUT_S,
    budget_s: float = DEFAULT_API_BUDGET_S,
    clock: Callable[[], float] = time.monotonic,
    opener: Callable[..., Any] | None = None,
) -> tuple[ApiGetter, BytesDownloader]:
    deadline = clock() + budget_s
    if opener is None:
        url_opener = urllib.request.build_opener(_SafeHttpsRedirectHandler()).open
    else:
        url_opener = opener

    def _remaining_timeout() -> float:
        remaining = deadline - clock()
        if remaining <= 0:
            raise BudgetExceededError("API request budget exhausted")
        return max(MIN_REQUEST_TIMEOUT_S, min(timeout_s, remaining))

    def _check_deadline_after_read() -> None:
        if deadline - clock() <= 0:
            raise BudgetExceededError("API request budget exhausted")

    def get_json(path: str) -> Any:
        url = f"https://api.github.com/{path.lstrip('/')}"
        _validate_https_url(url, require_host="api.github.com")
        req = urllib.request.Request(
            url,
            headers={
                "Accept": "application/vnd.github+json",
                "Authorization": f"Bearer {token}",
                "X-GitHub-Api-Version": "2022-11-28",
                "User-Agent": "pion-packages-proofs-gate-reuse",
            },
        )
        with url_opener(req, timeout=_remaining_timeout()) as resp:
            raw = resp.read()
        _check_deadline_after_read()
        return json.loads(raw.decode("utf-8"))

    def download_bytes(url: str, max_bytes: int) -> bytes:
        _validate_https_url(url)
        req = urllib.request.Request(
            url,
            headers={
                "Accept": "application/vnd.github+json",
                "Authorization": f"Bearer {token}",
                "X-GitHub-Api-Version": "2022-11-28",
                "User-Agent": "pion-packages-proofs-gate-reuse",
            },
        )
        with url_opener(req, timeout=_remaining_timeout()) as resp:
            raw_len = resp.headers.get("Content-Length") if hasattr(resp, "headers") and resp.headers else None
            if raw_len is not None and raw_len.strip().isdigit() and int(raw_len.strip()) > max_bytes:
                raise GateReuseError("artifact download Content-Length exceeds cap")
            data = resp.read(max_bytes + 1)
        _check_deadline_after_read()
        if len(data) > max_bytes:
            raise GateReuseError("artifact download exceeds size cap")
        return data

    return get_json, download_bytes


def evaluate_diff_relevance(
    repo_root: pathlib.Path,
    closures: dict[str, set[str]],
    get_changed_files: Callable[[pathlib.Path], list[str]] = ci_path_gate._git_changed_files,
    get_file_at_rev: Callable[[pathlib.Path, str, str], str] = ci_path_gate._git_show_file,
) -> tuple[dict[str, bool], dict[str, str], bool]:
    """Evaluate per-job relevance on `HEAD^1..HEAD`.

    Returns `(needed, reasons, reuse_invalidated)`. Raises `GateReuseError` or
    `ci_path_gate.GateError` when fail-closed fallback to both jobs is required.
    """
    changed = get_changed_files(repo_root)
    norm_changed = [ci_path_gate._normalize_repo_path(p) for p in changed]
    reuse_invalidated = any(p in REUSE_INVALIDATING_FILES for p in norm_changed)

    pion_rev_changed = False
    if CI_WORKFLOW_PATH in norm_changed:
        before_ci = get_file_at_rev(repo_root, "HEAD^1", CI_WORKFLOW_PATH)
        after_ci = get_file_at_rev(repo_root, "HEAD", CI_WORKFLOW_PATH)
        pion_rev_changed = parse_pion_rev(before_ci) != parse_pion_rev(after_ci)

    manifest_targets: list[str] = []
    if ci_path_gate.ROOT_MANIFEST_PATH in norm_changed:
        before_toml = get_file_at_rev(repo_root, "HEAD^1", ci_path_gate.ROOT_MANIFEST_PATH)
        after_toml = get_file_at_rev(repo_root, "HEAD", ci_path_gate.ROOT_MANIFEST_PATH)
        parsed_targets = ci_path_gate.changed_root_manifest_targets(before_toml, after_toml)
        if parsed_targets is None:
            raise GateReuseError("non-canonical or global root pion.toml change")
        manifest_targets = sorted(parsed_targets)

    non_special = [
        p
        for p in norm_changed
        if p != CI_WORKFLOW_PATH and p != ci_path_gate.ROOT_MANIFEST_PATH
    ]

    needed: dict[str, bool] = {}
    reasons: dict[str, str] = {}
    for job_id in JOB_IDS:
        closure = closures[job_id]
        if pion_rev_changed:
            needed[job_id] = True
            reasons[job_id] = f"PION_REV changed in {CI_WORKFLOW_PATH}"
            continue
        matched_path = next((p for p in non_special if _path_matches_job(job_id, p, closure)), None)
        if matched_path is not None:
            needed[job_id] = True
            reasons[job_id] = f"matched {matched_path}"
            continue
        if any(_manifest_target_matches_job(job_id, t, closure) for t in manifest_targets):
            needed[job_id] = True
            reasons[job_id] = "root pion.toml change touched job scope"
            continue
        needed[job_id] = False
        reasons[job_id] = "no matching paths changed"

    return needed, reasons, reuse_invalidated


def _range_invalidates_reuse(changed_paths: list[str]) -> bool:
    return any(ci_path_gate._normalize_repo_path(p) in REUSE_INVALIDATING_FILES for p in changed_paths)


def _compare_api_invalidates_reuse(
    get_json: ApiGetter,
    repo: str,
    push_before: str,
    head_sha: str,
) -> tuple[bool, str]:
    doc = get_json(f"repos/{repo}/compare/{push_before}...{head_sha}")
    if not isinstance(doc, dict):
        return True, "malformed compare API response"
    if doc.get("status") != "ahead":
        return True, f"compare status={doc.get('status')!r} (expected 'ahead')"
    total_commits = doc.get("total_commits")
    if type(total_commits) is not int or not (1 <= total_commits <= MAX_COMPARE_COMMITS):
        return True, f"compare total_commits={total_commits!r} out of bounds (1..{MAX_COMPARE_COMMITS})"
    files = doc.get("files")
    if not isinstance(files, list) or len(files) >= MAX_COMPARE_FILES:
        return True, f"compare files list missing or truncated (limit {MAX_COMPARE_FILES})"
    changed: list[str] = []
    for entry in files:
        if not isinstance(entry, dict) or not isinstance(entry.get("filename"), str):
            return True, "malformed file entry in compare API response"
        changed.append(entry["filename"])
        prev_name = entry.get("previous_filename")
        if isinstance(prev_name, str) and prev_name:
            changed.append(prev_name)
    if _range_invalidates_reuse(changed):
        return True, "reuse-invalidating workflow/gate script changed in PUSH_BEFORE..HEAD"
    return False, ""


def _cache_exists(
    repo: str,
    exact_key: str,
    get_json: ApiGetter,
    memo: dict[str, tuple[bool, str]],
) -> tuple[bool, str]:
    if exact_key in memo:
        return memo[exact_key]
    query = urllib.parse.urlencode({"key": exact_key, "ref": DEFAULT_BRANCH_REF, "per_page": 100})
    data = get_json(f"repos/{repo}/actions/caches?{query}")
    if not isinstance(data, dict):
        raise GateReuseError(f"malformed cache response for `{exact_key}`")
    entries = data.get("actions_caches")
    total = data.get("total_count")
    if not isinstance(entries, list) or type(total) is not int:
        raise GateReuseError(f"missing fields in cache response for `{exact_key}`")
    for entry in entries:
        if not isinstance(entry, dict):
            continue
        if (
            entry.get("key") == exact_key
            and entry.get("ref") == DEFAULT_BRANCH_REF
            and type(entry.get("size_in_bytes")) is int
            and entry["size_in_bytes"] > 0
        ):
            res = (True, f"cache warm ({exact_key[:80]})")
            memo[exact_key] = res
            return res
    if total > len(entries):
        res = (False, f"cache lookup truncated ({len(entries)}/{total}) for `{exact_key}`")
    else:
        res = (False, f"cache cold on {DEFAULT_BRANCH_REF} for `{exact_key}`")
    memo[exact_key] = res
    return res


def _fetch_repo_bytes_at_ref(
    get_json: ApiGetter,
    repo_full_name: str,
    ref: str,
    path: str,
    memo: dict[tuple[str, str, str], bytes],
) -> bytes:
    cache_key = (repo_full_name, ref, path)
    if cache_key in memo:
        return memo[cache_key]
    doc = get_json(f"repos/{repo_full_name}/contents/{path}?ref={urllib.parse.quote(ref, safe='')}")
    if not isinstance(doc, dict) or doc.get("encoding") != "base64" or not isinstance(doc.get("content"), str):
        raise GateReuseError(f"malformed contents response for {repo_full_name}:{path} at {ref}")
    raw = base64.b64decode(doc["content"])
    memo[cache_key] = raw
    return raw


def _fetch_repo_text_at_ref(
    get_json: ApiGetter,
    repo_full_name: str,
    ref: str,
    path: str,
    memo: dict[tuple[str, str, str], bytes],
) -> str:
    return _fetch_repo_bytes_at_ref(get_json, repo_full_name, ref, path, memo).decode("utf-8")


def _fetch_run_jobs(
    get_json: ApiGetter,
    repo: str,
    run_id: int,
    memo: dict[int, list[dict[str, Any]]],
) -> list[dict[str, Any]]:
    if run_id in memo:
        return memo[run_id]
    data = get_json(f"repos/{repo}/actions/runs/{run_id}/jobs?per_page=100")
    if not isinstance(data, dict):
        raise GateReuseError(f"malformed jobs response for run {run_id}")
    jobs = data.get("jobs")
    total = data.get("total_count")
    if not isinstance(jobs, list) or type(total) is not int:
        raise GateReuseError(f"missing fields in jobs response for run {run_id}")
    if total > len(jobs):
        raise GateReuseError(f"jobs list truncated ({len(jobs)}/{total}) for run {run_id}")
    parsed = [j for j in jobs if isinstance(j, dict)]
    memo[run_id] = parsed
    return parsed


def _job_succeeded(
    jobs: list[dict[str, Any]],
    job_name: str,
    expected_sha: str,
    require_attempt_one: bool,
) -> bool:
    matched = [j for j in jobs if j.get("name") == job_name]
    if len(matched) != 1:
        return False
    job = matched[0]
    if job.get("status") != "completed" or job.get("conclusion") != "success":
        return False
    if job.get("head_sha") != expected_sha:
        return False
    if require_attempt_one and not _is_exact_int(job.get("run_attempt"), 1):
        return False
    return True


def _check_job_cache_warm(
    job_id: str,
    repo: str,
    sha: str,
    current_run_id: int | None,
    runner_os: str,
    runner_arch: str,
    pion_rev: str,
    aeneas_rev: str,
    toolchain_bytes: bytes,
    get_json: ApiGetter,
    cache_memo: dict[str, tuple[bool, str]],
    jobs_memo: dict[int, list[dict[str, Any]]],
    bytes_memo: dict[tuple[str, str, str], bytes],
    push_runs_holder: dict[str, list[dict[str, Any]]],
) -> tuple[bool, str]:
    pionc_key = f"pionc-{runner_os}-{runner_arch}-{pion_rev}-v1"
    ok_pionc, why_pionc = _cache_exists(repo, pionc_key, get_json, cache_memo)
    if not ok_pionc:
        return False, why_pionc

    try:
        lake_manifest_bytes = _fetch_repo_bytes_at_ref(
            get_json,
            PION_REPO,
            pion_rev,
            PION_LAKE_MANIFEST_PATH,
            bytes_memo,
        )
    except BudgetExceededError:
        raise
    except _API_EXCEPTIONS as exc:
        return False, f"cache cold: failed to fetch {PION_REPO}@{pion_rev[:8]}:{PION_LAKE_MANIFEST_PATH}: {exc}"

    lean_hash = compute_lean_cache_hash(toolchain_bytes, lake_manifest_bytes)
    lean_key = f"proofs-packages-v4-{runner_os}-{runner_arch}-{aeneas_rev}-{lean_hash}"
    ok_lean, why_lean = _cache_exists(repo, lean_key, get_json, cache_memo)
    if not ok_lean:
        return False, why_lean

    if "runs" not in push_runs_holder:
        query = urllib.parse.urlencode(
            {"event": "push", "branch": "main", "status": "success", "per_page": 20}
        )
        data = get_json(f"repos/{repo}/actions/workflows/{WORKFLOW_NAME}/runs?{query}")
        if not isinstance(data, dict) or not isinstance(data.get("workflow_runs"), list):
            return False, "malformed push workflow_runs response"
        push_runs_holder["runs"] = [r for r in data["workflow_runs"] if isinstance(r, dict)]

    job_name = JOB_NAMES[job_id]
    tc_path = JOB_TOOLCHAINS[job_id]
    for run in push_runs_holder["runs"]:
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
            or run.get("path") != WORKFLOW_PATH
        ):
            continue
        try:
            jobs = _fetch_run_jobs(get_json, repo, rid, jobs_memo)
            if not _job_succeeded(jobs, job_name, rsha, require_attempt_one=False):
                continue
            prev_ci = _fetch_repo_text_at_ref(get_json, repo, rsha, CI_WORKFLOW_PATH, bytes_memo)
            if parse_pion_rev(prev_ci) != pion_rev:
                continue
            prev_tc = _fetch_repo_bytes_at_ref(get_json, repo, rsha, tc_path, bytes_memo)
            if prev_tc != toolchain_bytes:
                continue
            prev_wf = _fetch_repo_text_at_ref(get_json, repo, rsha, WORKFLOW_PATH, bytes_memo)
            if parse_job_aeneas_env(prev_wf, job_id)["AENEAS_REV"] != aeneas_rev:
                continue
        except BudgetExceededError:
            raise
        except _API_EXCEPTIONS:
            continue
        return True, f"main caches warm (push run {rid}, exact keys, same PION_REV/AENEAS_REV/lean-toolchain)"

    return False, f"no prior push:main run warmed `{job_id}` for PION_REV {pion_rev[:8]} and current lean-toolchain"


def _run_matches_main_pr(
    run: dict[str, Any],
    rsha: str,
    expected_pr_num: int | None,
) -> bool:
    prs = run.get("pull_requests")
    if not isinstance(prs, list) or not prs:
        return False
    for pr in prs:
        if not isinstance(pr, dict):
            continue
        pr_num = pr.get("number")
        if type(pr_num) is not int:
            continue
        if expected_pr_num is not None and pr_num != expected_pr_num:
            continue
        base = pr.get("base")
        head = pr.get("head")
        if (
            isinstance(base, dict)
            and base.get("ref") == "main"
            and isinstance(head, dict)
            and head.get("sha") == rsha
        ):
            return True
    return False


def _filter_same_repo_pr_runs(
    runs: list[Any],
    repo: str,
    expected_head_sha: str | None = None,
    expected_pr_num: int | None = None,
) -> list[dict[str, Any]]:
    out: list[dict[str, Any]] = []
    for run in runs:
        if not isinstance(run, dict):
            continue
        rid = run.get("id")
        rsha = run.get("head_sha")
        head_repo = run.get("head_repository")
        if (
            type(rid) is not int
            or not isinstance(rsha, str)
            or not _SHA_RE.fullmatch(rsha)
            or (expected_head_sha is not None and rsha != expected_head_sha)
            or not isinstance(head_repo, dict)
            or head_repo.get("full_name") != repo
            or run.get("event") != "pull_request"
            or run.get("status") != "completed"
            or run.get("conclusion") != "success"
            or not _is_exact_int(run.get("run_attempt"), 1)
            or run.get("path") != WORKFLOW_PATH
            or not _run_matches_main_pr(run, rsha, expected_pr_num)
        ):
            continue
        out.append(run)
    return sorted(out, key=lambda r: r["id"], reverse=True)


def _find_matching_proofs(
    repo: str,
    sha: str,
    unmatched: list[str],
    scope_hashes: dict[str, str],
    warm_reasons: dict[str, str],
    get_json: ApiGetter,
    download_bytes: BytesDownloader,
    jobs_memo: dict[int, list[dict[str, Any]]],
) -> tuple[dict[str, str], dict[str, str]]:
    """Return `(matched_reasons, miss_reasons)` for jobs in `unmatched`."""
    remaining = list(unmatched)
    matched_reasons: dict[str, str] = {}
    miss_reasons: dict[str, str] = {jid: "no matching PR scope proof found" for jid in remaining}
    proof_memo: dict[int, dict[str, tuple[int, str, str]] | None] = {}
    tried_run_ids: set[int] = set()
    artifacts_checked = 0

    def try_runs(candidate_runs: list[dict[str, Any]]) -> None:
        nonlocal artifacts_checked
        for run in candidate_runs:
            if not remaining:
                return
            rid = run["id"]
            rsha = run["head_sha"]
            if rid in tried_run_ids:
                continue
            tried_run_ids.add(rid)
            try:
                jobs = _fetch_run_jobs(get_json, repo, rid, jobs_memo)
            except BudgetExceededError:
                raise
            except _API_EXCEPTIONS as exc:
                for jid in remaining:
                    miss_reasons[jid] = str(exc)
                continue

            passing_jobs = [
                jid for jid in remaining if _job_succeeded(jobs, JOB_NAMES[jid], rsha, require_attempt_one=True)
            ]
            if not passing_jobs:
                continue

            if rid not in proof_memo:
                if artifacts_checked >= MAX_ARTIFACT_DOWNLOADS:
                    for jid in remaining:
                        miss_reasons[jid] = f"artifact check cap reached ({MAX_ARTIFACT_DOWNLOADS})"
                    return
                try:
                    art_query = urllib.parse.urlencode({"name": ARTIFACT_NAME, "per_page": 100})
                    art_data = get_json(f"repos/{repo}/actions/runs/{rid}/artifacts?{art_query}")
                    if not isinstance(art_data, dict):
                        raise GateReuseError(f"malformed artifacts response for run {rid}")
                    artifacts = art_data.get("artifacts")
                    total_count = art_data.get("total_count")
                    if (
                        not isinstance(artifacts, list)
                        or type(total_count) is not int
                        or total_count != len(artifacts)
                    ):
                        raise GateReuseError(f"incomplete/truncated artifacts list for run {rid}")
                    hits = [
                        a
                        for a in artifacts
                        if isinstance(a, dict)
                        and a.get("name") == ARTIFACT_NAME
                        and a.get("expired") is False
                        and type(a.get("size_in_bytes")) is int
                        and 0 < a["size_in_bytes"] <= MAX_ARTIFACT_ZIP_BYTES
                        and isinstance(a.get("archive_download_url"), str)
                    ]
                    if len(hits) != 1:
                        proof_memo[rid] = None
                        continue
                    dl_url = hits[0]["archive_download_url"]
                    _validate_https_url(
                        dl_url,
                        require_host="api.github.com",
                        path_prefix=f"/repos/{repo}/actions/artifacts/",
                    )
                    artifacts_checked += 1
                    zip_bytes = download_bytes(dl_url, MAX_ARTIFACT_ZIP_BYTES)
                    proof_memo[rid] = parse_proof_artifact_zip(zip_bytes)
                except BudgetExceededError:
                    raise
                except _API_EXCEPTIONS as exc:
                    proof_memo[rid] = None
                    for jid in passing_jobs:
                        miss_reasons[jid] = f"artifact rejected for run {rid}: {exc}"
                    continue

            proof_entries = proof_memo.get(rid)
            if not proof_entries:
                continue

            for jid in list(passing_jobs):
                entry = proof_entries.get(jid)
                if entry == (rid, rsha, scope_hashes[jid]):
                    matched_reasons[jid] = (
                        f"reused PR run {rid} (head {rsha[:8]}, attempt 1, "
                        f"scope {scope_hashes[jid][:12]}; {warm_reasons[jid]})"
                    )
                    remaining.remove(jid)

    pulls = get_json(f"repos/{repo}/commits/{sha}/pulls")
    if isinstance(pulls, list):
        assoc_runs: list[dict[str, Any]] = []
        for pr in pulls:
            if not isinstance(pr, dict):
                continue
            pr_num = pr.get("number")
            base = pr.get("base")
            head = pr.get("head")
            if type(pr_num) is not int or not isinstance(base, dict) or not isinstance(head, dict):
                continue
            head_repo = head.get("repo")
            pr_head_sha = head.get("sha")
            if (
                base.get("ref") != "main"
                or not isinstance(head_repo, dict)
                or head_repo.get("full_name") != repo
                or not isinstance(pr_head_sha, str)
                or not _SHA_RE.fullmatch(pr_head_sha)
            ):
                continue
            query = urllib.parse.urlencode(
                {
                    "event": "pull_request",
                    "head_sha": pr_head_sha,
                    "status": "success",
                    "per_page": FALLBACK_RUN_LIMIT,
                }
            )
            runs_doc = get_json(f"repos/{repo}/actions/workflows/{WORKFLOW_NAME}/runs?{query}")
            if isinstance(runs_doc, dict) and isinstance(runs_doc.get("workflow_runs"), list):
                assoc_runs.extend(
                    _filter_same_repo_pr_runs(
                        runs_doc["workflow_runs"][:FALLBACK_RUN_LIMIT],
                        repo,
                        expected_head_sha=pr_head_sha,
                        expected_pr_num=pr_num,
                    )
                )
        try_runs(assoc_runs)

    if remaining and artifacts_checked < MAX_ARTIFACT_DOWNLOADS:
        fb_query = urllib.parse.urlencode(
            {
                "event": "pull_request",
                "status": "success",
                "per_page": FALLBACK_RUN_LIMIT,
            }
        )
        fb_doc = get_json(f"repos/{repo}/actions/workflows/{WORKFLOW_NAME}/runs?{fb_query}")
        if isinstance(fb_doc, dict) and isinstance(fb_doc.get("workflow_runs"), list):
            fb_runs = _filter_same_repo_pr_runs(fb_doc["workflow_runs"][:FALLBACK_RUN_LIMIT], repo)
            try_runs(fb_runs)

    return matched_reasons, miss_reasons


def _default_proof_path(env: dict[str, str]) -> pathlib.Path | None:
    explicit = env.get("PROOF_OUTPUT_PATH", "")
    if explicit:
        return pathlib.Path(explicit)
    runner_temp = env.get("RUNNER_TEMP", "")
    if runner_temp:
        return pathlib.Path(runner_temp) / ARTIFACT_NAME / PROOF_FILE_NAME
    return None


def _all_run(reason: str) -> tuple[dict[str, str], dict[str, str]]:
    outputs = {JOB_OUTPUT_KEYS[jid]: "true" for jid in JOB_IDS}
    outputs["write_proof"] = "false"
    reasons = {jid: reason for jid in JOB_IDS}
    return outputs, reasons


def evaluate_gate_and_reuse(
    env: dict[str, str],
    repo_root: pathlib.Path,
    *,
    get_json: ApiGetter | None = None,
    download_bytes: BytesDownloader | None = None,
    get_changed_files: Callable[[pathlib.Path], list[str]] = ci_path_gate._git_changed_files,
    get_range_changed_files: RangeChangedGetter = _git_range_changed_files,
    get_file_at_rev: Callable[[pathlib.Path, str, str], str] | None = None,
    get_parents: Callable[[pathlib.Path], list[str]] = _git_head_parents,
    get_tree: Callable[[pathlib.Path], list[tuple[str, str, str, str]]] = _git_ls_tree,
    inspect_proof_pkgs: ProofPkgInspector = inspect_proof_pkg_names,
) -> tuple[dict[str, str], dict[str, str]]:
    """Compute workflow outputs `(run_proofs, run_sqlite_proofs, write_proof)` and reasons."""
    event = env.get("GITHUB_EVENT_NAME", "")
    ref = env.get("GITHUB_REF", "")
    if event == "pull_request":
        is_pr = True
    elif event == "push" and ref == DEFAULT_BRANCH_REF:
        is_pr = False
    else:
        return _all_run(f"event={event!r} ref={ref!r} runs all jobs")

    read_text = ci_path_gate._git_show_file if get_file_at_rev is None else get_file_at_rev

    def read_bytes(root: pathlib.Path, rev: str, path: str) -> bytes:
        if get_file_at_rev is None:
            return _git_show_file_bytes(root, rev, path)
        return get_file_at_rev(root, rev, path).encode("utf-8")

    try:
        proof_root_dirs = parse_proof_packages(repo_root)
        closures = {
            "proofs": ci_path_gate._union_closures(repo_root, proof_root_dirs),
            "sqlite-proofs": ci_path_gate._union_closures(repo_root, SQLITE_ROOT_PACKAGES),
        }
        parents = get_parents(repo_root)
    except (GateReuseError, ci_path_gate.GateError, subprocess.SubprocessError, OSError, ValueError) as exc:
        return _all_run(f"fail-closed: {exc}")

    if is_pr:
        if len(parents) != 2:
            return _all_run(f"fail-closed: expected 2 parents on PR merge commit, got {len(parents)}")
        try:
            needed, reasons, _ = evaluate_diff_relevance(
                repo_root,
                closures,
                get_changed_files=get_changed_files,
                get_file_at_rev=read_text,
            )
        except (GateReuseError, ci_path_gate.GateError, subprocess.SubprocessError, OSError, ValueError) as exc:
            return _all_run(f"fail-closed: {exc}")

        try:
            manifest_text = read_text(repo_root, "HEAD", ci_path_gate.ROOT_MANIFEST_PATH)
        except (GateReuseError, ci_path_gate.GateError, subprocess.SubprocessError, OSError, ValueError) as exc:
            return _all_run(f"fail-closed: {exc}")

        proof_pkg_members: dict[str, list[str]] | None = None
        proofs_integrity_ok = True
        try:
            proof_pkg_members = inspect_proof_pkgs(repo_root, manifest_text, proof_root_dirs)
        except (GateReuseError, ci_path_gate.GateError, subprocess.SubprocessError, OSError, ValueError) as exc:
            proofs_integrity_ok = False
            needed["proofs"] = True
            reasons["proofs"] = f"fail-closed: {exc}"

        outputs = {JOB_OUTPUT_KEYS[jid]: ("true" if needed[jid] else "false") for jid in JOB_IDS}
        outputs["write_proof"] = "false"

        jobs_to_run = [jid for jid in JOB_IDS if needed[jid]]
        if not jobs_to_run:
            return outputs, reasons
        if not proofs_integrity_ok:
            return outputs, reasons

        run_id = env.get("GITHUB_RUN_ID", "")
        pr_head_sha = env.get("PR_HEAD_SHA", "")
        proof_path = _default_proof_path(env)
        if proof_path is None or not _POS_INT_RE.fullmatch(run_id) or not _SHA_RE.fullmatch(pr_head_sha):
            for jid in jobs_to_run:
                reasons[jid] = f"{reasons[jid]} (proof omitted: missing run_id/PR_HEAD_SHA/PROOF_OUTPUT_PATH)"
            return outputs, reasons

        try:
            wf_text = read_text(repo_root, "HEAD", WORKFLOW_PATH)
            ci_text = read_text(repo_root, "HEAD", CI_WORKFLOW_PATH)
            pion_rev = parse_pion_rev(ci_text)
            parsed_names = parse_job_names(wf_text)
            for jid in jobs_to_run:
                if parsed_names[jid] != JOB_NAMES[jid]:
                    raise GateReuseError(f"job `{jid}` name changed (`{parsed_names[jid]}` != `{JOB_NAMES[jid]}`)")
            tree_entries = get_tree(repo_root)
            lines = [
                format_proof_line(
                    run_id,
                    pr_head_sha,
                    jid,
                    compute_scope_hash(
                        jid,
                        closures[jid],
                        tree_entries,
                        pion_rev,
                        parse_job_aeneas_env(wf_text, jid),
                        manifest_text,
                        proof_pkg_members=proof_pkg_members if jid == "proofs" else None,
                    ),
                )
                for jid in jobs_to_run
            ]
            proof_path.parent.mkdir(parents=True, exist_ok=True)
            proof_path.write_text("".join(f"{line}\n" for line in lines), encoding="utf-8", newline="\n")
            outputs["write_proof"] = "true"
        except (GateReuseError, ci_path_gate.GateError, subprocess.SubprocessError, OSError, ValueError) as exc:
            for jid in jobs_to_run:
                reasons[jid] = f"{reasons[jid]} (proof omitted: {exc})"
        return outputs, reasons

    # push: main
    if len(parents) != 1:
        return _all_run(f"fail-closed: expected 1 parent on push:main commit, got {len(parents)}")

    push_before = env.get("PUSH_BEFORE", "")
    if not _SHA_RE.fullmatch(push_before) or push_before == ZERO_SHA:
        return _all_run(f"fail-closed: missing, invalid, or zero PUSH_BEFORE ({push_before[:12]!r})")

    is_single_commit = push_before == parents[0]
    needed = {jid: True for jid in JOB_IDS}
    reasons = {jid: "multi-commit push: eligible for scope reuse" for jid in JOB_IDS}
    reuse_invalidated = False
    need_compare_api = False

    if is_single_commit:
        try:
            needed, reasons, reuse_invalidated = evaluate_diff_relevance(
                repo_root,
                closures,
                get_changed_files=get_changed_files,
                get_file_at_rev=read_text,
            )
        except (GateReuseError, ci_path_gate.GateError, subprocess.SubprocessError, OSError, ValueError) as exc:
            return _all_run(f"fail-closed: {exc}")
    else:
        try:
            range_files = get_range_changed_files(repo_root, push_before)
        except (GateReuseError, ci_path_gate.GateError, subprocess.SubprocessError, OSError, ValueError) as exc:
            return _all_run(f"fail-closed: {exc}")
        if range_files is None:
            need_compare_api = True
        elif _range_invalidates_reuse(range_files):
            reuse_invalidated = True

    try:
        manifest_text = read_text(repo_root, "HEAD", ci_path_gate.ROOT_MANIFEST_PATH)
    except (GateReuseError, ci_path_gate.GateError, subprocess.SubprocessError, OSError, ValueError) as exc:
        return _all_run(f"fail-closed: {exc}")

    proof_pkg_members = None
    proofs_integrity_err: str | None = None
    try:
        proof_pkg_members = inspect_proof_pkgs(repo_root, manifest_text, proof_root_dirs)
    except (GateReuseError, ci_path_gate.GateError, subprocess.SubprocessError, OSError, ValueError) as exc:
        proofs_integrity_err = f"fail-closed: {exc}"
        needed["proofs"] = True
        reasons["proofs"] = proofs_integrity_err

    outputs = {JOB_OUTPUT_KEYS[jid]: ("true" if needed[jid] else "false") for jid in JOB_IDS}
    outputs["write_proof"] = "false"

    candidates = [jid for jid in JOB_IDS if needed[jid]]
    if not candidates:
        return outputs, reasons
    if reuse_invalidated:
        for jid in candidates:
            reasons[jid] = "reuse-invalidating workflow/gate script changed in PUSH_BEFORE..HEAD"
        return outputs, reasons

    reuse_candidates = [
        jid for jid in candidates if not (jid == "proofs" and proofs_integrity_err is not None)
    ]
    if not reuse_candidates:
        return outputs, reasons

    sha = env.get("GITHUB_SHA", "")
    repo = env.get("GITHUB_REPOSITORY", "")
    runner_os = env.get("RUNNER_OS", "")
    runner_arch = env.get("RUNNER_ARCH", "")
    if not _SHA_RE.fullmatch(sha) or not _REPO_RE.fullmatch(repo):
        for jid in reuse_candidates:
            reasons[jid] = "fail-closed: invalid GITHUB_SHA or GITHUB_REPOSITORY"
        return outputs, reasons
    if not _SAFE_TOKEN_RE.fullmatch(runner_os) or not _SAFE_TOKEN_RE.fullmatch(runner_arch):
        for jid in reuse_candidates:
            reasons[jid] = "fail-closed: missing or invalid RUNNER_OS/RUNNER_ARCH"
        return outputs, reasons

    if get_json is None or download_bytes is None:
        token = env.get("GITHUB_TOKEN", "")
        if not token:
            for jid in reuse_candidates:
                reasons[jid] = "missing GITHUB_TOKEN"
            return outputs, reasons
        api_get, api_dl = make_github_client(token)
        get_json = api_get if get_json is None else get_json
        download_bytes = api_dl if download_bytes is None else download_bytes

    try:
        wf_text = read_text(repo_root, "HEAD", WORKFLOW_PATH)
        ci_text = read_text(repo_root, "HEAD", CI_WORKFLOW_PATH)
        pion_rev = parse_pion_rev(ci_text)
        parsed_names = parse_job_names(wf_text)
        tree_entries = get_tree(repo_root)
        scope_hashes: dict[str, str] = {}
        aeneas_envs: dict[str, dict[str, str]] = {}
        toolchains: dict[str, bytes] = {}
        for jid in reuse_candidates:
            if parsed_names[jid] != JOB_NAMES[jid]:
                raise GateReuseError(f"job `{jid}` name changed (`{parsed_names[jid]}` != `{JOB_NAMES[jid]}`)")
            aeneas_env = parse_job_aeneas_env(wf_text, jid)
            aeneas_envs[jid] = aeneas_env
            toolchains[jid] = read_bytes(repo_root, "HEAD", JOB_TOOLCHAINS[jid])
            scope_hashes[jid] = compute_scope_hash(
                jid,
                closures[jid],
                tree_entries,
                pion_rev,
                aeneas_env,
                manifest_text,
                proof_pkg_members=proof_pkg_members if jid == "proofs" else None,
            )
    except (GateReuseError, ci_path_gate.GateError, subprocess.SubprocessError, OSError, ValueError) as exc:
        for jid in reuse_candidates:
            reasons[jid] = f"fail-closed: {exc}"
        return outputs, reasons

    current_run_id: int | None = None
    raw_run_id = env.get("GITHUB_RUN_ID", "")
    if _POS_INT_RE.fullmatch(raw_run_id):
        current_run_id = int(raw_run_id)

    cache_memo: dict[str, tuple[bool, str]] = {}
    jobs_memo: dict[int, list[dict[str, Any]]] = {}
    bytes_memo: dict[tuple[str, str, str], bytes] = {}
    push_runs_holder: dict[str, list[dict[str, Any]]] = {}
    warm_eligible: list[str] = []
    warm_reasons: dict[str, str] = {}

    try:
        if need_compare_api:
            invalidated, inv_reason = _compare_api_invalidates_reuse(get_json, repo, push_before, sha)
            if invalidated:
                for jid in reuse_candidates:
                    reasons[jid] = f"fail-closed: {inv_reason}"
                return outputs, reasons

        for jid in reuse_candidates:
            warm, warm_why = _check_job_cache_warm(
                jid,
                repo,
                sha,
                current_run_id,
                runner_os,
                runner_arch,
                pion_rev,
                aeneas_envs[jid]["AENEAS_REV"],
                toolchains[jid],
                get_json,
                cache_memo,
                jobs_memo,
                bytes_memo,
                push_runs_holder,
            )
            if warm:
                warm_eligible.append(jid)
                warm_reasons[jid] = warm_why
            else:
                reasons[jid] = warm_why

        if warm_eligible:
            matched, misses = _find_matching_proofs(
                repo,
                sha,
                warm_eligible,
                scope_hashes,
                warm_reasons,
                get_json,
                download_bytes,
                jobs_memo,
            )
            for jid in warm_eligible:
                if jid in matched:
                    outputs[JOB_OUTPUT_KEYS[jid]] = "false"
                    reasons[jid] = matched[jid]
                else:
                    reasons[jid] = misses.get(jid, "no matching PR proof")
    except BudgetExceededError as exc:
        for jid in reuse_candidates:
            if outputs[JOB_OUTPUT_KEYS[jid]] == "true" and not reasons[jid].startswith("cache "):
                reasons[jid] = f"fail-closed: {exc}"
    except _API_EXCEPTIONS as exc:
        for jid in reuse_candidates:
            if outputs[JOB_OUTPUT_KEYS[jid]] == "true":
                reasons[jid] = f"fail-closed API error: {exc}"

    return outputs, reasons


def main(argv: list[str] | None = None) -> int:
    _ = argv
    env = dict(os.environ)
    repo_root = pathlib.Path(env.get("REPO_ROOT", ".")).resolve()
    outputs, reasons = evaluate_gate_and_reuse(env, repo_root)

    out_path = env.get("GITHUB_OUTPUT", "")
    if out_path:
        with open(out_path, "a", encoding="utf-8") as fh:
            for key in ("run_proofs", "run_sqlite_proofs", "write_proof"):
                fh.write(f"{key}={outputs[key]}\n")

    for jid in JOB_IDS:
        run_job = outputs[JOB_OUTPUT_KEYS[jid]] == "true"
        state = "run" if run_job else "skip"
        msg = f"{jid}: {state} ({reasons[jid]})"
        print(f"::notice title=proofs-gate-reuse::{msg}" if run_job else msg)
    print(f"proofs-gate-reuse: write_proof={outputs['write_proof']}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
