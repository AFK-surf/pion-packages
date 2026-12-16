# ico

ICO and CUR directory parsing, PNG and DIB decoding, and PNG-backed encoding.

- `decode_directory(data)` returns entries in file order. It reads embedded
  headers for dimensions, bits per pixel and format without inflating pixels.
  A zero dimension in the directory means 256.
- `decode(data)` selects the entry with the greatest pixel area. Equal areas
  prefer higher bits per pixel, then the first entry in directory order.
  `decode_all(data)` returns all entries in file order.
- `decode_with_limits` and `decode_all_with_limits` bound the file and entry
  count, as well as the selected or aggregate output. The directory-only
  variant uses the input byte and entry-count limits.
- `encode_rgba(width, height, rgba)` writes one icon. `encode_multi(frames)`
  writes 1–256 frames in order. Give all frames a hotspot to produce a CUR
  file. A cursor hotspot uses zero-based pixel coordinates within its frame.

Decoded pixels are straight RGBA8 in top-to-bottom order. In DIB entries the
AND mask forces masked pixels transparent. For 32-bit BI_RGB with an all-zero
alpha byte and a present mask, the mask supplies the legacy transparency.
A 32-bit frame may omit its AND mask. Encoded entries use RGBA8 PNG.

The default decoder accepts at most 256 entries, 16 MiB of input, 4,194,304
decoded pixels and 16 MiB of RGBA output. See the [benchmarks](../../BENCHMARKS.md#bmp-ico-and-image_resize).

Version 0.1.1 validates every directory entry while retaining only the best
entry for single-frame decoding. DIB decoding uses the packed BMP path.
PNG entries still use the bounded PNG decoder.

Version 0.1.2 pins the package tree containing `png` 0.1.3 and `flate` 0.1.9
through the existing relative dependencies. A consumer can run `pionc add ico`
without adding either package directly. See the
[PNG frame benchmark](../../BENCHMARKS.md#flate-019-and-ico-012).
