# SQLite storage

`sqlite_storage` provides positioned page reads, table and index cursors,
`sqlite_schema` access and rollback-journal transactions for SQLite 3 files.
WAL mode supports one writer and multiple active snapshots.
It leaves SQL parsing, affinity conversion and schema/index consistency to
the caller.

## Read a snapshot

- `Pager::open` takes a `dyn Storage`. Use `MemoryStorage::new` for main
  and WAL bytes or `FileStorage::open` for native files. Use zero WAL
  bytes for a main-file-only image.
- Keep the input files unchanged while a pager or cursor is in use. A
  static WAL snapshot is read through the last committed frame.
  `FileStorage::open` automatically replays a valid hot rollback journal
  before exposing the main file. It requires write access for recovery. An unpublished journal header
  leaves the main image unchanged and can be ignored.
- `TableCursor::seek_rowid` and `IndexCursor::seek_key` return a lower
  bound. An index seek accepts a key prefix, with one sort direction and
  collation per supplied term. Cursors read keys in both leaf and interior
  index pages.
- A text value carries its original encoded bytes. Pass the database
  encoding when constructing a new text value. The record slot for an
  INTEGER PRIMARY KEY column holds NULL and the rowid carries the value.

## Write a transaction

1. Create a `MemoryStorage` or call `FileStorage::open_writable`.
   Open a `WritePager` with the storage as `dyn WritableStorage` and a page
   size for a zero-length database. Existing databases keep their page size.
2. Call `begin`. Use `allocate_table_btree` or `allocate_index_btree` for
   new roots, then write the corresponding `sqlite_schema` records into
   root page 1. Edits to that root increment the schema cookie.
3. Use `insert_row` and `delete_row` for table data. Set `replace` for an
   upsert. Duplicate inserts return an error and deleting an absent key
   returns false. Use `insert_entry` and `delete_entry` for the corresponding
   index updates. Pass each complete index key with its rowid or primary
   key suffix and the on-disk collation and direction for every field.
4. `commit` syncs the rollback journal before writing the main file.
   The journal includes every existing page in each touched 4 KiB sector.
   It syncs the main file before finalizing the journal in DELETE, TRUNCATE
   or PERSIST mode. `rollback` discards staged edits and replays a published
   journal if a main-file write failed. After a journal finalization
   error, reopen to determine the committed state.

Use one writer per storage instance and close the file before handing it to
another engine. Native file locking uses SQLite's standard 5-state byte-range
locking protocol (`0x40000000`, `0x40000001`, `0x40000002..+510`) via OS record
locks (`fs::try_lock_range` / `fs::try_lock_range_shared` / `fs::unlock_range`)
with an in-process per-inode lock table and POSIX deferred close, coordinating
cross-process access between Pion and C SQLite (including recovery). In WAL
mode, writable and `O_RDWR`-capable `OPEN_READONLY` access holds an OS
`EXCLUSIVE` byte-range lock on the main database file and transiently probes
`<db>-shm` byte `128` (`UNIX_SHM_DMS`), clearing any stale `-shm` on writable
entry so concurrent C SQLite processes immediately receive `SQLITE_BUSY` and
cleanly recover from `-wal`. When `OPEN_READONLY` cannot open the main file
`O_RDWR` (`EACCES`/`EROFS`), it falls back to OS `SHARED` on the main file plus
a persistent `F_RDLCK` on `<db>-shm` bytes `123` and `127` (`WAL_READ_LOCK(0)`
and `WAL_READ_LOCK(4)`), blocking external checkpoint and WAL reset/truncation
and refusing entry (`SQLITE_BUSY`) if `-shm` is absent in a read-only directory. Multi-database super-journal transactions
require additional file protocols. Auto-vacuum databases (`FULL` and
`INCREMENTAL`) maintain pointer-map pages and support physical page relocation
and truncation in both rollback and WAL modes.
The write pager validates a hot journal before restoring any page. Writes
require schema format 4 (an empty schema is initialized as format 4) and
a valid usable size accounting for reserved bytes. Empty databases default
to zero reserved bytes. A caller-supplied page codec sets the initial
reserved size and transforms main, rollback-journal, and WAL payloads.
The WAL checksum chain operates on encoded bytes.

## Write and checkpoint a WAL

Open a `WalWriter` on an exclusive `FileStorage::open_writable` or a
`MemoryStorage` as `dyn WalStorage`. The writer converts rollback mode using
a rollback-journal commit and rebuilds the heap index from the last valid WAL
commit when reopening. Use `begin` and the same B-tree edits, then call
`commit_wal`. Call `rollback` to discard staged edits. After an I/O error
during a commit or checkpoint, close the writer and reopen to recover.

`commit_wal` and `checkpoint` accept a `sync_mode` of type `WalSyncMode`.
`Full` is the default and `Extra` has the same WAL behavior. `Normal` omits
the per-commit sync and retains the WAL header, truncation, and checkpoint
syncs. `Off` skips those WAL and checkpoint syncs and can leave the database
corrupted after a system crash or power loss.

Acquire `snapshot` and use its `pager` with the usual cursors. Each snapshot
holds the database size and last visible frame at acquisition. Multiple
snapshots may stay open while the writer appends. Use the writer and its
snapshots from a single owner, such as an OPFS Worker. Close each snapshot
when its cursors are finished, then close the writer before closing the
storage or letting C SQLite take over the files.

`checkpoint` returns `(busy, log_frames, checkpointed_frames)`. PASSIVE
backfills as far as active snapshots allow. FULL reports busy if it cannot
finish. RESTART also requires WAL readers to finish and rotates the header
while retaining the file length. TRUNCATE removes the WAL contents and
returns zero frame counts on success. This heap index coordinates access
within the owner and leaves the `-shm` file alone.

`OpfsStorage` accepts three `SyncAccessHandle` instances for the main file,
WAL and rollback journal. The in-memory implementation can be used in tests
and Wasm32. The host supplies browser handles and a callback returning a
fresh random 32-bit word in an OPFS Worker. Native file storage uses OS
randomness. In-memory storage uses a repeatable sequence for tests.

## Test

From the repository root, with Node.js, Python 3 with SQLite dbstat support,
and a SQLite CLI with dbstat support:

```sh
pionc fmt --check --json packages/sqlite_storage
pionc check --json --include-tests packages/sqlite_storage
pionc test --json packages/sqlite_storage
pionc test --only-pkg --json --target wasm32 packages/sqlite_storage
pionc build --target wasm32 packages/sqlite_storage/wasm_smoke
pionc run --target wasm32 packages/sqlite_storage/wasm_smoke
python3 packages/sqlite_storage/bench/run.py
```

Set `SQLITE_STORAGE_ORACLE` to an absolute SQLite 3.55.0 CLI path to use
that version for write interoperability and crash recovery tests. Otherwise
the tests use `sqlite3` on PATH. Set `SQLITE_WAL_CRASH_STATS` to an absolute
output path for the crash scan counts by stage. The Wasm32 smoke test covers
rollback recovery and OPFS WAL commits, snapshot isolation, reopen and
TRUNCATE checkpoint.

Test files that open files on disk are listed as `native` under `[targets]` in
`pion.toml`, because the Wasm32 host has no file system. The other test files
also run on Wasm32.

See the [SQLite database file format](https://sqlite.org/fileformat2.html)
and [SQLite atomic commit protocol](https://sqlite.org/atomiccommit.html#always_journal_complete_sectors).
