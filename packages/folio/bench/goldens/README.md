# Rust oracle goldens (first corpus batch + pure-vector expansion)

Per-page hash listings of the Rust oracle over `../corpus/manifest.json` at
long edge 256, 1024 and 4096 px (67 manifest entries x 3 sizes = 201 lines
each: 198 `ok` across 66 rendered pages + 3 `error:open_failed:Decryption`), as
printed by `../oracle_run.py`: `px id file_sha256 page width height
logical_w_bits logical_h_bits rgba_sha256 status`.

| File | Engine | SHA-256 of the listing |
|---|---|---|
| `native-x86_64.tsv` | `folio-rust-oracle`, x86_64-unknown-linux-gnu (runtime-detected SIMD in dependencies), Rust 1.95.0 | `b180099ba7d79630e469270f3ceba952da282db5f341a5b55073c2143c6a864a` |
| `wasm32-simd128.tsv` | product worker wasm (`wasm32-unknown-unknown`, `+simd128`), Node 24.22.1 | `18124106915600f608914249fdf9cd91f5c4d2e5915c64b35adc6f1d40e62b57` |

Each listing was reproduced byte for byte by a second run across build
variants at the archived Rust reference: `native-x86_64.tsv` matches `bin/folio-rust-oracle`
(`opt-level = "z"`) and `bin/folio-rust-oracle-o3` (`opt-level = 3`) with 0/201
differences; `wasm32-simd128.tsv` matches both the CI release artifact
`pdf-worker.wasm` (`3,101,793` bytes, sha256
`2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80`, GNU
`gzip -9` `1,489,246` bytes, `brotli -11` `1,243,890` bytes) and the local
`wasm-opt -Oz` build (`3,103,342` bytes) with 0/201 differences. Three lines
are the document line `error:open_failed:Decryption` of the password-protected
entry (`expected_status` in the manifest: ABI v1 has no password field).

The two targets are separate references: 57 of the 201 lines differ between
them (11 at 256 px, 21 at 1024 px, 25 at 4096 px; dimensions never differ),
including 33 lines in the expanded 18-page `vector` bucket. A Folio build is
compared with the listing of its own target.

Regenerate with (the driver exits non-zero unless the listing is complete):

```sh
python3 packages/folio/bench/oracle_run.py --engine native:<out>/bin/folio-rust-oracle > native-x86_64.tsv
python3 packages/folio/bench/oracle_run.py --engine wasm:<out>/wasm/pdf-worker.wasm > wasm32-simd128.tsv
```
