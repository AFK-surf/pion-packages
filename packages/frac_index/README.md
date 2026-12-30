# `frac_index`

Pure-Pion, zero-`World`, Wasm32-compatible Base-62 Fractional Indexing (`v0.1.0`, MIT), wire-compatible with Excalidraw / Rocicorp `fractional-indexing`.

## Features

- `generate_key_between(lower, upper) -> Result[String, FracIndexError]` and `key_between` / `key_before` / `key_after`.
- `generate_n_keys_between(lower, upper, n) -> Result[Array[String], FracIndexError]` using balanced midpoint bisection when both bounds are provided to keep generated keys short.
- `is_valid_key(key)`, `compare_keys(a, b)`, `sort_keys(keys)`, and `compare_bytes(a, b)`.
- Handles arbitrary insertion order, integer-prefix expansion/contraction (`Zz` ↔ `a0`, `az` ↔ `b00`), and upper/lower integer boundary limits; verified against all 27 official Rocicorp test vectors.

## Usage

```pion
import "frac_index"

let k0 = frac_index::generate_key_between(None, None) // Ok("a0")
let k1 = frac_index::generate_key_between(Some("a0"), None) // Ok("a1")
let mid = frac_index::generate_n_keys_between(Some("a0"), Some("a1"), 4)
```

## Benchmarks

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41)` `--release` vs upstream npm `fractional-indexing@4.0.0` (Node.js `v24.22.1`) via `sh packages/frac_index/bench/run_bench.sh` (`--warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 `ebdfcdea08919321...` verified identical including FNV-1a over all 50,000 generated keys).

| Implementation | Workload | Median | Min | P95 | ns/op | Peak RSS | Speedup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `npm_fractional_indexing` (`4.0.0`) | 50,000 keys (after / before / midpoint bisection) | 85.526 ms | 79.982 ms | 108.806 ms | 1,710.52 | 69.01 MiB | 1.00x |
| `pion_native` | 50,000 keys (after / before / midpoint bisection) | **10.886 ms** | 7.711 ms | 37.496 ms | **217.72** | **2.28 MiB** | **7.86x** |
