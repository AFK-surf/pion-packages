#!/bin/sh
# Native ELF and Wasm32 sizes against a release hello world: the full-table probe
# calls to_pinyin_string and the basic probe calls to_pinyin_string_basic.
# Requires Linux with GNU size (-A) and strip.
set -eu

PROBE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PIONC="${PIONC:-pionc}"
OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT
mkdir -p "$OUT/hello/src"
cat > "$OUT/hello/pion.toml" <<'TOML'
[package]
name = "size_probe_hello"
version = "0.1.0"
TOML
cat > "$OUT/hello/src/main.pion" <<'PION'
pub fn main(w : World) -> Int {
  let args = world_args(w)
  let name = if args.length() > 1 { args[1] } else { "北京" }
  io_println(w, name)
  0
}
PION

measure() {
  label=$1
  "$PIONC" build --release -o "$OUT/$label.native" "$2"
  "$PIONC" build --release --target wasm32 -o "$OUT/$label.wasm" "$2"
  native=$(wc -c < "$OUT/$label.native")
  strip -o "$OUT/$label.stripped" "$OUT/$label.native"
  stripped=$(wc -c < "$OUT/$label.stripped")
  rodata=$(size -A "$OUT/$label.native" | awk '$1 ~ /^\.rodata/ { total += $2 } END { print total+0 }')
  wasm=$(wc -c < "$OUT/$label.wasm")
  wasm_gzip=$(gzip -9n < "$OUT/$label.wasm" | wc -c)
  printf '%s native=%s stripped=%s rodata=%s wasm=%s wasm_gzip=%s\n' "$label" "$native" "$stripped" "$rodata" "$wasm" "$wasm_gzip"
}

measure hello "$OUT/hello"
measure probe "$PROBE"
measure basic "$PROBE/basic"
