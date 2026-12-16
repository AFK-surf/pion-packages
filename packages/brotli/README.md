# `brotli` (`v0.1.7`)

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

Version 0.1.7 copies the initialized output once when growing the buffer. In unsplit blocks with history, a joint prefix table can decode a fixed-length command, one literal and a distance prefix in a single lookup. It needs at most 4,096 entries and is built only for blocks of at least 32 KiB. Other commands resume at the same bit position in the regular loop.

On Linux x86_64 (Ryzen 7 PRO 8845HS, CPU 11), both Pion builds used `d599b924` in release mode. The baseline was 0.1.6 at `7e066d49`. Rust used `brotli 7.0.0` in release mode and the C driver used `-O3` with system `libbrotlidec 1.1.0`. Each process decodes ten times, including startup, input and a final FNV digest. All four implementations rotated every round with matching stdout SHA-256. Web combines 101 and 200 rounds with one warmup per batch.

Install the Brotli CLI, development headers and pkg-config. To repeat the main workloads with 301 rounds each, run

```sh
ROUNDS=301 flock ~/.cache/shelf/.bench-cpu.lock taskset -c 11 sh packages/brotli/bench/run_bench.sh
```

For the command probe, use the same three benchmark binaries with `decode hp_cmds.br 10` on the stream from `audit/hotpath_gen.py`. The audit driver uses a different iteration count.

To compare both versions, add the baseline executable to each `bench_compare.py` invocation with the same arguments as the current Pion binary. Changes are relative to 0.1.6. Ratios divide reference medians by the new Pion median. LB95 is the one-sided 95% lower bound on paired geometric mean speedup using Student's t on log ratios. RSS shows maxima. Small still trails C. Neither Web nor WOFF2 changed significantly relative to 0.1.6.

| Workload | Rounds | Median Δ | MB/s Δ | Peak RSS Δ | vs 0.1.6 (LB95) | vs Rust (LB95) | vs C (LB95) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 301 | +0.50% | -0.50% | +0.00% | 0.995× (0.989×) | 1.594× (1.584×) | 1.258× (1.269×) |
| WOFF2 q11 | 301 | -0.42% | +0.42% | +0.00% | 1.004× (0.993×) | 1.268× (1.251×) | 1.065× (1.047×) |
| Small q5 | 101 | -4.15% | +4.33% | +0.00% | 1.043× (1.004×) | 2.318× (2.177×) | 0.803× (0.775×) |
| `hp_cmds` | 101 | -58.72% | +142.26% | -4.22% | 2.423× (2.389×) | 2.327× (2.298×) | 1.546× (1.548×) |

| Workload | Decoder | Median ms | Min ms | P95 ms | MB/s | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Web q6 | Pion 0.1.6 | 16.335 | 11.025 | 21.422 | 1283.81 | 5.98 |
| Web q6 | Pion 0.1.7 | 16.417 | 10.922 | 21.346 | 1277.44 | 5.98 |
| Web q6 | Rust | 26.171 | 17.032 | 35.151 | 801.33 | 9.70 |
| Web q6 | C | 20.645 | 14.147 | 29.379 | 1015.81 | 9.19 |
| WOFF2 q11 | Pion 0.1.6 | 12.945 | 11.179 | 15.765 | 810.02 | 4.09 |
| WOFF2 q11 | Pion 0.1.7 | 12.890 | 11.441 | 15.427 | 813.45 | 4.09 |
| WOFF2 q11 | Rust | 16.348 | 14.217 | 20.034 | 641.41 | 6.47 |
| WOFF2 q11 | C | 13.724 | 11.885 | 16.420 | 764.05 | 6.01 |
| Small q5 | Pion 0.1.6 | 29.955 | 19.732 | 44.269 | 90.89 | 2.11 |
| Small q5 | Pion 0.1.7 | 28.712 | 19.459 | 48.514 | 94.82 | 2.11 |
| Small q5 | Rust | 66.561 | 42.721 | 86.738 | 40.90 | 2.52 |
| Small q5 | C | 23.054 | 13.716 | 35.610 | 118.09 | 2.11 |
| `hp_cmds` | Pion 0.1.6 | 65.543 | 59.320 | 72.982 | 191.34 | 9.91 |
| `hp_cmds` | Pion 0.1.7 | 27.055 | 24.446 | 32.798 | 463.55 | 9.50 |
| `hp_cmds` | Rust | 62.953 | 58.663 | 68.936 | 199.21 | 11.02 |
| `hp_cmds` | C | 41.831 | 39.634 | 51.329 | 299.80 | 10.04 |
