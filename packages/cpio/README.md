# cpio

Incremental POSIX ODC and SVR4 newc/crc archive parsing with a streaming ODC
writer. The library is pure Pion, dependency-free, and supports Native and
Wasm32.

## Read

Construct a `StreamReader::new()` and call `feed(chunk, emit)` for each input
chunk, including any bytes received after the trailer. The first six bytes
of each header identify its format. The callback receives an `EntryStart`
with a byte pathname, numeric mode, file type (the mode's type bits), and
`Int64` filesize, followed by any `Data` events and a confirming `EntryEnd`.
Consume data synchronously or copy it before reusing the input buffer.
For regular files in crc archives, the low 32 bits of the unsigned payload
byte sum must match the header before the reader emits `EntryEnd`. GNU cpio
writes a zero check field for non-regular records such as symbolic links,
whose payloads are still emitted as bytes. Data delivered before `EntryEnd`
is provisional.

`trailer_reached()` becomes true once the reader has consumed the exact
zero-size `TRAILER!!!` record and its required padding. The reader validates
any following bytes as zero padding. Call `finish()` at input EOF to verify
that the archive ended with a trailer. Reader and callback errors are sticky.

Use `StreamReader::with_limits(limits)` to configure the entry count, pathname
length in bytes excluding the terminator, and combined declared payload size.
The defaults are 100,000 entries, 4,096 pathname bytes, and 10 GiB. Pathnames
with embedded NUL bytes are invalid. Filesystem policy, including path
resolution, symbolic links, and treatment of metadata files, belongs to the
caller. Keep extracted data staged until the parser and the caller's checks
succeed.

## Write

Create an `OdcWriter` with a synchronous byte sink. Call
`write_header(name, mode, filesize)`, then call `write_data(chunk)` until
exactly that many bytes have been written. Repeat for each entry and call
`finish()` to emit the trailer. Each entry has one link and zero UID, GID,
and mtime. ODC can represent sizes through 8 GiB minus one byte. The writer
returns `FieldOverflow` for values beyond the field width and propagates sink
failure on subsequent calls.

## Verify

The tests cover one-byte and jittered chunks, structural trailers, crc
corruption, pathname rules, and archive limits with a virtual 10 GiB stream.
To run the GNU cpio comparison, build `bench/cli` outside the worktree and
pass the executable to `python3 bench/interop.py`. The Wasm32 smoke entry
lives in `wasm_smoke`.
