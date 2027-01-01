#!/usr/bin/env python3
"""Head-to-head RAR4 and RAR5 listing & stored-extraction benchmark vs libarchive (bsdtar)."""

import argparse
import json
from pathlib import Path
import platform
import shlex
import struct
import subprocess
import sys
import tempfile
import zlib


def encode_vint(value: int) -> bytes:
    out = bytearray()
    while True:
        low = value & 0x7F
        value >>= 7
        if value:
            out.append(low | 0x80)
        else:
            out.append(low)
            break
    return bytes(out)


def rar5_block(btype: int, flags: int, body: bytes, data: bytes = b"") -> bytes:
    hdr = encode_vint(btype) + encode_vint(flags)
    if flags & 0x02:
        hdr += encode_vint(len(data))
    hdr += body
    hsize = encode_vint(len(hdr))
    crc_in = hsize + hdr
    crc = zlib.crc32(crc_in) & 0xFFFFFFFF
    return struct.pack("<I", crc) + crc_in + data


def build_rar5_archive(files: list[tuple[str, bytes]]) -> bytes:
    parts = [b"Rar!\x1a\x07\x01\x00", rar5_block(1, 0, encode_vint(0))]
    for rel_path, data in files:
        name = rel_path.encode("utf-8")
        crc = zlib.crc32(data) & 0xFFFFFFFF
        body = (
            encode_vint(0x04)  # CRC32 present
            + encode_vint(len(data))
            + encode_vint(0x20)
            + struct.pack("<I", crc)
            + encode_vint(0)  # method 0 = Store
            + encode_vint(1)  # Unix
            + encode_vint(len(name))
            + name
        )
        parts.append(rar5_block(2, 0x02, body, data))
    parts.append(rar5_block(5, 0, encode_vint(0)))
    return b"".join(parts)


def rar4_block(htype: int, flags: int, rest: bytes) -> bytes:
    size = 7 + len(rest)
    body = struct.pack("<BHH", htype, flags, size) + rest
    crc16 = zlib.crc32(body) & 0xFFFF
    return struct.pack("<H", crc16) + body


def build_rar4_archive(files: list[tuple[str, bytes]]) -> bytes:
    parts = [b"Rar!\x1a\x07\x00", rar4_block(0x73, 0, b"\x00" * 6)]
    for rel_path, data in files:
        name = rel_path.encode("utf-8")
        crc = zlib.crc32(data) & 0xFFFFFFFF
        rest = (
            struct.pack(
                "<IIBIIBBHI",
                len(data),
                len(data),
                2,
                crc,
                0,
                29,
                0x30,  # Store
                len(name),
                0x20,
            )
            + name
        )
        parts.append(rar4_block(0x74, 0x8000, rest) + data)
    parts.append(rar4_block(0x7B, 0x4000, b""))
    return b"".join(parts)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pion_cli", type=Path, help="Compiled rar_bench --release binary")
    parser.add_argument("--repo", type=Path, required=True, help="Root of pion-packages")
    parser.add_argument("--bsdtar", default="bsdtar", help="bsdtar binary (libarchive)")
    parser.add_argument("--json-out", type=Path, required=True, help="Combined JSON report path")
    parser.add_argument("--compiler-rev", default="", help="Pion compiler git rev")
    args = parser.parse_args()

    root = args.repo.resolve()
    raw_paths = subprocess.check_output(
        [
            "git",
            "-C",
            str(root),
            "ls-files",
            "-z",
            "packages/tar/src",
            "packages/zip/src",
            "packages/flate/src",
            "packages/json/src",
            "packages/markdown/src",
        ]
    )
    rel_paths = sorted(p.decode("utf-8") for p in raw_paths.split(b"\0") if p)
    files = [(rel, (root / rel).read_bytes()) for rel in rel_paths]
    corpus_rev = subprocess.check_output(
        ["git", "-C", str(root), "rev-parse", "HEAD"], text=True
    ).strip()
    bsdtar_ver = subprocess.check_output([args.bsdtar, "--version"], text=True).strip()

    runs = {}
    with tempfile.TemporaryDirectory(prefix="rar-bench-") as tmp:
        tmp_dir = Path(tmp)
        rar4_path = tmp_dir / "corpus.rar4.rar"
        rar5_path = tmp_dir / "corpus.rar5.rar"
        rar4_path.write_bytes(build_rar4_archive(files))
        rar5_path.write_bytes(build_rar5_archive(files))

        workloads = [
            ("rar4_list", rar4_path, ["-tf"], "list"),
            ("rar5_list", rar5_path, ["-tf"], "list"),
            ("rar4_extract", rar4_path, ["-xOf"], "extract"),
            ("rar5_extract", rar5_path, ["-xOf"], "extract"),
        ]
        pion_bin = str(args.pion_cli.resolve())
        for name, archive, tar_flags, pion_cmd in workloads:
            out_json = tmp_dir / f"{name}.json"
            tar_cmd = shlex.join([args.bsdtar, *tar_flags, str(archive)])
            pion_full = shlex.join([pion_bin, pion_cmd, str(archive)])
            subprocess.run(
                [
                    sys.executable,
                    str(root / "scripts/bench_compare.py"),
                    "--title",
                    f"RAR {name}",
                    "--impl",
                    f"bsdtar={tar_cmd}",
                    "--impl",
                    f"pion={pion_full}",
                    "--bytes",
                    str(archive.stat().st_size),
                    "--warmup",
                    "1",
                    "--rounds",
                    "5",
                    "--json-out",
                    str(out_json),
                ],
                check=True,
            )
            data = json.loads(out_json.read_text(encoding="utf-8"))
            # Normalize absolute temp paths in recorded command strings
            for row in data["results"]:
                if row["name"] == "bsdtar":
                    row["command"] = f"bsdtar {' '.join(tar_flags)} {archive.name}"
                else:
                    row["command"] = f"rar-cli {pion_cmd} {archive.name}"
            runs[name] = data

    report = {
        "schema_version": 1,
        "host": f"{platform.system()} {platform.machine()}",
        "compiler_rev": args.compiler_rev,
        "reference": bsdtar_ver,
        "corpus_rev": corpus_rev,
        "corpus_files": len(files),
        "runs": runs,
    }
    args.json_out.parent.mkdir(parents=True, exist_ok=True)
    args.json_out.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
