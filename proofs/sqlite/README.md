# SQLite proofs

Use the compiler revision pinned by the package repository and the matching
Pion Lean runtime. Use the Aeneas revision and Lean toolchain pinned by the
repository's proofs workflow. The runner builds extracted code and checks the
axioms of the hand-written theorems.

```sh
export PIONC=/path/to/pionc
export PION_SOURCE=/path/to/pinned/pion-checkout
export AENEAS_SOURCE=/path/to/pinned/aeneas-checkout
proofs/sqlite/run.sh "$(mktemp -d)"
```

Set `LEAN_PACKAGES` to the pinned dependency checkout directory if it is
already populated. Set `LEAN_USE_PINNED_ARCHIVE=true` to use Lake's
modification-time check with the pinned precompiled Aeneas archive. Run again
using the same scratch directory to measure an incremental build.

The decoder theorem covers every buffer representable by Pion's signed
32-bit length and every pair of input offsets. The record theorem applies to
the extracted complete-record parser.

The fixed-array slot take probe produced `E_TYPE_MISMATCH` on the pinned
compiler. Reading the slot into a local before clearing it produced
`E_VERIFY_MUT_ESCAPE`. Pattern matching the byte buffer and clearing its source
slot produced `E_VERIFY_ALIASING` and `E_VERIFY_BORROW_ESCAPE`. The sibling
prototype receives independently mutable buffers after the cache layer takes
ownership of each frame.

## Tier 1 coverage

- `VarintProofs.lean` proves that `read_varint` consumes the encoded buffer and
  returns the original value for every `UInt64`, with consumed width equal to
  the encoded length. The proof follows the
  extracted loops, treating the ninth byte as eight data bits. The original
  varint and complete-record termination and span bounds are in `CodecProofs.lean`.
- `PageProofs.lean` proves that `parse_header` returns a SQLite result for every
  representable input buffer. Successful results certify page size, usable
  bytes, schema format, and the reserved bytes at offsets 72 through 91.
  Overflow page counts agree with the rounding-up formula over the full
  unsigned payload range and are zero when the entire payload fits locally.
  The insert proofs check that every returned error preserves the page and
  that successful insertion stores the incremented count, content top, and
  inserted cell pointer with the correct bounds. For a valid input page,
  `insert_cell_preserves_output` proves that output slots follow the old
  order with the new cell inserted, its bytes match the input cell, and
  the length list changes at the same index. It checks the output freeblock
  links, ordering, separation from every cell, and the fragment byte count
  for gap allocation, freeblock shrinking, and freeblock unlinking.
  The existing frame theorem covers the original cell bytes.
- `ValueOrdProofs.lean` proves reflexivity, sign reversal, strict transitivity,
  and transitivity of equivalence for `compare_values` with Binary collation.
  The comparison uses exact numeric values and lexicographic bytes, including
  arbitrary representable text or blob bytes. NaN shares the null storage class
  and signed zeros compare equal. The proofs include the integer successor of
  binary64 `2^53`.
- `JournalProofs.lean` proves crash atomicity for the extracted
  `next_tx_journal` and `recover_rollback_journal` under an abstract disk
  contract. Every reachable operation prefix gives `TxCrash`, including a
  crash during pending I/O. Recovery from that observation yields exactly
  the pre-transaction or the post-transaction snapshot. The contract covers
  partially persisted main writes, and allows an unsynced finalization to
  survive or be lost. A hot journal after finalization starts must remain
  completely replayable.
- The raw disk format, hot-journal decoding, and `sqlite_storage` driver
  behavior are covered by differential testing against SQLite, including
  882 crash points. `sqlite_storage/src/write_pager.pion` now drives rollback
  journal transitions through `sqlite_verify_core::next_tx_journal`.

## Tier 2 coverage

The runner extracts the verified Pion functions and automatically audits
every public theorem in the four proof modules.

- **T5 — B-tree sibling balancing.** The fixed-slot, strictly increasing
  `Int64` key model treats a divider as one key held by the parent. Splitting
  and redistribution preserve the exact concatenation of left keys, divider,
  and right keys. This entails preservation of membership, multiplicity, and
  total count. Both siblings retain strict order and satisfy the supplied
  occupancy bounds. Merging demotes the divider and preserves order and the
  merged capacity bound.
- **T6 — exclusive WAL.** The model covers a single WAL generation on a
  fixed logical page set. Each complete frame carries a page number, a page
  version identifier, and a commit flag. Reachable histories start at an
  empty log and grow through the extracted append. Recovery takes the
  decoder's surviving complete-frame prefix and resolves every page at its
  last commit. A reader pins its end mark, and the checkpoint can issue a
  write only through both the durable commit and oldest reader marks. The
  WAL stays available during backfill, including during an in-flight main
  file write. A crash that retains the durable WAL boundary recovers the same
  committed page contents from each reachable backfill observation.
  Incremental checkpoints stop at a commit boundary no later than every
  reader mark and the concurrent writer's mark, or at zero when a reader has
  no mark. They copy a page only when its newest frame in the whole log lies in
  `[prev_backfilled, safe)`. Readers at or above the limit see unchanged pages
  after any subset of those writes. Resuming a backfill after further commits
  and then truncating the log leaves a main file equal to the full WAL view.
  Page-count changes and cached page retention are outside the model.
  [SQLite WAL format](https://www.sqlite.org/walformat.html)
- **T7 — leading index term.** The predicate models SQLite's equality,
  inequalities, and `IS NULL` for a leading column. The RHS input represents
  expression affinity, so literals and parameters have no declared affinity.
  The theorem connects a table predicate after SQL coercion to an ascending
  seek-and-stop scan using the extracted `compare_values`. Its premises are
  that stored keys reflect their column affinity, the index contains all
  eligible rows, upper-bound tests are monotone in scan order, and a matched
  partial-index predicate is implied by the query. See
  [SQLite comparison affinity](https://www.sqlite.org/datatype3.html#type_conversions_prior_to_comparison)
  and [partial index eligibility](https://www.sqlite.org/partialindex.html#queries_using_partial_indexes).
- **T8 — decoding fast paths.** The one- and two-byte varint paths return the
  same result and first unread offset as `read_varint`, including malformed
  buffers, truncated varints, and arbitrary signed offsets. The small serial
  path returns the same payload width or error as the existing
  `serial_length` for every unsigned 64-bit serial code. See the
  [SQLite record and varint format](https://www.sqlite.org/fileformat2.html).

### Driver coverage

These theorems apply to the extracted core and the stated abstract contracts.
The storage driver's SQLite differential fixtures cover page and record
encoding, WAL checksums, torn or uncommitted WAL tails, and logical database
shrink. Crash tests exercise rollback-journal recovery. WAL checkpoint I/O,
locking and restart are outside this proof slice. The SQL driver's execution
and affinity tests exercise the driver separately. `index_usable` is wired into
the SQL planner (`packages/sqlite_sql/src/planner.pion`); integrating Tier 2's
balancing, WAL state machine, and fast decoders remains a driver change.

## Public API call-site inventory (`packages/sqlite_verify_core`)

`packages/sqlite_verify_core/src/` defines **26** `pub fn` items (excluding
`*_test.pion`). Below is their exact production wiring status across
`packages/sqlite*`.

### Directly called on production paths (10 `pub fn`)

| Function | Source | Production call sites (`packages/sqlite*`) |
| --- | --- | --- |
| `encode_varint` | `codec.pion:20` | `packages/sqlite_storage/src/record.pion:465,472,475`; `packages/sqlite_storage/src/write_btree.pion:16,18` |
| `read_varint` | `codec.pion:45` | `packages/sqlite_storage/src/btree.pion:63,66`; `packages/sqlite_storage/src/ptrmap.pion:71,73,120,122,185,187`; `packages/sqlite_storage/src/record.pion:21`; `packages/sqlite_storage/src/write_btree.pion:53,55`; `packages/sqlite_storage/src/write_node.pion:67,70,72,165,166` |
| `parse_header` | `codec.pion:77` | `packages/sqlite_storage/src/journal.pion:142`; `packages/sqlite_storage/src/pager.pion:63,111`; `packages/sqlite_storage/src/write_pager.pion:98` |
| `local_payload` | `codec.pion:113` | `packages/sqlite_storage/src/ptrmap.pion:78,127,192`; `packages/sqlite_storage/src/record.pion:383`; `packages/sqlite_storage/src/write_btree.pion:21,60`; `packages/sqlite_storage/src/write_node.pion:75` |
| `overflow_pages` | `codec.pion:127` | `packages/sqlite_storage/src/record.pion:384`; `packages/sqlite_storage/src/write_btree.pion:61` |
| `page_alloc` | `page.pion:11` | `packages/sqlite_storage/src/freelist.pion:55,59`; `packages/sqlite_storage/src/pager.pion:29` |
| `compare_int_double` | `value_ord.pion:30` | `packages/sqlite_storage/src/record.pion:259,274` |
| `compare_values` | `value_ord.pion:185` | `packages/sqlite_storage/src/record.pion:227`; `packages/sqlite_storage/src/btree.pion:371`; `packages/sqlite_sql/src/affinity.pion:1427` (wrapped by `sqlite_sql::compare_values` for SQL/extension callers) |
| `next_tx_journal` | `journal_sm.pion:57` | `packages/sqlite_storage/src/write_pager.pion:363,378,382,427` |
| `index_usable` | `index_usable.pion:36` | `packages/sqlite_sql/src/planner.pion:436,500,542,543` |

### Standalone specification models and helpers (16 `pub fn`, not called on production hot paths)

| Function | Source | Status |
| --- | --- | --- |
| `SqliteError::to_string` | `codec.pion:4` | Error formatting method for public error-string checks; `sqlite_storage` maps errors directly to `StorageError::Corrupt` |
| `record_spans` | `codec.pion:158` | Called only in test (`packages/sqlite_storage/src/index_compare_test.pion:4`), not on production hot paths |
| `read_varint_fast` | `fast_path.pion:3` | Standalone specification model (`packages/sqlite_storage/src/record.pion:17` defines a separate package-private `read_varint_fast` falling back to `sqlite_verify_core::read_varint`) |
| `decode_small_serial_fast` | `fast_path.pion:22` | Standalone specification model |
| `next_journal` | `journal_sm.pion:7` | Standalone specification model (production uses `next_tx_journal`) |
| `recover_rollback_journal` | `journal_sm.pion:80` | Standalone specification model |
| `insert_cell` | `page.pion:185` | Standalone specification model |
| `balance_siblings` | `page.pion:223` | Standalone specification model |
| `split_sorted_keys` | `btree_balance.pion:9` | Standalone specification model |
| `merge_sorted_keys` | `btree_balance.pion:29` | Standalone specification model |
| `redistribute_sorted_keys` | `btree_balance.pion:40` | Standalone specification model |
| `wal_append_frame` | `wal_sm.pion:20` | Standalone specification model |
| `wal_resolve_page` | `wal_sm.pion:32` | Standalone specification model |
| `wal_safe_backfill_frame` | `wal_sm.pion:53` | Standalone specification model |
| `wal_backfill_page` | `wal_sm.pion:68` | Standalone specification model |
| `next_wal_checkpoint` | `wal_sm.pion:83` | Standalone specification model |

## Theorem inventory

Counts verified against the Lean 4 elaborated environment via `proofs/sqlite/run.sh`
(0 `sorryAx`; every audited declaration depends only on
`{propext, Classical.choice, Quot.sound}`):

| Module | Explicit `theorem`/`lemma` | Public (non-`private`) | `private` |
| --- | ---: | ---: | ---: |
| `BtreeBalanceProofs.lean` | 7 | 3 | 4 |
| `CodecProofs.lean` | 9 | 4 | 5 |
| `FastPathProofs.lean` | 7 | 2 | 5 |
| `IndexUsableProofs.lean` | 10 | 1 | 9 |
| `JournalProofs.lean` | 8 | 6 | 2 |
| `PageProofs.lean` | 77 | 12 | 65 |
| `ProofSupport.lean` | 13 | 13 | 0 |
| `ValueOrdProofs.lean` | 45 | 7 | 38 |
| `VarintProofs.lean` | 29 | 1 | 28 |
| `WalProofs.lean` | 29 | 13 | 16 |
| **Total** | **234** | **62** | **172** |

- Explicit public (non-`private`) `theorem`/`lemma` count: **62** (**49** across the 9 proof modules + **13** shared lemmas in `ProofSupport.lean`).
- Total declarations audited by `AxiomAudit.lean`: **94** (**62** explicit public `theorem`/`lemma` declarations + **32** Lean-generated `Prop`-field projections on `SlottedInput` and `SlottedInsertPost`).

## M0 slot move probes

The minimal slot-move cases use the same `[verify] enabled = true` manifest as
the core. Each function below can be checked independently.

```pion
pub fn missing_slot_move(mut slots : FixedArray[Option[Bytes]]) -> Option[Bytes] {
  slots.take_slot(0)
}

pub fn escaping_slot_move(mut slots : FixedArray[Option[Bytes]]) -> Option[Bytes] {
  let slot = slots[0]
  slots[0] = None
  slot
}

pub fn aliased_slot_move(mut slots : FixedArray[Option[Bytes]]) -> Option[Bytes] {
  if slots[0] is Some(page) {
    slots[0] = None
    Some(page)
  } else {
    None
  }
}
```
