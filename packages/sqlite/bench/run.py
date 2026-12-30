#!/usr/bin/env python3
"""Compare index operations on identical, pre-populated SQLite files."""

import argparse
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import resource
import shlex
import statistics
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts"))
import bench_compare

INDEX = "CREATE {}INDEX tested ON bench(a COLLATE NOCASE DESC,b COLLATE RTRIM)"
CASES = {
    "analyze": ("ANALYZE", "SELECT idx || ':' || stat FROM sqlite_stat1 ORDER BY idx"),
    "unique": (INDEX.format("UNIQUE "), "SELECT 'tested:' || count(*) FROM bench INDEXED BY tested"),
}


def command(*args):
    return shlex.join(map(str, args))


def cpu_seconds():
    usage = resource.getrusage(resource.RUSAGE_CHILDREN)
    return usage.ru_utime + usage.ru_stime


def compare(commands, rows, path, title, db):
    input_digest = hashlib.sha256(db.read_bytes()).hexdigest()
    cpu = defaultdict(list)
    run_once = bench_compare.run_once

    def timed_run(cmd, system):
        before = cpu_seconds()
        result = run_once(cmd, system)
        cpu[cmd].append((cpu_seconds() - before) * 1000)
        if hashlib.sha256(db.read_bytes()).hexdigest() != input_digest:
            raise RuntimeError("benchmark transaction modified the shared input database")
        return result

    try:
        bench_compare.run_once = timed_run
        bench_args = [
            "--warmup", "1", "--rounds", "7",
            "--ops", str(rows), "--title", title, "--json-out", str(path),
        ]
        for name, cmd in commands.items():
            bench_args.extend(["--impl", f"{name}={cmd}"])
        if code := bench_compare.main(bench_args):
            raise SystemExit(code)
    finally:
        bench_compare.run_once = run_once

    report = json.loads(path.read_text())
    report["input_sha256"] = input_digest
    for result in report["results"]:
        samples = cpu[commands[result["name"]]][1:]
        result["cpu_samples_ms"] = [round(ms, 4) for ms in samples]
        result["cpu_median_ms"] = round(statistics.median(samples), 4)
        del result["command"]
    path.write_text(json.dumps(report, indent=2) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("before", "after", "sqlite3", "output"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    args = parser.parse_args()
    sqlite = args.sqlite3.resolve()
    version = subprocess.check_output([sqlite, "-version"], text=True).split()[0]
    if version != "3.55.0":
        parser.error(f"expected SQLite 3.55.0, received {version}")
    args.output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="sqlite-index-bench-") as work:
        for rows in (3000, 10000):
            for name, (operation, query) in CASES.items():
                db = Path(work) / f"{name}-{rows}.db"
                setup = f"""
                    CREATE TABLE bench(a TEXT,b TEXT);
                    WITH RECURSIVE seq(i) AS (
                      VALUES(1) UNION ALL SELECT i+1 FROM seq WHERE i<{rows}
                    )
                    INSERT INTO bench SELECT printf('Group%03d',i%113),printf('key%06d ',i) FROM seq;
                """
                if name == "analyze":
                    setup += INDEX.format("") + ";"
                subprocess.run([sqlite, "-batch", "-bail", db, setup], check=True)
                commands = {
                    "Pion before": command(args.before.resolve(), db, operation, query),
                    "Pion after": command(args.after.resolve(), db, operation, query),
                    "C SQLite 3.55.0": command(sqlite, "-batch", "-bail", db, f"BEGIN; {operation}; {query}; ROLLBACK;"),
                }
                compare(commands, rows, args.output / f"{name}-{rows}.json", f"{name}, {rows} rows", db)


if __name__ == "__main__":
    main()
