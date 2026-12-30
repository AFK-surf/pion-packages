# SQLite index operations

Use the CI-pinned Pion compiler to build `packages/sqlite/bench` with
`pionc build --release` in the baseline and comparison worktrees. Copy this
benchmark's `pion.toml` and `src/main.pion` into the baseline worktree first.
Build the SQLite 3.55.0 amalgamation and shell with
`cc -O2 -DSQLITE_THREADSAFE=0 -DSQLITE_OMIT_LOAD_EXTENSION shell.c sqlite3.c -lm -o sqlite3`.

```sh
python3 -B packages/sqlite/bench/run.py \
  --before /path/to/baseline-binary --after /path/to/comparison-binary \
  --sqlite3 /path/to/sqlite3 --output /path/to/results
```

The runner creates a database per case with 3,000 or 10,000 rows, then runs
`ANALYZE` or `CREATE UNIQUE INDEX` in a transaction and rolls it back after
printing index statistics or the number of indexed rows. Each measurement
includes process startup, SQL execution, verification and rollback. Input
database bytes and stdout SHA-256 must agree across all runs. CPU time is the
sum of child user and system time. Wall timings are interleaved using the
repository benchmark runner.
