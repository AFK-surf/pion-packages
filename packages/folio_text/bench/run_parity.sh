#!/bin/sh
# Builds both text dumps and compares them on the self-made files, hayro's own custom test PDFs (pinned commit)
# and whatever extra PDFs are given. Usage: PIONC=... sh run_parity.sh <out-dir> [pdf...]
# Exits with compare_text.py's status: non-zero on any difference not listed in parity_expected.txt.
set -eu
OUT=$1; shift
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../.." && pwd)
mkdir -p "$OUT"
CARGO_TARGET_DIR="$OUT/target" cargo build --release --manifest-path "$HERE/hayro-text-oracle/Cargo.toml" >"$OUT/cargo.log" 2>&1 || { tail -30 "$OUT/cargo.log"; exit 1; }
"$PIONC" build --release -o "$OUT/folio-text-dump" "$HERE/dump"
if [ ! -d "$OUT/hayro" ]; then
  git clone -q --filter=blob:none https://github.com/LaurenzV/hayro "$OUT/hayro"
  git -C "$OUT/hayro" checkout -q 3f3825c3e50bb41ed6ec6c3f4b6007978bd13def
fi
python3 "$HERE/compare_text.py" --oracle "$OUT/target/release/hayro-text-oracle" --folio "$OUT/folio-text-dump" \
  --json "$OUT/parity.json" "$ROOT"/packages/folio/bench/corpus/selfmade/*.pdf "$OUT"/hayro/tests/pdfs/custom/*.pdf "$@" > "$OUT/parity.log" 2>&1 && rc=0 || rc=$?
tail -40 "$OUT/parity.log"
exit "$rc"
