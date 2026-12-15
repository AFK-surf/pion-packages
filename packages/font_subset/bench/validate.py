#!/usr/bin/env python3
"""Compare exact outlines, bboxes, metrics, cmap and SFNT checksums with FontTools."""

import argparse
from pathlib import Path
import struct
import subprocess
import tempfile
from unittest.mock import patch

from fontTools import cffLib

from fontTools.cffLib import FDArrayIndex, FDSelect, FontDict, PrivateDict, SubrsIndex
from fontTools.fontBuilder import FontBuilder
from fontTools.misc.psCharStrings import T2CharString
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.ttLib import TTFont


def synthetic_cff(path, cid, encoding=None, seac=False):
    order = [".notdef", "A", "B", "C", "D"] if not cid else [
        ".notdef", "cid00034", "cid00035", "cid00036", "cid00037"
    ]
    names = {65 + i: name for i, name in enumerate(order[1:])}
    names[0x20000] = order[-1]
    builder = FontBuilder(1000, isTTF=False)
    builder.setupGlyphOrder(order)
    builder.setupCharacterMap(names)
    builder.setupHorizontalMetrics({name: (500 + 50 * i, 0) for i, name in enumerate(order)})
    builder.setupHorizontalHeader(ascent=800, descent=-200)
    builder.setupNameTable({"familyName": "Outline Fixture", "styleName": "Regular"})
    builder.setupOS2()
    builder.setupPost()
    programs = [
        ["endchar"],
        [50, 20, "rmoveto", 0, 150, 120, 20, 0, -150, "rrcurveto", "endchar"],
        [100, 40, "rmoveto", 15, 80, 60, 70, 50, -90, "rrcurveto", "endchar"],
        ["endchar"],
        [-107, "callgsubr", 35, 20, "rlineto", "endchar"],
    ]
    if seac:
        programs[-1] = [10, 20, 65, 66, "endchar"]
    chars = {name: T2CharString(program=program) for name, program in zip(order, programs)}
    builder.setupCFF("OutlineFixture", {"FullName": "Outline Fixture"}, chars, {})
    cff = builder.font["CFF "].cff
    top = cff.topDictIndex[0]
    for program in ([-107, "callsubr", "return"], [0, 0, "rmoveto", "return"]):
        cff.GlobalSubrs.append(T2CharString(program=program))
    if cid:
        top.ROS = ("Adobe", "Identity", 0)
        top.CIDCount = 38
        top.FDArray = FDArrayIndex()
        top.FDArray.GlobalSubrs = cff.GlobalSubrs
        top.FDSelect = FDSelect(format=3)
        top.FDSelect.gidArray = [0, 0, 0, 0, 1]
        for i in range(2):
            fd = FontDict(GlobalSubrs=cff.GlobalSubrs)
            private = PrivateDict()
            private.defaultWidthX = 500 + 200 * i
            private.Subrs = SubrsIndex()
            private.Subrs.append(T2CharString(program=[10 + i, 20, "rmoveto", "return"]))
            fd.Private = private
            top.FDArray.append(fd)
        del top.Private
        top.CharStrings.fdArray = top.FDArray
        top.CharStrings.fdSelect = top.FDSelect
        for i, name in enumerate(order):
            chars[name].private = top.FDArray[top.FDSelect.gidArray[i]].Private
            chars[name].fdSelectIndex = top.FDSelect.gidArray[i]
    else:
        top.Private.defaultWidthX = 500
        top.Private.Subrs = SubrsIndex()
        top.Private.Subrs.append(T2CharString(program=[10, 20, "rmoveto", "return"]))
    if encoding is None:
        builder.save(path)
    else:
        # FontTools' writer only emits base encodings. Supply authored bytes so
        # its independent reader can validate supplements and repeated gaps.
        top.Encoding = [".notdef"] * 256

        def raw_encoding(compiler, strings, codes, parent):
            compiler.data = encoding
            compiler.parent = parent

        with patch.object(cffLib.EncodingCompiler, "__init__", raw_encoding):
            builder.save(path)


def sfnt_checksum(data):
    padded = data + b"\0" * (-len(data) % 4)
    return sum(value for (value,) in struct.iter_unpack(">I", padded)) & 0xFFFFFFFF


def check_sfnt(path):
    inner = path.read_bytes()
    assert len(inner) % 4 == 0 and sfnt_checksum(inner) == 0xB1B0AFBA
    count, search_range, entry_selector, range_shift = struct.unpack_from(">4H", inner, 4)
    assert search_range == 16 * (1 << entry_selector)
    assert search_range <= count * 16 < search_range * 2
    assert range_shift == count * 16 - search_range
    previous = b""
    for i in range(count):
        tag, checksum, offset, length = struct.unpack_from(">4s3I", inner, 12 + 16 * i)
        assert tag > previous
        previous = tag
        assert offset % 4 == 0 and offset + length <= len(inner)
        assert inner[offset + length : offset + length + (-length % 4)] == b"\0" * (-length % 4)
        table = inner[offset : offset + length]
        if tag == b"head":
            table = table[:8] + b"\0" * 4 + table[12:]
        assert sfnt_checksum(table) == checksum, tag


def outline(glyphs, name):
    recording = DecomposingRecordingPen(glyphs)
    glyphs[name].draw(recording)
    bounds = BoundsPen(glyphs)
    recording.replay(bounds)
    return recording.value, bounds.bounds


def diff(implementation, source, output, codepoints, preserve):
    original = TTFont(source, checkChecksums=2)
    codes = original.getBestCmap()
    gids = sorted({original.getGlyphID(codes[cp]) for cp in codepoints if cp in codes})
    mode = "preserve" if preserve else "codepoints"
    args = gids if preserve else codepoints
    command = [str(implementation), mode, str(source), "1", str(output), *map(str, args)]
    result = subprocess.run(command, text=True, capture_output=True)
    assert result.returncode == 0, (source, mode, result.stdout, result.stderr)
    old_to_new = dict(tuple(map(int, line.split())) for line in result.stdout.splitlines())
    subset = TTFont(output, checkChecksums=2)
    check_sfnt(output)
    assert {0, *gids} <= old_to_new.keys()
    assert old_to_new[0] == 0
    if preserve:
        assert all(old == new for old, new in old_to_new.items())
        assert len(subset.getGlyphOrder()) == len(original.getGlyphOrder())
    else:
        assert list(old_to_new.values()) == list(range(len(old_to_new)))
        assert len(subset.getGlyphOrder()) == len(old_to_new)
        assert set(subset.getBestCmap()) == {cp for cp in codepoints if cp in codes}
    before_glyphs, after_glyphs = original.getGlyphSet(), subset.getGlyphSet()
    before_metrics, after_metrics = original["hmtx"].metrics, subset["hmtx"].metrics
    for old, new in old_to_new.items():
        a, b = original.getGlyphName(old), subset.getGlyphName(new)
        assert before_metrics[a] == after_metrics[b], (source, old, new, "metrics")
        assert outline(before_glyphs, a) == outline(after_glyphs, b), (source, old, new, "outline")
        if "CFF " in original:
            assert a == b, (source, old, new, "CFF glyph name/CID")
    if "CFF " in original:
        source_encoding = original["CFF "].cff.topDictIndex[0].Encoding
        if isinstance(source_encoding, list):
            retained = {original.getGlyphName(gid) for gid in old_to_new}
            expected = [name if name in retained else ".notdef" for name in source_encoding]
            actual = subset["CFF "].cff.topDictIndex[0].Encoding
            assert actual == expected, (source, mode, "custom Encoding")
            print(f"{source.name} {mode}: all 256 encoding slots match")
    for cp in codepoints:
        if cp in codes:
            gid = original.getGlyphID(codes[cp])
            assert subset.getGlyphID(subset.getBestCmap()[cp]) == old_to_new[gid]
    print(f"{source.name} {mode}: {len(old_to_new)} outlines, bboxes and hmtx exact; "
          f"{source.stat().st_size} -> {output.stat().st_size} bytes")
    return len(old_to_new)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("pion_bench", type=Path)
    ap.add_argument("fonts", nargs="*", type=Path)
    args = ap.parse_args()
    with tempfile.TemporaryDirectory(prefix="font-subset-diff-") as temp:
        root = Path(temp)
        synthetic = [root / "synthetic-name.otf", root / "synthetic-cid.otf"]
        for is_cid, file in enumerate(synthetic):
            synthetic_cff(file, bool(is_cid))
        total = 0
        for font in [*synthetic, *args.fonts]:
            extensions = [0xE9, 0xE5, 0x301, 0x3AC, 0x3042, 0x304B, 0x4E00, 0x5B57, 0x6F22, 0x20000, 0x20B9F]
            cps = sorted({*range(65, 91), 32, *extensions})
            for preserve in (False, True):
                total += diff(args.pion_bench.resolve(), font, root / "subset.otf", cps, preserve)
        # Validate real code zero via format 1 and via a supplement. In format
        # 0, zero bytes advance GID without assigning a character code.
        sparse = bytes([0x80, 4, 0, 0, 7, 9, 2, 0, 0, 36, 200, 0, 37])
        full_after_gap = bytes([0x80, 3, 0, 0, 7, 255]) + b"".join(
            struct.pack(">BH", code, 36) for code in range(256) if code != 7
        )
        zero_anchor = bytes([0x81, 1, 0, 0, 255]) + b"".join(
            struct.pack(">BH", code, 36) for code in range(1, 256)
        )
        for name, payload, cps in (
            ("synthetic-encoding-sparse", sparse, [66, 67]),
            ("synthetic-encoding-full-after-gap", full_after_gap, [66, 67]),
            ("synthetic-encoding-zero-anchor", zero_anchor, [65, 67]),
            ("synthetic-seac", None, [68]),
        ):
            font = root / f"{name}.otf"
            synthetic_cff(font, False, encoding=payload, seac=payload is None)
            for preserve in (False, True):
                total += diff(args.pion_bench.resolve(), font, root / "subset.otf", cps, preserve)
        print(f"{total} per-glyph comparisons passed")


if __name__ == "__main__":
    main()
