"""What the parity scripts must refuse: python3 -B -m unittest discover -s packages/folio_font/bench/tests"""
import contextlib
import io
import os
import stat
import subprocess
import sys
import tempfile
import unittest

BENCH = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, BENCH)

import compare_hints  # noqa: E402
import compare_pdfs  # noqa: E402
import corpus  # noqa: E402

VALUE = "3:0123456789abcdef"
OTHER = "3:fedcba9876543210"


def write(path, content, mode=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as handle:
        handle.write(content.encode() if isinstance(content, str) else content)
    if mode:
        os.chmod(path, mode)


def snapshot(root):
    """Every path below `root` with the contents of the files."""
    found = {}
    for directory, directories, names in os.walk(root):
        found.update({os.path.join(directory, name): None for name in directories})
        for name in names:
            with open(os.path.join(directory, name), "rb") as handle:
                found[os.path.join(directory, name)] = handle.read()
    return found


def quiet(function, *args):
    """The exit status, a message counting as 1, and what was printed or said."""
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        try:
            return function(*args), out.getvalue()
        except SystemExit as error:
            return 1, out.getvalue() + str(error)


class Case(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.dir = directory.name


class OutputDirectory(Case):
    """Both run scripts, with a `cargo` that only records that it was reached."""
    ARGUMENTS = {"run_hint_parity.sh": [], "run_reliant_parity.sh": ["0", "0", "1", "/dev/null"]}

    def run_script(self, script, out):
        tools, reached = os.path.join(self.dir, "tools"), os.path.join(self.dir, "reached")
        write(os.path.join(tools, "cargo"), '#!/bin/sh\n: > "$REACHED"\nexit 9\n', stat.S_IRWXU)
        if os.path.exists(reached):
            os.remove(reached)
        env = {**os.environ, "PATH": tools + os.pathsep + os.environ["PATH"], "REACHED": reached, "PIONC": "false", "HINT_JOBS": "1"}
        done = subprocess.run(["sh", os.path.join(BENCH, script), out] + self.ARGUMENTS[script], env=env, text=True,
                              stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False)
        return done.returncode, done.stderr, os.path.exists(reached)

    def check_refused(self, files):
        for i, script in enumerate(self.ARGUMENTS):
            with self.subTest(script=script):
                out = os.path.join(self.dir, "out%d" % i)
                for name, content in files.items():
                    write(os.path.join(out, name), content)
                before = snapshot(out)
                status, stderr, reached = self.run_script(script, out)
                self.assertEqual((status, reached), (2, False), stderr)
                self.assertIn("not empty", stderr)
                self.assertEqual(snapshot(out), before)

    def test_hidden_file(self):
        self.check_refused({".sentinel": "keep"})

    def test_fonts_of_the_caller(self):
        self.check_refused({".sentinel": "keep", "fonts/mine.ttf": "font", "rust-wasm32/mine.ttf.txt": "dump"})

    def test_not_a_directory(self):
        for script in self.ARGUMENTS:
            with self.subTest(script=script):
                out = os.path.join(self.dir, "file")
                write(out, "keep")
                status, _, reached = self.run_script(script, out)
                self.assertEqual((status, reached), (2, False))
                self.assertEqual(snapshot(self.dir)[out], b"keep")

    def test_new_and_empty_directories_are_accepted(self):
        for script in self.ARGUMENTS:
            for out in (os.path.join(self.dir, script, "new"), os.path.join(self.dir, script, "empty")):
                with self.subTest(out=out):
                    if out.endswith("empty"):
                        os.makedirs(out)
                    status, stderr, reached = self.run_script(script, out)
                    self.assertEqual((status, reached), (9, True), stderr)


def dump(count, limit=0, value=VALUE):
    shown = count if limit == 0 else min(count, limit)
    return ["glyphs %d" % count] + ["\t".join([str(i * count // shown)] + [value] * 18) for i in range(shown)]


class Hints(Case):
    def compare(self, reference, candidate, limit=0, fonts=("a.ttf",)):
        """`reference` and `candidate` are `{font: lines}`."""
        for name in fonts:
            write(os.path.join(self.dir, "fonts", name), b"\0\1\0\0\0\0")
        for directory, dumps in (("want", reference), ("got", candidate)):
            os.makedirs(os.path.join(self.dir, directory))
            for name, lines in dumps.items():
                write(os.path.join(self.dir, directory, name + ".txt"), "".join(line + "\n" for line in lines))
        return quiet(compare_hints.main, ["--max", str(limit), self.dir, "want", "got"])

    def refuse(self, reference, candidate, message, **options):
        status, printed = self.compare(reference, candidate, **options)
        self.assertEqual(status, 1, printed)
        self.assertIn(message, printed)

    def refuse_both(self, lines, message, limit=0):
        """The same bad dump on both sides, then on either side."""
        good = dump(10, limit)
        for want, got in ((lines, lines), (lines, good), (good, lines)):
            with self.subTest(want=want[:1], got=got[:1]), tempfile.TemporaryDirectory() as self.dir:
                self.refuse({"a.ttf": want}, {"a.ttf": got}, message, limit=limit)

    def test_identical(self):
        for count, limit in ((10, 0), (10, 4), (3, 4), (4, 4)):
            with self.subTest(count=count, limit=limit), tempfile.TemporaryDirectory() as self.dir:
                status, printed = self.compare({"a.ttf": dump(count, limit)}, {"a.ttf": dump(count, limit)}, limit=limit)
                self.assertEqual(status, 0, printed)
                self.assertIn("glyphs=%d " % min(count, limit or count), printed)

    def test_different_outline(self):
        changed = dump(10)
        changed[4] = changed[4][:-len(VALUE)] + OTHER
        self.refuse({"a.ttf": dump(10)}, {"a.ttf": changed}, "glyph 3 at unhinted")

    def test_header_only(self):
        self.refuse_both(["glyphs 10"], "0 glyph lines, expected 10")

    def test_missing_line(self):
        self.refuse_both(dump(10)[:-1], "9 glyph lines, expected 10")

    def test_sampled_dump_is_not_complete(self):
        self.refuse_both(dump(10, 4), "4 glyph lines, expected 10")

    def test_complete_dump_is_not_the_sample(self):
        self.refuse_both(dump(10), "10 glyph lines, expected 4", limit=4)

    def test_other_glyphs_than_the_sample(self):
        lines = dump(10, 4)
        self.refuse_both(lines[:2] + ["3" + lines[2][1:]] + lines[3:], "glyph 3 in place of 2", limit=4)

    def test_repeated_glyph(self):
        lines = dump(10)
        self.refuse_both(lines[:2] + [lines[1]] + lines[3:], "glyph 0 in place of 1")

    def test_columns(self):
        lines = dump(10)
        for bad in (lines[3].rsplit("\t", 1)[0], lines[3] + "\t" + VALUE, lines[3].replace(VALUE, "", 1), lines[3].replace(VALUE, "x", 1)):
            with self.subTest(bad=bad):
                self.refuse_both(lines[:3] + [bad] + lines[4:], "malformed line")

    def test_trap(self):
        self.refuse_both(["trap unreachable"], "not a dump: trap unreachable")

    def test_empty_dump(self):
        self.refuse_both([], "not a dump: (empty)")

    def test_missing_dump(self):
        both, fonts = {"a.ttf": dump(2), "b.ttf": dump(2)}, ("a.ttf", "b.ttf")
        for want, got in ((both, {"a.ttf": dump(2)}), ({"a.ttf": dump(2)}, both), ({"a.ttf": dump(2)},) * 2):
            with self.subTest(want=len(want), got=len(got)), tempfile.TemporaryDirectory() as self.dir:
                self.refuse(want, got, "b.ttf: no dump", fonts=fonts)

    def test_dump_without_font(self):
        self.refuse({"a.ttf": dump(2)}, {"a.ttf": dump(2), "b.ttf": dump(2)}, "b.ttf.txt: no such font")

    def test_no_glyphs_at_all(self):
        self.refuse({"a.ttf": ["no font"]}, {"a.ttf": ["no font"]}, "no glyphs compared")

    def test_no_fonts(self):
        os.makedirs(os.path.join(self.dir, "fonts"))
        self.refuse({}, {}, "no fonts", fonts=())

    def test_candidate_twice_or_the_reference(self):
        write(os.path.join(self.dir, "fonts", "a.ttf"), "font")
        for candidates in (["got", "got"], ["want"]):
            status, printed = quiet(compare_hints.main, ["--max", "0", self.dir, "want"] + candidates)
            self.assertEqual(status, 1)
            self.assertIn("the same dumps twice", printed)


class Pdfs(Case):
    """Both programs are scripts that look up the output and exit status in a directory, by the PDF's name."""

    def compare(self, oracle, folio, listed="", timeout=60):
        root = os.path.join(self.dir, "pdfs")
        for name in oracle:
            write(os.path.join(root, name), "pdf " + name)
        commands = []
        for side, outputs in (("oracle", oracle), ("folio", folio)):
            lines = ["#!/bin/sh", 'case "$2" in']
            lines += ["*/%s) %s ;;" % item for item in outputs.items()]
            commands.append(os.path.join(self.dir, side))
            write(commands[-1], "\n".join(lines + ["esac", ""]), stat.S_IRWXU)
        expected = os.path.join(self.dir, "expected.txt")
        write(expected, listed)
        self.addCleanup(setattr, compare_pdfs, "TIMEOUT", compare_pdfs.TIMEOUT)
        compare_pdfs.TIMEOUT = timeout
        return quiet(compare_pdfs.compare_all, 2, *commands, root, corpus.identity(root, sorted(oracle)), expected)

    GLYPHS = "echo 'a b'; echo c"
    LISTED = "b.pdf\tnothing\topen_failed\treason\n"

    def test_identical_and_listed(self):
        status, printed = self.compare({"a.pdf": self.GLYPHS, "b.pdf": ":"}, {"a.pdf": self.GLYPHS, "b.pdf": "echo open_failed"}, self.LISTED)
        self.assertEqual(status, 0, printed)
        self.assertIn("1 identical of 2 (2 glyphs), 1 listed as different, 0 not", printed)

    def test_different(self):
        status, printed = self.compare({"a.pdf": self.GLYPHS}, {"a.pdf": "echo 'a b'; echo d"})
        self.assertEqual(status, 1)
        self.assertIn("a.pdf: line 2 of 2: d, oracle c", printed)

    def test_listed_pdf_with_another_result(self):
        for oracle, folio in ((":", "echo 'page 0 failed'"), ("echo x", "echo open_failed"), (":", ":"), ("echo open_failed",) * 2):
            with self.subTest(oracle=oracle, folio=folio), tempfile.TemporaryDirectory() as self.dir:
                status, printed = self.compare({"a.pdf": self.GLYPHS, "b.pdf": oracle}, {"a.pdf": self.GLYPHS, "b.pdf": folio}, self.LISTED)
                self.assertEqual(status, 1)
                self.assertIn("b.pdf: listed as", printed)

    def test_exit_status_fails_even_when_listed(self):
        for oracle, folio in ((":", "echo open_failed; exit 3"), ("exit 3", "echo open_failed"), ("exit 3", "exit 3"), (":", "kill -9 $$")):
            with self.subTest(oracle=oracle, folio=folio), tempfile.TemporaryDirectory() as self.dir:
                status, printed = self.compare({"a.pdf": self.GLYPHS, "b.pdf": oracle}, {"a.pdf": self.GLYPHS, "b.pdf": folio}, self.LISTED)
                self.assertEqual(status, 1)
                self.assertIn("exit status", printed)

    def test_exit_status_fails_with_the_same_output(self):
        status, _ = self.compare({"a.pdf": self.GLYPHS}, {"a.pdf": self.GLYPHS + "; exit 1"})
        self.assertEqual(status, 1)

    def test_timeout_fails_even_when_listed(self):
        status, printed = self.compare({"a.pdf": self.GLYPHS, "b.pdf": ":"},
                                       {"a.pdf": self.GLYPHS, "b.pdf": "echo open_failed; exec sleep 30"}, self.LISTED, timeout=1)
        self.assertEqual(status, 1)
        self.assertIn("folio: timeout", printed)

    def test_no_glyphs_at_all(self):
        status, printed = self.compare({"a.pdf": ":"}, {"a.pdf": ":"})
        self.assertEqual(status, 1)
        self.assertIn("no glyphs compared", printed)

    def test_bad_lists(self):
        for listed in (self.LISTED * 2, self.LISTED.replace("b.pdf", "c.pdf"), "b.pdf\treason\n", "b.pdf\tx\tx\treason\n"):
            with self.subTest(listed=listed), tempfile.TemporaryDirectory() as self.dir:
                status, _ = self.compare({"a.pdf": self.GLYPHS, "b.pdf": ":"}, {"a.pdf": self.GLYPHS, "b.pdf": "echo open_failed"}, listed)
                self.assertEqual(status, 1)


class Corpus(Case):
    def check(self):
        return quiet(corpus.check, self.dir, corpus.members(self.dir, ".pdf"), self.want, "pdfs")[0]

    def test_members(self):
        write(os.path.join(self.dir, "a.pdf"), "a")
        write(os.path.join(self.dir, "sub", "a.pdf"), "b")
        self.want = corpus.identity(self.dir, ["a.pdf", "sub/a.pdf"])
        self.assertIsNone(self.check())
        write(os.path.join(self.dir, "c.pdf"), "c")
        self.assertEqual(self.check(), 1, "one too many")
        os.remove(os.path.join(self.dir, "c.pdf"))
        os.remove(os.path.join(self.dir, "a.pdf"))
        self.assertEqual(self.check(), 1, "one missing")
        write(os.path.join(self.dir, "b.pdf"), "a")
        self.assertEqual(self.check(), 1, "another name")
        os.remove(os.path.join(self.dir, "b.pdf"))
        write(os.path.join(self.dir, "a.pdf"), "b")
        self.assertEqual(self.check(), 1, "other contents")

    def test_empty(self):
        self.want = corpus.identity(self.dir, [])
        self.assertEqual(self.check(), 1)

    def test_the_lists_in_the_repository(self):
        for count, digest in corpus.CORPORA.values():
            self.assertGreater(count, 0)
            self.assertRegex(digest, "^[0-9a-f]{64}$")
        with open(os.path.join(BENCH, "pdf_expected.txt"), encoding="utf-8") as handle:
            names = {line.split("\t")[0] for line in handle if not line.startswith("#")}
        self.assertEqual(len(compare_pdfs.read_expected(os.path.join(BENCH, "pdf_expected.txt"), names)), len(names))


if __name__ == "__main__":
    unittest.main()
