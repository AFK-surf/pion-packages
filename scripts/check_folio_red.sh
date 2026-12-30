#!/bin/sh
# Red-stage gate (AGENTS.md 1.7).
# Usage: PIONC=/path/to/pionc sh scripts/check_folio_red.sh
#
# Runs `pionc test --json` on every packages/*/red and hands the reports to scripts/folio_red_verdict.py. It exits 0
# only when every red package compiles, every red test fails, and the tests that ran are exactly the ones listed in
# scripts/folio_red_expected.txt. With no red package and an empty list it exits 0: nothing is left to check.
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PIONC_BIN="${PIONC:-pionc}"
OUT=$(mktemp -d "${TMPDIR:-/tmp}/folio-red.XXXXXX")
trap 'rm -rf "$OUT"' EXIT HUP INT TERM

cd "$ROOT_DIR"
for dir in packages/*/red; do
  [ -f "$dir/pion.toml" ] || continue
  name=$(basename "$(dirname "$dir")")
  "$PIONC_BIN" test --json "$dir" > "$OUT/$name.test.json" 2> "$OUT/$name.test.err" || true
done

python3 scripts/folio_red_verdict.py "$OUT" scripts/folio_red_expected.txt
