# `brotli` (`v0.1.8`)

Pure Pion implementation of the **Brotli (RFC 7932)** decompressor with zero external dependencies, zero `extern "C"`, and no `World` requirement.

## Features

- Complete RFC 7932 decoding: empty streams, uncompressed meta-blocks, metadata meta-blocks, multi-meta-block streams, canonical simple & complex prefix codes, context modeling with RLE + MTF, distance ring buffer, and the full 122,784-byte static dictionary with all 121 transforms.
- High-performance pure Pion hot path: 64-bit bit buffer with checked word reloads, compact single-tree roots and flattened 2-level canonical prefix-code LUTs with branchless single-symbol encoding (zero inner-loop RC), precomputed 704-entry packed command LUT, split single-tree/multi-tree `Int`-returning hot loops, fresh single-meta-block `Bytes` allocation (zero final copy), reusable `CodeScratch` storing only nonzero code lengths in symbol order, module-level cached static dictionary & `ImmArray[Int]` context LUT, in-place dictionary transforms, and bulk LZ77 copies that double the initialized span on overlap.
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

Version 0.1.8 shares a single 82-slot workspace across code-length histograms, canonical cursors and the length decoder. Direct roots now handle variable-length insertions, dictionary references and overlap. A command that runs out of lookahead resumes at its original bit position. Full eight-bit literal trees use bit reversal, including when selected by a context map. The static dictionary is stored as immutable bytes for bounded bulk copies.

The Linux x86_64 measurements used a Ryzen 7 PRO 8845HS, CPU 11 with a shared `flock`, Pion `eddb5a0e` in release mode for both versions (0.1.7 at `cb332355`), Rust `brotli 7.0.0` in release mode and system `libbrotlidec 1.1.0`. The main C driver used `-O3` and the audit C driver used `-O2`. Every batch used one warmup, rotating order and identical stdout SHA-256 across implementations and rounds. Times include process startup, input and the final digest. Times are medians. Ratios are paired geometric means of reference time divided by Pion time with two-sided 95% Student t intervals on log ratios. Median Δ compares 0.1.8 with 0.1.7.

The main workloads all beat Rust. Web and the command stream beat C. Small improved by 12.93% in median time relative to 0.1.7 and still trails C. WOFF2 showed a small regression versus 0.1.7 in paired comparisons and no clear lead over C. Its median was 19.824 ms versus 19.371 ms for C. Web and the command stream did not show a statistically clear change versus 0.1.7. The earlier Web increase of 0.50% for 0.1.7 versus 0.1.6 was inconclusive.

Run `sh packages/brotli/bench/run_bench.sh` to generate the main corpora and binaries. Include the 0.1.7 binary in each invocation of `scripts/bench_compare.py`. Each process decodes ten times, including 512 packets per iteration for Small. Generate the additional streams with `audit/hotpath_gen.py` after the audit build. The main command workload uses `decode hp_cmds.br 10`. Web and WOFF2 pool 201 + 100 rounds, commands 51 + 50 and Small uses 101.

The separate audit runs use the audit binaries in `bench` mode, with iterations set to 200,000,000 divided by the decoded size, rounded down and clamped to 3–400. The Rust driver uses its regular decode loop and prints the final length and decimal FNV-1a in the same format as the audit drivers.

### Main workloads

| Workload | Rounds | 0.1.8 ms | 0.1.7 ms | Old/Pion [95% CI] | Median Δ | Rust ms | Rust/Pion [95% CI] | C ms | C/Pion [95% CI] |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 301 | 17.170 | 17.250 | 0.999 [0.984, 1.014] | -0.46% | 26.729 | 1.575 [1.549, 1.601] | 21.081 | 1.254 [1.235, 1.274] |
| WOFF2 q11 | 301 | 19.824 | 19.772 | 0.985 [0.972, 0.998] | +0.27% | 24.277 | 1.232 [1.214, 1.250] | 19.371 | 1.001 [0.987, 1.015] |
| Small q5 | 101 | 25.662 | 29.475 | 1.157 [1.090, 1.228] | -12.93% | 65.306 | 2.494 [2.337, 2.663] | 22.311 | 0.918 [0.867, 0.973] |
| hp_cmds | 101 | 39.457 | 38.666 | 0.982 [0.963, 1.001] | +2.05% | 95.218 | 2.349 [2.286, 2.415] | 57.564 | 1.452 [1.420, 1.485] |

| Workload | Decoder | Median ms | Min ms | P95 ms | MB/s | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 0.1.8 | 17.170 | 11.176 | 30.025 | 1221.38 | 5.97 |
| Web q6 | 0.1.7 | 17.250 | 11.100 | 31.008 | 1215.72 | 5.97 |
| Web q6 | Rust | 26.729 | 16.707 | 48.775 | 784.59 | 9.69 |
| Web q6 | C | 21.081 | 13.771 | 39.688 | 994.78 | 9.24 |
| WOFF2 q11 | 0.1.8 | 19.824 | 12.584 | 25.234 | 528.93 | 4.07 |
| WOFF2 q11 | 0.1.7 | 19.772 | 12.458 | 24.795 | 530.34 | 4.07 |
| WOFF2 q11 | Rust | 24.277 | 15.503 | 31.819 | 431.92 | 6.50 |
| WOFF2 q11 | C | 19.371 | 13.642 | 26.614 | 541.31 | 5.96 |
| Small q5 | 0.1.8 | 25.662 | 16.380 | 59.019 | 106.09 | 2.10 |
| Small q5 | 0.1.7 | 29.475 | 20.585 | 56.991 | 92.37 | 2.10 |
| Small q5 | Rust | 65.306 | 44.662 | 133.720 | 41.69 | 2.51 |
| Small q5 | C | 22.311 | 15.215 | 50.299 | 122.02 | 2.11 |
| hp_cmds | 0.1.8 | 39.457 | 26.628 | 44.768 | 317.84 | 9.48 |
| hp_cmds | 0.1.7 | 38.666 | 26.379 | 43.782 | 324.34 | 9.49 |
| hp_cmds | Rust | 95.218 | 61.986 | 109.240 | 131.71 | 11.07 |
| hp_cmds | C | 57.564 | 41.048 | 66.699 | 217.86 | 10.16 |

### Independent audit workloads

| Workload | Rounds | Pion ms | Rust ms | Rust/Pion [95% CI] | C ms | C/Pion [95% CI] |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| dict | 21 | 701.935 | 1285.870 | 1.802 [1.688, 1.925] | 892.236 | 1.257 [1.162, 1.360] |
| literals | 21 | 191.792 | 1428.934 | 7.986 [7.207, 8.849] | 429.919 | 2.411 [2.195, 2.648] |
| literals_cm | 21 | 1155.796 | 2059.425 | 1.911 [1.726, 2.117] | 1442.860 | 1.352 [1.178, 1.550] |
| cmds | 21 | 559.769 | 1593.803 | 2.957 [2.688, 3.252] | 723.306 | 1.270 [1.117, 1.444] |
| copy_long | 21 | 107.806 | 254.425 | 2.215 [2.004, 2.449] | 156.738 | 1.374 [1.251, 1.509] |
| copy_short | 21 | 98.908 | 260.711 | 2.590 [2.348, 2.857] | 196.396 | 1.870 [1.697, 2.060] |
| copy_rle | 21 | 90.906 | 397.590 | 4.197 [3.604, 4.887] | 333.831 | 3.739 [3.198, 4.372] |

| Workload | Decoder | Median ms | Min ms | P95 ms | MB/s | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| dict | 0.1.8 | 701.935 | 533.785 | 1749.766 | 284.14 | 5.25 |
| dict | C | 892.236 | 689.218 | 2371.672 | 223.53 | 4.14 |
| dict | Rust | 1285.870 | 1013.879 | 3327.733 | 155.11 | 20.04 |
| literals | 0.1.8 | 191.792 | 152.549 | 233.538 | 1038.78 | 4.77 |
| literals | C | 429.919 | 367.382 | 933.692 | 463.41 | 7.04 |
| literals | Rust | 1428.934 | 1270.732 | 2101.025 | 139.43 | 15.21 |
| literals_cm | 0.1.8 | 1155.796 | 744.518 | 1372.007 | 172.37 | 4.94 |
| literals_cm | C | 1442.860 | 1185.284 | 1747.654 | 138.08 | 7.09 |
| literals_cm | Rust | 2059.425 | 1586.864 | 2777.736 | 96.74 | 14.18 |
| cmds | 0.1.8 | 559.769 | 362.055 | 880.601 | 356.22 | 9.48 |
| cmds | C | 723.306 | 456.409 | 1079.477 | 275.68 | 8.27 |
| cmds | Rust | 1593.803 | 1009.989 | 2456.109 | 125.11 | 10.08 |
| copy_long | 0.1.8 | 107.806 | 81.553 | 182.013 | 1790.55 | 32.29 |
| copy_long | C | 156.738 | 117.725 | 194.013 | 1231.56 | 15.33 |
| copy_long | Rust | 254.425 | 191.221 | 334.045 | 758.70 | 28.33 |
| copy_short | 0.1.8 | 98.908 | 74.776 | 138.171 | 1951.63 | 32.25 |
| copy_short | C | 196.396 | 147.107 | 231.384 | 982.87 | 16.12 |
| copy_short | Rust | 260.711 | 200.362 | 337.410 | 740.41 | 28.07 |
| copy_rle | 0.1.8 | 90.906 | 66.452 | 159.526 | 2123.43 | 32.29 |
| copy_rle | C | 333.831 | 307.297 | 429.195 | 578.23 | 16.08 |
| copy_rle | Rust | 397.590 | 307.859 | 486.613 | 485.51 | 28.25 |

### Small q5 phase diagnostics

Separate instrumented builds used 21 alternating pairs of 512 × 50 packets. Each cell is the median accumulated time per 25,600 packets. The total is the median of per-run totals. Pion timestamps bracket the decoder, compressed header reader and body. The Google C v1.1.0 stream driver brackets output allocation through decoder destruction, with boundaries before the compressed header, before body setup and at meta-block completion. Body includes output preparation. Finish includes C output delivery and cleanup. Packet framing and the final checksum are outside the probes. These diagnostic numbers include clock overhead.

| Phase | Pion µs | C µs | Pion − C µs | C/Pion |
| --- | ---: | ---: | ---: | ---: |
| Init + stream header | 2928.9 | 4095.3 | -1166.5 | 1.398 |
| Compressed header + trees | 36033.0 | 25104.2 | +10928.8 | 0.697 |
| Body | 30325.7 | 29501.6 | +824.1 | 0.973 |
| Finish | 3289.5 | 5477.2 | -2187.7 | 1.665 |
| Total | 72333.8 | 64178.3 | +8155.5 | 0.887 |
