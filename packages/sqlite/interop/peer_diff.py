#!/usr/bin/env python3
"""Random sequences of statements on several connections of one process, compared step by step with SQLite 3.55.0.

Commits, checkpoints of every mode, reads, transactions, savepoints, schema changes, vacuums and journal mode switches
are interleaved, so a connection that keeps pages it should have dropped returns other rows than C does. After each
sequence C checks the file Pion wrote. Set SQLITE_ORACLE_LIB (or pass --oracle-lib) to the library CI builds.
"""

import argparse
import os
from pathlib import Path
import random
import resource
import signal
import subprocess
import tempfile
import time

from adversarial_diff import OPEN_CREATE, OPEN_READWRITE, Mismatch, Oracle

OPEN_URI = 0x40
CONNECTIONS = 3
# The VFS of each connection. Ordinary connections of a process that holds the process lock share it; C has no such
# mix, and compares with unix-excl then.
VFS = ("unix-excl,unix-excl,unix-excl", "unix-excl,unix,unix-excl", "unix,unix,unix")
DUMP = "SELECT id, v, length(body), substr(body, 1, 4) FROM t ORDER BY id"
READS = (
    "SELECT count(*), sum(v), sum(length(body)) FROM t",
    "SELECT count(*), max(v) FROM t INDEXED BY tv WHERE v >= 0",
    DUMP,
)


def setup():
    first = [(0, "PRAGMA auto_vacuum=INCREMENTAL"), (0, "PRAGMA journal_mode=WAL")]
    each = ("PRAGMA synchronous=OFF", "PRAGMA wal_autocheckpoint=0", "PRAGMA cache_size=-1000")
    first += [(c, sql) for c in range(CONNECTIONS) for sql in each]
    first += [(0, "CREATE TABLE t(id INTEGER PRIMARY KEY, v INT, body TEXT)"), (0, "CREATE INDEX tv ON t(v)")]
    first += [(0, f"INSERT INTO t VALUES({i}, {i}, printf('%.*c', {i * 90}, 'a'))") for i in range(1, 25)]
    return first + [(c, DUMP) for c in range(CONNECTIONS)]


def sequence(rng, steps):
    """At most one connection has a transaction open, so nobody waits for a lock in either library.
    A transaction that only reads lets the others commit and checkpoint, unless journal modes are switched."""
    ops, owner, reads_only, tables = [], None, False, 0
    switches = rng.random() < 0.4
    while len(ops) < steps:
        conn = owner if owner is not None and rng.random() < 0.6 else rng.randrange(CONNECTIONS)
        kind = rng.random()
        value = len(ops) + 1000
        may_write = owner is None or (owner != conn if reads_only else owner == conn)
        if kind < 0.34:
            if owner is None or rng.random() < 0.7:
                ops += [(conn, sql) for sql in (READS if rng.random() < 0.3 else [rng.choice(READS)])]
            else:
                ops += [(c, DUMP) for c in range(CONNECTIONS)]
        elif kind < 0.62 and may_write:
            row = rng.randrange(1, 40)
            size = rng.choice((0, 10, 900, 5000, 12000))
            ops.append((conn, rng.choice((
                f"INSERT OR REPLACE INTO t VALUES({row}, {value}, printf('%.*c', {size}, '{chr(97 + value % 26)}'))",
                f"UPDATE t SET v={value} WHERE id={row}",
                f"UPDATE t SET v=v+1 WHERE id%3={row % 3}",
                f"DELETE FROM t WHERE id={row}",
                f"UPDATE t SET body=printf('%.*c', {size}, 'z') WHERE id BETWEEN {row} AND {row + 5}",
            ))))
        elif kind < 0.80 and (owner is None or (owner != conn and not switches)):
            mode = rng.choice(("PASSIVE", "PASSIVE", "PASSIVE", "FULL", "RESTART", "TRUNCATE"))
            ops.append((conn, f"PRAGMA wal_checkpoint({mode})"))
        elif kind < 0.90:
            if owner is None:
                reads_only = not switches and rng.random() < 0.4
                ops += [(conn, "BEGIN"), (conn, DUMP)] if reads_only else [(conn, "BEGIN IMMEDIATE")]
                owner = conn
            elif owner == conn:
                ops.append((conn, rng.choice(("COMMIT", "COMMIT", "ROLLBACK"))))
                owner = None
        elif kind < 0.93 and owner is None:
            tables += 1
            ops.append((conn, rng.choice((f"CREATE TABLE x{tables}(a)", f"CREATE TABLE x{tables} AS SELECT v FROM t"))))
            ops += [(c, "SELECT count(*), max(name) FROM sqlite_schema") for c in range(CONNECTIONS)]
        elif kind < 0.96 and owner is None:
            ops.append((conn, rng.choice(("VACUUM", "PRAGMA incremental_vacuum(3)", "PRAGMA incremental_vacuum"))))
        elif kind < 0.98 and owner is None and switches:
            ops.append((conn, f"PRAGMA journal_mode={rng.choice(('DELETE', 'WAL', 'WAL'))}"))
        elif owner is None:
            ops.append((conn, "PRAGMA data_version"))
    if owner is not None:
        ops.append((owner, "COMMIT"))
    return ops + [(c, DUMP) for c in range(CONNECTIONS)] + [(0, "PRAGMA integrity_check")]


def text(cell):
    return "" if cell == "n" else bytes.fromhex(cell[1:]).decode() if cell[0] == "t" else cell[1:]


def run_c(oracle, target, ops):
    opened = []
    try:
        for _ in range(CONNECTIONS):
            context = oracle.connection(Path(target), flags=OPEN_READWRITE | OPEN_CREATE | OPEN_URI)
            opened.append((context, context.__enter__()))
        out = []
        for conn, sql in ops:
            code, _, _, rows = oracle.query(opened[conn][1], sql)
            out.append(f"{code & 255} " + ";".join("|".join(map(text, row)) for row in rows))
        return out
    finally:
        for context, _ in opened:
            context.__exit__(None, None, None)


def comparable(sql, line):
    # C refuses to leave WAL mode while another connection is open and Pion does not, so the modes can differ from
    # there on. Rows never may. C also returns a row of no columns for each step of an incremental vacuum.
    if "journal_mode" in sql or "wal_checkpoint" in sql:
        return ""
    return line.split(" ")[0] if "data_version" in sql or "incremental_vacuum" in sql else line


def check(oracle, exe, directory, vfs, seed, steps):
    ops = setup() + sequence(random.Random(seed), steps)
    want = run_c(oracle, f"file:{directory / 'c.db'}?vfs={vfs.split(',')[0]}", ops)
    proc = subprocess.run([exe, "peer-sequence", directory / "pion.db", vfs], text=True, capture_output=True, timeout=60,
                          input="".join(f"{conn}\t{sql}\n" for conn, sql in ops))
    got = proc.stdout.splitlines()
    label = f"{vfs}, seed {seed}, {steps} steps"
    for i, (conn, sql) in enumerate(ops):
        a, b = (comparable(sql, out[i]) if i < len(out) else "no result" for out in (want, got))
        if a != b:
            before = "\n".join(f"  {j}: [{c}] {s}" for j, (c, s) in list(enumerate(ops))[max(0, i - 14):i + 1])
            raise Mismatch(f"{label}, step {i}\n{before}\nC    {a[:600]}\nPion {b[:600]}\n{proc.stderr[-400:]}")
    if proc.returncode:
        raise Mismatch(f"{label}: Pion exited {proc.returncode}: {proc.stderr[-400:]}")
    with oracle.connection(directory / "pion.db") as db:
        for sql, line in (("PRAGMA integrity_check", "ok"), (DUMP, want[-3].split(" ", 1)[1])):
            code, _, _, rows = oracle.query(db, sql)
            if code or ";".join("|".join(map(text, row)) for row in rows) != line:
                raise Mismatch(f"{label}: C reopened the file of Pion: {sql} returned {code}, {rows[:3]!r}")
    return len(ops)


class Peers:
    """A process of Pion connections, one statement at a time."""

    def __init__(self, exe, path, vfs):
        self.proc = subprocess.Popen([exe, "peer-sequence", path, vfs], text=True, bufsize=1, stdin=subprocess.PIPE,
                                     stdout=subprocess.PIPE,
                                     preexec_fn=lambda: signal.signal(signal.SIGXFSZ, signal.SIG_IGN))

    def __enter__(self):
        return self

    def ask(self, conn, sql):
        self.proc.stdin.write(f"{conn}\t{sql}\n")
        return self.proc.stdout.readline().rstrip("\n")

    def expect(self, conn, sql, want):
        got = self.ask(conn, sql)
        if got != want:
            raise Mismatch(f"connection {conn}: {sql[:90]}\nwant {want}\nPion {got[:600]}")

    def limit_files(self, size):
        resource.prlimit(self.proc.pid, resource.RLIMIT_FSIZE, (size, resource.RLIM_INFINITY))

    def __exit__(self, kind, _value, _trace):
        if kind is None:
            self.proc.stdin.close()
            if self.proc.wait(10):
                raise Mismatch(f"Pion exited {self.proc.returncode}")
        elif self.proc.poll() is None:
            self.proc.kill()
            self.proc.wait()


TOTAL = "SELECT count(*), sum(v), sum(length(body)) FROM t"
FILL = "INSERT INTO t SELECT value, {}, printf('%.*c', 3000, 'a') FROM json_each('[{}]')"


def prepare_peers(peers, rows):
    peers.expect(0, "PRAGMA journal_mode=WAL", "0 wal")
    peers.expect(0, "PRAGMA wal_autocheckpoint=0", "0 0")
    peers.expect(0, "CREATE TABLE t(id INTEGER PRIMARY KEY, v INT, body TEXT)", "0 ")
    peers.expect(0, FILL.format(1, ",".join(map(str, range(rows)))), "0 ")


def check_failed_write_back(exe, directory):
    """A checkpoint stops half way when the main file may not grow; the other connections have warm pages."""
    path = directory / "limit.db"
    with Peers(exe, path, "unix-excl,unix-excl,unix-excl") as peers:
        prepare_peers(peers, 400)
        peers.expect(1, "PRAGMA wal_checkpoint(PASSIVE)", "0 0|404|404")
        for conn in range(3):
            peers.expect(conn, TOTAL, "0 400|400|1200000")
        peers.expect(0, "UPDATE t SET v=2 WHERE id<90", "0 ")
        peers.expect(0, FILL.format(3, ",".join(map(str, range(400, 460)))), "0 ")
        size = path.stat().st_size
        peers.limit_files(size + 40960)
        failed = peers.ask(1, "PRAGMA wal_checkpoint(PASSIVE)")
        if failed.startswith("0 ") or path.stat().st_size <= size:
            raise Mismatch(f"the checkpoint did not stop half way: {failed}")
        peers.expect(0, TOTAL, "0 460|670|1380000")
        peers.limit_files(resource.RLIM_INFINITY)
        # The connection whose checkpoint failed answers with an error from here on; the others go on.
        peers.expect(2, TOTAL, "0 460|670|1380000")
        for value in (10, 20):
            peers.expect(2, f"UPDATE t SET v={value}", "0 ")
            peers.expect(0, TOTAL, f"0 460|{460 * value}|1380000")
            peers.expect(2, "PRAGMA wal_checkpoint(TRUNCATE)", "0 0|0|0")
            peers.expect(0, TOTAL, f"0 460|{460 * value}|1380000")
        peers.expect(0, "PRAGMA integrity_check", "0 ok")
    print("PASS a checkpoint that stops half way leaves the other connections right")


def commit_from_c(library, path, statements, close):
    """Another process commits with C, and exits with or without closing its connection."""
    child = os.fork()
    if child == 0:
        code = 1
        try:
            oracle = Oracle(library)
            context = oracle.connection(path)
            db = context.__enter__()
            code = max(oracle.query(db, sql)[0] for sql in statements)
            if close:
                context.__exit__(None, None, None)
        finally:
            os._exit(code & 255)
    if os.waitpid(child, 0)[1]:
        raise Mismatch("C could not commit")


def check_commit_before_the_process_lock(exe, library, directory):
    """C commits after an ordinary connection read, then another connection of that process takes the process lock and
    writes back. The pages read before the lock are old, whatever lengths and times say."""
    count = 0
    for close in (False, True):
        for restart in (False, True):
            for first in ("PRAGMA wal_checkpoint(PASSIVE)", "PRAGMA wal_checkpoint(TRUNCATE)", "SELECT 1 FROM t LIMIT 1"):
                count += 1
                path = directory / f"outside{count}.db"
                with Peers(exe, path, "unix,unix-excl") as peers:
                    prepare_peers(peers, 60)
                    if restart:
                        peers.ask(0, "PRAGMA wal_checkpoint(RESTART)")
                    peers.expect(0, "UPDATE t SET v=2", "0 ")
                    peers.expect(0, TOTAL, "0 60|120|180000")
                    # After a restart the WAL of this commit is as long as the one before.
                    statements = ["PRAGMA wal_autocheckpoint=0"] + ["PRAGMA wal_checkpoint(RESTART)"] * restart
                    commit_from_c(library, path, statements + ["UPDATE t SET v=3"], close)
                    if not peers.ask(1, first).startswith("0 "):
                        raise Mismatch(f"the process lock was not taken: {first}")
                    peers.expect(0, TOTAL, "0 60|180|180000")
                    for value in (4, 5):
                        peers.expect(1, f"UPDATE t SET v={value}", "0 ")
                        peers.ask(1, "PRAGMA wal_checkpoint(PASSIVE)")
                        peers.expect(0, TOTAL, f"0 60|{60 * value}|180000")
                    peers.expect(0, "PRAGMA integrity_check", "0 ok")
    print(f"PASS {count} commits by C just before the process lock are seen")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--exe", type=Path, required=True, help="the built sqlite_interop program")
    parser.add_argument("--oracle-lib", type=Path, default=os.getenv("SQLITE_ORACLE_LIB"))
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--sequences", type=int, default=40)
    parser.add_argument("--steps", type=int, default=120)
    parser.add_argument("--keep-going", action="store_true")
    args = parser.parse_args()
    if args.oracle_lib is None:
        parser.error("set SQLITE_ORACLE_LIB or pass --oracle-lib")
    oracle, start, total, failures = Oracle(args.oracle_lib), time.perf_counter(), 0, []
    with tempfile.TemporaryDirectory(prefix="sqlite-peers-") as tmp:
        check_failed_write_back(args.exe.resolve(), Path(tmp))
        check_commit_before_the_process_lock(args.exe.resolve(), args.oracle_lib, Path(tmp))
    for seed in range(args.seed, args.seed + args.sequences):
        for vfs in VFS:
            with tempfile.TemporaryDirectory(prefix="sqlite-peers-") as tmp:
                try:
                    total += check(oracle, args.exe.resolve(), Path(tmp), vfs, seed, args.steps)
                except Mismatch as error:
                    if not args.keep_going:
                        raise
                    failures.append(str(error))
    if failures:
        raise Mismatch("\n\n".join([*failures[:12], f"{len(failures)} sequences differ"]))
    print(f"PASS {total} statements on {CONNECTIONS} connections, {args.sequences} sequences per VFS mix, "
          f"{time.perf_counter() - start:.1f}s")


if __name__ == "__main__":
    main()
