#!/usr/bin/env python3
"""Run real SQLite 3.55.0 file interoperability through the public Db API."""
import argparse
import fcntl
import itertools
import pathlib
import os
import resource
import select
import signal
import struct
import subprocess
import sys
import tempfile
import threading
import time


def run(*args, stdin=None):
    return subprocess.run(args, input=stdin, text=True, check=True, capture_output=True).stdout


def check_unix_excl(oracle, exe, directory):
    db = directory / "unix-excl.db"
    commands = [oracle, "-batch", "-bail", "-noheader", str(db)]
    holder = subprocess.Popen(
        [exe, "unix-excl-holder", str(db)],
        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    try:
        for phase in ("both open", "read-only peer open"):
            assert select.select([holder.stdout], [], [], 10)[0], f"{phase}: holder did not signal"
            assert holder.stdout.readline().strip() == phase, f"{phase}: unexpected holder output"
            assert not db.with_name(db.name + "-shm").exists(), f"{phase}: unexpected SHM file"
            for sql in ("SELECT n FROM t", "INSERT INTO t VALUES(4)"):
                probe = subprocess.run(commands + [sql], capture_output=True, text=True, timeout=10)
                assert probe.returncode and "database is locked (5)" in probe.stderr, (phase, sql, probe)
                print(f"unix-excl {phase}, C {sql}: {probe.stderr.strip()}", flush=True)
            holder.stdin.write("close\n")
            holder.stdin.flush()
        assert select.select([holder.stdout], [], [], 10)[0], "holder did not close both connections"
        assert holder.stdout.readline().strip() == "both closed"
        output = run(*commands, stdin="SELECT n FROM t ORDER BY n; INSERT INTO t VALUES(4); PRAGMA integrity_check;")
        assert output == "1\n2\n3\nok\n", output
        out, err = holder.communicate(input="reopen\n", timeout=10)
        assert holder.returncode == 0, (out, err)
        assert out == "1\n2\n3\n4\nok\n", (out, err)
    finally:
        if holder.poll() is None:
            holder.kill()
            holder.wait()
    print("unix-excl reopened in the same process after C committed: rows 1 through 4, integrity_check=ok", flush=True)


def check_unix_excl_sidecars(oracle, exe, directory):
    """C sidecars before, during and after the time Pion holds the process lock."""
    db = directory / "unix-excl-sidecars.db"
    wal, shm = (db.with_name(db.name + suffix) for suffix in ("-wal", "-shm"))
    command = [oracle, "-batch", "-bail", "-noheader", str(db)]
    run(*command, stdin="PRAGMA journal_mode=WAL; CREATE TABLE t(n); INSERT INTO t VALUES(1);")

    # A live C connection that has -shm mapped keeps the process lock out.
    reader = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, bufsize=1)
    try:
        reader.stdin.write("SELECT count(*) FROM t;\n")
        reader.stdin.flush()
        assert reader.stdout.readline().strip() == "1"
        assert shm.exists(), "C did not create its SHM file"
        refused = subprocess.run([exe, "unix-excl-rounds", str(db)], capture_output=True, text=True, timeout=10)
        assert refused.returncode == 5 and refused.stdout == "BUSY\n", refused
        assert shm.exists(), "Pion removed the SHM file of a live C connection"
        # Leave committed frames and the SHM file behind.
        reader.communicate(input=".dbconfig no_ckpt_on_close on\nINSERT INTO t VALUES(2);\n", timeout=10)
        assert reader.returncode == 0
    finally:
        if reader.poll() is None:
            reader.kill()
            reader.wait()
    assert wal.stat().st_size > 32 and shm.exists(), "C did not leave its sidecars"
    left = shm.read_bytes()

    holder = subprocess.Popen(
        [exe, "unix-excl-rounds", str(db)],
        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    try:
        for expected in ("3|13", "4|24", "5|36"):
            assert select.select([holder.stdout], [], [], 10)[0], "holder did not signal"
            assert holder.stdout.readline().strip() == expected
            for sql in ("SELECT n FROM t", "INSERT INTO t VALUES(99)", "PRAGMA wal_checkpoint(TRUNCATE)", "PRAGMA journal_mode=DELETE"):
                probe = subprocess.run(command + [sql], capture_output=True, text=True, timeout=10)
                assert "locked" in probe.stderr or probe.stdout.startswith("1|"), (sql, probe)
                assert shm.read_bytes() == left, f"SHM file changed under the process lock: {sql}"
            holder.stdin.write("next\n")
            holder.stdin.flush()
        out, err = holder.communicate(timeout=10)
        assert holder.returncode == 0 and out == "5|36\n", (out, err)
    finally:
        if holder.poll() is None:
            holder.kill()
            holder.wait()
    assert not wal.exists() and not shm.exists(), "the last close must remove both sidecars"
    output = run(*command, stdin="SELECT count(*), sum(n) FROM t; PRAGMA integrity_check;")
    assert output == "5|36\nok\n", output
    print("unix-excl sidecars: live C reader keeps Pion out, C stays locked out and never touches the SHM file, rows intact", flush=True)


def clock_tick_ns(path):
    """Step of the timestamps this file system gives to back-to-back writes."""
    stamps = set()
    start = time.monotonic_ns()
    with open(path, "wb", buffering=0) as out:
        while time.monotonic_ns() - start < 100_000_000:
            out.write(b"x")
            stamps.add(os.fstat(out.fileno()).st_mtime_ns)
    return 100_000_000 // len(stamps)


def check_process_lock_entry(oracle, exe, directory):
    """C commits in the clock tick of Pion's last read, just before Pion takes the process lock."""
    tick = clock_tick_ns(directory / "tick")
    for leave in ("crash", "clean close"):
        db = directory / f"process-lock-entry-{leave.split()[0]}.db"
        run(oracle, "-batch", "-bail", "-noheader", str(db),
            stdin="PRAGMA journal_mode=WAL; CREATE TABLE t(id INTEGER PRIMARY KEY, v INT); INSERT INTO t VALUES(1,0);")
        pion = subprocess.Popen([exe, "process-lock-entry", str(db), leave],
                                stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, bufsize=1)
        shell = None
        rounds = same = 0
        wrong = []

        def ask(proc, line):
            proc.stdin.write(line + "\n")
            proc.stdin.flush()
            return proc.stdout.readline().strip()

        try:
            deadline = time.monotonic() + 10
            # Only chase same-tick hits past 40 rounds on coarse timestamps (>= 3 ms); fine ticks cannot reliably collide.
            while rounds < 40 or (tick >= 3_000_000 and same < 5 and time.monotonic() < deadline):
                rounds += 1
                value = rounds * 1000
                shell = subprocess.Popen([oracle, "-batch", "-bail", "-noheader"],
                                         stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, bufsize=1)
                assert ask(shell, "SELECT 'warm';") == "warm"
                commit = f".open {db}\n.timeout 2000\nPRAGMA synchronous=OFF; UPDATE t SET v={value + 1} WHERE id=1;"
                if leave == "crash":
                    commit += " PRAGMA wal_checkpoint(TRUNCATE);"
                else:
                    commit += "\n.open :memory:\nSELECT 'closed';"
                # Start at the beginning of a tick, so both commits fit in it.
                with open(directory / "tick", "wb", buffering=0) as probe:
                    first = os.fstat(probe.fileno()).st_mtime_ns
                    while os.fstat(probe.fileno()).st_mtime_ns == first:
                        probe.write(b"x")
                assert ask(pion, str(value)) == str(value)
                assert pion.stdout.readline().strip() == "warm"
                before = db.stat().st_mtime_ns
                assert ask(shell, commit) == ("0|0|0" if leave == "crash" else "closed")
                hit = db.stat().st_mtime_ns == before
                same += hit
                if leave == "crash":
                    shell.kill()
                    shell.wait()
                    assert db.with_name(db.name + "-shm").exists(), "C did not leave its SHM file"
                else:
                    shell.communicate(timeout=10)
                    if os.name == "nt":
                        assert not db.with_name(db.name + "-wal").exists(), "C did not checkpoint and close"
                seen = ask(pion, "")
                after = pion.stdout.readline().strip()
                assert pion.stdout.readline().strip() == "closed"
                if (seen, after) != (str(value + 1), str(value + 101)):
                    wrong.append((rounds, hit, seen, after))
            pion.communicate(timeout=10)
            assert pion.returncode == 0
        finally:
            for proc in (pion, shell):
                if proc is not None and proc.poll() is None:
                    proc.kill()
                    proc.wait()
        assert not wrong, f"process lock entry after C {leave}: {len(wrong)}/{rounds} rounds stale ({same} in one tick), first {wrong[:3]}"
        # A file system with fine timestamps cannot hide a commit this way.
        assert same or tick < 3_000_000, f"C {leave}: no round of {rounds} hit one {tick} ns tick"
        assert run(oracle, "-batch", "-bail", "-noheader", str(db), stdin="PRAGMA integrity_check;") == "ok\n"
        print(f"process lock entry after C {leave}: {rounds} rounds, {same} within one {tick / 1e6:.3f} ms clock tick, no stale read or lost update", flush=True)


def check_wal_peer_same_page_update(oracle, exe, directory):
    """Pion warms clean_pages via SELECT, external C updates same page + checkpoints, then Pion updates sibling row."""
    cases = 0
    for cache_label, cache_pragma in (("default", ""), ("cache64", "PRAGMA cache_size=64;")):
        for page_size in (512, 4096, 65536):
            for ckpt_mode in ("truncate", "close-autockpt"):
                tag = f"{cache_label}-p{page_size}-{ckpt_mode}"
                db = str(directory / f"peer-upd-{tag}.db")
                ready = directory / f"peer-upd-{tag}.ready"
                release = directory / f"peer-upd-{tag}.release"
                run(
                    oracle, "-batch", "-bail", "-noheader", db,
                    stdin=(
                        f"PRAGMA page_size={page_size}; PRAGMA journal_mode=WAL; "
                        "CREATE TABLE t(id INTEGER PRIMARY KEY, v INTEGER); "
                        "INSERT INTO t VALUES(1, 10), (2, 20);"
                    ),
                )
                proc = subprocess.Popen(
                    [exe, "wal-peer-read-then-update", db, cache_pragma, str(ready), str(release)],
                    stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
                )
                try:
                    deadline = time.monotonic() + 10.0
                    while not ready.exists() and time.monotonic() < deadline:
                        time.sleep(0.01)
                    assert ready.exists(), f"{tag}: Pion did not signal ready"
                    c_sql = "UPDATE t SET v = 11 WHERE id = 1;"
                    if ckpt_mode == "truncate":
                        c_sql += " PRAGMA wal_checkpoint(TRUNCATE);"
                    run(oracle, "-batch", "-bail", "-noheader", db, stdin=c_sql)
                    release.write_text("go\n")
                    out, err = proc.communicate(timeout=15)
                    assert proc.returncode == 0 and out.strip() == "10", (tag, proc.returncode, out, err)
                finally:
                    if proc.poll() is None:
                        proc.kill()
                        proc.wait()
                got = run(
                    oracle, "-batch", "-bail", "-noheader", db,
                    stdin="PRAGMA integrity_check; SELECT id, v FROM t ORDER BY id;",
                )
                assert got == "ok\n1|11\n2|21\n", f"{tag}: lost C update or corrupt: {got!r}"
                cases += 1
    print(f"WAL peer same-page update after C checkpoint/truncate: {cases}/12 preserved (11, 21) and integrity_check=ok", flush=True)


def check_wal_cross_process_idle_close(oracle, exe, directory):
    """Cross-process Pion idle connections (rw, rw+ro, pure OPEN_READONLY) must prevent peer close() from unlinking -wal."""
    for scenario, mode, init_sql, after_query, after_exec, expected_after, expected_final, needs_final_rw_close in (
        (
            "write-read-idle",
            "rw",
            "UPDATE t SET v = 10 WHERE id = 1; SELECT v FROM t WHERE id = 1;",
            "SELECT v FROM t WHERE id = 1;",
            "UPDATE t SET v = 12 WHERE id = 1;",
            "11\n",
            "ok\n12\n",
            False,
        ),
        (
            "readonly-query-idle",
            "rw",
            "SELECT v FROM t WHERE id = 1;",
            "SELECT v FROM t WHERE id = 1;",
            "",
            "11\n",
            "ok\n11\n",
            False,
        ),
        (
            "rw-plus-ro-idle",
            "rw+ro",
            "SELECT v FROM t WHERE id = 1;",
            "SELECT v FROM t WHERE id = 1;",
            "",
            "11\n11\n",
            "ok\n11\n",
            False,
        ),
        (
            "pure-open-readonly-idle",
            "ro",
            "SELECT v FROM t WHERE id = 1;",
            "SELECT v FROM t WHERE id = 1;",
            "",
            "11\n",
            "ok\n11\n",
            True,
        ),
    ):
        sub_dir = directory / f"idle-close-{scenario}"
        sub_dir.mkdir()
        db = str(sub_dir / "peer.db")
        ready = directory / f"idle-close-{scenario}.ready"
        release = directory / f"idle-close-{scenario}.release"
        run(
            oracle, "-batch", "-bail", "-noheader", db,
            stdin="PRAGMA journal_mode=WAL; CREATE TABLE t(id INTEGER PRIMARY KEY, v INT); INSERT INTO t VALUES(1, 10);",
        )
        holder = subprocess.Popen(
            [exe, "wal-idle-holder", db, mode, init_sql, after_query, after_exec, str(ready), str(release)],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        try:
            deadline = time.monotonic() + 10.0
            while not ready.exists() and time.monotonic() < deadline:
                time.sleep(0.01)
            assert ready.exists(), f"{scenario}: holder did not become ready"
            # Process B updates and closes while Process A is open and idle.
            out_b = run(exe, "apply", db, "UPDATE t SET v = 11 WHERE id = 1;")
            assert out_b == "ok\n", f"{scenario}: writer B failed: {out_b!r}"
            assert pathlib.Path(db + "-wal").exists(), f"{scenario}: -wal was unlinked while cross-process Pion peer was idle"
            release.write_text("go\n")
            out_a, err_a = holder.communicate(timeout=15)
            assert holder.returncode == 0 and out_a == expected_after, (scenario, holder.returncode, out_a, err_a)
        finally:
            if holder.poll() is None:
                holder.kill()
                holder.wait()
        if needs_final_rw_close:
            # OPEN_READONLY does not unlink -wal on close (matching C SQLite 3.55.0);
            # a subsequent last writable close() cleans up -wal and -shm.
            out_c = run(exe, "apply", db, "SELECT v FROM t WHERE id = 1;")
            assert out_c == "ok\n", f"{scenario}: final rw close failed: {out_c!r}"
        # After the last writable Pion connection closes, -wal and -shm must be unlinked.
        assert not pathlib.Path(db + "-wal").exists(), f"{scenario}: -wal remained after last connection closed"
        assert not pathlib.Path(db + "-shm").exists(), f"{scenario}: -shm remained after last connection closed"
        assert [p.name for p in sub_dir.iterdir()] == ["peer.db"], f"{scenario}: leftover files: {[p.name for p in sub_dir.iterdir()]}"
        got = run(
            oracle, "-readonly", "-batch", "-bail", "-noheader", f"file:{db}?immutable=1",
            stdin="PRAGMA integrity_check; SELECT v FROM t WHERE id = 1;",
        )
        assert got == expected_final, f"{scenario}: C SQLite 3.55.0 readonly check failed: {got!r}"
        os.remove(db)
        os.rmdir(sub_dir)
    print("WAL cross-process idle close: rw, rw+ro, and pure OPEN_READONLY preserved -wal until last close(), then unlinked and rmdir ok", flush=True)


def check_fd_reuse_under_nofile_64(oracle, exe, directory):
    """Resident 1 connection + 128 sequential open/close short connections (WAL/DELETE x rw/ro) must succeed under NOFILE=64."""
    def limit_nofile():
        resource.setrlimit(resource.RLIMIT_NOFILE, (64, 64))

    cases = 0
    for jmode in ("WAL", "DELETE"):
        db = str(directory / f"fd-reuse-{jmode.lower()}.db")
        run(
            oracle, "-batch", "-bail", "-noheader", db,
            stdin=f"PRAGMA journal_mode={jmode}; CREATE TABLE t(id INTEGER PRIMARY KEY, v INT); INSERT INTO t VALUES(1, 42);",
        )
        for resident_mode in ("rw", "ro"):
            for short_mode in ("rw", "ro"):
                proc = subprocess.run(
                    [exe, "fd-reuse-stress", db, resident_mode, short_mode, "128"],
                    capture_output=True, text=True, check=True, preexec_fn=limit_nofile,
                )
                assert proc.stdout == "OK:128\n", (jmode, resident_mode, short_mode, proc.stdout, proc.stderr)
                cases += 1
    print(f"FD reuse pool under NOFILE=64: {cases}/8 combinations (WAL/DELETE x rw/ro x 128 sequential open/close) passed", flush=True)


def check_wal_three_process_same_jiffy_rounds(oracle, exe, directory):
    """3-process (C synchronous=OFF + resident Pion reader + resident Pion writer) 10 consecutive rounds."""
    rounds = 10
    total_rounds = 0
    for ckpt_mode in ("delete", "truncate", "close-autockpt"):
        db = str(directory / f"jiffy-{ckpt_mode}.db")
        r_pref = str(directory / f"jiffy-{ckpt_mode}-reader")
        w_pref = str(directory / f"jiffy-{ckpt_mode}-writer")
        jmode = "DELETE" if ckpt_mode == "delete" else "WAL"
        run(
            oracle, "-batch", "-bail", "-noheader", db,
            stdin=(
                f"PRAGMA page_size=4096; PRAGMA journal_mode={jmode}; PRAGMA synchronous=OFF; "
                "CREATE TABLE t(id INTEGER PRIMARY KEY, v INTEGER); "
                "INSERT INTO t VALUES(1, 10), (2, 20);"
            ),
        )
        reader = subprocess.Popen(
            [exe, "wal-peer-loop", db, "reader", str(rounds), r_pref],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        writer = None
        try:
            r_ready = pathlib.Path(r_pref + ".ready")
            deadline = time.monotonic() + 10.0
            while not r_ready.exists() and time.monotonic() < deadline:
                time.sleep(0.005)
            assert r_ready.exists(), f"{ckpt_mode}: reader did not become ready (rc={reader.poll()})"
            writer = subprocess.Popen(
                [exe, "wal-peer-loop", db, "writer", str(rounds), w_pref],
                stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
            )
            w_ready = pathlib.Path(w_pref + ".ready")
            deadline = time.monotonic() + 10.0
            while not w_ready.exists() and time.monotonic() < deadline:
                time.sleep(0.005)
            assert w_ready.exists(), f"{ckpt_mode}: writer did not become ready (rc={writer.poll()})"
            prev_dv = 1
            for r in range(rounds):
                c_val = 100 + r
                w_val = 200 + r
                c_sql = f"PRAGMA synchronous=OFF; UPDATE t SET v = {c_val} WHERE id = 1;"
                if ckpt_mode == "truncate":
                    c_sql += " PRAGMA wal_checkpoint(TRUNCATE);"
                run(oracle, "-batch", "-bail", "-noheader", db, stdin=c_sql)

                # Resident Pion reader must see c_val (zero stale reads) and advance PRAGMA data_version
                pathlib.Path(f"{r_pref}.go.{r}").write_text("go\n")
                r_done = pathlib.Path(f"{r_pref}.done.{r}")
                deadline = time.monotonic() + 10.0
                while not r_done.exists() and time.monotonic() < deadline:
                    time.sleep(0.002)
                assert r_done.exists(), f"{ckpt_mode} round {r}: reader timed out"
                seen = r_done.read_text().strip()
                parts = [int(x) for x in seen.split("|")]
                assert len(parts) == 4, (ckpt_mode, r, seen)
                seen_v1, _seen_v2, dv1, dv2 = parts
                assert seen_v1 == c_val, f"{ckpt_mode} round {r}: stale read by Pion reader: got {seen!r}, expected v1={c_val}"
                if ckpt_mode == "delete":
                    assert dv1 > prev_dv, f"{ckpt_mode} round {r}: PRAGMA data_version did not advance ({prev_dv} -> {dv1})"
                else:
                    assert dv1 >= prev_dv, f"{ckpt_mode} round {r}: PRAGMA data_version regressed ({prev_dv} -> {dv1})"
                assert dv2 == dv1, f"{ckpt_mode} round {r}: idle PRAGMA data_version drifted ({dv1} -> {dv2})"
                prev_dv = dv1

                # Resident Pion writer updates sibling row id=2 on the same page
                pathlib.Path(f"{w_pref}.go.{r}").write_text("go\n")
                w_done = pathlib.Path(f"{w_pref}.done.{r}")
                deadline = time.monotonic() + 10.0
                while not w_done.exists() and time.monotonic() < deadline:
                    time.sleep(0.002)
                assert w_done.exists(), f"{ckpt_mode} round {r}: writer timed out"

                # Independent C reopen verifies zero lost writes + integrity_check=ok
                got = run(
                    oracle, "-batch", "-bail", "-noheader", db,
                    stdin="PRAGMA integrity_check; SELECT id, v FROM t ORDER BY id;",
                )
                expected = f"ok\n1|{c_val}\n2|{w_val}\n"
                assert got == expected, f"{ckpt_mode} round {r}: lost write or corrupt: got {got!r}, expected {expected!r}"
                total_rounds += 1
            pathlib.Path(f"{r_pref}.stop").write_text("stop\n")
            pathlib.Path(f"{w_pref}.stop").write_text("stop\n")
            for proc, name in ((reader, "reader"), (writer, "writer")):
                out, err = proc.communicate(timeout=15)
                assert proc.returncode == 0 and out.strip() == "OK", (ckpt_mode, name, proc.returncode, out, err)
        finally:
            for proc in (reader, writer):
                if proc is not None and proc.poll() is None:
                    proc.kill()
                    proc.wait()
    print(f"3-process same-jiffy DELETE+WAL rounds (C synchronous=OFF + resident Pion reader/writer): {total_rounds}/{rounds * 3} zero stale reads, zero lost writes, data_version advanced, integrity_check=ok", flush=True)


def check_large_wal_same_tick_data_version(oracle, exe, directory):
    """Verify >16 MiB WAL DB advances PRAGMA data_version in O(1) on external C WAL writes."""
    db = str(directory / "large18-wal.db")
    r_pref = str(directory / "large18-reader")
    run(
        oracle, "-batch", "-bail", "-noheader", db,
        stdin=(
            "PRAGMA page_size=4096; PRAGMA journal_mode=WAL; PRAGMA synchronous=OFF; "
            "CREATE TABLE t(id INTEGER PRIMARY KEY, v INTEGER); "
            "INSERT INTO t VALUES(1, 10), (2, 20); "
            "CREATE TABLE pad(b BLOB); "
            "WITH RECURSIVE cnt(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM cnt WHERE x < 225) "
            "INSERT INTO pad SELECT zeroblob(80000) FROM cnt; "
            "PRAGMA wal_checkpoint(TRUNCATE);"
        ),
    )
    db_size = pathlib.Path(db).stat().st_size
    assert db_size > 16 * 1024 * 1024, f"expected >16 MiB DB, got {db_size}"
    rounds = 20
    reader = subprocess.Popen(
        [exe, "wal-peer-loop", db, "reader", str(rounds), r_pref],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    try:
        r_ready = pathlib.Path(r_pref + ".ready")
        deadline = time.monotonic() + 10.0
        while not r_ready.exists() and time.monotonic() < deadline:
            time.sleep(0.005)
        assert r_ready.exists(), f"large18 reader did not become ready (rc={reader.poll()})"
        prev_dv = 1
        for r in range(rounds):
            c_val = 500 + r
            run(
                oracle, "-batch", "-bail", "-noheader", db,
                stdin=(
                    ".dbconfig no_ckpt_on_close on\n"
                    f"PRAGMA synchronous=OFF; UPDATE t SET v = {c_val} WHERE id = 1;\n"
                ),
            )
            pathlib.Path(f"{r_pref}.go.{r}").write_text("go\n")
            r_done = pathlib.Path(f"{r_pref}.done.{r}")
            deadline = time.monotonic() + 10.0
            while not r_done.exists() and time.monotonic() < deadline:
                time.sleep(0.002)
            assert r_done.exists(), f"large18 round {r}: reader timed out"
            seen = r_done.read_text().strip()
            parts = [int(x) for x in seen.split("|")]
            assert len(parts) == 4, (r, seen)
            seen_v1, _seen_v2, dv1, dv2 = parts
            assert seen_v1 == c_val, f"large18 round {r}: stale read {seen_v1} != {c_val}"
            assert dv1 > prev_dv, f"large18 round {r}: PRAGMA data_version did not advance ({prev_dv} -> {dv1})"
            assert dv2 == dv1, f"large18 round {r}: idle PRAGMA data_version drifted ({dv1} -> {dv2})"
            prev_dv = dv1
        pathlib.Path(f"{r_pref}.stop").write_text("stop\n")
        out, err = reader.communicate(timeout=15)
        assert reader.returncode == 0 and out.strip() == "OK", (reader.returncode, out, err)
    finally:
        if reader.poll() is None:
            reader.kill()
            reader.wait()
    print(f">16 MiB WAL ({db_size // (1024 * 1024)} MiB) external C WAL writes: {rounds}/{rounds} data_version advanced, zero stale reads", flush=True)


def check_without_rowid(oracle, exe, directory):
    fixtures = [
        ("integer-primary", "CREATE TABLE t(a INTEGER PRIMARY KEY, b TEXT UNIQUE) WITHOUT ROWID;",
         "INSERT INTO t VALUES(3,'three'),(1,'one'),(2,'two');"),
        ("inline-integer-desc", "CREATE TABLE t(a INTEGER PRIMARY KEY DESC, b TEXT UNIQUE) WITHOUT ROWID;",
         "INSERT INTO t VALUES(3,'three'),(1,'one'),(2,'two');"),
        ("table-integer-desc", "CREATE TABLE t(a INTEGER, b TEXT UNIQUE, PRIMARY KEY(a COLLATE NOCASE DESC)) WITHOUT ROWID;",
         "INSERT INTO t VALUES(3,'three'),(1,'one'),(2,'two'),('K','upper'),('k','lower');"),
        ("repeated-primary", "CREATE TABLE t(a TEXT, b TEXT, PRIMARY KEY(a DESC, a ASC)) WITHOUT ROWID;",
         "INSERT INTO t VALUES('K','payload'),('K2','other'),('K3','extra');"),
        ("repeated-distinct-collation", "CREATE TABLE t(a TEXT,b TEXT,PRIMARY KEY(a COLLATE NOCASE DESC,a ASC)) WITHOUT ROWID;",
         "INSERT INTO t VALUES('K','upper'),('k','lower'),('M','other');"),
        ("unique-direction", "CREATE TABLE t(a TEXT PRIMARY KEY DESC,b TEXT UNIQUE,c) WITHOUT ROWID; CREATE INDEX i ON t(c);",
         "INSERT INTO t VALUES('a',NULL,0),('c',NULL,0),('b',NULL,0),('d','other',1);"),
    ]
    row_query = "SELECT typeof(a), a, typeof(b), b FROM t ORDER BY a COLLATE BINARY;"
    inspect = (
        "PRAGMA integrity_check; "
        "SELECT name,origin FROM pragma_index_list('t') ORDER BY name; "
        "SELECT l.name,seqno,cid,x.name,x.desc,x.coll,x.key FROM pragma_index_list('t') AS l "
        "JOIN pragma_index_xinfo(l.name) AS x ORDER BY l.name,x.seqno; "
        "PRAGMA index_xinfo(t);"
    )
    first_update = "UPDATE t SET b='changed' WHERE a=(SELECT min(a) FROM t);"
    last_update = "DELETE FROM t WHERE a=(SELECT max(a) FROM t);"
    for label, schema, seed in fixtures:
        reference = str(directory / (label + "-reference.db"))

        def c(path, sql):
            return run(oracle, "-batch", "-bail", "-noheader", path, stdin=sql)

        c(reference, schema + seed + first_update + last_update)
        expected_rows = c(reference, row_query)
        expected_metadata = c(reference, inspect)
        assert expected_metadata.startswith("ok\n"), (label, expected_metadata)
        for creator in ("c", "pion"):
            path = str(directory / (label + "-" + creator + ".db"))
            if creator == "c":
                c(path, schema + seed)
                assert run(exe, "apply", path, first_update) == "ok\n"
            else:
                assert run(exe, "apply", path, schema + seed + first_update) == "ok\n"
            assert c(path, inspect) == expected_metadata, (label, creator, c(path, inspect), expected_metadata)
            c(path, last_update)
            assert c(path, row_query) == expected_rows, (label, creator, c(path, row_query), expected_rows)
            assert run(exe, "apply", path, "", row_query) == "ok\n" + expected_rows, (label, creator)
        print(f"WITHOUT ROWID {label}: both creators, cross-engine writes, index_xinfo and integrity agree", flush=True)


def check_create_table_as(oracle, exe, directory):
    schema = (
        "CREATE TABLE t(id INTEGER PRIMARY KEY, a INT, b TEXT, \"c d\" REAL); INSERT INTO t VALUES(1,2,'x',4.0),(2,NULL,'7',1.5);"
        "CREATE TABLE literals AS SELECT NULL, 1.5, x'00', true;"
        "CREATE TABLE \"a b\" AS SELECT a+2, abs(a), 'k'||a, a, a, rowid FROM t;"
        "CREATE TABLE \"select\" AS SELECT 1 AS \"f(1)\", 2 AS \"q\"\"q\", 3 AS \"group\", 4 AS \"é\";"
        "CREATE TABLE joined AS SELECT * FROM t JOIN t AS s USING(id);"
        "CREATE TABLE compound AS SELECT CAST(a AS REAL) AS n FROM t UNION ALL SELECT 'z' UNION ALL SELECT \"c d\" FROM t;"
    )
    queries = [
        "SELECT name, sql FROM sqlite_schema ORDER BY rowid;",
        "SELECT * FROM \"a b\";",
        "SELECT \"f(1)\", \"q\"\"q\" FROM \"select\";",
        "SELECT count(*) FROM joined;",
        "SELECT typeof(n), n FROM compound;",
    ]
    inspect = "PRAGMA integrity_check; " + " ".join(queries)

    def c(path, sql):
        return run(oracle, "-batch", "-bail", "-noheader", path, stdin=sql)

    reference, path = str(directory / "ctas-c.db"), str(directory / "ctas-pion.db")
    c(reference, schema)
    assert run(exe, "apply", path, schema) == "ok\n"
    expected = c(reference, inspect)
    assert expected.startswith("ok\n"), expected
    assert c(path, inspect) == expected, (c(path, inspect), expected)
    for query in queries:
        want = "ok\n" + c(reference, query)
        assert run(exe, "apply", reference, "", query) == want, (query, reference)
        assert run(exe, "apply", path, "", query) == want, (query, path)
    print("CREATE TABLE AS SELECT: C and Pion open each other's tables with identical schema text and rows", flush=True)


def check_conditional_correlated_ranges(oracle, exe, directory):
    schema = """
        CREATE TABLE reading(id INTEGER PRIMARY KEY, n INTEGER CHECK(iif(n<10,1,0)));
        CREATE INDEX magnitude ON reading(IF(n>0,n,0));
        CREATE TABLE audit(old_n,new_n);
        CREATE TRIGGER changed AFTER UPDATE ON reading
          WHEN iif(NEW.n<>OLD.n,1,raise(ABORT,'unexpected update'))
          BEGIN
            INSERT INTO audit VALUES (IF(OLD.n<NEW.n,OLD.n,raise(ABORT,'unexpected OLD')),
              iif(NEW.n>OLD.n,NEW.n,raise(ABORT,'unexpected NEW')));
          END;
        INSERT INTO reading VALUES (1,2),(2,0);
        UPDATE reading SET n=iif(n>0,n+1,json('bad')) WHERE IF(n>0,1,0);
        INSERT INTO reading VALUES (1,1)
          ON CONFLICT(id) DO UPDATE SET n=IF(excluded.n>0,reading.n+excluded.n,json('bad'));
        CREATE TABLE pk(k TEXT,n INTEGER,PRIMARY KEY(k,n)) WITHOUT ROWID;
        CREATE TABLE keys(k TEXT,n INTEGER);
        CREATE INDEX ix ON keys(k,n);
        INSERT INTO pk VALUES ('x',-1),('x',0),('x',1),('x',2),('x',2.5),('x',3),('x','a'),
          ('x',9007199254740992),('x',9007199254740993),('y',100);
        INSERT INTO keys SELECT * FROM pk;
        INSERT INTO keys VALUES ('x',NULL);
        CREATE TABLE limits(k TEXT, lo, hi);
        INSERT INTO limits VALUES ('x','2',2.5),('x',NULL,NULL),('x','a','a'),
          ('x',9007199254740992.0,9007199254740993),('y',-1,101);
    """
    sources = """json_each('[["x",1],["x",-1],["x",null],["y",100],["x","bad"],["x",2.5]]') j"""
    queries = [
        "SELECT iif(0,json('bad'),42), IF(1,42,(SELECT json('bad'))),"
        " iif(NULL,0), IF(0,1,'0',2,'-0.25x',3,json('bad')), subtype(iif(1,json('[]'),0));",
        "SELECT id,n FROM reading WHERE IF(n>0,n,0)=4;",
        "SELECT id,n FROM reading WHERE iif(n=0,0,n>0,1,json('bad')) ORDER BY id;",
        "SELECT old_n,new_n FROM audit ORDER BY rowid;",
    ]
    for table, hint in (("pk", ""), ("keys", "INDEXED BY ix")):
        queries.extend([
            f"SELECT j.key, (SELECT count(*) FROM {table} p {hint}"
            f" WHERE p.k=j.value->>0 AND p.n {op} (j.value->>1)-1) FROM {sources} ORDER BY j.key;"
            for op in ("<", "<=", ">", ">=")
        ])
        queries.append(
            f"SELECT l.rowid, (SELECT count(*) FROM {table} p {hint} WHERE p.k=l.k"
            " AND p.n BETWEEN iif(l.lo IS NOT NULL,l.lo) AND l.hi) FROM limits l ORDER BY l.rowid;"
        )

    c_db = str(directory / "conditional-c.db")
    pion_db = str(directory / "conditional-pion.db")
    run(oracle, "-batch", "-bail", c_db, stdin=schema)
    assert run(exe, "apply", pion_db, schema) == "ok\n"
    for query in queries:
        expected = run(oracle, "-batch", "-bail", "-noheader", c_db, stdin=query)
        actual = run(exe, "apply", pion_db, "", query)
        assert actual == "ok\n" + expected, (query, actual, expected)
    print(f"Conditional functions and correlated ranges: {len(queries)} queries agree", flush=True)


def check_virtual_schema(oracle, exe, directory):
    path = str(directory / "virtual-schema.db")

    def c(sql):
        return run(oracle, "-batch", "-bail", "-noheader", path, stdin=sql)

    c(
        "CREATE VIRTUAL TABLE docs USING fts5(body);"
        "CREATE VIRTUAL TABLE boxes USING rtree(id,lo,hi);"
        "INSERT INTO docs VALUES('alpha'); INSERT INTO boxes VALUES(1,0,1);"
        "CREATE TABLE data(value); INSERT INTO data VALUES(10);"
    )
    original = pathlib.Path(path).read_bytes()
    assert run(
        exe, "apply", path,
        "CREATE TABLE IF NOT EXISTS docs(x); CREATE VIRTUAL TABLE IF NOT EXISTS docs USING fts5(body);",
    ) == "ok\n"
    duplicate_virtual = subprocess.run(
        [exe, "apply", path, "CREATE VIRTUAL TABLE docs USING fts5(body)"], capture_output=True, text=True,
    )
    assert duplicate_virtual.returncode != 0 and "table docs already exists" in duplicate_virtual.stderr, duplicate_virtual.stderr
    assert pathlib.Path(path).read_bytes() == original
    assert run(
        exe, "apply", path,
        "UPDATE data SET value=20; CREATE TABLE ordinary_added(value); INSERT INTO ordinary_added VALUES(30);",
        "SELECT value FROM data;",
    ) == "ok\n20\n"
    duplicate = subprocess.run([exe, "apply", path, "CREATE TABLE docs(body)"], capture_output=True, text=True)
    assert duplicate.returncode != 0 and "already exists" in duplicate.stderr, duplicate.stderr
    assert c(
        "PRAGMA integrity_check; SELECT value FROM data; SELECT value FROM ordinary_added;"
        "SELECT body FROM docs WHERE docs MATCH 'alpha'; SELECT id FROM boxes;"
    ) == "ok\n20\n30\nalpha\n1\n"
    print("C virtual schema: Pion updates ordinary rows and preserves FTS5/R-Tree contents", flush=True)


def check_cross_process_locking(oracle, exe, directory):
    """Real cross-process mutual exclusion between pinned C SQLite 3.55.0 and Pion."""
    for mode in ("delete", "wal"):
        db = str(directory / f"xproc-{mode}.db")
        ready = directory / f"xproc-{mode}.ready"
        release = directory / f"xproc-{mode}.release"

        def c_run(sql, timeout_ms=0):
            return subprocess.run(
                [oracle, "-batch", "-bail", "-noheader", "-cmd", f".timeout {timeout_ms}", db],
                input=f"{sql}\n",
                text=True, capture_output=True,
            )

        init = c_run(f"PRAGMA journal_mode={mode}; CREATE TABLE t(id INTEGER PRIMARY KEY, who TEXT, val INTEGER);", 5000)
        assert init.returncode == 0, init.stderr

        # Direction 1: Pion holds write transaction -> C SQLite 3.55.0 must get SQLITE_BUSY.
        pion_holder = subprocess.Popen(
            [exe, "hold-tx", db, "INSERT INTO t VALUES(1, 'pion', 1);", str(ready), str(release)],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        deadline = time.monotonic() + 10.0
        while not ready.exists():
            assert time.monotonic() < deadline, f"Pion hold-tx ready timeout ({mode})"
            time.sleep(0.005)
        c_try = c_run("INSERT INTO t VALUES(999, 'c', 999);", 0)
        assert c_try.returncode != 0 and ("locked" in c_try.stderr.lower() or "busy" in c_try.stderr.lower()), (mode, c_try.returncode, c_try.stderr)
        if mode == "wal":
            c_read = c_run("SELECT count(*) FROM t;", 0)
            if os.name != "nt":
                assert c_read.returncode == 0 and c_read.stdout.strip() == "0", (
                    mode, c_read.returncode, c_read.stdout, c_read.stderr
                )
            else:
                assert c_read.returncode != 0 and (
                    "locked" in c_read.stderr.lower() or "busy" in c_read.stderr.lower()
                ), (mode, c_read.returncode, c_read.stderr)
        release.write_text("go\n")
        p_out, p_err = pion_holder.communicate(timeout=10)
        assert pion_holder.returncode == 0 and "COMMITTED" in p_out, (p_out, p_err)
        ready.unlink(missing_ok=True)
        release.unlink(missing_ok=True)

        # Direction 2: C SQLite 3.55.0 holds write transaction -> Pion must get SQLITE_BUSY.
        c_holder = subprocess.Popen(
            [oracle, "-batch", "-bail", "-noheader", "-cmd", ".timeout 5000", db],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, bufsize=1,
        )
        try:
            assert c_holder.stdin is not None and c_holder.stdout is not None
            c_holder.stdin.write("BEGIN IMMEDIATE;\nINSERT INTO t VALUES(2, 'c', 2);\nSELECT 'C_LOCKED';\n")
            c_holder.stdin.flush()
            line = c_holder.stdout.readline().strip()
            assert line == "C_LOCKED", f"C holder failed to lock ({mode}): {line}"
            p_try = subprocess.run([exe, "try-exec", db, "0", "INSERT INTO t VALUES(998, 'pion', 998);"], capture_output=True, text=True)
            assert p_try.returncode == 5 and "BUSY" in p_try.stdout, (mode, p_try.returncode, p_try.stdout, p_try.stderr)
            if mode == "wal":
                p_read = subprocess.run([exe, "try-exec", db, "0", "SELECT count(*) FROM t;"], capture_output=True, text=True)
                if os.name != "nt":
                    assert p_read.returncode == 0 and "OK" in p_read.stdout, (mode, p_read.returncode, p_read.stdout, p_read.stderr)
                else:
                    assert p_read.returncode == 5 and "BUSY" in p_read.stdout, (mode, p_read.returncode, p_read.stdout, p_read.stderr)
            c_holder.stdin.write("COMMIT;\n.quit\n")
            c_holder.stdin.flush()
            c_out, c_err = c_holder.communicate(timeout=10)
            assert c_holder.returncode == 0, (c_out, c_err)
        finally:
            if c_holder.poll() is None:
                c_holder.terminate()
                c_holder.wait(timeout=5)

        # Concurrent 500 cross-process writes (250 Pion + 250 C SQLite 3.55.0) on the same DB.
        per_side = 250
        c_busy = [0]
        c_err_box = []

        def c_worker():
            for i in range(per_side):
                row_id = 1000 + i
                while True:
                    res = c_run(f"INSERT INTO t(id, who, val) VALUES({row_id}, 'c', {row_id});", 200)
                    if res.returncode == 0:
                        break
                    if "locked" in res.stderr.lower() or "busy" in res.stderr.lower():
                        c_busy[0] += 1
                        time.sleep(0.002)
                        continue
                    c_err_box.append(res.stderr)
                    return

        t = threading.Thread(target=c_worker)
        t.start()
        try:
            pion_worker = subprocess.run(
                [exe, "interleave-worker", db, "10", str(per_side), "200"],
                capture_output=True, text=True, check=True,
            )
        finally:
            t.join(timeout=300)
        assert not t.is_alive(), f"C worker timed out ({mode})"
        assert not c_err_box, c_err_box

        expected_count = 2 + per_side * 2
        expected_sum = 3 + sum(range(10, 10 + per_side)) + sum(range(1000, 1000 + per_side))
        c_verify = c_run("PRAGMA integrity_check; SELECT count(*), sum(val) FROM t;", 5000)
        assert c_verify.returncode == 0 and c_verify.stdout == f"ok\n{expected_count}|{expected_sum}\n", (mode, c_verify.stdout, c_verify.stderr)
        p_verify = run(exe, "apply", db, "", "SELECT count(*), sum(val) FROM t;")
        assert p_verify == f"ok\n{expected_count}|{expected_sum}\n", (mode, p_verify)
        print(
            f"cross-process {mode}: 2-way SQLITE_BUSY verified + {per_side*2} concurrent writes "
            f"(pion={pion_worker.stdout.strip()}, c_busy={c_busy[0]}), both engines integrity_check=ok",
            flush=True,
        )


PENDING_BYTE, RESERVED_BYTE, SHARED_FIRST = 0x40000000, 0x40000001, 0x40000002
OPEN_BYTE = 0x40000200  # Pion only: the file is open
HOT_SUM = "SELECT sum(a) FROM t"


class Session:
    """One connection: a Pion process or the C shell. Every request gets one reply line."""

    def __init__(self, engine, tool, db, timeout_ms=0, limit=None):
        self.c = engine == "C"
        command = [tool, "-batch", "-noheader", "-cmd", f".timeout {timeout_ms}", str(db)] if self.c else [tool, "session", str(db), str(timeout_ms)]

        def set_limit():
            # Past the limit a write fails with EFBIG, or kills the process under SIGXFSZ.
            size, kill = limit
            signal.signal(signal.SIGXFSZ, signal.SIG_DFL if kill else signal.SIG_IGN)
            resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
            resource.setrlimit(resource.RLIMIT_FSIZE, (size, size))

        self.proc = subprocess.Popen(
            command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            text=True, bufsize=1, preexec_fn=set_limit if limit else None, restore_signals=False,
        )
        # The C shell opens its connection now and touches the file at the first statement.
        self.opened = "open" if self.c else self.proc.stdout.readline().strip()

    def send(self, sql):
        if self.opened == "open":
            self.proc.stdin.write(sql + (";\n.print done\n" if self.c else "\n"))
            self.proc.stdin.flush()

    def reply(self):
        if self.opened != "open":
            return self.opened
        if not self.c:
            return self.proc.stdout.readline().strip()
        lines = []
        while True:
            line = self.proc.stdout.readline()
            if line in ("", "done\n"):
                break
            lines.append(line.strip())
        text = " ".join(lines)
        if "database is locked" in text:
            return "BUSY"
        return text or "OK"

    def ask(self, sql):
        self.send(sql)
        return self.reply()

    def kill(self):
        if self.proc.poll() is None:
            self.proc.kill()
        self.proc.communicate()


def locked_by_other(fd, byte):
    query = struct.pack("hhqqi4x", fcntl.F_WRLCK, os.SEEK_SET, byte, 1, 0)
    return struct.unpack("hhqqi4x", fcntl.fcntl(fd, fcntl.F_GETLK, query))[0] != fcntl.F_UNLCK


# Where the writer dies. "limit" stops the commit at a write to the main file.
CRASH_POINTS = {
    "synced header not published": ("C", "FULL", "UPDATE t SET a=1 WHERE rowid<=50", None),
    "header published, main file untouched": ("C", "OFF", "UPDATE t SET a=1 WHERE rowid<=50", None),
    "after a cache spill": ("C", "FULL", "UPDATE t SET a=1", None),
    "inside a C commit": ("C", "FULL", "UPDATE t SET a=1 WHERE rowid<=50 OR rowid>2950", 400_000),
    "inside a Pion commit": ("Pion", "FULL", "UPDATE t SET a=1 WHERE rowid<=50 OR rowid>2950", 400_000),
}


def check_hot_journal_lock_order(oracle, exe, directory):
    """RESERVED must never cover a journal that still needs rollback (pager.c, sqlite3PagerSharedLock)."""
    if sys.platform != "linux":
        print("hot journal lock order: needs Linux struct flock, skipped", flush=True)
        return
    tools = {"C": oracle, "Pion": exe}
    serial = itertools.count()

    def fresh():
        db = directory / f"hot-{next(serial)}.db"
        run(oracle, "-batch", "-bail", str(db), stdin=(
            "CREATE TABLE t(a INT, pad); WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<3000) "
            "INSERT INTO t SELECT 0, zeroblob(200) FROM n;"
        ))
        return db, db.with_name(db.name + "-journal")

    def crash(db, point):
        engine, sync, sql, limit = CRASH_POINTS[point]
        before = db.read_bytes()
        writer = Session(engine, tools[engine], db, limit=limit and (limit, True))
        try:
            cache = 5 if point == "after a cache spill" else 2000
            for step in (f"PRAGMA synchronous={sync}", f"PRAGMA cache_size={cache}", "BEGIN IMMEDIATE", sql):
                assert "rror" not in writer.ask(step), (point, step)
            if limit:
                writer.ask("COMMIT")
                assert writer.proc.wait(timeout=10) == -signal.SIGXFSZ, (point, writer.proc.returncode)
        finally:
            writer.kill()
        changed = db.read_bytes() != before
        assert changed == (point not in list(CRASH_POINTS)[:2]), (point, changed)

    # Every crash point, engine and way in, with nobody else around.
    for point in CRASH_POINTS:
        for trigger in ("open", "query", "BEGIN IMMEDIATE"):
            seen = {}
            for engine in tools:
                db, journal = fresh()
                early = Session(engine, tools[engine], db) if trigger != "open" else None
                if early:
                    assert early.ask(HOT_SUM) == "0"
                crash(db, point)
                conn = early or Session(engine, tools[engine], db)
                replies = [conn.ask("BEGIN IMMEDIATE"), conn.ask("COMMIT")] if trigger == "BEGIN IMMEDIATE" else []
                replies.append(conn.ask(HOT_SUM))
                conn.kill()
                seen[engine] = (replies, run(oracle, "-batch", str(db), stdin="PRAGMA integrity_check;"), journal.exists())
            print(f"crash {point!r}, {trigger}: C={seen['C'][0]} Pion={seen['Pion'][0]}", flush=True)
            assert seen["C"] == seen["Pion"] and seen["C"][0][-1] == "0", (point, trigger, seen)

    # A shared lock on PENDING lets others take SHARED but keeps a connection
    # that goes through PENDING out of EXCLUSIVE. A shared lock on the SHARED
    # range keeps every connection out of EXCLUSIVE. "exec" runs the statement
    # without preparing it first, which would already roll the journal back.
    for pin in ("PENDING", "SHARED"):
        for trigger in ("open", "query", "BEGIN IMMEDIATE", "exec BEGIN IMMEDIATE", "exec UPDATE t SET pad=pad WHERE rowid=1"):
            statement = HOT_SUM if trigger in ("open", "query") else trigger
            for reader in tools:
                db, _ = fresh()
                early = Session("Pion", exe, db, 10_000) if trigger != "open" else None
                if early:
                    assert early.ask(HOT_SUM) == "0"
                crash(db, "after a cache spill")
                fd = os.open(db, os.O_RDWR)
                fcntl.lockf(fd, fcntl.LOCK_SH | fcntl.LOCK_NB, *((1, PENDING_BYTE) if pin == "PENDING" else (510, SHARED_FIRST)))
                box = []

                def rollback():
                    conn = early or Session("Pion", exe, db, 10_000)
                    box.append(conn)
                    conn.send(statement)
                    box.append(conn.reply())

                thread = threading.Thread(target=rollback)
                thread.start()
                # The broken order shows RESERVED while it waits for EXCLUSIVE. The
                # right one rolls back under the PENDING pin, then finishes or shows
                # RESERVED. Under the other pin it can do neither, and the reader is
                # refused whenever it comes, so there a short wait will do.
                until = time.monotonic() + (30 if pin == "PENDING" else 0.5)
                while time.monotonic() < until and len(box) < 2 and not locked_by_other(fd, RESERVED_BYTE):
                    time.sleep(0.005)
                # The right order may still be at work, so the reader may wait.
                other = Session(reader, tools[reader], db, 10_000 if pin == "PENDING" else 0)
                got = other.ask(HOT_SUM)
                other.kill()
                os.close(fd)
                thread.join(timeout=30)
                assert not thread.is_alive(), (pin, trigger, reader)
                box[0].kill()
                print(f"Pion rolls back ({trigger}, {pin} pinned), {reader} reads: {got}", flush=True)
                assert got == ("0" if pin == "PENDING" else "BUSY"), (pin, trigger, reader, got)
                assert box[1] == ("0" if statement == HOT_SUM else "OK"), (pin, trigger, box[1])

    # The exclusive storage handle recovers in the same order.
    db, journal = fresh()
    crash(db, "after a cache spill")
    fd = os.open(db, os.O_RDWR)
    fcntl.lockf(fd, fcntl.LOCK_SH | fcntl.LOCK_NB, 1, PENDING_BYTE)
    assert run(exe, "open-writable", db).strip() == "OK"
    os.close(fd)
    assert not journal.exists() and run(oracle, "-batch", str(db), stdin=f"{HOT_SUM};").strip() == "0"

    # A hot journal that cannot be opened is an error, never ignored. Root can open any file.
    if os.geteuid() != 0:
        for engine in tools:
            db, journal = fresh()
            crash(db, "after a cache spill")
            journal.chmod(0)
            conn = Session(engine, tools[engine], db)
            got = conn.ask(HOT_SUM)
            conn.kill()
            assert "error" in got.lower() or "unable" in got, (engine, got)
            journal.chmod(0o600)
            assert run(oracle, "-batch", str(db), stdin=f"{HOT_SUM};").strip() == "0", engine

    # A connection that opens a WAL file marks it as open, then finds the guard
    # taken. It must give SHARED back before it tries again, or two that open
    # together would block each other.
    db, _ = fresh()
    assert run(oracle, "-batch", str(db), stdin="PRAGMA journal_mode=WAL;").strip() == "wal"
    fd = os.open(db, os.O_RDWR)
    fcntl.lockf(fd, fcntl.LOCK_SH | fcntl.LOCK_NB, 510, SHARED_FIRST)
    opener = subprocess.Popen([exe, "session", f"{db}?vfs=unix-excl", "10000"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
    while not locked_by_other(fd, OPEN_BYTE):
        time.sleep(0.001)
    while locked_by_other(fd, SHARED_FIRST):
        assert opener.poll() is None, "gave up while holding SHARED"
        time.sleep(0.001)
    os.close(fd)
    out, _ = opener.communicate(HOT_SUM + "\n")
    assert out == "open\n0\n", out

    # Two connections find the same hot journal.
    for timeout_ms in (0, 10_000):
        db, journal = fresh()
        pair = [Session("Pion", exe, db, timeout_ms) for _ in range(2)]
        assert [conn.ask(HOT_SUM) for conn in pair] == ["0", "0"]
        crash(db, "after a cache spill")
        fd = os.open(db, os.O_RDWR)
        fcntl.lockf(fd, fcntl.LOCK_SH | fcntl.LOCK_NB, 510, SHARED_FIRST)
        for conn in pair:
            conn.send(HOT_SUM)
        if timeout_ms == 0:
            assert [conn.reply() for conn in pair] == ["BUSY", "BUSY"]
            os.close(fd)
            assert [conn.ask(HOT_SUM) for conn in pair] == ["0", "0"]
        else:
            os.close(fd)
            assert [conn.reply() for conn in pair] == ["0", "0"]
        assert not journal.exists()
        for conn in pair:
            conn.kill()

    # A connection refused RESERVED must not keep SHARED or PENDING, or the
    # writer that holds RESERVED could not commit without waiting.
    for sync, refused in (("FULL", "BEGIN IMMEDIATE"), ("OFF", HOT_SUM)):
        db, _ = fresh()
        holder, waiter = Session("C", oracle, db), Session("Pion", exe, db)
        assert waiter.ask(HOT_SUM) == "0"
        for step in (f"PRAGMA synchronous={sync}", "BEGIN IMMEDIATE", "UPDATE t SET a=1 WHERE rowid=1"):
            assert holder.ask(step) == "OK", step
        if refused != HOT_SUM:
            assert waiter.ask(refused) == "BUSY"
        else:
            waiter.ask(refused)
        assert holder.ask("COMMIT") == "OK", (sync, refused)
        assert waiter.ask(HOT_SUM) == "1"
        holder.kill()
        waiter.kill()

    # Two writers that wait for each other both finish.
    for peer in tools:
        db, _ = fresh()
        pair = [Session("Pion", exe, db, 30_000), Session(peer, tools[peer], db, 30_000)]
        results = [[], []]

        def increment(conn, out):
            for _ in range(40):
                out.append([conn.ask(sql) for sql in ("BEGIN IMMEDIATE", "UPDATE t SET a=a+1 WHERE rowid=1", "COMMIT")])

        threads = [threading.Thread(target=increment, args=args) for args in zip(pair, results)]
        for thread in threads:
            thread.start()
        for thread in threads:
            thread.join(timeout=300)
        assert results == [[["OK"] * 3] * 40] * 2, (peer, results)
        assert pair[0].ask(HOT_SUM) == "80"
        for conn in pair:
            conn.kill()

    # A commit that fails halfway and cannot roll back leaves a hot journal, and
    # the failed connection keeps no lock on it, not even for an open cursor.
    for before in ([], ["hold SELECT a FROM t"]):
        db, _ = fresh()
        writer = Session("Pion", exe, db, limit=(400_000, False))
        for step in ["BEGIN IMMEDIATE", CRASH_POINTS["inside a Pion commit"][2], *before]:
            assert writer.ask(step) == "OK", step
        failed = writer.ask("COMMIT")
        assert failed.startswith("ERROR"), failed
        other = Session("C", oracle, db)
        got = other.ask(HOT_SUM)
        print(f"C reads after a failed Pion commit, {len(before)} cursors open: {got}", flush=True)
        assert got == "0", got
        other.kill()
        writer.kill()

    # A commit under an open cursor goes from EXCLUSIVE back to SHARED. RESERVED
    # and SHARED must never both be free on the way, or another writer gets in.
    # The range below is free only in such a gap, so a correct order never fails here.
    db, _ = fresh()
    writer = Session("Pion", exe, db)
    for step in ("PRAGMA synchronous=OFF", "PRAGMA journal_mode=PERSIST", "hold SELECT a FROM t"):
        assert "ERROR" not in writer.ask(step), step
    fd = os.open(db, os.O_RDWR)
    commits, replies, gaps = 2000, [], 0

    def commit_all():
        for _ in range(commits):
            replies.append(writer.ask("INSERT INTO t VALUES(0, NULL)"))

    thread = threading.Thread(target=commit_all)
    thread.start()
    while thread.is_alive():
        for _ in range(200):
            try:
                fcntl.lockf(fd, fcntl.LOCK_EX | fcntl.LOCK_NB, 511, RESERVED_BYTE)
            except (BlockingIOError, PermissionError):
                continue
            fcntl.lockf(fd, fcntl.LOCK_UN, 511, RESERVED_BYTE)
            gaps += 1
    thread.join()
    os.close(fd)
    writer.kill()
    print(f"commit under an open cursor: {gaps} gaps in {commits} commits", flush=True)
    assert gaps == 0 and replies == ["OK"] * commits, (gaps, [r for r in replies if r != "OK"][:3])

    # A writer that waits for a cursor to end, and the cursor's own connection
    # that now wants to write: the second is refused, so the first can finish.
    for peer in tools:
        db, _ = fresh()
        reader, writer = Session("Pion", exe, db, 10_000), Session(peer, tools[peer], db, 30_000)
        assert reader.ask("hold SELECT a FROM t") == "OK"
        writer.send("UPDATE t SET a=1 WHERE rowid=1")
        fd = os.open(db, os.O_RDWR)
        while not locked_by_other(fd, RESERVED_BYTE):
            time.sleep(0.001)
        os.close(fd)
        assert reader.ask("UPDATE t SET a=1 WHERE rowid=2") == "BUSY", peer
        assert reader.ask("drop") == "OK"
        assert writer.reply() == "OK", peer
        assert reader.ask(HOT_SUM) == "1"
        reader.kill()
        writer.kill()

    # Commits under an open cursor take SHARED back while others keep trying.
    db, _ = fresh()
    owner, stop, wrong = Session("Pion", exe, db, 10_000), threading.Event(), []
    assert owner.ask("hold SELECT a FROM t") == "OK"

    def keep_trying(engine):
        conn = Session(engine, tools[engine], db)
        while not stop.is_set():
            for sql, good in ((HOT_SUM, None), ("UPDATE t SET a=9 WHERE rowid=1", "BUSY")):
                got = conn.ask(sql) if conn.opened == "open" else conn.opened
                if got != "BUSY" and (good or not got.isdigit()):
                    wrong.append((engine, sql, got))
            if conn.opened != "open":
                conn.kill()
                conn = Session(engine, tools[engine], db)
        conn.kill()

    threads = [threading.Thread(target=keep_trying, args=(engine,)) for engine in tools]
    for thread in threads:
        thread.start()
    replies = [owner.ask("INSERT INTO t VALUES(1, NULL)") for _ in range(500)]
    stop.set()
    for thread in threads:
        thread.join()
    assert set(replies) <= {"OK", "BUSY"} and "OK" in replies and not wrong, (set(replies), wrong[:3])
    assert owner.ask("drop") == "OK" and owner.ask(HOT_SUM) == str(replies.count("OK"))
    owner.kill()
    print(f"commits under an open cursor beside two others: {replies.count('OK')} of 500 succeed", flush=True)

    # Processes that commit one INSERT at a time, all at once. Were one to hold a
    # lock while waiting for another, two would block each other until the timeout,
    # and at least one would report it. Without fsync nobody waits that long otherwise.
    for mode in ("DELETE", "WAL"):
        for count in (2, 4):
            db, _ = fresh()
            assert run(oracle, "-batch", str(db), stdin=f"PRAGMA journal_mode={mode};").strip() == mode.lower()
            for _ in range(3):
                group = [Session("Pion", exe, db, 10_000) for _ in range(count)]
                for conn in group:
                    assert conn.ask("PRAGMA synchronous=OFF") == "OK", conn.opened
                for conn in group:
                    conn.proc.stdin.write("INSERT INTO t VALUES(1, NULL)\n" * 100)
                    conn.proc.stdin.flush()
                replies = [conn.reply() for conn in group for _ in range(100)]
                for conn in group:
                    conn.kill()
                bad = [reply for reply in replies if reply != "OK"]
                assert not bad, (mode, count, len(bad), bad[:3])
            assert run(oracle, "-batch", str(db), stdin=f"{HOT_SUM};").strip() == str(300 * count), (mode, count)
            print(f"{count} {mode} processes, 300 commits each: all succeed", flush=True)

    # A live writer deletes or truncates its journal while Pion looks at it.
    for mode in ("DELETE", "TRUNCATE"):
        db, _ = fresh()
        writer, stop = Session("C", oracle, db, 10_000), threading.Event()
        for step in (f"PRAGMA journal_mode={mode}", "PRAGMA synchronous=OFF"):
            writer.ask(step)

        def roll_back_forever():
            while not stop.is_set():
                writer.ask("BEGIN IMMEDIATE; UPDATE t SET a=5 WHERE rowid=9; ROLLBACK;" * 200)

        thread = threading.Thread(target=roll_back_forever)
        thread.start()
        conn, seen = Session("Pion", exe, db), {}
        assert conn.opened in ("open", "BUSY"), conn.opened
        while conn.opened == "BUSY":
            conn.kill()
            conn = Session("Pion", exe, db)
        until = time.monotonic() + 4
        while time.monotonic() < until:
            for sql in ("UPDATE t SET a=0 WHERE rowid=1", HOT_SUM):
                got = conn.ask(sql)
                seen[got] = seen.get(got, 0) + 1
        stop.set()
        thread.join()
        conn.kill()
        writer.kill()
        print(f"beside a {mode} writer that rolls back: {seen}", flush=True)
        assert set(seen) <= {"OK", "0", "BUSY"} and seen.get("OK") and seen.get("0"), (mode, seen)

    # POSIX is_reserved_locked must use read-only F_GETLK, never taking a
    # transient lock on RESERVED_BYTE that other processes can observe.
    db, journal = fresh()
    run(oracle, "-batch", "-bail", str(db), stdin="PRAGMA journal_mode=PERSIST; UPDATE t SET a=1 WHERE rowid=1; UPDATE t SET a=0 WHERE rowid=1;")
    assert journal.exists() and journal.stat().st_size >= 512, (journal.exists(), journal.stat().st_size if journal.exists() else 0)
    stop_readers = threading.Event()
    reader_errors = []

    def persist_reader():
        conn = Session("Pion", exe, db, 0)
        try:
            while not stop_readers.is_set():
                got = conn.ask("SELECT a FROM t WHERE rowid=1")
                if got != "0":
                    reader_errors.append(got)
                    break
        finally:
            conn.kill()

    rthreads = [threading.Thread(target=persist_reader) for _ in range(2)]
    for t in rthreads:
        t.start()
    saw_reserved = 0
    probes = 0
    with open(db, "r+b") as fh:
        until = time.monotonic() + 1.5
        while time.monotonic() < until:
            probes += 1
            if locked_by_other(fh.fileno(), RESERVED_BYTE):
                saw_reserved += 1
    stop_readers.set()
    for t in rthreads:
        t.join()
    assert not reader_errors, reader_errors
    assert saw_reserved == 0, f"PERSIST readers exposed RESERVED_BYTE lock {saw_reserved}/{probes} times"
    print(f"PERSIST readers: 0/{probes} RESERVED_BYTE lock detections via F_GETLK", flush=True)
    print("hot journal: rollback never shows RESERVED, writers do not block each other", flush=True)


def check_vacuum_reserved(oracle, exe, directory):
    """VACUUM and VACUUM INTO of a file C made, by both: same header, and C reads what Pion wrote and goes on writing."""
    # Not compared: the change counter and its copy (24, 92), and the page count (28), which depends on how full pages are.
    fields = [*range(16, 24), *range(32, 92), *range(96, 100)]
    shell = lambda path, sql: run(oracle, "-batch", "-bail", "-noheader", str(path), stdin=sql)
    rows = "PRAGMA integrity_check; SELECT count(*), sum(length(x)), min(k), max(k) FROM a; SELECT count(*), sum(length(x)) FROM b;"
    writes = "DELETE FROM a WHERE k % 2; INSERT INTO b SELECT x FROM a; UPDATE a SET x = k; CREATE TABLE more(x); CREATE UNIQUE INDEX mx ON more(x);"
    for reserved in (0, 8, 16, 32):
        for mode in ("delete", "wal"):
            for auto_vacuum in (0, 1):
                label = f"reserved {reserved}, {mode}, auto_vacuum {auto_vacuum}"
                ours, theirs = (directory / f"vacuum-{who}-{reserved}-{mode}-{auto_vacuum}.db" for who in ("pion", "c"))
                for path in (ours, theirs):
                    shell(path, (
                        f".filectrl reserve_bytes {reserved}\n"
                        f"PRAGMA page_size=512; PRAGMA auto_vacuum={auto_vacuum}; PRAGMA journal_mode={mode};"
                        "PRAGMA default_cache_size=77; PRAGMA user_version=5; PRAGMA application_id=6;"
                        "CREATE TABLE gone(x); CREATE TABLE a(k INTEGER PRIMARY KEY, x UNIQUE); CREATE TABLE b(x); CREATE INDEX bx ON b(x);"
                        "WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<200) INSERT INTO gone SELECT zeroblob(90) FROM n;"
                        "INSERT INTO a SELECT rowid, rowid||hex(x) FROM gone; INSERT INTO b SELECT x||rowid FROM gone; DROP TABLE gone;"
                    ))
                    assert path.read_bytes()[20] == reserved, label
                for step in ("VACUUM", "INTO", "VACUUM then writes"):
                    into = [path.with_suffix(".into") for path in (ours, theirs)] if step == "INTO" else [ours, theirs]
                    sql = [
                        f"VACUUM INTO '{path}';" if step == "INTO" else "VACUUM;" if step == "VACUUM" else "VACUUM;" + writes
                        for path in into
                    ]
                    assert run(exe, "apply", str(ours), sql[0]) == "ok\n", (label, step)
                    shell(theirs, sql[1])
                    heads = [path.read_bytes()[:100] for path in into]
                    differ = [at for at in fields if heads[0][at] != heads[1][at]]
                    if step == "VACUUM then writes":
                        # Free pages and the largest root page depend on how full pages are.
                        differ = [at for at in differ if not 32 <= at < 40 and not 52 <= at < 56]
                    assert not differ, (label, step, [(at, heads[0][at], heads[1][at]) for at in differ])
                    got = [shell(path, rows) for path in into]
                    assert got[0] == got[1] and got[0].startswith("ok\n"), (label, step, got)
                shell(ours, "INSERT INTO b VALUES('c');")
                assert run(exe, "apply", str(ours), "INSERT INTO b VALUES('pion');") == "ok\n", label
                assert shell(ours, "PRAGMA integrity_check;") == "ok\n", label
    print("VACUUM with 0, 8, 16 and 32 reserved bytes: header as C writes it, C integrity, writes by both after it", flush=True)


def check_journal_deleted_by_another(oracle, exe, directory):
    """PERSIST and TRUNCATE leave the journal in place, and another connection in DELETE mode removes it.

    The first connection must then write and look at a new file, never at the one it had open.
    """
    insert, total = "INSERT INTO t VALUES(0, NULL)", "SELECT sum(a) FROM t"

    def connect(engine, db):
        command = [oracle, "-batch", "-noheader", str(db)] if engine == "C" else [exe, "one-reply-per-line", str(db)]
        return subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)

    def ask(conn, sql):
        shell = conn.args[0] == oracle
        conn.stdin.write(sql + (";\n.print done\n" if shell else "\n"))
        conn.stdin.flush()
        if not shell:
            return conn.stdout.readline().strip()
        lines = list(iter(conn.stdout.readline, "done\n"))
        return "".join(lines).strip() or "OK"

    wrong = []
    for mode, engine, peer, then in itertools.product(("persist", "truncate"), ("C", "Pion"), ("C", "Pion"), ("write", "crash")):
        db = directory / f"journal-{mode}-{engine}-{peer}-{then}.db"
        journal = db.with_name(db.name + "-journal")
        run(oracle, "-batch", "-bail", str(db), stdin=(
            "CREATE TABLE t(a INT, pad); WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<3000) "
            "INSERT INTO t SELECT 0, zeroblob(200) FROM n;"
        ))
        first, second, writer = connect(engine, db), connect(peer, db), connect("C", db)
        try:
            # Starting up, the SQLite shell reads the file under a SHARED lock. Wait for that to end.
            for conn in (first, second, writer):
                assert ask(conn, "SELECT 1") == "1"
            assert ask(first, f"PRAGMA journal_mode={mode}") == mode
            kept = [ask(first, insert), journal.exists()]
            deleted = [ask(second, insert), not journal.exists()]
            assert kept == deleted == ["OK", True], (mode, engine, peer, kept, deleted)
            if then == "crash":
                # A third writer dies halfway and leaves a hot journal: only the sum 0 is right.
                before = db.read_bytes()
                for sql in ("PRAGMA cache_size=5", "BEGIN IMMEDIATE", "UPDATE t SET a=1"):
                    assert ask(writer, sql) == "OK", sql
                writer.kill()
                writer.wait()
                assert db.read_bytes() != before and journal.exists()
            got = [ask(first, sql) for sql in (total, insert, insert, "SELECT count(*) FROM t")]
        finally:
            for conn in (first, second, writer):
                conn.kill()
                conn.communicate()
        integrity = run(oracle, "-batch", str(db), stdin="PRAGMA integrity_check;").strip()
        print(f"{mode} journal of {engine} deleted by {peer}, then {then}: {got}, integrity_check={integrity}", flush=True)
        if got != ["0", "OK", "OK", "3004"] or integrity != "ok":
            wrong.append((mode, engine, peer, then))
    assert not wrong, wrong


def check_text_order(oracle, exe, directory):
    """Indexes and checks on text, written by each side and verified by the other, in the three encodings."""
    texts = "('a'),('B'),(''),('é'),('日'),('日本'),('😀'),('\ufffe'),('\u0100'),('e\u0301'),(char(0x10FFFF)),(char(0xE000)),(NULL)"
    schema = (
        "CREATE TABLE t(x TEXT, y INT); CREATE INDEX t_x ON t(x); CREATE INDEX t_yx ON t(y, x DESC); "
        "CREATE INDEX part ON t(y) WHERE x > '日'; CREATE INDEX flag ON t((x < 'é')); "
        "CREATE TABLE w(x TEXT PRIMARY KEY, y INT) WITHOUT ROWID; "
        "CREATE TABLE c(x TEXT CHECK(x < '日')); CREATE UNIQUE INDEX c_x ON c(x) WHERE x >= 'e'; "
    )
    first = (
        f"INSERT INTO t(x) VALUES{texts}; UPDATE t SET y = rowid % 3; "
        "INSERT INTO w SELECT x, y FROM t WHERE x IS NOT NULL; INSERT OR IGNORE INTO c SELECT x FROM t; "
    )
    second = (
        "INSERT INTO t SELECT x || 'z', y FROM t WHERE x > '日'; UPDATE t SET x = x || 'é' WHERE x < 'é'; "
        "DELETE FROM w WHERE x BETWEEN 'a' AND '日'; INSERT OR IGNORE INTO c SELECT x || '1' FROM t; "
    )
    query = (
        "SELECT group_concat(quote(x), ' ') FROM (SELECT x FROM t ORDER BY x) UNION ALL "
        "SELECT group_concat(quote(x), ' ') FROM (SELECT x FROM t WHERE x > '日' ORDER BY x DESC) UNION ALL "
        "SELECT group_concat(quote(x), ' ') FROM (SELECT x FROM t WHERE y = 1 ORDER BY x) UNION ALL "
        "SELECT group_concat(quote(x), ' ') FROM (SELECT x FROM w ORDER BY x) UNION ALL "
        "SELECT group_concat(quote(x), ' ') FROM (SELECT x FROM c ORDER BY x)"
    )
    orders = set()
    for encoding in ("UTF-8", "UTF-16le", "UTF-16be"):
        begin = f"PRAGMA encoding='{encoding}'; " + schema

        def c_side(db, sql):
            return run(oracle, "-batch", "-bail", "-noheader", db, stdin=f"{sql} PRAGMA integrity_check; {query};")

        def our_side(db, sql):
            return run(exe, "apply", db, sql, query)

        results = []
        for name, writers in (("c", (c_side, c_side)), ("ours", (our_side, our_side)), ("c-ours", (c_side, our_side)), ("ours-c", (our_side, c_side))):
            db = str(directory / f"text-order-{encoding}-{name}.db")
            outputs = [writers[0](db, begin + first), writers[1](db, second)]
            # The other side reads the result and checks every index entry and constraint.
            outputs += [c_side(db, ""), our_side(db, "SELECT 1;")]
            results.append(outputs)
        assert all(output.startswith("ok\n") for output in results[0]), (encoding, results[0])
        for outputs in results[1:]:
            assert outputs == results[0], (encoding, outputs, results[0])
        orders.add(results[0][0])
    assert len(orders) == 3, "the encodings must not order this text alike"
    print("text order: UTF-8, UTF-16le and UTF-16be files written by C, Pion and both in turn; same rows and integrity_check=ok on both sides", flush=True)


def check_wal_shm_w1b(oracle, exe, directory):
    """W1b shared WAL-index (-shm) cross-process random interleaving and crash matrix."""
    import random
    if os.name == "nt":
        return
    # 1. Random interleaving: C writer/checkpointer + 2 Pion POSIX WAL -shm reader processes
    #    (proc A has 2 connections in the same process, proc B has 1 connection).
    for seed in (101, 202, 303):
        rng = random.Random(seed)
        db = directory / f"shm-w1b-{seed}.db"
        c_proc = subprocess.Popen(
            [oracle, "-batch", "-bail", "-noheader", str(db)],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, bufsize=1,
        )
        p_a = None
        p_b = None
        try:
            c_proc.stdin.write(
                "PRAGMA journal_mode=WAL;\nPRAGMA wal_autocheckpoint=0;\n"
                "CREATE TABLE t(id INTEGER PRIMARY KEY, v INT);\n"
                "INSERT INTO t VALUES(1, 10);\nSELECT 'READY', count(*) FROM t;\n"
            )
            c_proc.stdin.flush()
            while True:
                ln = c_proc.stdout.readline()
                assert ln, "C writer exited early"
                if ln.strip() == "READY|1":
                    break
            committed = [(1, 10)]  # list of (count, sum_v)
            next_id = 2
            p_a = subprocess.Popen([exe, "shm-reader", str(db), "2"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, bufsize=1)
            p_b = subprocess.Popen([exe, "shm-reader", str(db), "1"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, bufsize=1)
            readers = [(p_a, 0), (p_a, 1), (p_b, 0)]
            in_tx = [False, False, False]
            tx_snap = [None, None, None]
            tx_floor = [0, 0, 0]

            def ask_pion(ri, sql):
                proc, cid = readers[ri]
                proc.stdin.write(f"{cid}\t{sql}\n")
                proc.stdin.flush()
                ln = proc.stdout.readline()
                assert ln, f"seed {seed} reader {ri} died on {sql}: {proc.stderr.read()}"
                parts = ln.strip().split(" ", 1)
                return int(parts[0]), (parts[1] if len(parts) > 1 else "")

            def run_c(sql):
                c_proc.stdin.write(sql + "\nSELECT 'C_DONE';\n")
                c_proc.stdin.flush()
                out = []
                while True:
                    ln = c_proc.stdout.readline()
                    assert ln, f"seed {seed} C died on {sql}"
                    if ln.strip() == "C_DONE":
                        break
                    out.append(ln.strip())
                return out

            for step in range(80):
                op = rng.randint(0, 9)
                if op < 3:
                    # C writes a new row
                    val = rng.randint(1, 50)
                    run_c(f"INSERT INTO t VALUES({next_id}, {val});")
                    next_id += 1
                    prev_cnt, prev_sum = committed[-1]
                    committed.append((prev_cnt + 1, prev_sum + val))
                elif op == 3:
                    # C runs one of the 4 checkpoint modes
                    mode = rng.choice(["PASSIVE", "FULL", "RESTART", "TRUNCATE"])
                    run_c(f"PRAGMA wal_checkpoint({mode});")
                else:
                    ri = rng.randint(0, 2)
                    if not in_tx[ri] and rng.randint(0, 1) == 0:
                        code, _ = ask_pion(ri, "BEGIN")
                        assert code == 0, (seed, step, ri, code)
                        in_tx[ri] = True
                        tx_snap[ri] = None
                        tx_floor[ri] = len(committed) - 1
                    elif in_tx[ri] and rng.randint(0, 2) == 0:
                        code, _ = ask_pion(ri, "COMMIT")
                        assert code == 0, (seed, step, ri, code)
                        in_tx[ri] = False
                        tx_snap[ri] = None
                    else:
                        floor_idx = tx_floor[ri] if in_tx[ri] else len(committed) - 1
                        code, body = ask_pion(ri, "SELECT count(*), coalesce(sum(v),0) FROM t")
                        assert code in (0, 5), f"seed {seed} step {step} reader {ri} unexpected code={code} body={body!r}"
                        if code == 0:
                            cnt, total = (int(x) for x in body.split("|"))
                            state = (cnt, total)
                            if in_tx[ri]:
                                if tx_snap[ri] is None:
                                    assert state in committed[floor_idx:], (seed, step, ri, state, committed[floor_idx:])
                                    tx_snap[ri] = state
                                else:
                                    assert state == tx_snap[ri], f"snapshot drifted inside tx: {state} != {tx_snap[ri]}"
                            else:
                                assert state in committed[floor_idx:], (seed, step, ri, state, committed[floor_idx:])
            for ri in range(3):
                if in_tx[ri]:
                    code, _ = ask_pion(ri, "COMMIT")
                    assert code == 0
            p_a.stdin.write("0\tQUIT\n"); p_a.stdin.flush(); p_a.wait(timeout=10)
            p_b.stdin.write("0\tQUIT\n"); p_b.stdin.flush(); p_b.wait(timeout=10)
            c_proc.stdin.close(); assert c_proc.wait(timeout=10) == 0
            final_check = run(oracle, "-batch", "-bail", "-noheader", str(db), stdin="PRAGMA integrity_check; SELECT count(*), sum(v) FROM t;")
            exp_cnt, exp_sum = committed[-1]
            assert final_check == f"ok\n{exp_cnt}|{exp_sum}\n", (seed, final_check, committed[-1])
        finally:
            for proc in (p_a, p_b, c_proc):
                if proc is not None and proc.poll() is None:
                    proc.kill()
                    proc.wait()

    # 2. Crash matrix: kill Pion POSIX WAL -shm reader by exact PID while holding WAL read snapshot;
    #    then C opens, reads, writes, integrity_check=ok, zero lost rows.
    cdb = directory / "shm-w1b-crash.db"
    c_holder = subprocess.Popen(
        [oracle, "-batch", "-bail", "-noheader", str(cdb)],
        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, bufsize=1,
    )
    try:
        c_holder.stdin.write("PRAGMA journal_mode=WAL;\nPRAGMA wal_autocheckpoint=0;\nCREATE TABLE t(id INTEGER PRIMARY KEY);\nINSERT INTO t VALUES(1);\nSELECT 'READY';\n")
        c_holder.stdin.flush()
        while c_holder.stdout.readline().strip() != "READY":
            pass
        expected_rows = 1
        for k in range(5):
            victim = subprocess.Popen([exe, "shm-reader", str(cdb), "1"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, bufsize=1)
            try:
                victim.stdin.write("0\tBEGIN\n0\tSELECT count(*) FROM t\n")
                victim.stdin.flush()
                assert victim.stdout.readline().strip().startswith("0")
                assert victim.stdout.readline().strip() == f"0 {expected_rows}"
                # Kill victim by exact PID while holding Read 1..4 shared lock!
                os.kill(victim.pid, signal.SIGKILL)
                victim.wait(timeout=5)
            finally:
                if victim.poll() is None:
                    victim.kill()
                    victim.wait()
            expected_rows += 1
            c_holder.stdin.write(f"INSERT INTO t VALUES({expected_rows});\nPRAGMA wal_checkpoint(TRUNCATE);\nSELECT 'OK', count(*) FROM t;\n")
            c_holder.stdin.flush()
            while True:
                ln = c_holder.stdout.readline().strip()
                if ln == f"OK|{expected_rows}":
                    break
        c_holder.stdin.close()
        assert c_holder.wait(timeout=10) == 0
        out = run(oracle, "-batch", "-bail", "-noheader", str(cdb), stdin="PRAGMA integrity_check; SELECT count(*) FROM t;")
        assert out == f"ok\n{expected_rows}\n", out
    finally:
        if c_holder.poll() is None:
            c_holder.kill()
            c_holder.wait()
    print("W1b POSIX WAL -shm: 3-seed random interleaving (3 readers + C writer/ckpt) and 5-round SIGKILL crash matrix passed", flush=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--pionc", default="pionc")
    parser.add_argument("--oracle", required=True, help="SQLite 3.55.0 shell")
    parser.add_argument("--sqlcipher", help="SQLCipher v4 shell")
    parser.add_argument("--sqlcipher-lib", help="directory containing the SQLCipher shared library")
    args = parser.parse_args()
    version = run(args.oracle, "-version").strip()
    assert version.startswith("3.55.0 "), version
    print(version, flush=True)
    with tempfile.TemporaryDirectory(prefix="pion-sqlite-interop-") as temp:
        directory = pathlib.Path(temp)
        exe = str(directory / "pion-sqlite")
        run(args.pionc, "build", "-o", exe, str(pathlib.Path(__file__).parent))
        for mode in ("delete", "truncate", "persist", "wal"):
            db = str(directory / (mode + ".db"))
            run(exe, "create", db, mode)
            if mode == "wal":
                assert not pathlib.Path(db + "-wal").exists(), "expected -wal unlinked after WAL close"
                assert not pathlib.Path(db + "-shm").exists(), "expected -shm unlinked after WAL close"
                ro_check = run(args.oracle, "-readonly", "-batch", "-bail", "-noheader", db, stdin="PRAGMA integrity_check;")
                assert ro_check == "ok\n", f"C SQLite 3.55.0 readonly reopen failed: {ro_check!r}"
            c = lambda sql: run(args.oracle, "-batch", "-bail", "-noheader", db, stdin=sql)
            before = c(
                "PRAGMA integrity_check; PRAGMA user_version; "
                "SELECT id,parent_id,value,hex(source) FROM item ORDER BY id; "
                "SELECT item_id,value FROM audit ORDER BY rowid; "
                "SELECT id,tag FROM parent ORDER BY id; "
                "SELECT name,seq FROM sqlite_sequence; "
                "SELECT id,value FROM live_item ORDER BY id;"
            )
            assert before == "ok\n102\n3|1|gamma|0102\n8|1|beta|FF\n3|Alpha\n8|beta\n1|pion\nparent|1\n3|gamma\n8|beta\n", before
            if mode == "wal":
                reopened = run(exe, "read", db)
                assert reopened == before, (reopened, before)
                print("WAL synchronous=NORMAL: Pion and SQLite 3.55.0 read identical checkpointed rows and integrity is ok", flush=True)
            c(
                (".dbconfig no_ckpt_on_close on\n" if mode == "wal" else "")
                + f"PRAGMA journal_mode={mode}; PRAGMA foreign_keys=ON;"
                "BEGIN; INSERT INTO parent(tag) VALUES('oracle');"
                "INSERT INTO item VALUES(4,2,'Delta',x'BABE');"
                "UPDATE item SET value='epsilon' WHERE id=8; DELETE FROM item WHERE id=3;"
                "PRAGMA user_version=103; COMMIT;"
            )
            if mode == "wal":
                assert pathlib.Path(db + "-wal").stat().st_size > 32
            actual = run(exe, "read", db)
            assert actual == "ok\n103\n4|2|Delta|BABE\n8|1|epsilon|FF\n3|Alpha\n8|beta\n4|Delta\n1|pion\n2|oracle\nparent|2\n4|Delta\n8|epsilon\n4\n", actual
            assert c("PRAGMA integrity_check;") == "ok\n"
            print(f"{mode}: Pion → C integrity and rows, C → Pion rows, C integrity after reopen", flush=True)

        check_without_rowid(args.oracle, exe, directory)
        check_create_table_as(args.oracle, exe, directory)
        check_conditional_correlated_ranges(args.oracle, exe, directory)
        check_virtual_schema(args.oracle, exe, directory)
        check_vacuum_reserved(args.oracle, exe, directory)
        check_cross_process_locking(args.oracle, exe, directory)
        check_hot_journal_lock_order(args.oracle, exe, directory)
        check_journal_deleted_by_another(args.oracle, exe, directory)
        check_text_order(args.oracle, exe, directory)
        check_unix_excl(args.oracle, exe, directory)
        check_unix_excl_sidecars(args.oracle, exe, directory)
        check_wal_shm_w1b(args.oracle, exe, directory)
        check_process_lock_entry(args.oracle, exe, directory)
        check_wal_peer_same_page_update(args.oracle, exe, directory)
        check_wal_cross_process_idle_close(args.oracle, exe, directory)
        check_fd_reuse_under_nofile_64(args.oracle, exe, directory)
        check_wal_three_process_same_jiffy_rounds(args.oracle, exe, directory)
        check_large_wal_same_tick_data_version(args.oracle, exe, directory)
        # 3-process cross-engine WAL TRUNCATE visibility:
        # Pion A reads t (v=10) -> Pion B updates t,u=11 with wal_autocheckpoint=0 (leaves WAL uncheckpointed)
        # -> external C SQLite 3.55.0 runs PRAGMA wal_checkpoint(TRUNCATE)
        # -> Pion A must see 11|11 (never torn 10|11) and PRAGMA data_version must advance.
        peer_db = str(directory / "wal-peer-truncate.db")
        run(args.oracle, "-batch", "-bail", "-noheader", peer_db, stdin=(
            "PRAGMA journal_mode=WAL; "
            "CREATE TABLE t(id INTEGER PRIMARY KEY, v INT); "
            "CREATE TABLE u(id INTEGER PRIMARY KEY, v INT); "
            "INSERT INTO t VALUES(1, 10); INSERT INTO u VALUES(1, 10); "
            "PRAGMA wal_checkpoint(TRUNCATE);"
        ))
        ready_file = directory / "peer-ready"
        release_file = directory / "peer-release"
        peer_proc = subprocess.Popen(
            [exe, "wal-peer-reader", peer_db, str(ready_file), str(release_file)],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        try:
            deadline = time.monotonic() + 10.0
            while not ready_file.exists():
                assert time.monotonic() < deadline, "wal-peer-reader did not become ready"
                time.sleep(0.01)
            run(exe, "exec-no-ckpt", peer_db,
                "PRAGMA wal_autocheckpoint=0; BEGIN; UPDATE t SET v = 11 WHERE id = 1; UPDATE u SET v = 11 WHERE id = 1; COMMIT;")
            run(args.oracle, "-batch", "-bail", "-noheader", peer_db, stdin="PRAGMA wal_checkpoint(TRUNCATE);")
            release_file.write_text("go\n")
            out, err = peer_proc.communicate(timeout=15)
            assert peer_proc.returncode == 0, f"wal-peer-reader failed: {err}"
            parts = out.strip().split("|")
            assert len(parts) == 5, f"unexpected wal-peer-reader output: {out!r}"
            v0, dv0, tv, uv, dv1 = [int(x) for x in parts]
            assert v0 == 10 and tv == 11 and uv == 11 and dv1 > dv0, (
                f"3-process WAL TRUNCATE visibility failed: {out!r}"
            )
            assert run(args.oracle, "-batch", "-bail", "-noheader", peer_db, stdin="PRAGMA integrity_check;") == "ok\n"
            print(f"3-process WAL TRUNCATE visibility: Pion A saw {tv}|{uv} and data_version {dv0}->{dv1} after external C checkpoint", flush=True)
        finally:
            if peer_proc.poll() is None:
                peer_proc.kill()
                peer_proc.wait()
        # 3-process WAL TRUNCATE visibility when C leaves a non-page-1 frame first:
        # Pion A warms t (v=10) -> C updates unrelated z with no_ckpt_on_close (leaves WAL without page 1)
        # -> Pion B updates t,u=11 with wal_autocheckpoint=0 (must still emit page 1!)
        # -> C runs PRAGMA wal_checkpoint(TRUNCATE) -> Pion A must see 11|11 and advance data_version.
        peer_db2 = str(directory / "wal-peer-truncate-c-first.db")
        run(args.oracle, "-batch", "-bail", "-noheader", peer_db2, stdin=(
            "PRAGMA journal_mode=WAL; "
            "CREATE TABLE t(id INTEGER PRIMARY KEY, v INT); "
            "CREATE TABLE u(id INTEGER PRIMARY KEY, v INT); "
            "CREATE TABLE z(id INTEGER PRIMARY KEY, v INT); "
            "INSERT INTO t VALUES(1, 10); INSERT INTO u VALUES(1, 10); INSERT INTO z VALUES(1, 1); "
            "PRAGMA wal_checkpoint(TRUNCATE);"
        ))
        ready_file2 = directory / "peer-ready2"
        release_file2 = directory / "peer-release2"
        peer_proc2 = subprocess.Popen(
            [exe, "wal-peer-reader", peer_db2, str(ready_file2), str(release_file2)],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        try:
            deadline = time.monotonic() + 10.0
            while not ready_file2.exists():
                assert time.monotonic() < deadline, "wal-peer-reader2 did not become ready"
                time.sleep(0.01)
            run(args.oracle, "-batch", "-bail", "-noheader", peer_db2, stdin=(
                ".dbconfig no_ckpt_on_close on\n"
                "UPDATE z SET v = 2 WHERE id = 1;\n"
            ))
            run(exe, "exec-no-ckpt", peer_db2,
                "PRAGMA wal_autocheckpoint=0; BEGIN; UPDATE t SET v = 11 WHERE id = 1; UPDATE u SET v = 11 WHERE id = 1; COMMIT;")
            run(args.oracle, "-batch", "-bail", "-noheader", peer_db2, stdin="PRAGMA wal_checkpoint(TRUNCATE);")
            release_file2.write_text("go\n")
            out2, err2 = peer_proc2.communicate(timeout=15)
            assert peer_proc2.returncode == 0, f"wal-peer-reader2 failed: {err2}"
            parts2 = out2.strip().split("|")
            assert len(parts2) == 5, f"unexpected wal-peer-reader2 output: {out2!r}"
            v0, dv0, tv, uv, dv1 = [int(x) for x in parts2]
            assert v0 == 10 and tv == 11 and uv == 11 and dv1 > dv0, (
                f"3-process C-first WAL TRUNCATE visibility failed: {out2!r}"
            )
            assert run(args.oracle, "-batch", "-bail", "-noheader", peer_db2, stdin="PRAGMA integrity_check;") == "ok\n"
            print(f"3-process C-first WAL TRUNCATE visibility: Pion A saw {tv}|{uv} and data_version {dv0}->{dv1}", flush=True)
        finally:
            if peer_proc2.poll() is None:
                peer_proc2.kill()
                peer_proc2.wait()
        # Recursive UNION NOCASE with embedded NUL (DELETE and WAL modes + C SQLite 3.55.0 reopen)
        for jmode in ("delete", "wal"):
            ndb = str(directory / f"rec-union-nul-{jmode}.db")
            run(exe, "exec-no-ckpt", ndb, (
                f"PRAGMA journal_mode={jmode}; "
                "CREATE TABLE out(h TEXT); "
                "WITH RECURSIVE r(x) AS (SELECT CAST(x'610078' AS TEXT) COLLATE NOCASE "
                "UNION SELECT CAST(x'410079' AS TEXT) FROM r) "
                "INSERT INTO out SELECT hex(CAST(x AS BLOB)) FROM r;"
            ))
            got = run(args.oracle, "-batch", "-bail", "-noheader", ndb, stdin="PRAGMA integrity_check; SELECT h FROM out;")
            assert got == "ok\n610078\n", f"recursive UNION NOCASE NUL ({jmode}) mismatch: {got!r}"
        print("recursive UNION NOCASE embedded NUL: DELETE and WAL agree with C SQLite 3.55.0", flush=True)
        # Online backup_from: WAL source -> destination verified by C SQLite 3.55.0
        bsrc = str(directory / "backup-src.db")
        bdst = str(directory / "backup-dst.db")
        run(exe, "create", bsrc, "wal")
        run(args.oracle, "-batch", "-bail", "-noheader", bsrc, stdin=(
            ".dbconfig no_ckpt_on_close on\n"
            "INSERT INTO parent(tag) VALUES('wal-unckpt'); PRAGMA user_version=204;"
        ))
        run(exe, "backup", bsrc, bdst)
        assert run(args.oracle, "-batch", "-bail", "-noheader", bdst, stdin=(
            "PRAGMA integrity_check; PRAGMA user_version; SELECT id,tag FROM parent ORDER BY id;"
        )) == "ok\n204\n1|pion\n2|wal-unckpt\n"
        print("backup_from: WAL source snapshot -> C SQLite integrity_check = ok and rows match", flush=True)
        # auto_vacuum FULL(1) -> INCREMENTAL(2) commit_hook veto + in-place update verified by C SQLite 3.55.0
        avdb = str(directory / "autovac.db")
        run(args.oracle, "-batch", "-bail", "-noheader", avdb, stdin=(
            "PRAGMA auto_vacuum = FULL; CREATE TABLE t(x); INSERT INTO t VALUES(1),(2);"
        ))
        assert run(exe, "veto-autovac", avdb) == "19|1|1\n"
        # A change of auto_vacuum in a transaction or savepoint that rolls back leaves the file's mode as it was, and
        # the CREATE TABLEs after it succeed (0|0), as SQLite 3.55.0 does on a file made the same way.
        leak_c = str(directory / "autovac-leak-c.db")
        run(args.oracle, "-batch", "-bail", "-noheader", leak_c, stdin=(
            "PRAGMA auto_vacuum = FULL; CREATE TABLE t(x); INSERT INTO t VALUES(1),(2);"
        ))
        assert run(args.oracle, "-batch", "-bail", "-noheader", leak_c, stdin=(
            "BEGIN; PRAGMA auto_vacuum = INCREMENTAL; CREATE TABLE u(x); ROLLBACK;"
            "SAVEPOINT sp1; PRAGMA auto_vacuum = INCREMENTAL; CREATE TABLE u2(x); ROLLBACK TO sp1; RELEASE sp1;"
            "PRAGMA auto_vacuum;"
        )) == "1\n"
        assert run(exe, "test-autovac-leak", avdb) == "0|0|1\n"
        assert run(args.oracle, "-batch", "-bail", "-noheader", avdb, stdin=(
            "PRAGMA integrity_check; PRAGMA auto_vacuum;"
        )) == "ok\n1\n"
        assert run(exe, "apply", avdb, "PRAGMA auto_vacuum = INCREMENTAL;", "PRAGMA auto_vacuum;") == "ok\n2\n"
        assert run(args.oracle, "-batch", "-bail", "-noheader", avdb, stdin=(
            "PRAGMA integrity_check; PRAGMA auto_vacuum; SELECT count(*) FROM t;"
        )) == "ok\n2\n2\n"
        print("auto_vacuum FULL -> INCREMENTAL: commit_hook veto (19, stays 1) + in-place update -> C SQLite integrity_check = ok and auto_vacuum = 2", flush=True)
        encrypted = str(directory / "authenticated.db")
        run(exe, "seal-wal", encrypted, "wal")
        wal = pathlib.Path(encrypted + "-wal").read_bytes()
        assert len(wal) > 32 and b"CREATE TABLE" not in wal and b"beta" not in wal
        expected = "ok\n102\n3|1|gamma|0102\n8|1|beta|FF\n3|Alpha\n8|beta\n1|pion\nparent|1\n3|gamma\n8|beta\n"
        assert run(exe, "unseal", encrypted) == expected
        assert run(exe, "unseal", encrypted) == expected
        denied = subprocess.run([exe, "wrong-key", encrypted], capture_output=True)
        assert denied.returncode != 0 and b"malformed" in denied.stderr, denied.stderr
        raw = bytearray(pathlib.Path(encrypted).read_bytes())
        raw[120] ^= 1
        tampered = directory / "tampered.db"
        tampered.write_bytes(raw)
        failed = subprocess.run([exe, "unseal", str(tampered)], capture_output=True)
        assert failed.returncode != 0 and b"malformed" in failed.stderr, failed.stderr
        print("PionSqliteAEAD v1: encrypted WAL reopen, checkpoint reopen, wrong key and modified page rejected", flush=True)
        if args.sqlcipher:
            env = os.environ.copy()
            if args.sqlcipher_lib:
                env["LD_LIBRARY_PATH"] = args.sqlcipher_lib
            legacy = str(directory / "legacy.db")
            sql = (
                "PRAGMA key='fixture-passphrase'; PRAGMA cipher_compatibility=4; "
                "CREATE TABLE parent(id INTEGER PRIMARY KEY AUTOINCREMENT, tag TEXT); "
                "CREATE TABLE item(id INTEGER PRIMARY KEY, parent_id INTEGER, value TEXT, source BLOB); "
                "CREATE INDEX item_value ON item(value COLLATE NOCASE DESC); "
                "CREATE TABLE audit(item_id INTEGER, value TEXT); "
                "CREATE TRIGGER record_insert AFTER INSERT ON item BEGIN INSERT INTO audit VALUES(new.id,new.value); END; "
                "CREATE VIEW live_item AS SELECT id, value FROM item; "
                "INSERT INTO parent(tag) VALUES('oracle'); INSERT INTO item VALUES(4,1,'Delta',x'BABE'); "
                "PRAGMA user_version=17; PRAGMA cipher_version;"
            )
            fixture = subprocess.run([args.sqlcipher, "-batch", "-bail", legacy, sql], env=env, check=True, capture_output=True, text=True)
            version = fixture.stdout.splitlines()[-1]
            assert version.startswith("4."), fixture.stdout
            expected = "ok\n17\n4|1|Delta|BABE\n4|Delta\n1|oracle\nparent|1\n4|Delta\n4\n"
            plain = str(directory / "migrated.db")
            sealed = str(directory / "migrated-encrypted.db")
            run(exe, "migrate", legacy, plain)
            assert run(exe, "read", plain) == expected
            assert run(args.oracle, "-batch", "-bail", plain, "PRAGMA integrity_check;") == "ok\n"
            run(exe, "migrate-sealed", legacy, sealed)
            assert run(exe, "unseal", sealed) == expected
            for operation in ("migrate", "migrate-sealed"):
                for suffix in ("-journal", "-wal"):
                    blocked = directory / (operation + suffix + ".db")
                    stale = pathlib.Path(str(blocked) + suffix)
                    stale.write_bytes(b"independently owned sidecar")
                    refused = subprocess.run([exe, operation, legacy, str(blocked)], capture_output=True)
                    assert refused.returncode != 0 and b"sidecar" in refused.stderr, refused.stderr
                    assert not blocked.exists()
                    assert stale.read_bytes() == b"independently owned sidecar"
            print(f"SQLCipher {version}: authenticated migration to plaintext and 56-byte Pion AEAD; stale sidecars refused", flush=True)


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        print(error.stdout, end="")
        print(error.stderr, end="")
        raise
