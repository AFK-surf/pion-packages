# SQLite extensions

`sqlite_ext` implements SQLite JSON/JSONB, FTS5 and R-Tree operations in pure Pion. The package depends on the SQLite SQL value and error types and runs on Native and Wasm32.

## Connection integration

- Allocate an `ExtensionRegistry` per connection and call `register_builtins()`. The registry resolves ASCII case-insensitive names and prefers an exact function arity before a variadic overload. Custom SQL functions, aggregate and window factories, collations and virtual table modules can be registered on the same connection.
- Pass JSON expression values through the dynamic scalar's `call_subtype()`. Use `column_subtype()` to read query-time values from virtual table cursors and `JsonResult::as_argument()` to pass them to another function. Standalone code can use `json_call_subtype()`. A subtype belongs to the expression result and lets constructors embed JSON text without quoting it as ordinary SQL text. `json_call()` accepts ordinary SQL values. The JSONB variants of `json_type` and `json_array_length` are aliases for the corresponding SQLite functions.
- Use `best_index()` to bind usable virtual table constraints. Supply the array of constraint values in the order returned by the plan and recheck predicates whose indices are absent from `omit`. A rowid constraint uses column `-1`. For JSON tables use virtual columns 8 and 9 for the JSON value and optional root path. For FTS5, the hidden table MATCH column is at the visible column count, followed by rank.
- Invoke `bm25`, `highlight` and `snippet` through the active FTS5 cursor's `auxiliary()`, passing the arguments after the table name. Standalone callers can use `FtsIndex::search()` and the returned `FtsHit` methods. To configure an FTS5 module, use a declaration argument such as `tokenize = "unicode61 remove_diacritics 2 tokenchars '_'"`. A column declared `UNINDEXED` remains readable and contributes no tokens.
- A created R-Tree or FTS5 table is an in-memory instance. Keep that instance in the connection's catalog. The R-Tree cursor snapshots its results and supports updates without invalidating earlier snapshots. Its direct index API exposes intersection, containment and point lookups.

## JSON compatibility

- `jsonb_set`, `jsonb_insert`, `jsonb_replace` and `jsonb_patch` produce semantically equivalent JSONB that SQLite can read. Rewritten length headers use the shortest encoding. SQLite's in-place edits may retain wider length headers, so the encoded bytes can differ. Untouched input subtrees can retain their original encoding.
- `json_each` and `json_tree` normalize the `fullkey` for keys containing JSON escapes or literal control characters. Ordinary keys use the same `fullkey` as SQLite.
- `json_group_array`, `json_group_object` and their JSONB variants are provided via `json_aggregate_subtype()` and integrated into `sqlite`'s aggregate execution.

## Verification

The generated cases exercise exact SQL storage classes, JSONB bytes and decoding, JSON table row IDs and paths, FTS5 matching and auxiliary functions, and spatial queries in dimensions 1–5. BM25 scores use an absolute tolerance of 1e-12 and result ordering is compared exactly.

From the repository root, build the Oracle and regenerate the cases:

```sh
oracle_dir=$(mktemp -d)
sh tools/sqlite_oracle/build.sh "$oracle_dir/sqlite-oracle"
python3 packages/sqlite_ext/tools/gen_oracle_tests.py "$oracle_dir/sqlite-oracle" --check
python3 packages/sqlite_ext/tools/gen_unicode61.py \
  "${SQLITE_CACHE_DIR:-$HOME/.cache/pion-sqlite/sqlite-amalgamation-3550000}/sqlite3.c" --check
pionc test --json packages/sqlite_ext
pionc test --json --target wasm32 packages/sqlite_ext
```

Run the mixed benchmark with `sh packages/sqlite_ext/bench/run.sh`. It loads the same data and runs the same extension operations in Pion and SQLite C. It compares the output SHA-256 before reporting timing.
