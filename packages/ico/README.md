# ico

ICO and CUR directory parsing, PNG and DIB decoding, and PNG-backed encoding.

- `decode_directory(data)` returns entries in file order. It reads embedded
  headers for dimensions, bits per pixel and format without inflating pixels.
  A zero dimension in the directory means 256.
- `decode(data)` selects the entry with the greatest pixel area. Equal areas
  prefer higher bits per pixel, then the first entry in directory order.
  `decode_all(data)` returns all entries in file order.
- `decode_entry(data, index)` returns one entry by its place in the directory and reads no
  other, so it works where a damaged entry makes `decode` fail. An index without an entry
  is `InvalidInput`, which no damaged entry gives.
- `decode_best_size(data, target_px)` returns the entry to draw at `target_px` pixels: the
  smallest one whose longer side is at least `target_px`, else the one with the longest
  side. Equal longer sides prefer more pixels, then higher bits per pixel, then the first
  entry. Like `decode`, it refuses a file with a damaged directory entry.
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

Version 0.1.3 adds `decode_entry` and `decode_best_size`. `decode` and the other functions
return what they did before; the text of `InvalidInput` no longer names the encoder.
To fall back past a damaged frame:

```pion
fn any_frame(data : Bytes) -> Option[ico::IcoFrame] {
  // 256 is the default limit of entries. A file that is no icon fails at every index.
  for index in 0..<256 {
    match ico::decode_entry(data, index) {
      Ok(frame) => return Some(frame)
      Err(InvalidInput(_)) => return None
      Err(_) => ()
    }
  }
  None
}
```
