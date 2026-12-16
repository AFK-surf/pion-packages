# bmp

Pure Pion BMP and packed DIB decoding and encoding. Decoded pixels are tightly
packed RGBA8, in top-to-bottom order with straight alpha.

- `decode(data)` decodes a BMP with the defaults below. Supply configuration
  through `decode_with_limits(data, limits)`.
- `decode_dib_with_limits(data, limits)` accepts a packed DIB without the
  14-byte BMP file header. `decode_icon_dib` handles an icon's doubled DIB height,
  expected directory dimensions, and the one-bit AND mask. A 32-bit frame
  may omit the mask.
- `encode_rgb(width, height, rgb)` writes aligned 24-bit BGR scanlines.
  `encode_rgba(width, height, rgba)` writes a 32-bit sRGB BITMAPV4 file with
  explicit RGBA channel masks. Both write bottom-up rows with zero padding.

The decoder supports CORE, INFO and V2 through V5 headers, 1/2/4/8-bit palettes,
16-bit BGR555 or bitfields, 24-bit BGR, 32-bit RGB or bitfields, and RLE4/RLE8.
A negative INFO-family height means top-down scanlines for uncompressed data.
Standalone 32-bit BI_RGB uses an opaque alpha channel. The input color profile
does not change the returned channel values.

Default decode limits are 16,384 per dimension and 16,777,216 pixels, with
separate 64 MiB caps on input and RGBA output. Missing palette entries and
pixels skipped by RLE escape codes yield opaque black. RLE8 repeat runs that
extend past a row are clipped for compatibility. Truncated pixel data, invalid
offsets, invalid channel masks, and RLE literals that cross a row return errors.

The test corpus includes [image-rs 0.25.10](https://github.com/image-rs/image/tree/v0.25.10/tests/images/bmp)
BMP files and its packed clipboard DIB. The V4/V5 24-bit fixtures retain the
headers and two original pixel rows. See the [benchmarks](../../BENCHMARKS.md#bmp-ico-and-image_resize).

Version 0.1.1 swaps red and blue in packed scanlines and expands RLE
palette entries once per image. Row tails never read into the next row.
