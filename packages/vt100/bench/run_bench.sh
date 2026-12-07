#!/bin/sh
# Head-to-head benchmark for packages/vt100:
# Pion Native (`packages/vt100`, --release) vs Rust `vt100 0.15.2` (--release).
set -eu

export PATH="$HOME/.pion/bin:$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR="/tmp/pion-vt100-bench"
BIN_DIR="$OUT_DIR/bin"
DATA_DIR="$OUT_DIR/data"
ITERS="${VT100_BENCH_ITERS:-20}"

mkdir -p "$BIN_DIR" "$DATA_DIR"

python3 - "$DATA_DIR/stream.vt" <<'EOF'
import sys
chunks = []
chunks.append("\x1b[2J\x1b[H")
for i in range(200):
    row = (i % 22) + 1
    chunks.append(
        f"\x1b[{row};1H\x1b[1;38;2;{(i*7)%256};{(i*13)%256};200m"
        f"[{i:04d}] build step: compiling module_{i%17}.pion "
        f"\x1b[0;32mOK\x1b[0m (12.4ms) 中文状态\x1b[K\r\n"
    )
chunks.append("\x1b[1;1H\x1b[7m HEADER: VT100 BENCHMARK 24x80 \x1b[0m\x1b[24;1HReady> ")
with open(sys.argv[1], "wb") as f:
    f.write("".join(chunks).encode("utf-8"))
EOF

"$PIONC" build --release -o "$BIN_DIR/pion_vt100" "$BENCH_DIR/pion_bench"
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release \
  --manifest-path "$BENCH_DIR/rust_bench/Cargo.toml"
cp "$OUT_DIR/rust-target/release/vt100_rust_bench" "$BIN_DIR/rust_vt100"

BYTES=$(wc -c < "$DATA_DIR/stream.vt" | tr -d ' ')
TOTAL_BYTES=$((BYTES * ITERS))

python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "VT100/ANSI Stream Emulator (24x80, SGR + CUP + CJK, x${ITERS})" \
  --impl "pion_vt100=$BIN_DIR/pion_vt100 $DATA_DIR/stream.vt $ITERS" \
  --impl "rust_vt100=$BIN_DIR/rust_vt100 $DATA_DIR/stream.vt $ITERS" \
  --baseline rust_vt100 \
  --warmup 1 --rounds 5 --bytes "$TOTAL_BYTES"
