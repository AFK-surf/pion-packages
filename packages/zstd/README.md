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
  - Output pulled in bounded pieces: `chunk_limit` caps what one call returns and `has_more` says more is ready (call again with empty input); input not decoded yet stays buffered. When the caller accepts larger output (`chunk_limit == 0` or larger than a block) and the history buffer has headroom, consecutive blocks of the same frame are decoded into the window buffer and handed out together.
  - `whole` / `at_frame_boundary()` report exactly when the input taken so far ends at the end of a frame with all of its output returned; a call that takes no input, produces nothing and ends no frame leaves the mark as it was. `finish()` fails on an empty stream, a cut frame or undrained output.
  - Only the frame window plus bounded ring headroom (capped at `W + 512 KiB + 64 B` with block-granular ring wrap and zero sliding-window memmove, or the frame itself when its declared size fits linearly; a reused decoder may retain a larger prior buffer up to `2× + 64 KiB`) is kept as history, so long streams decode in constant memory.
  - Per-call `max_output`, and with `with_limits` a total output limit, a frame-count limit, a buffered-input limit and the per-frame window limit, checked on the frame header **before** any window buffer is allocated.
  - 64-bit total output limits past the 2 GiB - 1 that `ZstdLimits.max_output_bytes : Int` holds: `with_max_output(Int64)` (other limits as `new()`) and `with_limits_max_output(limits, Int64)` (window, frame and buffered-input limits from `limits`). A declared `Frame_Content_Size` over what is left is refused on the frame header; `0L` allows no output; a negative bound is `LimitExceeded`.
  - `take_frame_infos()` lists completed frames (compressed size, content size, checksum present, skippable) for frame-by-frame verification of multi-frame streams.
- **Pure Pion RFC 8878 Compressor** (one-shot `compress*`, reusable `ZstdCompressor`, streaming `ZstdStreamEncoder`):
  - Levels `0..=9` after zstd's strategies: `0` = store/RLE, `1..=2` = fast (one hash table), `3..=4` = double fast (8-byte and 5-byte tables), `5` = greedy, `6..=7` = lazy and `8..=9` = lazy2 hash chains; repeat-offset matching and immediate repeat runs. Windows stay at most 4 MiB, so every frame decodes under the default 8 MiB window limit.
  - High levels `10..=19` with windows up to **32 MiB** (`window_log` 23 / 24 / 25 for levels 10 / 11 / 12, 25 from 13 on, shrunk to the input):
    - `10..=12` = dual hash lazy2: 4-way buckets of 4-byte and 8-byte hashes (16 bytes per bucket), the 8-byte table sampled so it spans the whole window; lazy evaluation two positions ahead over all three repeat offsets (and `rep1 - 1` after no literals), gains priced by offset bits, backward extension.
    - `13..=15` = binary tree lazy2: a suffix-sorted binary tree per hash bucket (`2^21..2^22` nodes, links checked to point at live, strictly older nodes so stale links can neither loop nor misdirect) plus the sampled 4-way 8-byte table for far matches.
    - `16..=19` = binary tree optimal parsing: every candidate match of the tree, repeat offsets and (at `18..=19`, minimum match 3) a 3-byte head table, priced in 1/256 bits from the previous blocks' literal, literal length, match length and offset statistics, and resolved as a shortest path over spans of up to 2048 positions; matches of the target length or longer are taken at once.
    - Huffman literal sections may reuse the tree of the previous compressed block (`Treeless_Literals_Block`) when that is smaller; a block sent raw never replaces the tree the decoder holds.
  - Frames with windows over 8 MiB (levels `11..=19` on inputs over 8 MiB, or an explicit `window_log` 24 / 25) need `ZstdLimits` with `max_window_bytes` of at least the window here (`33554432` for 32 MiB); the `zstd` CLI accepts up to 128 MiB by default. `ZstdCompressor::compress_with_window_log` picks the window for a level, for example level 12 with `window_log = 25`, or level 19 with `window_log = 23` for decoders with the default 8 MiB limit.
  - Huffman literals over the full byte alphabet with length-limited (11-bit) codes and FSE-compressed or Direct weight descriptions, RLE and raw literals; sequences with `Predefined` / `RLE` / `FSE_Compressed` / `Repeat` tables chosen per stream by estimated cost; automatic fallback to `RLE_Block` / `Raw_Block` when that is smaller.
  - Optional RFC 8878 4-byte `xxHash64` content checksum.
  - `ZstdStreamEncoder` writes one frame of unknown size: `write` compresses each full block as soon as it is complete, `flush` compresses what is pending so a decoder can produce everything written so far, `finish` ends the frame (and the encoder starts a new one on the next write). Matches reach back across writes and blocks within a sliding window of `2^10..2^25` bytes (1 MiB by default; at most 8 MiB of slack past the window, so a 32 MiB window holds 40 MiB of history); the checksum is computed incrementally.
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
pub fn decompressed_size(src : Bytes, max_output : Int) -> Result[Option[Int], ZstdError]  // header/block scan only: does not verify checksums; Some is declared total (not a contiguous allocation guarantee); None does not bound actual output
pub fn decompressed_size_with_limits(src : Bytes, limits : ZstdLimits) -> Result[Option[Int], ZstdError]
pub fn ZstdDecompressor::new() -> ZstdDecompressor  // !Send; construct one per worker and reuse across calls
pub fn ZstdDecompressor::decompress(self : ZstdDecompressor, data : Bytes) -> Result[Bytes, ZstdError]
pub fn ZstdDecompressor::decompress_with_limits(self : ZstdDecompressor, data : Bytes, limits : ZstdLimits) -> Result[Bytes, ZstdError]
pub fn ZstdDecompressor::decompress_into(self : ZstdDecompressor, data : Bytes, dst : Bytes) -> Result[Int, ZstdError]
pub fn ZstdDecompressor::decompress_into_with_limits(self : ZstdDecompressor, data : Bytes, dst : Bytes, limits : ZstdLimits) -> Result[Int, ZstdError]
pub fn ZstdDecompressor::retained_bytes(self : ZstdDecompressor) -> Int
pub fn compress_bound(src_len : Int) -> Result[Int, ZstdError]  // worst-case bound for one default 128 KiB-block frame (explicit small window_log or repeated streaming flush can exceed)
pub fn compress(data : Bytes) -> Result[Bytes, ZstdError]
pub fn compress_with_level(data : Bytes, level : Int) -> Result[Bytes, ZstdError]  // levels 0..=19
pub fn compress_with_checksum(data : Bytes, level : Int) -> Result[Bytes, ZstdError]
pub fn compress_into(data : Bytes, dst : Bytes, level : Int, with_checksum : Bool) -> Result[Int, ZstdError]  // output-buffer-free; dst must not alias data; Ok(n) may overwrite dst[n..dst.length()] as scratch; Err leaves dst unspecified
pub fn ZstdCompressor::new() -> ZstdCompressor
pub fn ZstdCompressor::compress(self : ZstdCompressor, data : Bytes, level : Int, with_checksum : Bool) -> Result[Bytes, ZstdError]
pub fn ZstdCompressor::compress_with_window_log(self : ZstdCompressor, data : Bytes, level : Int, with_checksum : Bool, window_log : Int) -> Result[Bytes, ZstdError]  // levels 0..=19, window_log 10..=25
pub fn ZstdCompressor::compress_into(self : ZstdCompressor, data : Bytes, dst : Bytes, level : Int, with_checksum : Bool) -> Result[Int, ZstdError]
pub fn ZstdCompressor::compress_into_with_window_log(self : ZstdCompressor, data : Bytes, dst : Bytes, level : Int, with_checksum : Bool, window_log : Int) -> Result[Int, ZstdError]  // levels 0..=19, window_log 10..=25
pub fn zstd_error_to_string(err : ZstdError) -> String

// Streaming decoder.
pub struct ZstdDecodeOutput {
  pub data : Bytes      // decompressed bytes produced by this call
  pub has_more : Bool   // more output is ready: call again, with empty input if need be
  pub whole : Bool      // the input so far ends exactly at the end of a frame, all output returned
}
pub struct ZstdDecodeIntoOutput {
  pub written : Int     // decompressed bytes written to dst[0..written] by this call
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
pub fn ZstdStreamDecoder::with_max_output(max_output_bytes : Int64) -> Result[ZstdStreamDecoder, ZstdError]
pub fn ZstdStreamDecoder::with_limits_max_output(limits : ZstdLimits, max_output_bytes : Int64) -> Result[ZstdStreamDecoder, ZstdError]
pub fn ZstdStreamDecoder::decode(self : ZstdStreamDecoder, input : Bytes, max_output : Int, chunk_limit : Int) -> Result[ZstdDecodeOutput, ZstdError]
pub fn ZstdStreamDecoder::decode_into(self : ZstdStreamDecoder, input : Bytes, dst : Bytes, max_output : Int) -> Result[ZstdDecodeIntoOutput, ZstdError]  // output-buffer-free; pass non-empty dst to advance when has_more is true; aliasing input fails stickily
pub fn ZstdStreamDecoder::reset(self : ZstdStreamDecoder) -> Unit
pub fn ZstdStreamDecoder::at_frame_boundary(self : ZstdStreamDecoder) -> Bool
pub fn ZstdStreamDecoder::finish(self : ZstdStreamDecoder) -> Result[Unit, ZstdError]
pub fn ZstdStreamDecoder::take_frame_infos(self : ZstdStreamDecoder) -> Array[ZstdFrameInfo]
pub fn ZstdStreamDecoder::total_in(self : ZstdStreamDecoder) -> Int64
pub fn ZstdStreamDecoder::total_out(self : ZstdStreamDecoder) -> Int64
pub fn ZstdStreamDecoder::retained_bytes(self : ZstdStreamDecoder) -> Int

// Streaming encoder.
pub fn ZstdStreamEncoder::new(level : Int, with_checksum : Bool) -> Result[ZstdStreamEncoder, ZstdError]  // 1 MiB window
pub fn ZstdStreamEncoder::with_window_log(level : Int, with_checksum : Bool, window_log : Int) -> Result[ZstdStreamEncoder, ZstdError]  // window_log 10..=25
pub fn ZstdStreamEncoder::write(self : ZstdStreamEncoder, chunk : Bytes) -> Result[Bytes, ZstdError]
pub fn ZstdStreamEncoder::flush(self : ZstdStreamEncoder) -> Result[Bytes, ZstdError]
pub fn ZstdStreamEncoder::finish(self : ZstdStreamEncoder) -> Result[Bytes, ZstdError]
pub fn ZstdStreamEncoder::reset(self : ZstdStreamEncoder) -> Unit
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
| `ZstdDecodeIntoOutput` | **`Send`** | Immutable `Int`/`Bool` fields — may be captured directly inside `spawn`. |
| `Bytes` / `Result[Bytes, ZstdError]` | **`!Send`** | `Bytes` is a mutable byte buffer in Pion (`E_NOT_SEND` on capture). Pass UTF-8 payloads as `String` or transfer ownership explicitly instead of sharing `Bytes` across `spawn`. |

## Verification

```sh
sh scripts/verify.sh packages/zstd
```

`109` tests: RFC 8878 golden vectors, DoS limits, encoder round trips and workspace reuse, official `zstd` frames (`-3 --check`, `-19 --check`, `-1` from stdin) decoded under every split from one byte at a time to whole, exact `whole` frame boundaries, `chunk_limit` backpressure, per-call and total output limits, window limits before allocation, truncated / corrupt / dictionary streams, frame infos, streaming encoder round trips at every level through both decoders, `flush` decodability, window reach, bounded memory over long streams, randomized writes / flushes / splits / chunk limits, Huffman literal sections with deep codes, and random corruption / truncation of official and Pion frames through both decoders, declared content sizes near 2^64, raw-block fallback keeping the sequence tables, Huffman room bounds, the buffered-input limit, and 64-bit total output limits (negative and `0L` bounds, exact budget and one byte over across frames, declared sizes past 2 GiB refused on the header, a 2,202,009,600-byte RLE stream decoded to the byte, and `with_limits_max_output` keeping window, frame and input limits), and for the high levels: every level `0..=19` with and without checksum, raw fallback of incompressible input, dense three-byte matches, Treeless literal sections with a raw block in between (through both decoders), `compress_with_window_log` bounds / headers / determinism across levels, windows and an epoch rollover, a match 20 MiB back found with `window_log = 25` one-shot and streaming (decoded with a 32 MiB window limit and refused under the default one), and streaming memory at every high level, the 64-bit frame size bound for 1 KiB blocks, the streaming write bound refused before any state changes, the workspace size accounting, matches at every distance `1..=40` ending up to the last byte of an output buffer without slack, single matches by distance, length and room left, readable bytes before a sequences bitstream near the start of the input, block ends next to the largest `Int`, double-fast candidates around `2^10..2^13`-byte windows with a reused compressor, eight threads compressing and decompressing at once, Wave 7 block-granular ring history (multi-lap wraps, cross-zero seam overlaps, multi-sequence `lit=0`/`lit=1` ring loops, deterministic malformed ring-wrap mutation parity and error recovery, `ZstdStreamEncoder::reset` byte-identical reuse, `compress_bound`, and `decompressed_size(_with_limits)`), and Wave 8 output-buffer-free caller-buffer APIs (`ZstdStreamDecoder::decode_into`, `ZstdCompressor::compress_into`, `ZstdCompressor::compress_into_with_window_log`, and `compress_into`).

The red-team audit (`sh packages/zstd/audit/run_audit.sh`) also compares each frame from a reused compressor byte for byte with its one-shot counterpart before checking the resulting frames with `zstd -t` and `zstd -d` (levels 0–9, checksum off and on).

### 4-Mode `wasm_smoke` Parity

All four modes (`native debug`, `native --release`, `wasm32 debug`, `wasm32 --release`) exit `0` with identical stdout SHA-256 (`cfece7fbdacd198816b3d92a4d17177678f35a602fa5d2ecb2b3228585c8bc43`), streaming encoder and decoder included:

```sh
pionc run packages/zstd/wasm_smoke
pionc run --release packages/zstd/wasm_smoke
pionc run --target wasm32 packages/zstd/wasm_smoke
pionc run --target wasm32 --release packages/zstd/wasm_smoke
```

- Binary size (`v0.2.0`, Linux x86_64, GNU ld): `native debug` `151,704 B`, `native --release` `155,336 B`, Wasm32 debug `103,183 B`, Wasm32 `--release` `79,011 B`.

### Bidirectional Byte-Exact Parity (`1916` Cross-Checks, `0` Mismatches)

Verified via `sh packages/zstd/bench/run_bench.sh` across 8 deterministic corpora (empty, 1 byte, 64 KiB RLE, 200 KiB multi-block RLE, 32 KiB high-entropy bytes, CJK UTF-8, 1 MiB Web HTML/CSS/JS/JSON, 1 MiB structured binary log):

- **Official `zstd v1.5.7` (`-1`, `-3`, `-9`, `-19`, with & without `--check`, and `-3` from stdin without `Frame_Content_Size`) → Pion `decompress`**, and → **`ZstdStreamDecoder`** fed and drained 7, 4096 and 65536 bytes at a time (and 1 byte at a time for corpora up to 64 KiB).
- **Multi-frame concatenation + Skippable Frame → Pion** one-shot and streaming (1, 13 and 65536-byte pieces).
- **Pion `compress_with_level` / `compress_with_checksum` (levels 0–19) and `ZstdStreamEncoder` (levels 0–19; 64 KiB writes with and without checksum, 1000-byte writes) → official `zstd -d` & pure safe Rust `ruzstd 0.9.0`**.

```text
  official->pion: 72
  official->pion stream: 240
  pion->zstd/ruzstd: 640
  pion stream->zstd/ruzstd: 960
  multi-frame: 4
```

`run_bench.sh` checks Pion levels `0..=19` through `zstd -d` and `ruzstd`, and official `zstd`
`-1` / `-3` / `-9` / `-19` frames through Pion; it does not run `zstd -t`. A separate all-level
check for `v0.3.0` ran `zstd -t` and `zstd -d` (SHA-256 against the input) on every Pion frame of the
8 corpora at levels `0..=19`, one-shot with checksum and streaming with `window_log = 25`
(320 / 320), and on the 51.11 MiB ELF frames below.

## Benchmarks

Run `sh packages/zstd/bench/run_bench.sh` for interleaved timings and
byte-exact cross-checks against the official Zstandard implementation. The
bench uses C libzstd via Rust's `zstd` crate and the pure Rust `ruzstd`.
See the [benchmark ledger](../../BENCHMARKS.md#zstd) and [recorded measurements](https://github.com/AFK-surf/pion-packages/blob/d2b2ce33593b9c8884b9c0f1fb563e88930afbf9/packages/zstd/README.md) for the release, corpus and host details, including the 51.11 MiB ELF frames.
The table below records the 1 MiB corpus sizes.

### Compression Ratios (1 MiB Corpora)

| Corpus | Raw Size | `zstd -3 --no-check` | `pion_zstd` L3 | `pion_zstd` L6 |
| --- | ---: | ---: | ---: | ---: |
| Web HTML/CSS/JS/JSON | 1,048,576 B | 83,786 B (7.99%) | 84,633 B (8.07%) | 70,887 B (6.76%) |
| Structured Binary Log | 1,048,576 B | 262,084 B (24.99%) | 262,294 B (25.01%) | 235,892 B (22.50%) |
