#!/usr/bin/env python3
"""Run the Rust comparison with release builds of texmath on Native and Wasm32."""

import argparse
import json
import os
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pionc", default=os.environ.get("PIONC", "pionc"))
    parser.add_argument("--wasm-runtime", type=Path, help="Pion Node.js runtime for Wasm32")
    parser.add_argument("--base", type=Path, help="Optional pion-packages baseline checkout")
    parser.add_argument("--json-out", type=Path)
    parser.add_argument(
        "--full-corpus",
        action="store_true",
        help="Measure Native throughput on all 500 rows with per-renderer raw SHA-256 verification.",
    )
    args = parser.parse_args()
    if not args.full_corpus and args.wasm_runtime is None:
        parser.error("--wasm-runtime is required for the Native/Wasm32 comparison")

    bench = Path(__file__).resolve().parent
    repo = bench.parents[2]
    corpus = bench / ("corpus.txt" if args.full_corpus else "rust_corpus.txt")
    iters = 20 if args.full_corpus else 1000
    formulas = len(corpus.read_text(encoding="utf-8").splitlines())
    with tempfile.TemporaryDirectory(prefix="texmath-rust-bench-") as directory:
        out = Path(directory)
        cargo = [
            "cargo", "build", "--release", "--locked",
            "--manifest-path", bench / "rust_bench/Cargo.toml",
            "--target-dir", out / "rust",
        ]
        subprocess.run(cargo, check=True)
        implementations = [
            ("rust-math-core", [out / "rust/release/texmath-rust-bench"]),
        ]
        if not args.full_corpus:
            subprocess.run([*cargo, "--target", "wasm32-wasip1"], check=True)
            rust_wasm = [
                "node", bench / "rust_wasm_bench.mjs",
                out / "rust/wasm32-wasip1/release/texmath-rust-bench.wasm",
            ]
            rust_native = implementations[0][1]
            if subprocess.check_output([*rust_native, corpus, "1"]) != subprocess.check_output(
                [*rust_wasm, corpus, "1"]
            ):
                sys.exit("Rust Native and Wasm32 produced different raw stdout")
            implementations.append(("rust-math-core-wasm32", rust_wasm))

        builds = [("pion", bench / "pion_bench")]
        if args.base:
            builds.insert(0, ("pion-base", args.base.resolve() / "packages/texmath/bench/pion_bench"))
        for name, package in builds:
            native = out / f"{name}-native"
            wasm = out / f"{name}.wasm"
            subprocess.run([args.pionc, "build", "--release", package, "-o", native], check=True)
            implementations.append((f"{name}-native", [native]))
            if not args.full_corpus:
                subprocess.run([
                    args.pionc, "build", "--release", "--target", "wasm32", package, "-o", wasm,
                ], check=True)
                implementations.append((f"{name}-wasm32", ["node", args.wasm_runtime.resolve(), wasm]))

        command = [
            sys.executable, str(repo / "scripts/bench_compare.py"),
            "--warmup", "1", "--rounds", "5", "--ops", str(formulas * iters),
        ]
        variants = []
        for name, argv in implementations:
            render = shlex.join([*map(str, argv), str(corpus), str(iters)])
            variants.extend(["--impl", f"{name}=exec {render}"])
        if args.full_corpus:
            reports = []
            for spec in variants[1::2]:
                name = spec.split("=", 1)[0]
                report = out / f"{name}.json"
                subprocess.run([
                    *command, "--title", f"Full-corpus throughput: {name}",
                    "--impl", spec, "--json-out", report,
                ], check=True)
                reports.append(json.loads(report.read_text(encoding="utf-8")))
            if args.json_out:
                args.json_out.parent.mkdir(parents=True, exist_ok=True)
                args.json_out.write_text(json.dumps(reports, indent=2) + "\n", encoding="utf-8")
        else:
            command.extend([
                "--title", f"LaTeX → MathML: {formulas} common formulas × {iters} passes",
                "--stdout-normalizer", shlex.join([sys.executable, str(bench / "normalize_mathml.py")]),
                *variants,
            ])
            if args.json_out:
                command.extend(["--json-out", str(args.json_out)])
            subprocess.run(command, check=True)


if __name__ == "__main__":
    main()
