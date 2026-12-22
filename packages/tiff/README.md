# tiff

Decodes the first image of a baseline TIFF 6.0 file to RGBA8. Pure Pion on top of
[`flate`](../flate), no native code and no `World`; Native and Wasm32.

```pion
import "tiff"

match tiff::decode(data) {
  Ok(img) => draw(img.width, img.height, img.rgba)
  Err(e) => log(e.to_string())
}
```

## API

- `decode(data) -> Result[TiffImage, TiffError]`: with the default limits.
- `decode_with_limits(data, limits) -> Result[TiffImage, TiffError]`.
- `TiffImage { width, height, rgba }`: straight alpha, four bytes a pixel, rows in stored
  order.
- `DecodeLimits { max_pixels, max_strips, max_tags, max_output_bytes }`. The defaults are
  16,777,216 pixels, 65,536 strips, 512 tags and 64 MiB of RGBA8. One decoded strip may
  take twice `max_output_bytes`: a full-size RGBA picture of 16 bits a sample.
- `TiffError`: `NotTiff`, `Invalid(why)`, `Unsupported(why)`, `LimitExceeded(what)`.

## What is read

| | |
| --- | --- |
| Byte order | `II*\0`, `MM\0*` |
| Layout | strips, samples of a pixel together |
| Compression | none (1), LZW (5), Deflate (8 and 32946, zlib or raw), PackBits (32773) |
| Predictor | none, horizontal differencing (8 and 16 bits) |
| Samples | 8 or 16 bits unsigned: gray (either polarity), RGB, each with or without alpha; 8-bit palette |

- 16-bit samples and palette entries keep their high byte.
- `ExtraSamples` 1 (associated alpha) is divided out. A first extra sample of any other
  kind is taken as straight alpha; further ones are skipped.
- The `Orientation` tag is not applied. [`image_probe`](../image_probe) reads it.

Not decoded, `Unsupported`: tiles, separate planes, JPEG, CCITT, bilevel and 4-bit
samples, signed and floating-point samples, reversed bit order, CMYK, YCbCr, CIELab and
BigTIFF (`NotTiff`). Pages after the first are ignored. There is no encoder.

## Strictness

A picture is returned whole or not at all, never with rows filled in:

- The directory, the values of every tag read and every strip needed must be inside the
  file. A tag read here may not appear twice.
- A strip must decode to exactly its rows. LZW needs its End code, a zlib stream its
  checksum, and a PackBits run may not cross a row.
- Limits, and whether the strips could possibly hold the picture, are checked before any
  pixel buffer is allocated.

## Tests

`pionc test packages/tiff`: synthetic files for every layout and malformed directory, every
prefix and changed byte of five small files, and ten pictures of golang.org/x/image v0.48.0
compared with the pixels its own decoder gives. `wasm_smoke` prints the same bytes in Native
and Wasm32, debug and release.

## Benchmark

`sh packages/tiff/bench/run_bench.sh` decodes five generated 1024 x 768 files against
golang.org/x/image/tiff.

<!-- docs:begin:tiff -->
AMD Ryzen 7 7745HX, Linux x86_64. Go is golang.org/x/image/tiff v0.48.0, go1.27.4; Pion is `pionc build --release` at `062d379d`.
20 decodes a run, 1 warmup and 5 interleaved rounds. Both write the same bytes for every file.

| File | | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS (MiB) | Speed vs Go |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `rgb8_raw` | Go | 55.454 | 49.919 | 66.746 | 1135 | 22.52 | 1.00x |
| `rgb8_raw` | Pion | 33.718 | 33.304 | 34.681 | 1866 | 9.94 | 1.64x |
| `rgb8_packbits` | Go | 90.769 | 90.630 | 100.290 | 693 | 41.02 | 1.00x |
| `rgb8_packbits` | Pion | 42.387 | 38.401 | 46.518 | 1484 | 10.14 | 2.14x |
| `rgb8_lzw_predictor` | Go | 254.943 | 246.097 | 260.813 | 247 | 19.06 | 1.00x |
| `rgb8_lzw_predictor` | Pion | 174.370 | 171.290 | 189.692 | 361 | 8.41 | 1.46x |
| `rgb8_deflate_predictor` | Go | 219.151 | 217.875 | 238.721 | 287 | 16.19 | 1.00x |
| `rgb8_deflate_predictor` | Pion | 107.300 | 105.067 | 113.612 | 586 | 8.43 | 2.04x |
| `gray16_lzw` | Go | 541.406 | 530.817 | 555.005 | 116 | 25.18 | 1.00x |
| `gray16_lzw` | Pion | 163.545 | 160.063 | 170.130 | 385 | 8.83 | 3.31x |
<!-- docs:end:tiff -->

On a busy Apple M5 Pro the same run had Pion behind on `rgb8_raw` (0.79x) and ahead on the
other four (1.64x to 4.01x).
