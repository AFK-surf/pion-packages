#!/usr/bin/env bash
if [ -z "${BASH_VERSION:-}" ]; then
  exec bash "$0" "$@"
fi
set -euo pipefail

pkg_proofs=$(cd "$(dirname "$0")" && pwd)
pkg=$(cd "$pkg_proofs/.." && pwd)
repo=$(cd "$pkg/../.." && pwd)
pionc=$(command -v "${PIONC:-pionc}")
pionc=$(cd "$(dirname "$pionc")" && pwd)/$(basename "$pionc")
pion_source=$(cd "${PION_SOURCE:?set PION_SOURCE to the pinned Pion checkout}" && pwd)
aeneas_source=$(cd "${AENEAS_SOURCE:?set AENEAS_SOURCE to the pinned Aeneas checkout}" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/.deps" "$work/.lake"
ln -s "$aeneas_source/backends/lean" "$work/.deps/aeneas"
cp -R "$pion_source/lean/PionLean" "$pion_source/lean/PionLean.lean" "$pion_source/lean/lake-manifest.json" "$work/"
cp "$repo/proofs/lean-toolchain" "$repo/proofs/MasqueProofs.lean" "$pkg_proofs/CheckAxioms.lean" "$pkg_proofs/EvalDiff.lean" "$work/"
mkdir -p "$work/Http3Proofs"
cp "$repo/proofs/Http3Proofs/Common.lean" "$repo/proofs/Http3Proofs/Capsule.lean" "$work/Http3Proofs/"
cp -R "$repo/proofs/MasqueProofs" "$work/"
cat > "$work/lakefile.lean" <<'EOF'
import Lake
open Lake DSL

require aeneas from "./.deps/aeneas"

package «pionlean» where
  leanOptions := #[⟨`weak.linter.dupNamespace, false⟩]

lean_lib PionLean
lean_lib Quic
lean_lib Http3
lean_lib Http3Proofs
lean_lib Masque
@[default_target] lean_lib MasqueProofs
EOF

"$pionc" extract-lean --out "$work" "$pkg"
cd "$work"

scan_status=0
grep -En '(^|[^[:alnum:]_])(sorry|admit|axiom|partial|partial_fixpoint|unsafe|native_decide|bv_decide)([^[:alnum:]_]|$)' \
    MasqueProofs.lean MasqueProofs/*.lean Http3Proofs/*.lean Quic/FunsExternal.lean Http3/FunsExternal.lean Masque/FunsExternal.lean || scan_status=$?
[[ $scan_status == 1 ]] || exit 1

if [[ -n ${LEAN_PACKAGES:-} ]]; then
  mkdir -p "$LEAN_PACKAGES"
  ln -s "$LEAN_PACKAGES" .lake/packages
fi

lake_args=()
if [[ ${LEAN_USE_PINNED_ARCHIVE:-false} == true ]]; then
  find "$aeneas_source/backends/lean/.lake/build" -type f -exec touch {} +
  lake_args+=(--old)
fi

lake "${lake_args[@]}" build MasqueProofs
lake env lean CheckAxioms.lean | tee axioms.log
python3 - <<'PY'
from pathlib import Path
import re

allowed = {"propext", "Classical.choice", "Quot.sound"}
text = Path("axioms.log").read_text()
for name, body in re.findall(
    r"^'([^']+)' (?:depends on axioms: \[(.*)\]|does not depend on any axioms)", text, re.MULTILINE
):
    used = {a.strip() for a in body.split(",") if a.strip()}
    bad = used - allowed
    if bad:
        raise SystemExit(f"{name} uses disallowed axioms: {sorted(bad)}")
    print(f"OK: {name} -> {sorted(used)}")
PY
lake env lean EvalDiff.lean | tee evaldiff.log
python3 - <<'PY'
from pathlib import Path
expected = [
    "enc0=Ok:len=1",
    "dec0=Ok:ctx=0,len=0",
    "ovf_ctx=Err:Varint",
    "ovf_qid=Err:Datagram",
    "h3_dec=Ok:q=0,ctx=0,len=0",
    "split_eq=true",
    "causal=Request/Request",
]
lines = Path("evaldiff.log").read_text().splitlines()
if lines != expected:
    raise SystemExit(f"EvalDiff output mismatch: got={lines!r}, expected={expected!r}")
print("EvalDiff passed:", len(lines), "checks")
PY
