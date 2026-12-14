# `zstd`

Pure Pion implementation of **Zstandard (RFC 8878)** compression and decompression, one-shot and **streaming**, and **xxHash64**, with zero external dependencies, zero `extern "C"`, zero `World` requirement, zero floating-point arithmetic, and zero module-level mutable state. Native and Wasm32 run the same code and produce the same bytes.

## Features

- **Complete RFC 8878 Decompressor** (one-shot `decompress` and streaming `ZstdStreamDecoder`):
  - Standard frames (`0xFD2FB528`) and Skippable frames (`0x184D2A50..0x184D2A5F`), including multi-frame concatenation with interleaved skippable frames.
  - Full `Frame_Header_Descriptor` parsing (`Frame_Content_Size` 0/1/2/4/8-byte with `+256` 2-byte offset, `Single_Segment_flag`, `Content_Checksum_flag`, `Dictionary_ID_flag`, strict rejection of non-zero `Reserved_bit`, and `UnsupportedDictionary` on non-zero dictionary IDs).
  - Exact `Window_Descriptor` decoding (`Exponent`/`Mantissa`) and `Block_Maximum_Size = min(Window_Size, 128 KiB)` enforcement.
  - All block types: `Raw_Block`, `RLE_Block`, `Compressed_Block`, with strict rejection of `Reserved` block type `3`.
  - Complete `Literals_Section`: `Raw`, `RLE`, `Compressed` (both FSE-compressed and Direct 4-bit Huffman weights, 1-stream and 4-stream backward bitstreams), and `Treeless` (per-frame Huffman table reuse with rejection when absent).
  - Complete `Sequences_Section`: 0/1/2/3-byte sequence counts, `Predefined`/`RLE`/`FSE_Compressed`/`Repeat` modes (with strict rejection of non-zero reserved mode bits and missing prior tables), Repeat Offsets 1/2/3 (initial `[1, 4, 8]`, including the `LL == 0` special case), overlapping match copies, exact `Frame_Content_Size` verification, and optional 4-byte `xxHash64` content checksum verification.
- **Streaming decoder** (`ZstdStreamDecoder`):
  - Input cut anywhere (down to one byte at a time, across frame headers, block headers, literals, sequences and checksums). Units that arrive whole are decoded in place; a unit split across calls is gathered in an internal buffer.
  - Output pulled in bounded pieces: `chunk_limit` caps what one call returns and `has_more` says more is ready (call again with empty input); input not decoded yet stays buffered. A block is decoded only after the previous one has been handed out.
  - `whole` / `at_frame_boundary()` report exactly when the input taken so far ends at the end of a frame with all of its output returned; a call that takes no input, produces nothing and ends no frame leaves the mark as it was. `finish()` fails on an empty stream, a cut frame or undrained output.
  - Only the frame window is kept as history (at most two windows plus one block, or the frame itself when its size is declared), so long streams decode in constant memory.
  - Per-call `max_output`, and with `with_limits` a total output limit, a frame-count limit, a buffered-input limit and the per-frame window limit, checked on the frame header **before** any window buffer is allocated.
  - `take_frame_infos()` lists completed frames (compressed size, content size, checksum present, skippable) for frame-by-frame verification of multi-frame streams.
- **Pure Pion RFC 8878 Compressor** (one-shot `compress*`, reusable `ZstdCompressor`, streaming `ZstdStreamEncoder`):
  - Levels `0..=9` after zstd's strategies: `0` = store/RLE, `1..=2` = fast (one hash table), `3..=4` = double fast (8-byte and 5-byte tables), `5` = greedy, `6..=7` = lazy and `8..=9` = lazy2 hash chains; repeat-offset matching and immediate repeat runs.
  - Huffman literals over the full byte alphabet with length-limited (11-bit) codes and FSE-compressed or Direct weight descriptions, RLE and raw literals; sequences with `Predefined` / `RLE` / `FSE_Compressed` / `Repeat` tables chosen per stream by estimated cost; automatic fallback to `RLE_Block` / `Raw_Block` when that is smaller.
  - Optional RFC 8878 4-byte `xxHash64` content checksum.
  - `ZstdStreamEncoder` writes one frame of unknown size: `write` compresses each full block as soon as it is complete, `flush` compresses what is pending so a decoder can produce everything written so far, `finish` ends the frame (and the encoder starts a new one on the next write). Matches reach back across writes and blocks within a sliding window of `2^10..2^23` bytes (1 MiB by default); the checksum is computed incrementally.
  - Standalone `xxhash64(data : Bytes, seed : Int64) -> Int64` integer implementation.
- **Strict DoS Protection (`ZstdLimits`)**:
  - `max_input_bytes` (default `64 MiB`), `max_output_bytes` (default `64 MiB`), `max_window_bytes` (default `8 MiB`), `max_frames` (default `1024`).
  - Any negative limit returns `Err(ZstdError::LimitExceeded(...))`; `0` is strictly enforced.
  - Malicious `Frame_Content_Size` (e.g. 100 GiB), oversized windows and RLE/match Zip Bombs are rejected **before** allocation; one-shot pre-allocation is bounded to `4 MiB` even when the declared `Frame_Content_Size` is larger, and a block may not declare more sequences than its output can hold.

## Public API

```pion
pub val struct ZstdLimits {
  pub max_input_bytes : Int
  pub max_output_bytes : Int
  pub max_window_bytes : Int
  pub max_frames : Int
}

pub enum ZstdError {
  UnexpectedEof(String)
  InvalidMagic(UInt)
  InvalidFrameHeader(String)
  UnsupportedDictionary(UInt)
  InvalidBlockHeader(String)
  InvalidLiteralsHeader(String)
  InvalidHuffmanTable(String)
  InvalidFseTable(String)
  InvalidSequences(String)
  InvalidOffset(String)
  InvalidBitstream(String)
  ChecksumMismatch(String)
  ContentSizeMismatch(String)
  LimitExceeded(String)
  InvalidLevel(Int)
}

pub fn xxhash64(data : Bytes, seed : Int64) -> Int64
pub fn decompress(data : Bytes) -> Result[Bytes, ZstdError]
pub fn decompress_with_limits(data : Bytes, limits : ZstdLimits) -> Result[Bytes, ZstdError]
pub fn compress(data : Bytes) -> Result[Bytes, ZstdError]
pub fn compress_with_level(data : Bytes, level : Int) -> Result[Bytes, ZstdError]
pub fn compress_with_checksum(data : Bytes, level : Int) -> Result[Bytes, ZstdError]
pub fn ZstdCompressor::new() -> ZstdCompressor
pub fn ZstdCompressor::compress(self : ZstdCompressor, data : Bytes, level : Int, with_checksum : Bool) -> Result[Bytes, ZstdError]
pub fn zstd_error_to_string(err : ZstdError) -> String

// Streaming decoder.
pub struct ZstdDecodeOutput {
  pub data : Bytes      // decompressed bytes produced by this call
  pub has_more : Bool   // more output is ready: call again, with empty input if need be
  pub whole : Bool      // the input so far ends exactly at the end of a frame, all output returned
}
pub struct ZstdFrameInfo {
  pub skippable : Bool
  pub compressed_size : Int64
  pub content_size : Int64
  pub has_checksum : Bool
}
pub fn ZstdStreamDecoder::new() -> ZstdStreamDecoder  // 8 MiB window limit, no total limits
pub fn ZstdStreamDecoder::with_limits(limits : ZstdLimits) -> Result[ZstdStreamDecoder, ZstdError]
pub fn ZstdStreamDecoder::decode(self : ZstdStreamDecoder, input : Bytes, max_output : Int, chunk_limit : Int) -> Result[ZstdDecodeOutput, ZstdError]
pub fn ZstdStreamDecoder::at_frame_boundary(self : ZstdStreamDecoder) -> Bool
pub fn ZstdStreamDecoder::finish(self : ZstdStreamDecoder) -> Result[Unit, ZstdError]
pub fn ZstdStreamDecoder::take_frame_infos(self : ZstdStreamDecoder) -> Array[ZstdFrameInfo]
pub fn ZstdStreamDecoder::total_in(self : ZstdStreamDecoder) -> Int64
pub fn ZstdStreamDecoder::total_out(self : ZstdStreamDecoder) -> Int64
pub fn ZstdStreamDecoder::retained_bytes(self : ZstdStreamDecoder) -> Int

// Streaming encoder.
pub fn ZstdStreamEncoder::new(level : Int, with_checksum : Bool) -> Result[ZstdStreamEncoder, ZstdError]  // 1 MiB window
pub fn ZstdStreamEncoder::with_window_log(level : Int, with_checksum : Bool, window_log : Int) -> Result[ZstdStreamEncoder, ZstdError]
pub fn ZstdStreamEncoder::write(self : ZstdStreamEncoder, chunk : Bytes) -> Result[Bytes, ZstdError]
pub fn ZstdStreamEncoder::flush(self : ZstdStreamEncoder) -> Result[Bytes, ZstdError]
pub fn ZstdStreamEncoder::finish(self : ZstdStreamEncoder) -> Result[Bytes, ZstdError]
pub fn ZstdStreamEncoder::retained_bytes(self : ZstdStreamEncoder) -> Int
```

For repeated one-shot calls, create a compressor once per worker: its workspace grows to the largest level and input used and is then reused. Each call starts a new frame, resets the match history and repeat offsets, and returns independent bytes (byte-identical to a fresh one-shot call). Levels and checksum settings can change between calls.

```pion
let ctx = zstd::ZstdCompressor::new()
let first = ctx.compress(data, 3, true)
let second = ctx.compress(other_data, 1, false)
```

### Streaming

Decode a stream of unknown length from a socket, at most 64 KiB of output per call, refusing windows over 4 MiB:

```pion
let dec = match zstd::ZstdStreamDecoder::with_limits(zstd::ZstdLimits::new(1048576, 2147483647, 4194304, 2147483647)) {
  Ok(d) => d
  Err(e) => return Err(e)
}
// For each piece received (any size, cut anywhere):
let mut r = dec.decode(piece, 2147483647, 65536)?
consume(r.data)
while r.has_more {
  r = dec.decode(Bytes::new(0), 2147483647, 65536)?
  consume(r.data)
}
// r.whole: the input so far ends exactly at a frame boundary.
// At end of input: dec.finish() fails on a cut frame or an empty stream.
```

Compress a stream as it is produced, making everything sent so far decodable at each flush:

```pion
let enc = zstd::ZstdStreamEncoder::new(3, true)?
send(enc.write(event_bytes)?)
send(enc.flush()?)     // the receiver can now decode every event written
send(enc.finish()?)    // last block + checksum; the next write starts a new frame
```

## Concurrency & `Send` Guarantees

Verified directly with `pionc check --json` using `scope(world, fn(s : Scope) -> Unit { spawn(s, fn() -> Unit { let _ = v }) })` capture probes on every public type:

| Type | `Send` Status | Notes / Cross-`spawn` Pattern |
| --- | --- | --- |
| `ZstdLimits` | **`Send`** | `val struct` of `Int` — may be captured directly inside `spawn`. |
| `ZstdError` | **`Send`** | `enum` carrying `String`/`UInt`/`Int` — may be captured directly inside `spawn`. |
| `ZstdFrameInfo` | **`Send`** | Immutable `Bool`/`Int64` fields — may be captured directly inside `spawn`. |
| `Int64` (`xxhash64`) | **`Send`** | Primitive scalar — may be captured directly inside `spawn`. |
| `ZstdCompressor` | **`!Send`** | Mutable workspace. Construct it inside the worker. |
| `ZstdStreamDecoder` | **`!Send`** | Mutable stream state and history. Construct and drive it inside one worker. |
| `ZstdStreamEncoder` | **`!Send`** | Mutable stream state and history. Construct and drive it inside one worker. |
| `ZstdDecodeOutput` | **`!Send`** | Carries `Bytes`. |
| `Bytes` / `Result[Bytes, ZstdError]` | **`!Send`** | `Bytes` is a mutable byte buffer in Pion (`E_NOT_SEND` on capture). Pass UTF-8 payloads as `String` or transfer ownership explicitly instead of sharing `Bytes` across `spawn`. |

## Verification

```sh
sh scripts/verify.sh packages/zstd
```

`36` tests: RFC 8878 golden vectors, DoS limits, encoder round trips and workspace reuse, official `zstd` frames (`-3 --check`, `-19 --check`, `-1` from stdin) decoded under every split from one byte at a time to whole, exact `whole` frame boundaries, `chunk_limit` backpressure, per-call and total output limits, window limits before allocation, truncated / corrupt / dictionary streams, frame infos, streaming encoder round trips at every level through both decoders, `flush` decodability, window reach, bounded memory over long streams, randomized writes / flushes / splits / chunk limits, and Huffman literal sections with deep codes.

The red-team audit (`sh packages/zstd/audit/run_audit.sh`) also compares each frame from a reused compressor byte for byte with its one-shot counterpart before checking the resulting frames with `zstd -t` and `zstd -d` (levels 0–9, checksum off and on).

### 4-Mode `wasm_smoke` Parity

All four modes (`native debug`, `native --release`, `wasm32 debug`, `wasm32 --release`) exit `0` with identical stdout SHA-256 (`98b423e7bf23d0cefe9123bb333e8089f339f28f601b51896ace0549bdfd7f2d`), streaming encoder and decoder included:

```sh
pionc run packages/zstd/wasm_smoke
pionc run --release packages/zstd/wasm_smoke
pionc run --target wasm32 packages/zstd/wasm_smoke
pionc run --target wasm32 --release packages/zstd/wasm_smoke
```

- Binary size (`v0.2.0`, Linux x86_64, GNU ld): `native debug` `151,704 B`, `native --release` `155,336 B`, Wasm32 debug `103,183 B`, Wasm32 `--release` `79,011 B`.

BENCH_PLACEHOLDER
