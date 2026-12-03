#!/bin/sh
# Compare two raw-IP TCP endpoints on a loss-free virtual link.
set -eu

bench=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH= cd -- "$bench/../../.." && pwd)
out=${1:-$(mktemp -d)}
mkdir -p "$out"
out=$(cd "$out" && pwd)
corpus="$root/README.md"

"${PIONC:-pionc}" build --release -o "$out/pion-netstack" "$bench/pion_bench"
cargo build --locked --release --manifest-path "$bench/rust/Cargo.toml" --target-dir "$out/rust-cache"
bytes=$(wc -c < "$corpus")
python3 "$root/scripts/bench_compare.py" \
  --title "IPv4 TCP replay of repository README (256 repetitions, MTU 1500)" \
  --impl "pion=$out/pion-netstack $corpus" \
  --impl "smoltcp=$out/rust-cache/release/netstack-reference $corpus" \
  --baseline smoltcp --warmup 1 --rounds 5 --bytes "$((bytes * 256))" \
  --md-out "$out/netstack-bench.md" --json-out "$out/netstack-bench.json"
