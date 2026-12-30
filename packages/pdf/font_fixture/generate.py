"""Generate tiny synthetic outlines for testing CIDFont embedding (requires FontTools)."""
from pathlib import Path

from fontTools.cffLib import FDArrayIndex, FDSelect, FontDict
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.t2CharStringPen import T2CharStringPen
from fontTools.pens.ttGlyphPen import TTGlyphPen


HERE = Path(__file__).resolve().parent
SAMPLE = "Aéüß中文排版测试😀"
CPS = sorted(set(map(ord, SAMPLE)) | set(range(0x100, 0x100 + 120)))
ORDER = [".notdef"] + [f"g{i}" for i in range(1, len(CPS) + 1)]


def build(filename, *, ttf, cid=False, fs_type=0):
    font = FontBuilder(2048, isTTF=ttf)
    order = [".notdef"] + [f"cid{4000 + i:05}" for i in range(1, len(ORDER))] if cid else ORDER
    font.setupGlyphOrder(order)
    cmap = dict(zip(CPS, order[1:]))
    cmap[0x391] = cmap[ord("A")]  # Alpha and A intentionally share one glyph.
    font.setupCharacterMap(cmap)
    metrics = {name: (1024, 0) for name in order}
    outlines = {}
    for i, name in enumerate(order):
        pen = TTGlyphPen(None) if ttf else T2CharStringPen(1024, None)
        pen.moveTo((0, 0))
        pen.lineTo((512 + i, 0))
        pen.lineTo((256, 1000 + i))
        pen.closePath()
        outlines[name] = pen.glyph() if ttf else pen.getCharString()
    if ttf:
        font.setupGlyf(outlines)
    else:
        font.setupCFF("CIDFixture", {"FullName": "CID Fixture"}, outlines, {})
        if cid:
            cff = font.font["CFF "].cff
            top = cff.topDictIndex[0]
            top.ROS = ("Adobe", "Identity", 0)
            top.CIDCount = 5000
            top.FDArray = FDArrayIndex()
            fd = FontDict(GlobalSubrs=cff.GlobalSubrs)
            fd.Private = top.Private
            top.FDArray.append(fd)
            top.FDSelect = FDSelect(format=0)
            top.FDSelect.gidArray = [0] * len(ORDER)
            top.CharStrings.fdArray = top.FDArray
            top.CharStrings.fdSelect = top.FDSelect
            del top.Private
    font.setupHorizontalMetrics(metrics)
    font.setupHorizontalHeader(ascent=1536, descent=-512)
    font.setupNameTable({"familyName": "CID Fixture", "styleName": "Regular",
                         "psName": "CIDFixture", "uniqueFontIdentifier": "CIDFixture",
                         "fullName": "CID Fixture"})
    font.setupOS2(sTypoAscender=1536, sTypoDescender=-512,
                  usWinAscent=1536, usWinDescent=512, sCapHeight=1024, fsType=fs_type)
    font.setupPost()
    font.font["head"].created = font.font["head"].modified = 2082844800
    font.font.recalcTimestamp = False
    font.save(HERE / filename)


if __name__ == "__main__":
    build("unicode.ttf", ttf=True)
    build("unicode.otf", ttf=False)
    build("cid.otf", ttf=False, cid=True)
    build("restricted.ttf", ttf=True, fs_type=2)
    build("full_only.ttf", ttf=True, fs_type=0x100)
