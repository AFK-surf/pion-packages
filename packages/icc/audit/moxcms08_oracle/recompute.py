#!/usr/bin/env python3
"""Rebuild the moxcms 0.8.1 (wasm32) oracle and recompute the FNV-1a 64-bit hashes in src/clut_test.pion."""
import json
import re
import subprocess
import tempfile
from pathlib import Path
from struct import pack

ORACLE_DIR = Path(__file__).resolve().parent
ICC_DIR = ORACLE_DIR.parent.parent
CLUT_TEST = ICC_DIR / "src" / "clut_test.pion"


def fnv1a64(data: bytes) -> int:
    h = 0xCBF29CE484222325
    for b in data:
        h ^= b
        h = (h * 0x100000001B3) & 0xFFFFFFFFFFFFFFFF
    return h


def extract_hex_fn(text: str, name: str) -> bytes:
    m = re.search(rf"fn {name}\(\) -> Bytes \{{(.*?)\n\}}", text, re.S)
    return bytes.fromhex("".join(re.findall(r'"([0-9a-fA-F]+)"', m.group(1))))


def make_icc(ver_maj: int, cs: bytes, tags: list[tuple[bytes, bytes]]) -> bytes:
    hdr = bytearray(128)
    hdr[8:12] = bytes([ver_maj, 0, 0, 0])
    dcls = b"mntr" if cs == b"RGB " else b"prtr"
    hdr[12:24] = dcls + cs + b"XYZ "
    hdr[36:40] = b"acsp"
    hdr[68:80] = pack(">iii", 0x0000F6D6, 0x00010000, 0x0000D32D)
    off = 132 + 12 * len(tags)
    idx, data = b"", b""
    for sig, body in tags:
        idx += sig + pack(">II", off, len(body))
        pad = (-len(body)) % 4
        data += body + bytes(pad)
        off += len(body) + pad
    raw = bytearray(hdr + pack(">I", len(tags)) + idx + data)
    raw[:4] = pack(">I", len(raw))
    return bytes(raw)


def xyz_tag(x: int, y: int, z: int) -> bytes:
    return b"XYZ " + bytes(4) + pack(">iii", x, y, z)


def para3(p0: int, p1: int, p2: int, p3: int, p4: int) -> bytes:
    return b"para" + bytes(4) + pack(">HH5i", 3, 0, p0, p1, p2, p3, p4)


def curv1(v: int) -> bytes:
    return b"curv" + bytes(4) + pack(">IH", 1, v)


def grid_byte(idx: int, n: int) -> int:
    return int((idx * 255) / (n - 1) + 0.5)


def main() -> None:
    clut_src = CLUT_TEST.read_text()
    with tempfile.TemporaryDirectory(prefix="moxcms08_recompute_") as tmp:
        td = Path(tmp)
        target_dir = td / "target"
        subprocess.run(
            ["cargo", "build", "--target", "wasm32-unknown-unknown", "--release"],
            cwd=ORACLE_DIR,
            env={**__import__("os").environ, "CARGO_TARGET_DIR": str(target_dir)},
            check=True,
        )
        wasm = target_dir / "wasm32-unknown-unknown" / "release" / "moxcms08_oracle.wasm"

        srgb_para = para3(157286, 62119, 3417, 5072, 2651)
        p3_r, p3_g, p3_b = xyz_tag(33759, 15807, -69), xyz_tag(19135, 45367, 2745), xyz_tag(10296, 4363, 51385)
        ad_curv = curv1(563)
        ad_r, ad_g, ad_b = xyz_tag(39960, 20389, 1276), xyz_tag(13453, 41004, 3989), xyz_tag(9777, 4143, 48796)
        g18_curv = curv1(461)

        profiles = {
            "cgats": extract_hex_fn(clut_src, "cgats_icc_bytes"),
            "lab": extract_hex_fn(clut_src, "lab_icc_bytes"),
            "p3": make_icc(2, b"RGB ", [(b"rXYZ", p3_r), (b"gXYZ", p3_g), (b"bXYZ", p3_b), (b"rTRC", srgb_para), (b"gTRC", srgb_para), (b"bTRC", srgb_para)]),
            "adobe": make_icc(2, b"RGB ", [(b"rXYZ", ad_r), (b"gXYZ", ad_g), (b"bXYZ", ad_b), (b"rTRC", ad_curv), (b"gTRC", ad_curv), (b"bTRC", ad_curv)]),
            "hetero": make_icc(2, b"RGB ", [(b"rXYZ", p3_r), (b"gXYZ", p3_g), (b"bXYZ", p3_b), (b"rTRC", g18_curv), (b"gTRC", ad_curv), (b"bTRC", srgb_para)]),
            "gray18": make_icc(2, b"GRAY", [(b"kTRC", g18_curv)]),
        }
        for k, raw in profiles.items():
            (td / f"{k}.icc").write_bytes(raw)

        (td / "in9x4.bin").write_bytes(bytes(grid_byte(v, 9) for c in range(9) for m in range(9) for y in range(9) for k in range(9) for v in (c, m, y, k)))
        (td / "in17x4.bin").write_bytes(bytes(grid_byte(v, 17) for c in range(17) for m in range(17) for y in range(17) for k in range(17) for v in (c, m, y, k)))
        (td / "in17x3.bin").write_bytes(bytes(grid_byte(v, 17) for l in range(17) for a in range(17) for b in range(17) for v in (l, a, b)))
        (td / "in9x3_div.bin").write_bytes(bytes((v * 255) // 8 for r in range(9) for g in range(9) for b in range(9) for v in (r, g, b)))
        (td / "in_gray.bin").write_bytes(bytes(range(256)))

        cases = [
            ("CGATS 9^4", "cgats", 4, 0, "in9x4.bin", 0xC44584EF938C7DE5, False),
            ("CGATS 17^4", "cgats", 4, 0, "in17x4.bin", 0x80C14AA2D387D868, False),
            ("LAB 17^3", "lab", 3, 0, "in17x3.bin", 0xAF18954A4998EF2B, False),
            ("Display P3 9^3", "p3", 3, 0, "in9x3_div.bin", 0x3BF83B00BBFC1221, False),
            ("AdobeRGB 9^3", "adobe", 3, 0, "in9x3_div.bin", 0x99E6E1D9644D1DEF, False),
            ("Hetero RGB 9^3", "hetero", 3, 0, "in9x3_div.bin", 0x9965A1F4F645B601, False),
            ("Gray 1.8", "gray18", 1, 0, "in_gray.bin", 0x4941CDABF91ADC8E, True),
        ]
        jobs = [{"profile": str(td / f"{p}.icc"), "inputs": str(td / inp), "n": n, "mode": mode, "out": str(td / f"{i}.out")} for i, (_, p, n, mode, inp, _, _) in enumerate(cases)]
        jobs_path = td / "jobs.json"
        jobs_path.write_text(json.dumps(jobs))
        res = subprocess.run(["node", str(ORACLE_DIR / "orc.js"), str(wasm), str(jobs_path)], check=True, capture_output=True, text=True)
        for idx, ((label, _, _, _, _, expected, r_only), line) in enumerate(zip(cases, res.stdout.splitlines())):
            assert line.startswith("ok "), f"{label}: {line}"
            out_bytes = (td / f"{idx}.out").read_bytes()
            if r_only:
                out_bytes = out_bytes[::3]
            got = fnv1a64(out_bytes)
            assert got == expected, f"{label}: expected 0x{expected:016x}, got 0x{got:016x}"
            print(f"{label:16s} 0x{got:016x} ({line})")


if __name__ == "__main__":
    main()
