# `png`

Pure-Pion RFC 2083 PNG codec built on `flate` (reusing its Slice-by-16 CRC-32 and RFC 1950 zlib codec with zero duplicated deflate code).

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
- `decode_raw(data : Bytes, limits : DecodeLimits) -> Result[RawPng, PngError]`
- `encode_rgba(width : Int, height : Int, rgba : Bytes) -> Result[Bytes, PngError]`
- `encode_rgba_with_options(width : Int, height : Int, rgba : Bytes, opts : EncodeOptions) -> Result[Bytes, PngError]`
- `encode_rgb(width : Int, height : Int, rgb : Bytes) -> Result[Bytes, PngError]`
- `encode_grayscale(width : Int, height : Int, gray : Bytes) -> Result[Bytes, PngError]`
- `encode_indexed(width : Int, height : Int, bit_depth : Int, palette : Bytes, trns : Bytes, indices : Bytes) -> Result[Bytes, PngError]`
- `PngRowWriter::new(width : Int, height : Int, opts : EncodeOptions, max_output_bytes : Int) -> Result[PngRowWriter, PngError]`
- `PngRowWriter::write_rows(self, rgba : Bytes) -> Result[Unit, PngError]`
- `PngRowWriter::rows_written(self) -> Int`
- `PngRowWriter::finish(self) -> Result[Bytes, PngError]`

## Row writer since 0.1.4

`PngRowWriter` takes 8-bit RGBA rows from the top in batches of any size and
holds two rows, the DEFLATE window and the compressed output, never the whole
picture. The file does not depend on how the rows are batched. A batch that is
not whole rows, or more rows than the height, is refused; `finish` needs every
row. Passing `max_output_bytes` is `LimitExceeded`, and every later call fails.
A 4096×4096 picture made and written 64 rows at a time peaks at 4.5 MiB against
131.5 MiB for making it whole and calling `encode_rgba`, at 0.85× the speed
(`bench/run_bench.sh`, BENCH 7, Linux x86-64).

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
