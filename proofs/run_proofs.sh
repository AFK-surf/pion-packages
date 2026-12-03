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

if grep -En '(^|[^[:alnum:]_])(sorry|admit|axiom|native_decide|bv_decide)([^[:alnum:]_]|$)' \
    WireguardNoiseProofs.lean WireguardNoiseProofs/*.lean Wireguard/FunsExternal.lean Noise/FunsExternal.lean; then
  exit 1
fi

if [[ -n ${LEAN_PACKAGES:-} ]]; then
  mkdir -p "$LEAN_PACKAGES"
  ln -s "$LEAN_PACKAGES" .lake/packages
fi
if [[ -z ${LEAN_PACKAGES:-} || ${LEAN_FETCH_CACHE:-false} == true ]]; then
  # Pull the Mathlib imports of Aeneas and their transitive dependencies.
  modules=()
  while IFS= read -r module; do modules+=("$module"); done < <(grep -RhE --include='*.lean' --exclude-dir=.lake '^((public |private )?import )(all )?Mathlib($|\.)' \
    "$aeneas_source/backends/lean" | sed -E 's/^(public |private )?import (all )?([A-Za-z0-9_.]+).*/\3/' | sort -u)
  lake exe cache get "${modules[@]}"
fi

lake_args=()
if [[ ${LEAN_USE_PINNED_ARCHIVE:-false} == true ]]; then
  # The CI workflow verifies the upstream archive and pins its source and Lean version.
  # Select Lake's source-mtime check for those dependencies. This project is always fresh.
  find "$aeneas_source/backends/lean/.lake/build" -type f -exec touch {} +
  lake_args+=(--old)
fi
time lake "${lake_args[@]}" build WireguardNoiseProofs
python3 - <<'PYEOF'
from pathlib import Path
import re

namespace = "WireguardNoiseProofs"
required = set("""
    no_double_accept fresh_accept replay_cap replay_age tai64n_transitive nonce_strict nonce_stops counter_strict counter_stops handshake_split_iff handshake_split_terminal responder_stage responder_confirm
""".split())
declaration = re.compile(
    r"^[ \t]*(?:@\[[^\]]*\]\s*)*(?:protected\s+)?(?:theorem|lemma)\s+([\w']+)",
    re.MULTILINE,
)
names = {
    name for path in Path(namespace).rglob("*.lean")
    for name in declaration.findall(path.read_text())
}
missing = required - names
if missing:
    raise SystemExit(f"Missing required theorems: {sorted(missing)}")
commands = [f"import {namespace}", *(
    f"#print axioms {namespace}.{name}" for name in sorted(names)
)]
Path("CheckAxioms.lean").write_text("\n".join(commands) + "\n")
PYEOF
lake env lean CheckAxioms.lean | tee axioms.log
python3 - <<'PYEOF'
from pathlib import Path
import re

names = {line.removeprefix("#print axioms ")
         for line in Path("CheckAxioms.lean").read_text().splitlines()[1:]}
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
if names != seen:
    raise SystemExit(f"Axiom audit coverage mismatch: {sorted(names ^ seen)}")
print(f"Axiom audit passed for {len(seen)} theorems.")
PYEOF
