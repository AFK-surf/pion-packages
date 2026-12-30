#!/bin/sh
# Head-to-head benchmark runner for packages/png:
# Pion Native (--release) vs Go stdlib image/png across 5 decode workloads + RGBA8 encode (+ output size).
# All build artifacts and generated PNG corpora are isolated in /tmp/pion-png-bench.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
PIONC="${PIONC:-pionc}"
OUT_DIR="/tmp/pion-png-bench"
BIN_DIR="$OUT_DIR/bin"
DATA_DIR="$OUT_DIR/data"

mkdir -p "$BIN_DIR" "$DATA_DIR"

echo "==> Building Go image/png reference & corpus generator"
(cd "$BENCH_DIR/go" && go build -o "$BIN_DIR/go_png_bench" .)

echo "==> Generating deterministic 512x512 PNG corpora (RGBA8, Indexed, RGBA16, Adam7, Gray8) -> $DATA_DIR"
"$BIN_DIR/go_png_bench" gen "$DATA_DIR"
ls -lh "$DATA_DIR"

echo "==> Building Pion Native benchmark (--release)"
"$PIONC" build --release -o "$BIN_DIR/pion_png_bench" "$BENCH_DIR/pion_bench"

BYTES_50=$((512 * 512 * 4 * 50))
BYTES_30=$((512 * 512 * 4 * 30))
BYTES_10=$((512 * 512 * 4 * 10))

echo ""
echo "=== BENCH 1: PNG Decode 512x512 RGBA8888 (x50 = 50 MiB RGBA) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "PNG Decode 512x512 RGBA8888 (x50)" \
  --impl "pion=$BIN_DIR/pion_png_bench decode $DATA_DIR/rgba_512x512.png 50" \
  --impl "go_image_png=$BIN_DIR/go_png_bench decode $DATA_DIR/rgba_512x512.png 50" \
  --baseline go_image_png \
  --warmup 1 --rounds 5 --bytes "$BYTES_50"

echo ""
echo "=== BENCH 2: PNG Decode 512x512 Indexed 8-bit Palette (x50 = 50 MiB RGBA) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "PNG Decode 512x512 Indexed 8-bit Palette (x50)" \
  --impl "pion=$BIN_DIR/pion_png_bench decode $DATA_DIR/indexed_512x512.png 50" \
  --impl "go_image_png=$BIN_DIR/go_png_bench decode $DATA_DIR/indexed_512x512.png 50" \
  --baseline go_image_png \
  --warmup 1 --rounds 5 --bytes "$BYTES_50"

echo ""
echo "=== BENCH 3: PNG Decode 512x512 16-bit RGBA64 -> RGBA8 (x30 = 30 MiB RGBA) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "PNG Decode 512x512 16-bit RGBA64 -> RGBA8 (x30)" \
  --impl "pion=$BIN_DIR/pion_png_bench decode $DATA_DIR/rgba16_512x512.png 30" \
  --impl "go_image_png=$BIN_DIR/go_png_bench decode $DATA_DIR/rgba16_512x512.png 30" \
  --baseline go_image_png \
  --warmup 1 --rounds 5 --bytes "$BYTES_30"

echo ""
echo "=== BENCH 4: PNG Decode 512x512 Adam7 Interlaced RGBA8 (x30 = 30 MiB RGBA) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "PNG Decode 512x512 Adam7 Interlaced RGBA8 (x30)" \
  --impl "pion=$BIN_DIR/pion_png_bench decode $DATA_DIR/adam7_512x512.png 30" \
  --impl "go_image_png=$BIN_DIR/go_png_bench decode $DATA_DIR/adam7_512x512.png 30" \
  --baseline go_image_png \
  --warmup 1 --rounds 5 --bytes "$BYTES_30"

echo ""
echo "=== BENCH 5: PNG Decode 512x512 Grayscale 8-bit -> RGBA8 (x50 = 50 MiB RGBA) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "PNG Decode 512x512 Grayscale 8-bit -> RGBA8 (x50)" \
  --impl "pion=$BIN_DIR/pion_png_bench decode $DATA_DIR/gray_512x512.png 50" \
  --impl "go_image_png=$BIN_DIR/go_png_bench decode $DATA_DIR/gray_512x512.png 50" \
  --baseline go_image_png \
  --warmup 1 --rounds 5 --bytes "$BYTES_50"

echo ""
echo "=== BENCH 6: PNG Encode 512x512 RGBA8888 (x10 = 10 MiB RGBA) ==="
"$BIN_DIR/pion_png_bench" encode_size "$DATA_DIR/rgba_512x512.png"
"$BIN_DIR/go_png_bench" encode_size "$DATA_DIR/rgba_512x512.png"
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "PNG Encode 512x512 RGBA8888 (x10)" \
  --impl "pion=$BIN_DIR/pion_png_bench encode $DATA_DIR/rgba_512x512.png 10" \
  --impl "go_image_png=$BIN_DIR/go_png_bench encode $DATA_DIR/rgba_512x512.png 10" \
  --baseline go_image_png \
  --warmup 1 --rounds 5 --bytes "$BYTES_10"

echo ""
echo "=== BENCH 7: 4096x4096 RGBA8 made and written 64 rows at a time vs made and encoded whole ==="
# Untimed: each file must decode to the source pixels, or the script stops here.
"$BIN_DIR/pion_png_bench" synth_whole 4096 4096 check
"$BIN_DIR/pion_png_bench" synth_rows 4096 4096 check
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "PNG Encode 4096x4096 RGBA8 from rows" \
  --impl "row_writer=$BIN_DIR/pion_png_bench synth_rows 4096 4096" \
  --impl "encode_rgba=$BIN_DIR/pion_png_bench synth_whole 4096 4096" \
  --baseline encode_rgba \
  --warmup 1 --rounds 5 --bytes $((4096 * 4096 * 4))
