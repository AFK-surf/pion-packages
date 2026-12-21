# SQLite page cryptography

`sqlite_crypto` is a pure Pion library for `PionSqliteAEAD v1` and read-only
migration from SQLCipher v4. The caller supplies storage, randomness, and
passwords. The codec operates on one full page at a time.

## PionSqliteAEAD v1

Create a database with a fresh 16-byte salt from a CSPRNG and
`PionSqliteAEAD::from_password` or `from_raw_key`. To reopen a database, pass
the first 24 bytes to `inspect_page1` and supply its salt and mode to the
constructor. The geometry returned by inspection is untrusted until Page 1
authenticates. Use the same password parameters on creation and reopening.
`KdfParams::production()` selects Argon2id v1.3 with 64 MiB, three iterations,
four lanes, and a 32-byte output. `KdfParams::testing()` is for tests.
The raw-key constructor takes a caller-owned 32-byte master key.

The codec sets bit 7 of the first salt byte before deriving any keys. HKDF-SHA256
uses that normalized database salt, the master key, and the ASCII labels
`PionSqliteAEAD v1/page`, `PionSqliteAEAD v1/wal`, and
`PionSqliteAEAD v1/journal` to derive three 32-byte keys.

`PageCodec` accepts SQLite power-of-two page sizes from 1024 through 65536.
SQLite requires at least 480 usable bytes, which puts 512-byte pages outside
both supported modes. The database must be created or repacked with the
selected reserve. Plaintext is a full page with available reserved space.
Decryption returns that space zero-filled.

| Field | Standard | iOS aligned |
| --- | --- | --- |
| Bytes reserved at end of page | 48 | 56 |
| Mode byte | 0 | 1 |
| Fixed zero extension | 0 bytes | 8 bytes |

Every encrypted payload ends with the header `PSAE 01 mode 00 00` (ASCII
`PSAE` followed by four binary bytes), a 24-byte XChaCha20-Poly1305 nonce,
a 16-byte tag, and the mode's zero extension. The caller supplies a fresh
24-byte CSPRNG nonce per encryption. The tag authenticates the header, and
the decoder requires every extension byte to be zero.

Main-file Page 1 stores the normalized database salt at offsets 0–15, the
SQLite geometry at 16–23, and ciphertext from offset 24 to the reserved tail.
Decryption restores the SQLite magic at offsets 0–15. This makes the
encrypted body in the iOS mode a multiple of 16 bytes on Page 1. Other
main-file pages use ciphertext from offset 0 to the tail.

AAD starts with the eight-byte codec header, SQLite page size as u32 big
endian, and reserve as u8. Main-file pages append the one-based page number
as u32 big endian. Page 1 then appends its eight clear geometry bytes.
Journal records append the page number and encrypt the full usable page.

WAL frames use the WAL key and encrypt the full usable page. AAD appends
frame-header bytes 0–15 in their on-disk order (page number, commit size, and
both WAL salts). The Pager computes bytes 16–23, the rolling checksum,
after encryption over the final page including tag, and verifies the checksum
chain before decrypting. The checksum is a WAL framing and corruption check.
Detection of a valid WAL prefix with a missing suffix or replay at the same
authenticated location requires trusted state outside this per-page format.

`zeroize()` clears the owned key buffers and invalidates all codec aliases.
Serialize erasure with calls using the same codec. The caller manages its own
password or raw key buffers.

## SQLCipher v4 migration

Open `SqlCipherV4Reader` with the passphrase and the raw first 16 bytes of the
legacy database. It handles the SQLCipher v4 default 4096-byte pages with
`plaintext_header_size=0`, AES-256-CBC without padding, a 16-byte IV, and a
64-byte HMAC-SHA512 (80 reserved bytes). PBKDF2-HMAC-SHA512 derives the
encryption key in 256,000 iterations and the MAC key in two iterations with
the salt XORed by `0x3a`. The reader verifies the full HMAC over ciphertext,
IV, and the little-endian page number before decryption.

The result preserves the legacy 80-byte reserved geometry. Migrate by reading
through the legacy codec and copying logical SQLite content to a new database
using the chosen Pion reserve. Codec replacement alone would change the
usable space required by SQLite's b-tree and overflow pages.

## Checks

```sh
pionc fmt --check --json packages/sqlite_crypto
pionc check --json --include-tests packages/sqlite_crypto
pionc test --json packages/sqlite_crypto
pionc build --target wasm32 -o /tmp/sqlite_crypto_smoke.wasm packages/sqlite_crypto/wasm_smoke
pionc run --target wasm32 packages/sqlite_crypto/wasm_smoke
pionc run packages/sqlite_crypto/wasm_smoke
python3 scripts/check_path_deps.py
python3 packages/sqlite_crypto/fixtures/generate.py --check
```

The fixture generator uses Python's `hashlib`, OpenSSL 3.5+ and libsodium.
It generates two SQLCipher pages and independent wire digests for main
pages, the 56-byte mode, WAL, rollback journal, and Argon2id-derived keys.
The Pion tests also pin RFC 5869 case 1 and the IETF XChaCha20-Poly1305 draft
A.3.1 vector.

## Benchmark

Run `PIONC=pionc python3 packages/sqlite_crypto/bench/run.py` for an
interleaved comparison with a Python harness around libsodium. Both programs
seal 3504 data pages from a generated 50,000-row SQLite database and hash the
result. This measures end-to-end page processing including file read, SQLite
page framing, and SHA-256.

Linux x86_64, Pion `7174faf9d1`, one warmup and five measured runs.
All output hashes matched.

| Implementation | Min (ms) | Median (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS (MB) | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Python and libsodium | 102.67 | 108.80 | 145.38 | 131.92 | 37.32 | 1.00× |
| Pion | 101.86 | 107.11 | 118.34 | 134.00 | 15.99 | 1.02× |
