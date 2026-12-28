#!/usr/bin/env bash
# The Lean proofs about packages/sqlite_verify_core (see ../build.py). With a directory, builds there and keeps it.
set -euo pipefail

exec python3 -BI "$(dirname "$0")/../build.py" ${1:+--work "$1"} sqlite_verify_core
