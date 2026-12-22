#!/bin/sh
set -eu
dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH= cd -- "$dir/../../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
python3 "$dir/gen_corpus.py" "$tmp/input.txt"
"${PIONC:-pionc}" build --release -o "$tmp/pion" "$dir/truncate_pion"
go build -trimpath -o "$tmp/go" "$dir/truncate.go"
bytes=$(wc -c < "$tmp/input.txt")
python3 "$root/scripts/bench_compare.py" \
  --title "strs UTF-8 byte truncation (mixed-script text)" \
  --impl "go=$tmp/go $tmp/input.txt" \
  --impl "pion=$tmp/pion $tmp/input.txt" \
  --baseline go --warmup 1 --rounds 5 --bytes "$bytes"
