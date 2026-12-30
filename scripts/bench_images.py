#!/usr/bin/env python3
"""Run the BMP, ICO, and image_resize comparisons against Rust image 0.25.10."""

import argparse
import os
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parent.parent
PACKAGES = ROOT / "packages"


def run(out, compiler, cargo, rounds):
    with tempfile.TemporaryDirectory(prefix="pion-image-bench-") as tmp:
        temp = Path(tmp)
        rust_project = PACKAGES / "bmp/bench/rust/Cargo.toml"
        subprocess.run(
            [cargo, "build", "--release", "--locked", "--manifest-path", rust_project, "--target-dir", temp],
            check=True,
        )
        rust = temp / "release/image-bench"
        for package in ("bmp", "ico", "image_resize"):
            subprocess.run(
                [compiler, "build", "--release", "-o", temp / package, PACKAGES / package / "bench/pion"],
                check=True,
            )
        bmp = PACKAGES / "bmp/tests"
        ico = PACKAGES / "ico/tests"
        rgb = temp / "rgb.bin"
        rgba = temp / "rgba.bin"
        for mode, source, path in (
            ("prepare-rgb", bmp / "rgb24.bmp", rgb),
            ("prepare-rgba", bmp / "rgba32.bmp", rgba),
        ):
            with path.open("wb") as output:
                subprocess.run([rust, mode, source], stdout=output, check=True)

        cases = [
            ("bmp-decode-rgb", "bmp", "decode", "decode-bmp", bmp / "rgb24.bmp", 2400),
            ("bmp-decode-rle8", "bmp", "decode", "decode-bmp", bmp / "pal8rle.bmp", 2400),
            ("bmp-encode-rgb", "bmp", "rgb", "rgb", rgb, 2400),
            ("bmp-encode-rgba", "bmp", "rgba", "rgba", rgba, 2400),
            ("ico-decode-dib", "ico", "decode", "decode-ico", ico / "bmp-24bpp-mask.ico", 2400),
            ("ico-decode-png", "ico", "decode", "decode-ico", ico / "png-32bpp-alpha.ico", 2400),
            ("resize-nearest", "image_resize", "nearest", "nearest", rgba, 800),
            ("resize-triangle", "image_resize", "triangle", "triangle", rgba, 800),
            ("resize-lanczos3", "image_resize", "lanczos3", "lanczos3", rgba, 800),
            ("resize-catmullrom", "image_resize", "catmullrom", "catmullrom", rgba, 800),
        ]
        failed = []
        for title, package, pion_mode, rust_mode, source, iterations in cases:
            pion_cmd = shlex.join([str(temp / package), pion_mode, str(source)])
            rust_cmd = shlex.join([str(rust), rust_mode, str(source)])
            print(title, flush=True)
            result = subprocess.run([
                sys.executable, ROOT / "scripts/bench_compare.py",
                "--title", title, "--impl", f"rust=exec {rust_cmd}", "--impl", f"pion=exec {pion_cmd}",
                "--warmup", "1", "--rounds", str(rounds), "--baseline", "rust",
                "--bytes", str(source.stat().st_size * iterations),
                "--json-out", out / f"{title}.json", "--md-out", out / f"{title}.md",
            ])
            if result.returncode:
                failed.append(title)
        if failed:
            raise SystemExit(f"Failed comparisons: {', '.join(failed)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pionc", default=os.environ.get("PIONC", "pionc"))
    parser.add_argument("--cargo", default="cargo")
    parser.add_argument("out", type=Path)
    parser.add_argument("--rounds", type=int, default=5)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    run(args.out.resolve(), args.pionc, args.cargo, args.rounds)
