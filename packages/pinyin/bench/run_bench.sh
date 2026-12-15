#!/bin/sh
# Build outside the checkout, verify the full CJK table against Rust, then
# time the upstream's three prose fixtures with primary and all readings,
# through the full API and through the basic-block API (the fixtures hold no
# extension-block scalars, so all outputs match). Set PINYIN_BASELINE to
# another pion-packages checkout to time its pinyin build as well.
set -eu
BENCH=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$BENCH/../../.." && pwd)
PIONC=${PIONC:-pionc}
if [ -z "${OUT_DIR:-}" ]; then
  OUT_DIR=$(mktemp -d)
  trap 'rm -rf "$OUT_DIR"' EXIT
fi
mkdir -p "$OUT_DIR/rust"
cp "$BENCH/rust_bench/Cargo.toml" "$BENCH/rust_bench/Cargo.lock" "$OUT_DIR/rust/"
cp -R "$BENCH/rust_bench/src" "$OUT_DIR/rust/"
cargo build --quiet --release --locked --manifest-path "$OUT_DIR/rust/Cargo.toml"
RUST="$OUT_DIR/rust/target/release/pinyin-bench"
PION="$OUT_DIR/pion-pinyin-bench"
"$PIONC" build --release -o "$PION" "$BENCH/pion_bench"
BASELINE_IMPL=
if [ -n "${PINYIN_BASELINE:-}" ]; then
  "$PIONC" build --release -o "$OUT_DIR/pion-pinyin-baseline" "$PINYIN_BASELINE/packages/pinyin/bench/pion_bench"
  BASELINE_IMPL=yes
fi

python3 - "$OUT_DIR/range.txt" <<'PY'
from pathlib import Path
import sys
ranges = (range(0x3000, 0xD800), range(0xE000, 0x32400))
Path(sys.argv[1]).write_text("".join(chr(cp) for r in ranges for cp in r), encoding="utf-8")
PY
cat "$BENCH"/../testdata/rust-pinyin/*.txt > "$OUT_DIR/prose.txt"
PROSE="$OUT_DIR/prose.txt"
REPS=${1:-2500}
OPS=$(python3 -c 'import sys; print(len(open(sys.argv[1], encoding="utf-8").read()) * int(sys.argv[2]))' "$PROSE" "$REPS")
for mode in primary all; do
  "$RUST" "$mode" "$OUT_DIR/range.txt" 1 > "$OUT_DIR/range-$mode.rust"
  "$PION" "$mode" "$OUT_DIR/range.txt" 1 > "$OUT_DIR/range-$mode.pion"
  cmp "$OUT_DIR/range-$mode.rust" "$OUT_DIR/range-$mode.pion"
  sha256sum "$OUT_DIR/range-$mode.pion"
  set -- --impl "pion='$PION' $mode '$PROSE' $REPS" \
    --impl "pion_basic='$PION' ${mode}_basic '$PROSE' $REPS"
  if [ -n "$BASELINE_IMPL" ]; then
    set -- "$@" --impl "pion_baseline='$OUT_DIR/pion-pinyin-baseline' $mode '$PROSE' $REPS"
  fi
  python3 "$ROOT/scripts/bench_compare.py" \
    --title "pinyin $mode ($OPS input scalars)" "$@" \
    --impl "rust='$RUST' $mode '$PROSE' $REPS" \
    --baseline rust --warmup 1 --rounds 5 --ops "$OPS" \
    --json-out "$OUT_DIR/$mode.json" --md-out "$OUT_DIR/$mode.md"
done
