#!/usr/bin/env python3
"""Benchmark Unicode 16.0.0 Pion and Rust with the same corpora and raw stdout."""

import argparse
import os
import shlex
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CORPORA = {
    "ascii": "The quick brown fox jumps over the lazy dog. File 27: 12345, OK. " * 100,
    "latin": "Crème brûlée, caffè, Cafe\u0301, déjà vu, Łódź, ſtraße, oﬃce, A\u0315\u0323\u0304. " * 100,
    "cjk_hangul": "中文排版，東京のカタカナー、ひらがな。한글과 한글의 정규화, ㌀･Ａ。 " * 100,
    "long_combining": "x" + "\u0315\u0301\u0300\u0323" * 2048 + "y",
}


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("package", choices=("unicode_norm", "unicode_props"))
    ap.add_argument("--out", type=Path, required=True, help="directory for benchmark results")
    ap.add_argument("--iterations", type=int, default=600)
    ap.add_argument("--corpus", choices=CORPORA, help="measure only the named corpus")
    args = ap.parse_args()
    if args.iterations < 1:
        ap.error("--iterations must be positive")
    args.out.mkdir(parents=True, exist_ok=True)
    bench = ROOT / "packages" / args.package / "bench"

    with tempfile.TemporaryDirectory(prefix="unicode-bench-") as temp:
        work = Path(temp)
        pion = work / "pion-bench"
        rust = work / "rust-target" / "release" / f"{args.package}_rust_bench"
        subprocess.run([os.environ.get("PIONC", "pionc"), "build", "--release",
                        "-o", pion, bench / "pion_bench"], check=True, timeout=90)
        subprocess.run(["cargo", "build", "--release", "--locked", "--target-dir", work / "rust-target",
                        "--manifest-path", bench / "rust_bench" / "Cargo.toml"], check=True, timeout=180)

        for name, text in CORPORA.items():
            if args.corpus is not None and name != args.corpus:
                continue
            iterations = args.iterations
            if args.package == "unicode_norm" and name == "ascii":
                iterations *= 20  # keep the Rust fast path above process startup noise
            input_path = work / name
            if args.package == "unicode_norm":
                payload = text.encode("utf-8")
                size = 4 * len(payload)
                ops = 4
            else:
                payload = b"".join(struct.pack("<I", ord(c)) for c in text)
                size = len(payload)
                ops = 3 * len(text)
            input_path.write_bytes(payload)

            def impl(name, exe):
                return name + "=" + shlex.join((str(exe), str(input_path), str(iterations)))

            subprocess.run([
                sys.executable, ROOT / "scripts" / "bench_compare.py",
                "--title", f"{args.package} {name} ({iterations} iterations)",
                "--impl", impl("pion", pion), "--impl", impl("rust", rust), "--baseline", "rust",
                "--warmup", "1", "--rounds", "5", "--bytes", str(size * iterations),
                "--ops", str(ops * iterations),
                "--md-out", args.out / f"{name}.md", "--json-out", args.out / f"{name}.json",
            ], check=True, timeout=180)


if __name__ == "__main__":
    main()
