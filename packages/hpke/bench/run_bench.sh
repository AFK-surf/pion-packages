#!/bin/sh
# Compare hpke with Go's crypto/hpke (Go 1.26+) on the same host. Build artifacts
# go to $1 (default: a temporary directory).
set -eu
dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
out=${1:-$(mktemp -d)}
mkdir -p "$out"
out=$(cd "$out" && pwd)
"${PIONC:-pionc}" build --release -o "$out/hpke-pion" "$dir/pion"
(cd "$dir/go" && go build -trimpath -o "$out/hpke-go" .)
run() {
  python3 "$dir/../../../scripts/bench_compare.py" --title "$2" --baseline go --warmup 1 --rounds 5 \
    --impl "pion='$out/hpke-pion' $1" --impl "go='$out/hpke-go' $1" --md-out "$out/$1.md" --json-out "$out/$1.json" $3
}
run setup "300 X25519 sender and recipient setups, one 512-byte AES-128-GCM message each" "--ops 300"
run bulk "2,048 sealed and opened 16 KiB AES-128-GCM messages" "--ops 2048 --bytes 33554432"
