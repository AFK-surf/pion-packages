# rar

Pure-Pion, dependency-free, Sans-IO RAR4 and RAR5 container archive parser.
Supports both Native and Wasm32 targets without `World` dependencies.

## Features

- **RAR4 (`Rar!\x1A\x07\x00`) and RAR5 (`Rar!\x1A\x07\x01\x00`)**: Automatic
  signature detection at offset 0 or after an SFX prefix (`Limits.max_sfx_offset`).
- **Two reader modes**:
  - `RarReader::open(data)` / `RarReader::open_with_limits(data, limits)` for
    zero-copy in-memory `Bytes` parsing and stored-entry extraction.
  - `RarStreamReader::open(total_size, read_at)` /
    `RarStreamReader::open_with_limits(...)` for random-access inspection of
    multi-gigabyte archives without loading compressed payloads into RAM
    (supports 64-bit RAR4 `LHD_LARGE` and RAR5 vint offsets).
- **Filename decoding**: Native UTF-8 names in RAR5, full `LHD_UNICODE`
  flag/byte-stream decoding (opcodes 0–3 including high-byte correction) in RAR4,
  and raw `raw_name : Bytes` + `is_utf8 : Bool` preservation for legacy OEM
  codepages (Shift-JIS, GBK, CP866, etc.) so callers can decode via `charset_sniff`
  and `encoding`.
- **Metadata & integrity**: Header CRC-32 (RAR5) / CRC-16 (RAR4) verification,
  stored-entry payload CRC-32 verification (`read_stored_entry` and
  `read_stored_entry_chunks`), RAR5 extra-area encryption (`0x01`) and
  Unix/Windows FILETIME timestamps (`0x03`), RAR4 MS-DOS timestamps, solid/volume
  flags, and encrypted-header detection (`CRYPT` / `MHD_PASSWORD`).
- **Day-1 security limits**: Configurable `Limits` bounding `max_entries`,
  `max_name_bytes`, `max_header_bytes`, `max_sfx_offset`, `max_extract_bytes`,
  and `verify_header_crc`.

## Scope

This package parses RAR4/RAR5 archive containers and extracts **Store** (method
`0` in RAR5, `0x30` in RAR4) entries with CRC-32 validation. Compressed entries
are indexed with full metadata and explicitly return
`Err(RarError::UnsupportedCompression(method))` on extraction; encrypted and
split-volume entries return `EncryptedEntry` and `SplitEntry`.

## Verify

- Native tests: `pionc test --json packages/rar` and `pionc test --release --json packages/rar`
- Wasm32 smoke entry: `packages/rar/wasm_smoke`
- Head-to-head benchmark vs `bsdtar` (libarchive): see [BENCHMARKS.md](BENCHMARKS.md)
  and [bench/run_bench.py](bench/run_bench.py).
- Provenance and license notice: see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
