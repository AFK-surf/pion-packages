#!/usr/bin/env python3
"""Bidirectional differential test between Pion `packages/bplist` and Python 3 `plistlib`."""

import datetime
import math
import os
import plistlib
import struct
import subprocess
import sys
import tempfile


def deep_equal(a, b):
    if type(a) is not type(b):
        return False
    if isinstance(a, float):
        if math.isnan(a) and math.isnan(b):
            return True
        return struct.pack(">d", a) == struct.pack(">d", b)
    if isinstance(a, list):
        return len(a) == len(b) and all(deep_equal(x, y) for x, y in zip(a, b))
    if isinstance(a, dict):
        return a.keys() == b.keys() and all(deep_equal(a[k], b[k]) for k in a)
    return a == b


def build_raw_bplist(objects: list[bytes], off_w: int, ref_w: int, top: int = 0) -> bytes:
    out = bytearray(b"bplist00")
    offsets = []
    for obj in objects:
        offsets.append(len(out))
        out.extend(obj)
    off_tbl = len(out)
    for off in offsets:
        out.extend(off.to_bytes(off_w, "big"))
    out.extend(b"\x00" * 6)
    out.append(off_w)
    out.append(ref_w)
    out.extend(len(objects).to_bytes(8, "big"))
    out.extend(top.to_bytes(8, "big"))
    out.extend(off_tbl.to_bytes(8, "big"))
    return bytes(out)


def run_pion_roundtrip(pion_bin: str, raw: bytes, tmpdir: str, name: str) -> bytes:
    in_path = os.path.join(tmpdir, f"{name}.in.bplist")
    out_path = os.path.join(tmpdir, f"{name}.out.bplist")
    with open(in_path, "wb") as f:
        f.write(raw)
    proc = subprocess.run([pion_bin, "roundtrip", in_path, out_path], capture_output=True, text=True)
    if proc.returncode != 0:
        raise RuntimeError(f"pion_bplist failed on {name} (rc={proc.returncode}): {proc.stdout} {proc.stderr}")
    with open(out_path, "rb") as f:
        return f.read()


def main() -> int:
    if len(sys.argv) < 2:
        print("usage: diff_plistlib.py <pion_bplist_bin>", file=sys.stderr)
        return 1
    pion_bin = sys.argv[1]

    cases = [
        ("bool_true", True),
        ("bool_false", False),
        ("int_zero", 0),
        ("int_u8_max", 255),
        ("int_u16_min", 256),
        ("int_u16_max", 65535),
        ("int_u32_min", 65536),
        ("int_u32_max", (1 << 32) - 1),
        ("int_u32_plus1", 1 << 32),
        ("int_i64_max", (1 << 63) - 1),
        ("int_u64_min", 1 << 63),
        ("int_u64_max", (1 << 64) - 1),
        ("int_neg1", -1),
        ("int_neg128", -128),
        ("int_neg32768", -32768),
        ("int_i64_min", -(1 << 63)),
        ("real_zero", 0.0),
        ("real_neg_zero", -0.0),
        ("real_pi", math.pi),
        ("real_inf", float("inf")),
        ("real_neg_inf", float("-inf")),
        ("real_nan", float("nan")),
        ("date_epoch", datetime.datetime(2001, 1, 1, 0, 0, 0)),
        ("date_2026", datetime.datetime(2026, 12, 30, 4, 45, 30, 500000)),
        ("date_before_2001", datetime.datetime(1999, 12, 31, 23, 59, 59)),
        ("data_empty", b""),
        ("data_short", b"\xde\xad\xbe\xef"),
        ("data_all_bytes", bytes(range(256))),
        ("str_empty", ""),
        ("str_ascii_short", "hello"),
        ("str_ascii_long", "a" * 300),
        ("str_cjk", "你好世界，这是二进制属性表测试"),
        ("str_japanese", "こんにちは世界・エアドロップ"),
        ("str_emoji", "AirDrop 🚀🎉👨‍👩‍👧‍👦🌍🔥 café naïve"),
        ("str_utf16_long", ("中文🚀日本語" * 60)),
        ("uid_0", plistlib.UID(0)),
        ("uid_255", plistlib.UID(255)),
        ("uid_65535", plistlib.UID(65535)),
        ("uid_0x123456", plistlib.UID(0x123456)),
        ("uid_u64", plistlib.UID(0x123456789ABCDEF0)),
        ("array_empty", []),
        ("dict_empty", {}),
        (
            "airdrop_ask_like",
            {
                "SenderID": "112233445566",
                "SenderComputerName": "DarkSky的MacBook Pro 🚀",
                "SenderModelName": "Mac16,1",
                "BundleID": "com.apple.finder",
                "ConvertMediaFormats": False,
                "Files": [
                    {
                        "FileName": f"IMG_{i:04d}_测试🚀.png",
                        "FileType": "public.png",
                        "FileBomPath": f"./IMG_{i:04d}_测试🚀.png",
                        "FileIsDirectory": False,
                        "ConvertMediaFormats": False,
                    }
                    for i in range(25)
                ],
                "FileIcon": b"\x00\x01\x02" * 50,
            },
        ),
        (
            "many_objects_2byte_refs",
            {f"key_{i:04d}": [i, -i, f"val_{i}_中🚀"] for i in range(300)},
        ),
        (
            "large_payload_4byte_offsets",
            {
                "blob_a": bytes([i % 251 for i in range(70000)]),
                "meta": {"name": "大文件测试", "size": 70000, "ok": True},
            },
        ),
    ]

    with tempfile.TemporaryDirectory(prefix="bplist-diff-") as tmpdir:
        passed = 0
        for name, val in cases:
            py_bytes = plistlib.dumps(val, fmt=plistlib.FMT_BINARY)
            pion_bytes = run_pion_roundtrip(pion_bin, py_bytes, tmpdir, name)
            reloaded = plistlib.loads(pion_bytes, fmt=plistlib.FMT_BINARY)
            if not deep_equal(val, reloaded):
                print(f"FAIL [{name}]: mismatch!\n  expected={val!r}\n  got={reloaded!r}", file=sys.stderr)
                return 1
            # Second pass: verify Pion's own output re-roundtrips cleanly through Pion
            pion_bytes2 = run_pion_roundtrip(pion_bin, pion_bytes, tmpdir, name + "_2")
            reloaded2 = plistlib.loads(pion_bytes2, fmt=plistlib.FMT_BINARY)
            if not deep_equal(val, reloaded2):
                print(f"FAIL [{name}_2]: second pass mismatch!", file=sys.stderr)
                return 1
            passed += 1

        # Verify all 64 (offsetIntSize in 1..8, objectRefSize in 1..8) combinations!
        width_passed = 0
        for off_w in range(1, 9):
            for ref_w in range(1, 9):
                arr = b"\xa2" + (1).to_bytes(ref_w, "big") + (2).to_bytes(ref_w, "big")
                objs = [arr, b"\x10\x2a", b"\x52hi"]
                raw = build_raw_bplist(objs, off_w, ref_w, top=0)
                pion_bytes = run_pion_roundtrip(pion_bin, raw, tmpdir, f"w_{off_w}_{ref_w}")
                reloaded = plistlib.loads(pion_bytes, fmt=plistlib.FMT_BINARY)
                if reloaded != [42, "hi"]:
                    print(f"FAIL [width {off_w}x{ref_w}]: got {reloaded!r}", file=sys.stderr)
                    return 1
                width_passed += 1

    print(f"PASS: {passed}/{len(cases)} plistlib differential cases + {width_passed}/64 (1..8B x 1..8B) width combinations")
    return 0


if __name__ == "__main__":
    sys.exit(main())
