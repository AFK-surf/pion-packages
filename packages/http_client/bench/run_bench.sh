#!/bin/sh
# Head-to-head benchmark for packages/http_client:
# Pion Native (--release) vs Rust hyper 1.x (hyper-util pooled `Client`, h2 underneath for
# HTTP/2) on a single-threaded tokio runtime. Both sides run client + in-process server over
# memory: Pion uses `http_client` against `http1` / `http2` servers, Rust uses the hyper client
# against a hyper server over `tokio::io::duplex`. Every response body is `ok:<path>`; stdout
# (count, bytes, order-independent digest) must be byte-identical.
#   sh packages/http_client/bench/run_bench.sh            # 10,000 requests per workload
#   N=100000 ROUNDS=9 sh packages/http_client/bench/run_bench.sh
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR=$(mktemp -d "${TMPDIR:-/tmp}/pion-http-client-bench.XXXXXX")
trap 'rm -rf "$OUT_DIR"' EXIT
BIN_DIR="$OUT_DIR/bin"
mkdir -p "$BIN_DIR"
ROUNDS=${ROUNDS:-9}
N=${N:-10000}

PIONC_BIN="${PIONC:-}"
if [ -z "$PIONC_BIN" ]; then
  if command -v pionc > /dev/null 2>&1; then
    PIONC_BIN=$(command -v pionc)
  elif [ -x "${HOME:-}/.pion/bin/pionc" ]; then
    PIONC_BIN="${HOME}/.pion/bin/pionc"
  fi
fi
[ -n "$PIONC_BIN" ] && [ -x "$PIONC_BIN" ] || { echo "FAIL: pionc not found" >&2; exit 1; }

echo "==> Building Pion Native benchmark (--release)"
"$PIONC_BIN" build --release -o "$BIN_DIR/pion_http_client_bench" "$BENCH_DIR/pion_bench"

echo "==> Building Rust hyper benchmark (--release --locked, isolated in $OUT_DIR)"
mkdir -p "$OUT_DIR/rust-proj"
cp -R "$BENCH_DIR/rust/Cargo.toml" "$BENCH_DIR/rust/Cargo.lock" "$BENCH_DIR/rust/src" "$OUT_DIR/rust-proj/"
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release --locked --quiet \
  --manifest-path "$OUT_DIR/rust-proj/Cargo.toml"
cp "$OUT_DIR/rust-target/release/http-client-bench-rust" "$BIN_DIR/rust_hyper_bench"

P="$BIN_DIR/pion_http_client_bench"
R="$BIN_DIR/rust_hyper_bench"
for mode in h1 h2; do
  if [ "$mode" = h1 ]; then
    title="HTTP/1.1 keep-alive pooled round trips ($N sequential requests, one connection)"
  else
    title="HTTP/2 multiplexed dispatch ($N requests, 100 concurrent streams, one connection)"
  fi
  echo ""
  echo "=== $title ==="
  python3 "$ROOT_DIR/scripts/bench_compare.py" --warmup 1 --rounds "$ROUNDS" --ops "$N" \
    --title "$title" --baseline rust_hyper \
    --impl "pion_http_client=$P $mode $N" \
    --impl "rust_hyper=$R $mode $N" \
    --md-out "$OUT_DIR/bench_$mode.md" --json-out "$OUT_DIR/bench_$mode.json"
done
