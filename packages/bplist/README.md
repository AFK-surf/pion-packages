# `bplist` — Apple Binary Property List (`bplist00`) Codec

100% pure-Pion, zero-dependency, `wasm32`-compatible, `World`-free encoder and
strict bounded decoder for Apple's Binary Property List (`bplist00`) format.

## Features

- **Complete `bplist00` data model**: `Null`, `Bool`, `Int` (1/2/4/8-byte BE with
  signed 64-bit support), `UInt` (16-byte BE `0x14` for `[2^63, 2^64 - 1]`,
  rejecting out-of-range 128-bit values), `Real` (4-byte `0x22` and 8-byte `0x23`
  IEEE-754 BE), `Date` (`0x33` strictly 8-byte Apple epoch seconds; other widths
  rejected), `Data`, `AsciiString` (strict 7-bit ASCII), `Utf16String` (UTF-16BE
  with strict surrogate-pair validation), `Uid`, `Array`, `Set`, and `Dict`.
- **Full 1..8-byte trailer widths**: Accepts any `offsetIntSize` in `1..=8` and
  any `objectRefSize` in `1..=8` (not restricted to power-of-two widths), while
  rejecting `0` or `> 8`.
- **Canonical & deduplicating encoder**: Deduplicates scalar values by default,
  selects minimal 1/2/4/8-byte integer, offset, and reference widths (using
  CoreFoundation-compatible `< 256` / `< 65536` `objectRefSize` thresholds), and
  supports optional canonical lexicographical dictionary key sorting
  (`EncodeOptions::canonical()`).
- **Hardened DoS limits (`Limits`)**:
  - `max_input_bytes`: 16 MiB default
  - Exact overflow-free offset table check (`offsetTableOffset + numObjects * offsetIntSize == fileSize - 32`)
  - Upfront zero-allocation validation of every offset (`8 <= offset < offsetTableOffset`)
  - `max_depth`: 64 default (hard cap 1024)
  - DFS `visiting` cycle detection
  - `max_nodes`: 1,000,000 default (blocks billion-laughs DAG expansion bombs)
  - `max_decoded_bytes`: 64 MiB default (checked prior to allocation)
  - Strict error reporting on all out-of-bounds or malformed inputs (no silent truncation)

## Provenance

Independently implemented in pure Pion from public `bplist00` format
documentation and verified via bidirectional differential testing against
Python 3's standard library `plistlib` (`FMT_BINARY`). See
`THIRD_PARTY_NOTICES.md`.

## Verification & Benchmarks

```sh
sh scripts/verify.sh packages/bplist
pionc build --target wasm32 packages/bplist/wasm_smoke
sh packages/bplist/bench/run_bench.sh
```
