# SQLite RIIP M0 Regression Counterexample Fixtures (`tests/sqlite_fixtures`)

Deterministic generator and verifier for the 6 mandatory M0 regression counterexamples verified against the pinned C Oracle (`SQLite 3.55.0`).

## Running

```sh
BIN=$(sh tools/sqlite_oracle/build.sh /tmp/sqlite_oracle)
python3 tests/sqlite_fixtures/generate_and_verify.py "$BIN"
```

## Covered Counterexamples

1. **64 KiB page WAL DB** (`main_only` / `full_wal` / `wal_trunc_1b`): all 3 return `PRAGMA integrity_check = ok`, while committed row counts are `0 / 1 / 0` — proves `integrity_check` alone cannot validate durability and recovery must be checked against the confirmed transaction set.
2. **Column affinity vs unary `+`**: `t(a TEXT UNIQUE)` containing `'5'` yields `1` for `WHERE a = 5` and `0` for `WHERE +a = 5`.
3. **Exact Int64 vs Double comparison**: `9007199254740993 = 9007199254740992.0` yields `0` (guarding against naive `Int64 -> Double` widening).
4. **`INSERT OR FAIL` UNIQUE vs immediate FK**: `INSERT OR FAIL` hitting `UNIQUE` preserves prefix rows and the failing row's `BEFORE INSERT` trigger side-effects, whereas an immediate `FOREIGN KEY` violation aborts and rolls back the entire statement.
5. **Pathological 512B page B-Tree (`pathological_512b_btree.db`, 42.5 KiB)**: 8.98% low-occupancy leaf (`46/512` bytes used) + valid Page 1 `ncell=0` interior root (`flag=0x05`, `right_child` -> schema leaf) + exact 40-overflow-page long-key index (`integrity_check = ok`).
6. **`ignore_check_constraints` 2-page DB (`ignore_check_2page.db`, 8.0 KiB)**: 2-page database with row `(1, -42)` violating `CHECK(x > 0)`, triggering `CHECK constraint failed in ck` on `PRAGMA integrity_check`.
