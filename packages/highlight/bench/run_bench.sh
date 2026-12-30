#!/bin/sh
# Head-to-head benchmark: Pion native `highlight` vs Node.js official `prismjs` (9 languages),
# plus standalone `--extra` throughput benchmark for the 11 Wave-2 languages (`corpus_extra.txt`).
# Usage:
#   PRISM_PATH=/tmp/prism-bench/node_modules/prismjs sh packages/highlight/bench/run_bench.sh
#   sh packages/highlight/bench/run_bench.sh --extra
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/../../.." && pwd)
PIONC_BIN="${PIONC:-$(command -v pionc 2>/dev/null || echo "$HOME/.pion/bin/pionc")}"
TMP_BIN="/tmp/highlight_bench_pion_$$"
trap 'rm -f "$TMP_BIN"' EXIT

MODE="prism"
if [ "${1:-}" = "--extra" ] || [ "${BENCH_MODE:-}" = "extra" ]; then
  MODE="extra"
fi

"$PIONC_BIN" build --release "$SCRIPT_DIR/pion_bench" -o "$TMP_BIN"

count_corpus_bytes() {
  node -e "
const fs = require('fs');
const raw = fs.readFileSync(process.argv[1], 'utf8');
let total = 0, cur = [], active = false;
for (const line of raw.split('\n')) {
  if (line.length > 11 && line.startsWith('===LANG:') && line.endsWith('===')) {
    if (active) total += Buffer.byteLength(cur.join('\n'), 'utf8');
    cur = []; active = true;
  } else if (active) cur.push(line);
}
if (active) total += Buffer.byteLength(cur.join('\n'), 'utf8');
console.log(total * Number(process.argv[2]));
" "$1" "$2"
}

if [ "$MODE" = "extra" ]; then
  ITERS="${BENCH_EXTRA_ITERS:-2000}"
  TOTAL_BYTES=$(count_corpus_bytes "$SCRIPT_DIR/corpus_extra.txt" "$ITERS")
  python3 "$ROOT_DIR/scripts/bench_compare.py" \
    --title "Wave-2 11 Languages Standalone Throughput (${TOTAL_BYTES} B steady-state)" \
    --baseline pion-highlight-w2 \
    --impl "pion-highlight-w2=$TMP_BIN $SCRIPT_DIR/corpus_extra.txt $ITERS" \
    --warmup 1 --rounds 5 --bytes "$TOTAL_BYTES"
  exit 0
fi

PRISM_SPEC="${PRISM_PATH:-prismjs}"
ITERS="${BENCH_ITERS:-220}"
TOTAL_BYTES=$(count_corpus_bytes "$SCRIPT_DIR/corpus.txt" "$ITERS")

python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "Syntax Highlighting (9 languages, ${TOTAL_BYTES} B steady-state)" \
  --baseline node-prismjs \
  --impl "node-prismjs=PRISM_PATH=$PRISM_SPEC node $SCRIPT_DIR/prism_bench.mjs $SCRIPT_DIR/corpus.txt $ITERS" \
  --impl "pion-highlight=$TMP_BIN $SCRIPT_DIR/corpus.txt $ITERS" \
  --warmup 1 --rounds 5 --bytes "$TOTAL_BYTES"
