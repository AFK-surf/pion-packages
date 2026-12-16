#!/bin/sh
# Head-to-head benchmark runner for packages/ecma_regex:
# Pion Native (--release) vs C QuickJS libregexp (-O2).
# Requires QUICKJS_DIR pointing to a QuickJS checkout containing libregexp.c and libunicode.c.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
PIONC_BIN="${PIONC:-pionc}"
QUICKJS_DIR="${QUICKJS_DIR:?set QUICKJS_DIR to a QuickJS source checkout}"
OUT_DIR=$(mktemp -d "${TMPDIR:-/tmp}/pion-ecma-regex-bench.XXXXXX")
trap 'rm -rf "$OUT_DIR"' EXIT

mkdir -p "$OUT_DIR/bin"

echo "==> Generating synthetic corpora in $OUT_DIR"
python3 "$BENCH_DIR/gen_data.py" lookaround "$OUT_DIR/lookaround.txt" 4000
python3 "$BENCH_DIR/gen_data.py" backref "$OUT_DIR/backref.txt" 2000
python3 "$BENCH_DIR/gen_data.py" unicode "$OUT_DIR/unicode.txt" 2000

echo "==> Building Pion Native benchmark (--release)"
"$PIONC_BIN" build --release -o "$OUT_DIR/bin/pion_ecma_regex" "$BENCH_DIR/pion_ecma_regex"

echo "==> Building C QuickJS libregexp benchmark (-O2)"
cc -O2 -I"$QUICKJS_DIR" "$BENCH_DIR/c_libregexp/bench.c" \
  "$QUICKJS_DIR/libregexp.c" "$QUICKJS_DIR/libunicode.c" \
  -o "$OUT_DIR/bin/c_libregexp"

LA_BYTES=$(wc -c < "$OUT_DIR/lookaround.txt" | tr -d ' ')
BR_BYTES=$(wc -c < "$OUT_DIR/backref.txt" | tr -d ' ')
UN_BYTES=$(wc -c < "$OUT_DIR/unicode.txt" | tr -d ' ')

echo ""
echo "=== 1. Lookbehind + Lookahead + Named Captures (4,000 lines x 3 iters) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "ecma_regex lookaround: 4,000 lines x 3 iters" \
  --impl "pion=$OUT_DIR/bin/pion_ecma_regex lookaround $OUT_DIR/lookaround.txt 3" \
  --impl "c_libregexp=$OUT_DIR/bin/c_libregexp lookaround $OUT_DIR/lookaround.txt 3" \
  --baseline c_libregexp \
  --warmup 1 --rounds 5 --bytes $((LA_BYTES * 3))

echo ""
echo "=== 2. Backreference + Lazy Quantifier + IgnoreCase (2,000 lines x 3 iters) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "ecma_regex backref: 2,000 lines x 3 iters" \
  --impl "pion=$OUT_DIR/bin/pion_ecma_regex backref $OUT_DIR/backref.txt 3" \
  --impl "c_libregexp=$OUT_DIR/bin/c_libregexp backref $OUT_DIR/backref.txt 3" \
  --baseline c_libregexp \
  --warmup 1 --rounds 5 --bytes $((BR_BYTES * 3))

echo ""
echo "=== 3. Unicode Property Escapes + IgnoreCase (2,000 lines x 3 iters) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "ecma_regex unicode: 2,000 lines x 3 iters" \
  --impl "pion=$OUT_DIR/bin/pion_ecma_regex unicode $OUT_DIR/unicode.txt 3" \
  --impl "c_libregexp=$OUT_DIR/bin/c_libregexp unicode $OUT_DIR/unicode.txt 3" \
  --baseline c_libregexp \
  --warmup 1 --rounds 5 --bytes $((UN_BYTES * 3))
