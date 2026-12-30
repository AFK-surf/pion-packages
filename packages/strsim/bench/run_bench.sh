#!/bin/sh
# Head-to-head benchmark for packages/strsim: Pion (--release) vs Rust strsim
# 0.11.1 (--release, LTO). Same corpora, stdout SHA-256 must match.
#   PIONC=/path/to/pionc sh packages/strsim/bench/run_bench.sh
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

python3 "$DIR/gen_corpus.py" ascii "$TMP/ascii.txt"
python3 "$DIR/gen_corpus.py" unicode "$TMP/unicode.txt"
"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$TMP/rust-target}" cargo build -q --release --manifest-path "$DIR/rust/Cargo.toml"
cp "${CARGO_TARGET_DIR:-$TMP/rust-target}/release/strsim_rust_bench" "$TMP/rust"

for corpus in ascii unicode; do
  BYTES=$(wc -c < "$TMP/$corpus.txt" | tr -d ' ')
  for spec in levenshtein:20 damerau:5 jaro_winkler:20; do
    work=${spec%%:*}
    iters=${spec#*:}
    python3 "$ROOT/scripts/bench_compare.py" \
      --title "strsim $work ($corpus, 20k pairs x$iters)" \
      --impl "rust=$TMP/rust $work $TMP/$corpus.txt $iters" \
      --impl "pion=$TMP/pion $work $TMP/$corpus.txt $iters" \
      --baseline rust --warmup 1 --rounds 5 --bytes $((BYTES * iters))
  done
done
