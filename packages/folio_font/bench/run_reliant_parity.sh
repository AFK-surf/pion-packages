#!/bin/sh
# Compares the outlines of fonts that need their TrueType instructions, bit for bit, with hayro 0.9.0's font stack.
#
#   PIONC=... sh run_reliant_parity.sh <out-dir> <mutants> <generated> <seed> <font|directory>...
#
# <out-dir> must be new or empty. make_reliant.py turns the instructed fonts among the given ones (a directory counts
# with its files, such as `fonts` of run_hint_parity.sh) into such fonts, with several units per em, <mutants> mutants
# and <generated> sets of new programs each. The reference is the oracle built for wasm32 +simd128; its native build,
# the native build of folio_font and, with PION_WASM_RT, the wasm32 build of folio_font must agree with it. Prints how many outlines the instructions change, too, against the same fonts under
# an ordinary name. HINT_MAX_GLYPHS limits the glyphs per font (default 300, 0: all), HINT_JOBS the processes,
# RELIANT_MAX_SIZE the fonts that get mutants (bytes). Exits non-zero on any difference.
set -eu
OUT=$1; MUTANTS=$2; GENERATED=$3; SEED=$4; shift 4
HERE=$(cd "$(dirname "$0")" && pwd)
MAX=${HINT_MAX_GLYPHS:-300}
JOBS=${HINT_JOBS:-$(getconf _NPROCESSORS_ONLN)}
# Nothing of the caller's is ever deleted or mixed with the results: only a new or empty directory will do.
if [ -e "$OUT" ] || [ -L "$OUT" ]; then
  [ -d "$OUT" ] || { echo "$0: not a directory: $OUT" >&2; exit 2; }
  entries=$(ls -A "$OUT")
  [ -z "$entries" ] || { echo "$0: not empty: $OUT" >&2; exit 2; }
fi
mkdir -p "$OUT/rust-wasm32" "$OUT/rust-native" "$OUT/folio-native" "$OUT/plain-native"
OUT=$(cd "$OUT" && pwd)
export PYTHONDONTWRITEBYTECODE=1 LC_ALL=C
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$OUT/target}"

cargo build -q --locked --release -j "$JOBS" --manifest-path "$HERE/hint-oracle/Cargo.toml"
RUSTFLAGS="-Ctarget-feature=+simd128" cargo build -q --locked --release -j "$JOBS" --lib --target wasm32-unknown-unknown \
  --manifest-path "$HERE/hint-oracle/Cargo.toml"
ORACLE=$CARGO_TARGET_DIR/release/folio-hint-oracle
ORACLE_WASM=$CARGO_TARGET_DIR/wasm32-unknown-unknown/release/folio_hint_oracle.wasm
"$PIONC" build --release -o "$OUT/folio-hint-dump" "$HERE/hint_dump"

find -L "$@" -type f | sort > "$OUT/inputs"
python3 "$HERE/make_reliant.py" "$OUT/fonts" "$OUT/inputs" --plain "$OUT/plain" \
  --mutants "$MUTANTS" --generated "$GENERATED" --seed "$SEED" --max-size "${RELIANT_MAX_SIZE:-1048576}"

each() { dir=$1; shift; find "$OUT/$dir" -type f -print0 | sort -z | xargs -0 -n 16 -P "$JOBS" "$@"; }
each fonts node "$HERE/run_oracle.mjs" "$ORACLE_WASM" "$OUT/rust-wasm32" "$MAX"
each fonts "$ORACLE" dump "$OUT/rust-native" "$MAX"
each fonts "$OUT/folio-hint-dump" dump "$OUT/folio-native" "$MAX"
# The plain fonts are automatically hinted at 15 sizes as well, so this takes the longest.
each plain "$ORACLE" dump "$OUT/plain-native" "$MAX"
set -- rust-native folio-native
if [ -n "${PION_WASM_RT:-}" ]; then
  mkdir -p "$OUT/folio-wasm32"
  "$PIONC" build --release --target wasm32 -o "$OUT/folio-hint-dump.wasm" "$HERE/hint_dump"
  each fonts node "$PION_WASM_RT" "$OUT/folio-hint-dump.wasm" dump "$OUT/folio-wasm32" "$MAX"
  set -- "$@" folio-wasm32
fi
python3 - "$OUT" << 'PY'
import os, sys
out = sys.argv[1]
totals = {}
for name in sorted(os.listdir(out + "/rust-wasm32")):
    kind = name.split(".")[-3].split("-")[0]
    stats = totals.setdefault(kind, dict.fromkeys(["fonts", "glyphs", "changed", "emptied"], 0))
    stats["fonts"] += 1
    hinted, plain = (open("%s/%s/%s" % (out, d, name)).read().splitlines()[1:] for d in ("rust-wasm32", "plain-native"))
    if len(hinted) != len(plain):
        sys.exit("%s: %d glyphs, %d under an ordinary name" % (name, len(hinted), len(plain)))
    for a, b in zip(hinted, plain):
        a, b = a.split("\t")[-1], b.split("\t")[-1]
        stats["glyphs"] += 1
        stats["changed"] += a != b and not a.startswith("0:")
        stats["emptied"] += a != b and a.startswith("0:")
print("outlines changed by instructions, and emptied by a failed setup")
for kind, stats in totals.items():
    print("  %-5s %s" % (kind, " ".join("%s=%d" % item for item in stats.items())))
PY
python3 "$HERE/compare_hints.py" --max "$MAX" "$OUT" rust-wasm32 "$@"
