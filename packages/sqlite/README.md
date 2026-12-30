# SQLite

This package connects the pure Pion SQLite SQL engine to the SQLite page
reader, B-tree writer, rollback journal, and WAL implementation.
The public interface includes prepared statements, transaction helpers,
connection PRAGMAs, and per-connection extension registration.

Open a native file with `Db::open(world, path)`, a memory database with
`Db::open_in_memory()`, or an OPFS database with `Db::open_opfs`.
An empty path opens private temporary storage that supports WAL and is
discarded on close. Use `Db::open_with_flags` with `OPEN_READONLY` for an existing observer file,
or `OPEN_READWRITE | OPEN_CREATE` to create a file. Each connection has
one owner. `OPEN_FULLMUTEX` is accepted for flag compatibility and the
connection still belongs to that owner. OPFS handle lifetimes belong to
the caller. Column indices
start at zero and bind indices start at one.

Independent plaintext native connections can open the same path. A writer
holds its reservation through the write transaction or an unfinished
`RETURNING` statement. Read transactions and active table cursors keep
their committed snapshot. Native file locking uses SQLite's standard 5-state
byte-range locking protocol (`PENDING_BYTE` `0x40000000`, `RESERVED_BYTE`
`0x40000001`, `SHARED_FIRST` `0x40000002..+510`) via OS record locks
(`fcntl(F_SETLK)` on POSIX, `LockFileEx` on Windows) coordinated with an
in-process per-inode lock table and deferred descriptor close on POSIX, so
rollback-journal databases safely interoperate with concurrent C SQLite
processes (returning `SQLITE_BUSY` on contention).

In WAL mode, an in-process reader table prevents checkpoints from changing
main-file pages or recycling frames while a reader holds an older snapshot.
WAL has a known limitation across processes, described below.
Close all connections before removing or copying a database, and include
`<db>-wal`, `<db>-shm`, and `<db>-journal` in the corresponding file
operation. Encrypted files and OPFS retain exclusive ownership. `Db::exec`
runs complete SQL statements in order and stops at the first error.

**Known limitation: a WAL database serves one process at a time.** SQLite
coordinates processes through a shared index in `<db>-shm`, so readers and one
writer work side by side. This package does not implement that index yet. Each
WAL transaction, reads included, instead holds an exclusive lock on the main
file:

- While one process has a WAL transaction or a table cursor open, every other
  process is refused, for reads too. It gets `SQLITE_BUSY` once its busy timeout
  has passed. On physically read-only files (`EACCES`/`EROFS`), `OPEN_READONLY`
  falls back to an OS `SHARED` main-file lock plus a persistent shared lock on
  `<db>-shm` bytes `123` and `127` (`WAL_READ_LOCK(0)` and `WAL_READ_LOCK(4)`):
  during a Pion fallback read transaction, external writers may still append to
  the WAL while checkpoint and WAL reset/truncation are blocked; entry is
  refused with `SQLITE_BUSY` when `-shm` is absent and cannot be created.
- While a SQLite process keeps a connection that has used the WAL database
  open, even an idle one, this package gets `SQLITE_BUSY` (on physically
  read-only files with a read-only `-shm`, concurrent readers are allowed;
  entering Pion readers receive `SQLITE_BUSY` while an external writer or
  checkpointer is active, and yield under sustained heavy external writes).
- A writable connection removes a `-shm` file that no process uses any more, so
  that SQLite never trusts an outdated index.

Connections inside one process are not affected: readers keep their snapshots
beside a writer. Neither are the rollback-journal modes, which follow SQLite's
own locking. Use one of those if several processes need the database at once.

Native files support DELETE, TRUNCATE, PERSIST, MEMORY, and WAL journal modes.
WAL starts a passive checkpoint at 1000 frames by default. Use
`PRAGMA wal_autocheckpoint` to change the frame threshold or set it to
zero to disable automatic checkpointing. In WAL mode, `PRAGMA synchronous`
defaults to FULL. FULL and EXTRA sync each commit. NORMAL syncs new WAL
headers and checkpoints, so ordinary commits may be lost on system crash
or power loss. OFF skips WAL and checkpoint syncs and can leave the
database corrupted after a system crash or power loss. The SQL grammar
and expression support follow the pinned `sqlite_sql` package.

The supported PRAGMA table-valued functions are `pragma_table_info` and
`pragma_foreign_key_check`.

Connections register JSON5/JSONB functions and the `json_each` and
`json_tree` table-valued functions. SQL expressions preserve the JSON
subtype. JSON values stored in ordinary tables persist as text or JSONB
blobs. Table-valued JSON rows expose their cursor rowids.

`CREATE VIRTUAL TABLE` creates a persistent FTS5 or R-Tree (`rtree` / `rtree_i32`)
instance stored in `sqlite_schema` (under a versioned `pion_<module>_v1` module
name) with explicit ownership metadata in `__pion_sqlite_vtab_meta` and a
protected backing row B-Tree table (`__pion_vtab_rows_<id>`). Virtual table
definitions and contents survive cold `Db::open` / `OPEN_READONLY` reopen,
OPFS reopen, C SQLite `VACUUM` round-trips, and multi-connection snapshot
refresh in both DELETE and WAL modes, and participate atomically in
transactions, savepoints, and `DROP TABLE`. Pion-persisted virtual tables
preserve C SQLite `PRAGMA integrity_check = ok` and C `VACUUM` compatibility;
C SQLite does not directly read or write Pion-owned virtual tables (queries
against them in C SQLite fail explicitly with `no such module` rather than
silently returning empty results or diverging). FTS5 supports `MATCH` and the `bm25`,
`highlight`, and `snippet` functions in SELECT projections and ordering for a
table in that SELECT, and rejects columns whose name matches the table name.
The auxiliary functions use that table's conjunctive MATCH terms in its
SELECT scope. Virtual tables reject ALTER TABLE, CREATE TRIGGER, UPSERT,
and UPDATE or DELETE with RETURNING; their claimed shadow tables and metadata
table are protected against external DML, DROP, ALTER, CREATE INDEX, and
CREATE TRIGGER. R-Tree tables support SQL range predicates over their
coordinates.

Files created by C SQLite can contain native `fts5` or `rtree` virtual-table
definitions without Pion ownership metadata. On open, Pion leaves those
C-created definitions and their backing tables untouched (never claiming or
dropping ordinary tables by name) while keeping ordinary tables available for
reads and writes. A persisted trigger that references an external C virtual
table needs that table registered again after reopen.
JSON operators `->` and `->>` and the `json_group_array` / `json_group_object`
(plus `jsonb_group_*`) aggregates are supported. `PRAGMA auto_vacuum` supports
`NONE (0)`, `FULL (1)`, and `INCREMENTAL (2)` with SQLite 3.55.0 pointer-map
(`ptrmap`) pages, automatic shrink on commit in `FULL` mode, stepwise physical
shrink via `PRAGMA incremental_vacuum(N)` in DELETE and WAL modes, and full
database rebuilds via `VACUUM` (including switching between `NONE` and
`FULL`/`INCREMENTAL`). `Db::backup_from` takes an in-process snapshot of the source database
(allowing committed and read-only transaction sources while rejecting sources
with uncommitted write transactions) and conservatively returns
`SQLITE_READONLY` when overwriting a non-empty destination with a different
page size. `iif()`, FTS5 `ORDER BY rank` and the `porter`
tokenizer, and R-Tree auxiliary columns are currently unsupported.

`Db::open_encrypted` uses PionSqliteAEAD v1. Keep the KDF profile consistent
across opens. The OS supplies a fresh salt for a new file and fresh nonces
for page encryption. The WAL writer computes checksums over encrypted
frames, and the reader verifies the rolling checksum chain before
decoding frames. A frame with a broken rolling checksum ends the valid WAL
prefix. Reopening falls back to its last complete commit, as SQLite does.
Page authentication protects against forged content. Detecting truncation
or rollback to an earlier valid WAL state requires external trusted state.

`Db::migrate_sqlcipher_v4` takes a closed SQLCipher v4 default-format
database and its passphrase. It reads and authenticates source pages and
writes rows to a new plaintext or PionSqliteAEAD database in batches. The
destination is published once copying finishes and any existing file is
preserved. A destination with a journal or WAL sidecar is refused. Keep both
paths under exclusive application control during the migration.

## Verification

```sh
pionc fmt --check packages/sqlite
pionc fmt --check packages/sqlite_storage
pionc check --json --include-tests packages/sqlite
pionc test --only-pkg --json packages/sqlite
pionc test --only-pkg --json --target wasm32 packages/sqlite
pionc run --target wasm32 packages/sqlite/wasm_smoke
python3 scripts/check_path_deps.py
```

Test files that open files on disk or use system randomness are listed as
`native` under `[targets]` in `pion.toml`, because the Wasm32 host has neither.
The other test files also run on Wasm32.

Build `tools/sqlite_oracle/build.sh` and the SQLite 3.55.0 shell from the same
amalgamation. Run `python3 packages/sqlite/interop/run.py --oracle /path/to/sqlite3`
to check both file directions, including an uncheckpointed WAL written by
the SQLite shell. CI runs it in the `sqlite-interop` job (`.github/workflows/ci.yml`)
on pushes to `main` and on pull requests that touch its packages. Supply `--sqlcipher /path/to/sqlcipher` for the SQLCipher
v4 migration cases. The latter creates a real fixture using a test
passphrase and verifies both target formats.
