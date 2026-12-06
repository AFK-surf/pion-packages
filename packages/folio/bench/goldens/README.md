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
They were first produced from the product commit `7674540fa23a` and
reproduced unchanged (0 of 156 lines differ) after the re-pin to
`428e35b8d211`, from `bin/folio-rust-oracle` and from the product artifact
`wasm/pdf-worker.wasm` (fat LTO + `wasm-opt -Oz`, 3,126,244 bytes, sha256
`577c79c0c9489b872364b82ebf00fa7305e69b6f1c07a752cd9e30c9291ee78b` on the
build host; the size depends on the length of the cargo home path). The same
lines also come out of the wasm before `wasm-opt` and of the native
`opt-level = 3` build (`bin/folio-rust-oracle-o3`). 153 lines are `ok`; 3 are
the document line `error:open_failed:Decryption` of the password-protected
entry (`expected_status` in the manifest: ABI v1 has no password field).

The two targets are separate references: 28 of the 156 lines differ between
them (4 at 256 px, 11 at 1024 px, 13 at 4096 px; dimensions never differ). A
Folio build is compared with the listing of its own target.

Regenerate with (the driver exits non-zero unless the listing is complete):

```sh
python3 packages/folio/bench/oracle_run.py --engine native:<out>/bin/folio-rust-oracle > native-x86_64.tsv
python3 packages/folio/bench/oracle_run.py --engine wasm:<out>/wasm/pdf-worker.wasm > wasm32-simd128.tsv
```
