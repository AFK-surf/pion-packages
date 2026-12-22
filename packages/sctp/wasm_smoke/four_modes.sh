#!/bin/sh
# Runs this smoke program in the four modes (native and wasm32, debug and
# release) and checks that their stdout is byte-for-byte identical.
# Usage: sh four_modes.sh   (PIONC may point at the compiler)
set -eu
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PIONC=${PIONC:-pionc}
OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT
for mode in debug release; do
  flag=""
  [ "$mode" = release ] && flag="--release"
  for target in native wasm32; do
    if [ "$target" = native ]; then
      "$PIONC" run $flag "$DIR" > "$OUT/$target-$mode.txt"
    else
      "$PIONC" run $flag --target wasm32 "$DIR" > "$OUT/$target-$mode.txt"
    fi
  done
done
sha256sum "$OUT"/*.txt | sed "s|$OUT/||"
n=$(sha256sum "$OUT"/*.txt | cut -d' ' -f1 | sort -u | wc -l)
cat "$OUT/native-release.txt"
if [ "$n" -ne 1 ]; then
  echo "FAIL: stdout differs between modes" >&2
  exit 1
fi
echo "four modes identical"
