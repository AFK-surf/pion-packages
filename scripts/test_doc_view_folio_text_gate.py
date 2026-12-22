"""Offline regressions for the archived folio_text evidence and rendered gate."""

import json
from pathlib import Path
import shutil
from tempfile import TemporaryDirectory
import unittest

import docs
from doc_lib.schema import DocError
from doc_views import folio_text_gate as gate

ROOT = Path(__file__).resolve().parent.parent


class FolioTextGateTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name).resolve()
        for path in gate.SOURCES:
            target = self.root / path
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / path, target)
        index, _ = gate.load(self.root)
        for path in index["reproduction_paths"]:
            target = self.root / path
            if (ROOT / path).is_dir():
                target.mkdir(parents=True, exist_ok=True)
            else:
                target.parent.mkdir(parents=True, exist_ok=True)
                target.touch()

    def change(self, file, update):
        path = self.root / gate.DATA / file
        data = json.loads(path.read_text(encoding="utf-8"))
        update(data)
        path.write_text(json.dumps(data), encoding="utf-8")

    def generated(self):
        return gate.render(self.root)[gate.OUTPUTS[0]]

    def test_checked_in_view_and_archive_ranges(self):
        gate.validate(self.root / ".." / self.root.name)
        output = (ROOT / gate.OUTPUTS[0]).read_bytes()
        self.assertEqual(docs.replace_block(output, "folio_text_gate", self.generated()), output)
        self.assertLessEqual(output.count(b"\n"), 120)
        self.assertLessEqual(len(output), 13_000)
        _, reports = gate.load(self.root)
        self.assertEqual([report["source_lines"] for report in reports.values()],
                         [[1, 107], [108, 188], [189, 316], [317, 379]])

    def test_frozen_gate_and_later_budget_are_independent(self):
        body = self.generated()
        self.assertIn("Frozen replacement gate — FAIL", body)
        self.assertIn("Later integrated bundle budget — PASS", body)
        self.assertIn("+94,531 B", body)
        self.assertIn("4.076× Wasm32", body)
        self.assertIn("bundle size **fails**\n(+94,531 B > 0 B)", body)
        self.assertIn("**fails** (4.076× > 1×)", body)
        self.assertIn("Native cold first press **passes**\n(0.865× ≤ 1×)", body)
        self.assertIn("up to eight pages on 10 unencrypted PDFs", body)
        self.assertIn("1.250× the time of `pdftext`", body)
        self.assertIn("MissingCMap", body)

        # Even if both timing checks pass, the positive size delta still fails the frozen rule.
        def lower_wasm_latency(data):
            data["tables"]["cold_selection"]["rows"]["wasm32_cold_all"][1] = 0.99

        self.change("br.json", lower_wasm_latency)
        improved = self.generated()
        self.assertIn("Frozen replacement gate — FAIL", improved)
        self.assertIn("Later integrated bundle budget — PASS", improved)
        self.assertIn("**passes** (0.99× ≤ 1×)", improved)

        # Increasing the candidate above 100 KB changes the later decision independently.
        def increase_bundle_size(data):
            data["tables"]["integrated_sizes"]["rows"]["candidate"][2] = 3_750_000

        self.change("br.json", increase_bundle_size)
        self.assertIn("Frozen replacement gate — FAIL", self.generated())
        self.assertIn("Later integrated bundle budget — FAIL", self.generated())

    def test_cold_wasm_result_is_required(self):
        self.change("br.json", lambda data: data["tables"]["cold_selection"]["rows"].pop("wasm32_cold_all"))
        with self.assertRaisesRegex(DocError, "missing cold_selection/wasm32_cold_all"):
            self.generated()

    def test_failed_or_missing_sample_cannot_disappear(self):
        self.change("bp.json", lambda data: data["tables"]["xeon_per_pdf"]["rows"].pop("password_encrypted_aes_128"))
        with self.assertRaisesRegex(DocError, "same 13 per-PDF timings"):
            gate.validate(self.root)

    def test_rejects_cross_policy_id(self):
        self.change("br.json", lambda data: data["policy_ids"].remove(gate.STRICT))
        with self.assertRaisesRegex(DocError, "unexpected track or policy"):
            gate.validate(self.root)


if __name__ == "__main__":
    unittest.main()
