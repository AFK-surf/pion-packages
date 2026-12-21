#!/usr/bin/env python3
"""C -> C dual-instance replay self-test, JSON/UTF-8/inspect_db edge cases, and SimFaultVfs verification."""

import json
import os
import subprocess
import sys
import tempfile


def ensure(cond: bool, msg: str) -> None:
    if not cond:
        raise AssertionError(msg)


class OracleClient:
    def __init__(self, bin_path: str):
        self.proc = subprocess.Popen(
            [bin_path],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            bufsize=0,
        )

    def call_raw_bytes(self, raw_bytes: bytes) -> dict:
        ensure(self.proc.stdin is not None and self.proc.stdout is not None, "pipes closed")
        self.proc.stdin.write(raw_bytes + b"\n")
        self.proc.stdin.flush()
        line = self.proc.stdout.readline()
        if not line:
            err = self.proc.stderr.read().decode("utf-8", errors="replace") if self.proc.stderr else ""
            raise RuntimeError(f"oracle exited unexpectedly; stderr={err!r}")
        # Strict UTF-8 validation on every single response line from the oracle
        decoded = line.decode("utf-8")
        return json.loads(decoded)

    def call_raw(self, raw_line: str) -> dict:
        return self.call_raw_bytes(raw_line.encode("utf-8"))

    def call(self, req: dict) -> dict:
        return self.call_raw(json.dumps(req, ensure_ascii=True))

    def close(self) -> None:
        if self.proc.stdin:
            self.proc.stdin.close()
        rc = self.proc.wait(timeout=5)
        ensure(rc == 0, f"oracle exited with non-zero status {rc}")


def test_c_to_c_replay_and_protocol(bin_path: str) -> dict:
    """Dual-instance C -> C replay + UTF-8/surrogate/non-UTF-8 TEXT/quoted identifiers/strict JSON/inspect_db."""
    stmts = [
        "PRAGMA foreign_keys = ON;",
        "PRAGMA user_version = 42;",
        "PRAGMA application_id = 123456789;",
        "CREATE TABLE items(id INTEGER PRIMARY KEY, name TEXT UNIQUE, score REAL, raw BLOB, note TEXT);",
        "CREATE TABLE audit(seq INTEGER PRIMARY KEY AUTOINCREMENT, msg TEXT);",
        'CREATE TABLE "a""b"(id INTEGER PRIMARY KEY, val TEXT COLLATE NOCASE);',
        "CREATE TABLE sqliteX(k INTEGER PRIMARY KEY, v TEXT);",
        "CREATE TABLE wr(k TEXT PRIMARY KEY, v INTEGER) WITHOUT ROWID;",
        "CREATE TABLE shadow_rw(_rowid_ TEXT, x INTEGER);",
        "CREATE TABLE wr_shadow(_rowid_ TEXT PRIMARY KEY, x INTEGER) WITHOUT ROWID;",
        "CREATE TRIGGER tr_ins AFTER INSERT ON items BEGIN INSERT INTO audit(msg) VALUES ('ins:' || NEW.id); END;",
        "BEGIN;",
        "INSERT INTO items VALUES (1, 'alpha', 3.141592653589793, X'deadbeef', NULL);",
        "INSERT INTO items VALUES (2, 'beta', -0.0, X'000102ff', 'line1\nline2');",
        "INSERT INTO items VALUES (3, '5', 9007199254740992.0, X'', 'int64-edge');",
        'INSERT INTO "a""b" VALUES (1, \'Alpha\'), (2, \'alpha\');',
        "INSERT INTO sqliteX VALUES (1, 'not_internal');",
        "INSERT INTO wr VALUES ('k1', 10), ('k2', 20);",
        "INSERT INTO shadow_rw(rowid, _rowid_, x) VALUES (17, 'lbl', 1);",
        "INSERT INTO wr_shadow VALUES ('k', 2);",
        "COMMIT;",
        "SELECT id, name, score, raw, note, typeof(score), typeof(raw) FROM items ORDER BY id;",
        "BEGIN;",
        "INSERT INTO items VALUES (4, 'alpha', 1.0, X'aa', 'dup');",  # expected UNIQUE error (index 23)
        "ROLLBACK;",
        "SELECT count(*) FROM items;",
        "SELECT 9007199254740993, 9007199254740993 = 9007199254740992.0;",
        "SELECT '中', '😀', CAST(x'ff' AS TEXT), -0.0;",
        "UPDATE items SET score = score + 1.5 WHERE id = 1;",
        "DELETE FROM items WHERE id = 2;",
        "SELECT * FROM items ORDER BY id;",
        "SELECT * FROM audit ORDER BY seq;",
    ]

    with tempfile.TemporaryDirectory(prefix="sqlite_oracle_selftest_") as td:
        db_a = os.path.join(td, "a.db")
        db_b = os.path.join(td, "b.db")
        should_not_create = os.path.join(td, "should_not_create.db")

        c1 = OracleClient(bin_path)
        c2 = OracleClient(bin_path)
        try:
            v1 = c1.call({"cmd": "version"})
            v2 = c2.call({"cmd": "version"})
            ensure(v1 == v2 and v1["ok"], f"version mismatch: {v1} vs {v2}")
            ensure(v1["version_number"] == 3055000, f"expected SQLite 3055000, got {v1['version_number']}")

            r_open1 = c1.call({"cmd": "open", "path": db_a})
            r_open2 = c2.call({"cmd": "open", "path": db_b})
            ensure(r_open1["ok"] and r_open2["ok"], "open failed")

            r1 = c1.call({"cmd": "exec_batch", "stmts": stmts})
            r2 = c2.call({"cmd": "exec_batch", "stmts": stmts})
            ensure(r1["ok"] and r2["ok"], f"exec_batch failed: {r1}")
            ensure(r1 == r2, f"exec_batch mismatch:\nA={r1}\nB={r2}")

            # Verify every statement rc (only index 23 should fail with UNIQUE)
            for idx, res_list in enumerate(r1["batch"]):
                ensure(len(res_list) == 1, f"stmt {idx} expected 1 result")
                if idx == 23:
                    ensure(res_list[0]["rc"] == 19 and res_list[0]["extended_rc"] == 2067, f"stmt 23: {res_list[0]}")
                    ensure(res_list[0]["autocommit"] == 0, f"stmt 23 autocommit: {res_list[0]}")
                else:
                    ensure(res_list[0]["rc"] == 0, f"stmt {idx} failed unexpectedly: {res_list[0]}")

            # Verify UTF-8 \uXXXX, surrogate pair emoji, non-UTF-8 TEXT reversible hex, and -0.0 IEEE-754 bits
            edge_row = r1["batch"][27][0]["rows"][0]
            ensure(edge_row[0] == {"t": "text", "v": "中"}, f"CJK round-trip failed: {edge_row[0]}")
            ensure(edge_row[1] == {"t": "text", "v": "😀"}, f"surrogate pair failed: {edge_row[1]}")
            ensure(edge_row[2] == {"t": "text", "utf8": False, "hex": "ff"}, f"non-UTF-8 TEXT failed: {edge_row[2]}")
            ensure(edge_row[3]["t"] == "real" and edge_row[3]["bits"] == "8000000000000000", f"-0.0 bits failed: {edge_row[3]}")

            # Strict whole-line JSON pre-validation & zero side effects
            r_nul = c1.call_raw('{"cmd":"exec","sql":"SELECT \'a\\u0000b\';"}')
            ensure(not r_nul["ok"], f"expected NUL escape rejection, got {r_nul}")

            r_trunc_batch = c1.call_raw('{"cmd":"exec_batch","stmts":["CREATE TABLE should_not_exist(x INT);"]')
            ensure(not r_trunc_batch["ok"], f"expected truncated batch rejection, got {r_trunc_batch}")

            r_trailing = c1.call_raw('{"cmd":"exec","sql":"CREATE TABLE should_not_exist2(x INT);"} garbage')
            ensure(not r_trailing["ok"], f"expected trailing garbage rejection, got {r_trailing}")

            r_raw_bad_utf8 = c1.call_raw_bytes(b'{"cmd":"exec","sql":"SELECT \xff;"}')
            ensure(not r_raw_bad_utf8["ok"], f"expected raw invalid UTF-8 rejection, got {r_raw_bad_utf8}")

            # Verify neither malformed exec_batch nor trailing-garbage exec had any side effects
            r_chk = c1.call({
                "cmd": "exec",
                "sql": "SELECT name FROM sqlite_schema WHERE name IN ('should_not_exist', 'should_not_exist2');",
            })
            ensure(r_chk["ok"] and r_chk["results"][0]["rows"] == [], f"malformed JSON had side effects: {r_chk}")

            rc1 = c1.call({"cmd": "close"})
            rc2 = c2.call({"cmd": "close"})
            ensure(rc1["ok"] and rc2["ok"], "close failed")

            # Truncated `open` must NOT create a file on disk
            r_trunc_open = c1.call_raw(f'{{"cmd":"open","path":{json.dumps(should_not_create)}')
            ensure(not r_trunc_open["ok"], f"expected truncated open rejection, got {r_trunc_open}")
            ensure(not os.path.exists(should_not_create), "truncated open created file on disk!")

            insp1 = c1.call({"cmd": "inspect_db", "path": db_a})
            insp2 = c2.call({"cmd": "inspect_db", "path": db_b})
            ensure(insp1["ok"] and insp2["ok"] and insp1.get("dump_ok") is True, f"inspect failed: {insp1}")
            ensure(insp1 == insp2, f"inspect_db mismatch:\nA={insp1}\nB={insp2}")
            ensure(insp1["integrity_check"][0]["rows"] == [[{"t": "text", "v": "ok"}]], f"ic: {insp1['integrity_check']}")
            ensure(insp1["foreign_key_check"][0]["rows"] == [], f"fk: {insp1['foreign_key_check']}")
            ensure(
                insp1["user_version"][0]["rows"] == [[{"t": "int", "v": 42}]],
                f"user_version mismatch: {insp1.get('user_version')}",
            )
            ensure(
                insp1["application_id"][0]["rows"] == [[{"t": "int", "v": 123456789}]],
                f"application_id mismatch: {insp1.get('application_id')}",
            )

            # Verify `sqliteX`, `a"b`, `sqlite_sequence`, `_rowid_` on rowid tables, and no `_rowid_` on WITHOUT ROWID
            ensure("sqliteX" in insp1["tables"], f"sqliteX missing: {list(insp1['tables'].keys())}")
            ensure('a"b' in insp1["tables"], f'a"b missing: {list(insp1["tables"].keys())}')
            ensure("sqlite_sequence" in insp1["tables"], f"sqlite_sequence missing: {list(insp1['tables'].keys())}")
            seq_rows = [[c["v"] for c in r] for r in insp1["tables"]["sqlite_sequence"][0]["rows"]]
            ensure(seq_rows == [["audit", 3]], f"sqlite_sequence rows mismatch: {seq_rows}")
            ensure(insp1["tables"]["items"][0]["columns"][0] == "rowid", f"items missing rowid: {insp1['tables']['items'][0]['columns']}")
            ensure(insp1["tables"]["wr"][0]["columns"] == ["k", "v"], f"WITHOUT ROWID columns mismatch: {insp1['tables']['wr'][0]['columns']}")
            ensure(insp1["tables"]["shadow_rw"][0]["columns"] == ["rowid", "_rowid_", "x"], f"shadow_rw cols: {insp1['tables']['shadow_rw'][0]['columns']}")
            shadow_rows = [[c["v"] for c in r] for r in insp1["tables"]["shadow_rw"][0]["rows"]]
            ensure(shadow_rows == [[17, "lbl", 1]], f"shadow_rw real rowid 17 mismatch: {shadow_rows}")
            ensure(insp1["tables"]["wr_shadow"][0]["columns"] == ["_rowid_", "x"], f"wr_shadow cols: {insp1['tables']['wr_shadow'][0]['columns']}")
            ensure(len(insp1["tables"]['a"b'][0]["rows"]) == 2, f'a"b rows: {insp1["tables"]}')

            # Generated VIRTUAL column shadowing `rowid`: PRAGMA table_xinfo must fall back to `_rowid_`
            db_gen = os.path.join(td, "gen_shadow.db")
            ensure(c1.call({"cmd": "open", "path": db_gen})["ok"], "open gen_shadow")
            r_g1 = c1.call({
                "cmd": "exec_batch",
                "stmts": [
                    "CREATE TABLE gen_t(x INTEGER, rowid AS (x + 1) VIRTUAL);",
                    "INSERT INTO gen_t(_rowid_, x) VALUES (17, 1);",
                ],
            })
            ensure(r_g1["ok"] and all(sl[0]["rc"] == 0 for sl in r_g1["batch"]), f"gen_shadow init: {r_g1}")
            ensure(c1.call({"cmd": "close"})["ok"], "close gen_shadow 1")
            insp_g1 = c1.call({"cmd": "inspect_db", "path": db_gen})
            ensure(insp_g1["ok"] and insp_g1.get("dump_ok") is True, f"gen_shadow inspect 1: {insp_g1}")
            ensure(insp_g1["tables"]["gen_t"][0]["columns"][0] == "_rowid_", f"gen_t cols: {insp_g1['tables']['gen_t'][0]['columns']}")
            g1_rows = [[c["v"] for c in r] for r in insp_g1["tables"]["gen_t"][0]["rows"]]
            ensure(g1_rows == [[17, 1, 2]], f"gen_t row 17 mismatch: {g1_rows}")

            ensure(c1.call({"cmd": "open", "path": db_gen})["ok"], "reopen gen_shadow")
            r_g2 = c1.call({"cmd": "exec", "sql": "UPDATE gen_t SET _rowid_ = 99;"})
            ensure(r_g2["ok"] and r_g2["results"][0]["rc"] == 0, f"gen_shadow update: {r_g2}")
            ensure(c1.call({"cmd": "close"})["ok"], "close gen_shadow 2")
            insp_g2 = c1.call({"cmd": "inspect_db", "path": db_gen})
            ensure(insp_g2["ok"] and insp_g2.get("dump_ok") is True, f"gen_shadow inspect 2: {insp_g2}")
            g2_rows = [[c["v"] for c in r] for r in insp_g2["tables"]["gen_t"][0]["rows"]]
            ensure(g2_rows == [[99, 1, 2]] and insp_g1 != insp_g2, f"gen_t row 99 mismatch: {g2_rows}")

            return {
                "sqlite_version": v1["version"],
                "version_number": v1["version_number"],
                "source_id": v1["source_id"],
                "statements_replayed": len(stmts),
                "mismatches": 0,
                "utf8_surrogate_nonutf8_negzero": "PASS",
                "strict_json_zero_side_effect": "PASS",
                "inspect_db_rowid_seq_pragmas": "PASS",
            }
        finally:
            c1.close()
            c2.close()


def test_simfault_vfs(bin_path: str) -> dict:
    """Verify SimFaultVfs and kill all 8 destructive mutations + inspect_db isolation/EIO propagation."""
    c = OracleClient(bin_path)
    try:
        # 1. Real dirty volatile drop_unsynced + zombie handle freeze + active simfault inspect_db rejection
        ensure(c.call({"cmd": "simfault_reset"})["ok"], "initial reset failed")
        quoted_db = 'fault_"test".db'
        ensure(c.call({"cmd": "open", "path": quoted_db, "vfs": "simfault"})["ok"], "open quoted_db failed")

        # Reset & inspect_db on simfault MUST be refused while a simfault connection is open
        ensure(not c.call({"cmd": "simfault_reset"})["ok"], "expected reset refusal while open")
        r_bad_insp = c.call({"cmd": "inspect_db", "path": quoted_db, "vfs": "simfault"})
        ensure(not r_bad_insp["ok"], f"expected inspect_db refusal while simfault conn open: {r_bad_insp}")

        setup = c.call({
            "cmd": "exec_batch",
            "stmts": [
                "PRAGMA synchronous = FULL;",
                "CREATE TABLE kv(k INTEGER PRIMARY KEY, v TEXT);",
                "INSERT INTO kv VALUES (1, 'durable_row');",
            ],
        })
        ensure(setup["ok"] and all(sl[0]["rc"] == 0 for sl in setup["batch"]), f"setup failed: {setup}")
        dur_before = bytes.fromhex(c.call({"cmd": "simfault_read_durable", "path": quoted_db})["hex"])

        # Unknown fail_op / fail_errno / crash mode must return error (no silent fallback)
        ensure(not c.call({"cmd": "simfault_config", "fail_at_io": 1, "fail_op": "bogus"})["ok"], "unknown fail_op accepted")
        ensure(not c.call({"cmd": "simfault_config", "fail_at_io": 1, "fail_errno": "EINVAL"})["ok"], "unknown fail_errno accepted")
        ensure(not c.call({"cmd": "simfault_crash", "mode": "bogus_mode"})["ok"], "unknown crash mode accepted")

        # Under synchronous=OFF, COMMIT row 2 so dirty pages truly land in the volatile buffer (NOT durable),
        # then spill a rollback journal inside an open transaction so pre-crash handle has active hot-journal cleanup.
        dirty = c.call({
            "cmd": "exec_batch",
            "stmts": [
                "PRAGMA synchronous = OFF;",
                "INSERT INTO kv VALUES (2, 'unsynced_committed_row');",
                "PRAGMA cache_size = 1;",
                "BEGIN;",
                "INSERT INTO kv VALUES (3, hex(zeroblob(8192)));",
                "SELECT k, length(v) FROM kv ORDER BY k;",
            ],
        })
        ensure(dirty["ok"] and all(sl[0]["rc"] == 0 for sl in dirty["batch"]), f"dirty failed: {dirty}")
        pre_rows = [[col["v"] for col in row] for row in dirty["batch"][5][0]["rows"]]
        ensure(
            pre_rows == [[1, 11], [2, 22], [3, 16384]],
            f"pre-crash rows mismatch: {pre_rows}",
        )

        vol_before = bytes.fromhex(c.call({"cmd": "simfault_read_volatile", "path": quoted_db})["hex"])
        ensure(vol_before != dur_before, "expected volatile buffer to contain real unsynced dirty writes before crash")

        st_before = c.call({"cmd": "simfault_status"})
        f_q = next((f for f in st_before["files"] if f["name"] == quoted_db), None)
        ensure(st_before["ok"] and f_q is not None, f"quoted filename missing: {st_before}")
        ensure(f_q["pending_writes"] > 0, f"expected pending_writes > 0, got {f_q}")
        ensure(
            any(f["name"] == quoted_db + "-journal" for f in st_before["files"]),
            f"expected hot journal file before mid-tx crash: {st_before['files']}",
        )

        # Power loss freezes durable image BEFORE tearing down pre-crash handle (discarding cleanup writes)
        cr = c.call({"cmd": "simfault_crash", "mode": "drop_unsynced"})
        ensure(cr["ok"] and cr["affected"] >= 1, f"crash failed: {cr}")

        # Verify durable bytes equal pre-crash durable bytes (proves zombie handle cleanup did not mutate disk)
        dur_after = bytes.fromhex(c.call({"cmd": "simfault_read_durable", "path": quoted_db})["hex"])
        vol_after = bytes.fromhex(c.call({"cmd": "simfault_read_volatile", "path": quoted_db})["hex"])
        ensure(dur_after == dur_before, "durable image mutated after drop_unsynced/zombie teardown")
        ensure(vol_after == dur_before, "volatile image was not reverted to durable on drop_unsynced")

        # Pre-crash connection is gone
        r_after_crash = c.call({"cmd": "exec", "sql": "COMMIT;"})
        ensure(not r_after_crash["ok"], f"pre-crash connection was allowed to COMMIT: {r_after_crash}")

        # Fresh recovery sees ONLY row 1 (row 2 committed under synchronous=OFF MUST be gone!)
        insp = c.call({"cmd": "inspect_db", "path": quoted_db, "vfs": "simfault"})
        ensure(insp["ok"] and insp["dump_ok"], f"post-crash inspect failed: {insp}")
        ensure(insp["integrity_check"][0]["rows"] == [[{"t": "text", "v": "ok"}]], f"ic: {insp['integrity_check']}")
        kv_rows = [[col["v"] for col in row] for row in insp["tables"]["kv"][0]["rows"]]
        ensure(kv_rows == [[1, 1, "durable_row"]], f"expected only row 1 after drop_unsynced, got {kv_rows}")

        # 2. reorder_subset: deterministic strict-subset replay of pending writes
        def run_reorder_once(seed: int) -> tuple[bytes, bytes, bytes, int]:
            ensure(c.call({"cmd": "simfault_reset"})["ok"], "reset before reorder")
            ensure(c.call({"cmd": "open", "path": "reorder.db", "vfs": "simfault"})["ok"], "open reorder")
            r_s = c.call({
                "cmd": "exec_batch",
                "stmts": [
                    "PRAGMA page_size = 4096;",
                    "PRAGMA synchronous = FULL;",
                    "CREATE TABLE r(id INTEGER PRIMARY KEY, b BLOB);",
                    "INSERT INTO r VALUES (1, zeroblob(3000));",
                ],
            })
            ensure(r_s["ok"] and all(sl[0]["rc"] == 0 for sl in r_s["batch"]), f"reorder setup: {r_s}")
            base = bytes.fromhex(c.call({"cmd": "simfault_read_durable", "path": "reorder.db"})["hex"])
            r_u = c.call({
                "cmd": "exec_batch",
                "stmts": [
                    "PRAGMA synchronous = OFF;",
                    "INSERT INTO r VALUES (2, zeroblob(3000));",
                    "INSERT INTO r VALUES (3, zeroblob(3000));",
                    "INSERT INTO r VALUES (4, zeroblob(3000));",
                    "INSERT INTO r VALUES (5, zeroblob(3000));",
                    "INSERT INTO r VALUES (6, zeroblob(3000));",
                ],
            })
            ensure(r_u["ok"] and all(sl[0]["rc"] == 0 for sl in r_u["batch"]), f"reorder unsynced: {r_u}")
            vol = bytes.fromhex(c.call({"cmd": "simfault_read_volatile", "path": "reorder.db"})["hex"])
            st_r = c.call({"cmd": "simfault_status"})
            f_r = next(f for f in st_r["files"] if f["name"] == "reorder.db")
            ensure(f_r["pending_writes"] >= 5, f"expected >=5 pending writes, got {f_r}")
            cr_r = c.call({"cmd": "simfault_crash", "mode": "reorder_subset", "seed": seed})
            ensure(cr_r["ok"], f"reorder_subset failed: {cr_r}")
            after = bytes.fromhex(c.call({"cmd": "simfault_read_durable", "path": "reorder.db"})["hex"])
            return base, vol, after, cr_r["affected"]

        base1, vol1, sub1, aff1 = run_reorder_once(42)
        base2, vol2, sub2, aff2 = run_reorder_once(42)
        ensure(aff1 >= 1 and aff1 == aff2, f"reorder affected mismatch: {aff1} vs {aff2}")
        ensure(sub1 != base1 and sub1 != vol1, "reorder_subset must apply a strict non-empty subset (neither base nor full volatile)")
        ensure(sub1 == sub2, "reorder_subset must be deterministic for the same seed")

        # 3. xTruncate: verify unsynced truncate reverts on drop_unsynced and synced truncate persists
        ensure(c.call({"cmd": "simfault_reset"})["ok"], "reset before truncate")
        ensure(c.call({"cmd": "open", "path": "trunc.db", "vfs": "simfault"})["ok"], "open trunc")
        r_tr1 = c.call({
            "cmd": "exec_batch",
            "stmts": [
                "PRAGMA page_size = 4096;",
                "PRAGMA auto_vacuum = FULL;",
                "PRAGMA synchronous = FULL;",
                "CREATE TABLE tr(id INTEGER PRIMARY KEY, b BLOB);",
                "INSERT INTO tr VALUES (1, zeroblob(3500)), (2, zeroblob(3500)), (3, zeroblob(3500)), (4, zeroblob(3500)), (5, zeroblob(3500));",
            ],
        })
        ensure(r_tr1["ok"] and all(sl[0]["rc"] == 0 for sl in r_tr1["batch"]), f"trunc setup: {r_tr1}")
        st_big = c.call({"cmd": "simfault_status"})
        f_big = next(f for f in st_big["files"] if f["name"] == "trunc.db")
        big_len = f_big["durable_len"]
        ensure(big_len >= 6 * 4096, f"expected >= 6 pages before delete, got {big_len}")

        # Unsynced delete shrinks volatile_len via xTruncate while durable_len stays big_len
        r_tr_del = c.call({"cmd": "exec", "sql": "PRAGMA synchronous = OFF; DELETE FROM tr;"})
        ensure(r_tr_del["ok"] and all(s["rc"] == 0 for s in r_tr_del["results"]), f"trunc unsynced del: {r_tr_del}")
        st_shrunk = c.call({"cmd": "simfault_status"})
        f_shrunk = next(f for f in st_shrunk["files"] if f["name"] == "trunc.db")
        ensure(f_shrunk["volatile_len"] < big_len, f"expected volatile_len < {big_len}, got {f_shrunk}")
        ensure(f_shrunk["durable_len"] == big_len, f"expected durable_len == {big_len} before sync, got {f_shrunk}")

        # Crash reverts unsynced truncate
        ensure(c.call({"cmd": "simfault_crash", "mode": "drop_unsynced"})["ok"], "trunc crash")
        st_reverted = c.call({"cmd": "simfault_status"})
        f_rev = next(f for f in st_reverted["files"] if f["name"] == "trunc.db")
        ensure(f_rev["volatile_len"] == big_len and f_rev["durable_len"] == big_len, f"truncate not reverted: {f_rev}")

        # Now synced delete + follow-up synced write commits xTruncate into durable_len
        ensure(c.call({"cmd": "open", "path": "trunc.db", "vfs": "simfault"})["ok"], "reopen trunc")
        r_tr_sync = c.call({"cmd": "exec", "sql": "PRAGMA synchronous = FULL; DELETE FROM tr; INSERT INTO tr VALUES (99, X'01');"})
        ensure(r_tr_sync["ok"] and all(s["rc"] == 0 for s in r_tr_sync["results"]), f"trunc synced del: {r_tr_sync}")
        st_persisted = c.call({"cmd": "simfault_status"})
        f_pers = next(f for f in st_persisted["files"] if f["name"] == "trunc.db")
        ensure(f_pers["durable_len"] < big_len, f"expected synced durable_len < {big_len}, got {f_pers}")
        ensure(c.call({"cmd": "close"})["ok"], "close trunc")

        # 4. SQLITE_OPEN_DELETEONCLOSE with REAL temp file spill:
        #    verify temp slot APPEARS while active, DISAPPEARS on close AND on crash, for 70 normal + 70 crash rounds
        ensure(c.call({"cmd": "simfault_reset"})["ok"], "reset before temp_store test")
        for i in range(70):
            ensure(c.call({"cmd": "open", "path": "temp_reg.db", "vfs": "simfault"})["ok"], f"open normal round {i}")
            r_tmp = c.call({
                "cmd": "exec_batch",
                "stmts": [
                    "PRAGMA temp_store = FILE;",
                    "PRAGMA temp.cache_size = 1;",
                    "CREATE TEMP TABLE tt(x INTEGER, b BLOB);",
                    f"INSERT INTO tt VALUES ({i}, zeroblob(20000));",
                    "SELECT count(*) FROM tt;",
                ],
            })
            ensure(r_tmp["ok"] and all(sl[0]["rc"] == 0 for sl in r_tmp["batch"]), f"normal temp round {i}: {r_tmp}")
            if i == 0:
                st_live = c.call({"cmd": "simfault_status"})
                ensure(
                    any(f.get("delete_on_close") for f in st_live["files"]),
                    f"expected real DELETEONCLOSE temp file to appear in simfault_status: {st_live}",
                )
            ensure(c.call({"cmd": "close"})["ok"], f"close normal round {i}")
            if i in (0, 69):
                st_gone = c.call({"cmd": "simfault_status"})
                ensure(
                    not any(f.get("delete_on_close") for f in st_gone["files"]),
                    f"DELETEONCLOSE temp slot leaked after close on round {i}: {st_gone}",
                )

        # 70 rounds of crash with active temp spill (verifies crash reclaims DELETEONCLOSE temp slots)
        for i in range(70):
            ensure(c.call({"cmd": "open", "path": "temp_crash.db", "vfs": "simfault"})["ok"], f"open crash round {i}")
            r_tmp = c.call({
                "cmd": "exec_batch",
                "stmts": [
                    "PRAGMA temp_store = FILE;",
                    "PRAGMA temp.cache_size = 1;",
                    "CREATE TEMP TABLE tt(x INTEGER, b BLOB);",
                    f"INSERT INTO tt VALUES ({i}, zeroblob(20000));",
                ],
            })
            ensure(r_tmp["ok"] and all(sl[0]["rc"] == 0 for sl in r_tmp["batch"]), f"crash temp round {i}: {r_tmp}")
            if i == 0:
                st_live = c.call({"cmd": "simfault_status"})
                ensure(any(f.get("delete_on_close") for f in st_live["files"]), f"no temp file before crash: {st_live}")
            ensure(c.call({"cmd": "simfault_crash", "mode": "drop_unsynced"})["ok"], f"temp crash round {i}")
            if i in (0, 69):
                st_gone = c.call({"cmd": "simfault_status"})
                ensure(
                    not any(f.get("delete_on_close") for f in st_gone["files"]),
                    f"DELETEONCLOSE temp slot leaked after crash on round {i}: {st_gone}",
                )

        # 4b. Anonymous temp file slot isolation: exact name collision with `__anon_<K>` must NOT share slot
        anon_stmts = [
            "PRAGMA synchronous = FULL;",
            "CREATE TABLE keep(id INTEGER PRIMARY KEY, v TEXT);",
            "INSERT INTO keep VALUES (1, 'must_survive');",
            "PRAGMA temp_store = FILE;",
            "PRAGMA temp.cache_size = 1;",
            "CREATE TEMP TABLE tt(b BLOB);",
            "INSERT INTO tt VALUES (zeroblob(20000));",
        ]
        # Pass 1: measure exact `__anon_<K>` name generated by this deterministic write sequence after reset
        ensure(c.call({"cmd": "simfault_reset"})["ok"], "reset before anon collision probe")
        ensure(c.call({"cmd": "open", "path": "probe.db", "vfs": "simfault"})["ok"], "open probe")
        r_pr = c.call({"cmd": "exec_batch", "stmts": anon_stmts})
        ensure(r_pr["ok"] and all(sl[0]["rc"] == 0 for sl in r_pr["batch"]), f"probe temp failed: {r_pr}")
        st_pr = c.call({"cmd": "simfault_status"})
        anon_names = [f["name"] for f in st_pr["files"] if f["name"].startswith("__anon_")]
        ensure(len(anon_names) >= 1, f"expected __anon_* slot in {st_pr['files']}")
        colliding_name = anon_names[0]
        ensure(c.call({"cmd": "close"})["ok"], "close probe")

        # Pass 2: reset and run the exact same sequence on a named DB called `colliding_name`
        ensure(c.call({"cmd": "simfault_reset"})["ok"], "reset before exact anon collision")
        ensure(c.call({"cmd": "open", "path": colliding_name, "vfs": "simfault"})["ok"], "open colliding named DB")
        r_col = c.call({"cmd": "exec_batch", "stmts": anon_stmts})
        ensure(r_col["ok"] and all(sl[0]["rc"] == 0 for sl in r_col["batch"]), f"colliding test failed: {r_col}")
        st_col = c.call({"cmd": "simfault_status"})
        same_name_slots = [f for f in st_col["files"] if f["name"] == colliding_name]
        ensure(
            any(not f["delete_on_close"] for f in same_name_slots)
            and any(f["delete_on_close"] for f in same_name_slots),
            f"expected both named and anonymous slots with exact name {colliding_name}, got {same_name_slots}",
        )
        ensure(c.call({"cmd": "simfault_crash", "mode": "drop_unsynced"})["ok"], "colliding crash")
        # Persistent named DB `colliding_name` MUST survive crash with its row intact!
        insp_col = c.call({"cmd": "inspect_db", "path": colliding_name, "vfs": "simfault"})
        ensure(insp_col["ok"] and insp_col.get("dump_ok") is True, f"colliding DB lost on crash: {insp_col}")
        keep_rows = [[col["v"] for col in row] for row in insp_col["tables"]["keep"][0]["rows"]]
        ensure(keep_rows == [[1, 1, "must_survive"]], f"colliding DB rows corrupted: {keep_rows}")

        # 5. ENOSPC specifically targeting xWrite (`fail_op: "write"`)
        ensure(c.call({"cmd": "simfault_reset"})["ok"], "reset before ENOSPC")
        ensure(c.call({"cmd": "open", "path": "enospc.db", "vfs": "simfault"})["ok"], "open enospc")
        r_init = c.call({"cmd": "exec", "sql": "CREATE TABLE t(x BLOB); INSERT INTO t VALUES (zeroblob(100));"})
        ensure(r_init["ok"] and all(s["rc"] == 0 for s in r_init["results"]), f"enospc init: {r_init}")
        hit_enospc = False
        for offset in range(1, 20):
            st = c.call({"cmd": "simfault_status"})
            ensure(c.call({
                "cmd": "simfault_config",
                "fail_at_io": st["io_count"] + offset,
                "fail_op": "write",
                "fail_errno": "ENOSPC",
            })["ok"], "config ENOSPC")
            r_try = c.call({"cmd": "exec", "sql": "INSERT INTO t VALUES (zeroblob(8192));"})
            if r_try["results"][0]["rc"] == 13:
                hit_enospc = True
                break
        ensure(hit_enospc, "failed to trigger SQLITE_FULL (13) on xWrite")
        ensure(c.call({"cmd": "close"})["ok"], "close enospc")

        # 6. xSync failure -> exact extended_rc == 1034 (SQLITE_IOERR_FSYNC) + OutcomeUnknown latched
        ensure(c.call({"cmd": "simfault_reset"})["ok"], "reset before sync fail")
        ensure(c.call({"cmd": "open", "path": "syncfail.db", "vfs": "simfault"})["ok"], "open syncfail")
        r_sinit = c.call({"cmd": "exec", "sql": "PRAGMA synchronous = FULL; CREATE TABLE s(x INT);"})
        ensure(r_sinit["ok"] and all(s["rc"] == 0 for s in r_sinit["results"]), f"sync init: {r_sinit}")
        hit_sync = False
        for offset in range(1, 20):
            st = c.call({"cmd": "simfault_status"})
            ensure(c.call({
                "cmd": "simfault_config",
                "fail_at_io": st["io_count"] + offset,
                "fail_op": "sync",
                "fail_errno": "EIO",
            })["ok"], "config sync")
            r_sync = c.call({"cmd": "exec", "sql": f"INSERT INTO s VALUES ({offset});"})
            st_after = c.call({"cmd": "simfault_status"})
            if st_after["outcome_unknown"]:
                res0 = r_sync["results"][0]
                ensure(res0["extended_rc"] == 1034, f"expected SQLITE_IOERR_FSYNC (1034), got {res0}")
                hit_sync = True
                break
        ensure(hit_sync, "failed to trigger xSync failure (1034) -> OutcomeUnknown")
        ensure(c.call({"cmd": "close"})["ok"], "close syncfail")

        # 7. tear_sector where BOTH halves [0..256) and [256..512) changed -> exact new[0..256] + old[256..512]
        #    plus good_bytes=0 -> affected=0 and non-overlapping sector -> affected=0
        ensure(c.call({"cmd": "simfault_reset"})["ok"], "reset before tear")
        ensure(c.call({"cmd": "open", "path": "tear.db", "vfs": "simfault"})["ok"], "open tear")
        r_t1 = c.call({
            "cmd": "exec",
            "sql": "PRAGMA page_size=4096; PRAGMA synchronous=FULL; CREATE TABLE t(id INTEGER PRIMARY KEY, a BLOB); INSERT INTO t VALUES (1, zeroblob(2048));",
        })
        ensure(r_t1["ok"] and all(s["rc"] == 0 for s in r_t1["results"]), f"tear setup: {r_t1}")
        dur_before = bytes.fromhex(c.call({"cmd": "simfault_read_durable", "path": "tear.db"})["hex"])

        # Replace all 2048 zero bytes with 0x41 ('A') under synchronous=OFF so multiple 512B sectors change in BOTH halves
        r_t2 = c.call({
            "cmd": "exec",
            "sql": "PRAGMA synchronous=OFF; UPDATE t SET a = CAST(replace(hex(zeroblob(1024)), '00', 'AA') AS BLOB) WHERE id = 1;",
        })
        ensure(r_t2["ok"] and all(s["rc"] == 0 for s in r_t2["results"]), f"tear update: {r_t2}")
        vol_before = bytes.fromhex(c.call({"cmd": "simfault_read_volatile", "path": "tear.db"})["hex"])

        target_sec = -1
        nsecs = min(len(dur_before), len(vol_before)) // 512
        for sec in range(nsecs):
            s0 = sec * 512
            if dur_before[s0 : s0 + 256] != vol_before[s0 : s0 + 256] and dur_before[s0 + 256 : s0 + 512] != vol_before[s0 + 256 : s0 + 512]:
                target_sec = sec
                break
        ensure(target_sec >= 0, "failed to find a 512B sector with BOTH halves changed")

        cr_tear = c.call({"cmd": "simfault_crash", "mode": "tear_sector", "path": "tear.db", "sector": target_sec, "good_bytes": 256})
        ensure(cr_tear["ok"] and cr_tear["affected"] == 1, f"expected affected=1 for sector {target_sec}, got {cr_tear}")
        dur_after = bytes.fromhex(c.call({"cmd": "simfault_read_durable", "path": "tear.db"})["hex"])
        s0 = target_sec * 512
        ensure(
            dur_after[s0 : s0 + 256] == vol_before[s0 : s0 + 256],
            "torn sector first 256B did not match new volatile bytes exactly",
        )
        ensure(
            dur_after[s0 + 256 : s0 + 512] == dur_before[s0 + 256 : s0 + 512],
            "torn sector second 256B did not match old durable bytes exactly",
        )

        # good_bytes=0 must return affected == 0
        ensure(c.call({"cmd": "open", "path": "tear.db", "vfs": "simfault"})["ok"], "reopen tear for good_bytes=0")
        ensure(c.call({"cmd": "exec", "sql": "PRAGMA synchronous=OFF; UPDATE t SET a = zeroblob(2048) WHERE id = 1;"})["ok"], "unsynced update 2")
        cr_zero = c.call({"cmd": "simfault_crash", "mode": "tear_sector", "path": "tear.db", "sector": target_sec, "good_bytes": 0})
        ensure(cr_zero["ok"] and cr_zero["affected"] == 0, f"expected affected=0 for good_bytes=0, got {cr_zero}")

        # Non-overlapping sector must return affected == 0
        ensure(c.call({"cmd": "open", "path": "tear.db", "vfs": "simfault"})["ok"], "reopen tear for miss")
        ensure(c.call({"cmd": "exec", "sql": "PRAGMA synchronous=OFF; UPDATE t SET a = zeroblob(2048) WHERE id = 1;"})["ok"], "unsynced update 3")
        cr_miss = c.call({"cmd": "simfault_crash", "mode": "tear_sector", "path": "tear.db", "sector": 999, "good_bytes": 256})
        ensure(cr_miss["ok"] and cr_miss["affected"] == 0, f"expected affected=0 for sector 999, got {cr_miss}")

        # 8. inspect_db read EIO error propagation: sweep all offsets and verify EVERY triggered read EIO
        #    produces ok=False or dump_ok=False, including post-open read EIO inside integrity_check/table dump
        ensure(c.call({"cmd": "simfault_reset"})["ok"], "reset before inspect EIO")
        ensure(c.call({"cmd": "open", "path": "eio.db", "vfs": "simfault"})["ok"], "open eio")
        r_eio_init = c.call({
            "cmd": "exec",
            "sql": "PRAGMA synchronous=FULL; CREATE TABLE e(id INTEGER PRIMARY KEY, v BLOB); INSERT INTO e VALUES (1, zeroblob(6000));",
        })
        ensure(r_eio_init["ok"] and all(s["rc"] == 0 for s in r_eio_init["results"]), f"eio init: {r_eio_init}")
        ensure(c.call({"cmd": "close"})["ok"], "close eio")
        hit_post_open_dump_fail = False
        for offset in range(1, 25):
            st0 = c.call({"cmd": "simfault_status"})
            ensure(c.call({
                "cmd": "simfault_config",
                "fail_at_io": st0["io_count"] + offset,
                "fail_op": "read",
                "fail_errno": "EIO",
            })["ok"], "config read EIO")
            insp_eio = c.call({"cmd": "inspect_db", "path": "eio.db", "vfs": "simfault"})
            st1 = c.call({"cmd": "simfault_status"})
            if st1["injected_faults"] > st0["injected_faults"]:
                ensure(
                    (not insp_eio.get("ok")) or (insp_eio.get("dump_ok") is False),
                    f"read EIO at offset {offset} was NOT reflected in dump_ok: {insp_eio}",
                )
                if insp_eio.get("ok") is True and insp_eio.get("dump_ok") is False:
                    hit_post_open_dump_fail = True
        ensure(hit_post_open_dump_fail, "did not hit any post-open read EIO with dump_ok=False")

        return {
            "drop_unsynced_real_dirty_and_zombie_freeze": "PASS",
            "active_simfault_inspect_db_rejected": "PASS",
            "reorder_subset_strict_and_deterministic": "PASS",
            "xtruncate_unsynced_revert_and_synced_persist": "PASS",
            "delete_on_close_real_spill_70_close_70_crash": "PASS",
            "enospc_xwrite_rc13": "PASS",
            "sync_fsync_1034_outcome_unknown": "PASS",
            "tear_sector_both_halves_exact_and_zero_miss": "PASS",
            "inspect_db_read_eio_propagated": "PASS",
        }
    finally:
        c.close()


def main() -> int:
    if len(sys.argv) < 2:
        print("usage: self_test.py <path-to-sqlite_oracle>", file=sys.stderr)
        return 2
    bin_path = sys.argv[1]
    replay = test_c_to_c_replay_and_protocol(bin_path)
    fault = test_simfault_vfs(bin_path)
    print(json.dumps({"c_to_c_replay": replay, "simfault_vfs": fault}, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
