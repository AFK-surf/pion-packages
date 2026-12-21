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
  882 crash points. Wiring the storage driver to `next_tx_journal` is
  scheduled after Track 3C lands.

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
and affinity tests exercise the driver separately. Integrating Tier 2's
balancing, WAL, index selection and fast decoders remains a driver change.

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
