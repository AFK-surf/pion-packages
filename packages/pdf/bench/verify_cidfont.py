"""Independently verify embedded PDFs with qpdf, Poppler and FontTools."""

import argparse
from io import BytesIO
import json
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory

from fontTools.cffLib import CFFFontSet
from fontTools.pens.recordingPen import RecordingPen
from fontTools.ttLib import TTFont


FIXTURES = Path(__file__).resolve().parents[1] / "font_fixture"
SAMPLE = "Aéüß中文排版测试😀Α"
GLYPH_RUN = [
    (1, "fi", 50.0, 720.0),
    (1, "ffi", 56.0, 720.0),
    (3, "", 58.25, 722.0),
    (131, "👩‍💻", 61.25, 720.0),
    (3, "é", 67.25, 720.0),
    (3, "é", 73.25, 720.0),
    (1, "A", 79.25, 720.0),
    (2, "A", 85.25, 720.0),
]


def run(*args):
    return subprocess.check_output(args, stderr=subprocess.PIPE)


def stream_data(pdf, reference):
    return run("qpdf", "--show-object=" + reference.split()[0], "--filtered-stream-data", pdf)


def verify_cff(path, pdf, mode, sample=None, cid_to_gid=None):
    info = json.loads(run("qpdf", "--json", pdf))["qpdf"][-1]
    streams = [(key, value["stream"]["dict"]) for key, value in info.items()
               if "stream" in value and value["stream"]["dict"].get("/Subtype") == "/CIDFontType0C"]
    assert len(streams) == 1, streams
    cid_obj, stream = streams[0]
    assert stream["/Filter"] == "/FlateDecode", stream
    program = stream_data(pdf, cid_obj.removeprefix("obj:"))
    # The CFF1 header must start the bare stream, before any SFNT table directory.
    assert program[0] == 1, program[:4]
    cff = CFFFontSet()
    cff.decompile(BytesIO(program), TTFont())
    result = cff[cff.fontNames[0]]
    assert result.ROS == ("Adobe", "Identity", 0)
    assert result.charset[0] == ".notdef"
    with TTFont(path) as source:
        if cid_to_gid is None:
            cmap = source.getBestCmap()
            cid_to_gid = {cid: source.getGlyphID(cmap[ord(scalar)])
                          for cid, scalar in enumerate(dict.fromkeys(sample), 1)}
        if mode == "full":
            assert len(result.charset) >= source["maxp"].numGlyphs
        else:
            assert len(result.charset) == len(cid_to_gid) + 1
        original = source["CFF "].cff[source["CFF "].cff.fontNames[0]]
        names = source.getGlyphOrder()
        for cid, gid in cid_to_gid.items():
            before, after = RecordingPen(), RecordingPen()
            original.CharStrings[names[gid]].draw(before)
            result.CharStrings[f"cid{cid:05}"].draw(after)
            assert before.value == after.value, (path, cid, gid)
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
            lengths += (verify_cff(path, pdf, mode, sample=sample),)
        sizes[mode] = lengths
    assert sizes["subset"][0] < sizes["full"][0], sizes
    print(f"{path.name}: subset {sizes['subset']} B, full {sizes['full']} B, exact text and qpdf clean")


def verify_truetype(path, pdf, objects, descendant, mode, cid_to_gid):
    assert descendant["/Subtype"] == "/CIDFontType2"
    descriptor = objects["obj:" + descendant["/FontDescriptor"]]["value"]
    program = stream_data(pdf, descriptor["/FontFile2"])
    # The repeated GIDs in this fixture require a real map in both modes.
    cid_map = stream_data(pdf, descendant["/CIDToGIDMap"])
    with TTFont(path) as source, TTFont(BytesIO(program)) as embedded:
        if mode == "full":
            assert embedded["maxp"].numGlyphs == source["maxp"].numGlyphs
        else:
            assert embedded["maxp"].numGlyphs == 1 + len(set(cid_to_gid.values()))
        original, result = source.getGlyphSet(), embedded.getGlyphSet()
        for cid, gid in cid_to_gid.items():
            mapped = int.from_bytes(cid_map[2 * cid:2 * cid + 2], "big")
            before, after = RecordingPen(), RecordingPen()
            original[source.getGlyphName(gid)].draw(before)
            result[embedded.getGlyphName(mapped)].draw(after)
            assert before.value == after.value, (path, cid, gid, mapped)


def cid_widths(descendant):
    table = iter(descendant["/W"])
    widths = {}
    for start in table:
        end = next(table)
        if isinstance(end, list):
            widths.update(enumerate(end, start))
        else:
            widths.update(dict.fromkeys(range(start, end + 1), next(table)))
    return widths


def verify_glyph_run(binary, path, out):
    sizes = []
    sample = "".join(text for _, text, _, _ in GLYPH_RUN)
    for mode in ("subset", "full"):
        pdf = out / f"{path.stem}-glyphrun-{mode}.pdf"
        run(binary, "glyphrun", path, mode, pdf)
        run("qpdf", "--check", pdf)
        actual = run("pdftotext", pdf, "-").decode().removesuffix("\n\n\f")
        assert actual == sample, (path, mode, actual, sample)
        info = json.loads(run("qpdf", "--json", pdf))
        objects = info["qpdf"][-1]
        page = info["pages"][0]
        fonts = objects["obj:" + page["object"]]["value"]["/Resources"]["/Font"]
        assert list(fonts) == ["/EF1"], fonts
        type0 = objects["obj:" + fonts["/EF1"]]["value"]
        descendant = objects["obj:" + type0["/DescendantFonts"][0]]["value"]
        assert type0["/Encoding"] == "/Identity-H"

        content = stream_data(pdf, page["contents"][0]).decode()
        groups = re.findall(r"1 0 0 1 (-?[\d.]+) (-?[\d.]+) Tm <([0-9A-F]+)> Tj", content)
        assert [len(codes) // 4 for _, _, codes in groups] == [2, 1, 2, 2, 1], content
        widths = cid_widths(descendant)
        placed = []
        for origin_x, origin_y, codes in groups:
            x, y = float(origin_x), float(origin_y)
            for i in range(0, len(codes), 4):
                cid = int(codes[i:i + 4], 16)
                placed.append((cid, x, y))
                x += widths.get(cid, descendant["/DW"]) * 12 / 1000
        assert len(placed) == len(GLYPH_RUN)
        cmap = stream_data(pdf, type0["/ToUnicode"]).decode()
        mappings = dict(re.findall(r"^<([0-9A-F]{4})> <([0-9A-F]+)>$", cmap, flags=re.M))
        assert mappings.pop("0000") == "FFFF"  # codespace declaration
        cid_to_gid = {}
        pair_to_cid = {}
        for (cid, x, y), (gid, text, expected_x, expected_y) in zip(placed, GLYPH_RUN):
            assert (x, y) == (expected_x, expected_y), (path, mode, cid, x, y)
            assert cid == pair_to_cid.setdefault((gid, text), cid), (cid, gid, text)
            hex_text = mappings.get(f"{cid:04X}")
            if text:
                assert hex_text == text.encode("utf-16-be").hex().upper(), (path, mode, cid, hex_text)
            else:
                assert hex_text is None, (path, mode, cid, hex_text)
            assert gid == cid_to_gid.setdefault(cid, gid), (cid, gid)
        assert len(cid_to_gid) == len(pair_to_cid)
        if path.suffix == ".otf":
            assert descendant["/Subtype"] == "/CIDFontType0"
            verify_cff(path, pdf, mode, cid_to_gid=cid_to_gid)
        else:
            verify_truetype(path, pdf, objects, descendant, mode, cid_to_gid)
        sizes.append(pdf.stat().st_size)
        print(f"{path.name} glyphrun {mode}: {sizes[-1]} B, exact text, positions and outlines, qpdf clean")
    assert sizes[0] < sizes[1], sizes


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("binary", type=Path, help="built PDF Pion benchmark executable")
    parser.add_argument("--font", nargs=2, action="append", default=[], metavar=("FONT", "TEXT"))
    args = parser.parse_args()
    with TemporaryDirectory() as tmp:
        out = Path(tmp)
        for name in ("unicode.ttf", "unicode.otf", "cid.otf"):
            verify(args.binary.resolve(), FIXTURES / name, SAMPLE, out)
            verify_glyph_run(args.binary.resolve(), FIXTURES / name, out)
        for name, sample in args.font:
            verify(args.binary.resolve(), Path(name), sample, out)


if __name__ == "__main__":
    main()
