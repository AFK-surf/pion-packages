# `updater`

Pure-Pion, zero-`World`, Wasm32-compatible application self-update core.

## Features

- **Signed Release Manifest & Feed Verification (`src/manifest.pion`)**:
  - Wire-compatible with desktop/app single-file feeds (`latest.json` with `signed`, `raw`, `deltas[]`, `min_os`, `expires`, `revoked_builds`/`revoked_versions`) and multi-platform service feeds (`builds[platform]`).
  - Strict Ed25519 verification (`crypto::ed25519_verify_strict`) with explicit `KeyRing` (zero hardcoded keys), mandatory `expected_kind` domain separation, pre-allocation Base64 caps, RFC 8785 canonical JSON signing, and strict JSON parsing that rejects duplicate keys (see *JSON* below).
  - `semver::cmp_precedence` rollback protection, monotonic build baseline guard, default-on `require_expiry`, `published_at` anti-freeze watermark, non-skippable `min_os` check, and strict delta-to-signed-`raw` binding.
- **Bit-Exact `SFDELTA1` Binary Delta Codec (`src/delta.pion`)**:
  - Multi-file `SFDELTA1` container parser, encoder (with automatic literal fallback on pathological inputs so output streams never exceed the applier's DoS budget), and bounded chunked `flate` bspatch applier.
  - Pre-allocation `max_output_size` & `expected_made_size` checks, zero-progress control-triple rejection, strict buffer bounds, and SHA-256 verification on both old and reconstructed payloads.
- **Crash-Safe WAL + Sans-IO Update State Machine (`src/state.pion`)**:
  - Full lifecycle (`Idle -> Checking -> Available -> Downloading -> Verifying -> Staged -> Swapping -> Trial -> Committed`, plus `RollingBack` and `Failed`).
  - Preserves `HealthReceipt` / `confirm_health` (nonce + build + PID verification), `next_trial_attempt`, `begin_rollback` / `finish_rollback` / `abort_swap_rollback`, `decide_recovery`, `LkgRecord`, and in-flight-safe `gc_deletable_builds`.
  - Enforces strict separation between downloaded delta hash and reconstructed target hash, graceful `DeltaFallbackToFull` without quarantining the release, `RestoreFromBackup` effect on swap/trial failure, and strict JSON persistence.

## Dependencies

- `base64`
- `crypto`
- `flate`
- `json = { std = true }` (the standard library's `std/json`)
- `semver`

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

- **Manifests without `expires`**: `VerifyPolicy::new` defaults to `require_expiry = true` to enforce anti-freeze protection. When verifying legacy signed feeds that omit `expires`, either add `expires` on the signing pipeline or explicitly pass `require_expiry=false` to `VerifyPolicy::new(...)` / `UpdateMachine::verify_policy(...)`.
- **Legacy WAL `schemaVersion: 1` migration**: `machine_from_json_string` expects `schemaVersion: 2` (with explicit `kind` and `currentVersion`). To recover or migrate persisted `schemaVersion: 1` WAL files written without `kind`/`currentVersion`, use `machine_from_json_with_defaults(json, default_kind, default_current_version)`.
- **Cross-compressor `SFDELTA1` `deflate` ranges**: non-empty `deflate` recompression ranges in `SFDELTA1` require a bit-identical DEFLATE compressor between publisher and applier. If a publisher used a different DEFLATE implementation (e.g., zlib vs `flate`) producing different compressed bytes, `apply_delta_bytes` safely rejects the mismatch with `Err(UpdaterError::HashMismatch)` and the host should recover cleanly via `UpdateEvent::DeltaFallbackToFull` (downloading the signed full artifact without quarantining the release).
