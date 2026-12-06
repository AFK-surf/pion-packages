#!/usr/bin/env python3
"""Compare the complete zune fixture manifest plus PDF component probes."""

import argparse
import json
from pathlib import Path
import subprocess
import tempfile


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("fixture_directory", type=Path)
    cli.add_argument("pion", type=Path)
    cli.add_argument("rust", type=Path)
    args = cli.parse_args()
    manifest = json.loads(Path(__file__).with_name("zune-test-vectors.json").read_text())
    cases = [(entry["name"], entry.get("colorspace", "rgb")) for entry in manifest]
    cases += [
        ("non_interleaved_422_65x65.jpg", "pdf"),
        ("tiny_non_interleaved_444.jpg", "pdf"),
        ("weird_sampling_2.jpeg", "pdf"),
        ("cymk.jpg", "pdf"),
        ("four_components.jpg", "pdf"),
        ("four_components.jpg", "raw"),
        ("Kiara_limited_progressive_four_components.jpg", "pdf"),
    ]
    failing = 0
    tested_bytes = 0
    with tempfile.TemporaryDirectory(prefix="jpeg-oracle-") as tmp:
        ref, new = Path(tmp) / "rust", Path(tmp) / "pion"
        for name, color in cases:
            source = args.fixture_directory / name
            ref.unlink(missing_ok=True)
            new.unlink(missing_ok=True)
            subprocess.run([args.rust.resolve(), source, ref, color], check=True)
            result = subprocess.run([args.pion.resolve(), source, new, color])
            if result.returncode:
                print(f"{name} [{color}]: Pion exited {result.returncode}", flush=True)
                failing += 1
                continue
            expected, actual = ref.read_bytes(), new.read_bytes()
            if actual != expected:
                first = next((i for i, (a, b) in enumerate(zip(actual, expected)) if a != b),
                             min(len(actual), len(expected)))
                print(f"{name} [{color}]: differs at byte {first}, lengths {len(actual)}/{len(expected)}",
                      flush=True)
                failing += 1
            else:
                tested_bytes += len(actual)
    print(f"{len(cases) - failing}/{len(cases)} vectors, {tested_bytes} matching bytes")
    return int(failing != 0)


if __name__ == "__main__":
    raise SystemExit(main())
