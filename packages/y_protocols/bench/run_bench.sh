#!/bin/sh
# Head-to-head benchmark runner for packages/y_protocols (Pion Native vs Node.js official y-protocols).
# All build artifacts and Node dependencies are placed in /tmp to keep the git worktree clean.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR="/tmp/pion-yprotocols-bench"
BIN_DIR="$OUT_DIR/bin"
NODE_DIR="$OUT_DIR/node"
PIONC_BIN="${PIONC:-pionc}"

mkdir -p "$BIN_DIR" "$NODE_DIR"

NEED_INSTALL=0
if [ ! -d "$NODE_DIR/node_modules/y-protocols" ]; then
  NEED_INSTALL=1
else
  if ! node -e '
    const fs = require("fs");
    const want = { "y-protocols": "1.0.7", "yjs": "13.6.33", "lib0": "0.2.121" };
    for (const [k, v] of Object.entries(want)) {
      const p = process.argv[1] + "/node_modules/" + k + "/package.json";
      if (!fs.existsSync(p) || JSON.parse(fs.readFileSync(p, "utf8")).version !== v) process.exit(1);
    }
  ' "$NODE_DIR"; then
    NEED_INSTALL=1
  fi
fi

if [ "$NEED_INSTALL" = "1" ]; then
  echo "==> Installing pinned official y-protocols@1.0.7 yjs@13.6.33 lib0@0.2.121 into $NODE_DIR"
  rm -rf "$NODE_DIR/node_modules" "$NODE_DIR/package.json" "$NODE_DIR/package-lock.json"
  (cd "$NODE_DIR" && npm init -y >/dev/null 2>&1 && npm install --no-audit --no-fund y-protocols@1.0.7 yjs@13.6.33 lib0@0.2.121 >/dev/null 2>&1)
fi

export YPROTO_NODE_DIR="$NODE_DIR/node_modules"

echo "==> Building Pion Native benchmarks (--release)"
"$PIONC_BIN" build --release -o "$BIN_DIR/pion_sync" "$BENCH_DIR/pion_sync"
"$PIONC_BIN" build --release -o "$BIN_DIR/pion_awareness" "$BENCH_DIR/pion_awareness"

echo ""
echo "=== WORKLOAD 1: Sync Protocol 2-Peer Handshake + Live Update (2,000 iters) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "y_protocols: Sync Handshake + Live Update (2,000 iters)" \
  --impl "pion=$BIN_DIR/pion_sync" \
  --impl "node_y_protocols=node $BENCH_DIR/bench_node_sync.mjs" \
  --baseline node_y_protocols \
  --warmup 1 --rounds 5 --ops 2000 \
  --md-out "$OUT_DIR/sync.md" --json-out "$OUT_DIR/sync.json"

echo ""
echo "=== WORKLOAD 2: Awareness 50-Peer x 500-Round Fan-out Encode/Apply (25,000 updates) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "y_protocols: Awareness 50-Peer x 500-Round Encode/Apply" \
  --impl "pion=$BIN_DIR/pion_awareness" \
  --impl "node_y_protocols=node $BENCH_DIR/bench_node_awareness.mjs" \
  --baseline node_y_protocols \
  --warmup 1 --rounds 5 --ops 25000 \
  --md-out "$OUT_DIR/awareness.md" --json-out "$OUT_DIR/awareness.json"
