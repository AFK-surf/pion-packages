#!/bin/sh
# Red-stage gate for the W0 stub packages.
# Usage: PIONC=/path/to/pionc sh scripts/check_folio_red.sh
#
# Runs `pionc test --json` on every packages/*/red and exits 0 only when every red package compiles, has at least
# one test, and every one of its tests fails. A red test that passes means the stub grew an implementation: move
# that test into its package.
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PIONC_BIN="${PIONC:-pionc}"
OUT=$(mktemp -d "${TMPDIR:-/tmp}/folio-red.XXXXXX")
trap 'rm -rf "$OUT"' EXIT HUP INT TERM

cd "$ROOT_DIR"
for dir in packages/*/red; do
  [ -f "$dir/pion.toml" ] || continue
  name=$(basename "$(dirname "$dir")")
  "$PIONC_BIN" check --json "$dir" > "$OUT/$name.check.json" 2> "$OUT/$name.check.err" || true
  "$PIONC_BIN" test --json "$dir" > "$OUT/$name.test.json" 2> "$OUT/$name.test.err" || true
done

python3 - "$OUT" <<'PY'
import glob, json, os, sys

out = sys.argv[1]
packages = tests = failed = 0
bad = []
for path in sorted(glob.glob(os.path.join(out, "*.test.json"))):
    name = os.path.basename(path)[: -len(".test.json")]
    packages += 1
    try:
        check = json.load(open(os.path.join(out, name + ".check.json")))
        report = json.load(open(path))
    except ValueError:
        bad.append("%s: pionc did not produce a JSON report" % name)
        continue
    if not check.get("ok") or check.get("diagnostics"):
        bad.append("%s: pionc check reported diagnostics" % name)
        continue
    cases = report.get("tests", [])
    if not cases or report.get("total") != len(cases):
        bad.append("%s: no tests ran (the red package did not compile)" % name)
        continue
    tests += len(cases)
    for case in cases:
        if case.get("ok") is True:
            bad.append("%s: red test passes: %s" % (name, case.get("name")))
        else:
            failed += 1
for line in bad:
    print("FAIL %s" % line)
print("red packages=%d tests=%d failed=%d" % (packages, tests, failed))
sys.exit(0 if packages > 0 and not bad and tests == failed else 1)
PY
