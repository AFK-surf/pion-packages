#!/bin/sh
# Head-to-head benchmark for packages/unicode_width:
# Pion Native (`packages/unicode_width`, --release) vs Rust `unicode-width 0.2.3` (--release).
set -eu

export PATH="$HOME/.pion/bin:$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR="/tmp/pion-unicode-width-bench"
BIN_DIR="$OUT_DIR/bin"
DATA_DIR="$OUT_DIR/data"
ITERS="${WIDTH_BENCH_ITERS:-200}"

mkdir -p "$BIN_DIR" "$DATA_DIR"

python3 - "$DATA_DIR/corpus.txt" <<'EOF'
import sys
lines = [
    "Hello, world! The quick brown fox jumps over the lazy dog 0123456789.",
    "你好世界！日本語のテキストと한국어 텍스트가 함께 있습니다。",
    "Mixed ASCII + 中文 + cafe\u0301 + ┌───┐ + ★☆ + ±×÷ + «»",
    "Emoji: 👩‍💻 👨‍👩‍👧‍👦 🇨🇦 🇺🇸 ✈ ✈️ ✈︎ 1️⃣ #️⃣ 👍 👍🏻 😀\ufe0e",
    "Status: [OK] 200ms | 内存: 12.4 MiB | 速度: 98.6% | ±0.4%",
    "Path: /usr/local/share/doc/unicode-16.0.0/EastAsianWidth.txt",
] * 400
with open(sys.argv[1], "w", encoding="utf-8") as f:
    f.write("\n".join(lines))
EOF

"$PIONC" build --release -o "$BIN_DIR/pion_width" "$BENCH_DIR/pion_bench"
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release --offline \
  --manifest-path "$BENCH_DIR/rust_bench/Cargo.toml" 2>/dev/null || \
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release \
  --manifest-path "$BENCH_DIR/rust_bench/Cargo.toml"
cp "$OUT_DIR/rust-target/release/unicode_width_rust_bench" "$BIN_DIR/rust_width"

BYTES=$(wc -c < "$DATA_DIR/corpus.txt" | tr -d ' ')
TOTAL_BYTES=$((BYTES * ITERS * 2))

python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "Unicode 16.0 Width (str_width + str_width_cjk, x${ITERS})" \
  --impl "pion_width=$BIN_DIR/pion_width $DATA_DIR/corpus.txt $ITERS" \
  --impl "rust_width=$BIN_DIR/rust_width $DATA_DIR/corpus.txt $ITERS" \
  --baseline rust_width \
  --warmup 1 --rounds 5 --bytes "$TOTAL_BYTES"
