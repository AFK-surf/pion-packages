#!/bin/sh
# Head-to-head JPEG encoding: Pion `encode_rgba` vs Rust jpeg-encoder 0.7.1 (scalar, 4:4:4, the baseline) and Go
# image/jpeg (4:2:0 only, listed for reference). Inputs are two zune-image test photos at a pinned commit, decoded to
# RGBA with Pillow. Every implementation prints the same summary line, checked by SHA-256 in bench_compare.py; the
# encoded sizes and PSNR (Pillow decode against the source) are printed separately.
#
#   PIONC=/path/to/pionc [PIN_CPU=3] sh packages/jpeg/bench/encode/run_bench.sh [out_dir]
#
# PIN_CPU runs every timed process on that one core (taskset).
set -eu

HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$HERE/../../../.." && pwd)
PIONC="${PIONC:-pionc}"
OUT="${1:-${TMPDIR:-/tmp}/pion-jpeg-encode-bench}"
ZUNE=https://raw.githubusercontent.com/etemesi254/zune-image/31d81fed7551c8ccea456d9d8e2b1fd8bebb6995/test-images/jpeg
mkdir -p "$OUT/bin" "$OUT/data"
PIN=""
if [ -n "${PIN_CPU:-}" ]; then
  PIN="taskset -c $PIN_CPU "
fi

fetch() {
  if [ ! -f "$OUT/data/$1" ]; then
    curl -fsSL --retry 3 -o "$OUT/data/$1" "$ZUNE/$1"
  fi
  echo "$2  $OUT/data/$1" | sha256sum -c - >/dev/null
}
fetch 2029.jpg fe44e67b4b46f67a3ce818e4c416268df4d172bd1babb42148bbbe7cbaec992e
fetch medium_horiz_samp_2500x1786.jpg f0cffabfd50c436ba5a7c873b5e070c9d1dc82bff9a5ec1464dd2081e176dcf8

python3 -P - "$OUT/data" <<'PY'
import sys
from pathlib import Path
from PIL import Image
d = Path(sys.argv[1])
for name in ["2029.jpg", "medium_horiz_samp_2500x1786.jpg"]:
    im = Image.open(d / name).convert("RGBA")
    (d / (name + ".rgba")).write_bytes(im.tobytes())
    (d / (name + ".size")).write_text("%d %d\n" % im.size)
PY

echo "==> Building"
"$PIONC" build --release -o "$OUT/bin/pion" "$HERE/pion"
CARGO_TARGET_DIR="$OUT/cargo" cargo build --quiet --release --locked --manifest-path "$HERE/rust/Cargo.toml"
cp "$OUT/cargo/release/jpeg-encode-bench" "$OUT/bin/rust"
(cd "$HERE/go" && go build -o "$OUT/bin/go" .)

run() {
  name=$1 q=$2 iters=$3
  set -- $(cat "$OUT/data/$name.size")
  w=$1 h=$2
  rgba="$OUT/data/$name.rgba"
  for impl in pion rust go; do
    "$OUT/bin/$impl" encode "$rgba" "$w" "$h" "$q" 1 "$OUT/data/$name.q$q.$impl.jpg" >/dev/null
  done
  python3 -P - "$OUT/data" "$name" "$q" <<'PY'
import math, sys
from pathlib import Path
from PIL import Image
d, name, q = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
src = Image.open(d / name).convert("RGB").tobytes()
for impl in ["pion", "rust", "go"]:
    p = d / f"{name}.q{q}.{impl}.jpg"
    got = Image.open(p).convert("RGB").tobytes()
    mse = sum((a - b) ** 2 for a, b in zip(got, src)) / len(src)
    print(f"{impl}: {p.stat().st_size} B, PSNR {10 * math.log10(255 * 255 / mse):.2f} dB")
PY
  python3 "$ROOT/scripts/bench_compare.py" \
    --title "JPEG encode $name ${w}x$h q$q (x$iters)" \
    --impl "pion=$PIN$OUT/bin/pion encode $rgba $w $h $q $iters" \
    --impl "rust_jpeg_encoder=$PIN$OUT/bin/rust encode $rgba $w $h $q $iters" \
    --impl "go_image_jpeg_420=$PIN$OUT/bin/go encode $rgba $w $h $q $iters" \
    --baseline rust_jpeg_encoder --warmup 1 --rounds 9 --bytes $((w * h * 4 * iters))
}

run 2029.jpg 90 20
run medium_horiz_samp_2500x1786.jpg 90 2
run medium_horiz_samp_2500x1786.jpg 75 2
