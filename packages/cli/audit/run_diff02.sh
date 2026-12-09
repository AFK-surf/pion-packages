#!/bin/sh
# Differential of the 0.2 option combinations against Rust clap 4.5.32.
#   sh packages/cli/audit/run_diff02.sh
# Builds audit/oracle02 (needs cargo) and audit/probe02, runs every case of cases02.tsv through
# both and diffs the canonical lines. The only allowed differences are listed in
# diff02_expected.txt: this package's documented divergences (negative numbers are accepted as
# values / positionals; a repeated single-occurrence option keeps the last occurrence instead of
# clap's "cannot be used multiple times" error). Anything else fails.
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
OUT=$(mktemp -d "${TMPDIR:-/tmp}/cli-diff02.XXXXXX")
trap 'rm -rf "$OUT"' EXIT
CARGO_TARGET_DIR="$OUT/target" cargo build -q --release --manifest-path "$HERE/oracle02/Cargo.toml"
pionc build -o "$OUT/probe02" "$HERE/probe02" >/dev/null
"$OUT/target/release/cli_oracle02" "$HERE/cases02.tsv" > "$OUT/clap.txt"
"$OUT/probe02" "$HERE/cases02.tsv" > "$OUT/pion.txt"
n=$(grep -c ' => ' "$OUT/clap.txt")
if diff "$OUT/clap.txt" "$OUT/pion.txt" > "$OUT/diff.txt"; then :; fi
if diff -q "$OUT/diff.txt" "$HERE/diff02_expected.txt" >/dev/null; then
  echo "PASS $n cases match clap 4.5.32 except the $(grep -c '^<' "$OUT/diff.txt") documented divergences"
else
  echo "FAIL unexpected differences against clap 4.5.32:"
  diff "$HERE/diff02_expected.txt" "$OUT/diff.txt" || true
  exit 1
fi
