# `lepton` (`v0.1.1`)

Pure-Pion lossless JPEG recompression codec for 8-bit sequential (`SOF0` / `SOF1`) and progressive (`SOF2`) JPEG streams, **1:1 wire-compatible with Dropbox / Microsoft [`lepton_jpeg`](https://crates.io/crates/lepton_jpeg) `0.5.8` (`0xCF 0x84` v1)**. Zero `extern "C"`, zero `World` dependency, Wasm32-compatible, with only `flate` as an in-repo dependency.

## Overview

`lepton` decodes JPEG entropy-coded scans into quantized 8×8 DCT coefficient blocks, recompresses those coefficients with Dropbox Lepton v1's VP8 adaptive arithmetic coder (`VPXBoolWriter` / `VPXBoolReader`), integer IDCT edge/DC predictors, and context models, and wraps the preserved JPEG header (`HDR`), pad bit (`P0D`), thread handoffs (`HH`), and optional trailing data (`GRB`) in a zlib-compressed Lepton header followed by `CMP`, multiplexed partition blocks, and the 4-byte file size footer. Decoding supports multi-partition (`1..=16` threads) `.lep` files produced by Rust `lepton_jpeg` or C++ Dropbox Lepton, restoring the exact original JPEG bytes bit-for-bit.

## Public API

```pion
import "lepton"

pub fn encode(jpeg : Bytes) -> Result[Bytes, String]
pub fn decode(data : Bytes) -> Result[Bytes, String]
```

- `encode(jpeg)`: parses an 8-bit sequential (`SOF0` / `SOF1`) or progressive (`SOF2`) JPEG stream (1–3 components, sampling factors ≤ 2), encodes it into Dropbox Lepton v1 (`0xCF 0x84`), verifies byte-exact roundtrip via `decode`, and returns the `.lep` payload. Returns `Err(String)` on unsupported JPEG features, non-canonical bitstreams, malformed input, or limit violations.
- `decode(data)`: validates the Dropbox Lepton v1 (`0xCF 0x84`) header and footer, inflates the zlib-compressed Lepton header, demultiplexes all `1..=16` partitions, decodes all DCT coefficient blocks in-place, and restores the exact original JPEG bytes.

## Format & Security Limits

- **Scope**: 8-bit sample precision baseline sequential (`SOF0`), extended sequential (`SOF1`), and progressive (`SOF2`) JPEGs with Huffman coding (1–3 components, 4:4:4 / 4:2:2 / 4:2:0 / grayscale, optional `DRI` restart intervals). 4-component CMYK, sampling factors > 2, arithmetic-coded, lossless (`SOF3`), and 12-bit JPEGs are rejected cleanly with `Err` (matching `lepton_jpeg 0.5.8`).
- **Wire format**: Dropbox / Microsoft Lepton v1 (`0xCF 0x84 0x01`, `'Z'` baseline / `'X'` progressive, 28-byte fixed header with `MS` flags `0x83`, zlib-compressed `HDR`/`P0D`/`HH`/`EEE`/`GRB` header, `CMP` marker, multiplexed partition packets, 4-byte LE size footer). Fully bidirectional wire-compatible with Rust `lepton_jpeg 0.5.8` (including multi-partition `num_threads >= 2` streams).
- **License**: MIT (matching `AFK-surf/pion-packages`).
- **Hard security limits** (enforced symmetrically in `encode` and `decode`):
  - `max_total_blocks = 1,048,576` (8×8 DCT blocks)
  - `max_jpeg_scans = 1,024`
  - `max_output_bytes = 67,108,864` (64 MiB)
  - `max_meta_bytes = 16,777,216` (16 MiB)

## Verification

```sh
sh scripts/verify.sh packages/lepton
sh packages/lepton/bench/run_bench.sh
```

- **Unit tests**: 15 / 15 `lepton` tests pass, covering minimal and photographic sequential/progressive JPEGs, 4:2:0/4:2:2/4:4:4/grayscale sampling, `DRI` restart intervals, `Al=5` progressive scans, `jpegtran -progressive -optimize`, multi-partition (`num_threads == 2`) decode, 16-bit edge predictor boundary (`d == -32768`), truncated partition with valid footer rejection, trailing bytes after `EOI`, clean rejection of unsupported features (CMYK, DC > 1024, non-canonical trailing ZRLs / extra `0xFF` before RST / mixed pad bits), adversarial header/thread-count bombs, and deterministic mutation fuzzing.
- **Cross-language wire interop** (`packages/lepton/bench/run_bench.sh`): verifies both **Pion `encode` → Rust `lepton_jpeg 0.5.8` `decode`** and **Rust `lepton_jpeg 0.5.8` `encode` → Pion `decode`** on 512×512 (`SOF0` / `SOF2`) and >125 KB 1024×1024 multi-partition (`num_threads >= 2`, `SOF0` / `SOF2`) JPEGs with identical SHA-256.

## Benchmarks

Head-to-head against Rust [`lepton_jpeg`](https://crates.io/crates/lepton_jpeg) `0.5.8` (`--release`, `DEFAULT_THREAD_POOL`), measured on Linux `x86_64` via `sh packages/lepton/bench/run_bench.sh` (`--warmup 1 --rounds 5`, strictly interleaved):

| Workload | Pion Median (ms) | Pion Min / P95 (ms) | Pion MB/s | Pion RSS | Rust Median (ms) | Rust MB/s | Rust RSS | Speedup (vs Rust) | Pion Size | Rust Size |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline 512×512 RGB (`SOF0`, 50,288 B) Roundtrip ×10 | 525.095 | 478.215 / 696.895 | 0.96 | 10.75 MiB | 93.060 | 5.40 | 6.75 MiB | 0.18x | **36,325 B (−27.77%)** | 36,349 B (−27.72%) |
| Progressive 512×512 Luma (`SOF2`, 44,142 B) Roundtrip ×10 | 453.141 | 373.519 / 594.212 | 0.97 | 9.11 MiB | 108.200 | 4.08 | 5.93 MiB | 0.24x | **32,523 B (−26.32%)** | 32,551 B (−26.26%) |
| Baseline 512×512 RGB (`SOF0`, 50,288 B) Decode ×10 | 153.671 | 149.026 / 159.093 | 3.27 | 6.45 MiB | 52.124 | 9.65 | 5.37 MiB | 0.34x | — | — |
