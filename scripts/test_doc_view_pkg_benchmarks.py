#!/usr/bin/env python3
"""Check the package benchmark migration and reject invalid comparison evidence."""

from copy import deepcopy
from hashlib import sha256
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

import docs
from doc_lib.schema import DocError, json_text
from doc_views import pkg_benchmarks as view


REPORT_PATH = "docs/data/bench/email/example.json"


class ReportTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name).resolve()
        stdout = sha256(b"example output").hexdigest()
        result = {
            "name": "reference", "command": "bin/reference fixtures/example.txt",
            "samples_ms": [2, 2, 2, 2, 2], "median_ms": 2, "min_ms": 2, "p95_ms": 2,
            "throughput_mb_s": None, "ns_per_op": 2_000_000, "peak_rss_bytes": 2048,
            "speedup_vs_baseline": 1, "raw_stdout_sha256": [stdout] * 6,
        }
        candidate = dict(result, name="candidate", command="bin/candidate fixtures/example.txt",
                         samples_ms=[1] * 5, median_ms=1, min_ms=1, p95_ms=1,
                         ns_per_op=1_000_000, speedup_vs_baseline=2)
        self.run_data = {
            "schema_version": 1, "run_id": "example", "package": "email", "version": "1.0.0",
            "source_rev": "a" * 40, "compiler_rev": "b" * 40, "scenario": "Example workload",
            "input_sha256": sha256(b"example input").hexdigest(), "host": "test host",
            "cpu": "test CPU", "flags": "--release", "reference_rev": "example-1.0",
            "kind": "head-to-head",
            "platform": {"system": "Linux", "release": "1", "machine": "aarch64", "python": "3.12"},
            "warmup": 1, "rounds": 5, "input_bytes": None, "ops": 1,
            "baseline": "reference", "sha256": stdout, "stdout_bytes": len(b"example output"),
            "results": [result, candidate],
        }
        saved = json_text(self.run_data).encode()
        (self.root / "evidence.json").write_bytes(saved)
        self.run_data["evidence_ref"] = {"path": "evidence.json", "sha256": sha256(saved).hexdigest()}

    def validate(self, run):
        return view.validate_report(self.root, "email", REPORT_PATH, run)

    def test_valid_report_sorted_by_implementation(self):
        self.assertEqual([row["name"] for row in self.validate(self.run_data)],
                         ["candidate", "reference"])

    def test_schema_and_comparison_failures(self):
        for field, value, message in (
            ("schema_version", True, "schema_version"),
            ("unexpected", 1, "unknown fields"),
            ("version", "current", "version"),
            ("rounds", 4, "integer"),
            ("warmup", 0, "integer"),
            ("baseline", "absent", "baseline"),
        ):
            with self.subTest(field=field):
                with self.assertRaisesRegex(DocError, message):
                    self.validate(dict(self.run_data, **{field: value}))

    def test_report_evidence_must_match(self):
        with self.assertRaisesRegex(DocError, "comparison metadata"):
            self.validate(dict(self.run_data, host="another host"))
        (self.root / "evidence.json").write_text("{}")
        with self.assertRaisesRegex(DocError, "artifact digest"):
            self.validate(self.run_data)

    def test_report_identity_must_match_original_artifact(self):
        for field, value in (
            ("package", "mime"),
            ("scenario", "Different workload"),
            ("source_rev", "c" * 40),
            ("compiler_rev", "d" * 40),
        ):
            with self.subTest(field=field):
                original = dict(self.run_data, **{field: value})
                del original["evidence_ref"]
                saved = json_text(original).encode()
                (self.root / "evidence.json").write_bytes(saved)
                ref = dict(self.run_data["evidence_ref"], sha256=sha256(saved).hexdigest())
                with self.assertRaisesRegex(DocError, f"comparison metadata for {field}"):
                    self.validate(dict(self.run_data, evidence_ref=ref))

    def test_result_failures(self):
        for field, value, message in (
            ("raw_stdout_sha256", ["0" * 64] * 6, "matching raw stdout"),
            ("samples_ms", [1] * 4, "timing sample"),
            ("samples_ms", [float("inf")] * 5, "finite"),
            ("samples_ms", [2, 2, 2, 2, 2.00001], "original artifact"),
            ("p95_ms", 99, "measured samples"),
            ("speedup_vs_baseline", 8, "baseline median"),
            ("command", "bin/reference --input=/home/example/input", "command template|local paths"),
            ("command", "bin/reference '/home/example/input'", "command template|local paths"),
        ):
            with self.subTest(field=field, value=value):
                run = deepcopy(self.run_data)
                run["results"][0][field] = value
                with self.assertRaisesRegex(DocError, message):
                    self.validate(run)

    def test_duplicate_implementation(self):
        run = deepcopy(self.run_data)
        run["results"].append(run["results"][0])
        with self.assertRaisesRegex(DocError, "duplicate primary key"):
            self.validate(run)


class HistoryTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name).resolve()
        self.relative = view.HISTORY["email"]
        self.history = (docs.ROOT / self.relative).read_text()
        self.file = self.root / self.relative
        self.file.parent.mkdir(parents=True)
        for path in view.HISTORY.values():
            (self.root / path).write_bytes((docs.ROOT / path).read_bytes())

    def test_history_checks(self):
        for old, new, message in (
            (",ms,,legacy,", ",s,,legacy,", "invalid unit"),
            (",ms,,legacy,", ",ms,,verified,", "marked legacy"),
            (",ms,,legacy,", ",ms,,legacy,/tmp,", "wrong number"),
        ):
            with self.subTest(message=message):
                self.file.write_text(self.history.replace(old, new, 1))
                with self.assertRaisesRegex(DocError, message):
                    view.load_history(self.root, "email")
        lines = self.history.splitlines()
        self.file.write_text(self.history + lines[1] + "\n")
        with self.assertRaisesRegex(DocError, "duplicate primary key"):
            view.load_history(self.root, "email")

    def test_sorting_and_source_coverage(self):
        header, *lines = self.history.splitlines()
        self.file.write_text("\n".join([header, *reversed(lines)]) + "\n")
        rows, _ = view.load_history(self.root, "email")
        keys = [tuple(row[key] for key in view.KEY) for row in rows]
        self.assertEqual(keys, sorted(keys))
        view.validate(self.root)
        self.file.write_text("\n".join([header, *(line for line in lines if "dkim-086," not in line)]) + "\n")
        with self.assertRaisesRegex(DocError, "cover each line once"):
            view.load_history(self.root, "email")

    def test_snapshot_rejects_deleted_slowdown_observation(self):
        path = self.root / view.HISTORY["quic"]
        lines = path.read_text().splitlines(keepends=True)
        remaining = [line for line in lines if not line.startswith(
            "quic-0314,packets,Pion,median_ratio,0.65398,")]
        self.assertEqual(len(remaining), len(lines) - 1)
        path.write_text("".join(remaining))
        with self.assertRaisesRegex(DocError, "quic.csv: historical snapshot digest mismatch"):
            view.validate(self.root)

    def test_snapshot_rejects_changed_source_blob(self):
        # WireGuard has one archive row, so a different valid blob cannot be
        # caught by checking whether its archive ranges agree with each other.
        path = self.root / view.HISTORY["wireguard"]
        _, (archive,) = view.load_history(self.root, "wireguard")
        path.write_text(path.read_text().replace(archive["source_blob"], "a" * 40))
        with self.assertRaisesRegex(DocError, "wireguard.csv: historical snapshot digest mismatch"):
            view.validate(self.root)

    def test_all_package_views_match_tracked_generated_blocks(self):
        views, _ = docs.discover(docs.ROOT)
        scope = views["pkg_benchmarks"]
        self.assertEqual(scope.outputs, view.OUTPUTS)
        self.assertEqual(list(docs.render_view(docs.ROOT, scope)), [])


if __name__ == "__main__":
    unittest.main()
