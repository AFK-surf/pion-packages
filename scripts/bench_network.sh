#!/bin/sh
# Compare the network packages with their Go references on the same host.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
out=${1:-$(mktemp -d)}
mkdir -p "$out"
out=$(cd "$out" && pwd)
pion=${PIONC:-pionc}

for package in netaddr noise wireguard; do
  case "$package" in
    netaddr) ops=400000; title="Dual-stack CIDR parse, mask and format" ;;
    noise) ops=1000; title="Noise IK and IKpsk2 handshake round trips" ;;
    wireguard) ops=60000; title="WireGuard 1200-byte in-place transport round trips" ;;
  esac
  bench="$root/packages/$package/bench"
  "$pion" build --release -o "$out/$package-pion" "$bench/pion"
  (cd "$bench/go" && go build -mod=readonly -trimpath -o "$out/$package-go" .)
  python3 "$root/scripts/bench_compare.py" --title "$title" \
    --impl "pion='$out/$package-pion'" --impl "go='$out/$package-go'" --baseline go \
    --warmup 1 --rounds 5 --ops "$ops" --md-out "$out/$package.md" --json-out "$out/$package.json"
done
