# `tar` — Pure-Pion TAR Archive Library

Pure-Pion, zero-dependency, production-grade TAR archive reader and writer modeled after Go's standard library [`archive/tar`](https://pkg.go.dev/archive/tar), with Day-1 red-team security defenses built in by default.

## Features

- **Full format support**:
  - **USTAR** (POSIX.1-1988, including prefix/suffix path splitting up to 256 bytes)
  - **PAX** (POSIX.1-2001, both per-file `x` and global `g` extended headers: arbitrary-length `path`, `linkpath`, `size`, `uid`, `gid`, `uname`, `gname`, sub-second `mtime`/`atime`/`ctime`, `SCHILY.xattr.*`, and custom vendor records; O(n) reader deduplication and O(n log n) writer key sorting)
  - **GNU** (`L` LongName, `K` LongLink, base-256 binary integers including negative timestamps and >8 GiB sizes, plus GNU sparse formats `0.0`, `0.1`, `1.0`, and oldgnu `'S'`)
  - **V7** (original Unix V7 tar) and **STAR** (Schily tar reader support)
  - All standard typeflags: `Reg` (`'0'`), `RegA` (`'\0'`), `Link` (`'1'`), `Symlink` (`'2'`), `Char` (`'3'`), `Block` (`'4'`), `Dir` (`'5'`), `Fifo` (`'6'`), `Cont` (`'7'`), `XHeader` (`'x'`), `XGlobalHeader` (`'g'`), `GNULongName` (`'L'`), `GNULongLink` (`'K'`), `GNUSparse` (`'S'`).
- **Pure, `Send`-safe API**:
  - Zero `World` dependency; compiles cleanly to both **Native** and **Wasm32**.
  - Streaming `Reader` (`Reader::new`, `Reader::with_limits`, `next()`, `read_data()`, `read_chunk(max_bytes)`, `is_sparse()`, `sparse_entries()`) parsing headers directly in place from `Bytes` without whole-archive string copies.
  - `Writer` (`Writer::new`, `Writer::with_capacity`, `write_header()`, `write_data()`, `finish()`) with explicit `Int64` 2 GiB (`2,147,482,624` bytes) archive-size guard preventing 32-bit `Bytes` length wrap or heap overflow, plus zero-copy staging for large payloads (`>= 64 KiB`).
  - Callback-driven streaming (`0.2.0`), constant memory and no 2 GiB cap (entries and archives of any `Int64` size):
    - `StreamReader::new(read_chunk)` / `StreamReader::with_limits(read_chunk, limits)` over a `(Int) -> Result[Bytes, String]` source (short reads, over-long chunks and 1-byte sources are all fine; an empty chunk is end of stream), with `next()`, `read_chunk(max_bytes)`, `read_data()`, `copy_data(write_chunk, chunk_size) -> Int64`, `is_sparse()`, `sparse_entries()` and `bytes_read()`. Headers are parsed by the very same code as `Reader` over a bounded look-ahead window, so every format (USTAR, PAX `x`/`g`, GNU `L`/`K`/base-256, V7, STAR, GNU sparse oldgnu/0.0/0.1/1.0), `Limits` check and error message is identical; unread payloads and padding are skipped in 64 KiB chunks.
    - `StreamWriter::new(write_chunk)` over a `(Bytes) -> Result[Unit, String]` sink, with `write_header()`, `write_data()`, `finish() -> Int64` and `bytes_written()`. Headers come from the same encoder as `Writer` (byte-identical output, PAX `size` / GNU base-256 for >8 GiB entries); payload `Bytes` reach the sink without copying.
    - Callback failures surface as `TarError::IoError(msg)`. Every `StreamReader` error is sticky; in `StreamWriter` only `IoError` is sticky, while `WriteTooLong` (more data than the header's size) and `IncompleteWrite` (header or `finish()` before the current entry is complete) leave the writer usable so the caller can correct the call.
    - `Limits::streaming()` raises `max_entry_size` to 1 TiB while keeping the metadata caps. Header chains (PAX/GNU meta payloads, sparse maps) may use at most `4 * max_pax_bytes + 8 KiB` of look-ahead, however the source chunks the stream (an over-long chunk is parsed only up to that budget and its surplus stays buffered). The look-ahead requests only bytes the header chain declares (meta payloads and padding, old-GNU extension blocks, sparse 1.0 maps within the entry's own data, the second EOF block), so the reader never asks the source for a byte past the end-of-archive marker of a framed or live stream (since 0.2.1).
  - High-level helpers: `read_all`, `read_all_with_limits`, `write_all`, and `Entry`.
  - Safe extraction path sanitizer: `clean_extract_path(name)` rejecting `..` traversal, absolute paths, NUL bytes, Windows drive letters / NTFS Alternate Data Streams (`:`), and Windows reserved device names (`CON`, `PRN`, `AUX`, `NUL`, `COM1`–`COM9`, `LPT1`–`LPT9`).
- **Day-1 Red-Team Security Defenses**:
  - Full 64-bit (`Int64`) overflow-safe arithmetic for all sizes, offsets, and timestamps.
  - Explicit `Limits` defaults (`Limits::default()`):
    - `max_entries`: `1,000,000`
    - `max_entry_size`: `256 MiB` (`268,435,456` bytes) — caps both single-entry logical size and `read_all`'s cumulative materialized payload budget (defending against multi-entry sparse OOM bombs; use `Reader::read_chunk` or `Reader::with_limits` to stream larger entries or archives).
    - `max_pax_bytes`: `1 MiB` (`1,048,576` bytes, matching Go `maxSpecialFileSize`)
    - `max_pax_records`: `65,536`
    - `max_sparse_holes`: `1,048,576` (`1 << 20`, matching Go)
  - Strict dual checksum verification (POSIX unsigned + Sun tar signed), truncation detection, and double 512-byte zero-block EOF semantics.

## Quick Start

```pion
import "tar"

pub fn example() -> Result[Array[tar::Entry], tar::TarError] {
  let w = tar::Writer::new()
  let hdr = tar::Header::{
    ..tar::Header::new("hello.txt", 12L),
    mode: 420L, // 0644
    mod_time: tar::Timestamp::unix(1700000000L, 0L),
  }
  match w.write_header(hdr) {
    Ok(_) => ()
    Err(e) => return Err(e)
  }
  match w.write_data("hello world\n".to_bytes()) {
    Ok(_) => ()
    Err(e) => return Err(e)
  }
  let archive = match w.finish() {
    Ok(b) => b
    Err(e) => return Err(e)
  }
  tar::read_all(archive)
}
```

## Testing & Verification

- **Streaming tests** (`src/stream_test.pion`, 22 tests): `StreamWriter` is byte-identical to `Writer` on USTAR/PAX/GNU/global/xattr/non-ASCII/long-name/device/link entries; `StreamReader` matches `Reader` field-for-field and byte-for-byte on all 34 Go testdata archives, 13 truncation points each, 24 single-byte corruptions each and 7 tightened `Limits` sets, under 1/3/7/511/512/513/64 KiB, jittered and over-long source chunks and through `read_data`/`read_chunk`/`copy_data`/skip; two >2 GiB `StreamWriter -> StreamReader` pipelines (2,200,012,345-byte entry copied with a content hash, 2,300,000,001-byte entry skipped to the next entry) run in constant memory; plus >8 GiB PAX/GNU header parity, sticky I/O errors and the writer state machine; strict sources that fail on any read past the archive (meta payloads, GNU long names, 2,040 old-GNU extension blocks, sparse 1.0 maps, every fixture ending in an EOF marker, a 64-byte trailer frame left unread) and look-ahead budget verdicts that do not depend on source chunking.
- **35 compliance & red-team unit tests** (100% passing), embedding 34 official Go 1.27 `archive/tar/testdata/*.tar` archives (USTAR, PAX, GNU, V7, STAR, all 4 sparse formats, signed checksums, truncation, malformed headers) plus red-team vectors (64-bit overflow, PAX bombs, sparse-hole bombs & streaming `read_chunk`, `clean_extract_path` Unix/Windows attacks, writer parity).
- **Differential verification**: 154/154 archives (44 Go testdata + 110 adversarial corpus) read identically to Go 1.27.3 `archive/tar` (Format field ignored), and 303/303 writer specs match Go byte-for-byte.
- **Wasm32 smoke test**: `packages/tar/wasm_smoke/` (including a `StreamWriter -> StreamReader` round trip) builds and runs cleanly with `pionc build --release --target wasm32` and `pionc run --release --target wasm32`.

## Formal Verification (Lean 4)

The core security and numeric kernels of `packages/tar` (`packages/tar/src/{path,format,types}.pion`) are annotated with `#verify` and formally verified end-to-end in Lean 4 (`v4.36.0-rc2` + Aeneas + `PionLean`) directly over the extracted `Tar.Funs` definitions (**0 `sorry`**, **0 `admit`**, **0 `native_decide`**, **0 `bv_decide`**, strictly standard axioms `propext`, `Classical.choice`, `Quot.sound` only).

Reproduce all proofs, axiom audits, and Lean-vs-Native differential checks (38 cases, `diff -u` exit 0) with zero worktree pollution:

```sh
sh packages/tar/proofs/run_proofs.sh
```

### Verified Theorem Suite (`packages/tar/proofs/TarProofs.lean`, 34 audited theorems)

1. **Zip-Slip & Extraction Path Safety (`packages/tar/src/path.pion`)**:
   - `validate_extract_path_bytes_sound`: Master safety theorem over the production `validate_extract_path_bytes` kernel (directly invoked by `clean_extract_path`) proving that any accepted path is simultaneously:
     - non-empty (`b.val.length > 0`);
     - non-absolute (no leading `'/'` or `'\\'`);
     - free of NUL bytes (`0x00`) and `':'` (`0x3A`, blocking Windows drive letters `[A-Za-z]:` and NTFS Alternate Data Streams);
     - free of any parent-directory traversal segment `".."` across both `'/'` and `'\\'` separators (`validate_extract_path_rejects_dotdot`);
     - free of any Windows reserved device name segment (`CON`, `PRN`, `AUX`, `NUL`, `COM1..9`, `LPT1..9`);
     - guaranteed to contain at least one real (non-empty, non-`"."`) segment.
   - `is_windows_reserved_name_total`, `is_windows_reserved_name_sound3`: Totality and case-insensitive soundness (including trailing spaces and `.ext` suffixes).
   - `ascii_upper_spec`, `ascii_upper_idempotent`, `is_path_sep_iff`, `is_dotdot_segment_spec`, `has_invalid_path_byte_spec`.
2. **TAR 512-Byte Block Alignment & Padding Arithmetic (`packages/tar/src/format.pion`)**:
   - `block_padding_total`, `block_padding_zero`: `block_padding` never panics and always yields `p ∈ [0, 512)` with `block_padding 0 = 0`.
   - `padded_size_spec`, `padded_size_zero`, `padded_size_mono`, `padded_size_idempotent`: For all `0 ≤ size ≤ 2^63 - 512`, `padded_size` never overflows, always yields a 512-byte multiple (`r % 512 = 0`) satisfying `size ≤ r < size + 512`, is monotone, and is idempotent.
3. **TAR Numeric Encoding/Decoding — Octal & GNU Base-256 (`packages/tar/src/format.pion`)**:
   - `fits_in_octal_spec`, `fits_in_octal_neg_false`, `fits_in_base256_spec`, `fits_in_octal_imp_fits_in_base256`: Exact capacity bounds for all widths and `Int64` values; negative integers never fit in octal; every octal-fitting integer fits in base-256.
   - `parse_octal_slice_fast_nonneg`: On all standard TAR header fields (`width ≤ 20`, covering 8-byte and 12-byte fields), `parse_octal_slice` never panics and every `Ok v` satisfies `0 ≤ v < 2^60` (never silently wraps negative to bypass `max_entry_size`).
   - `parse_numeric_slice_base256_sign`: For GNU base-256 fields (`b[start] & 0x80 ≠ 0`), `parse_numeric_slice` never panics, positive headers (`& 0x40 = 0`) always decode to `v ≥ 0`, and negative headers (`& 0x40 ≠ 0`) always decode to `v < 0`.
   - `format_numeric_invalid_width`, `format_numeric_spec`: Totality, rejection of `width ≤ 0`, and exact `Ok` length/capacity characterization (`out.length = width ↔ fits_in_base256 width x`).
4. **Typeflags & `TarFormat` Soundness (`packages/tar/src/types.pion`)**:
   - `is_header_only_type_total`, `is_header_only_type_iff`, `typeflag_classification`: Exact characterization of all 14 TAR typeflag constants.
   - `format_equals_iff`, `format_equals_refl`, `format_equals_symm`, `format_equals_trans`: Equivalence relation and exact equality decision on `TarFormat`.

### Proof Artifacts

- `packages/tar/proofs/TarProofs.lean`: Full Lean 4 proof suite over `Tar.Funs`.
- `packages/tar/proofs/CheckAxioms.lean`: `#print axioms` audit across all 34 main theorems (verified: only `propext`, `Classical.choice`, `Quot.sound`).
- `packages/tar/proofs/EvalDiff.lean`: `#guard` + `#eval` test suite over extracted `Tar.Funs`, cross-checked byte-for-byte (`diff -u`) against Pion native execution by `run_proofs.sh`.
- `packages/tar/proofs/run_proofs.sh`: Self-contained verification script using `/private/tmp/pion-lean-tar` (zero git worktree pollution).

## Head-to-Head Benchmarks

Measured on **Linux x86_64** (`pionc 0.1.0`) via `scripts/bench_compare.py` (`--warmup 1 --rounds 5`, strictly interleaved) against Go 1.27.3 stdlib `archive/tar` and Rust `tar` 0.4.46 (`--release`, LTO), with mandatory byte-for-byte stdout SHA-256 verification. All three read benchmarks compute FNV-1a over **every payload byte**.

Reproduce with:

```sh
sh packages/tar/bench/run_bench.sh
```

### Workload 1: Mixed USTAR/PAX/GNU TAR Full Read (20 × 2,000 = 40,000 entries, 122.9 MB, full-payload FNV-1a)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `go_tar`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 147.022 | 129.466 | 187.233 | 836.00 | 3675.55 | 13.56 MiB | **1.53x** (**1.05x** Rust) |
| `go_tar` | 224.529 | 211.917 | 253.985 | 547.42 | 5613.23 | 21.88 MiB | 1.00x (baseline) |
| `rust_tar` | 154.323 | 130.883 | 191.870 | 796.45 | 3858.08 | 7.79 MiB | 1.45x |

_SHA-256 verified identical across all implementations and rounds: `5939564e36969c01c2515f273647be551478b5e83f0c0a5cb833e96990af56d6`._

### Workload 2: Mixed USTAR/PAX/GNU TAR Write (20 × 2,000 = 40,000 entries, 122.9 MB)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `go_tar`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 111.906 | 101.284 | 113.750 | 1098.33 | 2797.66 | 32.09 MiB | **2.04x** |
| `go_tar` | 228.338 | 182.295 | 335.189 | 538.28 | 5708.45 | 40.19 MiB | 1.00x (baseline) |
| `rust_tar` | 61.106 | 58.157 | 72.540 | 2011.43 | 1527.66 | 18.00 MiB | 3.74x |

_SHA-256 verified identical across all implementations and rounds: `bc3a15c6b5370100c6a5c1e1b2cafd3c8a8808e3576da5d9c404939546a63888`._

### Additional Stress Workloads (`packages/tar/audit/run_audit.sh --quick`)

| Workload | `pion` | `go_tar` | `rust_tar` | `pion` vs `go_tar` |
| --- | ---: | ---: | ---: | ---: |
| Write, 64 MiB single file ×10 | 1480.2 ms / 130.0 MiB | 824.8 ms / 325.4 MiB | 1334.2 ms / 130.0 MiB | 0.56x (0.90x Rust; -33% RSS vs baseline) |
| Write, 4,000 PAX records/hdr ×1 | 589.6 ms / 191.4 MiB | 862.3 ms / 235.9 MiB | — | **1.46x** |
| Write, 100k tiny files ×3 | 898.6 ms | 1222.7 ms | 326.7 ms | **1.36x** |
| Header scan, 4,000 PAX records/hdr ×1 | 255.9 ms | 295.1 ms | 207.5 ms | **1.15x** |

### Notes on Performance
- **Full Read (`1.53x` Go, `1.05x` Rust)**: Direct in-place header parsing from `Bytes` (zero whole-archive `String` copy), single-pass 8-byte unrolled checksum + ASCII detection, single-loop `parse_octal_fast` with verified fallback, zero-`String`/`Header` meta-header fast path (`'x'`/`'L'`/`'K'`), `uname`/`gname` last-value caching, zero-alloc standard PAX key interning with lazy `Map` deduplication (`<= 16` records), and full-payload FNV-1a parity across all three implementations.
- **Write (`2.04x` Go mixed, `1.46x` Go on 4,000 PAX records, `1.36x` Go on 100k tiny files)**: Hybrid `StringBuilder` + zero-copy large-payload `Bytes` staging (`>= 64 KiB`) with single-allocation `finish()` (eliminating double 64 MiB `Bytes::concat` and cutting 64 MiB Peak RSS from 194 MiB to 130 MiB, matching Rust), fused USTAR header checksum accumulation (skipping the 345-byte checksum scan), zero-allocation PAX header name & record formatting, single-pass user PAX basic-key scanning, ping-pong O(n log n) merge sort, and explicit `Int64` 2 GiB archive-size guard.
