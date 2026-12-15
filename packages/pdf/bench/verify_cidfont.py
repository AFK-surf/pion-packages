"""Independently verify embedded PDFs with qpdf, Poppler and FontTools."""

import argparse
from io import BytesIO
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from fontTools.cffLib import CFFFontSet
from fontTools.pens.recordingPen import RecordingPen
from fontTools.ttLib import TTFont


FIXTURES = Path(__file__).resolve().parents[1] / "font_fixture"
SAMPLE = "Aéüß中文排版测试😀Α"


def run(*args):
    return subprocess.check_output(args, stderr=subprocess.PIPE)


def verify_cff(path, pdf, sample, mode):
    info = json.loads(run("qpdf", "--json", pdf))["qpdf"][-1]
    streams = [(key, value["stream"]["dict"]) for key, value in info.items()
               if "stream" in value and value["stream"]["dict"].get("/Subtype") == "/CIDFontType0C"]
    assert len(streams) == 1, streams
    cid_obj, stream = streams[0]
    assert stream["/Filter"] == "/FlateDecode", stream
    program = run("qpdf", "--show-object=" + cid_obj.split()[0][4:], "--filtered-stream-data", pdf)
    # The CFF1 header must start the bare stream, before any SFNT table directory.
    assert program[0] == 1, program[:4]
    cff = CFFFontSet()
    cff.decompile(BytesIO(program), TTFont())
    result = cff[cff.fontNames[0]]
    assert result.ROS == ("Adobe", "Identity", 0)
    assert result.charset[0] == ".notdef"
    with TTFont(path) as source:
        if mode == "full":
            assert len(result.charset) >= source["maxp"].numGlyphs
        else:
            assert len(result.charset) == len(set(sample)) + 1
        original = source["CFF "].cff[source["CFF "].cff.fontNames[0]]
        cmap = source.getBestCmap()
        for cid, scalar in enumerate(dict.fromkeys(sample), 1):
            before, after = RecordingPen(), RecordingPen()
            original.CharStrings[cmap[ord(scalar)]].draw(before)
            result.CharStrings[f"cid{cid:05}"].draw(after)
            assert before.value == after.value, (path, cid, scalar)
    return len(program)


def verify(binary, path, sample, out):
    sizes = {}
    for mode in ("subset", "full"):
        pdf = out / f"{path.stem}-{mode}.pdf"
        run(binary, "cidfont", path, sample, "1", mode, pdf)
        run("qpdf", "--check", pdf)
        actual = run("pdftotext", pdf, "-").decode().strip()
        assert actual == sample, (path, mode, actual, sample)
        lengths = (pdf.stat().st_size,)
        if path.suffix == ".otf":
            lengths += (verify_cff(path, pdf, sample, mode),)
        sizes[mode] = lengths
    assert sizes["subset"][0] < sizes["full"][0], sizes
    print(f"{path.name}: subset {sizes['subset']} B, full {sizes['full']} B, exact text and qpdf clean")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("binary", type=Path, help="built PDF Pion benchmark executable")
    parser.add_argument("--font", nargs=2, action="append", default=[], metavar=("FONT", "TEXT"))
    args = parser.parse_args()
    with TemporaryDirectory() as tmp:
        out = Path(tmp)
        for name in ("unicode.ttf", "unicode.otf", "cid.otf"):
            verify(args.binary.resolve(), FIXTURES / name, SAMPLE, out)
        for name, sample in args.font:
            verify(args.binary.resolve(), Path(name), sample, out)


if __name__ == "__main__":
    main()
