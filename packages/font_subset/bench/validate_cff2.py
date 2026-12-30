#!/usr/bin/env python3
"""Compare CFF2 subsets against the source at multiple FontTools instances."""

import argparse
from pathlib import Path
from struct import unpack_from
import subprocess
import tempfile

from fontTools import __version__ as fonttools_version
from fontTools.cffLib import FDSelect, SubrsIndex
from fontTools.fontBuilder import FontBuilder
from fontTools.misc.psCharStrings import T2CharString
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.recordingPen import RecordingPen
from fontTools.ttLib import TTFont, newTable
from fontTools.ttLib.tables import otTables as ot
from fontTools.varLib import builder as var
from fontTools.varLib.instancer import instantiateVariableFont

from validate import check_sfnt


def synthetic_cff2(path, explicit):
    order = [".notdef", "A", "B", "C", "D", "E"]
    axes = ["wght", "wdth"]
    builder = FontBuilder(2048 if explicit else 1000, isTTF=False)
    builder.setupGlyphOrder(order)
    builder.setupCharacterMap({ord(name): name for name in order[1:]})
    builder.setupHorizontalMetrics({name: (500 + 31 * i, i * 3) for i, name in enumerate(order)})
    builder.setupHorizontalHeader(ascent=800, descent=-200)
    builder.setupNameTable({"familyName": "CFF2 Fixture", "styleName": "Regular"})
    builder.setupOS2()
    builder.setupPost()
    builder.setupFvar([("wght", 200, 400, 900, "Weight"), ("wdth", 75, 100, 125, "Width")], [])
    builder.setupStat([{"tag": tag, "name": name} for tag, name in zip(axes, ["Weight", "Width"])])
    avar = newTable("avar")
    avar.segments = {tag: {-1.0: -1.0, 0.0: 0.0, 0.5: 0.75, 1.0: 1.0} for tag in axes}
    builder.font["avar"] = avar
    regions = [{"wght": (0, 1, 1)}, {"wdth": (-1, -1, 0)}]
    regions_data = var.buildVarRegionList(regions, axes)
    fd_indices = [0, 0, 1, 1, 2, 2]
    chars = {}
    for gid, name in enumerate(order):
        program = []
        if gid:
            if gid == 1:
                program += [1, "vsindex"]
            two_regions = gid == 1 or fd_indices[gid] == 2
            program += [20 + gid, 30]
            program += [8, -2, 6, -6] if two_regions else [8, 6]
            program += [2, "blend", -107, "callgsubr", 20, 40, 50, -15, 20, -70, "rrcurveto"]
        chars[name] = T2CharString(program=program)
    builder.setupCFF2(chars, fdArrayList=[{}, {}, {"vsindex": 1, "StdHW": [40, 2, -2]}], regions=regions)
    cff = builder.font["CFF2"].cff
    top = cff.topDictIndex[0]
    top.VarStore.otVarStore.VarData = [
        var.buildVarData([0], None, optimize=False),
        var.buildVarData([0, 1], None, optimize=False),
    ]
    top.VarStore.otVarStore.VarDataCount = 2
    top.FDSelect = FDSelect(format=4 if explicit else 0)
    top.FDSelect.gidArray = fd_indices
    top.CharStrings.fdSelect = top.FDSelect
    for program in (["rmoveto", -107, "callsubr"], [40, 50, "rlineto"]):
        cff.GlobalSubrs.append(T2CharString(program=program))
    for i, fd in enumerate(top.FDArray):
        fd.Private.Subrs = SubrsIndex()
        for program in ([11 + i, -5, "rlineto"], [60, 30, "rlineto"]):
            fd.Private.Subrs.append(T2CharString(program=program))
    for gid, name in enumerate(order):
        fd = fd_indices[gid]
        chars[name].private = top.FDArray[fd].Private
        chars[name].fdSelectIndex = fd

    hvar = newTable("HVAR")
    hvar.table = ot.HVAR()
    hvar.table.Version = 0x00010000
    items = [[10 + i * 7, -3 * i] for i in range(len(order))]
    stores = [var.buildVarData([0, 1], items, optimize=False)]
    if explicit:
        stores.append(var.buildVarData([0, 1], items[::-1], optimize=False))
    hvar.table.VarStore = var.buildVarStore(regions_data, stores)
    hvar.table.AdvWidthMap = var.buildVarIdxMap([5, 0x10004, 0, 3, 2, 0x10001], order) if explicit else None
    hvar.table.LsbMap = var.buildVarIdxMap([4, 2, 5, 0, 1, 1], order) if explicit else None
    hvar.table.RsbMap = var.buildVarIdxMap([0, 0x10002, 3, 1, 4, 4], order) if explicit else None
    builder.font["HVAR"] = hvar
    builder.save(path)


def outlines(glyphs, name):
    recording = RecordingPen()
    glyphs[name].draw(recording)
    bounds = BoundsPen(glyphs)
    recording.replay(bounds)
    return recording.value, bounds.bounds


def variation_store_bytes(font):
    at = font["CFF2"].cff.topDictIndex[0].rawDict["VarStore"]
    data = font.reader["CFF2"]
    length = unpack_from(">H", data, at)[0]
    return data[at : at + 2 + length]


def check_retained(source, result):
    before = source["CFF2"].cff.topDictIndex[0]
    after = result["CFF2"].cff.topDictIndex[0]
    assert len(before.FDArray) == 3 and len(after.FDArray) == 2
    assert len(after.GlobalSubrs) == 2 and not after.GlobalSubrs[1].bytecode
    assert after.GlobalSubrs[0].bytecode == before.GlobalSubrs[0].bytecode
    for old_fd, new_fd in zip([before.FDArray[0], before.FDArray[2]], after.FDArray):
        a, b = old_fd.Private.Subrs, new_fd.Private.Subrs
        assert len(a) == len(b) == 2 and not b[1].bytecode and a[0].bytecode == b[0].bytecode


def make_subsets(pion, source, scratch, codes, check_programs):
    with TTFont(source, checkChecksums=2) as original:
        cmap = original.getBestCmap()
        gids = sorted({original.getGlyphID(cmap[cp]) for cp in codes})
        original_names = original.getGlyphOrder()
        outputs = []
        for preserve in (False, True):
            dest = scratch / ("preserve.otf" if preserve else "compact.otf")
            mode, values = ("preserve", gids) if preserve else ("codepoints", codes)
            result = subprocess.run([pion, mode, source, "1", dest, *map(str, values)], capture_output=True, text=True)
            if result.returncode != 0:
                raise RuntimeError((source.name, mode, result.stdout, result.stderr))
            mapping = dict(tuple(map(int, line.split())) for line in result.stdout.splitlines())
            assert list(mapping) == [0, *gids]
            assert list(mapping.values()) == ([0, *gids] if preserve else list(range(len(mapping))))
            check_sfnt(dest)
            with TTFont(dest, checkChecksums=2) as subset:
                assert len(subset.getGlyphOrder()) == (len(original_names) if preserve else len(mapping))
                for cp in codes:
                    assert subset.getGlyphID(subset.getBestCmap()[cp]) == mapping[original.getGlyphID(cmap[cp])]
                for tag in ("fvar", "avar", "STAT"):
                    if tag in original:
                        assert subset.reader[tag] == original.reader[tag]
                assert variation_store_bytes(subset) == variation_store_bytes(original)
                if check_programs:
                    check_retained(original, subset)
                if "HVAR" in original:
                    for field in ("AdvWidthMap", "LsbMap", "RsbMap"):
                        a = getattr(original["HVAR"].table, field)
                        b = getattr(subset["HVAR"].table, field)
                        if a is None and field != "AdvWidthMap":
                            assert b is None
                        else:
                            for old, new in mapping.items():
                                expected = old if a is None else a.mapping[original_names[old]]
                                assert b.mapping[subset.getGlyphName(new)] == expected
            outputs.append((dest, mapping))
        return outputs


def axis_locations(font):
    axes = font["fvar"].axes
    yield {a.axisTag: a.defaultValue for a in axes}
    yield {a.axisTag: a.minValue for a in axes}
    yield {a.axisTag: a.maxValue for a in axes}
    yield {a.axisTag: (a.maxValue if i % 2 else a.minValue) for i, a in enumerate(axes)}
    yield {a.axisTag: (a.defaultValue + a.maxValue) / 2 for a in axes}


def validate_font(pion, source, scratch, synthetic):
    with TTFont(source, checkChecksums=2) as original:
        cmap = original.getBestCmap()
        if synthetic:
            codes = [ord("A"), ord("E")]
        else:
            # Keep one representative codepoint per GID so the map is unambiguous.
            unique_codes = sorted({name: cp for cp, name in cmap.items()}.values())
            codes = sorted(set(unique_codes[::7]) | {cp for cp in range(32, 127) if cp in cmap})
        locations = list(axis_locations(original))
    outputs = make_subsets(pion, source, scratch, codes, synthetic)
    total = 0
    for location in locations:
        with TTFont(source, checkChecksums=2) as original:
            before = instantiateVariableFont(original, location, inplace=True)
            before_glyphs = before.getGlyphSet()
            for dest, mapping in outputs:
                with TTFont(dest, checkChecksums=2) as subset:
                    after = instantiateVariableFont(subset, location, inplace=True)
                    after_glyphs = after.getGlyphSet()
                    for old, new in mapping.items():
                        a, b = before.getGlyphName(old), after.getGlyphName(new)
                        assert before["hmtx"][a] == after["hmtx"][b], (source.name, dest.name, location, old, "hmtx")
                        assert outlines(before_glyphs, a) == outlines(after_glyphs, b), (
                            source.name, dest.name, location, old, "outline or bbox"
                        )
                    if dest.name == "preserve.otf":
                        for gid, name in enumerate(after.getGlyphOrder()):
                            if gid not in mapping:
                                assert after["hmtx"][name] == (0, 0)
                                assert outlines(after_glyphs, name) == ([], None)
                    total += len(mapping)
        print(f"{source.name} {location}: {len(outputs[0][1])} glyphs exact in each GID mode", flush=True)
    return total


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pion_bench", type=Path)
    parser.add_argument("fonts", type=Path, nargs="+", help="real CFF2 variable fonts to validate")
    args = parser.parse_args()
    print(f"FontTools {fonttools_version}", flush=True)
    with tempfile.TemporaryDirectory(prefix="font-subset-cff2-") as temp:
        scratch = Path(temp)
        total = 0
        for explicit in (False, True):
            source = scratch / ("synthetic-explicit.otf" if explicit else "synthetic-implicit.otf")
            synthetic_cff2(source, explicit)
            total += validate_font(args.pion_bench.resolve(), source, scratch, True)
        for source in args.fonts:
            total += validate_font(args.pion_bench.resolve(), source, scratch, False)
        print(f"{total} exact outline, bbox and hmtx comparisons", flush=True)


if __name__ == "__main__":
    main()
