# Cross-Target Stage Probe (`stage_probe`)

Reproduces [`../reports/diff-stages-57.tsv`](../reports/diff-stages-57.tsv) and [`../reports/cross-target-diffs.md`](../reports/cross-target-diffs.md) cleanly outside the repository tree.

## Files

- [`setup_probe.py`](./setup_probe.py): Copies `../rust-oracle`, `vello_common 0.3.0`, and `vello_cpu 0.3.0` from `~/.cargo/registry/src/...` into a clean `--workdir` (refuses non-empty directories without deleting caller files), injects lock-free 64-bit FNV-1a (`0xcbf29ce484222325` / `0x100000001b3`) stage accumulators at `image_input`, `outline`, `line`, `strip_alpha`, and `image_sample`, and hooks `[patch.crates-io]` for `--offline` builds without touching tracked files.
- [`dump_probe.mjs`](./dump_probe.mjs): Runs the instrumented `pdf-worker.wasm` in Node, verifies/dumps the raw RGBA frame, and prints its SHA-256 plus the 5 `(hash:count)` stage slots.
- [`rgba_diff.c`](./rgba_diff.c): Computes exact per-pixel RGBA diff counts, max channel delta, `1` / `2` / `>=3` channel delta histogram, mean non-zero channel diff, and first diverging `(x, y)` coordinate.
- [`run_diff_stages.py`](./run_diff_stages.py): Derives differing frames directly from checked-in [`../goldens/native-x86_64.tsv`](../goldens/native-x86_64.tsv) vs [`../goldens/wasm32-simd128.tsv`](../goldens/wasm32-simd128.tsv) (201 keys -> 57 differing frames), validates keys and corpus inputs upfront before building, orchestrates offline `cargo build` + `monoid-pdf-wasm/build.sh` + `rgba_diff.c`, and asserts every frame's output RGBA SHA-256 still matches both `nat_sha` and `wasm_sha` (0 probe-induced hash changes).

## Usage

Requires `--offline` Cargo cache populated for `rust-oracle`, fetched corpus in `~/.cache/folio-corpus` (`$FOLIO_CORPUS_DIR`), `node`, `cc`, and pinned `binaryen version_125` `wasm-opt`. Pass a fresh/non-existent `--workdir`:

```sh
python3 packages/folio/bench/stage_probe/run_diff_stages.py \
  --wasm-opt /path/to/binaryen-version_125/bin/wasm-opt \
  --workdir /tmp/folio-stage-probe-clean \
  --out /tmp/diff-stages-57.tsv
```
