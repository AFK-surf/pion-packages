#!/bin/sh
# Same mixed-script corpus for Node and Pion. Compare all emitted bytes.
set -eu
dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH= cd -- "$dir/../../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
python3 "$root/packages/strs/bench/gen_corpus.py" "$tmp/input.txt"
# Include the context-sensitive mappings excluded by the strs case benchmark.
python3 - "$tmp/input.txt" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
lines = path.read_bytes().splitlines(keepends=True)
prefix = "\ufeff\u00a0İ ΟΣ ΑΣ’Β\u2029 ".encode()
path.write_bytes(b"".join(prefix + line if i % 5 == 0 else line
                          for i, line in enumerate(lines)))
PY
"${PIONC:-pionc}" build --release -o "$tmp/pion" "$dir/pion"
bytes=$(wc -c < "$tmp/input.txt")
for operation in lower trim; do
  python3 "$root/scripts/bench_compare.py" \
    --title "ecma_string $operation (mixed-script text)" \
    --impl "node=${NODE:-node} $dir/node.mjs $operation $tmp/input.txt" \
    --impl "pion=$tmp/pion $operation $tmp/input.txt" \
    --baseline node --warmup 1 --rounds 5 --bytes "$bytes"
done
