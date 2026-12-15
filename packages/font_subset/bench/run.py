#!/usr/bin/env python3
"""Compare Pion and Rust subsetter on identical font bytes and requested GIDs."""

import argparse
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile

from fontTools.ttLib import TTFont


def cmd(parts):
    return shlex.join(map(str, parts))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pion", required=True, type=Path, help="compiled pion_bench")
    parser.add_argument("--rust", required=True, type=Path, help="compiled font-subset-rust-bench")
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("fonts", nargs="+", type=Path)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    runner = Path(__file__).resolve().parents[3] / "scripts" / "bench_compare.py"
    with tempfile.TemporaryDirectory(prefix="font-subset-bench-") as scratch:
        for source in args.fonts:
            face = TTFont(source)
            cmap = face.getBestCmap()
            cps = [*range(32, 127), 0xE5, 0xE9, 0x3AC, 0x3042, 0x4E00, 0x5B57, 0x6F22, 0x20000, 0x20B9F]
            gids = sorted({face.getGlyphID(cmap[cp]) for cp in cps if cp in cmap})
            iters = 25 if source.stat().st_size < 1024 * 1024 else 5
            print(f"{source.name}: {source.stat().st_size} bytes, {len(gids)} requested GIDs, {iters} subsets per round", flush=True)
            commands = []
            for name, executable in (("pion", args.pion), ("rust", args.rust)):
                output = Path(scratch) / f"{name}.otf"
                base = [executable.resolve(), "bench", source.resolve()]
                one = subprocess.run([*base, "1", output, *map(str, gids)], check=True, capture_output=True)
                size = output.stat().st_size
                print(f"{name} {size} bytes ({100 * size / source.stat().st_size:.2f}% retained)", flush=True)
                commands.append((name, cmd([*base, iters, "-", *gids])))
                (args.out / f"{source.stem}.{name}.stdout").write_bytes(one.stdout)
            subprocess.run(
                [sys.executable, runner, "--title", source.name, "--warmup", "1", "--rounds", "5",
                 "--bytes", str(source.stat().st_size * iters), "--md-out", args.out / f"{source.stem}.md",
                 "--json-out", args.out / f"{source.stem}.json",
                 *[item for name, command in commands for item in ("--impl", f"{name}={command}")]],
                check=True,
            )


if __name__ == "__main__":
    main()
