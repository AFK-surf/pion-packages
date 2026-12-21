#!/usr/bin/env python3
"""Run real SQLite 3.55.0 file interoperability through the public Db API."""
import argparse
import pathlib
import os
import subprocess
import tempfile


def run(*args, stdin=None):
    return subprocess.run(args, input=stdin, text=True, check=True, capture_output=True).stdout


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
        check_virtual_schema(args.oracle, exe, directory)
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
