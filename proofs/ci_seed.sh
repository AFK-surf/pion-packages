#!/usr/bin/env bash
# For the jobs of proofs.yml: Lean and the libraries in $RUNNER_TEMP/lean-seed, unless a cache has
# brought them, and the compiled proofs of an earlier tree in $RUNNER_TEMP/proofs-seed. Lake builds
# only what differs from that tree. proofs/README.md says when and how to make a new one.
set -euo pipefail

fetch() { # url sha256 directory
  local archive
  archive=$(mktemp)
  curl -fsSL --retry 3 "$1" -o "$archive"
  echo "$2  $archive" | sha256sum -c --quiet -
  mkdir -p "$3"
  tar --zstd -xf "$archive" -C "$3"
  rm "$archive"
}

started=$SECONDS
seed_pid=""
if [[ -n ${LEAN_SEED:-} && -d ${LEAN_SEED}/lib/lean ]]; then
  echo "Using restored Lean build cache at $LEAN_SEED; skipping $PROOFS_SEED"
else
  fetch "https://github.com/AFK-surf/pion-packages/releases/download/$PROOFS_SEED/proofs-seed-linux-x86_64.tar.zst" \
    "$PROOFS_SEED_SHA256" "$RUNNER_TEMP/proofs-seed" &
  seed_pid=$!
fi
if [[ ! -e $RUNNER_TEMP/lean-seed/inputs.sha256 ]]; then
  fetch https://github.com/AFK-surf/pion/releases/download/lean-seed-v2/lean-aeneas-seed-linux-x86_64.tar.zst \
    "$LEAN_SEED_SHA256" "$RUNNER_TEMP/lean-seed"
fi
if [[ -n $seed_pid ]]; then
  wait "$seed_pid"
fi
(cd .proof-deps/pion && sha256sum --quiet -c "$RUNNER_TEMP/lean-seed/inputs.sha256")
[[ $(cat "$RUNNER_TEMP/lean-seed/aeneas-rev") == "$AENEAS_REV" ]]
echo "Lean and the compiled proofs took $((SECONDS - started))s"
