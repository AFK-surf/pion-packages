#!/usr/bin/env python3
"""Unit tests guarding `verify_w3_parity.py` status gates, stage pairing, and manifest tiers."""
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SCRIPT_DIR)
import verify_w3_parity as v  # noqa: E402


def run_with_injected_verdicts(oracle_status, folio_status):
    def seeds(out, *args, **kwargs):
        p = Path(out) / "control.icc"
        p.write_bytes(bytes(132))
        return out, [str(p)], [str(p)]

    def fake_o(_, profiles, *args, **kwargs):
        return [oracle_status for _ in profiles]

    def fake_p(_, kind, lst, *args):
        return [p + "\t" + folio_status for p in Path(lst).read_text().splitlines() if p]

    with (
        patch.object(v, "resolve_wasm_rt", return_value="fake_rt.mjs"),
        patch.object(v, "build_binaries", return_value=("rust", "native", "wasm")),
        patch.object(v, "build_seeds_and_mutants", side_effect=seeds),
        patch.object(v, "run_oracle", side_effect=fake_o),
        patch.object(v, "run_folio_batch", side_effect=fake_p),
        patch.object(sys, "argv", ["verify_w3_parity.py", "--rand-pixels", "2"]),
    ):
        v.main()


class VerifyW3ParityGateTests(unittest.TestCase):
    def test_oracle_trap_fails_loudly_even_when_folio_rejects(self):
        with self.assertRaises(AssertionError) as ctx:
            run_with_injected_verdicts("trap:simulated-runner-failure", "TERR UnsupportedProfile")
        self.assertIn("trap:", str(ctx.exception))

    def test_run_vs_transform_stage_mismatch_fails_loudly(self):
        with self.assertRaises(AssertionError) as ctx:
            run_with_injected_verdicts("err:run", "TERR UnsupportedProfile")
        self.assertIn("stage mismatch", str(ctx.exception).lower())

    def test_transform_vs_run_stage_mismatch_fails_loudly(self):
        with self.assertRaises(AssertionError) as ctx:
            run_with_injected_verdicts("err:transform", "BERR InvalidBuffer")
        self.assertIn("stage mismatch", str(ctx.exception).lower())

    def test_unknown_oracle_status_fails_loudly(self):
        with self.assertRaises(AssertionError):
            v.parse_oracle_status("mystery-status")

    def test_missing_extra_icc_dir_fails_loudly(self):
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaises(FileNotFoundError):
                v.build_seeds_and_mutants(tmp, 10, [os.path.join(tmp, "does-not-exist")])

    def test_pion_wasm_rt_env_override_missing_fails_loudly(self):
        with patch.dict(os.environ, {"PION_WASM_RT": "/nonexistent/pion_wasm_rt.mjs"}):
            with self.assertRaises(FileNotFoundError) as ctx:
                v.resolve_wasm_rt()
            self.assertIn("PION_WASM_RT", str(ctx.exception))

    def test_core_2_real_pdf_manifest_succeeds_without_extended_2(self):
        with tempfile.TemporaryDirectory() as tmp:
            with patch.object(v, "load_iccs_from_folio_corpus", return_value=[]):
                # Provide exactly the 2 core PDF ICC SHA-256s
                core_dir = Path(tmp) / "core2"
                core_dir.mkdir()
                b1 = b"core1"
                b2 = b"core2"
                h1 = v.sha256_bytes(b1)
                h2 = v.sha256_bytes(b2)
                (core_dir / "free36.icc").write_bytes(b1)
                (core_dir / "missing36.icc").write_bytes(b2)
                with patch.dict(v.CORE_PDF_ICC_REFS, {"pdfjs_freeculture_obj1478": h1, "issue_missing_jpeg_image_obj4": h2}):
                    _, wf, _ = v.build_seeds_and_mutants(tmp, 10, [str(core_dir)], require_real_pdf_iccs=True)
                    self.assertTrue(any(p.endswith("free36.icc") for p in wf))
                    with self.assertRaises(AssertionError):
                        v.build_seeds_and_mutants(tmp, 10, [str(core_dir)], require_extended_iccs=True)


if __name__ == "__main__":
    unittest.main()
