"""Regression tests: oracle_run.py must not exit 0 on a listing that lost, repeated or mislabelled pages."""
import collections
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import support  # noqa: E402

sys.path.insert(0, support.BENCH)
import expected  # noqa: E402
import oracle_run  # noqa: E402

TWO = [("two", "cropbox_rotate_2page.pdf", 0, 1, None)]


class OracleRun(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="folio-bench-test-")
        self.addCleanup(shutil.rmtree, self.tmp, True)

    def listing(self, engine, entries=TWO):
        manifest = support.make_manifest(self.tmp, entries)
        code, out, err = support.run("oracle_run.py", "--engine", engine, "--manifest", manifest, "--px", "64")
        sys.stderr.write(f"\n    [{self._testMethodName}] exit {code}: "
                         + "; ".join(line for line in err.split("\n") if line.startswith("PROBLEM")) + "\n")
        return code, [line.split("\t") for line in out.split("\n") if line], err

    def test_complete_listing_exits_zero(self):
        code, lines, _ = self.listing(support.fake_engine(self.tmp, "ok"))
        self.assertEqual(code, 0)
        self.assertEqual([(line[3], line[9]) for line in lines], [("0", "ok"), ("1", "ok")])

    def test_partial_page_retains_pixels_and_fails_complete_listing(self):
        code, lines, err = self.listing(support.fake_engine(self.tmp, "partial"))
        self.assertEqual(code, 1)
        self.assertIn("page 1: status partial:unsupported, expected ok", err)
        self.assertIn("  partial:unsupported: 1", err)
        self.assertNotIn("malformed", err)
        self.assertNotIn("error:missing_page", err)
        self.assertEqual([(line[3], line[9]) for line in lines], [("0", "ok"), ("1", "partial:unsupported")])
        self.assertEqual(len(lines[1][8]), 64)
        partial = "\t".join(lines[1][2:])
        complete = partial.rsplit("\t", 1)[0] + "\tok"
        self.assertFalse(expected.matches_golden(partial, complete))
        self.assertFalse(expected.matches_golden(partial, partial))
        self.assertTrue(expected.matches_golden(complete, complete))

    def test_missing_last_page_fails(self):
        code, lines, err = self.listing(support.fake_engine(self.tmp, "missing_last"))
        self.assertEqual(code, 1)
        self.assertIn("missing page 1", err)
        self.assertEqual([(line[3], line[9]) for line in lines], [("0", "ok"), ("1", "error:missing_page")])

    def test_duplicated_page_fails(self):
        code, lines, err = self.listing(support.fake_engine(self.tmp, "duplicate"))
        self.assertEqual(code, 1)
        self.assertIn("duplicate line for page 0", err)
        self.assertEqual(len(lines), 2)

    def test_extra_page_fails(self):
        code, _, err = self.listing(support.fake_engine(self.tmp, "extra"))
        self.assertEqual(code, 1)
        self.assertIn("unexpected extra line for page 6", err)

    def test_wrong_input_hash_fails(self):
        code, lines, err = self.listing(support.fake_engine(self.tmp, "wrong_hash"))
        self.assertEqual(code, 1)
        self.assertIn("input hash mismatch", err)
        self.assertTrue(all(line[9] == "error:missing_page" for line in lines))

    def test_expected_password_error_is_one_document_line(self):
        entries = [("locked", "vector_paths.pdf", 0, 0, "error:open_failed:Decryption")]
        code, lines, _ = self.listing(support.fake_engine(self.tmp, "password"), entries)
        self.assertEqual(code, 0)
        self.assertEqual([(line[3], line[9]) for line in lines], [("-", "error:open_failed:Decryption")])

    def test_unexpected_password_error_fails(self):
        code, _, err = self.listing(support.fake_engine(self.tmp, "password"))
        self.assertEqual(code, 1)
        self.assertIn("unexpected extra document line", err)

    def test_expected_error_that_does_not_happen_fails(self):
        entries = [("locked", "vector_paths.pdf", 0, 0, "error:open_failed:Decryption")]
        code, _, err = self.listing(support.fake_engine(self.tmp, "ok"), entries)
        self.assertEqual(code, 1)
        self.assertIn("missing document line", err)

    def test_abort_during_second_page_keeps_first_and_fails(self):
        code, lines, err = self.listing(support.fake_engine(self.tmp, "abort_second"))
        self.assertEqual(code, 1)
        self.assertEqual([(line[3], line[9]) for line in lines], [("0", "ok"), ("1", "error:crash:signal6")])
        self.assertIn("status error:crash:signal6, expected ok", err)

    def test_non_zero_exit_with_all_pages_fails_without_inventing_a_line(self):
        code, lines, err = self.listing(support.fake_engine(self.tmp, "exit3"))
        self.assertEqual(code, 1)
        self.assertIn("engine failed (crash:exit3) although it reported every page", err)
        self.assertEqual([(line[3], line[9]) for line in lines], [("0", "ok"), ("1", "ok")])

    # --- the manifest is an exact key set: no line may stand in for another -----------------------

    def test_document_ok_line_cannot_stand_for_pages(self):  # Astra P0-1a
        code, lines, err = self.listing(support.fake_engine(self.tmp, "doc_ok"))
        self.assertEqual(code, 1)
        self.assertIn("missing page 0", err)
        self.assertIn("missing page 1", err)
        self.assertEqual([line[9] for line in lines], ["error:missing_page"] * 2)

    def test_document_error_line_is_accepted_only_when_declared(self):
        code, lines, err = self.listing(support.fake_engine(self.tmp, "password"))
        self.assertEqual(code, 1)
        self.assertIn("unexpected extra document line (status error:open_failed:Decryption)", err)
        self.assertEqual([line[3] for line in lines], ["0", "1"])

    def test_engine_printed_missing_page_fails(self):  # Astra P0-1b
        code, lines, err = self.listing(support.fake_engine(self.tmp, "engine_missing_page"))
        self.assertEqual(code, 1)
        self.assertIn("page 1: status error:missing_page, expected ok", err)

    def test_document_line_mixed_with_page_lines_fails(self):
        code, _, err = self.listing(support.fake_engine(self.tmp, "mixed"))
        self.assertEqual(code, 1)
        self.assertIn("unexpected extra document line", err)

    def test_declared_document_error_with_page_lines_fails(self):
        entries = [("locked", "cropbox_rotate_2page.pdf", 0, 1, "error:open_failed:Decryption")]
        code, lines, err = self.listing(support.fake_engine(self.tmp, "mixed"), entries)
        self.assertEqual(code, 1)
        self.assertIn("unexpected extra line for page 0", err)
        self.assertEqual([(line[3], line[9]) for line in lines], [("-", "error:open_failed:Decryption")])

    def test_malformed_output_line_fails(self):
        code, _, err = self.listing(support.fake_engine(self.tmp, "garbage"))
        self.assertEqual(code, 1)
        self.assertIn("malformed output line 1", err)

    def test_ok_line_without_pixel_hash_fails(self):
        code, _, err = self.listing(support.fake_engine(self.tmp, "bad_ok"))
        self.assertEqual(code, 1)
        self.assertIn("malformed ok line for page 0", err)

    def test_driver_statuses_cannot_be_declared_as_expected(self):
        entries = [("x", "vector_paths.pdf", 0, 0, "error:missing_page")]
        manifest = support.make_manifest(self.tmp, entries)
        code, _, err = support.run("oracle_run.py", "--engine", support.fake_engine(self.tmp, "ok"),
                                   "--manifest", manifest, "--px", "64")
        self.assertNotEqual(code, 0)
        self.assertIn("expected_status must be a whole-document engine error", err)

    def test_a_size_named_twice_is_refused(self):
        manifest = support.make_manifest(self.tmp, TWO)
        code, out, err = support.run("oracle_run.py", "--engine", support.fake_engine(self.tmp, "ok"),
                                     "--manifest", manifest, "--px", "64,64")
        self.assertEqual((code, out), (2, ""))
        self.assertIn("sizes must be distinct", err)

    def test_manifest_with_a_repeated_id_or_unknown_only_is_refused(self):
        manifest = support.make_manifest(self.tmp, TWO + TWO)
        engine = support.fake_engine(self.tmp, "ok")
        code, out, err = support.run("oracle_run.py", "--engine", engine, "--manifest", manifest, "--px", "64")
        self.assertEqual((code, out), (2, ""))
        self.assertIn("manifest ids are not unique", err)
        manifest = support.make_manifest(self.tmp, TWO)
        code, out, err = support.run("oracle_run.py", "--engine", engine, "--manifest", manifest, "--px", "64",
                                     "--only", "tow")
        self.assertEqual((code, out), (2, ""))
        self.assertIn("no such manifest entry", err)

    def test_engine_that_prints_nothing_fails(self):
        code, lines, err = self.listing("native:/usr/bin/true")
        self.assertEqual(code, 1)
        self.assertIn("missing page 0", err)
        self.assertEqual(len(lines), 2)

    def test_engine_that_cannot_start_fails(self):
        code, lines, _ = self.listing("native:/nonexistent/engine")
        self.assertEqual(code, 1)
        self.assertTrue(lines[0][9].startswith("error:crash:"))

    def test_missing_input_file_fails(self):
        manifest = support.make_manifest(self.tmp, TWO)
        os.remove(os.path.join(self.tmp, "selfmade", "cropbox_rotate_2page.pdf"))
        code, out, _ = support.run("oracle_run.py", "--engine", support.fake_engine(self.tmp, "ok"),
                                   "--manifest", manifest, "--px", "64")
        self.assertEqual(code, 1)
        self.assertEqual(out.count("error:missing_file"), 2)


class CommittedGoldens(unittest.TestCase):
    """The committed listings must be exactly the manifest's key set with the expected statuses."""

    def test_goldens_cover_the_manifest(self):
        with open(oracle_run.DEFAULT_MANIFEST, encoding="utf-8") as handle:
            entries = json.load(handle)["entries"]
        for name in ("native-x86_64.tsv", "wasm32-simd128.tsv"):
            groups = collections.defaultdict(list)
            with open(os.path.join(support.BENCH, "goldens", name), encoding="utf-8") as handle:
                for line in handle:
                    px, ident, rest = line.rstrip("\n").split("\t", 2)
                    groups[(px, ident)].append(rest)
            self.assertEqual(set(groups), {(px, entry["id"]) for px in ("256", "1024", "4096") for entry in entries})
            for px in ("256", "1024", "4096"):
                for entry in entries:
                    text = "".join(line + "\n" for line in groups[(px, entry["id"])])
                    lines, problems = oracle_run.listing(entry, text)
                    self.assertEqual(problems, [], f"{name} px {px} {entry['id']}")
                    self.assertEqual(lines, groups[(px, entry["id"])])


def tiny_worker_wasm(error_on_repeat=False, error_on_page1=False):
    """A 2-page ABI v1 worker (hand-assembled, no toolchain needed). By default its render of page 1
    traps; with `error_on_repeat` every render after the first returns an ordinary worker error; with
    `error_on_page1` page 1 returns an ordinary worker error instead of trapping."""
    def uleb(value):
        out = bytearray()
        while True:
            byte = value & 0x7F
            value >>= 7
            out.append(byte | (0x80 if value else 0))
            if not value:
                return bytes(out)

    def sleb(value):
        out = bytearray()
        while True:
            byte = value & 0x7F
            value >>= 7
            done = (value == 0 and not byte & 0x40) or (value == -1 and byte & 0x40)
            out.append(byte | (0 if done else 0x80))
            if done:
                return bytes(out)

    def const(value):
        return b"\x41" + sleb(value)

    def section(ident, payload):
        return bytes([ident]) + uleb(len(payload)) + payload

    def vec(items):
        return uleb(len(items)) + b"".join(items)

    def name(text):
        return uleb(len(text)) + text.encode()

    store8, store32, load8, load32 = b"\x3a\x00\x00", b"\x36\x00\x00", b"\x2d\x00\x00", b"\x28\x00\x00"
    invoke = (const(4096) + const(1) + store8
              + const(1024) + load8 + const(1) + b"\x46" + b"\x04\x40"
              + const(4097) + const(2) + store32
              + b"\x05"
              + const(1025) + load32 + b"\x04\x40\x00\x0b"
              + const(4097) + const(1) + store32 + const(4101) + const(1) + store32
              + b"\x0b" + const(21) + b"\x0b")
    if error_on_repeat:  # frame[0] = (mem[5000] == 0); mem[5000] = 1: only the first render succeeds
        invoke = invoke.replace(const(1025) + load32 + b"\x04\x40\x00\x0b",
                                const(4096) + const(5000) + load32 + b"\x45" + store8
                                + const(5000) + const(1) + store32)
    elif error_on_page1:  # if page != 0: frame[0] = 0
        invoke = invoke.replace(const(1025) + load32 + b"\x04\x40\x00\x0b",
                                const(1025) + load32 + b"\x04\x40" + const(4096) + const(0) + store8 + b"\x0b")
    bodies = [const(1) + b"\x0b", const(1024) + b"\x0b", invoke, const(4096) + b"\x0b"]
    exports = [name("abi_version") + b"\x00\x00", name("prepare") + b"\x00\x01", name("invoke") + b"\x00\x02",
               name("output_ptr") + b"\x00\x03", name("memory") + b"\x02\x00"]
    return (b"\x00asm\x01\x00\x00\x00"
            + section(1, vec([b"\x60\x00\x01\x7f", b"\x60\x01\x7f\x01\x7f"]))
            + section(3, vec([b"\x00", b"\x01", b"\x00", b"\x00"]))
            + section(5, vec([b"\x00\x01"]))
            + section(7, vec(exports))
            + section(10, vec([uleb(len(body) + 1) + b"\x00" + body for body in bodies])))


@unittest.skipUnless(shutil.which(os.environ.get("NODE", "node")), "node is not installed")
class WasmRunner(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="folio-bench-test-")
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.wasm = os.path.join(self.tmp, "trap-on-page-1.wasm")
        with open(self.wasm, "wb") as handle:
            handle.write(tiny_worker_wasm())
        self.pdf = os.path.join(support.SELFMADE, "cropbox_rotate_2page.pdf")

    def test_trap_on_second_page_keeps_first_line_and_exits_non_zero(self):
        proc = subprocess.run([os.environ.get("NODE", "node"), os.path.join(support.BENCH, "rust-oracle", "run_wasm.mjs"),
                               self.wasm, "--px", "64", "--timing", self.pdf],
                              stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        lines = [line.split("\t") for line in proc.stdout.split("\n") if line]
        sys.stderr.write(f"\n    [{self._testMethodName}] exit {proc.returncode}: "
                         f"{[(line[1], line[7]) for line in lines]}\n")
        self.assertEqual(proc.returncode, 3)
        self.assertEqual([(line[1], line[7]) for line in lines], [("0", "ok"), ("1", "error:trap")])
        kinds = {line.split("\t")[2] for line in proc.stderr.split("\n") if line.startswith("timing")}
        self.assertLessEqual({"compile", "instantiate", "copy_in", "open", "render", "copy", "memory_pages"}, kinds)

    def test_non_ok_page_still_reports_memory_pages(self):
        wasm = os.path.join(self.tmp, "error-on-page-1.wasm")
        with open(wasm, "wb") as handle:
            handle.write(tiny_worker_wasm(error_on_page1=True))
        proc = subprocess.run([os.environ.get("NODE", "node"), os.path.join(support.BENCH, "rust-oracle", "run_wasm.mjs"),
                               wasm, "--px", "64", "--timing", self.pdf],
                              stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertEqual(proc.returncode, 0)
        lines = [line.split("\t") for line in proc.stdout.split("\n") if line]
        self.assertEqual([(line[1], line[7]) for line in lines], [("0", "ok"), ("1", "error:other")])
        mem_pages = [(line.split("\t")[3], line.split("\t")[5])
                     for line in proc.stderr.split("\n") if line.startswith("timing\t") and "\tmemory_pages\t" in line]
        self.assertEqual(mem_pages, [("0", "1"), ("1", "1")])

    def test_driver_reports_the_trap(self):
        manifest = support.make_manifest(self.tmp, TWO)
        code, out, err = support.run("oracle_run.py", "--engine", "wasm:" + self.wasm, "--manifest", manifest,
                                     "--px", "64")
        self.assertEqual(code, 1)
        self.assertIn("status error:trap, expected ok", err)
        self.assertEqual(out.count("\n"), 2)

    def test_ordinary_error_on_a_later_iteration_fails_with_page_and_iteration(self):  # Astra P1-4
        wasm = os.path.join(self.tmp, "error-on-repeat.wasm")
        with open(wasm, "wb") as handle:
            handle.write(tiny_worker_wasm(error_on_repeat=True))
        pdf = os.path.join(support.SELFMADE, "vector_paths.pdf")
        proc = subprocess.run([os.environ.get("NODE", "node"), os.path.join(support.BENCH, "rust-oracle", "run_wasm.mjs"),
                               wasm, "--px", "64", "--pages", "0-0", "--timing", "--repeat", "2", pdf],
                              stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        sys.stderr.write(f"\n    [{self._testMethodName}] exit {proc.returncode}: {proc.stderr.strip().splitlines()[-1]}\n")
        self.assertEqual(proc.returncode, 4)
        self.assertIn("page 0 iteration 1: error:other, but iteration 0 was ok", proc.stderr)
        self.assertEqual(proc.stdout.count("\tok\n"), 1)
        manifest = support.make_manifest(self.tmp, [("one", "vector_paths.pdf", 0, 0, None)])
        out = os.path.join(self.tmp, "samples.tsv")
        code, _, err = support.run("aa_timing.py", "--a", "wasm:" + wasm, "--b", "wasm:" + wasm, "--cpu", "-1",
                                   "--manifest", manifest, "--px", "64", "--warmup", "0", "--rounds", "2",
                                   "--repeat", "2", "--out", out)
        self.assertEqual(code, 1)
        self.assertIn("engine exited with status 4", err)
        self.assertIn("missing timing render 0 1", err)
        code, text, _ = support.run("aa_stats.py", out)
        self.assertEqual(code, 1)
        self.assertNotIn("ratio", text)

    def test_unreadable_input_exits_non_zero(self):
        proc = subprocess.run([os.environ.get("NODE", "node"), os.path.join(support.BENCH, "rust-oracle", "run_wasm.mjs"),
                               self.wasm, os.path.join(self.tmp, "missing.pdf")],
                              stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        self.assertNotEqual(proc.returncode, 0)
        self.assertEqual(proc.stdout, b"")


if __name__ == "__main__":
    unittest.main()
