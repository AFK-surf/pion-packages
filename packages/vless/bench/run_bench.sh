#!/bin/sh
set -eu

bench_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root_dir=$(CDPATH= cd -- "$bench_dir/../../.." && pwd)
package=$(basename "$(dirname "$bench_dir")")
out_dir=${OUT_DIR:-$(mktemp -d)}
rounds=${ROUNDS:-40000}
mkdir -p "$out_dir"
out_dir=$(CDPATH= cd -- "$out_dir" && pwd)

"${PIONC:-pionc}" build --release -o "$out_dir/pion" "$bench_dir/pion"
(cd "$bench_dir/go" && go build -mod=readonly -trimpath -o "$out_dir/go" .)

python3 "$bench_dir/domain_vectors.py" "$out_dir/pion" "$out_dir/go" "$out_dir/domains.hex"

"$out_dir/pion" emit > "$out_dir/pion.hex"
"$out_dir/go" emit > "$out_dir/go.hex"
"$out_dir/pion" check "$out_dir/go.hex" > "$out_dir/from-go.hex"
"$out_dir/go" check "$out_dir/pion.hex" > "$out_dir/from-pion.hex"
cmp "$out_dir/pion.hex" "$out_dir/go.hex"
cmp "$out_dir/go.hex" "$out_dir/from-go.hex"
cmp "$out_dir/pion.hex" "$out_dir/from-pion.hex"
printf 'Cross-decode corpus SHA-256: '
python3 -c 'import hashlib, pathlib, sys; print(hashlib.sha256(pathlib.Path(sys.argv[1]).read_bytes()).hexdigest())' "$out_dir/go.hex"
records=$(awk 'END { print NR }' "$out_dir/go.hex")
bytes=$(awk '{ n += length($0) / 2 } END { print n }' "$out_dir/go.hex")
python3 "$root_dir/scripts/bench_compare.py" \
  --title "$package wire roundtrips" \
  --impl "pion='$out_dir/pion' bench '$out_dir/go.hex' $rounds" \
  --impl "go='$out_dir/go' bench '$out_dir/go.hex' $rounds" \
  --baseline go --warmup 1 --rounds 5 \
  --ops "$((records * rounds))" --bytes "$((bytes * rounds))" \
  --json-out "$out_dir/results.json" --md-out "$out_dir/results.md"
