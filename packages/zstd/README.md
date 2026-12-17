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
pub fn compress(data : Bytes) -> Result[Bytes, ZstdError]
pub fn compress_with_level(data : Bytes, level : Int) -> Result[Bytes, ZstdError]  // levels 0..=19
pub fn compress_with_checksum(data : Bytes, level : Int) -> Result[Bytes, ZstdError]
pub fn ZstdCompressor::new() -> ZstdCompressor
pub fn ZstdCompressor::compress(self : ZstdCompressor, data : Bytes, level : Int, with_checksum : Bool) -> Result[Bytes, ZstdError]
pub fn ZstdCompressor::compress_with_window_log(self : ZstdCompressor, data : Bytes, level : Int, with_checksum : Bool, window_log : Int) -> Result[Bytes, ZstdError]  // levels 0..=19, window_log 10..=25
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
pub fn ZstdStreamDecoder::with_max_output(max_output_bytes : Int64) -> Result[ZstdStreamDecoder, ZstdError]
pub fn ZstdStreamDecoder::with_limits_max_output(limits : ZstdLimits, max_output_bytes : Int64) -> Result[ZstdStreamDecoder, ZstdError]
pub fn ZstdStreamDecoder::decode(self : ZstdStreamDecoder, input : Bytes, max_output : Int, chunk_limit : Int) -> Result[ZstdDecodeOutput, ZstdError]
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

`50` tests: RFC 8878 golden vectors, DoS limits, encoder round trips and workspace reuse, official `zstd` frames (`-3 --check`, `-19 --check`, `-1` from stdin) decoded under every split from one byte at a time to whole, exact `whole` frame boundaries, `chunk_limit` backpressure, per-call and total output limits, window limits before allocation, truncated / corrupt / dictionary streams, frame infos, streaming encoder round trips at every level through both decoders, `flush` decodability, window reach, bounded memory over long streams, randomized writes / flushes / splits / chunk limits, Huffman literal sections with deep codes, and random corruption / truncation of official and Pion frames through both decoders, declared content sizes near 2^64, raw-block fallback keeping the sequence tables, Huffman room bounds, the buffered-input limit, and 64-bit total output limits (negative and `0L` bounds, exact budget and one byte over across frames, declared sizes past 2 GiB refused on the header, a 2,202,009,600-byte RLE stream decoded to the byte, and `with_limits_max_output` keeping window, frame and input limits), and for the high levels: every level `0..=19` with and without checksum, raw fallback of incompressible input, dense three-byte matches, Treeless literal sections with a raw block in between (through both decoders), `compress_with_window_log` bounds / headers / determinism across levels, windows and an epoch rollover, a match 20 MiB back found with `window_log = 25` one-shot and streaming (decoded with a 32 MiB window limit and refused under the default one), and streaming memory at every high level, the 64-bit frame size bound for 1 KiB blocks, the streaming write bound refused before any state changes, and the workspace size accounting.

The red-team audit (`sh packages/zstd/audit/run_audit.sh`) also compares each frame from a reused compressor byte for byte with its one-shot counterpart before checking the resulting frames with `zstd -t` and `zstd -d` (levels 0–9, checksum off and on).

### 4-Mode `wasm_smoke` Parity

All four modes (`native debug`, `native --release`, `wasm32 debug`, `wasm32 --release`) exit `0` with identical stdout SHA-256 (`ee284ebe7093ea7a58c444cfd80ac30870862e4c6fe3037898713d74f9a7c9b3`), streaming encoder and decoder included:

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

## `v0.3.0`: high levels and 32 MiB windows

### Interleaved head-to-head on the 1 MiB bench corpora

`bench_compare.py --warmup 1 --rounds 5`, strictly interleaved, one compression of the 1 MiB corpus
per process: `pion_bench compress <level> <in> 1 -` and `zstd -q -c --single-thread -<level> <in>`
both write their real frame to stdout, and `--stdout-normalizer 'zstd -q -d -c'` decompresses every
timed sample outside the measurement, checked with `--expect-sha256` against the corpus
(`web_1m.bin` `c4c350d8ca243cc9c8391a1e20e3d591fc300f6e866d1d7a5393bce39976ea59`,
`binlog_1m.bin` `f0b0155a375469cec19af2a77730c4dcc51d7b5d16fd747ed7c173cd0190b43a`; every round
of both implementations matched). Shared 16-core Linux x86_64 host, load average 6–11.

| Workload | Pion median | Pion min | Pion P95 | Pion RSS | `zstd` median | `zstd` min | `zstd` P95 | `zstd` RSS | Pion / `zstd` | Size Pion / `zstd` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Web L12 | 32.60 ms (32.2 MB/s) | 27.02 ms | 48.86 ms | 14.99 MiB | 39.12 ms (26.8 MB/s) | 26.63 ms | 42.79 ms | 14.71 MiB | **1.20x** | 71,083 / 65,065 B |
| Web L15 | 171.76 ms (6.1 MB/s) | 162.62 ms | 222.96 ms | 27.07 MiB | 49.73 ms (21.1 MB/s) | 42.55 ms | 55.54 ms | 21.04 MiB | **0.29x** | 66,359 / 64,162 B |
| Binary log L12 | 88.09 ms (11.9 MB/s) | 83.01 ms | 105.52 ms | 15.57 MiB | 51.14 ms (20.5 MB/s) | 43.59 ms | 78.47 ms | 14.93 MiB | **0.58x** | 237,795 / 231,983 B |
| Binary log L15 | 202.03 ms (5.2 MB/s) | 176.62 ms | 233.29 ms | 27.38 MiB | 99.27 ms (10.6 MB/s) | 91.66 ms | 109.27 ms | 21.05 MiB | **0.49x** | 228,512 / 231,762 B |

Times include process start-up (about 1 ms for either). L12 keeps up with `zstd -12` on Web text
but produces 9.2% more; L15 is 2.0–3.5x slower than `zstd -15`.

### Large-file observation: 51.11 MiB ELF corpus (single runs)

Corpus: 53,592,624 B (51.11 MiB, 53.59 MB) of real x86-64 ELF code (`libclang-19.so.19` + the `pionc2` compiler binary +
`libcrypto.so.3`, concatenated in a temporary directory, not committed). One run per row (single runs, not
interleaved) on a shared 16-core Linux x86_64 host (load average 12–22 during the run, so wall times are noisy; user CPU is
listed too). Peak RSS from `getrusage`. Every output was checked with the official `zstd 1.5.7 -t`
and decompressed by `zstd -d --long=31` to the input's SHA-256 (all 19 rows OK). Pion rows carry
the content checksum, as `zstd` does by default.

| Encoder | Window | Size | Ratio | Wall | User | Throughput | Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Pion L1 | 512 KiB | 18,784,921 B | 35.05% | 0.47 s | 0.38 s | 114.0 MB/s | 89.2 MiB |
| Pion L3 | 2 MiB | 16,837,056 B | 31.42% | 1.30 s | 1.23 s | 41.1 MB/s | 86.9 MiB |
| Pion L9 | 4 MiB | 15,182,137 B | 28.33% | 10.92 s | 10.75 s | 4.9 MB/s | 94.1 MiB |
| Pion L10 | 8 MiB | 15,146,093 B | 28.26% | 8.81 s | 8.64 s | 6.1 MB/s | 88.1 MiB |
| Pion L12 | 32 MiB | 15,145,891 B | 28.26% | 6.57 s | 6.43 s | 8.2 MB/s | 94.1 MiB |
| Pion L12 streaming, `window_log = 25` | 32 MiB | 15,145,887 B | 28.26% | 9.91 s | 8.81 s | 5.4 MB/s | 137.6 MiB |
| Pion L15 | 32 MiB | 14,629,147 B | 27.30% | 30.43 s | 26.11 s | 1.8 MB/s | 136.9 MiB |
| Pion L15 streaming, `window_log = 25` | 32 MiB | 14,629,143 B | 27.30% | 41.10 s | 29.24 s | 1.3 MB/s | 181.0 MiB |
| Pion L16 | 32 MiB | 13,978,687 B | 26.08% | 58.63 s | 45.76 s | 0.9 MB/s | 127.7 MiB |
| Pion L19 | 32 MiB | 13,440,547 B | 25.08% | 49.78 s | 48.05 s | 1.1 MB/s | 175.2 MiB |
| Pion L19, `window_log = 23` | 8 MiB | 13,486,013 B | 25.16% | 34.22 s | 33.46 s | 1.6 MB/s | 175.9 MiB |
| `zstd -3` | | 16,796,962 B | 31.34% | 0.47 s | 0.47 s | 113.4 MB/s | 10.5 MiB |
| `zstd -9` | | 15,007,579 B | 28.00% | 1.70 s | 1.66 s | 31.5 MB/s | 18.7 MiB |
| `zstd -12` | | 14,868,205 B | 27.74% | 3.42 s | 3.41 s | 15.7 MB/s | 48.7 MiB |
| `zstd -15` | | 14,796,520 B | 27.61% | 8.42 s | 8.33 s | 6.4 MB/s | 72.7 MiB |
| `zstd -19` | 8 MiB | 13,294,997 B | 24.81% | 18.53 s | 18.53 s | 2.9 MB/s | 93.1 MiB |
| `zstd -19 --long=25` | 32 MiB | 13,229,367 B | 24.68% | 30.71 s | 30.46 s | 1.7 MB/s | 133.3 MiB |
| `klauspost/compress` 1.18.0 `SpeedBestCompression`, 32 MiB window | 32 MiB | 15,184,826 B | 28.33% | 2.92 s | 2.86 s | 18.3 MB/s | 91.2 MiB |
| `klauspost/compress` 1.18.0 `SpeedBetterCompression`, 32 MiB window | 32 MiB | 16,291,211 B | 30.40% | 0.72 s | 0.68 s | 74.1 MB/s | 63.1 MiB |

Lead and lag, as measured: L12 is 0.3% smaller than `klauspost` `SpeedBestCompression` with the same
32 MiB window but 2.2x slower, and 1.9% larger than `zstd -12` at 1.9x its time. L15 is 1.1% smaller
than `zstd -15` at 3.6x its time; L19 is 1.1% larger than `zstd -19` (1.6% larger than
`zstd -19 --long=25`) at 2.7x (1.6x) its time. This corpus has little redundancy past 4 MiB (`--long`
saves `zstd -19` only 0.5%), so the window adds little here; the unit test with a match 20 MiB back
shows the reach (`window_log = 25` frames are smaller by the whole repeated 64 KiB). Peak RSS is
dominated by the input and output buffers (about 54 MiB + 15 MiB) plus the tables of each level.

Compression ratios on the 1 MiB bench corpora (one-shot, bytes):

| Corpus | Encoder | L1 | L3 | L9 | L12 | L15 | L16 | L19 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| web_1m.bin | Pion | 86,099 | 83,768 | 68,832 | 71,083 | 66,359 | 65,608 | 56,463 |
| web_1m.bin | `zstd` | 76,483 | 83,790 | 64,526 | 65,065 | 64,162 | 65,167 | 55,174 |
| binlog_1m.bin | Pion | 262,293 | 262,756 | 224,191 | 237,795 | 228,512 | 223,835 | 217,484 |
| binlog_1m.bin | `zstd` | 269,767 | 262,088 | 243,136 | 231,983 | 231,762 | 219,983 | 221,410 |

Levels 0..=9 produce the same bytes as `v0.2.2` (L1 / L3 / L9 rows unchanged). On 1 MiB inputs the
4-way dual hash of L10..=12 loses to the 32-candidate hash chains of L9 on Web text (71,083 against
68,832 B) and to `zstd -12` (+9.2% Web, +2.5% binary log): it trades depth for constant-time
32 MiB reach. L1 / L3 speed is unchanged: `bench_compare.py` (`--warmup 1 --rounds 9`, 1 MiB x 20)
`v0.3.0` against `v0.2.2` at 0.95x / 1.04x (Web L1 / L3) and 1.03x / 0.98x (binary log), within
noise; callgrind instruction counts on Web differ by +0.27% (L1) and +0.24% (L3).

## `v0.2.1`: head-to-head against C `libzstd` (idle host)

C `libzstd` is the baseline: it is what the Rust `zstd` crate (and so a Rust application shell) links.
Pure safe Rust `ruzstd 0.9.0` is listed second. Measured with `bench_compare.py` on an idle 12-vCPU
`Intel Xeon @ 2.20GHz` Linux x86_64 VM (load average 0.5–1.3 for the whole run), `warmup=1`,
`rounds=9`, strictly interleaved, stdout SHA-256 identical for every implementation and round;
`pionc` built from `AFK-surf/pion@974cc451`, Rust 1.100 `--release`, `libzstd 1.5.7` through
`zstd 0.13.3`. Same corpora and commands as `bench/run_bench.sh` (decompression inputs are
official `zstd -3` frames). Throughput from the medians:

| Workload | `pion_zstd` v0.2.1 | v0.2.0 | C `libzstd` | `ruzstd` | **Pion / libzstd** | Pion / ruzstd |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Decompress, Web (1 MiB × 200) | 853.0 MB/s | 848.9 MB/s | 1316.6 MB/s | 396.0 MB/s | **0.65x** | 2.15x |
| Streaming decompress, Web (64 KiB pieces) | 638.1 MB/s | 635.6 MB/s | 1296.4 MB/s | 418.9 MB/s | **0.49x** | 1.52x |
| Compress L3, Web (1 MiB × 50) | 308.3 MB/s | 307.4 MB/s | 561.8 MB/s | — | **0.55x** | — |
| Streaming compress L3, Web (64 KiB writes) | 277.4 MB/s | 276.5 MB/s | 520.8 MB/s | — | **0.53x** | — |
| Compress fastest, Web (Pion L1 / libzstd L1 / ruzstd Fastest) | 348.6 MB/s | 347.1 MB/s | 710.0 MB/s | 84.4 MB/s | **0.49x** | 4.13x |
| Decompress, binary log (1 MiB × 200) | 416.2 MB/s | 402.3 MB/s | 757.7 MB/s | 182.9 MB/s | **0.55x** | 2.28x |
| Streaming decompress, binary log | 346.5 MB/s | 339.8 MB/s | 755.1 MB/s | 189.0 MB/s | **0.46x** | 1.83x |
| Compress L3, binary log | 101.5 MB/s | 102.8 MB/s | 214.1 MB/s | — | **0.47x** | — |
| Streaming compress L3, binary log | 97.0 MB/s | 97.1 MB/s | 205.4 MB/s | — | **0.47x** | — |
| Compress fastest, binary log | 138.4 MB/s | 138.6 MB/s | 318.8 MB/s | 55.4 MB/s | **0.43x** | 2.50x |

Pion is behind C `libzstd` on every workload: 0.43–0.55x compressing, 0.55–0.65x one-shot and
0.46–0.49x streaming decompressing (at the same compression ratio as `zstd -3`; output bytes are
unchanged from v0.2.0). It is 1.5–4.1x faster than `ruzstd`.

**What v0.2.1 changed.** The 4-stream Huffman literal decoder now runs the streams as two
interleaved pairs instead of four at once: four bit readers (12 live 64-bit values plus table,
output and bound pointers) did not fit the register file, and every symbol paid for spills. The
pair loop keeps everything in registers. Instruction counts (`valgrind --tool=callgrind`, one
decompression of the 1 MiB binary log): Huffman literal decoding 4.51 M → 2.91 M instructions
(−35%), the whole decompression 22.0 M → 20.4 M (−7.3%); Web 10.06 M → 9.95 M. Wall clock above:
+3.5% one-shot and +2.0% streaming on the binary log, within noise on Web; compression is
unchanged. Output, errors and limits are unchanged (34 / 34 unit tests, `audit` with 1,116
cross-checks, 6,000-stream fuzz and 25 / 25 injected bugs caught, 4-mode `wasm_smoke` hash as
below).

**Where the remaining gap is.** Not in the algorithms: the match finder, sequence coder and
decoder follow `libzstd`'s (double-fast with overlapped table probes, 4-stream Huffman, FSE state
tables baked per block, 16-byte wild copies). Per-function instruction counts against `libzstd`
(callgrind, same inputs): the level-3 match finder (`dfast_probe_flat` + `find_dfast` +
`SeqStore::push` + `count_match`) runs about 38 M instructions per MiB of the binary log against
17 M in `ZSTD_compressBlock_doubleFast`; sequence encoding about 15 M against 7 M
(`ZSTD_encodeSequences_bmi2` + `ZSTD_seqToCodes`); sequence decode + execute 14.7 M against 7.5 M
(`ZSTD_decompressSequences_bmi2`); Huffman decoding 2.9 M against 1.5 M (an unsymbolized function in the
`libzstd` build, by its size the hand-written x86-64 assembly Huffman loop). That is about 2x the instructions for the same work. The
difference is code generation: `libzstd` is compiled with BMI2 (`shlx` / `shrx` variable shifts
without the `cl` register, used throughout its bit readers and writers), 16-byte SSE copies, and
a register allocator that keeps the double-fast probe loop (17 live values) out of memory; the
`pionc` back end emits `mov`/`shl %cl` pairs for each variable shift, two 8-byte moves per wild
copy, and spills in the probe loop. Closing it needs back-end work (shift selection, wider
copies), not changes in this package.

## `v0.2.0` Head-to-Head Benchmarks (`Linux x86_64`, `warmup=1`, `rounds=9`, loaded host)

Run via `sh packages/zstd/bench/run_bench.sh` (`ROUNDS=9`) using `scripts/bench_compare.py`: whole-process timing, strictly interleaved rounds, stdout SHA-256 verified identical across all implementations and rounds. References: pure safe Rust [`ruzstd`](https://crates.io/crates/ruzstd) `0.9.0` and C `libzstd 1.5.7` through the Rust [`zstd`](https://crates.io/crates/zstd) crate `0.13.3`, both `--release`; Pion `pionc 0.1.0` (`AFK-surf/pion@835e38ca`) `--release`. Streaming decoders take 64 KiB input pieces and hand out at most 64 KiB per call; streaming encoders take 64 KiB writes. Decompression inputs are official `zstd -3` frames. The host had other concurrent load (load average about 20–30 on 16 cores): absolute numbers are low, the interleaved ratios are the comparison.

As measured: decompression is 2.1–2.3x pure Rust `ruzstd` one-shot and 1.2–1.6x streaming, and 0.75–0.77x C `libzstd` one-shot (0.50–0.53x streaming). Level 3 compression reaches 0.47–0.56x C `libzstd` (0.48–0.53x streaming) at the same compression ratio as `zstd -3`; the fastest level is 2.7–3.8x `ruzstd`'s `Fastest` and 0.49–0.56x `libzstd -1`. Cachegrind attributes the remaining compression gap to instruction count (about 2.1x `libzstd`'s at level 3), not cache misses (D1 misses within 6%).

| Workload | `pion_zstd` | `rust_ruzstd` (pure Rust) | `rust_zstd` (C libzstd) | Pion vs ruzstd | Pion vs libzstd |
| --- | ---: | ---: | ---: | ---: | ---: |
| Decompress: Web HTML/CSS/JS/JSON (1 MiB x 200, official zstd -3) | 1421.0 MB/s | 669.5 MB/s | 1906.0 MB/s | 2.12x | 0.75x |
| Streaming Decompress: Web HTML/CSS/JS/JSON (64 KiB in/out pieces, 1 MiB x 200) | 978.3 MB/s | 817.0 MB/s | 1970.7 MB/s | 1.20x | 0.50x |
| Compress L3: Web HTML/CSS/JS/JSON (1 MiB x 50) | 221.3 MB/s | — | 397.2 MB/s | — | 0.56x |
| Streaming Compress L3: Web HTML/CSS/JS/JSON (64 KiB writes, 1 MiB x 50) | 252.3 MB/s | — | 474.4 MB/s | — | 0.53x |
| Compress fastest: Web HTML/CSS/JS/JSON (Pion L1 vs ruzstd Fastest vs libzstd L1, 1 MiB x 50) | 575.5 MB/s | 152.8 MB/s | 1021.7 MB/s | 3.77x | 0.56x |
| Decompress: Structured Binary Log (1 MiB x 200, official zstd -3) | 763.9 MB/s | 332.2 MB/s | 996.8 MB/s | 2.30x | 0.77x |
| Streaming Decompress: Structured Binary Log (64 KiB in/out pieces, 1 MiB x 200) | 579.0 MB/s | 364.6 MB/s | 1084.0 MB/s | 1.59x | 0.53x |
| Compress L3: Structured Binary Log (1 MiB x 50) | 143.7 MB/s | — | 307.3 MB/s | — | 0.47x |
| Streaming Compress L3: Structured Binary Log (64 KiB writes, 1 MiB x 50) | 152.3 MB/s | — | 316.8 MB/s | — | 0.48x |
| Compress fastest: Structured Binary Log (Pion L1 vs ruzstd Fastest vs libzstd L1, 1 MiB x 50) | 294.3 MB/s | 109.4 MB/s | 606.2 MB/s | 2.69x | 0.49x |

### `v0.1.3` → `v0.2.0` on the same host

Interleaved in one `bench_compare.py` run (`rounds=7`, same corpora, stdout SHA-256 identical); throughput from the medians:

| Workload | `v0.1.3` | `v0.2.0` | Change | C `libzstd` |
| --- | ---: | ---: | ---: | ---: |
| Web decompress (1 MiB × 200) | 922.6 MB/s | **1411.5 MB/s** | **1.53x** | 1647.8 MB/s |
| Binary log decompress (1 MiB × 200) | 237.1 MB/s | **439.7 MB/s** | **1.85x** | 507.7 MB/s |
| Web L3 compress (1 MiB × 50) | 288.6 MB/s | **309.4 MB/s** | **1.07x**, output 106,298 → 83,768 B | 555.1 MB/s |
| Binary log L3 compress (1 MiB × 50) | 89.3 MB/s | **107.7 MB/s** | **1.21x**, output 346,527 → 262,756 B | 226.4 MB/s |

### Compression Ratios (1 MiB Corpora)

| Corpus | Raw Size | `zstd -3 --no-check` | `pion_zstd` L3 | `pion_zstd` L6 |
| --- | ---: | ---: | ---: | ---: |
| Web HTML/CSS/JS/JSON | 1,048,576 B | 83,786 B (7.99%) | 83,768 B (7.99%) | 72,152 B (6.88%) |
| Structured Binary Log | 1,048,576 B | 262,084 B (24.99%) | 262,756 B (25.06%) | 235,686 B (22.48%) |

All levels (`zstd` CLI at `-1` / `-3` / `-9`, Pion one-shot L1 / L3 / L6 / L9 and streaming L3):

| Corpus | Raw | zstd -1 | zstd -3 | zstd -9 | Pion L1 | Pion L3 | Pion L3 stream | Pion L6 | Pion L9 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| web_1m.bin | 1,048,576 B | 76,479 B (7.29%) | 83,786 B (7.99%) | 64,522 B (6.15%) | 86,099 B (8.21%) | 83,768 B (7.99%) | 83,768 B (7.99%) | 72,152 B (6.88%) | 68,832 B (6.56%) |
| binlog_1m.bin | 1,048,576 B | 269,763 B (25.73%) | 262,084 B (24.99%) | 243,132 B (23.19%) | 262,293 B (25.01%) | 262,756 B (25.06%) | 262,756 B (25.06%) | 235,686 B (22.48%) | 224,191 B (21.38%) |

v0.1.3 produced 106,298 B / 346,527 B at L3 and 97,964 B / 316,351 B at L6 on the same corpora.

### Detailed results (`v0.2.0`)

#### zstd Decompress: Web HTML/CSS/JS/JSON (1 MiB x 200, official zstd -3)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 147.583 | 126.309 | 180.639 | 1420.99 | 4.16 MiB | 2.12x |
| `rust_ruzstd` | 313.219 | 279.538 | 340.319 | 669.55 | 9.46 MiB | 1.00x (baseline) |
| `rust_zstd` | **110.026** | 100.574 | 170.086 | 1906.05 | 6.05 MiB | 2.85x |

stdout SHA-256 `7f58e84af1106e3e0894671ab694570494292889660b5ffc4c9979e24f3628a1` (identical across implementations and rounds).

#### zstd Streaming Decompress: Web HTML/CSS/JS/JSON (64 KiB in/out pieces, 1 MiB x 200)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 214.368 | 155.922 | 265.161 | 978.30 | 7.29 MiB | 1.20x |
| `rust_ruzstd` | 256.697 | 239.314 | 288.887 | 816.98 | 6.68 MiB | 1.00x (baseline) |
| `rust_zstd` | **106.417** | 89.240 | 148.054 | 1970.69 | 5.89 MiB | 2.41x |

stdout SHA-256 `7f58e84af1106e3e0894671ab694570494292889660b5ffc4c9979e24f3628a1` (identical across implementations and rounds).

#### zstd Compress L3: Web HTML/CSS/JS/JSON (1 MiB x 50)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 236.882 | 134.017 | 283.147 | 221.33 | 6.75 MiB | 0.56x |
| `rust_zstd` | **132.010** | 62.682 | 188.334 | 397.16 | 5.32 MiB | 1.00x (baseline) |

stdout SHA-256 `74268d59251e0fc870ba2a155c322be0f16c5fcb111fb357923d25d9c0e15a95` (identical across implementations and rounds).

#### zstd Streaming Compress L3: Web HTML/CSS/JS/JSON (64 KiB writes, 1 MiB x 50)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 207.840 | 169.199 | 272.684 | 252.26 | 8.08 MiB | 0.53x |
| `rust_zstd` | **110.526** | 88.262 | 161.892 | 474.36 | 6.85 MiB | 1.00x (baseline) |

stdout SHA-256 `74268d59251e0fc870ba2a155c322be0f16c5fcb111fb357923d25d9c0e15a95` (identical across implementations and rounds).

#### zstd Compress fastest: Web HTML/CSS/JS/JSON (Pion L1 vs ruzstd Fastest vs libzstd L1, 1 MiB x 50)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 91.106 | 83.615 | 110.263 | 575.47 | 7.92 MiB | 3.77x |
| `rust_ruzstd` | 343.218 | 306.589 | 377.096 | 152.76 | 6.80 MiB | 1.00x (baseline) |
| `rust_zstd` | **51.315** | 41.749 | 75.783 | 1021.71 | 3.99 MiB | 6.69x |

stdout SHA-256 `d7fb918eac26ab4deb4be4860c97099fe1dde597c1b07b7bcdd7d011ebe0e9b4` (identical across implementations and rounds).

#### zstd Decompress: Structured Binary Log (1 MiB x 200, official zstd -3)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 274.543 | 224.606 | 314.370 | 763.87 | 4.36 MiB | 2.30x |
| `rust_ruzstd` | 631.366 | 540.368 | 651.119 | 332.16 | 9.71 MiB | 1.00x (baseline) |
| `rust_zstd` | **210.389** | 167.365 | 236.769 | 996.80 | 6.20 MiB | 3.00x |

stdout SHA-256 `64a862169e301b5a2b361f6b9da15b8fbdbdae3131d993113b91bd0e9c613303` (identical across implementations and rounds).

#### zstd Streaming Decompress: Structured Binary Log (64 KiB in/out pieces, 1 MiB x 200)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 362.231 | 281.635 | 732.129 | 578.95 | 7.46 MiB | 1.59x |
| `rust_ruzstd` | 575.144 | 535.990 | 886.489 | 364.63 | 6.79 MiB | 1.00x (baseline) |
| `rust_zstd` | **193.473** | 157.294 | 243.855 | 1083.95 | 6.07 MiB | 2.97x |

stdout SHA-256 `64a862169e301b5a2b361f6b9da15b8fbdbdae3131d993113b91bd0e9c613303` (identical across implementations and rounds).

#### zstd Compress L3: Structured Binary Log (1 MiB x 50)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 364.960 | 293.199 | 448.536 | 143.66 | 7.12 MiB | 0.47x |
| `rust_zstd` | **170.614** | 132.511 | 295.915 | 307.30 | 5.56 MiB | 1.00x (baseline) |

stdout SHA-256 `8bdae872c27b3f751cacef1846d5405adf238b50294f62ba19380cffa9bcc0e9` (identical across implementations and rounds).

#### zstd Streaming Compress L3: Structured Binary Log (64 KiB writes, 1 MiB x 50)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 344.124 | 295.609 | 379.615 | 152.35 | 9.48 MiB | 0.48x |
| `rust_zstd` | **165.504** | 140.948 | 229.894 | 316.78 | 7.36 MiB | 1.00x (baseline) |

stdout SHA-256 `8bdae872c27b3f751cacef1846d5405adf238b50294f62ba19380cffa9bcc0e9` (identical across implementations and rounds).

#### zstd Compress fastest: Structured Binary Log (Pion L1 vs ruzstd Fastest vs libzstd L1, 1 MiB x 50)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 178.155 | 166.023 | 196.148 | 294.29 | 6.23 MiB | 2.69x |
| `rust_ruzstd` | 479.126 | 420.464 | 705.369 | 109.43 | 7.39 MiB | 1.00x (baseline) |
| `rust_zstd` | **86.491** | 77.503 | 111.993 | 606.18 | 4.41 MiB | 5.54x |

stdout SHA-256 `1529e1a8657999bdd46cd03ccecbdbd6d662c60234ac782bc92199e64177e125` (identical across implementations and rounds).

