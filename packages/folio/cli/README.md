# folio-cli

Renders PDF pages the way the product PDF worker does (white background, long edge `--px`, default 1024,
maximum 4096, the worker's `f32` scale formula) and prints the Rust oracle's per-page lines:

```text
file_sha256  page  width  height  logical_w_bits  logical_h_bits  rgba_sha256  status
```

Pages with skipped features have status `partial:unsupported`. Standard error lists each feature and its count
in a tab-delimited line with the marker `unsupported`, file SHA-256, page index, feature, and count.

The same program builds for native and wasm32, so both are compared with the wasm32 goldens in
`../bench/goldens/` by the W0 driver:

```sh
pionc build --release -o out/folio-cli packages/folio/cli
pionc build --release --target wasm32 -o out/folio-cli.wasm packages/folio/cli
printf '#!/bin/sh\nexec node %s %s "$@"\n' "$PION_WASM_RT" "$PWD/out/folio-cli.wasm" > out/folio-cli-wasm
chmod +x out/folio-cli-wasm
python3 packages/folio/bench/oracle_run.py --engine cmd:out/folio-cli --only vector_paths,page_rotation_90
python3 packages/folio/bench/oracle_run.py --engine cmd:out/folio-cli-wasm --only vector_paths,page_rotation_90
```

`bench/bench_w1.py` is the W1 vector-bucket timing driver (Rust product wasm, Rust native `opt-level="z"` and
`3`, Folio wasm32 and native; one pinned process per sample, engines rotated each round, every run checked
against its engine's golden). `bench/folio_run.mjs` runs the wasm build like `pion_wasm_rt.mjs` and records
compile and instantiate times and the final linear memory size. `test_bench_w1.py` holds the regression tests of the driver's validation (run in CI).
