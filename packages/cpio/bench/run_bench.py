#!/usr/bin/env python3
"""Compare native streaming payload output against GNU cpio on repository sources."""

import argparse
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pion_cli", type=Path)
    parser.add_argument("--repo", type=Path, required=True, help="Corpora and bench_compare.py")
    parser.add_argument("--cpio", default="cpio")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    root = args.repo.resolve()
    paths = subprocess.check_output(
        ["git", "-C", str(root), "ls-files", "-z", "packages/tar/src", "packages/zip/src", "packages/flate/src"],
    )
    args.output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="cpio-bench-") as tmp:
        for fmt in ("odc", "newc", "crc"):
            archive = Path(tmp) / f"{fmt}.cpio"
            with archive.open("wb") as output:
                subprocess.run(
                    [args.cpio, "-o", "-0", "-H", fmt, "--quiet", "--reproducible"],
                    cwd=root, input=paths, stdout=output, check=True,
                )
            pion = shlex.join([str(args.pion_cli.resolve()), "read"])
            gnu = shlex.join([args.cpio, "-i", "--quiet", "--to-stdout", "-C", "65536"])
            stdin = f" < {shlex.quote(str(archive))}"
            subprocess.run([
                sys.executable, str(root / "scripts/bench_compare.py"),
                "--impl", "gnu=" + shlex.join(["sh", "-c", "exec " + gnu + stdin]),
                "--impl", "pion=" + shlex.join(["sh", "-c", "exec " + pion + stdin]),
                "--bytes", str(archive.stat().st_size),
                "--warmup", "1", "--rounds", "5",
                "--json-out", str(args.output / f"{fmt}.json"),
            ], check=True)


if __name__ == "__main__":
    main()
