#!/usr/bin/env bash
set -euo pipefail

proofs=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$proofs/../.." && pwd)
pion_source=$(cd "${PION_SOURCE:?set PION_SOURCE to the Pion checkout used to build pionc}" && pwd)
aeneas=$(cd "${AENEAS_SOURCE:?set AENEAS_SOURCE to the pinned Aeneas checkout}/backends/lean" && pwd)
pionc=$(command -v "${PIONC:-pionc}")

# A caller-owned directory also allows repeated incremental builds.
work=${1:?pass a scratch directory outside the repository}
mkdir -p "$work"
work=$(cd "$work" && pwd)
case "$work/" in "$repo/"*) echo "Use a scratch directory outside $repo" >&2; exit 2 ;; esac
mkdir -p "$work/.deps" "$work/.lake" "$work/PionLean" "$work/SqliteVerifyCore"
ln -sfn "$aeneas" "$work/.deps/aeneas"
if [[ -n ${LEAN_PACKAGES:-} ]]; then
  mkdir -p "$LEAN_PACKAGES"
  lean_packages=$(cd "$LEAN_PACKAGES" && pwd)
  ln -sfn "$lean_packages" "$work/.lake/packages"
fi

copy_changed() {
  if ! cmp -s "$1" "$2"; then cp "$1" "$2"; fi
}
proof_sources=()
modules=()
while IFS= read -r -d '' source; do
  file=${source#"$proofs/"}
  module=${file%.lean}
  proof_sources+=("$file")
  modules+=("${module//\//.}")
  mkdir -p "$(dirname "$work/$file")"
  copy_changed "$source" "$work/$file"
done < <(find "$proofs" -type f -name '*.lean' ! -path "$proofs/lakefile.lean" -print0 | sort -z)
for file in lakefile.lean lean-toolchain; do
  copy_changed "$proofs/$file" "$work/$file"
done
for file in PionLean.lean lake-manifest.json PionLean/Basic.lean PionLean/Lemmas.lean; do
  copy_changed "$pion_source/lean/$file" "$work/$file"
done

time "$pionc" extract-lean --json --out "$work/generated" "$repo/packages/sqlite_verify_core"
for file in Types.lean Funs.lean FunsExternal.lean; do
  copy_changed "$work/generated/SqliteVerifyCore/$file" "$work/SqliteVerifyCore/$file"
done
if grep -En '(^|[^[:alnum:]_])(sorry|admit|axiom|unsafe|native_decide|bv_decide)([^[:alnum:]_]|$)' \
    "${proof_sources[@]/#/$work/}" "$work/SqliteVerifyCore/FunsExternal.lean"; then
  exit 1
fi

cd "$work"
fetched=false
if [[ -z ${LEAN_PACKAGES:-} || ${LEAN_FETCH_CACHE:-false} == true ]]; then
  mathlib_modules=()
  while IFS= read -r mathlib_module; do mathlib_modules+=("$mathlib_module"); done < <(grep -RhE --include='*.lean' --exclude-dir=.lake '^((public |private )?import )(all )?Mathlib($|\.)' \
    "$aeneas" | sed -E 's/^(public |private )?import (all )?([A-Za-z0-9_.]+).*/\3/' | sort -u)
  lake exe cache get "${mathlib_modules[@]}"
  fetched=true
fi
if [[ ${LEAN_USE_PINNED_ARCHIVE:-false} == true ]]; then
  find "$aeneas/.lake/build" -type f -exec touch {} +
  time lake --old build
else
  time lake build
fi
if [[ $fetched == true && ${LEAN_TRIM_PACKAGES:-false} == true ]]; then
  for pkg in .lake/packages/*/; do
    rm -rf "$pkg.lake/build/bin" "${pkg}MathlibTest"
  done
fi
# Query the elaborated environment so multiline declarations, namespaces and
# modifiers are handled by Lean itself.
{
  printf 'import Lean\n'
  printf 'import %s\n' "${modules[@]}"
  cat <<'LEAN'

open Lean Elab Command

elab "#audit_proofs" : command => do
  let env ← getEnv
  let targets :=
LEAN
  printf '    [%s]\n' "$(printf '`%s, ' "${modules[@]}" | sed 's/, $//')"
  cat <<'LEAN'
  let indices ← targets.mapM fun moduleName =>
    match env.getModuleIdx? moduleName with
    | some idx => pure (moduleName, idx)
    | none => throwError "Missing proof module {moduleName}"
  let mut theorems : Array Name := #[]
  for (moduleName, idx) in indices do
    let candidates := env.constants.fold (fun (declNames : Array Name) declName constInfo =>
      match constInfo, env.getModuleIdxFor? declName with
      | .thmInfo _, some declIdx =>
          if declIdx == idx && !isPrivateName declName then declNames.push declName else declNames
      | _, _ => declNames) #[]
    let modTheorems ← candidates.filterM fun declName => do
      return (← findDeclarationRangesCore? declName).isSome
    if moduleName != `SqliteProofs && modTheorems.isEmpty then
      throwError "No public theorems found in SQLite proof module {moduleName}"
    theorems := theorems ++ modTheorems
  if theorems.isEmpty then
    throwError "No public theorems found"
  for declName in theorems.qsort Name.lt do
    logInfo m!"Auditing theorem '{declName}'"
    let id := mkIdent declName
    elabCommand (← `(#print axioms $id:ident))

#audit_proofs
LEAN
} > AxiomAudit.lean
time lake env lean AxiomAudit.lean > proof-axioms.log || { cat proof-axioms.log; exit 1; }
cat proof-axioms.log
python3 - <<'PYTHON'
from pathlib import Path
import re

audit_src = Path("AxiomAudit.lean").read_text()
required_modules = {
    "BtreeBalanceProofs",
    "CodecProofs",
    "FastPathProofs",
    "IndexUsableProofs",
    "JournalProofs",
    "PageProofs",
    "ProofSupport",
    "SqliteProofs",
    "ValueOrdProofs",
    "VarintProofs",
    "WalProofs",
}
imported = set(re.findall(r"^import (\S+)$", audit_src, re.M))
missing_mods = required_modules - imported
if missing_mods:
    raise SystemExit(f"AxiomAudit.lean missing expected SQLite proof modules: {sorted(missing_mods)}")
output = Path("proof-axioms.log").read_text()
expected = re.findall(r"Auditing theorem '([^']+)'$", output, re.M)
reports = re.findall(r"'([^']+)' depends on axioms: \[([^\]]*)\]$", output, re.M)
reports += [(name, "") for name in re.findall(r"'([^']+)' does not depend on any axioms$", output, re.M)]
if not expected or sorted(expected) != sorted(name for name, _ in reports):
    raise SystemExit("Missing #print axioms results")
if not any(name.startswith("SqliteProofs.") for name in expected):
    raise SystemExit("Axiom audit did not cover any SqliteProofs declarations")
allowed = {"propext", "Classical.choice", "Quot.sound"}
for name, axioms in reports:
    extra = {a.strip() for a in axioms.split(",")} - {""} - allowed
    if extra:
        raise SystemExit(f"{name}: unexpected axioms {sorted(extra)}")
print(f"Axiom audit passed for {len(reports)} declarations.")
PYTHON
