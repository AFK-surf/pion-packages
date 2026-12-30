#!/bin/sh
# Head-to-head benchmark for packages/prompt: replay a raw key script through
# prompt::LineEditor (Pion --release, decoded by vt100::InputParser, every state
# rendered and diffed as an echoing terminal would) and through golang.org/x/term's
# Terminal.ReadLine (which echoes too). Both print every submitted line; stdout
# SHA-256 must match. `pion_no_render` runs the state machine without drawing (x/term
# has no such mode), to show what the full-frame redraw costs. The script comes from gen_keys.py (deterministic LCG).
#   PIONC=/path/to/pionc sh packages/prompt/bench/run_bench.sh
set -eu
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
(cd "$DIR/go" && go build -trimpath -o "$TMP/go" .)

for lines in 20000 100000; do
  python3 "$DIR/gen_keys.py" "$lines" "$TMP/keys-$lines.bin"
  bytes=$(wc -c < "$TMP/keys-$lines.bin" | tr -d ' ')
  python3 "$ROOT/scripts/bench_compare.py" \
    --title "prompt LineEditor key replay ($lines lines, $bytes bytes of keys)" \
    --impl "go=$TMP/go $TMP/keys-$lines.bin" \
    --impl "pion=$TMP/pion $TMP/keys-$lines.bin" \
    --impl "pion_no_render=$TMP/pion $TMP/keys-$lines.bin --no-render" \
    --baseline go --warmup 1 --rounds 5 --bytes "$bytes"
done
