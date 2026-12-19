# `dstate_sync`

Pure-Pion, zero-`World`, Wasm32-compatible decentralized Causal `DotStore` Delta-State CRDT synchronization core (`v0.2.1`, MIT).

## Modules

- **`clock.pion`**: Signed record-domain logical clock (`WriteOrigin`, `Dot`, `RecordClock`, `HlcClock`) with strict total order (`compare_clock`, `#verify` primitives), consecutive per-actor causal dots, isolated per-record advancement bounded to `+24h` / `< Int64::MAX` (falling back to local time on extreme/poisoned remote clocks without poisoning local physical time), and `HlcClock::recover` persisted high-water recovery preventing `dev_seq` reuse across same-ms restarts and backward wall-clock jumps.
- **`crdt.pion`**: Standard Causal `DotStore` Delta-State CRDT (`SyncStore = (entries, ctx : DotContext)`) with mathematically associative/commutative/idempotent `(S1, C1) ⊔ (S2, C2)` join, distinct-dot invariants, zero-tombstone deletion, atomic `apply_ordered_batch`, and defensive `Bytes` copying.
- **`frontier.pion`**: Per-device single-writer cursor/progress slots (`ProgressSlot`, `ProgressTracker`, `FrontierState`) computing the maximal causal frontier via transitive `seen_map` closure, indirect self-seq validation, and commutative same-`(actor, seq)` merges without wall-clock comparisons.
- **`roster.pion`**: Decentralized remove-wins membership roster (`Roster`, `RosterEntry`, `MemberRole`, `MemberStatus`) with deterministic `(epoch, issuer, sorted_members)` tie-breaking, deep-copied member accessors, `Int64::MAX` overflow guards, persistent single-use invite redemption (`InviteLedger::restore` / `export_redeemed`), and directed per-epoch envelopes (`EpochEnvelope`).
- **`reconcile.pion`**: Exact interval-based `DotContext` (`floor` + sorted disjoint closed intervals with `O(n + m log m)` `subtract_dots` — linear two-pointer diff and linear normalized writeback after sorting excluded dots — and linear two-pointer `is_subset_of`), exact Causal Delta extraction (`extract_delta_ctx` = `C_src \ ((L_src \ L_carried) ∩ C_dst)`, retaining carried parent `birth_dot`s for outgoing new cells), and atomic two-phase BLAKE3-verified `CatalogManifest` reconciliation (`plan_drawer_reconcile` → `extract_entities` → local-conflict & staging-verified `commit_manifest_sync`) with opaque deep-copying `VerifiedManifest` and full-header/`remote_vv`/`remote_ctx` hashing.
- **`blob_manifest.pion`**: Pure Sans-IO content-addressed chunk manifest (`BlobManifest`) with overflow-safe chunking, BLAKE3 chunk verification, missing-chunk diffing, deduplication, and completion checks.

## Applying updates

`apply_batch_checked` returns an error for invalid batches and reports entry changes
and context growth independently. An update can advance the context without changing
entries, for example when it records a deletion before the deleted entry arrives.
Use `ApplyOutcome.entries_changed` as a zero/nonzero indicator. The legacy
merge count omits cells removed with their entity's last birth.

`remove_local_field` consumes a fresh dot and removes all observed versions of the
field. The removed versions' dots remain in the context, so a standard causal join
removes their copies on other replicas. Concurrent writes absent from that context
survive. Persist the updated context whenever `ctx_advanced` is true, including
when the field is absent. A reused dot leaves both the
entries and the context unchanged. The legacy `Deleted` value remains available.

`remove_local_entity` is the entity-level counterpart: it consumes a fresh dot and
removes all observed births and live cells of the entity without writing tombstones
(including entities with `Int64::MAX` birth clocks or multiple concurrent births).
All removed births' and cells' dots stay in the causal context so remote replicas
drop them on join while concurrent unseen births survive. Persist whenever
`ctx_advanced` is true.

### Sequence ranges

`extract_range_delta` takes an inclusive range for one actor. If `I` is the set
of dots in that range, the transmitted causal context is `C = C_src ∩ I`.
The batch carries every live entry in `I` plus the live parents needed by its
cells. The receiver tests its own entries against `C`.

- For `d ∉ I`, `d ∉ C`, so omission cannot delete a birth before or after the
  range. A cell still depends on its parent surviving the join.
- For `d ∈ C`, omission suppresses the corresponding old entry and future
  replays, even if the payload has no live entries.
- For an explicitly carried parent, the receiver uses its own context to
  distinguish an unseen birth from a known-dead birth. The positive parent
  record may extend the resulting context outside `I`.

An overwrite or field deletion can supersede versions whose dots lie outside the
requested range. Those versions can survive a range join even when both replicas
have equal causal contexts. Follow up with `extract_delta_ctx` or synchronize the
ranges containing the superseded dots. Reconciliation digests must cover the
full live set, including concurrent versions that are hidden in the projection.

### Blob references

A `BlobRef` holds the payload digest, byte length, chunk size, and manifest root.
`BlobManifest::blob_ref` derives the root from the content digest, sizes, and
ordered chunk digests. Empty payloads have an empty chunk list. The reference
has a fixed-width encoding via `BlobRef::canonical_bytes` and `BlobRef::decode`.

`live_blob_digests` returns the sorted, deduplicated digests of all surviving
blob cells, including hidden versions. Callers with exhaustive `CellValue`
matches need to handle the new `BlobRef` variant.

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
