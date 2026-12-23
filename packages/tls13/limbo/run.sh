#!/bin/sh
# Fetch pinned C2SP/x509-limbo (never committed to git), verify SHA-256,
# build the pure-Pion runner into a temporary directory, and run it.
set -eu

LIMBO_REV="5a527272010712a5f27ba70eaacb3cc3e72f30cd"
LIMBO_SHA256="5251fb2c621b3d3e46fb2ed618ee4a93097751479eb2d234306d487d99fac540"
LIMBO_URL="https://raw.githubusercontent.com/C2SP/x509-limbo/${LIMBO_REV}/limbo.json"

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
CACHE_BASE="${PION_CACHE_DIR:-${XDG_CACHE_HOME:-${HOME}/.cache}}"
LIMBO_DIR="${X509_LIMBO_CACHE_DIR:-${CACHE_BASE}/x509-limbo}"
LIMBO_FILE="${X509_LIMBO_FILE:-${LIMBO_DIR}/limbo-${LIMBO_REV}.json}"

PIONC_BIN="${PIONC:-}"
if [ -z "$PIONC_BIN" ]; then
  if command -v pionc >/dev/null 2>&1; then
    PIONC_BIN=$(command -v pionc)
  elif [ -x "${HOME:-}/.pion/bin/pionc" ]; then
    PIONC_BIN="${HOME}/.pion/bin/pionc"
  fi
fi
if [ -z "$PIONC_BIN" ] || [ ! -x "$PIONC_BIN" ]; then
  echo "error: pionc not found (set PIONC or add pionc to PATH)" >&2
  exit 2
fi

check_sha256() {
  file=$1
  want=$2
  if command -v sha256sum >/dev/null 2>&1; then
    printf '%s  %s\n' "$want" "$file" | sha256sum -c - >/dev/null 2>&1
  elif command -v shasum >/dev/null 2>&1; then
    printf '%s  %s\n' "$want" "$file" | shasum -a 256 -c - >/dev/null 2>&1
  else
    echo "error: need sha256sum or shasum" >&2
    exit 2
  fi
}

TMP_FILE=""
BUILD_DIR=""
cleanup() {
  if [ -n "$TMP_FILE" ]; then
    rm -f "$TMP_FILE"
  fi
  if [ -n "$BUILD_DIR" ]; then
    rm -rf "$BUILD_DIR"
  fi
}
trap cleanup EXIT

if [ ! -f "$LIMBO_FILE" ] || ! check_sha256 "$LIMBO_FILE" "$LIMBO_SHA256"; then
  mkdir -p "$LIMBO_DIR"
  TMP_FILE=$(mktemp "${LIMBO_DIR}/limbo.XXXXXX")
  echo "Downloading C2SP/x509-limbo@${LIMBO_REV}..." >&2
  curl -fsSL --connect-timeout 15 --retry 3 --retry-all-errors --max-time 60 \
    "$LIMBO_URL" -o "$TMP_FILE"
  if ! check_sha256 "$TMP_FILE" "$LIMBO_SHA256"; then
    echo "error: SHA-256 verification failed for downloaded limbo.json" >&2
    exit 2
  fi
  mv -f "$TMP_FILE" "$LIMBO_FILE"
  TMP_FILE=""
fi

BUILD_DIR=$(mktemp -d "${TMPDIR:-/tmp}/tls13-limbo.XXXXXX")
BIN="${BUILD_DIR}/tls13_limbo"

"$PIONC_BIN" build --release -o "$BIN" "$SCRIPT_DIR"
"$BIN" "$LIMBO_FILE" "$@"
