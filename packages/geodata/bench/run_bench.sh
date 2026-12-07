#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../../.." && pwd)
PIONC="${PIONC:-pionc}"
TMP=$(mktemp -d "${TMPDIR:-/tmp}/geodata-bench.XXXXXX")
trap 'rm -rf "$TMP"' EXIT

python3 "$ROOT/packages/geodata/bench/gen_pack.py" "$TMP/pack.tgeo"
PACK_BYTES=$(wc -c < "$TMP/pack.tgeo" | tr -d ' ')
echo "Generated benchmark pack: $PACK_BYTES bytes"

"$PIONC" build --release -o "$TMP/bench_pion" "$ROOT/packages/geodata/bench/pion"
(cd "$ROOT/packages/geodata/bench/go" && go build -o "$TMP/bench_go" .)

export GEODATA_PACK="$TMP/pack.tgeo"
python3 "$ROOT/scripts/bench_compare.py" \
  --title "geodata v0.1.0 (25x GeoPack::open + 400k lookup_v4 + 40x extract_geosite_spec)" \
  --warmup 1 \
  --rounds 5 \
  --ops 400065 \
  --baseline go \
  --impl "pion=$TMP/bench_pion" \
  --impl "go=$TMP/bench_go"
