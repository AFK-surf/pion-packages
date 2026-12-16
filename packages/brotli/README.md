# `brotli` (`v0.1.4`)

Pure Pion implementation of the **Brotli (RFC 7932)** decompressor with zero external dependencies, zero `extern "C"`, and no `World` requirement.

## Features

- Complete RFC 7932 decoding: empty streams, uncompressed meta-blocks, metadata meta-blocks, multi-meta-block streams, canonical simple & complex prefix codes, context modeling with RLE + MTF, distance ring buffer, and the full 122,784-byte static dictionary with all 121 transforms.
- High-performance pure Pion hot path: 64-bit bit buffer with checked `read_u32_le` refill, flattened 2-level canonical prefix-code LUTs with branchless single-symbol encoding (zero inner-loop RC), precomputed 704-entry command insert/copy LUTs, split single-tree/multi-tree `Int`-returning hot loops, fresh single-meta-block `Bytes` allocation (zero final copy), reusable `CodeScratch` storing only nonzero code lengths in symbol order, module-level cached static dictionary & `FixedArray[Int]` context LUT, in-place dictionary transforms, and bulk LZ77 copies that double the initialized span on overlap.
- Strict security & compliance checks: `DecodeLimits` (`max_output_bytes`, `max_window_bits`) enforced before allocation and writes to defeat decompression bombs; strict rejection of non-zero padding bits, trailing garbage bytes, duplicate simple prefix symbols, `insert`/`copy`/dictionary overruns, and non-canonical `MLEN`/`MSKIPLEN`.

### `DecodeLimits` Semantics & Platform Notes

- `max_output_bytes < 0`: rejected immediately with `Err(BrotliError::OutputLimitExceeded(limit))`.
- `max_output_bytes == 0`: allows only zero-byte output (empty streams return `Ok(empty)`; any non-empty output returns `Err(BrotliError::OutputLimitExceeded(0))`).
- `max_output_bytes > 2_147_483_631` (`2^31 - 17`, Pion container max): safely clamped to `2_147_483_631` so `Int` max cannot trigger a container-length abort.
- **Wasm32**: because WebAssembly32 linear memory is bounded at 4 GiB and buffer growth temporarily holds old + new buffers, Wasm32 callers should keep `max_output_bytes <= 536870912` (512 MiB; default is 256 MiB).
- `max_window_bits`: must be in `10..=24` (`InvalidWindowBits` otherwise); streams declaring a larger `WBITS` return `WindowLimitExceeded`.

## Public API

```pion
pub val struct DecodeLimits {
  pub max_output_bytes : Int
  pub max_window_bits : Int
}

pub enum BrotliError {
  UnexpectedEof(String)
  InvalidWindowBits(Int)
  WindowLimitExceeded(Int)
  InvalidMetaBlock(String)
  InvalidPrefixCode(String)
  InvalidContextMap(String)
  InvalidDistance(String)
  InvalidDictionaryRef(String)
  InvalidTrailingBits(String)
  TrailingData(Int)
  OutputLimitExceeded(Int)
}

pub fn decode(data : Bytes) -> Result[Bytes, BrotliError]
pub fn decode_with_limits(data : Bytes, limits : DecodeLimits) -> Result[Bytes, BrotliError]
```

## Verification

```sh
sh scripts/verify.sh packages/brotli
```

### 4-Mode `wasm_smoke` Verification

All four build/run modes (`native debug`, `native --release`, `wasm32 debug`, `wasm32 --release`) exit `0` with identical stdout SHA-256 (`027a31d9b0e0094c6dc068938bfd187f8561d338945e1b828ecd6cb3cd71e23e`):

```sh
pionc run packages/brotli/wasm_smoke
pionc run --release packages/brotli/wasm_smoke
pionc run --target wasm32 packages/brotli/wasm_smoke
pionc run --target wasm32 --release packages/brotli/wasm_smoke
```

## Head-to-head benchmarks

Pion `1c9c44f7` and Rust `brotli 7.0.0` used release builds. The C harness used `-O3` and system `libbrotlidec 1.1.0`. Both runs used Linux x86_64 on a Ryzen 7 PRO 8845HS. The baseline is `cf08fcbb` with the same Linux benchmark support. Install the Brotli CLI, development headers and pkg-config, then run

```sh
ROUNDS=21 flock ~/.cache/shelf/.bench-cpu.lock taskset -c 11 sh packages/brotli/bench/run_bench.sh
```

The script prints its temporary directory. Set `OUT_DIR` to a fresh directory to keep the JSON there. Each run used one warmup and 21 strictly interleaved rounds with identical stdout SHA-256. Each process decodes a 2 MiB web corpus, a 1 MiB synthetic font payload or 512 packets ten times. Timings include process startup, input and the final FNV digest. Pion sizes the first output from its block header. Rust and C grow output buffers as needed.

Changes compare Pion 0.1.4 to 0.1.3. Ratios divide each reference median by the corresponding 0.1.4 median. Pion beats Rust on all three workloads. C remains faster on the font and packet workloads. The Web and packet RSS peaks each came from one round out of 21.

| Workload | Total | Median Δ | MB/s Δ | Peak RSS Δ | vs Rust | vs C |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 20 MiB | -44.9% | +81.5% | +30.0% | 1.31× | 1.11× |
| WOFF2 q11 | 10 MiB | -35.9% | +56.1% | +0.7% | 1.06× | 0.91× |
| Small q5 | 5,120 pkts | -20.7% | +26.1% | +69.9% | 1.68× | 0.63× |

| Workload | Pion version | Decoder | Median ms | Min ms | P95 ms | MB/s | Peak RSS MiB |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 0.1.3 | Pion | 18.771 | 18.160 | 19.801 | 1117.25 | 5.94 |
| Web q6 | 0.1.3 | Rust | 15.194 | 14.171 | 16.426 | 1380.25 | 9.50 |
| Web q6 | 0.1.3 | C | 12.995 | 12.427 | 14.632 | 1613.83 | 8.92 |
| Web q6 | 0.1.4 | Pion | 10.343 | 9.770 | 10.898 | 2027.60 | 7.73 |
| Web q6 | 0.1.4 | Rust | 13.563 | 11.949 | 14.870 | 1546.20 | 9.57 |
| Web q6 | 0.1.4 | C | 11.478 | 10.938 | 12.141 | 1827.17 | 8.92 |
| WOFF2 q11 | 0.1.3 | Pion | 19.331 | 18.537 | 22.312 | 542.44 | 3.95 |
| WOFF2 q11 | 0.1.3 | Rust | 14.546 | 13.654 | 16.287 | 720.86 | 6.38 |
| WOFF2 q11 | 0.1.3 | C | 12.536 | 11.876 | 13.620 | 836.43 | 5.98 |
| WOFF2 q11 | 0.1.4 | Pion | 12.382 | 12.148 | 12.932 | 846.89 | 3.97 |
| WOFF2 q11 | 0.1.4 | Rust | 13.083 | 12.659 | 13.836 | 801.46 | 6.42 |
| WOFF2 q11 | 0.1.4 | C | 11.234 | 10.877 | 11.636 | 933.42 | 5.92 |
| Small q5 | 0.1.3 | Pion | 23.175 | 22.425 | 24.002 | 117.48 | 2.11 |
| Small q5 | 0.1.3 | Rust | 32.772 | 31.796 | 35.321 | 83.08 | 2.47 |
| Small q5 | 0.1.3 | C | 12.379 | 11.828 | 14.318 | 219.93 | 2.08 |
| Small q5 | 0.1.4 | Pion | 18.375 | 17.860 | 18.774 | 148.17 | 3.59 |
| Small q5 | 0.1.4 | Rust | 30.827 | 30.378 | 31.680 | 88.32 | 2.45 |
| Small q5 | 0.1.4 | C | 11.536 | 11.091 | 11.824 | 236.00 | 2.08 |
