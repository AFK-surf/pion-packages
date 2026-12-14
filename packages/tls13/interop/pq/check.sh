#!/bin/sh
# Exercise the reference matrix and check native/wasm32 parity of the complete
# handshake and application traces in one executable containing both clients.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH= cd -- "$here/../../../.." && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT HUP INT TERM
openssl=$1
runtime=$2
pionc=${PIONC:-pionc}

"$openssl" version | grep '^OpenSSL 3\.5\.10 '
go version | grep 'go1\.27\.3 '
sh "$here/fixtures.sh" "$openssl" "$out/certs"
"$pionc" build -o "$out/driver" "$root/packages/quic/interop/pq/driver"
"$pionc" build --target wasm32 -o "$out/driver.wasm" "$root/packages/quic/interop/pq/driver"
nm --defined-only "$out/driver" > "$out/symbols"
test "$(grep -c ' T pion_crypto_accel_seal_fused$' "$out/symbols")" = 1
(cd "$root/packages/quic/interop/pq" && go build -mod=readonly -trimpath -o "$out/quic-go" .)
python3 "$here/run.py" --openssl "$openssl" --certs "$out/certs" --driver "$out/driver" \
  --quic-go "$out/quic-go" --wasm "$out/driver.wasm" --wasm-runtime "$runtime"
