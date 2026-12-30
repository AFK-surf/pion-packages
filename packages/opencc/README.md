# OpenCC

A pure Pion engine for staged Simplified/Traditional Chinese conversion using
caller-supplied dictionary packs. Each stage applies the longest matching UTF-8
key at the current position, then passes its output to the next stage.

```pion
import "opencc"

pub fn example(pack : Bytes, text : String) -> Result[String, opencc::OpenCcError] {
  let dict = opencc::OpenCcDict::from_bytes(pack)?
  Ok(dict.convert(text))
}
```

- `OpenCcDict::from_bytes(pack)` validates the pack and retains an immutable
  snapshot. Reuse the dictionary across conversions.
- `OpenCcDict::convert(text)` returns converted text.
- `OpenCcDict::convert_with_edits(text)` also returns a sparse array of
  `SpanEdit` values. Each edit has half-open raw and mapped UTF-8 byte ranges.
  A replacement with the same byte length and the same internal code point
  boundaries needs no edit. Between edits, apply the byte delta at the end of
  the preceding edit. Inside an edit, snap to the opposite range's start.
- `compose_span_maps(first, second)` takes ordered, non-overlapping edit arrays
  for consecutive conversions and returns the composed sparse mapping.
- `encode_pack(stages)` builds a pack from stages of strictly UTF-8-byte-sorted
  `(key, value)` pairs. Empty values delete matching text. Invalid stage counts,
  lengths, or key order produce empty bytes, which the decoder rejects.
- `OpenCcError::to_string()` provides a human-readable error.

## Dictionary packs

Use a local OpenCC checkout. The packer supports the 14 configurations in
OpenCC `ver.1.1.9`. Omit `--config` to generate all of them.

```sh
python3 scripts/pack_opencc.py --opencc-dir /path/to/OpenCC --out-dir /tmp/packs --config s2twp
python3 scripts/pack_opencc.py --opencc-dir /path/to/OpenCC --out-dir /tmp/packs --config s2twp --check
```

`--check` compares existing files byte-for-byte with regenerated packs.
The engine accepts `OPENCC01` and Reading Steiner's legacy `RSOCC01\0`.
Both headers are followed by a little-endian 32-bit stage count (up to 32).
Each stage stores its exact maximum key length and entry count as little-endian
32-bit integers. Each entry stores two little-endian 16-bit lengths, followed by
the UTF-8 key and value. Keys must be nonempty and strictly sorted by UTF-8 bytes
within each stage. The engine rejects trailing bytes.

Engine and packer code are MIT. OpenCC dictionary data is distributed separately
by upstream under Apache-2.0. [OpenCC source and license](https://github.com/BYVoid/OpenCC/tree/ver.1.1.9)

## Benchmark

Build `bench/pion` with `pionc build --release` and pass an `.occ` pack and a
UTF-8 input file. `bench/reference.py` runs the Reading Steiner reference
matcher in Python with the same two files. Both write converted bytes to stdout.
Run the repository's `scripts/bench_compare.py` with `--warmup 1 --rounds 5` and
one `--impl` per executable. The runner verifies identical stdout SHA-256.
