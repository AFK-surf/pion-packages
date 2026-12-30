# rgbe

Pure Pion Radiance RGBE (`.hdr` / `.pic`) decoding and encoding: no native
code, no `World`, Native and Wasm32 with byte-identical results. Decoded samples
are bit-identical to three.js r187 `HDRLoader` (formerly `RGBELoader`), so a
Pion renderer gets the same environment-map texels as a three.js one.

```pion
import "rgbe"

let image = rgbe::decode(bytes)?            // linear RGBA float32, a = 1.0
let (w, h, half) = rgbe::decode_to_rgba16f(bytes, rgbe::DecodeLimits::default())?
let hdr = rgbe::encode_rgbe(w, h, image.rgba32f)?
```

## API

- `probe_header(data)` / `probe_header_with_limits(data, limits)` parse the
  header and resolution line into `HdrInfo` (program type, `PixelFormat`,
  size, exposure, gamma, optional `Primaries`, stored orientation, data offset).
- `decode(data)` / `decode_with_limits(data, limits)` return an `HdrImage`
  with `rgba32f : FixedArray[Float]`, top-down left-to-right, `a = 1.0`.
- `decode_to_rgba16f(data, limits)` returns `(width, height, pixels)`, IEEE-754
  half floats, little-endian, 8 bytes per pixel, for an `Rgba16Float` texture.
- `decode_rgbe_bytes(data, limits)` returns the raw four-byte RGBE/XYZE quads
  in display order (for GPU-side decoding).
- `encode_rgbe(width, height, rgba32f)` writes `#?RADIANCE`,
  `FORMAT=32-bit_rle_rgbe`, `-Y h +X w` and adaptive RLE scanlines (flat
  pixels when the width is outside 8..32767). Alpha is ignored, negative samples
  become 0, and NaN, infinity or samples above 2^127 are `InvalidInput`.
- `rgbe_to_float(mantissa, exponent)` and `float_to_half(value)` expose the
  two conversions below.
- Every failure is an `RgbeError` (`InvalidMagic`, `UnsupportedFormat`,
  `InvalidHeader`, `InvalidResolution`, `Truncated`, `InvalidScanline`,
  `LimitExceeded`, `InvalidInput`); no input panics.

## Format coverage

- Magic `#?<program>` (`#?RADIANCE`, `#?RGBE`, ...), comment lines, `FORMAT=`
  `32-bit_rle_rgbe` or `32-bit_rle_xyze` (RGBE when absent), `EXPOSURE=`
  (several lines multiply, as in Radiance), `GAMMA=` (last wins) and
  `PRIMARIES=` (eight chromaticities). Exposure and gamma are reported, not
  applied, as in three.js. The header ends at an empty line; a resolution line
  met first also ends it.
- All eight resolution lines (`-Y h +X w`, `+Y h +X w`, `-Y h -X w`,
  `+Y h -X w` and the X-major `±X w ±Y h`) are returned top-down,
  left-to-right.
- Flat pixels, Radiance's old run encoding (`(1, 1, 1, n)` repeats the previous
  pixel `n << shift` times, the shift growing by 8 per consecutive run pixel,
  continuing from the previous scanline), and adaptive RLE (`2, 2, w_hi, w_lo`
  then four channels of run/literal codes) for widths 8..32767, chosen per
  scanline as Radiance's `freadcolrs` does.
- XYZE pixels are converted with Radiance's standard `xyz2rgbmat` (primaries
  R 0.640/0.330, G 0.290/0.600, B 0.150/0.060, equal-energy white, no white
  balance), evaluated in double precision and rounded once to float32.

## Conversion formulas

three.js r187 `HDRLoader.js` (checked against its source):

```js
const scale = Math.pow( 2.0, e - 128.0 ) / 255.0;
dest = byte * scale;                                         // RGBEByteToRGBFloat
dest = DataUtils.toHalfFloat( Math.min( byte * scale, 65504 ) ); // RGBEByteToRGBHalf
```

So a sample is `byte * 2^(e - 128) / 255`: divided by 255, not 256, with no
`+ 0.5` offset and no `e == 0` zero case (an exponent byte of 0 gives tiny
non-zero subnormals). Radiance's own `colr_color` uses `(byte + 0.5) * 2^(e - 136)`
and maps `e == 0` to black; this package follows three.js. `rgbe_to_float`
evaluates the product in double precision and rounds once to float32, as a
`Float32Array` store does.

`float_to_half` is `DataUtils.toHalfFloat`: clamp to ±65504 (infinities and
overflow become the largest finite half, `0x7bff` / `0xfbff`), then the
fox-toolkit base/shift tables, which truncate the mantissa; magnitudes below
2^-24 become signed zero, 2^-24..2^-14 subnormals. NaN, which no RGBE byte
produces, becomes the quiet NaN `0x7e00` with its sign (three.js gives `0x7e00`
or `0xfe00` depending on the engine's NaN bits).

`encode_rgbe` inverts the three.js formula: the exponent is the smallest `k`
with `max(r, g, b) <= 2^k`, and each byte is `round(sample * 255 / 2^k)`. Every
sample is within half a step of the brightest channel. Pixels whose brightest
channel is below 2^-128 are written as black, so every other pixel has a
brightest byte of at least 128 and can never be read as an old-style RLE repeat
code `(1, 1, 1, n)`. The round trip is idempotent for the encoder's own output:
decoding a file written by `encode_rgbe` and encoding it again gives the same
bytes. Other files (for example with non-normalized quads) are not reproduced
byte for byte. Readers using Radiance's `/ 256` formula see these
files about 0.4% darker, the same gap they have with three.js.

## Limits

`DecodeLimits::default()` allows 16,384 pixels per dimension, 33,554,432 pixels
(8192 x 4096) and 256 MiB of input. Limits are checked from the resolution line,
and a body shorter than 4 bytes per scanline is rejected, before any pixel
buffer is allocated. Images above 134,217,727 pixels are always rejected, so
float output stays under 2 GiB.

## Verification

- `rgbe_test.pion`: three.js r187 spot values for both conversions (including
  `e = 0`, `e = 255`, 65504 clamps, subnormals, truncation, ±Inf), FNV-1a
  digests of three.js `FloatType` and `HalfFloatType` output on generated flat
  and adaptive-RLE files, old RLE, XYZE, header fields, all eight orientations,
  encoder round trips and fixed point, sub-2^-128 samples never encoding as an
  old RLE code (1x1, 2x1 after a red pixel, width 8 RLE), accumulated
  `EXPOSURE` overflow and underflow, XYZE half output, every truncation of three files,
  random corruption, malformed scanlines and `DecodeLimits`.
- `wasm_smoke`: `pionc run packages/rgbe/wasm_smoke` gives the same stdout in
  native debug, native `--release`, `--target wasm32` and
  `--target wasm32 --release` (SHA-256
  `5737b80448d37228f3d790439b7f4a8fb19a6b08f6bebd5f75563377c4b18b6c`).
- `bench/run_bench.sh` decodes a 2048 x 1024 RLE file against three.js r187 on
  Node.js with identical stdout; see [BENCHMARKS.md](../../BENCHMARKS.md#rgbe-010-vs-threejs-r187-hdrloader).
