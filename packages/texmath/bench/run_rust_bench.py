#!/usr/bin/env python3
"""Run the Rust comparison with release builds of texmath on Native and Wasm32."""

import argparse
import os
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pionc", default=os.environ.get("PIONC", "pionc"))
    parser.add_argument("--wasm-runtime", type=Path, required=True)
    parser.add_argument("--base", type=Path, help="Optional pion-packages baseline checkout")
    parser.add_argument("--json-out", type=Path)
    args = parser.parse_args()

    bench = Path(__file__).resolve().parent
    repo = bench.parents[2]
    corpus = bench / "rust_corpus.txt"
    iters = 1000
    formulas = len(corpus.read_text(encoding="utf-8").splitlines())
    with tempfile.TemporaryDirectory(prefix="texmath-rust-bench-") as directory:
        out = Path(directory)
        subprocess.run([
            "cargo", "build", "--release", "--locked",
            "--manifest-path", bench / "rust_bench/Cargo.toml",
            "--target-dir", out / "rust",
        ], check=True)
        implementations = [
            ("rust-math-core", [out / "rust/release/texmath-rust-bench"]),
        ]
        builds = [("pion", bench / "pion_bench")]
        if args.base:
            builds.insert(0, ("pion-base", args.base.resolve() / "packages/texmath/bench/pion_bench"))
        for name, package in builds:
            native = out / f"{name}-native"
            wasm = out / f"{name}.wasm"
            subprocess.run([args.pionc, "build", "--release", package, "-o", native], check=True)
            subprocess.run([
                args.pionc, "build", "--release", "--target", "wasm32", package, "-o", wasm,
            ], check=True)
            implementations.extend([
                (f"{name}-native", [native]),
                (f"{name}-wasm32", ["node", args.wasm_runtime.resolve(), wasm]),
            ])

        command = [
            sys.executable, str(repo / "scripts/bench_compare.py"),
            "--title", f"LaTeX → MathML: {formulas} common formulas × {iters} passes",
            "--warmup", "1", "--rounds", "5", "--ops", str(formulas * iters),
            "--stdout-normalizer", shlex.join([sys.executable, str(bench / "normalize_mathml.py")]),
        ]
        for name, argv in implementations:
            render = shlex.join([*map(str, argv), str(corpus), str(iters)])
            command.extend(["--impl", f"{name}=exec {render}"])
        if args.json_out:
            command.extend(["--json-out", str(args.json_out)])
        subprocess.run(command, check=True)


if __name__ == "__main__":
    main()
