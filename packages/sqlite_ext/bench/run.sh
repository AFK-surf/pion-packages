#!/bin/sh
set -eu

bench=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
repo=$(CDPATH='' cd -- "$bench/../../.." && pwd)
pionc=${PIONC:-pionc}
cache=${SQLITE_CACHE_DIR:-$HOME/.cache/pion-sqlite/sqlite-amalgamation-3550000}
build=$(mktemp -d "${TMPDIR:-/tmp}/sqlite-ext-bench.XXXXXXXX")
trap 'rm -f "$build/oracle" "$build/sqlite" "$build/pion"; rmdir "$build"' EXIT

"$repo/tools/sqlite_oracle/build.sh" "$build/oracle" > /dev/null
"${CC:-cc}" -O2 -I"$cache" -DSQLITE_ENABLE_FTS5 -DSQLITE_ENABLE_RTREE -DSQLITE_DQS=0 \
  "$bench/sqlite.c" "$cache/sqlite3.c" -lm -lpthread -ldl -o "$build/sqlite"
"$pionc" build --release -o "$build/pion" "$bench/pion"
python3 "$repo/scripts/bench_compare.py" --impl "sql3=$build/sqlite" --impl "pion=$build/pion" \
  --baseline sql3 --warmup 1 --rounds 5 --ops 15830 --title "SQLite extension mixed workload" "$@"
