#!/bin/sh
set -eu

bench=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH= cd -- "$bench/../../.." && pwd)
if [ -n "${HTML_TO_MARKDOWN_BENCH_DIR:-}" ]; then
  mkdir -p "$HTML_TO_MARKDOWN_BENCH_DIR"
  work=$(CDPATH= cd -- "$HTML_TO_MARKDOWN_BENCH_DIR" && pwd)
else
  work=$(mktemp -d "${TMPDIR:-/tmp}/html-to-markdown.XXXXXX")
  trap 'rm -rf -- "$work"' EXIT
fi
pion=${PIONC:-pionc}
"$pion" build --release -o "$work/bench_pion" "$bench/pion_bench"
CARGO_TARGET_DIR="$work/rust" cargo build --release --locked --manifest-path "$bench/rust_bench/Cargo.toml"
python3 "$bench/gen_corpus.py" "$work"

cd "$work"
for name in prose mixed; do
  input_bytes=$(wc -c < "$name.html")
  python3 "$root/scripts/bench_compare.py" \
    --title "HTML to Markdown ($name, $input_bytes bytes × 20)" \
    --impl "htmd=./rust/release/htmd_bench $name.html" \
    --impl "pion=./bench_pion $name.html" \
    --baseline htmd --warmup 1 --rounds 5 --bytes "$((input_bytes * 20))" \
    --json-out "$name.json"
done
