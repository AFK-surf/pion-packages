# `sqlite_sql`

Pure `#no_io` (zero `World`) SQLite 3.55.0 M1/M2/M3 SQL engine in Pion (Native + Wasm32):

- **Lexer & Parser (`lexer.pion`, `ast.pion`, `parser.pion`)**: SQLite identifiers (single/double/backtick/bracket quotes, `SQLITE_DQS=0`), `X'...'` hex blobs, `0x...` hex ints, scientific floats, parameter placeholders (`?`, `?NNN`, `:name`, `@name`, `$name`), comments, full M1/M2/M3 SQL:
  - `SELECT` (including `VALUES`, compound `UNION` / `UNION ALL` / `INTERSECT` / `EXCEPT`, `WITH [RECURSIVE]` CTEs with `MATERIALIZED` / `NOT MATERIALIZED`, `WINDOW` definitions, `OVER (...)` + `FILTER (WHERE ...)`, correlated subqueries);
  - DDL (`CREATE`/`DROP` `TABLE` [including `AS SELECT`, `WITHOUT ROWID`, `STRICT`, `AUTOINCREMENT`, `ON CONFLICT`, `REFERENCES ... ON DELETE/UPDATE ...`], `CREATE VIRTUAL TABLE ... USING ...`, `ALTER TABLE` [`RENAME TO`, `RENAME COLUMN`, `ADD COLUMN`, `DROP COLUMN`], `INDEX` [including `UNIQUE` & partial `WHERE`], `VIEW`, `TRIGGER` [with `WHEN`, `NEW`/`OLD`, `RAISE(...)`]);
  - DML (`[WITH ...] INSERT`/`REPLACE`/`UPDATE`/`DELETE`, `ON CONFLICT` UPSERT, `UPDATE ... FROM`, `ORDER BY ... LIMIT`, `RETURNING`);
  - Maintenance & diagnostics (`ANALYZE [table]`, `VACUUM`, `EXPLAIN QUERY PLAN <stmt>`, transactions/savepoints, and `PRAGMA`s).
- **Type Affinity, Exact Comparison & 3.55.0 Real Formatting (`affinity.pion`)**: SQLite §3.1 affinity derivation, `CAST`, exact SQLite 3.55.0 `sqlite3FpDecode` / `%!.17g` real-to-text formatting (`CAST(real AS TEXT)` and `||` string concatenation character-for-character aligned with SQLite 3.55.0 across `1.0/3.0`, subnormals, `-0.0`, and `±Inf`), core `printf`/`format` specifiers (`%d`/`%i`/`%u`/`%x`/`%X`/`%o`/`%f`/`%e`/`%E`/`%g`/`%G`/`%s`/`%q`/`%Q`/`%c`/`%%` with flags `-`/`+`/` `/`0`/`#`/`,`/`!`, width, and precision), §3.2 comparison affinity (including unary `+` affinity stripping), `STRICT` table enforcement, and bit-exact comparison via `sqlite_verify_core::compare_values`.
- **Decoupled Storage & Extension Hooks (`catalog.pion`)**: `TableReader`, `ReadCatalog` (streaming `scan_table_each`, `IndexMeta`, `seek_index`, views, `sqlite_schema`, connection counters) and `WriteCatalog` (DDL, row-level DML, transactions/nested savepoints/statement rollback, PRAGMAs, `sqlite_sequence`) keep their M2 trait signatures, with one addition that every host must implement: `ReadCatalog::stat1`, which can forward to `Stat1::lookup`. Optional M3 and `#no_io` extension hooks (`seek_index_range`, `has_scalar_ext`/`call_scalar_ext` with `(Value, Int)` JSON `'J'` (`74`) subtype propagation, `is_virtual_table`, `is_table_valued_ext`, `query_table_valued_ext` incl. lateral TVF, `match_virtual_table`, `create_virtual_table`, `update_table_schema`, `replace_index`, `replace_trigger`, `vacuum`) are supplied via `CatalogExtHooks` (`CatalogExtHooks::none()` / `MemoryCatalog::ext_hooks()`) and `query_with_ext` / `execute_with_ext` / `execute_stmt_with_ext` / `explain_query_plan_with_ext` — zero dependency on `sqlite_storage`.
- **Evaluator, Window Engine, Planner & Executor (`eval.pion`, `exec.pion`, `window.pion`, `planner.pion`, `alter.pion`, `dml.pion`)**:
  - 3-valued NULL logic, built-in scalar/aggregate functions (including `printf`/`format`, `subtype`, `last_insert_rowid()`, `changes()`, `total_changes()`), `INNER`/`LEFT`/`CROSS` joins, correlated subqueries (multi-level nesting, outer-aggregate ownership, & column shadowing across `SELECT`/`WHERE`/`HAVING`/`ON`/`EXISTS`/`IN`/`UPDATE`/`DELETE`), `WITH [RECURSIVE]` CTEs (ordinary, materialized, recursive `UNION`/`UNION ALL` with `ORDER BY` priority-queue dequeue, forward/omitted-`RECURSIVE` scope, DML `WITH`), compound `SELECT` chains with collation-aware dedup and cross-branch `ORDER BY` alias resolution;
  - Window functions (`ROW_NUMBER`, `RANK`, `DENSE_RANK`, `NTILE`, `LAG`, `LEAD`, `FIRST_VALUE`, `LAST_VALUE`, `NTH_VALUE`, and aggregate windows `SUM`/`TOTAL`/`AVG`/`COUNT`/`MIN`/`MAX`/`GROUP_CONCAT`, including aggregate-of-aggregate over `GROUP BY`) with `WINDOW` inheritance, `FILTER (WHERE ...)`, `ROWS`/`RANGE`/`GROUPS` frames (incl. SQLite `RANGE` NULL-key frame semantics), and `EXCLUDE NO OTHERS`/`CURRENT ROW`/`GROUP`/`TIES`;
  - CBO secondary index planner invoking formally verified `sqlite_verify_core::index_usable` + `sqlite_stat1` (from `ANALYZE`) for equality/range index seeks (`SEARCH ... USING INDEX`) with operand-order collation resolution, bound partial-index verification, and REAL-vs-Int64 precision safety, plus `EXPLAIN QUERY PLAN` output `(id, parent, notused, detail)`;
  - Full M2 DML/DDL/FK/Trigger/Transaction semantics (including per-item `COLLATE` on table-level `UNIQUE(...)` / `PRIMARY KEY(...)` and `UPSERT` conflict targets) + `ALTER TABLE` (all 4 operations with atomic statement savepoint rollback, table/explicit-index/FK SQL rewriting, and fail-closed refusal when any view or trigger references the renamed table/column) + `ANALYZE` + `VACUUM`.

## Remaining Known Boundaries

- `ALTER TABLE RENAME TO` / `RENAME COLUMN` is intentionally fail-closed when any `VIEW` or `TRIGGER` in the schema lexically references the old table or column identifier (returns an error and rolls back atomically rather than performing heuristic text rewriting; full AST/span-level view/trigger dependency rewriting is deferred to a dedicated slice).
- `GENERATED ALWAYS AS (...) [STORED | VIRTUAL]` computed columns are not yet implemented.
- Row-value comparisons and `IN` lists (e.g. `(a, b) = (1, 2)`, `(a, b) IN (SELECT ...)`) are not yet implemented.
- `printf`/`format` format specifiers `%w`, `%z`, `%p` (and `printf()` 0-arg / `%c` NUL-byte / `>350`-digit precision edge cases) are not yet implemented; `round()` scalar function is not yet implemented.
- Statistical window functions `percent_rank()` and `cume_dist()` are not yet implemented.
- Standalone `VALUES (...) ORDER BY ...` (which SQLite 3.55.0 rejects with a syntax error) is accepted if parsed as a top-level compound tail; wrap in `SELECT * FROM (VALUES ...)` for portable SQL.
- Table-valued extension hooks (`CatalogExtHooks.query_table_valued_ext`) supply explicit rowids via a hidden `"__rowid__"` column (excluded from `SELECT *`); when omitted, rowids default to 0-based traversal order (`0, 1, 2, ...`).

- `vm_steps()` counts `Stmt::step` calls after the first, rows visited by the scan loops, instructions run by `WHERE` programs (`expr_prog.pion`) and nodes visited by the tree evaluator; the numbers are not SQLite opcode counts. The progress handler and interrupts are checked at the row and node steps only: instruction steps are added after each row and the handler catches up at the next check and, as in SQLite, when the statement ends.

## Verification

```sh
pionc fmt --check --json packages/sqlite_sql
pionc check --json --include-tests packages/sqlite_sql
pionc test --json packages/sqlite_sql
pionc build --target wasm32 packages/sqlite_sql/wasm_smoke
```
