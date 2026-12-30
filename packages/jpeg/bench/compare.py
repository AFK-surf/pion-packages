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
    manifests = Path(__file__).parent
    files = (manifests / "zune-directory-fixtures.txt").read_text().splitlines()
    manifest = json.loads((manifests / "zune-test-vectors.json").read_text())
    cases = list(dict.fromkeys(
        [(name, mode) for name in files for mode in ("pdf", "raw")]
        + [(entry["name"], entry.get("colorspace", "rgb")) for entry in manifest]
    ))
    if len(files) != 30 or len(set(files)) != 30 or len(cases) != 87 or not VERTICAL_LAYOUT.keys() <= set(cases):
        print("pinned corpus must contain 30 distinct files and 87 expected cases")
        return 1
    cases = [(name, mode) for name, mode in cases if args.filter in name]
    if not cases:
        print("no pinned fixture matches the filter")
        return 1
    selected = {name for name, _ in cases}
    missing = sorted(name for name in selected if not (args.fixture_directory / name).is_file())
    if missing:
        print("missing pinned fixtures: " + ", ".join(missing))
        return 1
    if not args.filter:
        unexpected = sorted(p.name for p in args.fixture_directory.iterdir()
                            if p.is_file() and p.suffix.lower() in (".jpg", ".jpeg")
                            and p.name not in selected)
        if unexpected:
            print("unexpected JPEG fixtures: " + ", ".join(unexpected))
            return 1
    failing = exact = known = tested_bytes = 0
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
            reference = ref.read_bytes() if expected.returncode == 0 and ref.is_file() else b""
            decoded = new.read_bytes() if actual.returncode == 0 and new.is_file() else b""
            alternate = VERTICAL_LAYOUT.get((name, color))
            if not reference or not decoded:
                details = (f"expected both decoders to produce samples; Rust {expected.returncode} "
                           f"({len(reference)} bytes), Pion {actual.returncode} ({len(decoded)} bytes)")
            elif alternate is not None:
                digest = hashlib.sha256(decoded).hexdigest()
                if digest == alternate:
                    print(f"{name} [{color}]: matches independently checked vertical layout", flush=True)
                    known += 1
                    continue
                details = f"independent layout SHA-256 mismatch: {digest}"
            elif decoded == reference:
                exact += 1
                tested_bytes += len(decoded)
                continue
            else:
                first = next((i for i, (a, b) in enumerate(zip(decoded, reference)) if a != b),
                             min(len(decoded), len(reference)))
                details = f"differs at byte {first}, lengths {len(decoded)}/{len(reference)}"
            print(f"{name} [{color}]: {details}", flush=True)
            failing += 1
    print(f"{len(selected)} files, {exact} byte-exact, {known} independent layout checks, "
          f"{failing} failures / {len(cases)} cases, {tested_bytes} matching bytes")
    return int(failing != 0)


if __name__ == "__main__":
    raise SystemExit(main())
