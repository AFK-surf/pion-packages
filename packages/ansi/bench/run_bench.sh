#!/bin/sh
# Head-to-head benchmark for packages/ansi: Pion (--release) vs Node
# (strip-ansi 7.2.0, string-width 9.0.0, cli-truncate 6.2.0, wrap-ansi 10.0.2)
# vs Rust `console` 0.16.1 (--release, LTO; no wrapper, so no `wrap` row).
# Same 1 MiB colored-log corpus; stdout SHA-256 must match.
#   PIONC=/path/to/pionc sh packages/ansi/bench/run_bench.sh
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

python3 "$DIR/gen_corpus.py" "$TMP/corpus.txt"
"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
cp "$DIR/node/package.json" "$DIR/node/bench.mjs" "$TMP/"
(cd "$TMP" && npm install --no-audit --no-fund --silent >/dev/null)
CARGO_TARGET_DIR="$TMP/rust-target" cargo build -q --release --manifest-path "$DIR/rust/Cargo.toml"
cp "$TMP/rust-target/release/ansi_rust_bench" "$TMP/rust"
BYTES=$(wc -c < "$TMP/corpus.txt" | tr -d ' ')

for spec in strip:20 width:20 truncate:10 wrap:5; do
  work=${spec%%:*}
  iters=${spec#*:}
  rust=""
  if [ "$work" != wrap ]; then
    rust="--impl rust=$TMP/rust $work $TMP/corpus.txt $iters"
  fi
  # shellcheck disable=SC2086
  python3 "$ROOT/scripts/bench_compare.py" \
    --title "ansi $work (1 MiB colored log corpus x$iters)" \
    --impl "node=node $TMP/bench.mjs $work $TMP/corpus.txt $iters" \
    ${rust:+"--impl"} ${rust:+"rust=$TMP/rust $work $TMP/corpus.txt $iters"} \
    --impl "pion=$TMP/pion $work $TMP/corpus.txt $iters" \
    --baseline node --warmup 1 --rounds 5 --bytes $((BYTES * iters))
done
