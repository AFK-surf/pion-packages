#!/usr/bin/env python3
"""Byte parity of `encode_rgba` with the Invar encoder, and cross-decoding with Pillow (libjpeg-turbo).

Builds `pion/` (this package's encoder) and a throwaway copy of `invar/packages/pixels/src/jpeg.pion` whose two
`collections` helpers are inlined and whose `dmath` is this repository's `packages/dmath` (Invar's `dmath` re-exports
`dmath-v0.1.0`, the same source). Both print every case of `pion/src/cases.pion` as hex; the outputs must be equal.
Then every stream is decoded by Pillow and by `jpeg::decode`, and the error against the source image is reported.

    python3 packages/jpeg/bench/encode/parity.py /path/to/invar [--target native|wasm32] [--release]
"""

import argparse
import hashlib
import io
import math
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[3]
TABLES = ["luma_q", "chroma_q", "zigzag", "dc_luma_bits", "dc_chroma_bits", "dc_vals", "ac_luma_bits",
          "ac_luma_vals", "ac_chroma_bits", "ac_chroma_vals"]
NAMES = {0: "gradient", 1: "checker", 2: "black", 3: "white", 4: "noise", 5: "noise+alpha"}


def invar_oracle(invar: Path, dest: Path) -> None:
    src = invar / "packages/pixels/src"
    (dest / "src").mkdir(parents=True)
    (dest / "pion.toml").write_text(
        '[package]\nname = "invar_jpeg_oracle"\nversion = "0.0.0"\n\n[dependencies]\n'
        f'dmath = {{ path = "{REPO / "packages/dmath"}" }}\n')
    init = (src / "00_init_order.pion").read_text()
    tables = []
    for name in TABLES:
        m = re.search(rf"^let {name} : .*$", init, re.M)
        if not m:
            sys.exit(f"table {name} not found in 00_init_order.pion")
        tables.append(m.group(0))
    (dest / "src/00_tables.pion").write_text("\n\n".join(tables) + "\n")
    enc = (src / "jpeg.pion").read_text()
    edits = [
        ('import "collections"\n', ""),
        ("""  collections::arr_map(base, fn(b) {
    let v = (b * scale + 50) / 100
    if v < 1 {
      1
    } else if v > 255 {
      255
    } else {
      v
    }
  })""", """  let out : Array[Int] = []
  for b in base {
    let v = (b * scale + 50) / 100
    out.push(if v < 1 { 1 } else if v > 255 { 255 } else { v })
  }
  out"""),
        ("  collections::bytes_from_array(o)\n", """  let r = Bytes::new(o.length())
  for i in 0..<o.length() { r[i] = o[i] }
  r
"""),
    ]
    for old, new in edits:
        if old not in enc:
            sys.exit("Invar jpeg.pion changed shape; update parity.py: " + old.splitlines()[0])
        enc = enc.replace(old, new)
    (dest / "src/jpeg.pion").write_text(enc)
    shutil.copy(HERE / "pion/src/cases.pion", dest / "src/cases.pion")
    (dest / "src/main.pion").write_text("""pub fn main(world : World) -> Int {
  let sb = StringBuilder::new()
  for c in all_cases() {
    let img = make_image(c.0, c.1, c.2)
    let fa : FixedArray[Byte] = FixedArray::make(img.length(), (0).to_byte())
    for i in 0..<img.length() { fa[i] = img[i] }
    let out = if c.3 < 0 { jpeg(c.1, c.2, fa) } else { jpeg(c.1, c.2, fa, quality=c.3) }
    sb.write_string(c.0.to_string() + " " + c.1.to_string() + " " + c.2.to_string() + " " + c.3.to_string() + " ")
    sb.write_string(hex_of(out))
    sb.write_string("\\n")
  }
  io_print(world, sb.to_string())
  0
}
""")


def build(pionc: str, pkg: Path, out: Path, target: str, release: bool) -> list:
    cmd = [pionc, "build"] + (["--release"] if release else []) + (["--target", "wasm32"] if target == "wasm32" else [])
    subprocess.run(cmd + ["-o", str(out), str(pkg)], check=True)
    if target == "wasm32":
        rt = os.environ.get("PION_WASM_RT")
        if not rt:
            sys.exit("set PION_WASM_RT to pion's runtime/pion_wasm_rt.mjs for --target wasm32")
        return ["node", rt, str(out)]
    return [str(out)]


def make(kind, w, h):
    out = bytearray(w * h * 4)
    seed = 12345 + kind * 7 + w * 131 + h
    lcg = lambda s: (s * 1103515245 + 12345) & 0x7FFFFFFF
    wx, hy, wh = max(w - 1, 1), max(h - 1, 1), max(w + h - 2, 1)
    for y in range(h):
        for x in range(w):
            r = g = b = 0
            a = 255
            if kind == 0:
                r, g, b = x * 255 // wx, y * 255 // hy, (x + y) * 255 // wh
            elif kind == 1:
                r, g, b = (255, 0, 255) if (x + y) & 1 else (0, 255, 0)
            elif kind == 3:
                r = g = b = 255
            elif kind >= 4:
                seed = lcg(seed); r = (seed >> 16) & 255
                seed = lcg(seed); g = (seed >> 16) & 255
                seed = lcg(seed); b = (seed >> 16) & 255
                if kind == 5:
                    seed = lcg(seed); a = (seed >> 16) & 255
            i = (y * w + x) * 4
            out[i:i + 4] = bytes((r, g, b, a))
    return out


def main():
    cli = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    cli.add_argument("invar", type=Path)
    cli.add_argument("--pionc", default=os.environ.get("PIONC", "pionc"))
    cli.add_argument("--target", choices=["native", "wasm32"], default="native")
    cli.add_argument("--release", action="store_true")
    args = cli.parse_args()
    from PIL import Image, features

    with tempfile.TemporaryDirectory(prefix="jpeg-encode-parity-") as tmp:
        tmp = Path(tmp)
        invar_oracle(args.invar, tmp / "oracle")
        ext = ".wasm" if args.target == "wasm32" else ".bin"
        oracle = build(args.pionc, tmp / "oracle", tmp / ("oracle" + ext), args.target, args.release)
        pion = build(args.pionc, HERE / "pion", tmp / ("pion" + ext), args.target, args.release)
        want = subprocess.run(oracle, check=True, capture_output=True).stdout
        got = subprocess.run(pion + ["parity"], check=True, capture_output=True).stdout
        decoded = subprocess.run(pion + ["decode-parity"], check=True, capture_output=True).stdout
    lines = got.decode().splitlines()
    print(f"cases={len(lines)} invar_sha256={hashlib.sha256(want).hexdigest()} pion_sha256={hashlib.sha256(got).hexdigest()}")
    if want != got:
        for a, b in zip(want.decode().splitlines(), lines):
            if a != b:
                print("first difference:", " ".join(b.split()[:4]))
                break
        sys.exit("FAIL: encode_rgba differs from the Invar encoder")
    print("byte parity with Invar: OK")

    stats = {}
    worst_decoders = 0
    for line, dec in zip(lines, decoded.decode().splitlines()):
        kind, w, h, q, hx = line.split()
        kind, w, h, q = int(kind), int(w), int(h), int(q)
        data = bytes.fromhex(hx)
        im = Image.open(io.BytesIO(data))
        im.load()
        if im.size != (w, h) or im.mode != "RGB":
            sys.exit(f"FAIL: Pillow reads {im.size} {im.mode} for {line[:40]}")
        pil, own, src = im.tobytes(), bytes.fromhex(dec), make(kind, w, h)
        worst_decoders = max(worst_decoders, max(abs(a - b) for a, b in zip(pil, own)))
        se = mx = 0
        for p in range(w * h):
            for c in range(3):
                d = pil[p * 3 + c] - src[p * 4 + c]
                se += d * d
                mx = max(mx, abs(d))
        mse = se / (w * h * 3)
        psnr = 99.0 if mse == 0 else 10 * math.log10(255 * 255 / mse)
        quality = 90 if q < 0 else min(100, max(1, q))
        s = stats.setdefault((kind, quality), [0, 99.0, 0])
        s[0], s[1], s[2] = max(s[0], mx), min(s[1], psnr), s[2] + 1
    print(f"Pillow {Image.__version__} (libjpeg-turbo {features.version('libjpeg_turbo')}) decodes all {len(lines)} streams;"
          f" max |Pillow - jpeg::decode| = {worst_decoders}")
    print("| Image | Quality | Cases | Max error | Min PSNR (dB) |")
    print("| --- | ---: | ---: | ---: | ---: |")
    for (kind, quality), (mx, psnr, n) in sorted(stats.items()):
        print(f"| {NAMES[kind]} | {quality} | {n} | {mx} | {'lossless' if psnr >= 99 else f'{psnr:.2f}'} |")


if __name__ == "__main__":
    main()
