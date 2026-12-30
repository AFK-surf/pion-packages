"""Unit tests for stage_probe workdir preservation and checked-in golden diff derivation."""
import json
import os
import pathlib
import shutil
import tempfile
import unittest
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import support  # noqa: E402

PROBE_DIR = os.path.join(support.BENCH, "stage_probe")
sys.path.insert(0, PROBE_DIR)
import run_diff_stages  # noqa: E402
import setup_probe  # noqa: E402


class StageProbeTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="folio-stage-probe-test-")
        self.addCleanup(shutil.rmtree, self.tmp, True)

    def test_setup_refuses_non_empty_workdir_and_preserves_existing_files(self):
        workdir = pathlib.Path(self.tmp) / "caller-dir"
        workdir.mkdir()
        sentinel = workdir / "keep-me.txt"
        sentinel.write_text("caller data must stay intact", encoding="utf-8")

        with self.assertRaises(SystemExit) as ctx:
            setup_probe.setup(
                os.path.join(support.BENCH, "rust-oracle"),
                str(workdir),
                self.tmp,
            )
        self.assertIn("non-empty workdir", str(ctx.exception))
        self.assertTrue(sentinel.is_file())
        self.assertEqual(sentinel.read_text(encoding="utf-8"), "caller data must stay intact")

    def test_preflight_derives_57_diffs_from_checked_in_goldens(self):
        manifest_path = os.path.join(support.BENCH, "corpus/manifest.json")
        with open(manifest_path, encoding="utf-8") as handle:
            manifest = json.load(handle)
        by_id = {entry["id"]: entry for entry in manifest["entries"]}
        nat_golden = os.path.join(support.BENCH, "goldens/native-x86_64.tsv")
        wasm_golden = os.path.join(support.BENCH, "goldens/wasm32-simd128.tsv")

        diffs = run_diff_stages.derive_golden_diffs(nat_golden, wasm_golden, by_id)
        self.assertEqual(len(diffs), 57)
        self.assertEqual(diffs[0]["px"], "256")
        self.assertEqual(diffs[0]["bucket"], "vector")


if __name__ == "__main__":
    unittest.main()
