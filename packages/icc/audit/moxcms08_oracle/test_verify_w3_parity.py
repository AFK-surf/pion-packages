#!/usr/bin/env python3
"""Unit tests guarding `verify_w3_parity.py` status gates and fail-closed checks."""
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SCRIPT_DIR)
import verify_w3_parity as v  # noqa: E402


class VerifyW3ParityGateTests(unittest.TestCase):
    def test_oracle_trap_fails_loudly_even_when_folio_rejects(self):
        with tempfile.TemporaryDirectory() as tmp:
            def seeds(out, *args, **kwargs):
                p = Path(out) / "control.icc"
                p.write_bytes(bytes(132))
                return out, [str(p)], [str(p)]

            def fake_o(_, profiles, *args, **kwargs):
                return ["trap:simulated-runner-failure" for _ in profiles]

            def fake_p(_, kind, lst, *args):
                return [p + "\tTERR UnsupportedProfile" for p in Path(lst).read_text().splitlines() if p]

            with (
                patch.object(v, "resolve_wasm_rt", return_value="fake_rt.mjs"),
                patch.object(v, "build_binaries", return_value=("rust", "native", "wasm")),
                patch.object(v, "build_seeds_and_mutants", side_effect=seeds),
                patch.object(v, "run_oracle", side_effect=fake_o),
                patch.object(v, "run_folio_batch", side_effect=fake_p),
                patch.object(sys, "argv", ["verify_w3_parity.py", "--rand-pixels", "2"]),
            ):
                with self.assertRaises(AssertionError) as ctx:
                    v.main()
                self.assertIn("trap:", str(ctx.exception))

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


if __name__ == "__main__":
    unittest.main()
