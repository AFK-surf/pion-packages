# `brotli` (`v0.1.5`)

Pure Pion implementation of the **Brotli (RFC 7932)** decompressor with zero external dependencies, zero `extern "C"`, and no `World` requirement.

## Features

- Complete RFC 7932 decoding: empty streams, uncompressed meta-blocks, metadata meta-blocks, multi-meta-block streams, canonical simple & complex prefix codes, context modeling with RLE + MTF, distance ring buffer, and the full 122,784-byte static dictionary with all 121 transforms.
- High-performance pure Pion hot path: 64-bit bit buffer with checked word reloads, compact single-tree roots and flattened 2-level canonical prefix-code LUTs with branchless single-symbol encoding (zero inner-loop RC), precomputed 704-entry command insert/copy LUTs, split single-tree/multi-tree `Int`-returning hot loops, fresh single-meta-block `Bytes` allocation (zero final copy), reusable `CodeScratch` storing only nonzero code lengths in symbol order, module-level cached static dictionary & `FixedArray[Int]` context LUT, in-place dictionary transforms, and bulk LZ77 copies that double the initialized span on overlap.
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

Pion `1c9c44f7` and Rust `brotli 7.0.0` used release builds. The C harness used `-O3` and system `libbrotlidec 1.1.0`. Both runs used Linux x86_64 on a Ryzen 7 PRO 8845HS. The baseline is `ac5b45f5`. Install the Brotli CLI, development headers and pkg-config, then run

```sh
ROUNDS=51 flock ~/.cache/shelf/.bench-cpu.lock taskset -c 11 sh packages/brotli/bench/run_bench.sh
```

The script prints its temporary directory. Set `OUT_DIR` to a fresh directory to keep the JSON there. Each run used one warmup and 51 strictly interleaved rounds with identical stdout SHA-256. Each process decodes a 2 MiB web corpus, a 1 MiB synthetic font payload or 512 packets ten times. Timings include process startup, input and the final FNV digest. Pion sizes the first output from its block header. Rust and C grow output buffers as needed.

Version 0.1.5 parses unsplit headers in one read, builds compact tables for short codes, reloads the next 64-bit word at command boundaries in multi-tree blocks and loads context history only on insertion. All mutable scratch space belongs to one decode call.

Changes compare 0.1.5 with 0.1.4. Speedups divide the reference median by the 0.1.5 median within each run. LB95 is the one-sided 95% lower confidence bound for the median paired ratio (exact binomial sign method on same-round ratios). Shared CPU load varied during the runs. Pion beats Rust on all three workloads. Web reaches 1.224× C. WOFF2 reaches 0.950× C. Small reaches 0.737× C.

For small packets the median per-run peak RSS fell from 1.91 to 1.88 MiB. The maximum rose from 2.03 to 3.71 MiB, with two of 51 new runs over 3 MiB. In a separate Linux probe (100 processes per version, 20 batch iterations per process, one `smaps_rollup` sample 12 ms after launch), all three samples over 3 MiB had a 2 MiB anonymous huge page. One was on 0.1.4 and two on 0.1.5. Without huge pages, the median sample was 1,964 KiB on both versions.

| Workload | Total | Median Δ | MB/s Δ | Peak RSS Δ | vs Rust (LB95) | vs C (LB95) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 20 MiB | -25.3% | +33.9% | -1.3% | 1.565× (1.464×) | 1.224× (1.165×) |
| WOFF2 q11 | 10 MiB | -6.2% | +6.6% | +0.2% | 1.153× (1.150×) | 0.950× (0.921×) |
| Small q5 | 5,120 pkts | -17.5% | +21.2% | +82.9% | 2.030× (1.985×) | 0.737× (0.699×) |

| Workload | Pion version | Decoder | Median ms | Min ms | P95 ms | MB/s | Peak RSS MiB |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 0.1.4 | Pion | 25.040 | 17.048 | 40.597 | 837.54 | 5.93 |
| Web q6 | 0.1.4 | Rust | 38.995 | 26.009 | 61.000 | 537.80 | 9.56 |
| Web q6 | 0.1.4 | C | 29.940 | 20.211 | 43.186 | 700.45 | 8.92 |
| Web q6 | 0.1.5 | Pion | 18.703 | 13.124 | 25.792 | 1121.30 | 5.86 |
| Web q6 | 0.1.5 | Rust | 29.269 | 20.790 | 35.024 | 716.50 | 9.52 |
| Web q6 | 0.1.5 | C | 22.900 | 16.983 | 29.447 | 915.78 | 8.92 |
| WOFF2 q11 | 0.1.4 | Pion | 23.040 | 15.015 | 35.030 | 455.11 | 3.97 |
| WOFF2 q11 | 0.1.4 | Rust | 24.729 | 17.853 | 31.744 | 424.03 | 6.44 |
| WOFF2 q11 | 0.1.4 | C | 19.857 | 14.922 | 26.935 | 528.08 | 5.97 |
| WOFF2 q11 | 0.1.5 | Pion | 21.611 | 16.091 | 28.453 | 485.21 | 3.98 |
| WOFF2 q11 | 0.1.5 | Rust | 24.912 | 20.052 | 34.776 | 420.91 | 6.43 |
| WOFF2 q11 | 0.1.5 | C | 20.533 | 14.235 | 25.924 | 510.68 | 5.98 |
| Small q5 | 0.1.4 | Pion | 26.435 | 21.954 | 34.775 | 102.99 | 2.03 |
| Small q5 | 0.1.4 | Rust | 45.022 | 37.100 | 59.925 | 60.47 | 2.48 |
| Small q5 | 0.1.4 | C | 16.457 | 13.973 | 22.018 | 165.43 | 2.08 |
| Small q5 | 0.1.5 | Pion | 21.817 | 18.704 | 29.827 | 124.79 | 3.71 |
| Small q5 | 0.1.5 | Rust | 44.282 | 37.355 | 60.737 | 61.48 | 2.48 |
| Small q5 | 0.1.5 | C | 16.082 | 13.764 | 21.355 | 169.29 | 2.08 |
