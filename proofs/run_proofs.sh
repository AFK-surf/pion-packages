#!/usr/bin/env bash
set -euo pipefail

proofs=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$proofs/.." && pwd)
pionc=$(command -v "${PIONC:-pionc}")
pionc=$(cd "$(dirname "$pionc")" && pwd)/$(basename "$pionc")
pion_source=$(cd "${PION_SOURCE:?set PION_SOURCE to the pinned Pion checkout}" && pwd)
aeneas_source=$(cd "${AENEAS_SOURCE:?set AENEAS_SOURCE to the pinned Aeneas checkout}" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/.deps" "$work/.lake"
ln -s "$aeneas_source/backends/lean" "$work/.deps/aeneas"
cp -R "$pion_source/lean/PionLean" "$pion_source/lean/PionLean.lean" "$pion_source/lean/lake-manifest.json" "$work/"
cp -R "$proofs/lean-toolchain" "$proofs/lakefile.lean" "$proofs/WireguardNoiseProofs.lean" "$proofs/WireguardNoiseProofs" "$work/"

"$pionc" extract-lean --pkg wireguard --out "$work" "$repo"
"$pionc" extract-lean --pkg noise --out "$work" "$repo"
cd "$work"

if grep -En '(^|[^[:alnum:]_])(sorry|admit|axiom|native_decide|bv_decide)([^[:alnum:]_]|$)'   WireguardNoiseProofs/*.lean Wireguard/FunsExternal.lean Noise/FunsExternal.lean; then
  exit 1
fi

if [[ -n ${LEAN_PACKAGES:-} ]]; then
  ln -s "$LEAN_PACKAGES" .lake/packages
else
  lake exe cache get
fi

time lake build WireguardNoiseProofs
{
  printf 'import WireguardNoiseProofs
'
  awk '/^theorem / {print "#print axioms WireguardNoiseProofs." $2}' WireguardNoiseProofs/*.lean
} > CheckAxioms.lean
lake env lean CheckAxioms.lean | tee axioms.log
python3 - <<'PYEOF'
from pathlib import Path
import re

checks = Path("CheckAxioms.lean").read_text().splitlines()[1:]
names = {check.removeprefix("#print axioms ") for check in checks}
seen = set()
allowed = {"propext", "Classical.choice", "Quot.sound"}
for line in Path("axioms.log").read_text().splitlines():
    match = re.fullmatch(r"'([^']+)' (?:depends on axioms: \[(.*)\]|does not depend on any axioms)", line)
    if match is None:
        raise SystemExit(f"Unexpected axiom report: {line}")
    name, dependencies = match.groups()
    unexpected = set(dependencies.split(", ") if dependencies else ()) - allowed
    if unexpected:
        raise SystemExit(f"{name} depends on {sorted(unexpected)}")
    seen.add(name)
if not names or seen != names:
    raise SystemExit(f"Axiom audit coverage mismatch: {sorted(names ^ seen)}")
print(f"Axiom audit passed for {len(seen)} theorems.")
PYEOF
