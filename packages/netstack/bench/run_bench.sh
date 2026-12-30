#!/bin/sh
# Compare two raw-IP TCP endpoints on a loss-free virtual link.
set -eu

bench=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH= cd -- "$bench/../../.." && pwd)
out=${1:-$(mktemp -d)}
mkdir -p "$out"
out=$(cd "$out" && pwd)

# The input is the repository README as of commit f7b653e7, pinned by Git blob.
# NETSTACK_BENCH_CORPUS can name a cached copy of the same bytes.
commit=f7b653e7dd65509cd56ee07775a5babf2a252b54
blob=9e4840394576f4489f85515b8404494a8324d6e9
corpus="$out/netstack-corpus.md"
if [ -n "${NETSTACK_BENCH_CORPUS:-}" ]; then
  cp "$NETSTACK_BENCH_CORPUS" "$corpus"
elif ! GIT_NO_LAZY_FETCH=1 git -C "$root" cat-file blob "$blob" > "$corpus"; then
  rm -f "$corpus"
  echo "netstack bench: corpus blob $blob is not available locally." >&2
  echo "Run 'git fetch origin $commit && git cat-file blob $blob > FILE' and set NETSTACK_BENCH_CORPUS=FILE." >&2
  exit 1
fi
python3 - "$corpus" <<'PY'
import hashlib
import sys

size, digest = 285565, "b1c43017b23191a7c20208ee83c8ed54afaaaca1ad42ae16d94a59ffedd8dbbb"
with open(sys.argv[1], "rb") as source:
    data = source.read()
actual = hashlib.sha256(data).hexdigest()
if (len(data), actual) != (size, digest):
    sys.exit(f"netstack bench: corpus is {len(data)} bytes, SHA-256 {actual}; "
             f"expected {size} bytes, SHA-256 {digest}")
PY

"${PIONC:-pionc}" build --release -o "$out/pion-netstack" "$bench/pion_bench"
cargo build --locked --release --manifest-path "$bench/rust/Cargo.toml" --target-dir "$out/rust-cache"
bytes=$(wc -c < "$corpus")
python3 "$root/scripts/bench_compare.py" \
  --title "IPv4 TCP replay of the f7b653e7 repository README (256 repetitions, MTU 1500)" \
  --impl "pion=$out/pion-netstack $corpus" \
  --impl "smoltcp=$out/rust-cache/release/netstack-reference $corpus" \
  --baseline smoltcp --warmup 1 --rounds 5 --bytes "$((bytes * 256))" \
  --md-out "$out/netstack-bench.md" --json-out "$out/netstack-bench.json"
