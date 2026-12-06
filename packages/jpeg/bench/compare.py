#!/usr/bin/env python3
"""Compare every top-level zune JPEG fixture in PDF/raw modes and exercise the official output modes."""

import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile


# zune-jpeg 0.5.15 inserts empty rows while decoding these baseline 4:2:0 and
# 4:4:0 streams. The package tests independently verify the correct RGB layout
# against libjpeg. Freeze the verified Pion bytes in both modes here.
VERTICAL_LAYOUT = {
    ("non_interleaved_420_64x64.jpg", "pdf"): "b99995ebfc99c9d4ac690d21acf2c84656c0527e66ad6cca1241c81d8efdbcbd",
    ("non_interleaved_440_64x64.jpg", "pdf"): "b99995ebfc99c9d4ac690d21acf2c84656c0527e66ad6cca1241c81d8efdbcbd",
    ("non_interleaved_420_64x64.jpg", "raw"): "1d793272cf4da8cc970b1f87c33e671b29eca3b00efc375dd8b419685875c883",
    ("non_interleaved_440_64x64.jpg", "raw"): "1d793272cf4da8cc970b1f87c33e671b29eca3b00efc375dd8b419685875c883",
}


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("fixture_directory", type=Path)
    cli.add_argument("pion", type=Path)
    cli.add_argument("rust", type=Path)
    cli.add_argument("--filter", default="")
    args = cli.parse_args()
    files = sorted(p.name for p in args.fixture_directory.iterdir()
                   if p.is_file() and p.suffix.lower() in (".jpg", ".jpeg"))
    manifest = json.loads(Path(__file__).with_name("zune-test-vectors.json").read_text())
    cases = list(dict.fromkeys(
        [(name, mode) for name in files for mode in ("pdf", "raw")]
        + [(entry["name"], entry.get("colorspace", "rgb")) for entry in manifest]
    ))
    cases = [(name, mode) for name, mode in cases if args.filter in name]
    failing = exact = known = rejected = tested_bytes = 0
    with tempfile.TemporaryDirectory(prefix="jpeg-oracle-") as tmp:
        ref, new = Path(tmp) / "rust", Path(tmp) / "pion"
        for name, color in cases:
            source = args.fixture_directory / name
            ref.unlink(missing_ok=True)
            new.unlink(missing_ok=True)
            expected = subprocess.run([args.rust.resolve(), source, ref, color],
                                      capture_output=True, timeout=30)
            actual = subprocess.run([args.pion.resolve(), source, new, color],
                                    capture_output=True, timeout=30)
            if expected.returncode == 1 and actual.returncode == 1:
                rejected += 1
                continue
            if expected.returncode == 0 and actual.returncode == 0 and ref.is_file() and new.is_file():
                reference, decoded = ref.read_bytes(), new.read_bytes()
                if decoded == reference:
                    exact += 1
                    tested_bytes += len(decoded)
                    continue
                alternate = VERTICAL_LAYOUT.get((name, color))
                if alternate and hashlib.sha256(decoded).hexdigest() == alternate:
                    print(f"{name} [{color}]: matches independently checked vertical layout", flush=True)
                    known += 1
                    continue
                first = next((i for i, (a, b) in enumerate(zip(decoded, reference)) if a != b),
                             min(len(decoded), len(reference)))
                details = f"differs at byte {first}, lengths {len(decoded)}/{len(reference)}"
            else:
                details = (f"Rust {expected.returncode} {expected.stderr.decode(errors='replace').strip()}, "
                           f"Pion {actual.returncode}")
            print(f"{name} [{color}]: {details}", flush=True)
            failing += 1
    print(f"{len(files)} files, {exact} byte-exact, {known} independent layout checks, "
          f"{rejected} matching rejections, {failing} failures / {len(cases)} cases, {tested_bytes} matching bytes")
    return int(failing != 0 or not cases)


if __name__ == "__main__":
    raise SystemExit(main())
