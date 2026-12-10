#!/bin/sh
# Build the import-free ABI v1 module with Binaryen -Oz.
set -eu
if [ "$#" -ne 1 ]; then
  echo "usage: build.sh OUTPUT_DIRECTORY" >&2
  exit 2
fi
root=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
mkdir -p "$1"
out=$(CDPATH='' cd -- "$1" && pwd)
if [ -d "$out/pdf-worker.wasm" ]; then
  echo "build.sh: $out/pdf-worker.wasm is a directory" >&2
  exit 1
fi
tmp=$(mktemp -d "$out/.pdf-worker.XXXXXX")
trap 'rm -f "$tmp/unoptimized.wasm" "$tmp/pdf-worker.wasm"; rmdir "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
PION_NO_WASM_OPT=1 "${PIONC:-pionc}" build --release --target wasm32 --wasm-plugin -o "$tmp/unoptimized.wasm" "$root"
# Keep large single-caller functions separate so opening a PDF does not compile
# render code. Binaryen can still inline small helpers and shared functions.
"${PION_WASM_OPT:-wasm-opt}" --one-caller-inline-max-function-size=80 -Oz --skip-pass=memory-packing --strip-debug --strip-producers \
  --enable-bulk-memory --enable-nontrapping-float-to-int \
  --enable-sign-ext --enable-mutable-globals --enable-simd \
  "$tmp/unoptimized.wasm" -o "$tmp/pdf-worker.wasm"
mv -f "$tmp/pdf-worker.wasm" "$out/pdf-worker.wasm"
