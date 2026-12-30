#!/usr/bin/env sh
set -eu

# Build the native C libsqlite3 test oracle binary outside the git worktree.
# Pins official SQLite 3.55.0 amalgamation (includes WAL reset fix from 3.51.3+).
# Portable across Linux and macOS (uses python3 hashlib, atomic extraction, keyed .o cache).

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
SQLITE_VER="3550000"
SQLITE_YEAR="2026"
SQLITE_URL="https://sqlite.org/${SQLITE_YEAR}/sqlite-amalgamation-${SQLITE_VER}.zip"
SQLITE_C_SHA256="d16663a4682aed21b2e595c68d94758b94c1efba655636093cf18f12b4c1df5a"
SQLITE_H_SHA256="40f64c4288bb9ec835d5f8926bfcbb610e715af625d4041a4d82beaaa3945ed6"

CACHE_DIR="${SQLITE_CACHE_DIR:-$HOME/.cache/pion-sqlite/sqlite-amalgamation-${SQLITE_VER}}"
OUT_BIN="${1:-${TMPDIR:-/tmp}/sqlite_oracle_${SQLITE_VER}}"
CC="${CC:-cc}"

sha256_file() {
    python3 - "$1" <<'PY'
import hashlib, sys
h = hashlib.sha256()
with open(sys.argv[1], "rb") as f:
    for chunk in iter(lambda: f.read(1 << 20), b""):
        h.update(chunk)
print(h.hexdigest())
PY
}

mkdir -p "$CACHE_DIR"
if [ ! -f "$CACHE_DIR/sqlite3.c" ] || [ ! -f "$CACHE_DIR/sqlite3.h" ]; then
    echo "Downloading SQLite amalgamation ${SQLITE_VER}..." >&2
    TMP_ZIP="$CACHE_DIR/sqlite.zip.$$"
    TMP_C="$CACHE_DIR/sqlite3.c.$$.tmp"
    TMP_H="$CACHE_DIR/sqlite3.h.$$.tmp"
    trap 'rm -f "$TMP_ZIP" "$TMP_C" "$TMP_H"' EXIT
    curl -fsSL "$SQLITE_URL" -o "$TMP_ZIP"
    python3 - "$TMP_ZIP" "$TMP_C" "$TMP_H" <<'PY'
import os, sys, zipfile
zpath, out_c, out_h = sys.argv[1], sys.argv[2], sys.argv[3]
targets = {"sqlite3.c": out_c, "sqlite3.h": out_h}
found = set()
with zipfile.ZipFile(zpath) as zf:
    for info in zf.infolist():
        base = os.path.basename(info.filename)
        if base in targets:
            with zf.open(info) as src, open(targets[base], "wb") as dst:
                dst.write(src.read())
            found.add(base)
if found != set(targets.keys()):
    raise SystemExit(f"missing files in archive: {set(targets.keys()) - found}")
PY
    C_SHA="$(sha256_file "$TMP_C")"
    H_SHA="$(sha256_file "$TMP_H")"
    if [ "$C_SHA" != "$SQLITE_C_SHA256" ] || [ "$H_SHA" != "$SQLITE_H_SHA256" ]; then
        echo "ERROR: downloaded SQLite amalgamation SHA-256 mismatch (c=$C_SHA h=$H_SHA)" >&2
        exit 1
    fi
    mv -f "$TMP_C" "$CACHE_DIR/sqlite3.c"
    mv -f "$TMP_H" "$CACHE_DIR/sqlite3.h"
    rm -f "$TMP_ZIP"
    trap - EXIT
fi

ACTUAL_C_SHA="$(sha256_file "$CACHE_DIR/sqlite3.c")"
ACTUAL_H_SHA="$(sha256_file "$CACHE_DIR/sqlite3.h")"
if [ "$ACTUAL_C_SHA" != "$SQLITE_C_SHA256" ]; then
    echo "ERROR: sqlite3.c SHA-256 mismatch: expected $SQLITE_C_SHA256 got $ACTUAL_C_SHA" >&2
    exit 1
fi
if [ "$ACTUAL_H_SHA" != "$SQLITE_H_SHA256" ]; then
    echo "ERROR: sqlite3.h SHA-256 mismatch: expected $SQLITE_H_SHA256 got $ACTUAL_H_SHA" >&2
    exit 1
fi

SQLITE_FLAGS="-O2 -DSQLITE_THREADSAFE=1 -DSQLITE_ENABLE_FTS5 -DSQLITE_ENABLE_RTREE -DSQLITE_ENABLE_JSON1 -DSQLITE_ENABLE_DBSTAT_VTAB -DSQLITE_DQS=0"
CC_VER="$("$CC" --version 2>&1 | head -n 1 || echo unknown)"
CC_TARGET="$("$CC" -dumpmachine 2>/dev/null || uname -sm)"
OBJ_KEY="$(python3 - "$ACTUAL_C_SHA" "$ACTUAL_H_SHA" "$CC" "$CC_VER" "$CC_TARGET" "$SQLITE_FLAGS" <<'PY'
import hashlib, sys
h = hashlib.sha256("\0".join(sys.argv[1:]).encode("utf-8")).hexdigest()[:16]
print(h)
PY
)"
SQLITE_OBJ="$CACHE_DIR/sqlite3_oracle_${OBJ_KEY}.o"
if [ ! -f "$SQLITE_OBJ" ]; then
    echo "Compiling sqlite3.c (${SQLITE_VER}, key=${OBJ_KEY})..." >&2
    TMP_OBJ="${SQLITE_OBJ}.$$.tmp"
    # shellcheck disable=SC2086
    "$CC" $SQLITE_FLAGS -c "$CACHE_DIR/sqlite3.c" -o "$TMP_OBJ"
    mv -f "$TMP_OBJ" "$SQLITE_OBJ"
fi

mkdir -p "$(dirname "$OUT_BIN")"
"$CC" -O2 -Wall -Wextra -I"$CACHE_DIR" \
    "$SCRIPT_DIR/oracle_main.c" \
    "$SCRIPT_DIR/sim_fault_vfs.c" \
    "$SQLITE_OBJ" \
    -lpthread -ldl -lm \
    -o "$OUT_BIN"

echo "$OUT_BIN"
