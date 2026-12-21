#!/usr/bin/env python3
"""Compare a full table scan and aggregate against the SQLite C CLI."""

import os
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile


HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
SQLITE = os.environ.get("SQLITE3", "sqlite3")
PION = os.environ.get("PIONC", "pionc")
SETUP = """
PRAGMA page_size=4096;
CREATE TABLE t(id INTEGER PRIMARY KEY, k TEXT, b BLOB);
WITH RECURSIVE n(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM n WHERE i<50000)
INSERT INTO t SELECT i, printf('%020d', i), zeroblob(240) FROM n;
"""
QUERY = "SELECT sum(id), sum(length(k) + length(b)) FROM t;"


def main() -> None:
    with tempfile.TemporaryDirectory(prefix="sqlite-storage-bench-") as work:
        directory = Path(work)
        database = str(directory / "scan.db")
        pion = str(directory / "scan")
        subprocess.run([SQLITE, "-batch", "-bail", database, SETUP], check=True)
        subprocess.run([PION, "build", "--release", "-o", pion, str(HERE)], check=True)
        subprocess.run(
            [
                sys.executable,
                str(REPO / "scripts" / "bench_compare.py"),
                "--title", "SQLite 50,000-row scan with aggregates",
                "--impl", "Pion=" + shlex.join([pion, database]),
                "--impl", "SQLite=" + shlex.join([SQLITE, "-batch", "-bail", "-readonly", database, QUERY]),
                "--warmup", "1",
                "--rounds", "5",
                "--bytes", str(Path(database).stat().st_size),
                *sys.argv[1:],
            ],
            check=True,
        )


if __name__ == "__main__":
    main()
