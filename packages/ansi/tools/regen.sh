#!/bin/sh
# Regenerates src/vectors_*_test.pion from the upstream test suites.
#   sh tools/regen.sh <dir-with-upstream-checkouts>
# The directory must hold checkouts (with `npm install` done) of
#   chalk/ansi-regex 7e21a3e (6.6.0)   chalk/slice-ansi 9043bde (10.0.1)
#   chalk/wrap-ansi 7f07de3 (10.0.2)   sindresorhus/string-width 3082bff (9.0.0)
#   sindresorhus/cli-truncate c47518c (6.2.0)
# Each suite is run with its entry point wrapped by a recorder: every call the
# tests make is saved with upstream's result, and those become the vectors.
set -eu
TOOLS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
UP=$(CDPATH= cd -- "$1" && pwd)
cd "$UP"
mkdir -p out
sh "$TOOLS/record_calls.sh" slice-ansi slice
sh "$TOOLS/record_calls.sh" wrap-ansi wrap
sh "$TOOLS/record_calls.sh" cli-truncate truncate
sh "$TOOLS/record_calls.sh" string-width width
sh "$TOOLS/record_regex.sh"
cp "$TOOLS/group_strip.mjs" "$TOOLS/extract_vectors.mjs" .
node group_strip.mjs
node extract_vectors.mjs "$TOOLS/../src"
rm group_strip.mjs extract_vectors.mjs
