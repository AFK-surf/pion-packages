"""Unit tests for scripts/proofs_gate_reuse.py and .github/workflows/proofs.yml."""

from __future__ import annotations

import base64
import http.client
import io
import pathlib
import posixpath
import re
import stat
import sys
import tempfile
import tomllib
import unittest
import urllib.error
import urllib.parse
import urllib.request
import zipfile

SCRIPTS_DIR = pathlib.Path(__file__).resolve().parent
REPO_ROOT = SCRIPTS_DIR.parent
if str(SCRIPTS_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPTS_DIR))

import ci_path_gate  # noqa: E402
import proofs_gate_reuse as pgr  # noqa: E402

REPO = "AFK-surf/pion-packages"
MAIN_SHA = "1" * 40
PARENT_SHA = "2" * 40
PR_MERGE_SHA = "3" * 40
PR_HEAD_SHA = "4" * 40
PREV_PUSH_SHA = "5" * 40
OTHER_SHA = "6" * 40
BATCH_BEFORE_SHA = "7" * 40
FORK_REPO = "attacker/pion-packages"
BLOB_A = "a" * 40
BLOB_B = "b" * 40
BLOB_C = "c" * 40
BLOB_D = "d" * 40
BLOB_E = "e" * 40
TOOLCHAIN_BYTES = b"leanprover/lean4:v4.36.0\n"
LAKE_MANIFEST_BYTES = b'{"version":"1.1.0","packages":[]}\n'
OTHER_LAKE_MANIFEST_BYTES = b'{"version":"1.1.0","packages":[{"name":"other"}]}\n'
PR_NUMBER = 99
OTHER_PR_NUMBER = 100
PR_RUN_ID = 7001
FALLBACK_RUN_ID = 7002
PUSH_WARM_RUN_ID = 6001
CUR_RUN_ID = 8001

# One module of proofs/Models for each package, `HttpCache.lean` for `http_cache`.
EXPECTED_PROOF_PACKAGES = tuple(
    "packages/" + re.sub(r"(?<=[a-z0-9])(?=[A-Z])", "_", path.stem).lower()
    for path in sorted((REPO_ROOT / "proofs" / "Models").glob("*.lean"))
)
EXPECTED_PROOF_PKG_MEMBERS: dict[str, list[str]] = {
    posixpath.basename(d): [d] for d in sorted(EXPECTED_PROOF_PACKAGES)
}

PROOFS_WF_PATH = REPO_ROOT / ".github" / "workflows" / "proofs.yml"
CI_WF_PATH = REPO_ROOT / ".github" / "workflows" / "ci.yml"
PROOFS_WF_TEXT = PROOFS_WF_PATH.read_text(encoding="utf-8")
CI_WF_TEXT = CI_WF_PATH.read_text(encoding="utf-8")
PION_REV = pgr.parse_pion_rev(CI_WF_TEXT)
PROOFS_AENEAS = pgr.parse_job_aeneas_env(PROOFS_WF_TEXT, "proofs")
SQLITE_AENEAS = pgr.parse_job_aeneas_env(PROOFS_WF_TEXT, "sqlite-proofs")

PROOFS_LEAN_KEY = (
    f"proofs-packages-v5-Linux-X64-{PROOFS_AENEAS['AENEAS_REV']}-"
    f"{pgr.compute_lean_cache_hash(TOOLCHAIN_BYTES, LAKE_MANIFEST_BYTES)}"
)
SQLITE_LEAN_KEY = (
    f"proofs-packages-v5-Linux-X64-{SQLITE_AENEAS['AENEAS_REV']}-"
    f"{pgr.compute_lean_cache_hash(TOOLCHAIN_BYTES, LAKE_MANIFEST_BYTES)}"
)
OTHER_PROOFS_LEAN_KEY = (
    f"proofs-packages-v5-Linux-X64-{PROOFS_AENEAS['AENEAS_REV']}-"
    f"{pgr.compute_lean_cache_hash(TOOLCHAIN_BYTES, OTHER_LAKE_MANIFEST_BYTES)}"
)
ART_QUERY_PATH = f"artifacts?name={pgr.ARTIFACT_NAME}&per_page=100"
TOOLCHAIN_API_PREFIX = f"repos/{pgr.PION_REPO}/contents/{pgr.PION_LEAN_TOOLCHAIN_PATH}?"
LAKE_MANIFEST_API_PREFIX = f"repos/{pgr.PION_REPO}/contents/{pgr.PION_LAKE_MANIFEST_PATH}?"

CANONICAL_MANIFEST = """[workspace]
members = [
    "packages/crypto",
    "packages/seep",
    "packages/sqlite_verify_core",
]

[workspace.dependencies]
crypto = { path = "packages/crypto" }

[registry]
url = "https://github.com/AFK-surf/pion-packages.git"
"""

CANONICAL_MANIFEST_UNRELATED = """[workspace]
members = [
    "packages/crypto",
    "packages/extra_pkg",
    "packages/seep",
    "packages/sqlite_verify_core",
]

[workspace.dependencies]
crypto = { path = "packages/crypto" }

[registry]
url = "https://github.com/AFK-surf/pion-packages.git"
"""

BASE_TREE: list[tuple[str, str, str, str]] = [
    ("100644", "blob", BLOB_A, ".github/workflows/proofs.yml"),
    ("100644", "blob", BLOB_B, "packages/crypto/src/lib.pion"),
    ("100644", "blob", BLOB_C, "packages/sqlite_verify_core/src/lib.pion"),
    ("100644", "blob", BLOB_E, "packages/seep/src/main.pion"),
]


def _stub_inspect_proof_pkgs(
    _root: pathlib.Path,
    manifest_text: str,
    proof_root_dirs: tuple[str, ...],
) -> dict[str, list[str]]:
    if ci_path_gate._parse_canonical_root_manifest(manifest_text) is None:
        raise pgr.GateReuseError("non-canonical root pion.toml")
    return {posixpath.basename(d): [d] for d in sorted(proof_root_dirs)}


def _b64(data: str | bytes) -> dict[str, object]:
    raw = data.encode("utf-8") if isinstance(data, str) else data
    return {
        "encoding": "base64",
        "content": base64.b64encode(raw).decode("ascii"),
    }


def _parse_event_paths(workflow_text: str, event_name: str) -> list[str]:
    lines = workflow_text.splitlines()
    in_on = False
    in_event = False
    in_paths = False
    paths: list[str] = []
    for line in lines:
        stripped = line.strip()
        if not in_on:
            if line == "on:":
                in_on = True
            continue
        if line and not line[0].isspace() and not line.startswith("#"):
            break
        if not in_event:
            if line == f"  {event_name}:":
                in_event = True
            continue
        if line.startswith("  ") and not line.startswith("    ") and stripped and not stripped.startswith("#"):
            break
        if not in_paths:
            if line == "    paths:":
                in_paths = True
            continue
        if line.startswith("    ") and not line.startswith("      ") and stripped and not stripped.startswith("#"):
            break
        if line.startswith("      - "):
            paths.append(pgr._unquote_yaml_scalar(line[len("      - "):]))
    return paths


def _git_glob_to_regex(pat: str) -> re.Pattern[str]:
    """Compile a non-cone git glob pattern with single `*` restricted to one segment."""
    parts: list[str] = [r"\A"]
    i = 0
    n = len(pat)
    while i < n:
        if pat.startswith("/**", i) and i + 3 == n:
            parts.append(r"(?:/.*)?")
            i += 3
        elif pat.startswith("**/", i):
            parts.append(r"(?:[^/]+/)*")
            i += 3
        elif pat.startswith("**", i):
            parts.append(r".*")
            i += 2
        elif pat[i] == "*":
            parts.append(r"[^/]+")
            i += 1
        elif pat[i] == "?":
            parts.append(r"[^/]")
            i += 1
        else:
            parts.append(re.escape(pat[i]))
            i += 1
    parts.append(r"\Z")
    return re.compile("".join(parts))


def _path_covered_by_globs(path: str, globs: list[str]) -> bool:
    return any(_git_glob_to_regex(pat).fullmatch(path) is not None for pat in globs)


def _make_zip(members: list[tuple[str, bytes]], *, symlink: bool = False, encrypted: bool = False) -> bytes:
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for name, data in members:
            info = zipfile.ZipInfo(name)
            if symlink:
                info.external_attr = (stat.S_IFLNK | 0o777) << 16
            zf.writestr(info, data)
    raw = bytearray(buf.getvalue())
    if encrypted:
        # zipfile.writestr clears bit 0 when writing unencrypted bytes; set it in both headers.
        raw[6] |= 1
        cd = raw.find(b"PK\x01\x02")
        while cd != -1:
            raw[cd + 8] |= 1
            cd = raw.find(b"PK\x01\x02", cd + 4)
    return bytes(raw)


def _make_job(name: str, sha: str, **overrides: object) -> dict[str, object]:
    doc: dict[str, object] = {
        "name": name,
        "status": "completed",
        "conclusion": "success",
        "run_attempt": 1,
        "head_sha": sha,
    }
    doc.update(overrides)
    return doc


def _make_pr_run(
    run_id: int,
    head_sha: str,
    repo_full_name: str = REPO,
    *,
    pr_num: int = PR_NUMBER,
    base_ref: str = "main",
    pull_requests: object = None,
    **overrides: object,
) -> dict[str, object]:
    prs_val = (
        [{"number": pr_num, "base": {"ref": base_ref}, "head": {"sha": head_sha}}]
        if pull_requests is None
        else pull_requests
    )
    doc: dict[str, object] = {
        "id": run_id,
        "event": "pull_request",
        "head_sha": head_sha,
        "head_repository": {"full_name": repo_full_name},
        "pull_requests": prs_val,
        "status": "completed",
        "conclusion": "success",
        "run_attempt": 1,
        "path": pgr.WORKFLOW_PATH,
    }
    doc.update(overrides)
    return doc


def _make_file_map(
    *,
    head_ci: str = CI_WF_TEXT,
    base_ci: str = CI_WF_TEXT,
    head_wf: str = PROOFS_WF_TEXT,
    base_wf: str = PROOFS_WF_TEXT,
    head_toml: str = CANONICAL_MANIFEST,
    base_toml: str = CANONICAL_MANIFEST,
):
    files = {
        ("HEAD", pgr.CI_WORKFLOW_PATH): head_ci,
        ("HEAD^1", pgr.CI_WORKFLOW_PATH): base_ci,
        ("HEAD", pgr.WORKFLOW_PATH): head_wf,
        ("HEAD^1", pgr.WORKFLOW_PATH): base_wf,
        ("HEAD", ci_path_gate.ROOT_MANIFEST_PATH): head_toml,
        ("HEAD^1", ci_path_gate.ROOT_MANIFEST_PATH): base_toml,
    }

    def getter(_root: pathlib.Path, rev: str, path: str) -> str:
        if (rev, path) not in files:
            raise ci_path_gate.GateError(f"missing {rev}:{path}")
        return files[(rev, path)]

    return getter


def _make_scope_hashes(
    tree: list[tuple[str, str, str, str]] = BASE_TREE,
    manifest: str = CANONICAL_MANIFEST,
    pion_rev: str = PION_REV,
    proof_pkg_members: dict[str, list[str]] | None = None,
) -> dict[str, str]:
    closures = pgr.compute_job_closures(REPO_ROOT)
    members_map = EXPECTED_PROOF_PKG_MEMBERS if proof_pkg_members is None else proof_pkg_members
    return {
        "proofs": pgr.compute_scope_hash(
            "proofs",
            closures["proofs"],
            tree,
            pion_rev,
            PROOFS_AENEAS,
            manifest,
            proof_pkg_members=members_map,
        ),
        "sqlite-proofs": pgr.compute_scope_hash(
            "sqlite-proofs", closures["sqlite-proofs"], tree, pion_rev, SQLITE_AENEAS, manifest
        ),
    }


def _make_main_env(**overrides: str) -> dict[str, str]:
    env = {
        "GITHUB_EVENT_NAME": "push",
        "GITHUB_REF": "refs/heads/main",
        "GITHUB_SHA": MAIN_SHA,
        "PUSH_BEFORE": PARENT_SHA,
        "GITHUB_REPOSITORY": REPO,
        "GITHUB_RUN_ID": str(CUR_RUN_ID),
        "RUNNER_OS": "Linux",
        "RUNNER_ARCH": "X64",
    }
    env.update(overrides)
    return env


def _make_pr_env(proof_path: pathlib.Path, **overrides: str) -> dict[str, str]:
    env = {
        "GITHUB_EVENT_NAME": "pull_request",
        "GITHUB_REF": "refs/pull/99/merge",
        "GITHUB_SHA": PR_MERGE_SHA,
        "PR_HEAD_SHA": PR_HEAD_SHA,
        "GITHUB_REPOSITORY": REPO,
        "GITHUB_RUN_ID": str(PR_RUN_ID),
        "PROOF_OUTPUT_PATH": str(proof_path),
    }
    env.update(overrides)
    return env


class _FakeResponse:
    def __init__(self, body: bytes, headers: dict[str, str] | None = None) -> None:
        self._body = body
        self.headers = headers or {}

    def read(self, n: int = -1) -> bytes:
        return self._body if n < 0 else self._body[:n]

    def __enter__(self) -> "_FakeResponse":
        return self

    def __exit__(self, *_args: object) -> None:
        return None


def _write_pkg_manifest(root: pathlib.Path, rel_dir: str, name: str) -> None:
    manifest = root / rel_dir / "pion.toml"
    manifest.parent.mkdir(parents=True, exist_ok=True)
    manifest.write_text(f'[package]\nname = "{name}"\nversion = "0.1.0"\n', encoding="utf-8")


def _parse_cache_steps(job_block: str) -> tuple[dict[str, str], dict[str, str]]:
    """Return `(restore_paths_by_id, save_paths_by_restore_id)` for a job YAML block."""
    restore_paths: dict[str, str] = {}
    save_paths: dict[str, str] = {}
    for step in re.split(r"(?m)^      - ", job_block)[1:]:
        m_uses = re.search(r"uses:\s*actions/cache/(restore|save)@", step)
        if m_uses is None:
            continue
        kind = m_uses.group(1)
        m_path = re.search(r"(?m)^          path:\s*(.+?)\s*$", step)
        if m_path is None:
            raise AssertionError(f"actions/cache/{kind} step missing path:\n{step}")
        path_val = pgr._unquote_yaml_scalar(m_path.group(1))
        if kind == "restore":
            m_id = re.search(r"(?m)^        id:\s*(.+?)\s*$", step)
            if m_id is None:
                raise AssertionError(f"actions/cache/restore step missing id:\n{step}")
            step_id = pgr._unquote_yaml_scalar(m_id.group(1))
            if step_id in restore_paths:
                raise AssertionError(f"duplicate cache/restore id `{step_id}`")
            restore_paths[step_id] = path_val
        else:
            m_key = re.search(r"\$\{\{\s*steps\.([A-Za-z0-9_-]+)\.outputs\.cache-primary-key\s*\}\}", step)
            if m_key is None:
                raise AssertionError(f"actions/cache/save step missing cache-primary-key ref:\n{step}")
            ref_id = m_key.group(1)
            if ref_id in save_paths:
                raise AssertionError(f"duplicate cache/save ref `{ref_id}`")
            save_paths[ref_id] = path_val
    return restore_paths, save_paths


class ProofsGateReuseTest(unittest.TestCase):
    def test_run_proofs_sh_single_source_and_real_member_names(self) -> None:
        self.assertEqual(pgr.parse_proof_packages(REPO_ROOT), EXPECTED_PROOF_PACKAGES)
        closures = pgr.compute_job_closures(REPO_ROOT)
        for dep in (
            "packages/crypto",
            "packages/base64",
            "packages/sha3",
            "packages/netaddr",
            "packages/asn1",
            "packages/mlkem768",
            "packages/mlkem1024",
            "packages/mldsa87",
            "packages/crypto_accel",
            "packages/brotli",
            "packages/flate",
            "packages/webpki_roots",
            "packages/zstd",
        ):
            self.assertIn(dep, closures["proofs"])
        self.assertNotIn("packages/sqlite_verify_core", closures["proofs"])
        self.assertEqual(closures["sqlite-proofs"], {"packages/sqlite_verify_core"})

        real_manifest = (REPO_ROOT / "pion.toml").read_text(encoding="utf-8")
        self.assertEqual(
            pgr.inspect_proof_pkg_names(REPO_ROOT, real_manifest, EXPECTED_PROOF_PACKAGES),
            EXPECTED_PROOF_PKG_MEMBERS,
        )

    def test_parse_proof_packages_rejects_missing_duplicate_or_dynamic_mutation(self) -> None:
        self.assertEqual(
            pgr.parse_proof_packages(REPO_ROOT, script_text="packages=(foo bar)\n# packages+=(ignored)\n"),
            ("packages/foo", "packages/bar"),
        )
        for bad in (
            "echo no packages here\n",
            "packages=()\n",
            "packages=(foo foo)\n",
            "packages=(foo)\npackages=(bar)\n",
            "packages=(foo)\npackages+=(bar)\n",
            "packages=(foo)\n  packages+=(bar)\n",
            "packages+=(foo bar)\n",
            "packages=(foo bar); packages+=(baz)\n",
            "packages=(foo)\nif true; then packages+=(bar); fi\n",
            "packages=(foo)\npackages[0]=bar\n",
            "packages=(foo)\npackages[1]+=bar\n",
            "declare -a packages=(foo bar)\n",
            "packages=(foo)\ndeclare -a packages\n",
            "packages=(foo)\ntypeset packages\n",
            "packages=(foo)\nlocal packages\n",
            "packages=(foo)\nmapfile -t packages < file\n",
            "packages=(foo)\nreadarray -t packages < file\n",
            "packages=(../evil)\n",
        ):
            with self.subTest(bad=bad):
                with self.assertRaises(pgr.GateReuseError):
                    pgr.parse_proof_packages(REPO_ROOT, script_text=bad)

    def test_workflow_contract_paths_guards_sparse_checkout_and_pinned_actions(self) -> None:
        self.assertEqual(
            pgr.parse_job_names(PROOFS_WF_TEXT),
            {
                "proofs": "Lean proof and axiom check",
                "sqlite-proofs": "SQLite Lean proof and axiom check",
            },
        )
        closures = pgr.compute_job_closures(REPO_ROOT)
        all_closure_dirs = sorted(closures["proofs"] | closures["sqlite-proofs"])
        self.assertEqual(len(all_closure_dirs), 67)
        required_exact_entries = (
            [f"{d}/**" for d in all_closure_dirs]
            + sorted(pgr.SHARED_INFRA_FILES)
            + ["proofs/**", "pion.toml", pgr.CI_WORKFLOW_PATH]
        )
        real_doc = tomllib.loads((REPO_ROOT / "pion.toml").read_text(encoding="utf-8"))
        all_members = real_doc["workspace"]["members"]
        self.assertGreaterEqual(len(all_members), 236)

        for event_name in ("push", "pull_request"):
            with self.subTest(event=event_name):
                globs = _parse_event_paths(PROOFS_WF_TEXT, event_name)
                self.assertTrue(globs)
                self.assertIn("packages/**/pion.toml", globs)
                for entry in required_exact_entries:
                    sample = entry[:-3] + "/src/lib.pion" if entry.endswith("/**") else entry
                    self.assertTrue(
                        _path_covered_by_globs(sample, globs),
                        f"{event_name}.paths missing coverage for {entry}",
                    )
                for pkg_dir in all_closure_dirs:
                    self.assertIn(f"{pkg_dir}/**", globs)
                for member in all_members:
                    rel = f"{member}/pion.toml"
                    self.assertTrue(
                        _path_covered_by_globs(rel, globs),
                        f"{event_name}.paths missing coverage for {rel}",
                    )

        # Verify single-segment glob matching rejects nested depth mismatch.
        self.assertIsNone(_git_glob_to_regex("packages/*/*/pion.toml").fullmatch("packages/a/b/c/pion.toml"))
        self.assertIsNone(_git_glob_to_regex("packages/*/pion.toml").fullmatch("packages/folio_text/options_test/pion.toml"))
        self.assertIsNotNone(
            _git_glob_to_regex("packages/*/*/pion.toml").fullmatch("packages/folio_text/options_test/pion.toml")
        )
        self.assertTrue(_path_covered_by_globs("packages/crypto/pion.toml", ["packages/**/pion.toml"]))
        self.assertTrue(_path_covered_by_globs("packages/a/b/c/pion.toml", ["packages/**/pion.toml"]))
        self.assertFalse(_path_covered_by_globs("packages/crypto/src/lib.pion", ["packages/**/pion.toml"]))

        # Ensure proof jobs no longer use combined actions/cache@ and guard all saves on main.
        proofs_block = pgr._extract_job_block(PROOFS_WF_TEXT, "proofs")
        sqlite_block = pgr._extract_job_block(PROOFS_WF_TEXT, "sqlite-proofs")
        for job_id, block, lake_prefix in (
            ("proofs", proofs_block, "proofs-lake-v1-"),
            ("sqlite-proofs", sqlite_block, "proofs-sqlite-lake-v1-"),
        ):
            self.assertNotIn("actions/cache@", block, job_id)
            self.assertIn("actions/cache/restore@0057852bfaa89a56745cba8c7296529d2fc39830", block, job_id)
            self.assertEqual(
                block.count("if: github.ref == 'refs/heads/main' && steps."),
                3,
                job_id,
            )
            self.assertIn(f"key: {lake_prefix}", block, job_id)
            self.assertIn(f"restore-keys: {lake_prefix}", block, job_id)
            self.assertIn("if: github.ref == 'refs/heads/main' && steps.build.outputs.save_lake == 'true'", block, job_id)
            self.assertIn("needs: gate-and-reuse", block, job_id)
            # actions/cache hashes `path:` into the cache version, so every restore/save pair must match exactly.
            restore_paths, save_paths = _parse_cache_steps(block)
            self.assertEqual(set(restore_paths.keys()), {"pion", "lean", "lake-build"}, job_id)
            self.assertEqual(restore_paths, save_paths, job_id)
            self.assertEqual(
                restore_paths["lake-build"],
                "${{ runner.temp }}/proofs-work/proj/.lake/build",
                job_id,
            )
        self.assertIn("needs.gate-and-reuse.outputs.run_proofs != 'false'", proofs_block)
        self.assertIn("needs.gate-and-reuse.outputs.run_sqlite_proofs != 'false'", sqlite_block)

        gate_block = pgr._extract_job_block(PROOFS_WF_TEXT, "gate-and-reuse")
        self.assertIn("timeout-minutes: 1", gate_block)
        self.assertIn("actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02", gate_block)
        self.assertIn("retention-days: 7", gate_block)
        self.assertIn("PR_HEAD_SHA: ${{ github.event.pull_request.head.sha }}", gate_block)
        self.assertIn("/packages/*/pion.toml", gate_block)
        self.assertIn("/packages/*/*/pion.toml", gate_block)

        # Every workspace member manifest in the real repo must match non-cone single-segment patterns.
        sparse_patterns = [
            line.strip().lstrip("/")
            for line in gate_block.splitlines()
            if line.strip().startswith("/packages/")
        ]
        sparse_regexes = [_git_glob_to_regex(pat) for pat in sparse_patterns]
        for member in all_members:
            rel = f"{member}/pion.toml"
            self.assertTrue(
                any(rx.fullmatch(rel) is not None for rx in sparse_regexes),
                f"sparse-checkout misses {rel}",
            )

    def test_pr_path_gating_splits_proofs_and_sqlite_proofs(self) -> None:
        cases = [
            (["packages/crypto/src/lib.pion"], "true", "false", ("proofs",)),
            (["packages/crypto_accel/native/a.c"], "true", "false", ("proofs",)),
            (["proofs/run_proofs.sh"], "true", "false", ("proofs",)),
            (["proofs/TlsProofs/Basic.lean"], "true", "false", ("proofs",)),
            (["proofs/sqlite_notes/readme.md"], "true", "false", ("proofs",)),
            (["packages/sqlite_verify_core/src/lib.pion"], "false", "true", ("sqlite-proofs",)),
            (["proofs/sqlite/run.sh"], "false", "true", ("sqlite-proofs",)),
            (["proofs/sqlite"], "false", "true", ("sqlite-proofs",)),
            (["packages/sqlite/src/rows.pion"], "false", "false", ()),
            (["packages/seep/src/main.pion"], "false", "false", ()),
            (["pion.lock"], "true", "true", ("proofs", "sqlite-proofs")),
            (["scripts/proofs_build_trim.py"], "true", "true", ("proofs", "sqlite-proofs")),
            (["scripts/proofs_gate_reuse.py"], "true", "true", ("proofs", "sqlite-proofs")),
            (["scripts/ci_path_gate.py"], "true", "true", ("proofs", "sqlite-proofs")),
            ([".github/workflows/proofs.yml"], "true", "true", ("proofs", "sqlite-proofs")),
        ]
        hashes = _make_scope_hashes()
        for changed, want_proofs, want_sqlite, want_lines in cases:
            with self.subTest(changed=changed):
                with tempfile.TemporaryDirectory() as tmp:
                    proof_file = pathlib.Path(tmp) / "proof.txt"
                    out, _ = pgr.evaluate_gate_and_reuse(
                        _make_pr_env(proof_file),
                        REPO_ROOT,
                        get_changed_files=lambda _r, f=changed: f,
                        get_file_at_rev=_make_file_map(),
                        get_parents=lambda _r: [PARENT_SHA, PR_HEAD_SHA],
                        get_tree=lambda _r: BASE_TREE,
                        inspect_proof_pkgs=_stub_inspect_proof_pkgs,
                    )
                    self.assertEqual(out["run_proofs"], want_proofs)
                    self.assertEqual(out["run_sqlite_proofs"], want_sqlite)
                    if want_lines:
                        self.assertEqual(out["write_proof"], "true")
                        parsed = pgr.parse_proof_text(proof_file.read_text(encoding="utf-8"))
                        self.assertEqual(set(parsed.keys()), set(want_lines))
                        for jid in want_lines:
                            self.assertEqual(parsed[jid], (PR_RUN_ID, PR_HEAD_SHA, hashes[jid]))
                    else:
                        self.assertEqual(out["write_proof"], "false")
                        self.assertFalse(proof_file.exists())

    def test_unrelated_pion_toml_and_non_pion_rev_ci_yml_skip_both(self) -> None:
        ci_comment_changed = CI_WF_TEXT + "\n# harmless comment\n"
        with tempfile.TemporaryDirectory() as tmp:
            proof_file = pathlib.Path(tmp) / "proof.txt"
            out, _ = pgr.evaluate_gate_and_reuse(
                _make_pr_env(proof_file),
                REPO_ROOT,
                get_changed_files=lambda _r: [ci_path_gate.ROOT_MANIFEST_PATH, pgr.CI_WORKFLOW_PATH],
                get_file_at_rev=_make_file_map(
                    base_toml=CANONICAL_MANIFEST,
                    head_toml=CANONICAL_MANIFEST_UNRELATED,
                    base_ci=CI_WF_TEXT,
                    head_ci=ci_comment_changed,
                ),
                get_parents=lambda _r: [PARENT_SHA, PR_HEAD_SHA],
                get_tree=lambda _r: BASE_TREE,
                inspect_proof_pkgs=_stub_inspect_proof_pkgs,
            )
            self.assertEqual(out, {"run_proofs": "false", "run_sqlite_proofs": "false", "write_proof": "false"})

    def test_pion_rev_change_and_non_canonical_pion_toml_trigger_both(self) -> None:
        new_rev = "9" * 40
        ci_bumped = CI_WF_TEXT.replace(f"  PION_REV: {PION_REV}", f"  PION_REV: {new_rev}", 1)
        with tempfile.TemporaryDirectory() as tmp:
            proof_file = pathlib.Path(tmp) / "proof.txt"
            out_rev, _ = pgr.evaluate_gate_and_reuse(
                _make_pr_env(proof_file),
                REPO_ROOT,
                get_changed_files=lambda _r: [pgr.CI_WORKFLOW_PATH],
                get_file_at_rev=_make_file_map(base_ci=CI_WF_TEXT, head_ci=ci_bumped),
                get_parents=lambda _r: [PARENT_SHA, PR_HEAD_SHA],
                get_tree=lambda _r: BASE_TREE,
                inspect_proof_pkgs=_stub_inspect_proof_pkgs,
            )
            self.assertEqual(out_rev, {"run_proofs": "true", "run_sqlite_proofs": "true", "write_proof": "true"})

        non_canon = CANONICAL_MANIFEST + "\n[profile.release]\nopt = 'fast'\n"
        with tempfile.TemporaryDirectory() as tmp:
            proof_file = pathlib.Path(tmp) / "proof.txt"
            out_toml, _ = pgr.evaluate_gate_and_reuse(
                _make_pr_env(proof_file),
                REPO_ROOT,
                get_changed_files=lambda _r: [ci_path_gate.ROOT_MANIFEST_PATH],
                get_file_at_rev=_make_file_map(base_toml=CANONICAL_MANIFEST, head_toml=non_canon),
                get_parents=lambda _r: [PARENT_SHA, PR_HEAD_SHA],
                get_tree=lambda _r: BASE_TREE,
                inspect_proof_pkgs=_stub_inspect_proof_pkgs,
            )
            self.assertEqual(out_toml, {"run_proofs": "true", "run_sqlite_proofs": "true", "write_proof": "false"})

    def test_root_manifest_projection_ignores_unrelated_member(self) -> None:
        h1 = _make_scope_hashes(manifest=CANONICAL_MANIFEST)
        h2 = _make_scope_hashes(manifest=CANONICAL_MANIFEST_UNRELATED)
        self.assertEqual(h1, h2)

        changed_crypto = CANONICAL_MANIFEST.replace(
            'crypto = { path = "packages/crypto" }',
            'crypto = { path = "packages/crypto_alt" }',
        )
        h3 = _make_scope_hashes(manifest=changed_crypto)
        self.assertNotEqual(h1["proofs"], h3["proofs"])
        self.assertEqual(h1["sqlite-proofs"], h3["sqlite-proofs"])

    def test_workspace_member_manifest_integrity_and_name_collision(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = pathlib.Path(tmp)
            proof_roots = ("packages/wireguard", "packages/tls13")
            for pkg in ("wireguard", "tls13", "crypto", "sqlite_verify_core"):
                _write_pkg_manifest(root, f"packages/{pkg}", pkg)
            base_manifest = (
                '[workspace]\nmembers = [\n'
                '    "packages/crypto",\n'
                '    "packages/sqlite_verify_core",\n'
                '    "packages/tls13",\n'
                '    "packages/wireguard",\n'
                ']\n'
            )
            ok_map = pgr.inspect_proof_pkg_names(root, base_manifest, proof_roots)
            self.assertEqual(ok_map, {"tls13": ["packages/tls13"], "wireguard": ["packages/wireguard"]})

            # Adding an unrelated valid member leaves proofs scope_hash unchanged.
            _write_pkg_manifest(root, "packages/extra_pkg", "extra_pkg")
            extended_manifest = base_manifest.replace(
                '    "packages/crypto",\n',
                '    "packages/crypto",\n    "packages/extra_pkg",\n',
            )
            ext_map = pgr.inspect_proof_pkg_names(root, extended_manifest, proof_roots)
            self.assertEqual(ext_map, ok_map)
            self.assertEqual(
                _make_scope_hashes(manifest=base_manifest, proof_pkg_members=ok_map)["proofs"],
                _make_scope_hashes(manifest=extended_manifest, proof_pkg_members=ext_map)["proofs"],
            )

            # Missing member manifest fails closed.
            missing_manifest = base_manifest.replace(
                '    "packages/crypto",\n',
                '    "packages/crypto",\n    "packages/missing_pkg",\n',
            )
            with self.assertRaises(pgr.GateReuseError):
                pgr.inspect_proof_pkg_names(root, missing_manifest, proof_roots)

            # Unparseable member manifest fails closed.
            bad_toml = root / "packages" / "broken_pkg" / "pion.toml"
            bad_toml.parent.mkdir(parents=True)
            bad_toml.write_text("[package\nname = ", encoding="utf-8")
            broken_manifest = base_manifest.replace(
                '    "packages/crypto",\n',
                '    "packages/broken_pkg",\n    "packages/crypto",\n',
            )
            with self.assertRaises(pgr.GateReuseError):
                pgr.inspect_proof_pkg_names(root, broken_manifest, proof_roots)

            # Missing [package].name fails closed.
            noname = root / "packages" / "noname_pkg" / "pion.toml"
            noname.parent.mkdir(parents=True)
            noname.write_text('[package]\nversion = "0.1.0"\n', encoding="utf-8")
            noname_manifest = base_manifest.replace(
                '    "packages/crypto",\n',
                '    "packages/crypto",\n    "packages/noname_pkg",\n',
            )
            with self.assertRaises(pgr.GateReuseError):
                pgr.inspect_proof_pkg_names(root, noname_manifest, proof_roots)

            # Colliding non-proof member declaring [package].name = "wireguard" fails closed.
            _write_pkg_manifest(root, "packages/sneaky", "wireguard")
            colliding_manifest = base_manifest.replace(
                '    "packages/crypto",\n',
                '    "packages/crypto",\n    "packages/sneaky",\n',
            )
            with self.assertRaises(pgr.GateReuseError):
                pgr.inspect_proof_pkg_names(root, colliding_manifest, proof_roots)

            # On pull_request touching only unrelated file, collision forces proofs=true, write_proof=false, sqlite=false.
            proof_file = root / "proof.txt"
            out_pr, _ = pgr.evaluate_gate_and_reuse(
                _make_pr_env(proof_file),
                REPO_ROOT,
                get_changed_files=lambda _r: ["packages/seep/src/main.pion"],
                get_file_at_rev=_make_file_map(head_toml=colliding_manifest),
                get_parents=lambda _r: [PARENT_SHA, PR_HEAD_SHA],
                get_tree=lambda _r: BASE_TREE,
                inspect_proof_pkgs=lambda _r, m, pr: pgr.inspect_proof_pkg_names(root, m, pr),
            )
            self.assertEqual(out_pr, {"run_proofs": "true", "run_sqlite_proofs": "false", "write_proof": "false"})
            self.assertFalse(proof_file.exists())

            # On push:main, collision forces proofs=true with no API reuse, while sqlite-proofs remains unaffected.
            api_calls: list[str] = []
            out_main, reasons_main = pgr.evaluate_gate_and_reuse(
                _make_main_env(),
                REPO_ROOT,
                get_json=lambda p: api_calls.append(p),
                download_bytes=lambda u, _m: api_calls.append(u) or b"",
                get_changed_files=lambda _r: ["packages/seep/src/main.pion"],
                get_file_at_rev=_make_file_map(head_toml=colliding_manifest),
                get_parents=lambda _r: [PARENT_SHA],
                get_tree=lambda _r: BASE_TREE,
                inspect_proof_pkgs=lambda _r, m, pr: pgr.inspect_proof_pkg_names(root, m, pr),
            )
            self.assertEqual(out_main, {"run_proofs": "true", "run_sqlite_proofs": "false", "write_proof": "false"})
            self.assertIn("collision", reasons_main["proofs"])
            self.assertEqual(api_calls, [])

    def test_pr_non_two_parent_fails_closed_without_writing_proof(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            proof_file = pathlib.Path(tmp) / "proof.txt"
            out, _ = pgr.evaluate_gate_and_reuse(
                _make_pr_env(proof_file),
                REPO_ROOT,
                get_changed_files=lambda _r: ["packages/seep/src/main.pion"],
                get_file_at_rev=_make_file_map(),
                get_parents=lambda _r: [PARENT_SHA],
                get_tree=lambda _r: BASE_TREE,
                inspect_proof_pkgs=_stub_inspect_proof_pkgs,
            )
            self.assertEqual(out, {"run_proofs": "true", "run_sqlite_proofs": "true", "write_proof": "false"})
            self.assertFalse(proof_file.exists())

    def test_root_manifest_read_failure_fails_closed_without_unbound_error(self) -> None:
        base_getter = _make_file_map()

        def fail_head_manifest(root: pathlib.Path, rev: str, path: str) -> str:
            if rev == "HEAD" and path == ci_path_gate.ROOT_MANIFEST_PATH:
                raise ci_path_gate.GateError("cannot read HEAD:pion.toml")
            return base_getter(root, rev, path)

        cases = [
            ("push_sqlite_only", _make_main_env(), ["packages/sqlite_verify_core/src/lib.pion"], [PARENT_SHA], None),
            ("push_pion_lock", _make_main_env(), ["pion.lock"], [PARENT_SHA], None),
            (
                "push_batch",
                _make_main_env(PUSH_BEFORE=BATCH_BEFORE_SHA),
                [],
                [PARENT_SHA],
                lambda _r, _b: None,
            ),
            (
                "pr_sqlite_only",
                _make_pr_env(REPO_ROOT / "unused-proof.txt"),
                ["packages/sqlite_verify_core/src/lib.pion"],
                [PARENT_SHA, PR_HEAD_SHA],
                None,
            ),
        ]
        for label, env, changed, parents, range_fn in cases:
            with self.subTest(label=label):
                calls: list[str] = []
                kwargs: dict[str, object] = {
                    "get_json": lambda path, c=calls: c.append(path),
                    "download_bytes": lambda url, _m, c=calls: c.append(url) or b"",
                    "get_changed_files": lambda _r, f=changed: f,
                    "get_file_at_rev": fail_head_manifest,
                    "get_parents": lambda _r, ps=parents: ps,
                    "get_tree": lambda _r: BASE_TREE,
                    "inspect_proof_pkgs": _stub_inspect_proof_pkgs,
                }
                if range_fn is not None:
                    kwargs["get_range_changed_files"] = range_fn
                out, reasons = pgr.evaluate_gate_and_reuse(env, REPO_ROOT, **kwargs)
                self.assertEqual(out, {"run_proofs": "true", "run_sqlite_proofs": "true", "write_proof": "false"})
                self.assertIn("cannot read HEAD:pion.toml", reasons["proofs"])
                self.assertIn("cannot read HEAD:pion.toml", reasons["sqlite-proofs"])
                self.assertEqual(calls, [])

    def test_push_main_invalid_push_before_or_parents_fail_closed_zero_api(self) -> None:
        cases = [
            ("missing_before", {"PUSH_BEFORE": ""}, [PARENT_SHA]),
            ("malformed_before", {"PUSH_BEFORE": "not-a-sha"}, [PARENT_SHA]),
            ("trailing_newline_before", {"PUSH_BEFORE": "a" * 40 + "\n"}, [PARENT_SHA]),
            ("zero_before", {"PUSH_BEFORE": "0" * 40}, [PARENT_SHA]),
            ("zero_parents", {}, []),
            ("two_parents", {}, [PARENT_SHA, OTHER_SHA]),
        ]
        for label, env_over, parents in cases:
            with self.subTest(label=label):
                calls: list[str] = []
                out, _ = pgr.evaluate_gate_and_reuse(
                    _make_main_env(**env_over),
                    REPO_ROOT,
                    get_json=lambda path, c=calls: c.append(path),
                    download_bytes=lambda url, _m, c=calls: c.append(url) or b"",
                    get_changed_files=lambda _r: ["packages/seep/src/main.pion"],
                    get_file_at_rev=_make_file_map(),
                    get_parents=lambda _r, ps=parents: ps,
                    get_tree=lambda _r: BASE_TREE,
                    inspect_proof_pkgs=_stub_inspect_proof_pkgs,
                )
                self.assertEqual(out, {"run_proofs": "true", "run_sqlite_proofs": "true", "write_proof": "false"})
                self.assertEqual(calls, [])

        # Single-line regexes reject trailing newline characters.
        self.assertIsNone(pgr._SHA_RE.fullmatch("a" * 40 + "\n"))
        self.assertIsNone(pgr._SHA256_RE.fullmatch("a" * 64 + "\n"))
        self.assertIsNone(pgr._REPO_RE.fullmatch(REPO + "\n"))
        self.assertIsNone(pgr._SAFE_TOKEN_RE.fullmatch("Linux\n"))
        self.assertIsNone(pgr._PKG_NAME_RE.fullmatch("crypto\n"))
        self.assertIsNone(pgr._POS_INT_RE.fullmatch("42\n"))

    def test_push_main_single_commit_irrelevant_makes_zero_api_calls(self) -> None:
        calls: list[str] = []
        out, _ = pgr.evaluate_gate_and_reuse(
            _make_main_env(),
            REPO_ROOT,
            get_json=lambda path: calls.append(path),
            download_bytes=lambda url, _m: calls.append(url) or b"",
            get_changed_files=lambda _r: ["packages/seep/src/main.pion"],
            get_file_at_rev=_make_file_map(),
            get_parents=lambda _r: [PARENT_SHA],
            get_tree=lambda _r: BASE_TREE,
            inspect_proof_pkgs=_stub_inspect_proof_pkgs,
        )
        self.assertEqual(out, {"run_proofs": "false", "run_sqlite_proofs": "false", "write_proof": "false"})
        self.assertEqual(calls, [])

    def test_push_main_batch_range_invalidating_edit_local_and_compare_api(self) -> None:
        # Local range includes proofs.yml from an earlier commit in PUSH_BEFORE..HEAD -> 0 API calls.
        calls: list[str] = []
        out_local, reasons_local = pgr.evaluate_gate_and_reuse(
            _make_main_env(PUSH_BEFORE=BATCH_BEFORE_SHA),
            REPO_ROOT,
            get_json=lambda path: calls.append(path),
            download_bytes=lambda url, _m: calls.append(url) or b"",
            get_range_changed_files=lambda _r, _b: [".github/workflows/proofs.yml", "packages/seep/src/main.pion"],
            get_file_at_rev=_make_file_map(),
            get_parents=lambda _r: [PARENT_SHA],
            get_tree=lambda _r: BASE_TREE,
            inspect_proof_pkgs=_stub_inspect_proof_pkgs,
        )
        self.assertEqual(out_local, {"run_proofs": "true", "run_sqlite_proofs": "true", "write_proof": "false"})
        self.assertIn("reuse-invalidating", reasons_local["proofs"])
        self.assertEqual(calls, [])

        # Shallow clone fallback to compare API: invalidating file, bad status, commit cap, file cap, rename.
        compare_cases = [
            ("touched_workflow", {"status": "ahead", "total_commits": 2, "files": [{"filename": pgr.WORKFLOW_PATH}]}),
            (
                "renamed_gate",
                {
                    "status": "ahead",
                    "total_commits": 2,
                    "files": [{"filename": "scripts/other.py", "previous_filename": "scripts/ci_path_gate.py"}],
                },
            ),
            ("bad_status", {"status": "diverged", "total_commits": 2, "files": []}),
            ("too_many_commits", {"status": "ahead", "total_commits": 251, "files": []}),
            (
                "truncated_files",
                {"status": "ahead", "total_commits": 2, "files": [{"filename": f"f{i}.txt"} for i in range(300)]},
            ),
        ]
        for label, doc in compare_cases:
            with self.subTest(label=label):
                seen: list[str] = []

                def fake_get(path: str, payload=doc, s=seen):
                    s.append(path)
                    if path == f"repos/{REPO}/compare/{BATCH_BEFORE_SHA}...{MAIN_SHA}":
                        return payload
                    raise AssertionError(f"should stop after compare fail-closed: {path}")

                out_api, _ = pgr.evaluate_gate_and_reuse(
                    _make_main_env(PUSH_BEFORE=BATCH_BEFORE_SHA),
                    REPO_ROOT,
                    get_json=fake_get,
                    download_bytes=lambda _u, _m: (_ for _ in ()).throw(AssertionError("no downloads")),
                    get_range_changed_files=lambda _r, _b: None,
                    get_file_at_rev=_make_file_map(),
                    get_parents=lambda _r: [PARENT_SHA],
                    get_tree=lambda _r: BASE_TREE,
                    inspect_proof_pkgs=_stub_inspect_proof_pkgs,
                )
                self.assertEqual(out_api, {"run_proofs": "true", "run_sqlite_proofs": "true", "write_proof": "false"})
                self.assertEqual(seen, [f"repos/{REPO}/compare/{BATCH_BEFORE_SHA}...{MAIN_SHA}"])

    def test_push_main_reuse_hit_single_job_and_skips_unrelated_job(self) -> None:
        hashes = _make_scope_hashes()
        proof_zip = _make_zip(
            [(pgr.PROOF_FILE_NAME, f"{pgr.format_proof_line(str(PR_RUN_ID), PR_HEAD_SHA, 'proofs', hashes['proofs'])}\n".encode("utf-8"))]
        )
        lake_fetches = 0

        def fake_get(path: str):
            nonlocal lake_fetches
            if path.startswith(TOOLCHAIN_API_PREFIX):
                return _b64(TOOLCHAIN_BYTES)
            if path.startswith(LAKE_MANIFEST_API_PREFIX):
                lake_fetches += 1
                self.assertIn(f"ref={PION_REV}", path)
                return _b64(LAKE_MANIFEST_BYTES)
            if path.startswith(f"repos/{REPO}/actions/caches?"):
                q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                key = q["key"][0]
                if key in (f"pionc-Linux-X64-{PION_REV}-v1", PROOFS_LEAN_KEY):
                    return {"total_count": 1, "actions_caches": [{"key": key, "ref": pgr.DEFAULT_BRANCH_REF, "size_in_bytes": 100}]}
                raise AssertionError(f"unexpected cache key: {key}")
            if path.startswith(f"repos/{REPO}/actions/workflows/proofs.yml/runs?"):
                q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                if q.get("event") == ["push"]:
                    return {
                        "workflow_runs": [
                            {
                                "id": PUSH_WARM_RUN_ID,
                                "head_sha": PREV_PUSH_SHA,
                                "event": "push",
                                "status": "completed",
                                "conclusion": "success",
                                "path": pgr.WORKFLOW_PATH,
                            }
                        ]
                    }
                if q.get("event") == ["pull_request"]:
                    return {"workflow_runs": [_make_pr_run(PR_RUN_ID, PR_HEAD_SHA)]}
            if path == f"repos/{REPO}/actions/runs/{PUSH_WARM_RUN_ID}/jobs?per_page=100":
                return {"total_count": 1, "jobs": [_make_job(pgr.JOB_NAMES["proofs"], PREV_PUSH_SHA)]}
            if path.startswith(f"repos/{REPO}/contents/{pgr.CI_WORKFLOW_PATH}?"):
                return _b64(CI_WF_TEXT)
            if path.startswith(f"repos/{REPO}/contents/{pgr.WORKFLOW_PATH}?"):
                return _b64(PROOFS_WF_TEXT)
            if path == f"repos/{REPO}/commits/{MAIN_SHA}/pulls":
                return [{"number": PR_NUMBER, "base": {"ref": "main"}, "head": {"sha": PR_HEAD_SHA, "repo": {"full_name": REPO}}}]
            if path == f"repos/{REPO}/actions/runs/{PR_RUN_ID}/jobs?per_page=100":
                return {
                    "total_count": 2,
                    "jobs": [
                        _make_job(pgr.JOB_NAMES["proofs"], PR_HEAD_SHA),
                        _make_job(pgr.JOB_NAMES["sqlite-proofs"], PR_HEAD_SHA, conclusion="skipped"),
                    ],
                }
            if path == f"repos/{REPO}/actions/runs/{PR_RUN_ID}/{ART_QUERY_PATH}":
                return {
                    "total_count": 1,
                    "artifacts": [
                        {
                            "name": pgr.ARTIFACT_NAME,
                            "expired": False,
                            "size_in_bytes": len(proof_zip),
                            "archive_download_url": f"https://api.github.com/repos/{REPO}/actions/artifacts/42/zip",
                        }
                    ],
                }
            raise AssertionError(f"unexpected GET: {path}")

        out, reasons = pgr.evaluate_gate_and_reuse(
            _make_main_env(),
            REPO_ROOT,
            get_json=fake_get,
            download_bytes=lambda url, _m: proof_zip,
            get_changed_files=lambda _r: ["packages/crypto/src/lib.pion"],
            get_file_at_rev=_make_file_map(),
            get_parents=lambda _r: [PARENT_SHA],
            get_tree=lambda _r: BASE_TREE,
            inspect_proof_pkgs=_stub_inspect_proof_pkgs,
        )
        self.assertEqual(out, {"run_proofs": "false", "run_sqlite_proofs": "false", "write_proof": "false"})
        self.assertEqual(lake_fetches, 1)
        self.assertIn("reused PR run 7001", reasons["proofs"])
        self.assertIn("no matching paths changed", reasons["sqlite-proofs"])

    def test_push_main_multi_commit_batch_reuses_both_via_fallback_and_memo(self) -> None:
        hashes = _make_scope_hashes()
        zip_proofs = _make_zip(
            [(pgr.PROOF_FILE_NAME, f"{pgr.format_proof_line(str(PR_RUN_ID), PR_HEAD_SHA, 'proofs', hashes['proofs'])}\n".encode("utf-8"))]
        )
        zip_sqlite = _make_zip(
            [(pgr.PROOF_FILE_NAME, f"{pgr.format_proof_line(str(FALLBACK_RUN_ID), OTHER_SHA, 'sqlite-proofs', hashes['sqlite-proofs'])}\n".encode("utf-8"))]
        )
        dl_urls: list[str] = []
        lake_fetches = 0

        def fake_get(path: str):
            nonlocal lake_fetches
            if path == f"repos/{REPO}/compare/{BATCH_BEFORE_SHA}...{MAIN_SHA}":
                return {
                    "status": "ahead",
                    "total_commits": 2,
                    "files": [{"filename": "packages/crypto/src/lib.pion"}],
                }
            if path.startswith(TOOLCHAIN_API_PREFIX):
                return _b64(TOOLCHAIN_BYTES)
            if path.startswith(LAKE_MANIFEST_API_PREFIX):
                lake_fetches += 1
                return _b64(LAKE_MANIFEST_BYTES)
            if path.startswith(f"repos/{REPO}/actions/caches?"):
                q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                key = q["key"][0]
                if key in (f"pionc-Linux-X64-{PION_REV}-v1", PROOFS_LEAN_KEY, SQLITE_LEAN_KEY):
                    return {"total_count": 1, "actions_caches": [{"key": key, "ref": pgr.DEFAULT_BRANCH_REF, "size_in_bytes": 10}]}
                raise AssertionError(f"unexpected cache key: {key}")
            if path.startswith(f"repos/{REPO}/actions/workflows/proofs.yml/runs?"):
                q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                if q.get("event") == ["push"]:
                    return {
                        "workflow_runs": [
                            {
                                "id": PUSH_WARM_RUN_ID,
                                "head_sha": PREV_PUSH_SHA,
                                "event": "push",
                                "status": "completed",
                                "conclusion": "success",
                                "path": pgr.WORKFLOW_PATH,
                            }
                        ]
                    }
                if q.get("head_sha") == [PR_HEAD_SHA]:
                    return {"workflow_runs": [_make_pr_run(PR_RUN_ID, PR_HEAD_SHA)]}
                return {
                    "workflow_runs": [
                        _make_pr_run(PR_RUN_ID, PR_HEAD_SHA),
                        _make_pr_run(FALLBACK_RUN_ID, OTHER_SHA, pr_num=OTHER_PR_NUMBER),
                    ]
                }
            if path == f"repos/{REPO}/actions/runs/{PUSH_WARM_RUN_ID}/jobs?per_page=100":
                return {
                    "total_count": 2,
                    "jobs": [
                        _make_job(pgr.JOB_NAMES["proofs"], PREV_PUSH_SHA),
                        _make_job(pgr.JOB_NAMES["sqlite-proofs"], PREV_PUSH_SHA),
                    ],
                }
            if path.startswith(f"repos/{REPO}/contents/{pgr.CI_WORKFLOW_PATH}?"):
                return _b64(CI_WF_TEXT)
            if path.startswith(f"repos/{REPO}/contents/{pgr.WORKFLOW_PATH}?"):
                return _b64(PROOFS_WF_TEXT)
            if path == f"repos/{REPO}/commits/{MAIN_SHA}/pulls":
                return [{"number": PR_NUMBER, "base": {"ref": "main"}, "head": {"sha": PR_HEAD_SHA, "repo": {"full_name": REPO}}}]
            if path == f"repos/{REPO}/actions/runs/{PR_RUN_ID}/jobs?per_page=100":
                return {"total_count": 1, "jobs": [_make_job(pgr.JOB_NAMES["proofs"], PR_HEAD_SHA)]}
            if path == f"repos/{REPO}/actions/runs/{PR_RUN_ID}/{ART_QUERY_PATH}":
                return {
                    "total_count": 1,
                    "artifacts": [
                        {
                            "name": pgr.ARTIFACT_NAME,
                            "expired": False,
                            "size_in_bytes": len(zip_proofs),
                            "archive_download_url": f"https://api.github.com/repos/{REPO}/actions/artifacts/1/zip",
                        }
                    ],
                }
            if path == f"repos/{REPO}/actions/runs/{FALLBACK_RUN_ID}/jobs?per_page=100":
                return {"total_count": 1, "jobs": [_make_job(pgr.JOB_NAMES["sqlite-proofs"], OTHER_SHA)]}
            if path == f"repos/{REPO}/actions/runs/{FALLBACK_RUN_ID}/{ART_QUERY_PATH}":
                return {
                    "total_count": 1,
                    "artifacts": [
                        {
                            "name": pgr.ARTIFACT_NAME,
                            "expired": False,
                            "size_in_bytes": len(zip_sqlite),
                            "archive_download_url": f"https://api.github.com/repos/{REPO}/actions/artifacts/2/zip",
                        }
                    ],
                }
            raise AssertionError(f"unexpected GET: {path}")

        def fake_dl(url: str, _max: int) -> bytes:
            dl_urls.append(url)
            return zip_proofs if url.endswith("/1/zip") else zip_sqlite

        out, reasons = pgr.evaluate_gate_and_reuse(
            _make_main_env(PUSH_BEFORE=BATCH_BEFORE_SHA),
            REPO_ROOT,
            get_json=fake_get,
            download_bytes=fake_dl,
            get_range_changed_files=lambda _r, _b: None,
            get_file_at_rev=_make_file_map(),
            get_parents=lambda _r: [PARENT_SHA],
            get_tree=lambda _r: BASE_TREE,
            inspect_proof_pkgs=_stub_inspect_proof_pkgs,
        )
        self.assertEqual(out, {"run_proofs": "false", "run_sqlite_proofs": "false", "write_proof": "false"})
        self.assertIn("reused PR run 7001", reasons["proofs"])
        self.assertIn("reused PR run 7002", reasons["sqlite-proofs"])
        self.assertEqual(len(dl_urls), 2)
        self.assertEqual(lake_fetches, 1)

    def test_exact_lean_cache_hash_and_lake_manifest_failure_refuse_skip(self) -> None:
        # Order matters: hash(tc) || hash(lake_manifest), not reversed.
        fwd = pgr.compute_lean_cache_hash(TOOLCHAIN_BYTES, LAKE_MANIFEST_BYTES)
        rev = pgr.compute_lean_cache_hash(LAKE_MANIFEST_BYTES, TOOLCHAIN_BYTES)
        self.assertNotEqual(fwd, rev)

        # Only a cache with a different lake-manifest hash exists under the same prefix -> must stay cold.
        def fake_get_wrong_lm(path: str):
            if path.startswith(TOOLCHAIN_API_PREFIX):
                return _b64(TOOLCHAIN_BYTES)
            if path.startswith(LAKE_MANIFEST_API_PREFIX):
                return _b64(LAKE_MANIFEST_BYTES)
            if path.startswith(f"repos/{REPO}/actions/caches?"):
                q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                key = q["key"][0]
                if key == f"pionc-Linux-X64-{PION_REV}-v1":
                    return {"total_count": 1, "actions_caches": [{"key": key, "ref": pgr.DEFAULT_BRANCH_REF, "size_in_bytes": 10}]}
                self.assertEqual(key, PROOFS_LEAN_KEY)
                return {
                    "total_count": 1,
                    "actions_caches": [{"key": OTHER_PROOFS_LEAN_KEY, "ref": pgr.DEFAULT_BRANCH_REF, "size_in_bytes": 20}],
                }
            raise AssertionError(f"should not query PRs on mismatched lean hash: {path}")

        out_mismatch, reasons_mismatch = pgr.evaluate_gate_and_reuse(
            _make_main_env(),
            REPO_ROOT,
            get_json=fake_get_wrong_lm,
            download_bytes=lambda _u, _m: (_ for _ in ()).throw(AssertionError("no downloads")),
            get_changed_files=lambda _r: ["packages/crypto/src/lib.pion"],
            get_file_at_rev=_make_file_map(),
            get_parents=lambda _r: [PARENT_SHA],
            get_tree=lambda _r: BASE_TREE,
            inspect_proof_pkgs=_stub_inspect_proof_pkgs,
        )
        self.assertEqual(out_mismatch["run_proofs"], "true")
        self.assertIn("cache cold", reasons_mismatch["proofs"])

        # lake-manifest.json fetch failure -> fail-closed cold.
        def fake_get_lm_fail(path: str):
            if path.startswith(TOOLCHAIN_API_PREFIX):
                return _b64(TOOLCHAIN_BYTES)
            if path.startswith(LAKE_MANIFEST_API_PREFIX):
                raise urllib.error.URLError("boom")
            if path.startswith(f"repos/{REPO}/actions/caches?"):
                q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                key = q["key"][0]
                return {"total_count": 1, "actions_caches": [{"key": key, "ref": pgr.DEFAULT_BRANCH_REF, "size_in_bytes": 10}]}
            raise AssertionError(f"unexpected GET: {path}")

        out_fail, reasons_fail = pgr.evaluate_gate_and_reuse(
            _make_main_env(),
            REPO_ROOT,
            get_json=fake_get_lm_fail,
            download_bytes=lambda _u, _m: (_ for _ in ()).throw(AssertionError("no downloads")),
            get_changed_files=lambda _r: ["packages/crypto/src/lib.pion"],
            get_file_at_rev=_make_file_map(),
            get_parents=lambda _r: [PARENT_SHA],
            get_tree=lambda _r: BASE_TREE,
            inspect_proof_pkgs=_stub_inspect_proof_pkgs,
        )
        self.assertEqual(out_fail["run_proofs"], "true")
        self.assertIn("lake-manifest.json", reasons_fail["proofs"])

    def test_push_main_cold_cache_or_missing_warmer_refuses_skip(self) -> None:
        # Case 1: lean cache cold.
        def fake_get_cold(path: str):
            if path.startswith(TOOLCHAIN_API_PREFIX):
                return _b64(TOOLCHAIN_BYTES)
            if path.startswith(LAKE_MANIFEST_API_PREFIX):
                return _b64(LAKE_MANIFEST_BYTES)
            if path.startswith(f"repos/{REPO}/actions/caches?"):
                q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                key = q["key"][0]
                if key == f"pionc-Linux-X64-{PION_REV}-v1":
                    return {"total_count": 1, "actions_caches": [{"key": key, "ref": pgr.DEFAULT_BRANCH_REF, "size_in_bytes": 10}]}
                return {"total_count": 0, "actions_caches": []}
            raise AssertionError(f"should not query PRs on cold cache: {path}")

        out, reasons = pgr.evaluate_gate_and_reuse(
            _make_main_env(),
            REPO_ROOT,
            get_json=fake_get_cold,
            download_bytes=lambda _u, _m: (_ for _ in ()).throw(AssertionError("no downloads")),
            get_changed_files=lambda _r: ["packages/crypto/src/lib.pion"],
            get_file_at_rev=_make_file_map(),
            get_parents=lambda _r: [PARENT_SHA],
            get_tree=lambda _r: BASE_TREE,
            inspect_proof_pkgs=_stub_inspect_proof_pkgs,
        )
        self.assertEqual(out["run_proofs"], "true")
        self.assertEqual(out["run_sqlite_proofs"], "false")
        self.assertIn("cache cold", reasons["proofs"])

        # Case 2: caches exist, but prior push:main run had another PION_REV.
        def fake_get_rev_mismatch(path: str):
            if path.startswith(TOOLCHAIN_API_PREFIX):
                return _b64(TOOLCHAIN_BYTES)
            if path.startswith(LAKE_MANIFEST_API_PREFIX):
                return _b64(LAKE_MANIFEST_BYTES)
            if path.startswith(f"repos/{REPO}/actions/caches?"):
                q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                key = q["key"][0]
                return {"total_count": 1, "actions_caches": [{"key": key, "ref": pgr.DEFAULT_BRANCH_REF, "size_in_bytes": 10}]}
            if path.startswith(f"repos/{REPO}/actions/workflows/proofs.yml/runs?"):
                return {
                    "workflow_runs": [
                        {
                            "id": PUSH_WARM_RUN_ID,
                            "head_sha": PREV_PUSH_SHA,
                            "event": "push",
                            "status": "completed",
                            "conclusion": "success",
                            "path": pgr.WORKFLOW_PATH,
                        }
                    ]
                }
            if path == f"repos/{REPO}/actions/runs/{PUSH_WARM_RUN_ID}/jobs?per_page=100":
                return {"total_count": 1, "jobs": [_make_job(pgr.JOB_NAMES["proofs"], PREV_PUSH_SHA)]}
            if path.startswith(f"repos/{REPO}/contents/{pgr.CI_WORKFLOW_PATH}?"):
                return _b64(CI_WF_TEXT.replace(PION_REV, "d" * 40))
            raise AssertionError(f"unexpected GET: {path}")

        out2, reasons2 = pgr.evaluate_gate_and_reuse(
            _make_main_env(),
            REPO_ROOT,
            get_json=fake_get_rev_mismatch,
            download_bytes=lambda _u, _m: (_ for _ in ()).throw(AssertionError("no downloads")),
            get_changed_files=lambda _r: ["packages/crypto/src/lib.pion"],
            get_file_at_rev=_make_file_map(),
            get_parents=lambda _r: [PARENT_SHA],
            get_tree=lambda _r: BASE_TREE,
            inspect_proof_pkgs=_stub_inspect_proof_pkgs,
        )
        self.assertEqual(out2["run_proofs"], "true")
        self.assertIn("no prior push:main run warmed", reasons2["proofs"])

    def test_push_main_invalidating_script_change_disables_reuse(self) -> None:
        out, reasons = pgr.evaluate_gate_and_reuse(
            _make_main_env(),
            REPO_ROOT,
            get_json=lambda path: (_ for _ in ()).throw(AssertionError(f"unexpected API call: {path}")),
            download_bytes=lambda _u, _m: (_ for _ in ()).throw(AssertionError("no downloads")),
            get_changed_files=lambda _r: ["scripts/proofs_gate_reuse.py"],
            get_file_at_rev=_make_file_map(),
            get_parents=lambda _r: [PARENT_SHA],
            get_tree=lambda _r: BASE_TREE,
            inspect_proof_pkgs=_stub_inspect_proof_pkgs,
        )
        self.assertEqual(out, {"run_proofs": "true", "run_sqlite_proofs": "true", "write_proof": "false"})
        self.assertIn("reuse-invalidating", reasons["proofs"])

    def test_filter_same_repo_pr_runs_checks_target_branch_number_and_head_sha(self) -> None:
        good = _make_pr_run(10, PR_HEAD_SHA, pr_num=PR_NUMBER, base_ref="main")
        bad_missing = _make_pr_run(11, PR_HEAD_SHA, pull_requests=[])
        bad_base = _make_pr_run(12, PR_HEAD_SHA, pr_num=PR_NUMBER, base_ref="develop")
        bad_head = _make_pr_run(
            13,
            PR_HEAD_SHA,
            pull_requests=[{"number": PR_NUMBER, "base": {"ref": "main"}, "head": {"sha": OTHER_SHA}}],
        )
        bad_fork = _make_pr_run(14, PR_HEAD_SHA, repo_full_name=FORK_REPO, pr_num=PR_NUMBER)
        bad_num = _make_pr_run(15, PR_HEAD_SHA, pr_num=OTHER_PR_NUMBER)

        filtered = pgr._filter_same_repo_pr_runs(
            [good, bad_missing, bad_base, bad_head, bad_fork, bad_num],
            REPO,
            expected_head_sha=PR_HEAD_SHA,
            expected_pr_num=PR_NUMBER,
        )
        self.assertEqual([r["id"] for r in filtered], [10])

        fallback_filtered = pgr._filter_same_repo_pr_runs(
            [good, bad_missing, bad_base, bad_head, bad_fork, bad_num],
            REPO,
        )
        self.assertEqual([r["id"] for r in fallback_filtered], [15, 10])

    def test_artifact_listing_truncation_and_expired_non_false_rejected(self) -> None:
        hashes = _make_scope_hashes()
        good_zip = _make_zip(
            [(pgr.PROOF_FILE_NAME, f"{pgr.format_proof_line(str(PR_RUN_ID), PR_HEAD_SHA, 'proofs', hashes['proofs'])}\n".encode("utf-8"))]
        )
        cases = [
            ("truncated", {"total_count": 2, "artifacts": [{"name": pgr.ARTIFACT_NAME, "expired": False, "size_in_bytes": len(good_zip), "archive_download_url": f"https://api.github.com/repos/{REPO}/actions/artifacts/1/zip"}]}),
            ("expired_none", {"total_count": 1, "artifacts": [{"name": pgr.ARTIFACT_NAME, "expired": None, "size_in_bytes": len(good_zip), "archive_download_url": f"https://api.github.com/repos/{REPO}/actions/artifacts/1/zip"}]}),
            ("expired_true", {"total_count": 1, "artifacts": [{"name": pgr.ARTIFACT_NAME, "expired": True, "size_in_bytes": len(good_zip), "archive_download_url": f"https://api.github.com/repos/{REPO}/actions/artifacts/1/zip"}]}),
        ]
        for label, art_payload in cases:
            with self.subTest(label=label):
                def fake_get(path: str, payload=art_payload):
                    if path.startswith(TOOLCHAIN_API_PREFIX):
                        return _b64(TOOLCHAIN_BYTES)
                    if path.startswith(LAKE_MANIFEST_API_PREFIX):
                        return _b64(LAKE_MANIFEST_BYTES)
                    if path.startswith(f"repos/{REPO}/actions/caches?"):
                        q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                        return {"total_count": 1, "actions_caches": [{"key": q["key"][0], "ref": pgr.DEFAULT_BRANCH_REF, "size_in_bytes": 10}]}
                    if path.startswith(f"repos/{REPO}/actions/workflows/proofs.yml/runs?"):
                        q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                        if q.get("event") == ["push"]:
                            return {"workflow_runs": [{"id": PUSH_WARM_RUN_ID, "head_sha": PREV_PUSH_SHA, "event": "push", "status": "completed", "conclusion": "success", "path": pgr.WORKFLOW_PATH}]}
                        return {"workflow_runs": [_make_pr_run(PR_RUN_ID, PR_HEAD_SHA)]}
                    if path == f"repos/{REPO}/actions/runs/{PUSH_WARM_RUN_ID}/jobs?per_page=100":
                        return {"total_count": 1, "jobs": [_make_job(pgr.JOB_NAMES["proofs"], PREV_PUSH_SHA)]}
                    if path.startswith(f"repos/{REPO}/contents/{pgr.CI_WORKFLOW_PATH}?"):
                        return _b64(CI_WF_TEXT)
                    if path.startswith(f"repos/{REPO}/contents/{pgr.WORKFLOW_PATH}?"):
                        return _b64(PROOFS_WF_TEXT)
                    if path == f"repos/{REPO}/commits/{MAIN_SHA}/pulls":
                        return [{"number": PR_NUMBER, "base": {"ref": "main"}, "head": {"sha": PR_HEAD_SHA, "repo": {"full_name": REPO}}}]
                    if path == f"repos/{REPO}/actions/runs/{PR_RUN_ID}/jobs?per_page=100":
                        return {"total_count": 1, "jobs": [_make_job(pgr.JOB_NAMES["proofs"], PR_HEAD_SHA)]}
                    if path == f"repos/{REPO}/actions/runs/{PR_RUN_ID}/{ART_QUERY_PATH}":
                        return payload
                    raise AssertionError(f"unexpected GET: {path}")

                out, _ = pgr.evaluate_gate_and_reuse(
                    _make_main_env(),
                    REPO_ROOT,
                    get_json=fake_get,
                    download_bytes=lambda _u, _m: (_ for _ in ()).throw(AssertionError("must not download")),
                    get_changed_files=lambda _r: ["packages/crypto/src/lib.pion"],
                    get_file_at_rev=_make_file_map(),
                    get_parents=lambda _r: [PARENT_SHA],
                    get_tree=lambda _r: BASE_TREE,
                    inspect_proof_pkgs=_stub_inspect_proof_pkgs,
                )
                self.assertEqual(out["run_proofs"], "true")

    def test_push_main_rejects_fork_pr_retried_run_and_malformed_proof(self) -> None:
        hashes = _make_scope_hashes()
        replayed_zip = _make_zip(
            [(pgr.PROOF_FILE_NAME, f"{pgr.format_proof_line('9999', PR_HEAD_SHA, 'proofs', hashes['proofs'])}\n".encode("utf-8"))]
        )

        def fake_get(path: str):
            if path.startswith(TOOLCHAIN_API_PREFIX):
                return _b64(TOOLCHAIN_BYTES)
            if path.startswith(LAKE_MANIFEST_API_PREFIX):
                return _b64(LAKE_MANIFEST_BYTES)
            if path.startswith(f"repos/{REPO}/actions/caches?"):
                q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                return {"total_count": 1, "actions_caches": [{"key": q["key"][0], "ref": pgr.DEFAULT_BRANCH_REF, "size_in_bytes": 10}]}
            if path.startswith(f"repos/{REPO}/actions/workflows/proofs.yml/runs?"):
                q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                if q.get("event") == ["push"]:
                    return {
                        "workflow_runs": [
                            {
                                "id": PUSH_WARM_RUN_ID,
                                "head_sha": PREV_PUSH_SHA,
                                "event": "push",
                                "status": "completed",
                                "conclusion": "success",
                                "path": pgr.WORKFLOW_PATH,
                            }
                        ]
                    }
                return {
                    "workflow_runs": [
                        _make_pr_run(7100, PR_HEAD_SHA, repo_full_name=FORK_REPO),
                        _make_pr_run(7101, PR_HEAD_SHA, run_attempt=2),
                        _make_pr_run(PR_RUN_ID, PR_HEAD_SHA),
                    ]
                }
            if path == f"repos/{REPO}/actions/runs/{PUSH_WARM_RUN_ID}/jobs?per_page=100":
                return {"total_count": 1, "jobs": [_make_job(pgr.JOB_NAMES["proofs"], PREV_PUSH_SHA)]}
            if path.startswith(f"repos/{REPO}/contents/{pgr.CI_WORKFLOW_PATH}?"):
                return _b64(CI_WF_TEXT)
            if path.startswith(f"repos/{REPO}/contents/{pgr.WORKFLOW_PATH}?"):
                return _b64(PROOFS_WF_TEXT)
            if path == f"repos/{REPO}/commits/{MAIN_SHA}/pulls":
                return [{"number": PR_NUMBER, "base": {"ref": "main"}, "head": {"sha": PR_HEAD_SHA, "repo": {"full_name": FORK_REPO}}}]
            if path == f"repos/{REPO}/actions/runs/{PR_RUN_ID}/jobs?per_page=100":
                return {"total_count": 1, "jobs": [_make_job(pgr.JOB_NAMES["proofs"], PR_HEAD_SHA)]}
            if path == f"repos/{REPO}/actions/runs/{PR_RUN_ID}/{ART_QUERY_PATH}":
                return {
                    "total_count": 1,
                    "artifacts": [
                        {
                            "name": pgr.ARTIFACT_NAME,
                            "expired": False,
                            "size_in_bytes": len(replayed_zip),
                            "archive_download_url": f"https://api.github.com/repos/{REPO}/actions/artifacts/9/zip",
                        }
                    ],
                }
            raise AssertionError(f"unexpected GET: {path}")

        out, _ = pgr.evaluate_gate_and_reuse(
            _make_main_env(),
            REPO_ROOT,
            get_json=fake_get,
            download_bytes=lambda _u, _m: replayed_zip,
            get_changed_files=lambda _r: ["packages/crypto/src/lib.pion"],
            get_file_at_rev=_make_file_map(),
            get_parents=lambda _r: [PARENT_SHA],
            get_tree=lambda _r: BASE_TREE,
            inspect_proof_pkgs=_stub_inspect_proof_pkgs,
        )
        self.assertEqual(out["run_proofs"], "true")

    def test_artifact_download_cap_enforced_at_five(self) -> None:
        runs = [_make_pr_run(7200 + i, f"{i:040x}") for i in range(8)]
        wrong_zip = _make_zip(
            [(pgr.PROOF_FILE_NAME, f"v1 1 {'a' * 40} proofs {'b' * 64}\n".encode("utf-8"))]
        )
        dl_count = 0

        def fake_get(path: str):
            if path.startswith(TOOLCHAIN_API_PREFIX):
                return _b64(TOOLCHAIN_BYTES)
            if path.startswith(LAKE_MANIFEST_API_PREFIX):
                return _b64(LAKE_MANIFEST_BYTES)
            if path.startswith(f"repos/{REPO}/actions/caches?"):
                q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                return {"total_count": 1, "actions_caches": [{"key": q["key"][0], "ref": pgr.DEFAULT_BRANCH_REF, "size_in_bytes": 10}]}
            if path.startswith(f"repos/{REPO}/actions/workflows/proofs.yml/runs?"):
                q = urllib.parse.parse_qs(urllib.parse.urlparse(path).query)
                if q.get("event") == ["push"]:
                    return {
                        "workflow_runs": [
                            {
                                "id": PUSH_WARM_RUN_ID,
                                "head_sha": PREV_PUSH_SHA,
                                "event": "push",
                                "status": "completed",
                                "conclusion": "success",
                                "path": pgr.WORKFLOW_PATH,
                            }
                        ]
                    }
                return {"workflow_runs": runs}
            if path == f"repos/{REPO}/actions/runs/{PUSH_WARM_RUN_ID}/jobs?per_page=100":
                return {"total_count": 1, "jobs": [_make_job(pgr.JOB_NAMES["proofs"], PREV_PUSH_SHA)]}
            if path.startswith(f"repos/{REPO}/contents/{pgr.CI_WORKFLOW_PATH}?"):
                return _b64(CI_WF_TEXT)
            if path.startswith(f"repos/{REPO}/contents/{pgr.WORKFLOW_PATH}?"):
                return _b64(PROOFS_WF_TEXT)
            if path == f"repos/{REPO}/commits/{MAIN_SHA}/pulls":
                return []
            for r in runs:
                rid = r["id"]
                if path == f"repos/{REPO}/actions/runs/{rid}/jobs?per_page=100":
                    return {"total_count": 1, "jobs": [_make_job(pgr.JOB_NAMES["proofs"], r["head_sha"])]}
                if path == f"repos/{REPO}/actions/runs/{rid}/{ART_QUERY_PATH}":
                    return {
                        "total_count": 1,
                        "artifacts": [
                            {
                                "name": pgr.ARTIFACT_NAME,
                                "expired": False,
                                "size_in_bytes": len(wrong_zip),
                                "archive_download_url": f"https://api.github.com/repos/{REPO}/actions/artifacts/{rid}/zip",
                            }
                        ],
                    }
            raise AssertionError(f"unexpected GET: {path}")

        def fake_dl(_u: str, _m: int) -> bytes:
            nonlocal dl_count
            dl_count += 1
            return wrong_zip

        out, reasons = pgr.evaluate_gate_and_reuse(
            _make_main_env(),
            REPO_ROOT,
            get_json=fake_get,
            download_bytes=fake_dl,
            get_changed_files=lambda _r: ["packages/crypto/src/lib.pion"],
            get_file_at_rev=_make_file_map(),
            get_parents=lambda _r: [PARENT_SHA],
            get_tree=lambda _r: BASE_TREE,
            inspect_proof_pkgs=_stub_inspect_proof_pkgs,
        )
        self.assertEqual(out["run_proofs"], "true")
        self.assertEqual(dl_count, pgr.MAX_ARTIFACT_DOWNLOADS)
        self.assertIn("cap reached", reasons["proofs"])

    def test_zip_bomb_path_traversal_symlink_and_malformed_text_rejected(self) -> None:
        valid_line = f"v1 123 {PR_HEAD_SHA} proofs {'a' * 64}\n".encode("utf-8")
        bad_zips = [
            ("path_traversal", _make_zip([("../proof.txt", valid_line)])),
            ("abs_path", _make_zip([("/proof.txt", valid_line)])),
            ("extra_file", _make_zip([(pgr.PROOF_FILE_NAME, valid_line), ("other.txt", b"x")])),
            ("symlink", _make_zip([(pgr.PROOF_FILE_NAME, valid_line)], symlink=True)),
            ("encrypted", _make_zip([(pgr.PROOF_FILE_NAME, valid_line)], encrypted=True)),
            ("zip_bomb", _make_zip([(pgr.PROOF_FILE_NAME, b"A" * (pgr.MAX_PROOF_FILE_BYTES + 1))])),
            ("oversized_raw", b"x" * (pgr.MAX_ARTIFACT_ZIP_BYTES + 1)),
            ("crlf", _make_zip([(pgr.PROOF_FILE_NAME, valid_line.replace(b"\n", b"\r\n"))])),
            ("duplicate_job", _make_zip([(pgr.PROOF_FILE_NAME, valid_line + valid_line)])),
            ("extra_field", _make_zip([(pgr.PROOF_FILE_NAME, b"v1 123 " + PR_HEAD_SHA.encode() + b" proofs " + (b"a" * 64) + b" extra\n")])),
            ("bad_sha", _make_zip([(pgr.PROOF_FILE_NAME, b"v1 123 badsha proofs " + (b"a" * 64) + b"\n")])),
        ]
        for label, data in bad_zips:
            with self.subTest(label=label):
                with self.assertRaises(pgr.GateReuseError):
                    pgr.parse_proof_artifact_zip(data)

    def test_redirect_strips_authorization_cross_host_and_rejects_http(self) -> None:
        handler = pgr._SafeHttpsRedirectHandler()
        req = urllib.request.Request(
            "https://api.github.com/repos/AFK-surf/pion-packages/actions/artifacts/1/zip",
            headers={"Authorization": "Bearer secret", "Cookie": "a=b"},
        )
        req.add_unredirected_header("Authorization", "Bearer secret")

        cross = handler.redirect_request(
            req,
            io.BytesIO(),
            302,
            "Found",
            {},
            "https://objects.githubusercontent.com/blob/123",
        )
        assert cross is not None
        self.assertNotIn("authorization", {k.lower() for k in cross.headers})
        self.assertNotIn("authorization", {k.lower() for k in cross.unredirected_hdrs})
        self.assertNotIn("cookie", {k.lower() for k in cross.headers})

        same = handler.redirect_request(
            req,
            io.BytesIO(),
            302,
            "Found",
            {},
            "https://api.github.com/other",
        )
        assert same is not None
        self.assertIn("authorization", {k.lower() for k in same.headers})

        port_diff = handler.redirect_request(
            req,
            io.BytesIO(),
            302,
            "Found",
            {},
            "https://api.github.com:8443/other",
        )
        assert port_diff is not None
        self.assertNotIn("authorization", {k.lower() for k in port_diff.headers})

        perm_redirect = handler.redirect_request(
            req,
            io.BytesIO(),
            308,
            "Permanent Redirect",
            {},
            "https://objects.githubusercontent.com/blob/456",
        )
        assert perm_redirect is not None
        self.assertNotIn("authorization", {k.lower() for k in perm_redirect.headers})

        with self.assertRaises(pgr.GateReuseError):
            handler.redirect_request(req, io.BytesIO(), 302, "Found", {}, "http://example.com/x")

        with self.assertRaises(pgr.GateReuseError):
            handler.redirect_request(req, io.BytesIO(), 302, "Found", {}, "https://u:p@example.com/x")

    def test_client_timeout_floor_post_read_budget_and_incomplete_read(self) -> None:
        # Timeout floors at 0.05 (not 0.5).
        seen_timeouts: list[float] = []
        ticks = iter([0.0, 24.99, 24.995])
        get_json, _dl = pgr.make_github_client(
            "tok",
            budget_s=25.0,
            clock=lambda: next(ticks),
            opener=lambda _req, timeout: seen_timeouts.append(timeout) or _FakeResponse(b"{}"),
        )
        self.assertEqual(get_json("repos/a/b/actions/caches"), {})
        self.assertEqual(seen_timeouts, [0.05])

        # Post-read deadline overrun raises BudgetExceededError in both get_json and download_bytes.
        ticks_json = iter([0.0, 24.0, 25.5])
        get_json2, _ = pgr.make_github_client(
            "tok",
            budget_s=25.0,
            clock=lambda: next(ticks_json),
            opener=lambda _req, timeout: _FakeResponse(b"{}"),
        )
        with self.assertRaises(pgr.BudgetExceededError):
            get_json2("repos/a/b/actions/caches")

        ticks_dl = iter([0.0, 24.0, 25.5])
        _, dl2 = pgr.make_github_client(
            "tok",
            budget_s=25.0,
            clock=lambda: next(ticks_dl),
            opener=lambda _req, timeout: _FakeResponse(b"zipbytes"),
        )
        with self.assertRaises(pgr.BudgetExceededError):
            dl2("https://api.github.com/repos/a/b/actions/artifacts/1/zip", 1024)

        # http.client.IncompleteRead fails closed cleanly (run=true).
        out, reasons = pgr.evaluate_gate_and_reuse(
            _make_main_env(),
            REPO_ROOT,
            get_json=lambda _p: (_ for _ in ()).throw(http.client.IncompleteRead(b"partial", 10)),
            download_bytes=lambda _u, _m: b"",
            get_changed_files=lambda _r: ["packages/crypto/src/lib.pion"],
            get_file_at_rev=_make_file_map(),
            get_parents=lambda _r: [PARENT_SHA],
            get_tree=lambda _r: BASE_TREE,
            inspect_proof_pkgs=_stub_inspect_proof_pkgs,
        )
        self.assertEqual(out["run_proofs"], "true")
        self.assertIn("fail-closed API error", reasons["proofs"])

    def test_budget_exhaustion_fails_closed(self) -> None:
        ticks = iter([0.0, 26.0, 26.0])
        get_json, download_bytes = pgr.make_github_client(
            "tok",
            budget_s=25.0,
            clock=lambda: next(ticks),
            opener=lambda _req, timeout: _FakeResponse(b"{}"),
        )
        with self.assertRaises(pgr.BudgetExceededError):
            get_json("repos/a/b/actions/caches")
        with self.assertRaises(pgr.BudgetExceededError):
            download_bytes("https://api.github.com/repos/a/b/actions/artifacts/1/zip", 1024)

    def test_git_ls_tree_integration_and_non_https_download_blocked(self) -> None:
        entries = pgr._git_ls_tree(REPO_ROOT, "HEAD")
        paths = {p for _, _, _, p in entries}
        self.assertIn("proofs/run_proofs.sh", paths)
        self.assertIn("proofs/sqlite/run.sh", paths)
        self.assertIn("packages/sqlite_verify_core/pion.toml", paths)

        _get_json, dl = pgr.make_github_client(
            "tok",
            opener=lambda _req, timeout: _FakeResponse(b"ok", {"Content-Length": "2"}),
        )
        with self.assertRaises(pgr.GateReuseError):
            dl("http://api.github.com/repos/a/b/actions/artifacts/1/zip", 1024)


if __name__ == "__main__":
    unittest.main()
