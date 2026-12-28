# SQLite verified core M0

This standalone Pion package holds pure SQLite primitives. The Lean proofs about
them are in [`proofs/sqlite`](../../proofs/sqlite/README.md).

- `codec.pion` handles SQLite varints, the database header, local payload and
  overflow counts, and zero-copy column offsets over a complete assembled
  record. A pre-schema database can report schema format zero and an
  undetermined text encoding (`None`).
- `value_ord.pion` orders storage classes and compares mixed integers and IEEE
  binary64 values using their bit patterns. Binary collation orders bytes in
  the database encoding. NOCASE folds ASCII and RTRIM drops trailing U+0020.
  The UTF-16 paths follow default SQLite conversion. A surrogate with a
  following code unit consumes both, a final lone surrogate is preserved,
  and an incomplete code unit is discarded.
- `page.pion` inserts already encoded cells given their existing lengths,
  validates slotted page occupancy, and skips the pending-byte page. Given
  a valid input page and cell, `insert_cell` preserves SQLite page format
  and semantics (`PRAGMA integrity_check` returns `ok`). M0 and later phases
  allow a different physical allocation order from SQLite C's `allocateSpace`.
  The sibling prototype uses packed fixed-size cells and a divider buffer. Its
  caller provides independently owned buffers and cells in ascending key order.
- `journal_sm.pion` models multi-page rollback transactions in DELETE,
  TRUNCATE and PERSIST modes. The driver completes the journal sync before
  writing dirty pages, syncs the main file before finalization, and syncs the
  directory or journal before reporting commit. Recovery uses a shared
  hot-journal decision with the decoded before-image for each page. The
  original single-page DELETE interface is also available.

From the repository root:

```sh
pionc check --json --include-tests packages/sqlite_verify_core
pionc test --json packages/sqlite_verify_core
pionc fmt --check packages/sqlite_verify_core
pionc test --target wasm32 --json packages/sqlite_verify_core
pionc run --target wasm32 packages/sqlite_verify_core/bench
pionc bench --profile=alloc,rc --iters 1000 --samples 5 --json packages/sqlite_verify_core/bench
```

The benchmark allocates four 4 KiB buffers and one 64-byte scratch buffer in
setup. The measured loop reuses those buffers and moves cells from the right
sibling into the other two. Verify the proof slice using `proofs/sqlite/run.sh`.

[SQLite database file format](https://www.sqlite.org/fileformat2.html) ·
[SQLite storage classes and collations](https://www.sqlite.org/datatype3.html)
