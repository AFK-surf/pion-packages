#!/usr/bin/env bash
# The Lean proofs about these packages, or about those named on the command line (see build.py).
set -euo pipefail

proofs=$(cd "$(dirname "$0")" && pwd)
packages=(asn1 base64 bson cbor cel crdt cron crypto csp decimal disco dns effect email flate fts git graph hcl hpke http1 http2 http3 http_cache huffman ical jq json5 jsonpath jwt masque mime mldsa65 mlkem768 mlkem_core mqtt msgpack netaddr netstack noise protobuf qrcode quic regex resp semver sha3 ssh svg tar time tls13 url uuid wasm websocket wireguard zip)
models=("$proofs"/Models/*.lean)
if [[ ${#models[@]} != "${#packages[@]}" ]]; then
  echo "FAIL: ${#models[@]} modules in proofs/Models, ${#packages[@]} packages named here" >&2
  exit 1
fi
work=()
if [[ ${1:-} == --work ]]; then
  if (($# < 2)) || [[ -z $2 ]]; then
    echo "FAIL: --work requires a directory" >&2
    exit 2
  fi
  work=(--work "$2")
  shift 2
fi
(($#)) || set -- "${packages[@]}"
exec python3 -BI "$proofs/build.py" ${work[@]+"${work[@]}"} "$@"
