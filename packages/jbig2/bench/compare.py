#!/usr/bin/env python3
"""Compare standalone and embedded Hayro JBIG2 fixtures byte for byte."""

import argparse
import json
from pathlib import Path
import subprocess
import tempfile


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("fixtures", type=Path)
    cli.add_argument("pion", type=Path)
    cli.add_argument("rust", type=Path)
    args = cli.parse_args()
    manifest = json.loads(Path(__file__).with_name("hayro-cases.json").read_text())
    failed = 0
    tested_bytes = 0
    with tempfile.TemporaryDirectory(prefix="jbig2-oracle-") as tmp:
        ref, new = Path(tmp) / "rust", Path(tmp) / "pion"
        for case in manifest:
            name, page, mode = case
            source = args.fixtures / (name + ".jbig2")
            ref.unlink(missing_ok=True)
            new.unlink(missing_ok=True)
            expected = subprocess.run([args.rust.resolve(), source, ref, str(page), mode],
                                      capture_output=True, timeout=20)
            actual = subprocess.run([args.pion.resolve(), source, new, str(page), mode],
                                    capture_output=True, timeout=20)
            if mode == "malformed" and actual.returncode in (0, 3):
                continue
            if expected.returncode == 0 and actual.returncode == 0 and expected.stdout == actual.stdout:
                reference, decoded = ref.read_bytes(), new.read_bytes()
                if reference == decoded:
                    tested_bytes += len(decoded)
                    continue
            print(f"{name} page {page} [{mode}]: Rust {expected.returncode}, Pion {actual.returncode}",
                  flush=True)
            failed += 1
    print(f"{len(manifest) - failed}/{len(manifest)} cases, {tested_bytes} matching bytes")
    return int(failed != 0)


if __name__ == "__main__":
    raise SystemExit(main())
