# `updater`

Pure-Pion, zero-`World`, Wasm32-compatible application self-update core.

## Features

- **Signed Release Manifest & Feed Verification (`src/manifest.pion`)**:
  - Wire-compatible with desktop/app single-file feeds (`latest.json` with `signed`, `raw`, `deltas[]`, `min_os`, `expires`, `revoked_builds`/`revoked_versions`) and multi-platform service feeds (`builds[platform]`).
  - Strict Ed25519 verification (`crypto::ed25519_verify_strict`) with explicit `KeyRing` (zero hardcoded keys), mandatory `expected_kind` domain separation, pre-allocation Base64 caps, RFC 8785 canonical JSON signing, and `DuplicateKeyPolicy::Reject` JSON parsing.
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
- `json`
- `semver`

## Legacy Feed & WAL Compatibility Notes

- **Manifests without `expires`**: `VerifyPolicy::new` defaults to `require_expiry = true` to enforce anti-freeze protection. When verifying legacy signed feeds that omit `expires`, either add `expires` on the signing pipeline or explicitly pass `require_expiry=false` to `VerifyPolicy::new(...)` / `UpdateMachine::verify_policy(...)`.
- **Legacy WAL `schemaVersion: 1` migration**: `machine_from_json_string` expects `schemaVersion: 2` (with explicit `kind` and `currentVersion`). To recover or migrate persisted `schemaVersion: 1` WAL files written without `kind`/`currentVersion`, use `machine_from_json_with_defaults(json, default_kind, default_current_version)`.
- **Cross-compressor `SFDELTA1` `deflate` ranges**: non-empty `deflate` recompression ranges in `SFDELTA1` require a bit-identical DEFLATE compressor between publisher and applier. If a publisher used a different DEFLATE implementation (e.g., zlib vs `flate`) producing different compressed bytes, `apply_delta_bytes` safely rejects the mismatch with `Err(UpdaterError::HashMismatch)` and the host should recover cleanly via `UpdateEvent::DeltaFallbackToFull` (downloading the signed full artifact without quarantining the release).
