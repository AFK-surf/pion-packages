# image_probe

Reads the format, size and orientation of an image from its first bytes: PNG, JPEG,
GIF, WebP, HEIF (HEIC), AVIF, BMP, ICO and TIFF. Pure Pion with no dependencies, no native code and no
`World`; Native and Wasm32. It decodes no pixels and never panics.

```pion
import "image_probe"

// `head` is the first 64 KiB of a longer file.
match image_probe::probe_prefix(head, truncated=true) {
  Verified(meta) => {
    let (w, h) = meta.displayed_size() // or meta.raw_width / meta.raw_height
  }
  Truncated => ()        // read more and probe again
  PixelBomb(w, h) => ()  // refuse to decode
  Unsupported => ()      // not an image this package reads
}
```

## API

- `probe_prefix(prefix, truncated~=false, max_pixels~=64000000L) -> ProbeResult`.
  The default limit is 64 MP (8000 x 8000).
- `probe(bytes) -> ProbeResult`: the same for a whole file with the default limit.
- `ProbeResult`
  - `Verified(ImageMeta)`: the header was read and is within the limit.
  - `Truncated`: the prefix ends before the header does. Only with `truncated=true`;
    a whole file that ends inside its header is `Unsupported`.
  - `PixelBomb(width, height)`: more than `max_pixels` pixels. Stored size.
  - `Unsupported`: another format, or a malformed or ambiguous header. More bytes would
    not change the answer.
- `ImageMeta { format, raw_width, raw_height, orientation }`
  - `raw_width` / `raw_height`: the size as stored, before any rotation.
  - `orientation`: EXIF values 1..8 for every format, 1 when nothing is stated.
  - `displayed_size()`: width and height swapped for orientations 5..8.
- `ImageFormat`: `Png`, `Jpeg`, `Gif`, `Webp`, `Heif`, `Avif`, `Bmp`, `Ico`, `Tiff`.

A longer prefix never contradicts a shorter one: `Truncated` turns into one of the other
three, and those stay.

## What is read

| Format | Size | Orientation |
| --- | --- | --- |
| PNG | `IHDR` | 1 |
| GIF | logical screen (`GIF87a`, `GIF89a`) | 1 |
| WebP | `VP8X` canvas, `VP8L` or `VP8 ` frame | 1 |
| JPEG | first frame header (all SOF types) | IFD0 `Orientation` of the EXIF APP1 segment |
| HEIF, AVIF | `ispe` of the primary item | `irot` and `imir` of the primary item |
| BMP | DIB header | 1 |
| ICO | largest entry of the directory | 1 |
| TIFF | `ImageWidth`, `ImageLength` of the first directory | `Orientation` of the first directory |

- JPEG segments are skipped by length, so the thumbnail inside APP1 is never taken for
  the picture, and the orientation in IFD1 (the thumbnail's) is ignored.
- HEIF / AVIF: `pitm` names the primary item and `ipma` its properties. If the primary
  item, its entry or its one `ispe` is missing or ambiguous, the result is `Unsupported`,
  never the size of another item. All children of `meta` are walked, so a second `pitm`
  or `iprp` is found wherever it is. `irot` 90 / 180 / 270 degrees (anticlockwise) is EXIF
  8 / 3 / 6; with `imir` the two are composed in the order of association.
- WebP: the declared RIFF and chunk sizes must hold the header read here (RFC 9649).
- `Avif` or `Heif` follows the major brand, else the first compatible brand that names a
  codec. Files with only generic image brands (`mif1`, `miaf`, ...) are `Heif`.
- BMP: DIB headers of 12, 40, 52, 56, 64, 108 and 124 bytes, which must be there whole. A
  negative height (rows stored top down) is reported as positive.
- ICO: the size is that of the entry with the largest area, the first of equal ones, which
  is the size `ico::decode` returns. A stored side of 0 is 256. Only the directory is read,
  not the images, and an entry without bytes or inside the directory makes the file
  `Unsupported`. Cursors (`.cur`) are `Unsupported`.
- TIFF: both byte orders. The directory often follows the pixels, so a prefix is `Truncated`
  until it reaches the directory's end. A first directory marked as a reduced-size version
  of another picture (`NewSubfileType` bit 0, as in DNG) is `Unsupported`: its size is a
  thumbnail's. An orientation outside 1..8 is 1. BigTIFF is `Unsupported`.

## Limits

- An EXIF orientation in PNG (`eXIf`) or WebP (`EXIF`, stored after the pixels) is not read.
- A HEIF clean aperture (`clap`) is not applied: the size is that of `ispe`.
- `prefix` is not cut to 64 KiB. A JPEG with large ICC or MPF segments, or a HEIF with
  `meta` after `mdat`, can need more; the walk is linear in the bytes given.

## Tests

`pionc test packages/image_probe`: 26 tests, among them every prefix length of fourteen files,
malformed boxes, and 84,000 mutated, random and generated inputs checked for panics and
for agreement between a prefix and the whole file. The basic HEIF / AVIF cases follow the
tests of invar's `pixels` package.

`wasm_smoke` prints the same bytes in Native and Wasm32, debug and release.

## Benchmark

`sh packages/image_probe/bench/run_bench.sh` compares with the Rust `imagesize` crate
0.14.0 on two corpora of the first six formats. On Linux x86_64 Pion is behind on both:

| Corpus | Pion | `imagesize` | |
| --- | ---: | ---: | ---: |
| encoded images (`bench/gen_real_corpus.py`) | 135 ns per file | 60 ns | `0.44x` |
| generated headers, camera metadata (`bench/gen_corpus.py`) | 212 ns per file | 63 ns | `0.30x` |

Sources, encoder versions and SHA-256 are in [`BENCHMARKS.md`](../../BENCHMARKS.md#image_probe).
The encoded images come from libheif's example photos and ffmpeg; the script downloads
them, and none are stored here.

Version 0.2.0 adds BMP, ICO and TIFF. `ImageFormat` has three more cases, so an exhaustive
`match` on it needs them too; results for the first six formats are unchanged.
