# Rust oracle goldens (first corpus batch)

Per-page hash listings of the Rust oracle over `../corpus/manifest.json` at
long edge 256, 1024 and 4096 px (52 pages x 3 sizes = 156 lines each), as
printed by `../oracle_run.py`: `px id file_sha256 page width height
logical_w_bits logical_h_bits rgba_sha256 status`.

| File | Engine | SHA-256 of the listing |
|---|---|---|
| `native-x86_64.tsv` | `folio-rust-oracle`, x86_64-unknown-linux-gnu (runtime-detected SIMD in dependencies), Rust 1.95.0 | `385011b91bcf58e17b27f724bf270ac049f70454e7e8eac9254f218bbb2fc1ad` |
| `wasm32-simd128.tsv` | product worker wasm (`wasm32-unknown-unknown`, `+simd128`), Node 24.22.1 | `a44d102b31bb50437f37d0e1d77b171da00f92c83f95175d0a4b743c4fad810f` |

Each listing was reproduced byte for byte by a second run in new processes.
The wasm listing is the same for the build before `wasm-opt`, after the
product's `wasm-opt -Oz` line (binaryen 125) and for a fat-LTO build of the
same sources. 153 lines are `ok`; 3 are `error:open_failed:Decryption` (the
password-protected entry: ABI v1 has no password field).

The two targets are separate references: 28 of the 156 lines differ between
them (4 at 256 px, 11 at 1024 px, 13 at 4096 px; dimensions never differ). A
Folio build is compared with the listing of its own target.

Regenerate with:

```sh
python3 packages/folio/bench/oracle_run.py --engine native:<out>/bin/folio-rust-oracle > native-x86_64.tsv
python3 packages/folio/bench/oracle_run.py --engine wasm:<out>/wasm/pdf-worker.raw.wasm > wasm32-simd128.tsv
```
