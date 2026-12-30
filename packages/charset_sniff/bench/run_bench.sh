#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/../../.." && pwd)"
PIONC="${PIONC:-pionc}"

TMP_WORK="$(mktemp -d "${TMPDIR:-/tmp}/charset_sniff_bench.XXXXXX")"
trap 'rm -rf "$TMP_WORK"' EXIT

echo "=== Generating synthetic corpora in $TMP_WORK ==="
SIZES="$(python3 "$SCRIPT_DIR/gen_corpus.py" "$TMP_WORK")"
echo "$SIZES"
W1_BYTES="$(echo "$SIZES" | sed -n 's/.*W1=\([0-9]*\).*/\1/p')"
W2_BYTES="$(echo "$SIZES" | sed -n 's/.*W2=\([0-9]*\).*/\1/p')"
W3_BYTES="$(echo "$SIZES" | sed -n 's/.*W3=\([0-9]*\).*/\1/p')"

echo "=== Building Pion native benchmark binary ==="
"$PIONC" build "$SCRIPT_DIR/pion_bench" -o "$TMP_WORK/bench_pion"

echo "=== W1: UTF-8 HTML (<meta charset=utf-8>) x5 ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "charset_sniff W1: UTF-8 HTML (<meta charset=utf-8>) x5" \
  --impl "pion=$TMP_WORK/bench_pion $TMP_WORK/w1_utf8_html.bin 5" \
  --impl "node_textdecoder=node $SCRIPT_DIR/node_bench.mjs $TMP_WORK/w1_utf8_html.bin 5" \
  --warmup 1 --rounds 5 --bytes "$((W1_BYTES * 5))"

echo "=== W2: Headerless GB18030 CJK Heuristic x5 ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "charset_sniff W2: Headerless GB18030 Heuristic x5" \
  --impl "pion=$TMP_WORK/bench_pion $TMP_WORK/w2_gb18030_heuristic.bin 5" \
  --impl "node_textdecoder=node $SCRIPT_DIR/node_bench.mjs $TMP_WORK/w2_gb18030_heuristic.bin 5" \
  --warmup 1 --rounds 5 --bytes "$((W2_BYTES * 5))"

echo "=== W3: Mixed 5-Level Pipeline (BOM/HTTP/Meta/UTF-8/CJK) x5 ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "charset_sniff W3: Mixed 5-Level Pipeline x5" \
  --impl "pion=$TMP_WORK/bench_pion $TMP_WORK/w3_mixed_5level.bin 5" \
  --impl "node_textdecoder=node $SCRIPT_DIR/node_bench.mjs $TMP_WORK/w3_mixed_5level.bin 5" \
  --warmup 1 --rounds 5 --bytes "$((W3_BYTES * 5))"
