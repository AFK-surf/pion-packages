#!/bin/sh
# Compare disco with the upstream Go implementation (tailscale.com/disco and
# x/crypto/nacl/box) on the same host. Both modes double as differential
# tests: bench_compare.py rejects any stdout difference.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
out=${1:-$(mktemp -d)}
mkdir -p "$out"
out=$(cd "$out" && pwd)
pion=${PIONC:-pionc}
bench="$root/packages/disco/bench"

"$pion" build --release -o "$out/disco-pion" "$bench/pion"
(cd "$bench/go" && go build -mod=readonly -trimpath -o "$out/disco-go" .)

for mode in codec envelope; do
  case "$mode" in
    codec) ops=200000; title="200,000-case Disco codec corpus: parse, re-encode and betterAddr" ;;
    envelope) ops=100000; title="100,000 Disco envelope seal + open pairs (NaCl box)" ;;
  esac
  python3 "$root/scripts/bench_compare.py" --title "$title" \
    --impl "pion='$out/disco-pion' $mode" --impl "go='$out/disco-go' $mode" --baseline go \
    --warmup 1 --rounds 5 --ops "$ops" --md-out "$out/disco-$mode.md" --json-out "$out/disco-$mode.json"
done
