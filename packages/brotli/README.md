# `brotli` (`v0.1.6`)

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

Version 0.1.6 packs both length bases, bit widths, the distance context and the copy mask into one 64-bit command lookup. It updates the command table offset only at block switches and counts code lengths during parsing. With existing history, unsplit blocks with direct lookup tables can decode short commands from one word. The general loop resumes at the first unsupported command.

Each process decodes the input ten times, including startup, input and a final FNV digest. The baseline is 0.1.5 at `bc3160e4`. On Linux x86_64 (Ryzen 7 PRO 8845HS, CPU 11), Pion `1c9c44f7` and Rust `brotli 7.0.0` used release builds. The C driver used `-O3` with system `libbrotlidec 1.1.0`. After one warmup, the three implementations rotated every round with matching stdout SHA-256 throughout. Web and Small used 101 rounds, the synthetic WOFF2 payload 301 and the separate command probe 31.

Install the Brotli CLI, development headers and pkg-config. To repeat the main workloads with 301 rounds each, run

```sh
ROUNDS=301 flock ~/.cache/shelf/.bench-cpu.lock taskset -c 11 sh packages/brotli/bench/run_bench.sh
```

For the command probe, use the same three benchmark binaries with `decode hp_cmds.br 10` on the stream from `audit/hotpath_gen.py`. The audit driver uses a different iteration count.

Changes compare Pion 0.1.6 with 0.1.5 in separate runs on a shared CPU. Ratios divide the reference median by the new Pion median in the same run. LB95 is the one-sided 95% lower bound for the geometric mean of paired ratios. For each round take the log of reference time divided by Pion time, subtract the Student t critical value times the standard error from the sample mean, then exponentiate. Small remains slower than C. Its median per-process peak RSS was 2044 KiB on 0.1.5 and 2040 KiB on 0.1.6. The table reports maxima.

| Workload | Total | Median Δ | MB/s Δ | Peak RSS Δ | vs Rust (LB95) | vs C (LB95) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 20 MiB | -5.6% | +5.9% | -0.1% | 1.705× (1.620×) | 1.355× (1.282×) |
| WOFF2 q11 | 10 MiB | +1.6% | -1.6% | +0.1% | 1.278× (1.239×) | 1.038× (1.023×) |
| Small q5 | 5,120 pkts | -8.1% | +8.8% | -0.2% | 2.222× (2.152×) | 0.770× (0.743×) |
| `hp_cmds` | 12.54 MB | -32.4% | +47.8% | +0.6% | 1.082× (1.018×) | 0.663× (0.620×) |

| Workload | Pion version | Decoder | Median ms | Min ms | P95 ms | MB/s | Peak RSS MiB |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 0.1.5 | Pion | 20.462 | 17.779 | 25.964 | 1024.89 | 5.97 |
| Web q6 | 0.1.5 | Rust | 34.558 | 26.972 | 38.297 | 606.85 | 9.72 |
| Web q6 | 0.1.5 | C | 28.002 | 21.108 | 30.606 | 748.93 | 9.22 |
| Web q6 | 0.1.6 | Pion | 19.325 | 17.376 | 24.684 | 1085.20 | 5.97 |
| Web q6 | 0.1.6 | Rust | 32.945 | 27.954 | 39.163 | 636.56 | 9.66 |
| Web q6 | 0.1.6 | C | 26.182 | 21.628 | 30.706 | 800.99 | 9.00 |
| WOFF2 q11 | 0.1.5 | Pion | 21.827 | 17.924 | 26.515 | 480.40 | 4.07 |
| WOFF2 q11 | 0.1.5 | Rust | 26.329 | 21.931 | 30.223 | 398.27 | 6.48 |
| WOFF2 q11 | 0.1.5 | C | 21.259 | 18.146 | 23.200 | 493.24 | 5.96 |
| WOFF2 q11 | 0.1.6 | Pion | 22.177 | 14.750 | 39.650 | 472.83 | 4.07 |
| WOFF2 q11 | 0.1.6 | Rust | 28.336 | 21.595 | 47.092 | 370.06 | 6.48 |
| WOFF2 q11 | 0.1.6 | C | 23.016 | 17.027 | 40.023 | 455.58 | 5.96 |
| Small q5 | 0.1.5 | Pion | 29.310 | 26.761 | 34.380 | 92.89 | 2.10 |
| Small q5 | 0.1.5 | Rust | 60.628 | 56.446 | 77.799 | 44.91 | 2.51 |
| Small q5 | 0.1.5 | C | 20.851 | 19.671 | 28.244 | 130.57 | 2.10 |
| Small q5 | 0.1.6 | Pion | 26.944 | 20.486 | 35.583 | 101.04 | 2.09 |
| Small q5 | 0.1.6 | Rust | 59.867 | 55.114 | 74.592 | 45.48 | 2.46 |
| Small q5 | 0.1.6 | C | 20.756 | 19.136 | 25.531 | 131.17 | 2.10 |
| `hp_cmds` | 0.1.5 | Pion | 140.573 | 128.065 | 153.490 | 89.21 | 9.89 |
| `hp_cmds` | 0.1.5 | Rust | 100.846 | 91.632 | 115.485 | 124.36 | 9.18 |
| `hp_cmds` | 0.1.5 | C | 61.776 | 56.905 | 68.377 | 203.01 | 9.39 |
| `hp_cmds` | 0.1.6 | Pion | 95.084 | 90.603 | 111.310 | 131.89 | 9.95 |
| `hp_cmds` | 0.1.6 | Rust | 102.876 | 81.531 | 111.653 | 121.90 | 9.22 |
| `hp_cmds` | 0.1.6 | C | 63.066 | 55.832 | 67.716 | 198.85 | 9.36 |
