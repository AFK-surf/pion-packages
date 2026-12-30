# `brotli` (`v0.1.9`)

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

Version 0.1.9 groups code-length symbols by bit length and builds a 32-byte lookup table. The same per-decode workspace holds the histogram and packed symbols. Single-tree headers return the three root arrays directly.

### Version 0.1.8

Version 0.1.8 shares a single 82-slot workspace across code-length histograms, canonical cursors and the length decoder. Direct roots now handle variable-length insertions, dictionary references and overlap. A command that runs out of lookahead resumes at its original bit position. Full eight-bit literal trees use bit reversal. If a context map references such a tree, dispatch once per meta-block so the ordinary loop requires no extra per-literal branch. The static dictionary is stored as immutable bytes for bounded bulk copies.

The Linux x86_64 measurements used a Ryzen 7 PRO 8845HS, CPU 11 with a shared `flock`, Pion `eddb5a0e` in release mode for both versions (0.1.7 at `cb332355`), Rust `brotli 7.0.0` in release mode and system `libbrotlidec 1.1.0`. The main C driver used `-O3` and the audit C driver used `-O2`. Every batch used one warmup, rotating order and identical stdout SHA-256 across implementations and rounds. Times include process startup, input and the final digest. Times are medians. Ratios are paired geometric means of reference time divided by Pion time with two-sided 95% Student t intervals on log ratios. Median Δ compares 0.1.8 with 0.1.7.

Web and the command stream beat C. All four beat Rust. WOFF2 did not show a statistically clear change versus 0.1.7 or a clear lead over C. Small improved by 11.57% in median time relative to 0.1.7 and still trails C. The command stream regressed by 3.62% in median time versus 0.1.7. This first batch overlapped the package audit. The earlier Web increase of 0.50% for 0.1.7 versus 0.1.6 was inconclusive.

Run `sh packages/brotli/bench/run_bench.sh` to generate the main corpora and binaries. Include the 0.1.7 binary in each invocation of `scripts/bench_compare.py`. Each process decodes ten times, including 512 packets per iteration for Small. Generate the additional streams with `audit/hotpath_gen.py` after the audit build. The main command workload uses `decode hp_cmds.br 10`. WOFF2 uses 301 rounds and the other main workloads use 101 each.

The separate audit runs use the audit binaries in `bench` mode, with iterations set to 200,000,000 divided by the decoded size, rounded down and clamped to 3–400. The Rust driver uses its regular decode loop and prints the final length and decimal FNV-1a in the same format as the audit drivers.

### Main workloads

| Workload | Rounds | 0.1.8 ms | 0.1.7 ms | Old/Pion [95% CI] | Median Δ | Rust ms | Rust/Pion [95% CI] | C ms | C/Pion [95% CI] |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 101 | 18.697 | 18.718 | 0.993 [0.957, 1.030] | -0.11% | 30.649 | 1.669 [1.614, 1.726] | 23.989 | 1.304 [1.250, 1.359] |
| WOFF2 q11 | 301 | 21.442 | 21.469 | 0.987 [0.963, 1.011] | -0.12% | 27.126 | 1.247 [1.214, 1.281] | 21.279 | 0.993 [0.969, 1.018] |
| Small q5 | 101 | 25.583 | 28.930 | 1.134 [1.094, 1.176] | -11.57% | 66.317 | 2.619 [2.511, 2.731] | 23.105 | 0.888 [0.850, 0.927] |
| hp_cmds | 101 | 45.364 | 43.779 | 0.969 [0.948, 0.990] | +3.62% | 109.977 | 2.393 [2.344, 2.444] | 65.945 | 1.440 [1.412, 1.468] |

| Workload | Decoder | Median ms | Min ms | P95 ms | MB/s | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 0.1.8 | 18.697 | 15.589 | 26.941 | 1121.66 | 5.98 |
| Web q6 | 0.1.7 | 18.718 | 15.854 | 27.314 | 1120.41 | 5.97 |
| Web q6 | Rust | 30.649 | 25.368 | 43.830 | 684.26 | 9.59 |
| Web q6 | C | 23.989 | 18.956 | 41.093 | 874.22 | 9.00 |
| WOFF2 q11 | 0.1.8 | 21.442 | 14.296 | 33.936 | 489.03 | 4.08 |
| WOFF2 q11 | 0.1.7 | 21.469 | 13.230 | 30.937 | 488.42 | 4.07 |
| WOFF2 q11 | Rust | 27.126 | 19.088 | 40.672 | 386.55 | 6.43 |
| WOFF2 q11 | C | 21.279 | 15.446 | 33.573 | 492.77 | 5.96 |
| Small q5 | 0.1.8 | 25.583 | 22.153 | 59.758 | 106.42 | 2.11 |
| Small q5 | 0.1.7 | 28.930 | 23.954 | 71.981 | 94.11 | 2.10 |
| Small q5 | Rust | 66.317 | 58.098 | 167.958 | 41.05 | 2.49 |
| Small q5 | C | 23.105 | 19.179 | 47.862 | 117.83 | 2.11 |
| hp_cmds | 0.1.8 | 45.364 | 35.129 | 56.379 | 276.45 | 9.49 |
| hp_cmds | 0.1.7 | 43.779 | 34.851 | 56.649 | 286.46 | 9.47 |
| hp_cmds | Rust | 109.977 | 85.304 | 128.411 | 114.03 | 11.06 |
| hp_cmds | C | 65.945 | 53.137 | 74.874 | 190.17 | 10.20 |

### Independent audit workloads

| Workload | Rounds | Pion ms | Rust ms | Rust/Pion [95% CI] | C ms | C/Pion [95% CI] |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| dict | 21 | 535.249 | 950.082 | 1.774 [1.712, 1.839] | 679.489 | 1.267 [1.233, 1.303] |
| literals | 21 | 171.744 | 1371.101 | 8.174 [7.800, 8.565] | 391.404 | 2.318 [2.200, 2.442] |
| literals_cm | 21 | 977.448 | 1854.143 | 1.982 [1.866, 2.104] | 1357.008 | 1.363 [1.275, 1.457] |
| cmds | 21 | 425.876 | 1078.139 | 2.572 [2.416, 2.739] | 541.630 | 1.282 [1.211, 1.357] |
| copy_long | 21 | 67.362 | 142.347 | 2.207 [2.118, 2.301] | 105.554 | 1.624 [1.548, 1.703] |
| copy_short | 21 | 92.091 | 260.650 | 2.710 [2.585, 2.842] | 181.337 | 1.972 [1.902, 2.044] |
| copy_rle | 21 | 107.200 | 359.004 | 3.392 [3.272, 3.516] | 311.456 | 3.029 [2.857, 3.211] |

| Workload | Decoder | Median ms | Min ms | P95 ms | MB/s | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| dict | 0.1.8 | 535.249 | 497.793 | 623.370 | 372.62 | 5.26 |
| dict | C | 679.489 | 647.072 | 773.806 | 293.52 | 5.66 |
| dict | Rust | 950.082 | 895.631 | 1103.561 | 209.93 | 20.09 |
| literals | 0.1.8 | 171.744 | 147.121 | 224.089 | 1160.04 | 4.82 |
| literals | C | 391.404 | 362.435 | 478.677 | 509.01 | 7.23 |
| literals | Rust | 1371.101 | 1233.149 | 1696.794 | 145.31 | 15.23 |
| literals_cm | 0.1.8 | 977.448 | 765.180 | 1455.665 | 203.83 | 4.95 |
| literals_cm | C | 1357.008 | 1150.103 | 1646.792 | 146.82 | 6.94 |
| literals_cm | Rust | 1854.143 | 1731.011 | 2509.589 | 107.45 | 13.20 |
| cmds | 0.1.8 | 425.876 | 364.915 | 562.790 | 468.22 | 9.46 |
| cmds | C | 541.630 | 465.375 | 726.683 | 368.15 | 8.57 |
| cmds | Rust | 1078.139 | 929.225 | 1512.335 | 184.95 | 10.19 |
| copy_long | 0.1.8 | 67.362 | 55.597 | 80.176 | 2865.59 | 32.23 |
| copy_long | C | 105.554 | 98.612 | 127.203 | 1828.75 | 16.20 |
| copy_long | Rust | 142.347 | 135.827 | 167.075 | 1356.06 | 28.44 |
| copy_short | 0.1.8 | 92.091 | 73.089 | 106.983 | 2096.11 | 32.24 |
| copy_short | C | 181.337 | 145.786 | 195.647 | 1064.50 | 16.20 |
| copy_short | Rust | 260.650 | 182.052 | 283.707 | 740.58 | 28.04 |
| copy_rle | 0.1.8 | 107.200 | 74.533 | 120.417 | 1800.67 | 32.19 |
| copy_rle | C | 311.456 | 308.964 | 323.202 | 619.77 | 14.39 |
| copy_rle | Rust | 359.004 | 298.690 | 371.704 | 537.69 | 25.06 |

### Small q5 phase diagnostics

Separate instrumented builds used 21 alternating pairs of 512 × 50 packets. Each cell is the median accumulated time per 25,600 packets. The total is the median of per-run totals. Pion timestamps bracket the decoder, compressed header reader and body. The Google C v1.1.0 stream driver brackets output allocation through decoder destruction, with boundaries before the compressed header, before body setup and at meta-block completion. Body includes output preparation. Finish includes C output delivery and cleanup. Packet framing and the final checksum are outside the probes. These diagnostic numbers include clock overhead.

| Phase | Pion µs | C µs | Pion − C µs | C/Pion |
| --- | ---: | ---: | ---: | ---: |
| Init + stream header | 4184.0 | 5427.5 | -1243.5 | 1.297 |
| Compressed header + trees | 51347.2 | 31455.9 | +19891.4 | 0.613 |
| Body | 42215.8 | 37970.7 | +4245.1 | 0.899 |
| Finish | 4613.1 | 7007.3 | -2394.2 | 1.519 |
| Total | 102108.9 | 86302.2 | +15806.7 | 0.845 |

### Independent repeat

After the package audit, we repeated the main suite and the independent literals_cm case with the same uninstrumented binaries, inputs, lock and CPU. The one-minute load stayed above 16 during the initial wait. We then took the next queued slot. Load was 29.55 at start and 16.13 at finish. The two batches are reported separately. WOFF2 median time rose 0.08% versus 0.1.7 with an inconclusive interval. Its lower speedup bound versus C was 1.035. Web and hp_cmds intervals versus 0.1.7 include parity. The earlier hp_cmds regression did not reproduce. Small took 12.97% less time than 0.1.7 and still trailed C. Separate probes again show the largest gap in compressed header and tree decoding.

| Workload | Rounds | 0.1.8 ms | 0.1.7 ms | Old/Pion [95% CI] | Median Δ | Rust ms | Rust/Pion [95% CI] | C ms | C/Pion [95% CI] |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 101 | 20.550 | 21.218 | 1.028 [0.948, 1.114] | -3.15% | 34.234 | 1.712 [1.541, 1.904] | 27.237 | 1.292 [1.175, 1.420] |
| WOFF2 q11 | 301 | 12.280 | 12.270 | 1.002 [0.992, 1.012] | +0.08% | 15.389 | 1.238 [1.225, 1.251] | 12.980 | 1.044 [1.035, 1.054] |
| Small q5 | 101 | 14.971 | 17.203 | 1.152 [1.133, 1.171] | -12.97% | 36.686 | 2.465 [2.421, 2.509] | 13.419 | 0.904 [0.890, 0.918] |
| hp_cmds | 101 | 32.680 | 33.203 | 0.997 [0.973, 1.021] | -1.58% | 76.696 | 2.316 [2.257, 2.376] | 50.415 | 1.508 [1.480, 1.537] |

| Workload | Decoder | Median ms | Min ms | P95 ms | MB/s | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 0.1.8 | 20.550 | 13.596 | 80.894 | 1020.52 | 5.98 |
| Web q6 | 0.1.7 | 21.218 | 13.190 | 82.250 | 988.37 | 5.97 |
| Web q6 | Rust | 34.234 | 20.131 | 136.800 | 612.59 | 9.58 |
| Web q6 | C | 27.237 | 15.812 | 121.677 | 769.97 | 9.00 |
| WOFF2 q11 | 0.1.8 | 12.280 | 10.963 | 18.078 | 853.90 | 4.08 |
| WOFF2 q11 | 0.1.7 | 12.270 | 10.895 | 18.364 | 854.59 | 4.07 |
| WOFF2 q11 | Rust | 15.389 | 13.334 | 22.838 | 681.38 | 6.50 |
| WOFF2 q11 | C | 12.980 | 11.395 | 17.828 | 807.85 | 5.97 |
| Small q5 | 0.1.8 | 14.971 | 13.271 | 20.242 | 181.85 | 2.11 |
| Small q5 | 0.1.7 | 17.203 | 15.765 | 23.012 | 158.26 | 2.10 |
| Small q5 | Rust | 36.686 | 33.754 | 50.533 | 74.21 | 2.50 |
| Small q5 | C | 13.419 | 12.245 | 18.082 | 202.89 | 2.10 |
| hp_cmds | 0.1.8 | 32.680 | 27.703 | 41.758 | 383.75 | 9.49 |
| hp_cmds | 0.1.7 | 33.203 | 28.051 | 40.277 | 377.71 | 9.48 |
| hp_cmds | Rust | 76.696 | 62.511 | 100.310 | 163.52 | 11.18 |
| hp_cmds | C | 50.415 | 43.186 | 58.803 | 248.75 | 10.20 |

Separate audit driver

| Workload | Rounds | Pion ms | Rust ms | Rust/Pion [95% CI] | C ms | C/Pion [95% CI] |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| literals_cm | 21 | 769.842 | 1663.426 | 2.021 [1.810, 2.256] | 1202.906 | 1.542 [1.339, 1.775] |

| Workload | Decoder | Median ms | Min ms | P95 ms | MB/s | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| literals_cm | 0.1.8 | 769.842 | 703.211 | 982.607 | 258.79 | 4.93 |
| literals_cm | C | 1202.906 | 1124.063 | 1577.632 | 165.62 | 7.21 |
| literals_cm | Rust | 1663.426 | 1494.357 | 1848.460 | 119.77 | 13.43 |

Small q5 phase probes, 21 pairs

| Phase | Pion µs | C µs | Pion − C µs | C/Pion |
| --- | ---: | ---: | ---: | ---: |
| Init + stream header | 3850.7 | 4174.8 | -324.1 | 1.084 |
| Compressed header + trees | 43548.9 | 24876.3 | +18672.6 | 0.571 |
| Body | 35622.7 | 29261.2 | +6361.5 | 0.821 |
| Finish | 4045.8 | 5492.5 | -1446.8 | 1.358 |
| Total | 87068.0 | 63804.8 | +23263.2 | 0.733 |
