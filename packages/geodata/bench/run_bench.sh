#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../../.." && pwd)
PIONC="${PIONC:-pionc}"
TMP=$(mktemp -d "${TMPDIR:-/tmp}/geodata-bench.XXXXXX")
trap 'rm -rf "$TMP"' EXIT

python3 "$ROOT/packages/geodata/bench/gen_pack.py" "$TMP/pack.tgeo" "$TMP/pack.tasn"
TGEO_BYTES=$(wc -c < "$TMP/pack.tgeo" | tr -d ' ')
TASN_BYTES=$(wc -c < "$TMP/pack.tasn" | tr -d ' ')
echo "Generated benchmark packs: pack.tgeo=$TGEO_BYTES bytes, pack.tasn=$TASN_BYTES bytes"

"$PIONC" build --release -o "$TMP/bench_pion" "$ROOT/packages/geodata/bench/pion"
(cd "$ROOT/packages/geodata/bench/go" && go build -o "$TMP/bench_go" .)

export GEODATA_PACK="$TMP/pack.tgeo"
export GEODATA_ASN_PACK="$TMP/pack.tasn"

run_case() {
  mode="$1"
  title="$2"
  ops="$3"
  echo ""
  echo "=== $title ==="
  GEODATA_MODE="$mode" python3 "$ROOT/scripts/bench_compare.py" \
    --title "$title" \
    --warmup 1 \
    --rounds 5 \
    --ops "$ops" \
    --baseline go \
    --impl "pion=$TMP/bench_pion" \
    --impl "go=$TMP/bench_go"
}

run_case combined "geodata v0.2.0 combined (25x GeoPack::open + 400k lookup_v4 + 40x extract_geosite_spec)" 400065
run_case open_geoip_verified "geodata v0.2.0 GeoPack::open_geoip_borrowed(verify_digest=true) x 100" 100
run_case open_geoip_unverified "geodata v0.2.0 GeoPack::open_geoip_borrowed(verify_digest=false) x 500" 500
run_case reverse_lookup_v4 "geodata v0.2.0 GeoPack::reverse_lookup_v4(alpha2_only=true) x 200k" 200000
run_case reverse_lookup_v6 "geodata v0.2.0 GeoPack::reverse_lookup_v6(alpha2_only=true) x 200k" 200000
run_case asn_open_verified "geodata v0.2.0 AsnPack::open_borrowed(verify_digest=true) x 100" 100
run_case asn_open_unverified "geodata v0.2.0 AsnPack::open_borrowed(verify_digest=false) x 500" 500
run_case asn_lookup_v4 "geodata v0.2.0 AsnPack::lookup_v4 x 500k" 500000
run_case asn_lookup_v6 "geodata v0.2.0 AsnPack::lookup_v6 x 500k" 500000
