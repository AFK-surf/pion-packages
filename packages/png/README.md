# `png`

Pure-Pion RFC 2083 PNG codec built on `flate`, with an opt-in fast RGBA encoder.

- **100% pure Pion**, zero `World`, zero C sources, Wasm32-compatible.
- **Full RFC 2083 Decoder**:
  - All 5 color types & legal bit depths: Grayscale (`1/2/4/8/16`), RGB (`8/16`), Indexed Palette (`1/2/4/8`), Grayscale+Alpha (`8/16`), RGBA (`8/16`).
  - All 5 scanline filters (`None`, `Sub`, `Up`, `Average`, `Paeth`) with zero-copy direct RGBA8888 unfiltering.
  - Adam7 interlacing, multi-`IDAT` assembly, `PLTE`, `tRNS`, `gAMA`, `sRGB`, `pHYs`, and `iCCP` chunks.
  - Verified against all 176 official Willem van Schaik PngSuite images (`162` valid byte-for-byte RGBA SHA-256 parity with Go `image/png` + `14` corrupt images strictly rejected).
  - Strict security & DoS defenses: per-chunk CRC-32 verification, critical-chunk rejection, `Int64` stride overflow guards, `DecodeLimits` (`max_width`, `max_height`, `max_pixels`, `max_decompressed_bytes`, `max_iccp_bytes`), and exact-sized zlib bomb bounds.
- **Encoder Scope**:
  - 8-bit Grayscale (`encode_grayscale`), 8-bit RGB (`encode_rgb`), 8-bit RGBA (`encode_rgba` / `encode_rgba_with_options`, all 5 filters + adaptive per-row selection), and `1/2/4/8`-bit Indexed Palette with `PLTE` + optional `tRNS` (`encode_indexed`, with strict palette size `<= 2^bit_depth` and per-pixel index bounds validation).

## Public API

- `probe_header(data : Bytes) -> Result[PngInfo, PngError]`
- `decode(data : Bytes) -> Result[DecodedPng, PngError]`
- `decode_with_limits(data : Bytes, limits : DecodeLimits) -> Result[DecodedPng, PngError]`
- `validate(data : Bytes) -> Result[PngInfo, PngError]`
- `validate_with_limits(data : Bytes, limits : DecodeLimits) -> Result[PngInfo, PngError]`
- `decode_raw(data : Bytes, limits : DecodeLimits) -> Result[RawPng, PngError]`
- `encode_rgba(width : Int, height : Int, rgba : Bytes) -> Result[Bytes, PngError]`
- `encode_rgba_with_options(width : Int, height : Int, rgba : Bytes, opts : EncodeOptions) -> Result[Bytes, PngError]`
- `encode_rgba_fast(width : Int, height : Int, rgba : Bytes) -> Result[Bytes, PngError]`
- `encode_rgb(width : Int, height : Int, rgb : Bytes) -> Result[Bytes, PngError]`
- `encode_grayscale(width : Int, height : Int, gray : Bytes) -> Result[Bytes, PngError]`
- `encode_indexed(width : Int, height : Int, bit_depth : Int, palette : Bytes, trns : Bytes, indices : Bytes) -> Result[Bytes, PngError]`
- `PngRowWriter::new(width : Int, height : Int, opts : EncodeOptions, max_output_bytes : Int) -> Result[PngRowWriter, PngError]`
- `PngRowWriter::new_fast(width : Int, height : Int, max_output_bytes : Int) -> Result[PngRowWriter, PngError]`
- `PngRowWriter::write_rows(self, rgba : Bytes) -> Result[Unit, PngError]`
- `PngRowWriter::rows_written(self) -> Int`
- `PngRowWriter::finish(self) -> Result[Bytes, PngError]`

## Validation since 0.1.5

`validate` and `validate_with_limits` check a file without producing pixels.
They accept and reject exactly what `decode` and `decode_with_limits` do, for
every color type, bit depth and Adam7, with the same `PngInfo` or `PngError`:
chunk order and CRCs, limits, the zlib stream, the exact scanline length and
the filter byte of every row. The scanlines are still inflated into memory; no
RGBA buffer is allocated and no filter is undone. `probe_header` is cheaper but
does not look inside `IDAT`.

RGB8 files without interlacing or a `tRNS` color key now unfilter straight into
the RGBA output, one pixel at a time, with no row buffers in between.

## Row writer since 0.1.4

`PngRowWriter` takes 8-bit RGBA rows from the top in batches of any size and
holds two rows, the DEFLATE window and the compressed output, never the whole
picture. The file does not depend on how the rows are batched. A batch that is
not whole rows, or more rows than the height, is refused; `finish` needs every
row. Passing `max_output_bytes` is `LimitExceeded`, and every later call fails.

Use `PngRowWriter::new_fast` or `encode_rgba_fast` for lossless transcodes
where encoding time matters more than file size. These APIs use the PNG Sub
filter, a reusable 64 KiB staging buffer, a single-pass match finder, and
one predefined Huffman tree. Incompressible blocks are stored directly.
The standard writer still accepts a filter strategy and compression level.
Both writers grow small outputs on demand and collect larger output in
2 MiB blocks. `finish` returns a contiguous PNG.

<!-- docs:begin:png -->
A 4096×4096 picture made and encoded, whole or 64 rows at a time (`bench/run_bench.sh`, BENCH 7). AMD Ryzen 7 7745HX, Linux x86_64, one logical CPU; png 0.1.4 at `c4a94afd`, `pionc build --release` at `062d379d`; 1 warmup and 11 interleaved rounds.

| | Median (ms) | Min (ms) | P95 (ms) | Peak RSS (MiB) | File (bytes) | Speed |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `encode_rgba` | 281.469 | 280.402 | 288.350 | 131.39 | 273,926 | 1.00× |
| `PngRowWriter` | 321.693 | 321.093 | 380.282 | 4.52 | 296,047 | 0.87× |

The row writer is slower and its file is 8.1% larger. The two files differ, so before timing the script decodes each and stops unless it gives the source pixels. The timed runs print only the picture size.
[PR #515](https://github.com/AFK-surf/pion-packages/pull/515) recorded 285 and 327 ms (0.87×) with the same file sizes, on a machine it does not name.
<!-- docs:end:png -->

## Decode and encode performance in 0.1.3

Single IDAT chunks decode directly from the input range. Fragmented streams
use one assembly buffer after chunk order, lengths and CRCs are checked.
RGBA8 filtering uses independent packed byte lanes, including the original
Paeth tie order. Palette entries are expanded once per indexed 8-bit image.

Medians in milliseconds for the 512×512 drivers in `bench/run_bench.sh`,
Linux x86-64, Pion `1c9c44f7`, Go 1.24.4. All implementations ran on one
locked CPU in rotating order with identical stdout each round.

| Operation | 0.1.2 | 0.1.3 | Go image/png | Go / 0.1.3 |
| --- | ---: | ---: | ---: | ---: |
| PNG RGBA8 ×50 | 186.48 | 56.18 | 183.83 | 3.272× |
| PNG palette ×50 | 165.47 | 48.33 | 199.93 | 4.137× |
| PNG RGBA16 ×30 | 475.56 | 418.92 | 775.40 | 1.851× |
| PNG Adam7 ×30 | 512.40 | 259.88 | 594.26 | 2.287× |
| PNG gray ×50 | 213.21 | 74.35 | 201.12 | 2.705× |
| PNG encode ×10 | 294.38 | 166.95 | 292.89 | 1.754× |

The encoded image is 19,963 bytes in both Pion versions and 15,463 bytes
in Go. See [the complete measurements](../../BENCHMARKS.md#png-013-and-flate-018)
for sample counts, tails, memory, throughput and the ICO comparison.
