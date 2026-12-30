#!/bin/sh
# `markdown` v0.6.0 A/B benchmarks on a 20 KB technical document (same binary, same input, SHA-256-checked stdout):
#   A. plain text from the tree (`parse_document(...).plain_text`, the v0.5.0 `to_plain_text`) vs the direct path
#      (`to_plain_text`), with `max_chars` 120 and 0;
#   B. a reply streamed in 150 steps, parsed whole at every step (`parse_document_extended`) vs `StreamParser`.
# Build artifacts and the generated corpus stay outside the worktree. `ROUNDS` (default 5) sets the interleaved
# rounds; `BENCH_BIN` reuses a built `bench/pion_bench` binary.
set -eu

PKG_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
ROOT_DIR=$(CDPATH= cd -- "$PKG_DIR/../.." && pwd)
TMP_DIR=${MARKDOWN_BENCH_DIR:-$(mktemp -d "${TMPDIR:-/tmp}/pion-markdown-stream-bench.XXXXXX")}
mkdir -p "$TMP_DIR"

ROUNDS=${ROUNDS:-5}
if [ -n "${BENCH_BIN:-}" ]; then
  cp "$BENCH_BIN" "$TMP_DIR/bench_pion"
else
  "${PIONC:-pionc}" build --release -o "$TMP_DIR/bench_pion" "$PKG_DIR/bench/pion_bench"
fi

python3 - "$TMP_DIR/doc20k.md" << 'PYEOF'
import sys
parts = []
i = 0
while sum(len(p.encode("utf-8")) for p in parts) < 20000:
    parts.append(f"""## {i + 1}. Connection pool tuning / 连接池调优

The service keeps a **bounded pool** of upstream connections. Each request borrows one, sends its payload, and returns it;
when the pool is empty the request waits up to `acquire_timeout` (see the [configuration guide](https://example.com/docs/pool#timeouts "Pool")).
在高并发场景下，连接池的大小直接决定了尾延迟：池太小会排队，池太大则会压垮上游。我们建议从 *CPU 核数 × 2* 开始，
再根据 p99 延迟逐步调整，并观察 `pool.wait_ms` 与 `pool.in_use` 两个指标。A pool that is too small shows up as a
growing `pool.wait_ms` long before errors appear, while a pool that is too large moves the queue into the upstream,
where it is harder to see: watch the [upstream dashboard](https://example.com/d/{i}) and keep a ~~guess~~ measured baseline.

```rust
let pool = Pool::builder()
    .max_size({16 + i})
    .acquire_timeout(Duration::from_millis(250))
    .build(manager)?;
```

| Setting | Default | Recommended | 说明 |
| :--- | ---: | ---: | :--- |
| `max_size` | 10 | {16 + i} | 并发上限 |
| `acquire_timeout` | 30 s | 250 ms | 排队超时 |
""")
    i += 1
open(sys.argv[1], "wb").write("\n".join(parts).encode("utf-8"))
PYEOF

cd "$TMP_DIR"
BYTES=$(wc -c < doc20k.md | tr -d ' ')
for mc in 120 full; do
  python3 "$ROOT_DIR/scripts/bench_compare.py" \
    --title "to_plain_text max_chars=$mc, 200 calls on $BYTES B" \
    --impl "tree=./bench_pion doc20k.md pt_tree_$mc" \
    --impl "direct=./bench_pion doc20k.md pt_direct_$mc" \
    --baseline tree --warmup 1 --rounds "$ROUNDS" --json-out "pt_$mc.json"
done
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "Streamed reply, 150 steps x 20 on $BYTES B" \
  --impl "full=./bench_pion doc20k.md stream_full" \
  --impl "stream=./bench_pion doc20k.md stream_inc" \
  --baseline full --warmup 1 --rounds "$ROUNDS" --json-out stream.json
./bench_pion doc20k.md pt_stats
./bench_pion doc20k.md stream_stats
printf 'Results: %s\n' "$TMP_DIR"
