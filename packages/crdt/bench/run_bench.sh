#!/bin/sh
# Head-to-head benchmark runner for packages/crdt (Pion Native vs Node.js official yjs).
# Build artifacts and Node dependencies live outside the worktree.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR=${CRDT_BENCH_OUT:-$(mktemp -d "${TMPDIR:-/tmp}/pion-crdt-bench.XXXXXX")}
BIN_DIR="$OUT_DIR/bin"
NODE_DIR="$OUT_DIR/node"
PIONC=${PIONC:-pionc}
YJS_VERSION=13.6.33

mkdir -p "$BIN_DIR" "$NODE_DIR"

if [ -z "${YJS_MODULE:-}" ]; then
  YJS_MODULE="$NODE_DIR/node_modules/yjs"
  if [ ! -f "$YJS_MODULE/package.json" ] || [ "$(node -p "require('$YJS_MODULE/package.json').version")" != "$YJS_VERSION" ]; then
    npm install --prefix "$NODE_DIR" --no-audit --no-fund "yjs@$YJS_VERSION"
  fi
fi
export YJS_MODULE

echo "==> Building Pion Native benchmarks (--release)"
"$PIONC" build --release -o "$BIN_DIR/pion_text" "$BENCH_DIR/pion_text"
"$PIONC" build --release -o "$BIN_DIR/pion_sync" "$BENCH_DIR/pion_sync"
"$PIONC" build --release -o "$BIN_DIR/pion_undo" "$BENCH_DIR/pion_undo"

echo ""
echo "=== WORKLOAD 1: Sequential + Random Text Edits (20,000 ops x 10 iters) + v1 Encode/Decode ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "CRDT: Sequential + Random Text Edits (20k ops x 10) + v1 Encode" \
  --impl "pion=$BIN_DIR/pion_text 20000 10" \
  --impl "node_yjs=node $BENCH_DIR/bench_node_text.mjs 20000 10" \
  --baseline node_yjs \
  --warmup 1 --rounds 5 --ops 200000 \
  --md-out "$OUT_DIR/text_edit.md" --json-out "$OUT_DIR/text_edit.json"

echo ""
echo "=== WORKLOAD 2: Two-Client Concurrent Mixed Edits (2 x 5,000 ops x 10 iters) + Incremental v1 Sync ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "CRDT: 2-Client Concurrent Text+Array+Map (10k ops x 10) + v1 Sync" \
  --impl "pion=$BIN_DIR/pion_sync 5000 10" \
  --impl "node_yjs=node $BENCH_DIR/bench_node_sync.mjs 5000 10" \
  --baseline node_yjs \
  --warmup 1 --rounds 5 --ops 100000 \
  --md-out "$OUT_DIR/concurrent_sync.md" --json-out "$OUT_DIR/concurrent_sync.json"

echo "=== WORKLOAD 3: Transactional text undo and redo (256 x 64 undo/redo pairs) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "CRDT: Transactional Text Undo and Redo" \
  --impl "pion=$BIN_DIR/pion_undo" \
  --impl "node_yjs=node $BENCH_DIR/bench_node_undo.mjs" \
  --baseline node_yjs \
  --warmup 1 --rounds 5 --ops 32768 \
  --md-out "$OUT_DIR/undo.md" --json-out "$OUT_DIR/undo.json"
