"""Fail a same-repo PR with a cold Pion CAS when it bumps `PION_REV` without pre-warming `main`.

Invoked only on `pull_request` (non-fork) when the CAS is cold and the toolchain asset was fetched.
Checks the PR base commit's `.github/workflows/ci.yml` via the GitHub Contents API:
- If `PION_REV` is unchanged (e.g. natural 7-day cache expiry), exits 0 with a notice.
- If `PION_REV` changed, checks live PR labels for the escape label `ci:allow-cold-cas`
  (case-insensitive, falling back to `PR_LABELS_JSON` on PR API errors).
- Always points the pre-warm command at `--ref main` because `setup-pion` only saves CAS on
  `refs/heads/main`.
- Any API, network, HTTP, timeout, decode, parse, or env error fails open (warning + exit 0)
  so transient issues never block PRs.
"""

from __future__ import annotations

import base64
import binascii
import http.client
import json
import os
import re
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from typing import Any, Callable

WORKFLOW_PATH = ".github/workflows/ci.yml"
PREWARM_REF = "main"
ALLOW_LABEL = "ci:allow-cold-cas"
SHA256_PLACEHOLDER = "<sha256>"
DEFAULT_TIMEOUT_S = 10.0
DEFAULT_BUDGET_S = 20.0

_REPO_RE = re.compile(r"^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+\Z")
_SHA_RE = re.compile(r"^[0-9a-f]{40}\Z")
_PR_NUMBER_RE = re.compile(r"^[1-9][0-9]*\Z")
_PION_REV_RE = re.compile(r"^  PION_REV: ([0-9a-f]{40})$", re.M)
_JOB_HEADER_RE = re.compile(r"^  ([A-Za-z0-9_-]+):\s*(?:#.*)?$")
_STEP_DASH_RE = re.compile(r"^(\s*)- (.*)$")
_FETCH_ANCHOR_RE = re.compile(r"^&fetch-pion(?:\s|$)")
_BLOCK_SCALAR_RE = re.compile(r"^[|>][+-]?[0-9]*$")
_SHA256_RE = re.compile(r"(?<![0-9a-fA-F])linux-x86_64\s+([0-9a-f]{64})(?![0-9a-fA-F])")

ApiGetter = Callable[[str], Any]


class CheckError(Exception):
    """Recoverable error that causes the check to fail open."""


_RECOVERABLE_API_ERRORS = (
    urllib.error.URLError,
    http.client.HTTPException,
    TimeoutError,
    OSError,
    ValueError,
    KeyError,
    TypeError,
    CheckError,
)


def _escape_annotation(msg: str) -> str:
    return msg.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")


def _strip_yaml_comment(text: str, quote_state: str | None = None) -> tuple[str, str | None]:
    """Strip a YAML comment outside single/double quotes and return `(clean_text, quote_state)`."""
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        if quote_state == "'":
            if ch == "'":
                if i + 1 < n and text[i + 1] == "'":
                    i += 2
                    continue
                quote_state = None
            i += 1
        elif quote_state == '"':
            if ch == "\\":
                i += 2
                continue
            if ch == '"':
                quote_state = None
            i += 1
        else:
            if ch in ("'", '"') and (i == 0 or not (text[i - 1].isalnum() or text[i - 1] == "_")):
                quote_state = ch
                i += 1
            elif ch == "#" and (i == 0 or text[i - 1] in (" ", "\t")):
                return text[:i].rstrip(" \t"), None
            else:
                i += 1
    return text, quote_state


def _unquote_yaml_scalar(raw: str) -> str:
    val, _ = _strip_yaml_comment(raw.strip())
    val = val.strip()
    if len(val) >= 2 and val[0] == val[-1] and val[0] in ("'", '"'):
        return val[1:-1]
    if val.startswith(("'", '"')):
        quote = val[0]
        end = val.find(quote, 1)
        if end != -1:
            return val[1:end]
    return val


def _has_allow_label(labels: list[str]) -> bool:
    target = ALLOW_LABEL.casefold()
    return any(label.casefold() == target for label in labels)


def parse_pion_rev(workflow_text: str) -> str:
    """Extract the single literal `PION_REV` SHA from `ci.yml`."""
    matches = _PION_REV_RE.findall(workflow_text)
    if len(matches) != 1:
        raise CheckError(f"expected exactly 1 PION_REV in {WORKFLOW_PATH}, found {len(matches)}")
    return matches[0]


def _extract_job_block(workflow_text: str, job_id: str) -> str | None:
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
        m = _JOB_HEADER_RE.match(line)
        if m:
            if start is not None:
                end = idx
                break
            if m.group(1) == job_id:
                start = idx + 1
    if start is None:
        return None
    return "\n".join(lines[start:end])


def _split_job_steps(job_block: str) -> list[list[str]]:
    lines = job_block.splitlines()
    steps_idx: int | None = None
    steps_indent = 0
    for idx, line in enumerate(lines):
        stripped = line.lstrip(" ")
        indent = len(line) - len(stripped)
        if stripped == "steps:" or stripped.startswith("steps: #"):
            steps_idx = idx + 1
            steps_indent = indent
            break
    if steps_idx is None:
        return []

    step_groups: list[list[str]] = []
    cur: list[str] | None = None
    dash_indent: int | None = None
    for line in lines[steps_idx:]:
        stripped = line.lstrip(" ")
        if not stripped or stripped.startswith("#"):
            if cur is not None:
                cur.append(line)
            continue
        indent = len(line) - len(stripped)
        if indent <= steps_indent and not (indent == steps_indent and stripped.startswith("- ")):
            break
        if stripped.startswith("- ") and (dash_indent is None or indent == dash_indent):
            dash_indent = indent
            if cur is not None:
                step_groups.append(cur)
            cur = [line]
        elif cur is not None:
            cur.append(line)
    if cur is not None:
        step_groups.append(cur)
    return step_groups


def _step_entries(step_lines: list[str]) -> list[tuple[int, str]]:
    """Return `(effective_indent, text)` entries for a step block."""
    entries: list[tuple[int, str]] = []
    for idx, line in enumerate(step_lines):
        stripped = line.lstrip(" ")
        indent = len(line) - len(stripped)
        if idx == 0:
            m = _STEP_DASH_RE.match(line)
            if m:
                body = m.group(2)
                lead = len(body) - len(body.lstrip(" "))
                entries.append((indent + 2 + lead, body.lstrip(" ")))
                continue
        entries.append((indent, stripped))
    return entries


def _is_fetch_pion_step(entries: list[tuple[int, str]]) -> bool:
    if not entries:
        return False
    key_indent: int | None = None
    for indent, body in entries:
        clean_body, _ = _strip_yaml_comment(body)
        if not clean_body:
            continue
        if key_indent is None and not clean_body.startswith("&"):
            key_indent = indent
        if key_indent is not None and indent == key_indent and clean_body.startswith("id:"):
            val = _unquote_yaml_scalar(clean_body.split(":", 1)[1])
            return val == "fetch-pion"
    _, first_body = entries[0]
    clean_first, _ = _strip_yaml_comment(first_body)
    return bool(_FETCH_ANCHOR_RE.search(clean_first))


def _extract_toolchain_sha256_values(entries: list[tuple[int, str]]) -> list[str]:
    values: list[str] = []
    in_with = False
    with_indent = 0
    idx = 0
    while idx < len(entries):
        indent, body = entries[idx]
        clean_body, _ = _strip_yaml_comment(body)
        if not clean_body:
            idx += 1
            continue
        if in_with and indent <= with_indent:
            in_with = False
        if clean_body == "with:":
            in_with = True
            with_indent = indent
            idx += 1
            continue
        if in_with and clean_body.startswith("toolchain-sha256:"):
            key_indent = indent
            raw_after = body.split(":", 1)[1].strip()
            inline_clean, quote_state = _strip_yaml_comment(raw_after)
            inline_clean = inline_clean.strip()
            parts: list[str] = []
            if inline_clean and not _BLOCK_SCALAR_RE.match(inline_clean):
                parts.append(inline_clean)
            else:
                quote_state = None
            idx += 1
            while idx < len(entries):
                cont_indent, cont_body = entries[idx]
                if not cont_body:
                    idx += 1
                    continue
                if cont_indent <= key_indent:
                    break
                cont_clean, quote_state = _strip_yaml_comment(cont_body, quote_state)
                if cont_clean:
                    parts.append(cont_clean)
                idx += 1
            values.append(" ".join(parts))
            continue
        idx += 1
    return values


def parse_default_linux_sha256(workflow_text: str) -> str:
    """Extract the unique default `linux-x86_64 <64-hex>` from `jobs.ci`'s `fetch-pion` step."""
    ci_block = _extract_job_block(workflow_text, "ci")
    if ci_block is None:
        return SHA256_PLACEHOLDER
    matches: set[str] = set()
    for step_lines in _split_job_steps(ci_block):
        entries = _step_entries(step_lines)
        if not _is_fetch_pion_step(entries):
            continue
        for value in _extract_toolchain_sha256_values(entries):
            matches.update(_SHA256_RE.findall(value))
    if len(matches) == 1:
        return next(iter(matches))
    return SHA256_PLACEHOLDER


def _run_with_deadline(fn: Callable[[], bytes], timeout_s: float) -> bytes:
    done = threading.Event()
    result: list[bytes] = []
    error: list[BaseException] = []

    def target() -> None:
        try:
            result.append(fn())
        except BaseException as exc:  # noqa: BLE001 - re-raised on caller thread
            error.append(exc)
        finally:
            done.set()

    worker = threading.Thread(target=target, daemon=True)
    worker.start()
    if not done.wait(timeout=timeout_s):
        raise TimeoutError("GitHub API time budget exhausted")
    if error:
        raise error[0]
    return result[0]


def make_github_getter(
    token: str,
    timeout_s: float = DEFAULT_TIMEOUT_S,
    budget_s: float = DEFAULT_BUDGET_S,
    clock: Callable[[], float] = time.monotonic,
    opener: Callable[..., Any] | None = None,
) -> ApiGetter:
    deadline = clock() + budget_s
    fetch = urllib.request.urlopen if opener is None else opener

    def get(path: str) -> Any:
        start = clock()
        req_deadline = min(deadline, start + timeout_s)
        remaining = req_deadline - start
        if remaining <= 0:
            raise TimeoutError("GitHub API time budget exhausted")
        url = f"https://api.github.com/{path.lstrip('/')}"
        req = urllib.request.Request(
            url,
            headers={
                "Accept": "application/vnd.github+json",
                "Authorization": f"Bearer {token}",
                "X-GitHub-Api-Version": "2022-11-28",
                "User-Agent": "pion-packages-pion-rev-prewarm",
            },
        )

        def _fetch_bytes() -> bytes:
            with fetch(req, timeout=remaining) as resp:
                return resp.read()

        payload = _run_with_deadline(_fetch_bytes, remaining)
        if clock() > req_deadline:
            raise TimeoutError("GitHub API time budget exhausted")
        return json.loads(payload.decode("utf-8"))

    return get


def _fetch_base_pion_rev(repo: str, base_sha: str, get_json: ApiGetter) -> str:
    quoted_ref = urllib.parse.quote(base_sha, safe="")
    data = get_json(f"repos/{repo}/contents/{WORKFLOW_PATH}?ref={quoted_ref}")
    if not isinstance(data, dict):
        raise CheckError("malformed GitHub Contents API response")
    if data.get("encoding") != "base64":
        raise CheckError(f"unexpected content encoding: {data.get('encoding')!r}")
    raw_content = data.get("content")
    if not isinstance(raw_content, str):
        raise CheckError("missing content field in GitHub Contents API response")
    cleaned = raw_content.replace("\r", "").replace("\n", "")
    try:
        decoded = base64.b64decode(cleaned.encode("ascii"), validate=True).decode("utf-8")
    except (binascii.Error, ValueError, UnicodeError) as exc:
        raise CheckError(f"failed to decode base {WORKFLOW_PATH}: {exc}") from exc
    return parse_pion_rev(decoded)


def _fetch_live_pr_labels(repo: str, pr_number: str, get_json: ApiGetter) -> list[str]:
    data = get_json(f"repos/{repo}/pulls/{pr_number}")
    if not isinstance(data, dict):
        raise CheckError("malformed GitHub Pull Request API response")
    raw_labels = data.get("labels")
    if not isinstance(raw_labels, list):
        raise CheckError("missing labels list in GitHub Pull Request API response")
    labels: list[str] = []
    for entry in raw_labels:
        if not isinstance(entry, dict) or not isinstance(entry.get("name"), str):
            raise CheckError("malformed label entry in GitHub Pull Request API response")
        labels.append(entry["name"])
    return labels


def _parse_labels_json_env(raw: str) -> list[str]:
    if not raw.strip():
        raise CheckError("PR_LABELS_JSON is empty")
    try:
        parsed = json.loads(raw)
    except ValueError as exc:
        raise CheckError(f"invalid PR_LABELS_JSON: {exc}") from exc
    if not isinstance(parsed, list) or not all(isinstance(item, str) for item in parsed):
        raise CheckError("PR_LABELS_JSON must be a JSON list of strings")
    return parsed


def format_prewarm_command(repo: str, head_pion_rev: str, head_sha256: str) -> str:
    return (
        f"gh workflow run ci.yml -R {repo} --ref {PREWARM_REF} "
        f"-f pion_rev={head_pion_rev} -f toolchain_sha256='linux-x86_64 {head_sha256}'"
    )


def evaluate(
    env: dict[str, str],
    workflow_text: str,
    get_json: ApiGetter,
) -> tuple[int, list[str]]:
    """Return `(exit_code, output_lines)` for the PION_REV pre-warm check."""
    repo = env.get("GITHUB_REPOSITORY", "")
    if not _REPO_RE.match(repo):
        return 0, [f"::warning title=PION_REV pre-warm check skipped::invalid GITHUB_REPOSITORY ({_escape_annotation(repo)})"]

    base_sha = env.get("PR_BASE_SHA", "")
    if not _SHA_RE.match(base_sha):
        return 0, [f"::warning title=PION_REV pre-warm check skipped::invalid PR_BASE_SHA ({_escape_annotation(base_sha)})"]

    pr_number = env.get("PR_NUMBER", "")
    if not _PR_NUMBER_RE.match(pr_number):
        return 0, [f"::warning title=PION_REV pre-warm check skipped::invalid PR_NUMBER ({_escape_annotation(pr_number)})"]

    if not env.get("GITHUB_TOKEN", ""):
        return 0, ["::warning title=PION_REV pre-warm check skipped::missing GITHUB_TOKEN"]

    try:
        head_pion_rev = parse_pion_rev(workflow_text)
    except CheckError as exc:
        return 0, [f"::warning title=PION_REV pre-warm check skipped::{_escape_annotation(str(exc))}"]

    head_sha256 = parse_default_linux_sha256(workflow_text)

    try:
        base_pion_rev = _fetch_base_pion_rev(repo, base_sha, get_json)
    except _RECOVERABLE_API_ERRORS as exc:
        return 0, [
            "::warning title=PION_REV pre-warm check skipped::"
            f"failed to read base {WORKFLOW_PATH} at {base_sha[:8]} ({_escape_annotation(str(exc))})"
        ]

    if base_pion_rev == head_pion_rev:
        return 0, [
            "::notice title=PION_REV pre-warm check::"
            f"PION_REV unchanged ({head_pion_rev[:8]} at base {base_sha[:8]}); cold CAS is not a compiler bump"
        ]

    try:
        labels = _fetch_live_pr_labels(repo, pr_number, get_json)
    except _RECOVERABLE_API_ERRORS as api_exc:
        try:
            fallback_labels = _parse_labels_json_env(env.get("PR_LABELS_JSON", ""))
        except CheckError as env_exc:
            return 0, [
                "::warning title=PION_REV pre-warm check skipped::"
                f"PR API failed ({_escape_annotation(str(api_exc))}) and fallback failed ({_escape_annotation(str(env_exc))})"
            ]
        if _has_allow_label(fallback_labels):
            return 0, [
                "::warning title=PION_REV cold CAS allowed by label::"
                f"PR #{pr_number} bumps PION_REV ({base_pion_rev[:8]} -> {head_pion_rev[:8]}) on a cold CAS, "
                f"allowed by '{ALLOW_LABEL}' (from PR_LABELS_JSON fallback after PR API error: {_escape_annotation(str(api_exc))})"
            ]
        return 0, [
            "::warning title=PION_REV pre-warm check skipped::"
            f"failed to read live PR labels ({_escape_annotation(str(api_exc))})"
        ]

    if _has_allow_label(labels):
        return 0, [
            "::warning title=PION_REV cold CAS allowed by label::"
            f"PR #{pr_number} bumps PION_REV ({base_pion_rev[:8]} -> {head_pion_rev[:8]}) on a cold CAS, "
            f"allowed by label '{ALLOW_LABEL}'"
        ]

    cmd = format_prewarm_command(repo, head_pion_rev, head_sha256)
    is_template = head_sha256 == SHA256_PLACEHOLDER
    base_ref = env.get("GITHUB_BASE_REF", "").strip()
    base_desc = f"{base_ref} ({base_sha[:8]})" if base_ref else base_sha[:8]
    if is_template:
        cmd_heading = f"Pre-warm command template (replace {SHA256_PLACEHOLDER} with the pinned linux-x86_64 SHA-256):"
        cmd_lead = f"Pre-warm {PREWARM_REF} first (replace {SHA256_PLACEHOLDER} with the pinned linux-x86_64 SHA-256): {cmd}"
    else:
        cmd_heading = "Pre-warm command:"
        cmd_lead = f"Pre-warm {PREWARM_REF} first with: {cmd}"

    summary = (
        f"PR #{pr_number} (base {base_desc}) bumps PION_REV ({base_pion_rev[:8]} -> {head_pion_rev[:8]}) "
        f"without a warm CAS on {PREWARM_REF}. {cmd_lead} "
        f"(wait until the pre-warm run succeeds and its logs confirm the CAS cache upload completed, then re-run PR CI). "
        f"If {PREWARM_REF} cannot yet compile any package with the new compiler, add label '{ALLOW_LABEL}' and re-run failed jobs."
    )
    return 1, [
        f"::error title=PION_REV CAS not pre-warmed::{_escape_annotation(summary)}",
        "",
        cmd_heading,
        f"  {cmd}",
    ]


def main(argv: list[str] | None = None) -> int:
    _ = argv
    env = dict(os.environ)
    wf_path = env.get("CI_WORKFLOW_PATH", WORKFLOW_PATH)
    try:
        with open(wf_path, encoding="utf-8") as fh:
            workflow_text = fh.read()
    except (OSError, UnicodeError) as exc:
        print(
            "::warning title=PION_REV pre-warm check skipped::"
            f"failed to read {_escape_annotation(wf_path)} ({_escape_annotation(str(exc))})"
        )
        return 0

    token = env.get("GITHUB_TOKEN", "")
    rc, lines = evaluate(env, workflow_text, make_github_getter(token))
    for line in lines:
        print(line)
    return rc


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
