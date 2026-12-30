#!/bin/sh
# Build the example and run pty_check.py against it. Needs a pionc whose standard
# library is reachable (`term`, `os` are `{ std = true }` dependencies) and Python 3.
#   PIONC=/path/to/pionc sh packages/prompt/example/pty_check.sh
set -eu
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
"$PIONC" build -o "$TMP/prompt_example" "$DIR"
python3 "$DIR/pty_check.py" "$TMP/prompt_example"
