#!/bin/sh
# Compare sha3 and mlkem768 with the Go standard library on the same host.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
out=${1:-$(mktemp -d)}
mkdir -p "$out"
out=$(cd "$out" && pwd)
pion=${PIONC:-pionc}

for package in sha3 mlkem768; do
  case "$package" in
    sha3) ops=33; bytes=34603008; title="32 SHA3-256 digests of 1 MiB plus a 1 MiB SHAKE256 squeeze" ;;
    mlkem768) ops=1000; bytes=0; title="1,000 ML-KEM-768 KeyGen + Decaps rounds" ;;
  esac
  bench="$root/packages/$package/bench"
  "$pion" build --release -o "$out/$package-pion" "$bench/pion"
  (cd "$bench/go" && go build -mod=readonly -trimpath -o "$out/$package-go" .)
  if [ "$bytes" -gt 0 ]; then extra="--bytes $bytes"; else extra=""; fi
  # shellcheck disable=SC2086
  python3 "$root/scripts/bench_compare.py" --title "$title" \
    --impl "pion='$out/$package-pion'" --impl "go='$out/$package-go'" --baseline go \
    --warmup 1 --rounds 5 --ops "$ops" $extra --md-out "$out/$package.md" --json-out "$out/$package.json"
done
