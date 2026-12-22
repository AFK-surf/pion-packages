# `gif` (`v0.2.0`)

Pure Pion GIF87a / GIF89a decoder and GIF89a encoder for still images and animation.

- **100% Pure Pion**: `0 extern "C"`, `0 World`, `0` external dependencies, `0` module-level mutable state (`DecodeLimits` is `Send`).
- **Full GIF87a / GIF89a Support**:
  - Header & Logical Screen Descriptor (`GIF87a` / `GIF89a`, GCT, background index, pixel aspect ratio).
  - Graphic Control Extension (`0x21 0xF9`: `delay_cs`, transparency, all 4 Disposal Methods: `Unspecified`, `DoNotDispose`, `RestoreToBackground`, `RestoreToPrevious`).
  - Application Extension (`NETSCAPE2.0` / `ANIMEXTS1.0` loop count), Comment / Plain Text / unknown extension handling.
  - Image Descriptor (Local Color Table, sub-rectangles with clipping, 4-pass Interlaced de-interlacing).
  - High-speed variable-width LSB-first LZW decoder (`min_code_size` 2..8, 12-bit 4096-entry flat tables, 64-bit bit buffer with 48-bit batch refill, stackless backward write, Deferred Clear Code, KwKwK, malformed-code guards).
  - Full-canvas RGBA8888 animation compositor (`decode`, `decode_first_frame`) and raw de-interlaced palette-indexed decoding (`decode_indexed`).
  - `DecodeLimits` bomb guard (canvas dimensions, pixel count, sub-rect pixels, frame count, total output bytes).

## Quick Usage

```pion
import "gif"

let img = gif::decode(raw_bytes)
let first = gif::decode_first_frame(raw_bytes)
let hdr = gif::probe_header(raw_bytes)
```

## Encoding

Construct an `IndexedFrame` with row-major `ImmBytes` indices. The frame rectangle must fit the logical
screen. Color tables are packed RGB triples with up to 256 entries. An empty local table selects the
global one. An empty global table requires a local table for each frame. Pass `None` for an absent
transparent index and `LoopCount::None` when no animation loop extension is needed.

`quantize_rgba` converts straight-alpha RGBA8888 into immutable palette bytes and indices. It preserves
exact RGB when the distinct colors fit and otherwise uses weighted median cut. Alpha below 128 is
transparent. Higher alpha values are opaque. A transparent color consumes one palette entry.

```pion
import "gif"

fn encode_picture(width : Int, height : Int, rgba : Bytes) -> Result[Bytes, gif::GifEncodeError] {
  let pixels = gif::quantize_rgba(rgba, 256)?
  let options = gif::EncodeOptions::{
    width, height, global_color_table: pixels.color_table, background_color_index: 0,
    loop_count: gif::LoopCount::None,
  }
  let frame = gif::IndexedFrame::{
    left: 0, top: 0, width, height, delay_cs: 0, disposal: gif::DisposalMethod::Unspecified,
    transparent_index: pixels.transparent_index, local_color_table: Bytes::new(0).take_imm(),
    indices: pixels.indices,
  }
  gif::encode(options, [frame])
}
```

For streaming, create `GifEncoder::new(options)` and write `encoder.header()` once. Call
`encoder.write_frame(frame, sink)` for each of one or more frames, then write `gif_trailer()`.
The sink receives owned `Bytes` chunks of at most 4,096 bytes and may consume or retain them.
Encoder working memory is bounded independently of animation length. The caller can capture IO
capabilities in the sink. Invalid frames produce no output. After a sink failure the current frame
may have been partially written, so rewind to its start or discard the stream.

## Verification

```sh
sh scripts/verify.sh packages/gif
pionc run packages/gif/wasm_smoke
pionc run --release packages/gif/wasm_smoke
pionc run --target wasm32 packages/gif/wasm_smoke
pionc run --release --target wasm32 packages/gif/wasm_smoke
pionc run --release packages/gif/thread_smoke
python3 -B packages/gif/bench/bench_compare.py --out "$(mktemp -d)"
sh packages/gif/bench/run_bench.sh
```
