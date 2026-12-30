#!/usr/bin/env python3
"""Compare Pion CPIO readers and writer with an installed GNU cpio binary."""

import argparse
from pathlib import Path
import stat
import subprocess
import tempfile


def run(argv, *, data, cwd):
    return subprocess.run(
        argv, input=data, cwd=cwd, capture_output=True, check=True,
    ).stdout


def verify(argv, expected, *, data, cwd):
    received = run(argv, data=data, cwd=cwd)
    if received != expected:
        raise ValueError(f"{argv!r} output differs from expected bytes")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pion_cli", type=Path)
    parser.add_argument("--cpio", default="cpio")
    args = parser.parse_args()
    pion = str(args.pion_cli.resolve())
    with tempfile.TemporaryDirectory(prefix="cpio-interop-") as tmp:
        src = Path(tmp) / "input"
        src.mkdir()
        binary = bytes(range(256)) * 3 + b"\x00\xff\x80"
        text = b"two files\n"
        files = {"data.bin": (binary, 0o640), "note.txt": (text, 0o600), "empty": (b"", 0o644)}
        for name, (data, mode) in files.items():
            file = src / name
            file.write_bytes(data)
            file.chmod(mode)
        paths = "".join(f"{name}\n" for name in files).encode()
        payload = b"".join(data for data, _ in files.values())
        listing = "".join(
            f"{name}\t{stat.S_IFREG | mode}\t{len(data)}\n"
            for name, (data, mode) in files.items()
        ).encode()
        for fmt in ("odc", "newc", "crc"):
            archive = run(
                [args.cpio, "-o", "-H", fmt, "--quiet", "--reproducible"],
                data=paths, cwd=src,
            )
            verify([pion, "read-bytewise"], payload, data=archive, cwd=src)
            verify([pion, "list"], listing, data=archive, cwd=src)
            verify(
                [args.cpio, "-i", "--quiet", "--to-stdout"],
                payload, data=archive, cwd=src,
            )
            print(f"GNU {fmt} -> Pion (1-byte payload, 7-byte metadata) PASS")
        (src / "link").symlink_to("note.txt")
        link_archive = run(
            [args.cpio, "-o", "-H", "crc", "--quiet", "--reproducible"],
            data=b"link\n", cwd=src,
        )
        verify([pion, "read-bytewise"], b"note.txt", data=link_archive, cwd=src)
        print("GNU crc symlink -> Pion (zero checksum, target bytes) PASS")
        archive = run([pion, "write", str(len(binary))], data=binary, cwd=src)
        dest = Path(tmp) / "output"
        dest.mkdir()
        run([args.cpio, "-i", "--quiet"], data=archive, cwd=dest)
        file = dest / "data.bin"
        if file.read_bytes() != binary or stat.S_IMODE(file.stat().st_mode) != 0o640:
            raise ValueError("GNU extraction of Pion output differs")
        print("Pion odc -> GNU extraction (pathname, mode, payload) PASS")


if __name__ == "__main__":
    main()
