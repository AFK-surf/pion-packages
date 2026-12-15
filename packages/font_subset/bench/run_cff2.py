#!/usr/bin/env python3
"""Time variable-to-variable CFF2 SFNT subsetting against FontTools."""

import argparse
from io import BytesIO
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile

from fontTools import subset
from fontTools.ttLib import TTFont


def fonttools_worker(source, repeat, output, gids):
    raw = source.read_bytes()
    options = subset.Options()
    options.notdef_glyph = True
    options.notdef_outline = True
    options.layout_closure = False
    options.name_IDs = ["*"]
    options.name_languages = ["*"]
    options.name_legacy = True
    options.drop_tables = [*options.drop_tables, "BASE", "GDEF", "GPOS", "GSUB", "MVAR"]
    for _ in range(repeat):
        with TTFont(BytesIO(raw), recalcTimestamp=False) as font:
            job = subset.Subsetter(options=options)
            job.populate(gids=gids)
            job.subset(font)
            if "cmap" in font:
                del font["cmap"]
            sink = BytesIO()
            font.save(sink)
    if output != "-":
        Path(output).write_bytes(sink.getvalue())
    with TTFont(sink) as face:
        ordered = face.getGlyphOrder()
        selected = sorted({0, *gids})
        assert len(ordered) == len(selected) and "CFF2" in face and "fvar" in face
        by_gid = dict(zip(selected, ordered))
        for gid in gids:
            advance, lsb = face["hmtx"][by_gid[gid]]
            print(gid, advance, lsb)


def benchmark(pion, source, rounds, repeat, reports):
    with TTFont(source) as font:
        cmap = font.getBestCmap()
        codes = [*range(32, 127), 0xE5, 0xE9, 0x3AC, 0x3042, 0x4E00, 0x5B57, 0x6F22]
        gids = [str(gid) for gid in sorted({font.getGlyphID(cmap[cp]) for cp in codes if cp in cmap})]
    scripts = Path(__file__).resolve().parents[3] / "scripts"
    commands = {
        "Pion": [pion.resolve(), "bench", source.resolve()],
        "FontTools": [sys.executable, "-B", Path(__file__).resolve(), "--worker", source.resolve()],
    }
    reports.mkdir(parents=True, exist_ok=True)
    print(f"{source.name}: {source.stat().st_size} bytes; {len(gids)} requested GIDs; {repeat} subsets per round", flush=True)
    with tempfile.TemporaryDirectory(prefix="cff2-timing-") as temp:
        for name, base in commands.items():
            output = Path(temp) / f"{name}.otf"
            subprocess.run([*base, "1", output, *gids], check=True, stdout=subprocess.DEVNULL)
            size = output.stat().st_size
            print(f"{name}: {size} bytes ({100 * size / source.stat().st_size:.2f}% retained)", flush=True)
    subprocess.run([
        sys.executable, scripts / "bench_compare.py", "--title", f"{source.name} CFF2",
        "--warmup", "1", "--rounds", str(rounds), "--bytes", str(source.stat().st_size * repeat),
        "--md-out", reports / "cff2.md", "--json-out", reports / "cff2.json",
        *[arg for name, command in commands.items()
          for arg in ("--impl", f"{name}={shlex.join(map(str, [*command, repeat, '-', *gids]))}")],
    ], check=True)


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "--worker":
        _, _, source, repeat, output, *gids = sys.argv
        fonttools_worker(Path(source), int(repeat), output, list(map(int, gids)))
        return
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pion_bench", type=Path)
    parser.add_argument("font", type=Path)
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--rounds", type=int, default=5)
    parser.add_argument("--repeat", type=int, default=3)
    args = parser.parse_args()
    benchmark(args.pion_bench, args.font, args.rounds, args.repeat, args.out)


if __name__ == "__main__":
    main()
