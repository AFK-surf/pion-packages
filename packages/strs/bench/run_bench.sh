#!/bin/sh
# Head-to-head benchmark for packages/strs: Pion (--release) vs Go 1.27 `strings`
# vs Rust std `str` (--release, LTO). Same corpus, stdout SHA-256 must match.
#   PIONC=/path/to/pionc sh packages/strs/bench/run_bench.sh
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

python3 "$DIR/gen_corpus.py" "$TMP/corpus.txt"
"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
(cd "$DIR/go" && go build -trimpath -o "$TMP/go" .)
CARGO_TARGET_DIR="$TMP/rust-target" cargo build -q --release --manifest-path "$DIR/rust/Cargo.toml"
cp "$TMP/rust-target/release/strs_rust_bench" "$TMP/rust"
BYTES=$(wc -c < "$TMP/corpus.txt" | tr -d ' ')

for spec in to_lower:20 fields:20 lines:40 split_n:40; do
  work=${spec%%:*}
  iters=${spec#*:}
  python3 "$ROOT/scripts/bench_compare.py" \
    --title "strs $work (1 MiB mixed-script corpus x$iters)" \
    --impl "go=$TMP/go $work $TMP/corpus.txt $iters" \
    --impl "rust=$TMP/rust $work $TMP/corpus.txt $iters" \
    --impl "pion=$TMP/pion $work $TMP/corpus.txt $iters" \
    --baseline go --warmup 1 --rounds 5 --bytes $((BYTES * iters))
done
