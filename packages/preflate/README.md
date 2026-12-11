# `preflate` (`v0.1.1`)

Pure-Pion bit-exact **RFC 1951 DEFLATE** stream analyzer and reconstructor, **1:1 wire-compatible with Rust [`preflate-rs`](https://crates.io/crates/preflate-rs) `0.7.6`** (`bitcode 0.6` `ReconstructionData` + VP8/CABAC adaptive arithmetic correction stream). Zero `extern "C"`, zero `World` dependency, and full Native + Wasm32 support. Only depends on in-repo [`flate`](../flate).

`preflate` splits an arbitrary raw RFC 1951 DEFLATE bitstream into:
1. Its uncompressed **`plain`** bytes, and
2. A **`preflate-rs 0.7.6` compatible `ReconstructionData`** (`corrections`) stream that records only the minimal deviations from a deterministic LZ77 + Huffman predictor.

Given `(corrections, plain)`, `reencode` deterministically reconstructs the **exact original raw DEFLATE bitstream bit-for-bit**, and is fully bidirectional wire-compatible with Rust `preflate-rs 0.7.6` (`preflate_whole_deflate_stream` ↔ `recreate_whole_deflate_stream`).

## Features

- **Bit-Exact RFC 1951 Coverage**:
  - Stored (`BTYPE=00`), fixed Huffman (`BTYPE=01`), and dynamic Huffman (`BTYPE=10`) blocks, including multi-block streams, empty blocks, sync-flush blocks, 32 KiB sliding-window boundaries, overlapping RLE matches, and trailing bytes after the final block (`compressed_size`).
  - Dynamic Huffman edge cases including `HDIST=32`, 15-bit tree depth boundaries, and RLE code-length repeats.
- **1:1 `preflate-rs 0.7.6` Wire Compatibility**:
  - Exact `bitcode 0.6` encoding/decoding of `ReconstructionData` (`TokenPredictorParameters` + `Vec<u8>` CABAC corrections).
  - Exact VP8/CABAC adaptive arithmetic coder (`cabac 0.15` `VP8Reader` / `VP8Writer`) and `Model` / `TokenPredictor` / `TreePredictor` / `HashChain` (`Zlib`, `MiniZFast`, `Libdeflate4`, `Libdeflate4Fast`, `ZlibNG`, `RandomVector`, `Crc32cHash`).
- **Security & Decompression-Bomb Limits**:
  - `analyze_limited(deflate, plain_limit)` enforces `plain_limit` incrementally via subtraction checks without preallocating untrusted sizes (`plain_limit < 0` is rejected immediately).
  - Strict validation of decoded `TokenPredictorParameters`, `bitcode` bounds, dynamic Huffman Kraft legality, empty-block bounds, and `BFINAL` / plain-length end-of-stream consistency.
  - Malformed streams and corrupted `corrections` return explicit `Err(String)` with zero panics and zero Wasm32 traps.

## Public API

```pion
pub struct PreflateResult {
  pub compressed_size : Int
  pub corrections : Bytes
  pub plain : Bytes
}

pub fn analyze(deflate : Bytes) -> Result[PreflateResult, String]
pub fn analyze_limited(deflate : Bytes, plain_limit : Int) -> Result[PreflateResult, String]
pub fn reencode(corrections : Bytes, plain : Bytes) -> Result[Bytes, String]
```

## Verification

```sh
sh scripts/verify.sh packages/preflate
sh packages/preflate/bench/run_bench.sh
```

- **Unit & Security Suite**: `pionc test --json packages/preflate` — **10 / 10 `preflate` tests passing**, covering `flate` L0–L9 roundtrips, real-world Python `zlib` / PNG / QPDF streams, `windowBits` 9..12 and `Z_FILTERED`, mixed `Stored` + empty `Fixed(EOB)` (`min_len = u32::MAX`), trailing bytes, dynamic Huffman edge cases, `plain_limit` bomb rejection, `bitcode` parameter/truncation/OOM guards, and mutation fuzzing.
- **4-Way Cross-Language Wire Interop** (`packages/preflate/bench/run_bench.sh`): verifies `pion->pion`, `rust->rust`, **`rust->pion`**, and **`pion->rust`** byte-exact SHA-256 reconstruction on zlib L1, L6, and L9 (`964,166 B` corpus), with identical correction-stream sizes (`28 B == 28 B` at L1, `7,166 B == 7,166 B` at L6, `8,744 B == 8,744 B` at L9).

## License

MIT (matching `AFK-surf/pion-packages`).
