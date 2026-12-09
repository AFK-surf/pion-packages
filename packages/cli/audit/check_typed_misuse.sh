#!/bin/sh
# Typed keys catch misuse at compile time: `pionc check` must reject audit/typed_misuse with
# one diagnostic on the misspelled key (line 15) and one on the wrong key kind (line 16).
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
out=$(pionc check --json "$HERE/typed_misuse" || true)
printf '%s\n' "$out"
printf '%s' "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
lines = sorted(x["line"] for x in d["diagnostics"])
assert not d["ok"], "misuse compiled"
assert 15 in lines and 16 in lines, "expected diagnostics on lines 15 and 16, got %r" % lines
print("PASS typed misuse rejected at compile time:", ", ".join("%s:%s %s" % (x["line"], x["code"], x["message"]) for x in d["diagnostics"]))
'
# Legacy string ids: an undefined id aborts deterministically with clap's message.
bin=$(mktemp "${TMPDIR:-/tmp}/cli-undef.XXXXXX")
trap 'rm -f "$bin"' EXIT
pionc build -o "$bin" "$HERE/undefined_id" >/dev/null
set +e
run=$("$bin" 2>&1)
code=$?
set -e
printf '%s\n' "$run"
case "$run" in
  *"defined: x"*"mismatch between definition and access: argument id 'outptu' is not defined"*)
    [ "$code" -ne 0 ] && echo "PASS undefined id aborts (exit $code)" || { echo "FAIL exit 0"; exit 1; } ;;
  *) echo "FAIL unexpected output"; exit 1 ;;
esac
