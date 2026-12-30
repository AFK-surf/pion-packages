# SQLite Native C Oracle (`tools/sqlite_oracle`)

Standalone native C `libsqlite3` reference subprocess and `SimFaultVfs` fault-injection harness for SQLite RIIP differential testing and crash-recovery verification.

> **Production isolation**: This directory is strictly test/verification tooling and is never compiled into or linked by any production package under `packages/`.

## Pinned SQLite Version & Compile Options

- **SQLite version**: `3.55.0` (`3055000`, includes the WAL reset fix from 3.51.3+)
- **Source**: Official amalgamation `https://sqlite.org/2026/sqlite-amalgamation-3550000.zip`
- **SHA-256 (`sqlite3.c`)**: `d16663a4682aed21b2e595c68d94758b94c1efba655636093cf18f12b4c1df5a`
- **Compile flags**: `-O2 -DSQLITE_THREADSAFE=1 -DSQLITE_ENABLE_FTS5 -DSQLITE_ENABLE_RTREE -DSQLITE_ENABLE_JSON1 -DSQLITE_ENABLE_DBSTAT_VTAB -DSQLITE_DQS=0`
- The 9.4 MiB `sqlite3.c` amalgamation is cached outside the git worktree (`${SQLITE_CACHE_DIR:-$HOME/.cache/pion-sqlite/sqlite-amalgamation-3550000}`) by `build.sh` so the repository stays clean.

## Build & Self-Test

```sh
BIN=$(sh tools/sqlite_oracle/build.sh /tmp/sqlite_oracle)
python3 tools/sqlite_oracle/self_test.py "$BIN"
```

## JSON-Lines Batch Protocol (`stdin` → `stdout`)

Each request is a single JSON object per line; each response is a single JSON object per line:

- `{"cmd":"version"}` — returns `version`, `version_number`, `source_id`, `compile_options`.
- `{"cmd":"open","path":"...","vfs":"default|simfault","flags":"rwc|rw|ro"}` — opens a database with extended result codes enabled.
- `{"cmd":"exec","sql":"..."}` / `{"cmd":"exec_batch","stmts":[...]}` — executes SQL statements and returns per-statement `rc` (primary), `extended_rc`, `errmsg`, `columns`, `rows` (typed cells: `null`, `int`, `real` with exact 64-bit IEEE-754 `bits` hex, `text`, `blob` hex), `changes`, `total_changes`, `last_insert_rowid`, `autocommit`.
- `{"cmd":"inspect_db","path":"...","vfs":"default|simfault","readonly":false}` — runs `PRAGMA integrity_check`, `PRAGMA foreign_key_check`, and deterministic logical dump (`sqlite_schema` + all user tables sorted by all columns).
- `{"cmd":"close"}` — closes the current connection.
- `SimFaultVfs` controls: `simfault_reset`, `simfault_config` (`fail_at_io`, `fail_op`: `read|write|sync|any`, `fail_errno`: `EIO|ENOSPC`), `simfault_crash` (`drop_unsynced` | `reorder_subset` | `tear_sector`), `simfault_status` (includes `outcome_unknown` latched on `xSync` failure).
