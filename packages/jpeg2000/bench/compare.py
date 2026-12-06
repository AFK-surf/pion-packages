#!/usr/bin/env python3
"""Compare each upstream JP2 or codestream fixture to the pinned Rust decoder."""

import argparse
from collections import Counter
from pathlib import Path
import shlex
import subprocess
import tempfile


# Non-default DecodeSettings cases in upstream tests/wavelet.rs, palette.rs and errors.rs.
OPTION_CASES = (
    ("codestream_gray.j2k", "pdf", (64, 48)),
    ("codestream_gray.j2k", "pdf", (32, 24)),
    ("codestream_gray.j2k", "pdf", (16, 12)),
    ("codestream_gray.j2k", "pdf", (8, 6)),
    ("codestream_gray.j2k", "pdf", (4, 3)),
    ("codestream_subsampling_with_offset.j2k", "pdf", (12, 16)),
    ("codestream_offset_large.j2k", "pdf", (32, 24)),
    ("wavelet_reduced_precinct_limited.j2k", "pdf", (4, 6)),
    ("codestream_gray.j2k", "pdf", (1000, 1000)),
    ("palette_small.jp2", "pdf", (1, 1)),
    ("codestream_levels_per_component.j2k", "pdf", (64, 48)),
    ("codestream_tile_cod_fewer_levels.j2k", "pdf", (32, 24)),
    ("palette_basic.jp2", "raw", ()),
    ("jp2_gray_alpha.jp2", "raw", ()),
    ("jp2_alpha_whole_image.jp2", "raw", ()),
    ("integration_cmyk.jp2", "raw", ()),
)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("fixtures", type=Path)
    cli.add_argument("pion", help="decoder command, optionally node plus the Pion runtime and module")
    cli.add_argument("rust", help="oracle command, optionally node plus the WASI launcher and module")
    cli.add_argument("--filter", default="")
    args = cli.parse_args()
    fixtures = sorted(p for p in args.fixtures.iterdir()
                      if p.suffix in (".j2k", ".jp2") and args.filter in p.name)
    if not args.filter:
        expected_names = set(Path(__file__).with_name("upstream-streams.txt").read_text().splitlines())
        actual_names = {path.name for path in fixtures}
        if actual_names != expected_names:
            cli.error(f"upstream fixture set changed: missing {sorted(expected_names - actual_names)}, extra {sorted(actual_names - expected_names)}")
    pion = shlex.split(args.pion)
    if len(pion) == 1:
        pion[0] = str(Path(pion[0]).resolve())
    cases = [(p, "pdf", ()) for p in fixtures]
    cases.extend((args.fixtures / name, mode, size)
                 for name, mode, size in OPTION_CASES if args.filter in name)
    passed = failed = tested_bytes = 0
    errors = Counter()
    with tempfile.TemporaryDirectory(prefix="jpx-oracle-") as tmp:
        ref, new = Path(tmp) / "rust", Path(tmp) / "pion"
        for source, mode, size in cases:
            settings = [mode, *map(str, size)]
            case = f"{source.name} {settings}"
            ref.unlink(missing_ok=True)
            new.unlink(missing_ok=True)
            expected = subprocess.run([*shlex.split(args.rust), source.resolve(), ref, *settings],
                                      capture_output=True, timeout=30)
            actual = subprocess.run([*pion, source.resolve(), new, *settings],
                                    capture_output=True, timeout=30)
            if expected.returncode == 3 and actual.returncode == 3:
                passed += 1
                continue
            if expected.returncode == 0 and actual.returncode == 0 and expected.stdout == actual.stdout:
                reference, decoded = ref.read_bytes(), new.read_bytes()
                if reference == decoded:
                    tested_bytes += len(decoded)
                    passed += 1
                    continue
                first = next((i for i, (a, b) in enumerate(zip(decoded, reference)) if a != b),
                             min(len(decoded), len(reference)))
                details = f"first difference at {first}, lengths {len(decoded)}/{len(reference)}"
                errors["pixels"] += 1
            else:
                details = (f"Rust {expected.returncode} {expected.stdout.strip()!r}, "
                           f"Pion {actual.returncode} {actual.stdout.strip()!r}")
                errors["status, geometry or alpha"] += 1
            print(f"{case}: {details}", flush=True)
            failed += 1
    print(f"{passed}/{passed + failed} cases, {tested_bytes} matching bytes, failures {dict(errors)}")
    return int(failed != 0 or not fixtures)


if __name__ == "__main__":
    raise SystemExit(main())
