# `updater`

Zero-`World`, Wasm32-compatible application self-update core.

## Features

- **Signed Release Manifest & Feed Verification (`src/manifest.pion`)**:
  - Wire-compatible with desktop/app single-file feeds (`latest.json` with `signed`, `raw`, `deltas[]`, `min_os`, `expires`, `revoked_builds`/`revoked_versions`) and multi-platform service feeds (`builds[platform]`).
  - Use `verify_desktop_feed_with_manifest` to retrieve signed release notes or build metadata with the update decision in one verification. The outer result authenticates and validates the manifest. The inner result applies the host policy and selects the artifact. Install only when the policy result is `Ok(UpdateAvailable(...))`.
  - Strict Ed25519 verification (`crypto::ed25519_verify_strict`) with explicit `KeyRing` (zero hardcoded keys), mandatory `expected_kind` domain separation, pre-allocation Base64 caps, RFC 8785 canonical JSON signing, and strict JSON parsing that rejects duplicate keys (see *JSON* below).
  - `semver::cmp_precedence` rollback protection, monotonic build baseline guard, fail-closed non-empty `KeyRing`, `published_at` anti-freeze watermark, non-skippable `min_os` check, legacy `expires`/`expires_at` accepted and ignored, opt-in delta selection (`allow_delta = false` by default) with strict delta-to-signed-`raw` binding, and strongly-typed `DesktopManifest.notes_url` and `PlatformManifest.{file, notes_url}`.
- **Bit-Exact `SFDELTA1` Binary Delta Codec (`src/delta.pion`, `src/bsdiff.pion`, `src/sais.pion`)**:
  - Multi-file `SFDELTA1` container parser, encoder (with automatic literal fallback on pathological inputs so output streams never exceed the applier's DoS budget), and bounded chunked `flate` bspatch applier.
  - Since 0.3.0 the encoder is bsdiff over a suffix array (SA-IS, linear time) of the old bytes, with whole-file and same-block passes in front of it (see *Delta encoder* below).
  - Pre-allocation `max_output_size` & `expected_made_size` checks, strict buffer bounds (a `(0, 0, z)` record is a pure seek; seeking before or past the old bytes reads zeros; an old offset past ±2^62 is refused, so a run of large seeks never wraps it; bytes after a chunk's deflate stream inside its packed length are refused), and SHA-256 verification on both old and reconstructed payloads.
- **Crash-Safe WAL + Sans-IO Update State Machine (`src/state.pion`)**:
  - Full lifecycle (`Idle -> Checking -> Available -> Downloading -> Verifying -> Staged -> Swapping -> Trial -> Committed`, plus `RollingBack` and `Failed`).
  - Preserves `HealthReceipt` / `confirm_health` (nonce + build + PID verification), `next_trial_attempt`, `begin_rollback` / `finish_rollback` / `abort_swap_rollback`, `decide_recovery`, `LkgRecord`, and in-flight-safe `gc_deletable_builds`.
  - Enforces strict separation between downloaded delta hash and reconstructed target hash, graceful `DeltaFallbackToFull` without quarantining the release, `RestoreFromBackup` effect on swap/trial failure, and strict JSON persistence.

## Dependencies

- `base64`
- `crypto`
- `crypto_accel` (supported native targets require a C toolchain to build and link the C kernels.
  Wasm32 uses the pure Pion software fallback.)
- `flate`
- `json = { std = true }` (the standard library's `std/json`)
- `semver`

## 0.3.6

Client apply and encoder replay share one inflater per patch. In-bounds
differences resume scanning unchanged words after each changed word.
Literal runs and archive gaps use bulk copies. The SFDELTA1 layout, chunk
framing, output budgets and SHA-256 checks are unchanged.

Run the benchmark binary with `large` for four 32 MiB replays, each with
30 MiB of sparse differences and 2 MiB of literals. The existing `delta`
and `manifest` modes have matching Node.js benchmarks. [Results](../../BENCHMARKS.md#flate-v016--updater-v036).

## 0.3.5

`suffix_array` follows Yuta Mori's sais 2.4.1 layout. The scans keep each suffix's S/L type in the sign
of its suffix-array entry. They read only the neighbouring bytes `T[j - 1]` and `T[j]` and keep the
current bucket cursor in a local. The bytes level and the reduced levels are separate functions with
no per-symbol branch on the level kind. The `n / 8`-byte type bit set is gone. A reduced level puts its
bucket arrays in the suffix array's free space when they fit. The result is the same suffix array: a
string has exactly one. `sais_diff_test.pion` keeps the 0.3.4 construction and compares every entry on
random, periodic, monotone, two-symbol and repeat-heavy strings of 0 to 1 MiB. On a 120 MiB synthetic
input, sorting alone ran 2.63× faster on a 2-vCPU Xeon VM. Peak RSS fell from 644.12 to 601.88 MiB.
Patches are byte-identical to 0.3.4 (see [`BENCHMARKS.md`](../../BENCHMARKS.md#updater-v035-sa-is-without-type-bits-and-a-caller-side-compressor)).

`encode_verified_delta_bytes_with_compressor(old, new_data, compress_chunks, ...)` takes the same
arguments as `encode_verified_delta_bytes` plus a compressor. The encoder calls
`compress_chunks(produce, level)` once on its own thread. `produce(emit)` runs the search and hands each
raw `chunk_size` piece of the record stream to `emit` as a `Bytes` nothing else holds. `emit` returns
`false` to stop early. `compress_chunks` returns `(raw_len, flate::deflate_compress(chunk, level))` per
chunk in order. With that, the patch is byte-identical to `encode_verified_delta_bytes`. A native
caller can deflate on a worker thread fed by a bounded `Channel[ImmBytes]` while `produce` runs (the
package's `thread_smoke` does this). The old digest, the literal fallback, the container and the full
replay stay inside the encoder. `produce` runs once; a second call emits nothing and fails the encode.
The chunk count and every `raw_len` must match what was emitted, also when the record stream is over
budget and the encoder falls back to one literal record (it then discards the caller's chunks). Otherwise
the replay checks the decompressed record stream against the SHA-256 of the chunks as `produce` handed
them out, before `emit` saw them. A compressor that skips `produce`, drops, reorders or alters a chunk
(even a byte the replay would ignore), or reports a wrong length, gets `Err`. The package itself still spawns no threads and takes no `World`.
The search's suffix array is freed before the replay, as in 0.3.4.

## 0.3.4

Publishers can use `encode_verified_delta_bytes` with the same arguments as `encode_delta_bytes`
to generate a patch and check it before publication. It returns the same patch bytes only after
replaying the entire stream and comparing the result byte for byte with `new_data`. The replay
checks the header against the SHA-256 computed from `old` during this call. No caller-supplied
digest is accepted. The encoder emits no archive ranges, so this check rejects them.

For a patch read from disk or received over the network, continue to use `apply_delta_bytes`.
It always hashes the old bytes after any requested inflation. Publisher self-checks do not
replace verification against the signed target size and digest on the receiving side.

## 0.3.3

Built against `crypto_accel` 0.1.9, whose RSA-2048 kernel no longer calls the 128-bit division
routine `__umodti3`, so the package links with Clang targeting MSVC (`lld-link`). No API or
output change.

## 0.3.2

Built against `crypto_accel` 0.1.8: SHA-256 on x86-64 CPUs without the SHA extensions uses AVX2 +
BMI2 or SSSE3 kernels (1.66× on 16 KiB updates on a Xeon VM without SHA extensions), and its C
sources build with Clang targeting MSVC. No API or output change; on that VM the delta bench
(50 `SFDELTA1` 256 KiB applies + SHA-256) runs 1.36× faster
([BENCHMARKS.md](../../BENCHMARKS.md#crypto_accel-018-sha-256-on-x86-64-without-sha-extensions)).

## Delta encoder (0.3.1)

Version 0.3.1 caches the byte bucket ends, indexes sparse offsets by 256-byte page, and compares
suffixes in little-endian words before ordering the first differing byte. Unchanged spans use bulk
copies. `artifact_sha256_hex(data)` computes the lowercase digest used for delta and artifact checks
via `crypto_accel` (native kernels on supported targets, portable Pion on Wasm32).

`encode_delta_bytes(old, new_data, files~, file_sizes~, chunk_size~, level~)` writes the same `SFDELTA1`
container and `(x, y, z)` record stream as before; every applier of 0.2.0 (and other `SFDELTA1` appliers)
applies its output unchanged. What changed is how matches are found:

1. **Whole files** (when `file_sizes` gives each old file's length): an old file found again, unchanged, in
   the new bytes, by a rolling hash of its first 256 bytes.
2. **Same blocks**: 256-byte old blocks found again between those, grown backward and forward.
3. **bsdiff** (Colin Percival) over the suffix array of the old bytes (`suffix_array`, SA-IS): approximate
   matches. A match is kept while it agrees on more than 8 bytes beyond what the current old offset already
   agrees on, extended both ways while at least half its bytes agree, and trimmed where two overlap. Its bytes go
   out as `new - old` differences, so code whose pointers and offsets moved by a constant leaves runs of zero
   and small repeated bytes, which deflate packs far better than the bytes themselves.

When the runs of 1 and 2 cover at least 1/8 of the old bytes, only the rest is suffix-sorted and a position
inside a run takes the run as its match. The passes and their tie-breaks are those of the reference C encoder
this follows, but for one: its binary search counts a suffix that is a prefix of the searched bytes as equal,
this one sorts it first (true suffix order), so a run reaching the end of old or new is one match instead of a
1-byte match per position (quadratic on long runs). On a 260 MB real desktop update and a 130 MB synthetic one
(2 alternating rounds each) the record streams are byte-identical to the reference's; at 1 MiB chunks the deltas
are 3.43 MiB (0.2.0 at the same chunks: 94.83 MiB, 27.65×; the reference with zlib: 3.37 MiB) and 1.26 MiB
(0.2.0: 39.25 MiB, 31.07×), see
[`BENCHMARKS.md`](../../BENCHMARKS.md#updater-v030-sa-is--bsdiff-delta-encoder).

Memory: the suffix array is 4 bytes per old byte sorted (since 0.3.5 with no type bits beside it; a
recursion level whose alphabet does not fit in the array's free space allocates its bucket array). The whole old bytes are sorted in place; when only the
part outside the runs is sorted, that part is first copied out (at most the old size, usually far less).
At most `MAX_SUFFIX_ARRAY` (536,000,000) bytes are sorted, which keeps the array under the runtime's 2 GiB
allocation limit; past it `encode_delta_bytes` returns `DeltaLimitExceeded`. Pass
`chunk_size=DELTA_CHUNK` (1 MiB) for the best compression: deflate then sees longer runs (the default stays
64 KiB).

The v0.2.0 encoder (exact matches of at least 32 bytes through a 16,384-slot 4-byte hash) is gone: on relocated
code, where a 4-byte field changes every 16–64 bytes, it found almost nothing to copy (`bsdiff_test.pion` keeps it,
renamed, as the size baseline: 0.3.0 is at least 5× smaller there).

## JSON (`src/strict_json.pion`)

Since 0.2.0 `updater` uses the standard library `json` package, so an application that
depends on `updater` and on `json = { std = true }` (needed for `#derive(Json)`) has one
`json` package and one `json::JsonValue` type in its graph: `sign_canonical_payload` takes and
`verify_envelope` returns a `json::JsonValue`.

- `parse_strict_json` / `parse_strict_json_bytes`: RFC 8259 through `json::Reader`; a key
  repeated in one object is rejected while the object is read; at most 1 MiB of input,
  32 levels of nesting, 16,384 values and 262,144 decoded bytes per string or key.
  Integers that fit `Int64` are `JInt`, every other number (and `-0`) is `JFloat`.
- `stringify_canonical_json`: RFC 8785 (JCS): keys sorted by UTF-16 code units, numbers in
  ECMAScript form (integers beyond ±(2^53 − 1) as their nearest binary64), minimal escapes with
  lowercase `\u00xx`; NaN / Infinity, invalid UTF-8 and repeated keys are errors.
- `stringify_strict_json`: compact text in field order with the same number and string rules,
  used for the WAL, `health.json` and `lkg.json` (invalid UTF-8 is an error, never replaced).
- `json_obj`, `json_get`, `json_get_str`, `json_as_i64`, `json_as_str`, `json_as_bool`,
  `json_as_array`: building and reading values.

Every output is byte-identical to 0.1.4 (`strict_json_test.pion` locks the RFC 8785 Appendix B
numbers, UTF-16 key order, escapes, a signed release envelope and WAL v1 → v2 texts produced by
0.1.4; 200,000 random doubles were compared off-tree). Two inputs are read differently:
a number outside the binary64 range (`1e400`) is now a parse error (0.1.4 kept it as a
`BigNum` that no field accepted), and the parse error texts other than the limit and
duplicate-key ones changed. 0.2.0 breaks the 0.1.x API: `sign_canonical_payload` takes and `verify_envelope` returns
`json::JsonValue` instead of the `json` package's `Json`. Migrating from 0.1.4: build payloads with `json_obj([...])` and
`json::JStr` / `json::JInt` instead of `json::Json::obj` / `str` / `int`, and replace
`json::stringify(v)` by `stringify_strict_json(v)`.

Against 0.1.4 on one machine: manifest verification 0.99×, delta apply 1.01×, a JSON-only
feed + WAL round trip 0.96× (see [`BENCHMARKS.md`](../../BENCHMARKS.md#updater-v020-stdjson-migration)).

## Legacy Feed & WAL Compatibility Notes

- **Legacy `expires` / `expires_at`, `require_expiry`, and `now_unix`**: starting in `0.3.9`, `expires` / `expires_at` timestamps in manifests are silently accepted and ignored so older clients are never bricked after a long gap between releases. The public `require_expiry` and `now_unix` parameters on `VerifyPolicy::new` and `UpdateMachine::verify_policy` are retained for compatibility only and ignored; `ManifestExpired` is never emitted.
- **Opt-in binary deltas**: starting in `0.3.9`, `allow_delta` defaults to `false` (opt-in per council decision) on `VerifyPolicy::new` and `UpdateMachine::verify_policy`. Callers must explicitly pass `allow_delta=true` (and the manifest must carry signed `raw` metadata) to select an `SFDELTA1` delta instead of the full package.
- **Fail-closed `KeyRing`**: `KeyRing::from_raw_keys`, `KeyRing::from_base64_keys`, and `KeyRing::from_csv` reject empty key lists with `Err(UpdaterError::InvalidKey)`, and `verify_envelope` rejects an empty `KeyRing` with `Err(UpdaterError::UntrustedKey)`.
- **Legacy WAL `schemaVersion: 1` migration**: `machine_from_json_string` expects `schemaVersion: 2` (with explicit `kind` and `currentVersion`). To recover or migrate persisted `schemaVersion: 1` WAL files written without `kind`/`currentVersion`, use `machine_from_json_with_defaults(json, default_kind, default_current_version)`.
- **Cross-compressor `SFDELTA1` `deflate` ranges**: non-empty `deflate` recompression ranges in `SFDELTA1` require a bit-identical DEFLATE compressor between publisher and applier. If a publisher used a different DEFLATE implementation (e.g., zlib vs `flate`) producing different compressed bytes, `apply_delta_bytes` safely rejects the mismatch with `Err(UpdaterError::HashMismatch)` and the host should recover cleanly via `UpdateEvent::DeltaFallbackToFull` (downloading the signed full artifact without quarantining the release).
