"""Unit tests for scripts/check_pion_rev_prewarm.py."""

from __future__ import annotations

import base64
import http.client
import http.server
import json
import pathlib
import re
import sys
import threading
import time
import unittest
import urllib.error
import urllib.parse
import urllib.request

SCRIPTS_DIR = pathlib.Path(__file__).resolve().parent
if str(SCRIPTS_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPTS_DIR))

import check_pion_rev_prewarm as prewarm  # noqa: E402

WORKFLOW_PATH = SCRIPTS_DIR.parent / ".github" / "workflows" / "ci.yml"
REPO = "AFK-surf/pion-packages"
BASE_SHA = "b" * 40
BASE_REV = "1" * 40
HEAD_REV = "2" * 40
HEAD_SHA256 = "a" * 64
OTHER_SHA256 = "c" * 64


def make_workflow(pion_rev: str, sha256: str = HEAD_SHA256) -> str:
    return (
        "env:\n"
        f"  PION_REV: {pion_rev}\n"
        "jobs:\n"
        "  ci:\n"
        "    steps:\n"
        "      - &fetch-pion\n"
        "        name: Fetch pinned Pion toolchain\n"
        "        id: fetch-pion\n"
        "        uses: AFK-surf/pion/.github/actions/setup-pion@deadbeef\n"
        "        with:\n"
        f"          toolchain-sha256: ${{{{ github.event_name == 'workflow_dispatch' && inputs.toolchain_sha256 || 'linux-x86_64 {sha256}' }}}}\n"
        "      - name: Next step\n"
        "        run: echo ok\n"
    )


def base_env(**overrides: str) -> dict[str, str]:
    env = {
        "GITHUB_REPOSITORY": REPO,
        "GITHUB_BASE_REF": "main",
        "PR_BASE_SHA": BASE_SHA,
        "PR_NUMBER": "907",
        "GITHUB_TOKEN": "ghs_test_token",
        "PR_LABELS_JSON": "[]",
    }
    env.update(overrides)
    return env


def contents_payload(text: str) -> dict[str, object]:
    encoded = base64.b64encode(text.encode("utf-8")).decode("ascii")
    # Match GitHub Contents API line wrapping.
    wrapped = "\n".join(encoded[i : i + 60] for i in range(0, len(encoded), 60))
    return {"encoding": "base64", "content": wrapped}


def make_api(
    *,
    base_workflow: str | None = None,
    contents_response: object = None,
    contents_exc: Exception | None = None,
    pr_labels: list[str] | None = None,
    pr_exc: Exception | None = None,
    expected_ref: str = BASE_SHA,
):
    calls: list[str] = []

    def get(path: str):
        calls.append(path)
        parsed = urllib.parse.urlsplit(path)
        qs = urllib.parse.parse_qs(parsed.query)
        if parsed.path in (
            f"/repos/{REPO}/contents/.github/workflows/ci.yml",
            f"repos/{REPO}/contents/.github/workflows/ci.yml",
        ):
            assert qs.get("ref") == [expected_ref], f"unexpected ref {qs.get('ref')} != [{expected_ref}]"
            if contents_exc is not None:
                raise contents_exc
            if contents_response is not None:
                return contents_response
            wf = make_workflow(BASE_REV) if base_workflow is None else base_workflow
            return contents_payload(wf)
        if parsed.path in (f"/repos/{REPO}/pulls/907", f"repos/{REPO}/pulls/907"):
            if pr_exc is not None:
                raise pr_exc
            labels = [] if pr_labels is None else [{"name": name} for name in pr_labels]
            return {"labels": labels}
        raise AssertionError(f"unexpected API call: {path}")

    return get, calls


class CheckPionRevPrewarmTest(unittest.TestCase):
    def test_same_rev_exits_zero_with_notice(self) -> None:
        api, calls = make_api(base_workflow=make_workflow(HEAD_REV))
        rc, lines = prewarm.evaluate(base_env(), make_workflow(HEAD_REV), api)
        self.assertEqual(rc, 0)
        self.assertTrue(any("::notice" in line for line in lines), lines)
        self.assertEqual(len(calls), 1)

    def test_bump_without_label_exits_one_with_exact_command_and_escape_hint(self) -> None:
        api, calls = make_api(base_workflow=make_workflow(BASE_REV), pr_labels=["ci"])
        rc, lines = prewarm.evaluate(base_env(), make_workflow(HEAD_REV), api)
        out = "\n".join(lines)
        expected_cmd = (
            f"gh workflow run ci.yml -R {REPO} --ref main "
            f"-f pion_rev={HEAD_REV} -f toolchain_sha256='linux-x86_64 {HEAD_SHA256}'"
        )
        self.assertEqual(rc, 1)
        self.assertIn("::error title=PION_REV CAS not pre-warmed::", out)
        self.assertIn(expected_cmd, out)
        self.assertNotIn("97s", out)
        self.assertIn("CAS cache upload completed", out)
        self.assertIn("ci:allow-cold-cas", out)
        self.assertEqual(len(calls), 2)

    def test_non_main_pr_bump_command_always_targets_main(self) -> None:
        api, calls = make_api(base_workflow=make_workflow(BASE_REV), pr_labels=[])
        rc, lines = prewarm.evaluate(
            base_env(GITHUB_BASE_REF="release/v1"),
            make_workflow(HEAD_REV),
            api,
        )
        out = "\n".join(lines)
        self.assertEqual(rc, 1)
        self.assertIn(f"gh workflow run ci.yml -R {REPO} --ref main ", out)
        self.assertNotIn("--ref release/v1", out)
        self.assertIn(f"ref={BASE_SHA}", calls[0])

    def test_pr_base_sha_is_immutable_for_both_directions(self) -> None:
        # Unchanged at immutable PR_BASE_SHA passes even if branch ref name suggests another branch.
        api_same, calls_same = make_api(base_workflow=make_workflow(HEAD_REV), expected_ref=BASE_SHA)
        rc, _ = prewarm.evaluate(
            base_env(GITHUB_BASE_REF="moved-branch", PR_BASE_SHA=BASE_SHA),
            make_workflow(HEAD_REV),
            api_same,
        )
        self.assertEqual(rc, 0)
        self.assertEqual(calls_same, [f"repos/{REPO}/contents/.github/workflows/ci.yml?ref={BASE_SHA}"])

        # Changed at immutable PR_BASE_SHA fails even if branch ref name moved.
        api_diff, calls_diff = make_api(
            base_workflow=make_workflow(BASE_REV),
            pr_labels=[],
            expected_ref=BASE_SHA,
        )
        rc, _ = prewarm.evaluate(
            base_env(GITHUB_BASE_REF="moved-branch", PR_BASE_SHA=BASE_SHA),
            make_workflow(HEAD_REV),
            api_diff,
        )
        self.assertEqual(rc, 1)
        self.assertEqual(calls_diff[0], f"repos/{REPO}/contents/.github/workflows/ci.yml?ref={BASE_SHA}")

    def test_label_case_insensitive_and_live_removal_overrides_stale_env(self) -> None:
        # Live API uppercase label allows.
        api_live, _ = make_api(base_workflow=make_workflow(BASE_REV), pr_labels=["CI:ALLOW-COLD-CAS"])
        rc, lines = prewarm.evaluate(base_env(PR_LABELS_JSON="[]"), make_workflow(HEAD_REV), api_live)
        self.assertEqual(rc, 0)
        self.assertIn("::warning title=PION_REV cold CAS allowed by label::", "\n".join(lines))

        # PR API failure + uppercase fallback label allows.
        api_fallback, _ = make_api(
            base_workflow=make_workflow(BASE_REV),
            pr_exc=urllib.error.HTTPError("https://api.github.com/...", 500, "Server Error", {}, None),
        )
        rc, lines = prewarm.evaluate(
            base_env(PR_LABELS_JSON=json.dumps(["CI:ALLOW-COLD-CAS"])),
            make_workflow(HEAD_REV),
            api_fallback,
        )
        self.assertEqual(rc, 0)
        self.assertIn("::warning title=PION_REV cold CAS allowed by label::", "\n".join(lines))

        # Live API succeeds with label removed -> still blocks even if stale PR_LABELS_JSON had it.
        api_removed, _ = make_api(base_workflow=make_workflow(BASE_REV), pr_labels=[])
        rc, lines = prewarm.evaluate(
            base_env(PR_LABELS_JSON=json.dumps(["ci:allow-cold-cas"])),
            make_workflow(HEAD_REV),
            api_removed,
        )
        self.assertEqual(rc, 1)
        self.assertIn("::error title=PION_REV CAS not pre-warmed::", "\n".join(lines))

    def test_incomplete_read_fails_open_in_contents_and_pr_api(self) -> None:
        api_contents, _ = make_api(contents_exc=http.client.IncompleteRead(b"partial"))
        rc, lines = prewarm.evaluate(base_env(), make_workflow(HEAD_REV), api_contents)
        self.assertEqual(rc, 0)
        self.assertTrue(
            any("::warning title=PION_REV pre-warm check skipped::" in line for line in lines),
            lines,
        )

        # PR API IncompleteRead degrades to PR_LABELS_JSON when it has the label.
        api_pr_allow, _ = make_api(
            base_workflow=make_workflow(BASE_REV),
            pr_exc=http.client.IncompleteRead(b"partial"),
        )
        rc, lines = prewarm.evaluate(
            base_env(PR_LABELS_JSON=json.dumps(["ci:allow-cold-cas"])),
            make_workflow(HEAD_REV),
            api_pr_allow,
        )
        self.assertEqual(rc, 0)
        self.assertIn("::warning title=PION_REV cold CAS allowed by label::", "\n".join(lines))

        # PR API IncompleteRead fails open when PR_LABELS_JSON lacks the label.
        api_pr_skip, _ = make_api(
            base_workflow=make_workflow(BASE_REV),
            pr_exc=http.client.IncompleteRead(b"partial"),
        )
        rc, lines = prewarm.evaluate(
            base_env(PR_LABELS_JSON="[]"),
            make_workflow(HEAD_REV),
            api_pr_skip,
        )
        self.assertEqual(rc, 0)
        self.assertTrue(
            any("::warning title=PION_REV pre-warm check skipped::" in line for line in lines),
            lines,
        )

    def test_getter_enforces_total_monotonic_budget(self) -> None:
        now = 0.0

        def fake_clock() -> float:
            return now

        timeouts: list[float] = []

        class _FakeResp:
            def __enter__(self):
                return self

            def __exit__(self, exc_type, exc, tb):
                return False

            def read(self) -> bytes:
                return b"{}"

        def fake_opener(req, timeout):
            _ = req
            timeouts.append(timeout)
            return _FakeResp()

        getter = prewarm.make_github_getter(
            "tok",
            timeout_s=10.0,
            budget_s=20.0,
            clock=fake_clock,
            opener=fake_opener,
        )
        self.assertEqual(getter("repos/a/b"), {})
        now = 15.0
        self.assertEqual(getter("repos/a/b"), {})
        self.assertEqual(timeouts, [10.0, 5.0])
        now = 20.0
        with self.assertRaises(TimeoutError):
            getter("repos/a/b")

    def test_getter_sub_50ms_remaining_is_not_inflated(self) -> None:
        timeouts: list[float] = []

        class _FakeResp:
            def __enter__(self):
                return self

            def __exit__(self, exc_type, exc, tb):
                return False

            def read(self) -> bytes:
                return b"{}"

        def fake_opener(req, timeout):
            _ = req
            timeouts.append(timeout)
            return _FakeResp()

        # 20ms remaining: completes reliably and must not be inflated to 50ms.
        ticks_20 = iter([0.0, 19.98, 19.98, 19.98])
        getter_20 = prewarm.make_github_getter(
            "tok",
            timeout_s=10.0,
            budget_s=20.0,
            clock=lambda: next(ticks_20, 19.98),
            opener=fake_opener,
        )
        self.assertEqual(getter_20("repos/a/b"), {})
        self.assertEqual(len(timeouts), 1)
        self.assertGreater(timeouts[0], 0.0)
        self.assertLessEqual(timeouts[0], 0.02 + 1e-9)

        # 1ms remaining: either finishes with timeout <= 1ms or trips TimeoutError (never inflated to 50ms).
        timeouts.clear()
        ticks_1 = iter([0.0, 19.999, 19.999, 19.999])
        getter_1 = prewarm.make_github_getter(
            "tok",
            timeout_s=10.0,
            budget_s=20.0,
            clock=lambda: next(ticks_1, 19.999),
            opener=fake_opener,
        )
        try:
            self.assertEqual(getter_1("repos/a/b"), {})
        except TimeoutError:
            pass
        if timeouts:
            self.assertGreater(timeouts[0], 0.0)
            self.assertLessEqual(timeouts[0], 0.001 + 1e-9)

    def test_getter_last_read_crossing_deadline_raises_timeout(self) -> None:
        # Fake clock jumps past req_deadline during resp.read() -> still fails open with TimeoutError.
        now = [0.0]

        class _SlowFinalResp:
            def __enter__(self):
                return self

            def __exit__(self, exc_type, exc, tb):
                return False

            def read(self) -> bytes:
                now[0] = 10.01
                return json.dumps(contents_payload(make_workflow(BASE_REV))).encode("utf-8")

        getter = prewarm.make_github_getter(
            "tok",
            timeout_s=10.0,
            budget_s=20.0,
            clock=lambda: now[0],
            opener=lambda req, timeout: _SlowFinalResp(),
        )
        rc, lines = prewarm.evaluate(base_env(), make_workflow(HEAD_REV), getter)
        self.assertEqual(rc, 0)
        self.assertTrue(
            any("::warning title=PION_REV pre-warm check skipped::" in line for line in lines),
            lines,
        )

    def test_contents_api_errors_base64_and_unparseable_rev_fail_open(self) -> None:
        valid_wrapped = contents_payload(make_workflow(HEAD_REV))
        bad_b64 = {"encoding": "base64", "content": valid_wrapped["content"] + "%%%"}  # type: ignore[operator]
        cases = [
            {"contents_exc": TimeoutError("timeout")},
            {"contents_exc": urllib.error.HTTPError("https://api.github.com/...", 500, "Internal", {}, None)},
            {"contents_exc": ValueError("not json")},
            {"contents_response": {"encoding": "none", "content": "x"}},
            {"contents_response": bad_b64},
            {"contents_response": contents_payload("env:\n  OTHER: 1\n")},
        ]
        for kwargs in cases:
            with self.subTest(kwargs=kwargs):
                api, _ = make_api(**kwargs)
                rc, lines = prewarm.evaluate(base_env(), make_workflow(HEAD_REV), api)
                self.assertEqual(rc, 0)
                self.assertTrue(
                    any("::warning title=PION_REV pre-warm check skipped::" in line for line in lines),
                    lines,
                )

    def test_valid_60_char_wrapped_base64_passes(self) -> None:
        payload = contents_payload(make_workflow(HEAD_REV))
        self.assertIn("\n", str(payload["content"]))
        api, _ = make_api(contents_response=payload)
        rc, _ = prewarm.evaluate(base_env(), make_workflow(HEAD_REV), api)
        self.assertEqual(rc, 0)

    def test_invalid_env_vars_fail_open_without_api_calls(self) -> None:
        for overrides in (
            {"GITHUB_REPOSITORY": "invalid-repo"},
            {"GITHUB_REPOSITORY": "a/b/c"},
            {"GITHUB_REPOSITORY": "a/b\n"},
            {"PR_BASE_SHA": ""},
            {"PR_BASE_SHA": "main"},
            {"PR_BASE_SHA": "a" * 39},
            {"PR_BASE_SHA": "A" * 40},
            {"PR_BASE_SHA": ("a" * 40) + "\n"},
            {"PR_NUMBER": "0"},
            {"PR_NUMBER": "-1"},
            {"PR_NUMBER": "12x"},
            {"GITHUB_TOKEN": ""},
        ):
            with self.subTest(overrides=overrides):
                api, calls = make_api(base_workflow=make_workflow(BASE_REV))
                rc, lines = prewarm.evaluate(base_env(**overrides), make_workflow(HEAD_REV), api)
                self.assertEqual(rc, 0)
                self.assertEqual(calls, [])
                self.assertTrue(
                    any("::warning title=PION_REV pre-warm check skipped::" in line for line in lines),
                    lines,
                )

    def test_parse_default_linux_sha256_edge_cases(self) -> None:
        # 1. Multiple jobs with fetch-pion: interop-and-vectors before ci must be ignored.
        wf_multi = (
            "jobs:\n"
            "  interop-and-vectors:\n"
            "    steps:\n"
            "      - name: Fetch pinned Pion toolchain\n"
            "        id: fetch-pion\n"
            "        with:\n"
            f"          toolchain-sha256: 'linux-x86_64 {OTHER_SHA256}'\n"
            "  ci:\n"
            "    steps:\n"
            "      - name: Fetch pinned Pion toolchain\n"
            "        id: fetch-pion\n"
            "        with:\n"
            f"          toolchain-sha256: 'linux-x86_64 {HEAD_SHA256}'\n"
        )
        self.assertEqual(prewarm.parse_default_linux_sha256(wf_multi), HEAD_SHA256)

        # 2. Quoted id without anchor.
        for q_id in ('"fetch-pion"', "'fetch-pion'"):
            with self.subTest(id=q_id):
                wf_quoted = (
                    "jobs:\n"
                    "  ci:\n"
                    "    steps:\n"
                    "      - name: Fetch\n"
                    f"        id: {q_id}\n"
                    "        with:\n"
                    f"          toolchain-sha256: 'linux-x86_64 {HEAD_SHA256}'\n"
                )
                self.assertEqual(prewarm.parse_default_linux_sha256(wf_quoted), HEAD_SHA256)

        # 3. YAML folded block scalar (>-) and literal block scalar (|-).
        for indicator in (">-", "|-", ">"):
            with self.subTest(indicator=indicator):
                wf_folded = (
                    "jobs:\n"
                    "  ci:\n"
                    "    steps:\n"
                    "      - &fetch-pion\n"
                    "        id: fetch-pion\n"
                    "        with:\n"
                    f"          toolchain-sha256: {indicator}\n"
                    "            ${{ github.event_name == 'workflow_dispatch' && inputs.toolchain_sha256 ||\n"
                    f"            'linux-x86_64 {HEAD_SHA256}' }}}}\n"
                )
                self.assertEqual(prewarm.parse_default_linux_sha256(wf_folded), HEAD_SHA256)

        # 4. 65-hex digest must be rejected (no truncation).
        wf_65 = make_workflow(HEAD_REV, sha256=HEAD_SHA256 + "f")
        self.assertEqual(prewarm.parse_default_linux_sha256(wf_65), prewarm.SHA256_PLACEHOLDER)

        # 5. Placeholder output says template explicitly.
        api, _ = make_api(base_workflow=make_workflow(BASE_REV), pr_labels=[])
        rc, lines = prewarm.evaluate(base_env(), wf_65, api)
        out = "\n".join(lines)
        self.assertEqual(rc, 1)
        self.assertIn(
            f"Pre-warm command template (replace {prewarm.SHA256_PLACEHOLDER} with the pinned linux-x86_64 SHA-256):",
            out,
        )
        self.assertIn(f"linux-x86_64 {prewarm.SHA256_PLACEHOLDER}", out)

        # 6. Bare 64-hex default with trailing `# linux-x86_64 <old>` comment must NOT pick comment value.
        wf_bare_comment = (
            f"env:\n  PION_REV: {HEAD_REV}\n"
            "jobs:\n"
            "  ci:\n"
            "    steps:\n"
            "      - &fetch-pion\n"
            "        id: fetch-pion\n"
            "        with: # comment\n"
            f"          toolchain-sha256: '{HEAD_SHA256}' # linux-x86_64 {OTHER_SHA256}\n"
        )
        self.assertEqual(prewarm.parse_default_linux_sha256(wf_bare_comment), prewarm.SHA256_PLACEHOLDER)
        api_bc, _ = make_api(base_workflow=make_workflow(BASE_REV), pr_labels=[])
        rc_bc, lines_bc = prewarm.evaluate(base_env(), wf_bare_comment, api_bc)
        out_bc = "\n".join(lines_bc)
        self.assertEqual(rc_bc, 1)
        self.assertNotIn(OTHER_SHA256, out_bc)
        self.assertIn(
            f"Pre-warm command template (replace {prewarm.SHA256_PLACEHOLDER} with the pinned linux-x86_64 SHA-256):",
            out_bc,
        )

        # 7. Real value with trailing `# linux-x86_64 <old>` comment extracts only real value.
        wf_real_comment = (
            "jobs:\n"
            "  ci:\n"
            "    steps:\n"
            "      - &fetch-pion\n"
            "        id: fetch-pion\n"
            "        with:\n"
            f"          toolchain-sha256: 'linux-x86_64 {HEAD_SHA256}' # linux-x86_64 {OTHER_SHA256}\n"
        )
        self.assertEqual(prewarm.parse_default_linux_sha256(wf_real_comment), HEAD_SHA256)

        # 8. Comments containing `# &fetch-pion` or `# fetch-pion` must not match unrelated steps.
        wf_comment_decoy = (
            "jobs:\n"
            "  ci:\n"
            "    steps:\n"
            "      - name: decoy # &fetch-pion\n"
            "        id: other # fetch-pion\n"
            "        with:\n"
            f"          toolchain-sha256: 'linux-x86_64 {OTHER_SHA256}'\n"
            "      - name: real\n"
            "        id: fetch-pion\n"
            "        with:\n"
            f"          toolchain-sha256: 'linux-x86_64 {HEAD_SHA256}'\n"
        )
        self.assertEqual(prewarm.parse_default_linux_sha256(wf_comment_decoy), HEAD_SHA256)

        # 9. Escaped quotes inside quotes before `#` comment and `#` inside quotes stay intact.
        self.assertEqual(
            prewarm._strip_yaml_comment("'a''b # not comment' # real comment"),
            ("'a''b # not comment'", None),
        )
        self.assertEqual(
            prewarm._strip_yaml_comment('"a\\"b # not comment" # real comment'),
            ('"a\\"b # not comment"', None),
        )
        self.assertEqual(
            prewarm._strip_yaml_comment("foo#bar # real"),
            ("foo#bar", None),
        )

        # 10. English apostrophe inside a word must not start a single-quoted string.
        self.assertEqual(
            prewarm._strip_yaml_comment("- name: don't # &fetch-pion"),
            ("- name: don't", None),
        )
        wf_apostrophe = (
            "jobs:\n"
            "  ci:\n"
            "    steps:\n"
            "      - name: don't # &fetch-pion\n"
            "        with:\n"
            f"          toolchain-sha256: 'linux-x86_64 {OTHER_SHA256}'\n"
            "      - name: real\n"
            "        id: fetch-pion\n"
            "        with:\n"
            f"          toolchain-sha256: 'linux-x86_64 {HEAD_SHA256}'\n"
        )
        self.assertEqual(prewarm.parse_default_linux_sha256(wf_apostrophe), HEAD_SHA256)

        # 11. Anchors mentioned in strings/comments or overridden by explicit non-matching id must be ignored.
        for label, wf_bad_anchor in (
            (
                "quoted-mention-with-other-id",
                (
                    "jobs:\n  ci:\n    steps:\n"
                    '      - name: "mention # &fetch-pion here"\n'
                    "        id: fetch-other\n"
                    f"        with:\n          toolchain-sha256: 'linux-x86_64 {OTHER_SHA256}'\n"
                    "      - name: real\n        id: fetch-pion\n"
                    f"        with:\n          toolchain-sha256: '{HEAD_SHA256}'\n"
                ),
            ),
            (
                "quoted-mention-no-id",
                (
                    "jobs:\n  ci:\n    steps:\n"
                    '      - name: "mention # &fetch-pion here"\n'
                    f"        with:\n          toolchain-sha256: 'linux-x86_64 {OTHER_SHA256}'\n"
                    "      - name: real\n        id: fetch-pion\n"
                    f"        with:\n          toolchain-sha256: '{HEAD_SHA256}'\n"
                ),
            ),
            (
                "year-apostrophe-comment-no-id",
                (
                    "jobs:\n  ci:\n    steps:\n"
                    "      - name: tools '26 # &fetch-pion\n"
                    f"        with:\n          toolchain-sha256: 'linux-x86_64 {OTHER_SHA256}'\n"
                    "      - name: real\n        id: fetch-pion\n"
                    f"        with:\n          toolchain-sha256: '{HEAD_SHA256}'\n"
                ),
            ),
            (
                "anchor-overridden-by-explicit-other-id",
                (
                    "jobs:\n  ci:\n    steps:\n"
                    "      - &fetch-pion\n"
                    "        id: fetch-other\n"
                    f"        with:\n          toolchain-sha256: 'linux-x86_64 {OTHER_SHA256}'\n"
                    "      - name: real\n        id: fetch-pion\n"
                    f"        with:\n          toolchain-sha256: '{HEAD_SHA256}'\n"
                ),
            ),
        ):
            with self.subTest(case=label):
                self.assertEqual(prewarm.parse_default_linux_sha256(wf_bad_anchor), prewarm.SHA256_PLACEHOLDER)

    def test_real_urlopen_end_to_end_scenarios(self) -> None:
        stop_slow = threading.Event()
        mode = ["ok"]

        class _Handler(http.server.BaseHTTPRequestHandler):
            protocol_version = "HTTP/1.1"

            def log_message(self, format: str, *args: object) -> None:
                _ = (format, args)

            def do_GET(self) -> None:
                parsed = urllib.parse.urlsplit(self.path)
                is_contents = parsed.path == f"/repos/{REPO}/contents/.github/workflows/ci.yml"
                is_pulls = parsed.path == f"/repos/{REPO}/pulls/907"
                cur = mode[0]
                try:
                    if cur == "slow_headers":
                        self.wfile.write(b"HTTP/1.1 200 OK\r\n")
                        self.wfile.flush()
                        for idx in range(6):
                            if stop_slow.wait(0.15):
                                return
                            self.wfile.write(f"X-Slow-{idx}: 1\r\n".encode("ascii"))
                            self.wfile.flush()
                        self.wfile.write(b"Content-Length: 2\r\nConnection: close\r\n\r\n{}")
                        self.wfile.flush()
                        return

                    if cur == "slow_chunk_len":
                        body = json.dumps(contents_payload(make_workflow(BASE_REV))).encode("utf-8")
                        size_line = f"{len(body):x}\r\n".encode("ascii")
                        self.send_response(200)
                        self.send_header("Content-Type", "application/json")
                        self.send_header("Transfer-Encoding", "chunked")
                        self.send_header("Connection", "close")
                        self.end_headers()
                        for ch in size_line:
                            self.wfile.write(bytes([ch]))
                            self.wfile.flush()
                            if stop_slow.wait(0.15):
                                return
                        self.wfile.write(body + b"\r\n0\r\n\r\n")
                        self.wfile.flush()
                        return

                    if cur == "two_req_budget":
                        if is_contents:
                            if stop_slow.wait(0.25):
                                return
                            data = json.dumps(contents_payload(make_workflow(BASE_REV))).encode("utf-8")
                            self.send_response(200)
                            self.send_header("Content-Type", "application/json")
                            self.send_header("Content-Length", str(len(data)))
                            self.send_header("Connection", "close")
                            self.end_headers()
                            self.wfile.write(data)
                            return
                        # Slow drip on PR request so global 0.6s budget cuts it off.
                        self.send_response(200)
                        self.send_header("Content-Type", "application/json")
                        self.send_header("Transfer-Encoding", "chunked")
                        self.send_header("Connection", "close")
                        self.end_headers()
                        for part in (b'{"la', b'bels', b'":[]}'):
                            self.wfile.write(f"{len(part):x}\r\n".encode("ascii") + part + b"\r\n")
                            self.wfile.flush()
                            if stop_slow.wait(0.25):
                                return
                        self.wfile.write(b"0\r\n\r\n")
                        self.wfile.flush()
                        return

                    if is_contents:
                        data = json.dumps(contents_payload(make_workflow(BASE_REV))).encode("utf-8")
                        short = cur == "eof_contents"
                    elif is_pulls:
                        data = json.dumps({"labels": []}).encode("utf-8")
                        short = cur == "eof_pulls"
                    else:
                        self.send_response(404)
                        self.send_header("Content-Length", "0")
                        self.send_header("Connection", "close")
                        self.end_headers()
                        return

                    declared_len = len(data) + 1 if short else len(data)
                    self.send_response(200)
                    self.send_header("Content-Type", "application/json")
                    self.send_header("Content-Length", str(declared_len))
                    self.send_header("Connection", "close")
                    self.end_headers()
                    self.wfile.write(data)
                    self.wfile.flush()
                except (BrokenPipeError, ConnectionResetError, OSError):
                    return

        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), _Handler)
        server.daemon_threads = True
        port = server.server_address[1]
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()

        def local_opener(req: urllib.request.Request, timeout: float):
            parsed = urllib.parse.urlsplit(req.full_url)
            target = f"http://127.0.0.1:{port}{parsed.path}"
            if parsed.query:
                target = f"{target}?{parsed.query}"
            local_req = urllib.request.Request(target, headers=dict(req.header_items()))
            return urllib.request.urlopen(local_req, timeout=timeout)

        try:
            # 1. Normal Content-Length + Connection: close -> rc == 1 (no false fail-open).
            mode[0] = "ok"
            rc, lines = prewarm.evaluate(
                base_env(),
                make_workflow(HEAD_REV),
                prewarm.make_github_getter("tok", timeout_s=5.0, budget_s=10.0, opener=local_opener),
            )
            self.assertEqual(rc, 1, lines)
            self.assertIn("::error title=PION_REV CAS not pre-warmed::", "\n".join(lines))

            # 2. Premature EOF (declared Content-Length = len + 1) on Contents and PR endpoints.
            for eof_mode in ("eof_contents", "eof_pulls"):
                with self.subTest(mode=eof_mode):
                    mode[0] = eof_mode
                    rc_e, lines_e = prewarm.evaluate(
                        base_env(),
                        make_workflow(HEAD_REV),
                        prewarm.make_github_getter("tok", timeout_s=5.0, budget_s=10.0, opener=local_opener),
                    )
                    out_e = "\n".join(lines_e)
                    self.assertEqual(rc_e, 0, out_e)
                    self.assertIn("::warning title=PION_REV pre-warm check skipped::", out_e)

            # 3. Slow response headers (0.90s total) hard-aborted before 0.55s.
            mode[0] = "slow_headers"
            t0 = time.monotonic()
            rc_h, lines_h = prewarm.evaluate(
                base_env(),
                make_workflow(HEAD_REV),
                prewarm.make_github_getter("tok", timeout_s=0.35, budget_s=0.6, opener=local_opener),
            )
            elapsed_h = time.monotonic() - t0
            out_h = "\n".join(lines_h)
            self.assertEqual(rc_h, 0, out_h)
            self.assertIn("::warning title=PION_REV pre-warm check skipped::", out_h)
            self.assertLess(elapsed_h, 0.55, f"slow_headers took {elapsed_h:.3f}s")

            # 4. Slow chunk-size line hard-aborted before 0.55s.
            mode[0] = "slow_chunk_len"
            t0 = time.monotonic()
            rc_c, lines_c = prewarm.evaluate(
                base_env(),
                make_workflow(HEAD_REV),
                prewarm.make_github_getter("tok", timeout_s=0.35, budget_s=0.6, opener=local_opener),
            )
            elapsed_c = time.monotonic() - t0
            out_c = "\n".join(lines_c)
            self.assertEqual(rc_c, 0, out_c)
            self.assertIn("::warning title=PION_REV pre-warm check skipped::", out_c)
            self.assertLess(elapsed_c, 0.55, f"slow_chunk_len took {elapsed_c:.3f}s")

            # 5. Two-request total budget cutoff (< 0.80s).
            mode[0] = "two_req_budget"
            t0 = time.monotonic()
            rc_b, lines_b = prewarm.evaluate(
                base_env(),
                make_workflow(HEAD_REV),
                prewarm.make_github_getter("tok", timeout_s=0.5, budget_s=0.6, opener=local_opener),
            )
            elapsed_b = time.monotonic() - t0
            out_b = "\n".join(lines_b)
            self.assertEqual(rc_b, 0, out_b)
            self.assertIn("::warning title=PION_REV pre-warm check skipped::", out_b)
            self.assertLess(elapsed_b, 0.80, f"two_req_budget took {elapsed_b:.3f}s")
        finally:
            stop_slow.set()
            server.shutdown()
            server.server_close()
            thread.join(timeout=5.0)

    def test_reads_real_repo_ci_workflow(self) -> None:
        wf_text = WORKFLOW_PATH.read_text(encoding="utf-8")
        rev = prewarm.parse_pion_rev(wf_text)
        sha256 = prewarm.parse_default_linux_sha256(wf_text)
        self.assertRegex(rev, r"^[0-9a-f]{40}\Z")
        self.assertRegex(sha256, r"^[0-9a-f]{64}\Z")
        # Cross-check against the exact literal inside jobs.ci's fetch-pion block.
        ci_section = wf_text.split("\n  ci:\n", 1)[1].split("\n  main-reuse:\n", 1)[0]
        m = re.search(r"linux-x86_64 ([0-9a-f]{64})", ci_section)
        self.assertIsNotNone(m)
        assert m is not None
        self.assertEqual(sha256, m.group(1))


if __name__ == "__main__":
    unittest.main()
