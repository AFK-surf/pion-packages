# `dstate_sync`

Pure-Pion, zero-`World`, Wasm32-compatible decentralized Causal `DotStore` Delta-State CRDT synchronization core (`v0.1.0`, MIT).

## Modules

- **`clock.pion`**: Signed record-domain logical clock (`WriteOrigin`, `Dot`, `RecordClock`, `HlcClock`) with strict total order (`compare_clock`, `#verify` primitives), consecutive per-actor causal dots, isolated per-record advancement preventing skewed peers from poisoning local physical time, and `HlcClock::recover` persisted high-water recovery preventing `dev_seq` reuse across same-ms restarts and backward wall-clock jumps.
- **`crdt.pion`**: Standard Causal `DotStore` Delta-State CRDT (`SyncStore = (entries, ctx : DotContext)`) with mathematically associative/commutative/idempotent `(S1, C1) ⊔ (S2, C2)` join, distinct-dot invariants, zero-tombstone deletion, atomic `apply_ordered_batch`, and defensive `Bytes` copying.
- **`frontier.pion`**: Per-device single-writer cursor/progress slots (`ProgressSlot`, `ProgressTracker`, `FrontierState`) computing the maximal causal frontier via transitive `seen_map` closure, indirect self-seq validation, and commutative same-`(actor, seq)` merges without wall-clock comparisons.
- **`roster.pion`**: Decentralized remove-wins membership roster (`Roster`, `RosterEntry`, `MemberRole`, `MemberStatus`) with deterministic `(epoch, issuer, sorted_members)` tie-breaking, deep-copied member accessors, `Int64::MAX` overflow guards, persistent single-use invite redemption (`InviteLedger::restore` / `export_redeemed`), and directed per-epoch envelopes (`EpochEnvelope`).
- **`reconcile.pion`**: Exact interval-based `DotContext` (`floor` + sorted disjoint closed intervals with `O(n + m log m)` `subtract_dots` — linear two-pointer diff and linear normalized writeback after sorting excluded dots — and linear two-pointer `is_subset_of`), exact Causal Delta extraction (`extract_delta_ctx` = `C_src \ ((L_src \ L_carried) ∩ C_dst)`, retaining carried parent `birth_dot`s for outgoing new cells), and atomic two-phase BLAKE3-verified `CatalogManifest` reconciliation (`plan_drawer_reconcile` → `extract_entities` → local-conflict & staging-verified `commit_manifest_sync`) with opaque deep-copying `VerifiedManifest` and full-header/`remote_vv`/`remote_ctx` hashing.
- **`blob_manifest.pion`**: Pure Sans-IO content-addressed chunk manifest (`BlobManifest`) with overflow-safe chunking, BLAKE3 chunk verification, missing-chunk diffing, deduplication, and completion checks.

## Verification

```sh
sh scripts/verify.sh packages/dstate_sync
pionc build --target wasm32 -o /tmp/dstate_sync.wasm packages/dstate_sync/wasm_smoke
sh packages/dstate_sync/bench/run_bench.sh
```

## Benchmarks

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.44)` `--release` vs a same-algorithm JS reference baseline (`bench/ref.mjs`, Node.js) via `sh packages/dstate_sync/bench/run_bench.sh` (`--warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 `968aee8ea6feb147...` verified identical across all rounds).

| Implementation | Workload | Median | Min | P95 | ns/op | Peak RSS | Speedup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `node_ref` | 5k Causal DotStore merge + live projection | 272.710 ms | 254.103 ms | 290.828 ms | 27270.99 | 87.26 MiB | 1.00x |
| `pion_native` | 5k Causal DotStore merge + live projection | **198.523 ms** | **194.633 ms** | **201.972 ms** | **19852.27** | **17.52 MiB** | **1.37x** |
