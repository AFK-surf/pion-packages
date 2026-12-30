#!/usr/bin/env python3
"""Verify (and optionally regenerate with --update) the 6 mandatory SQLite RIIP M0 counterexamples.

Never deletes or mutates committed `.db` fixtures during verification; generates fresh
copies in a temporary directory, byte-compares them against the committed fixtures, and
verifies the committed fixtures read-only. Never places side-effectful calls inside `assert`
so running under `python3 -O` executes every check.
"""

import argparse
import json
import os
import shutil
import struct
import sys
import tempfile

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.dirname(os.path.dirname(SCRIPT_DIR))
sys.path.insert(0, os.path.join(REPO_ROOT, "tools", "sqlite_oracle"))
from self_test import OracleClient, ensure  # noqa: E402


def check_batch_ok(res: dict, context: str) -> None:
    ensure(res.get("ok") is True, f"{context}: batch failed: {res}")
    for idx, stmt_list in enumerate(res["batch"]):
        for s in stmt_list:
            ensure(s["rc"] == 0, f"{context}: stmt[{idx}] failed with rc={s['rc']} errmsg={s.get('errmsg')}")


def verify_case_1_wal_64k(oracle: OracleClient) -> dict:
    """Case 1: 64 KiB page WAL DB: main-only / full WAL / last-1B truncated WAL -> all integrity_check ok, rows 0 / 1 / 0."""
    with tempfile.TemporaryDirectory(prefix="sqlite_ce1_") as td:
        db = os.path.join(td, "wal64k.db")
        wal = db + "-wal"
        ensure(oracle.call({"cmd": "open", "path": db})["ok"], "case1 open failed")
        res = oracle.call({
            "cmd": "exec_batch",
            "stmts": [
                "PRAGMA page_size = 65536;",
                "PRAGMA journal_mode = WAL;",
                "PRAGMA wal_autocheckpoint = 0;",
                "CREATE TABLE t(id INTEGER PRIMARY KEY, payload TEXT);",
                "PRAGMA wal_checkpoint(TRUNCATE);",
                "INSERT INTO t VALUES (1, 'committed_in_wal_only');",
                "PRAGMA page_size;",
            ],
        })
        check_batch_ok(res, "case1")
        actual_page_size = res["batch"][6][0]["rows"][0][0]["v"]
        ensure(actual_page_size == 65536, f"expected page_size=65536, got {actual_page_size}")
        ensure(os.path.exists(wal) and os.path.getsize(wal) > 65536, "expected non-empty 64KiB WAL")

        with open(db, "rb") as f:
            main_bytes = f.read()
        with open(wal, "rb") as f:
            wal_bytes = f.read()
        ensure(oracle.call({"cmd": "close"})["ok"], "case1 close failed")

        variants = {}
        for name, wdata in [
            ("main_only", None),
            ("full_wal", wal_bytes),
            ("wal_trunc_1b", wal_bytes[:-1]),
        ]:
            vdir = os.path.join(td, name)
            os.makedirs(vdir)
            vdb = os.path.join(vdir, "test.db")
            with open(vdb, "wb") as f:
                f.write(main_bytes)
            if wdata is not None:
                with open(vdb + "-wal", "wb") as f:
                    f.write(wdata)
            insp = oracle.call({"cmd": "inspect_db", "path": vdb, "readonly": False})
            ensure(insp["ok"] and insp.get("dump_ok") is True, f"inspect failed for {name}: {insp}")
            ic = insp["integrity_check"][0]["rows"][0][0]["v"]
            ensure(insp["tables"]["t"][0]["columns"][0] == "rowid", f"expected rowid column: {insp['tables']['t'][0]['columns']}")
            rows = [[col["v"] for col in row[1:]] for row in insp["tables"]["t"][0]["rows"]]
            variants[name] = {"integrity_check": ic, "committed_rows": len(rows), "rows": rows}

        ensure(variants["main_only"] == {"integrity_check": "ok", "committed_rows": 0, "rows": []}, f"main_only: {variants}")
        ensure(
            variants["full_wal"] == {"integrity_check": "ok", "committed_rows": 1, "rows": [[1, "committed_in_wal_only"]]},
            f"full_wal: {variants}",
        )
        ensure(variants["wal_trunc_1b"] == {"integrity_check": "ok", "committed_rows": 0, "rows": []}, f"wal_trunc_1b: {variants}")
        return {
            "page_size": actual_page_size,
            "wal_size_bytes": len(wal_bytes),
            "variants": variants,
            "pass": True,
        }


def verify_case_2_affinity_unary_plus(oracle: OracleClient) -> dict:
    """Case 2: t(a TEXT UNIQUE) with '5': a=5 -> 1 vs +a=5 -> 0."""
    ensure(oracle.call({"cmd": "open", "path": ":memory:"})["ok"], "case2 open failed")
    res = oracle.call({
        "cmd": "exec_batch",
        "stmts": [
            "CREATE TABLE t(a TEXT UNIQUE);",
            "INSERT INTO t VALUES ('5');",
            "SELECT count(*) FROM t WHERE a = 5;",
            "SELECT count(*) FROM t WHERE +a = 5;",
        ],
    })
    check_batch_ok(res, "case2")
    c_direct = res["batch"][2][0]["rows"][0][0]["v"]
    c_plus = res["batch"][3][0]["rows"][0][0]["v"]
    ensure(oracle.call({"cmd": "close"})["ok"], "case2 close failed")
    ensure(c_direct == 1 and c_plus == 0, f"expected (1, 0), got ({c_direct}, {c_plus})")
    return {"where_a_eq_5": c_direct, "where_plus_a_eq_5": c_plus, "pass": True}


def verify_case_3_int64_double_cmp(oracle: OracleClient) -> dict:
    """Case 3: 9007199254740993 = 9007199254740992.0 -> 0 (exact Int64/Double comparison)."""
    ensure(oracle.call({"cmd": "open", "path": ":memory:"})["ok"], "case3 open failed")
    res = oracle.call({
        "cmd": "exec_batch",
        "stmts": [
            "SELECT 9007199254740993 = 9007199254740992.0;",
            "SELECT 9007199254740993 > 9007199254740992.0;",
            "SELECT 9007199254740992 = 9007199254740992.0;",
        ],
    })
    check_batch_ok(res, "case3")
    eq_plus1 = res["batch"][0][0]["rows"][0][0]["v"]
    gt_plus1 = res["batch"][1][0]["rows"][0][0]["v"]
    eq_exact = res["batch"][2][0]["rows"][0][0]["v"]
    ensure(oracle.call({"cmd": "close"})["ok"], "case3 close failed")
    ensure(eq_plus1 == 0 and gt_plus1 == 1 and eq_exact == 1, f"case3 mismatch: {(eq_plus1, gt_plus1, eq_exact)}")
    return {
        "eq_2p53p1_vs_2p53f": eq_plus1,
        "gt_2p53p1_vs_2p53f": gt_plus1,
        "eq_2p53_vs_2p53f": eq_exact,
        "pass": True,
    }


def verify_case_4_insert_or_fail_vs_fk(oracle: OracleClient) -> dict:
    """Case 4: INSERT OR FAIL UNIQUE keeps prefix + failing BEFORE trigger; immediate FK ABORTs whole statement."""
    ensure(oracle.call({"cmd": "open", "path": ":memory:"})["ok"], "case4 open failed")
    res = oracle.call({
        "cmd": "exec_batch",
        "stmts": [
            "PRAGMA foreign_keys = ON;",
            "CREATE TABLE log(seq INTEGER PRIMARY KEY AUTOINCREMENT, msg TEXT);",
            "CREATE TABLE parent(id INTEGER PRIMARY KEY);",
            "INSERT INTO parent VALUES (1);",
            "CREATE TABLE u(id INTEGER PRIMARY KEY, k INTEGER UNIQUE);",
            "INSERT INTO u VALUES (10, 100);",
            "CREATE TRIGGER u_bi BEFORE INSERT ON u BEGIN INSERT INTO log(msg) VALUES ('u:' || NEW.id); END;",
            "INSERT OR FAIL INTO u VALUES (1, 1), (2, 100), (3, 3);",
            "SELECT id, k FROM u ORDER BY id;",
            "SELECT msg FROM log ORDER BY seq;",
            "CREATE TABLE child(id INTEGER PRIMARY KEY, pid INTEGER REFERENCES parent(id));",
            "CREATE TRIGGER c_bi BEFORE INSERT ON child BEGIN INSERT INTO log(msg) VALUES ('c:' || NEW.id); END;",
            "INSERT OR FAIL INTO child VALUES (1, 1), (2, 999);",
            "SELECT id, pid FROM child ORDER BY id;",
            "SELECT msg FROM log ORDER BY seq;",
        ],
    })
    ensure(res["ok"], f"case4 batch failed: {res}")
    for idx, stmt_list in enumerate(res["batch"]):
        if idx not in (7, 12):
            ensure(stmt_list[0]["rc"] == 0, f"case4 stmt[{idx}] failed: {stmt_list[0]}")

    u_fail = res["batch"][7][0]
    u_rows = [[c["v"] for c in r] for r in res["batch"][8][0]["rows"]]
    log_after_u = [r[0]["v"] for r in res["batch"][9][0]["rows"]]

    fk_fail = res["batch"][12][0]
    c_rows = [[c["v"] for c in r] for r in res["batch"][13][0]["rows"]]
    log_after_fk = [r[0]["v"] for r in res["batch"][14][0]["rows"]]
    ensure(oracle.call({"cmd": "close"})["ok"], "case4 close failed")

    ensure(u_fail["rc"] == 19 and u_fail["extended_rc"] == 2067, f"expected UNIQUE (2067), got {u_fail}")
    ensure(u_rows == [[1, 1], [10, 100]], f"expected prefix row kept, got {u_rows}")
    ensure(log_after_u == ["u:1", "u:2"], f"expected BEFORE trigger on failing row kept, got {log_after_u}")

    ensure(fk_fail["rc"] == 19 and fk_fail["extended_rc"] == 787, f"expected FK (787), got {fk_fail}")
    ensure(c_rows == [], f"expected whole FK stmt rolled back, got {c_rows}")
    ensure(log_after_fk == ["u:1", "u:2"], f"expected FK BEFORE triggers rolled back, got {log_after_fk}")

    return {
        "unique_rc": u_fail["extended_rc"],
        "unique_kept_rows": u_rows,
        "unique_kept_trigger_log": log_after_u,
        "fk_rc": fk_fail["extended_rc"],
        "fk_kept_rows": c_rows,
        "fk_kept_trigger_log": log_after_fk,
        "pass": True,
    }


def build_case_5_bytes(oracle: OracleClient, tmp_db: str) -> tuple[bytes, int, int, float, int]:
    ensure(oracle.call({"cmd": "open", "path": tmp_db})["ok"], "case5 open failed")
    res = oracle.call({
        "cmd": "exec_batch",
        "stmts": [
            "PRAGMA page_size = 512;",
            "PRAGMA auto_vacuum = NONE;",
            "CREATE TABLE low_occ(id INTEGER PRIMARY KEY, v TEXT);",
            "INSERT INTO low_occ VALUES (1, '1234567890123456789012345678901');",
            "CREATE TABLE bigkey(id INTEGER PRIMARY KEY, k TEXT);",
            "CREATE INDEX idx_bigkey_k ON bigkey(k);",
            "INSERT INTO bigkey VALUES (1, printf('%.*c', 20353, 'x'));",
        ],
    })
    check_batch_ok(res, "case5")
    roots = oracle.call({
        "cmd": "exec",
        "sql": "SELECT name, rootpage FROM sqlite_schema WHERE name IN ('low_occ', 'idx_bigkey_k') ORDER BY name;",
    })
    ensure(roots["ok"] and roots["results"][0]["rc"] == 0, f"case5 roots failed: {roots}")
    ensure(oracle.call({"cmd": "close"})["ok"], "case5 close failed")

    root_map = {r[0]["v"]: r[1]["v"] for r in roots["results"][0]["rows"]}
    low_root = root_map["low_occ"]
    idx_root = root_map["idx_bigkey_k"]

    with open(tmp_db, "rb") as f:
        data = bytearray(f.read())
    page_size = 512
    ensure(len(data) % page_size == 0, "512B page alignment broken")
    num_pages = len(data) // page_size

    low_off = (low_root - 1) * page_size
    low_leaf = data[low_off : low_off + page_size]
    ensure(low_leaf[0] == 0x0D, f"expected table leaf (0x0D), got {low_leaf[0]:#x}")
    ncell_leaf = struct.unpack(">H", low_leaf[3:5])[0]
    content_start = struct.unpack(">H", low_leaf[5:7])[0]
    used_bytes = 8 + 2 * ncell_leaf + (page_size - content_start)
    occupancy_pct = round(used_bytes * 100.0 / page_size, 2)

    p1_hdr = data[100:108]
    ensure(p1_hdr[0] == 0x0D, f"expected page 1 table leaf (0x0D), got {p1_hdr[0]:#x}")
    p1_ncell = struct.unpack(">H", p1_hdr[3:5])[0]
    p1_cstart = struct.unpack(">H", p1_hdr[5:7])[0]
    new_schema_leaf = bytearray(page_size)
    new_schema_leaf[0:8] = p1_hdr
    new_schema_leaf[8 : 8 + 2 * p1_ncell] = data[108 : 108 + 2 * p1_ncell]
    new_schema_leaf[p1_cstart:page_size] = data[p1_cstart:page_size]

    new_leaf_pgno = num_pages + 1
    data.extend(new_schema_leaf)

    # Rewrite Page 1 B-tree area [100..512) as valid ncell=0 interior table root (flag=0x05)
    data[100:page_size] = b"\x00" * (page_size - 100)
    data[100] = 0x05
    struct.pack_into(">H", data, 101, 0)
    struct.pack_into(">H", data, 103, 0)
    struct.pack_into(">H", data, 105, page_size)
    data[107] = 0
    struct.pack_into(">I", data, 108, new_leaf_pgno)

    # Sync DB header page count (offset 28), change counter (offset 24), AND version-valid-for (offset 92)!
    new_chg = struct.unpack(">I", data[24:28])[0] + 1
    struct.pack_into(">I", data, 24, new_chg)
    struct.pack_into(">I", data, 28, new_leaf_pgno)
    struct.pack_into(">I", data, 92, new_chg)

    idx_off = (idx_root - 1) * page_size
    idx_page = data[idx_off : idx_off + page_size]
    ensure(idx_page[0] == 0x0A, f"expected index leaf (0x0A), got {idx_page[0]:#x}")
    cell_ptr = struct.unpack(">H", idx_page[8:10])[0]
    p = cell_ptr
    for _ in range(9):
        b = idx_page[p]
        p += 1
        if not (b & 0x80):
            break
    first_ov = struct.unpack(">I", idx_page[p + 39 : p + 43])[0]
    ov_count = 0
    cur = first_ov
    while cur != 0:
        ov_count += 1
        cur = struct.unpack(">I", data[(cur - 1) * page_size : (cur - 1) * page_size + 4])[0]
        ensure(ov_count <= 100, "overflow cycle")

    return bytes(data), page_size, used_bytes, occupancy_pct, ov_count


def verify_case_5_pathological_512b_btree(oracle: OracleClient, committed_path: str, update: bool) -> dict:
    """Case 5: 512B page DB with 8.98% leaf + Page 1 ncell=0 interior root + 40-overflow-page index."""
    with tempfile.TemporaryDirectory(prefix="sqlite_ce5_") as td:
        tmp_db = os.path.join(td, "gen.db")
        gen_bytes, page_size, used_bytes, occupancy_pct, ov_count = build_case_5_bytes(oracle, tmp_db)

        if update:
            with open(committed_path, "wb") as f:
                f.write(gen_bytes)
        else:
            ensure(os.path.exists(committed_path), f"committed fixture missing: {committed_path}")
            with open(committed_path, "rb") as f:
                disk_bytes = f.read()
            ensure(disk_bytes == gen_bytes, f"committed {committed_path} differs from regenerated bytes (run with --update)")

        # Verify header change counter (24) == version-valid-for (92)
        chg = struct.unpack(">I", gen_bytes[24:28])[0]
        vvf = struct.unpack(">I", gen_bytes[92:96])[0]
        ensure(chg == vvf, f"header offset 24 ({chg}) != offset 92 ({vvf})")

        # Read-only verification directly on the committed fixture
        insp = oracle.call({"cmd": "inspect_db", "path": committed_path, "readonly": True})
        ensure(insp["ok"] and insp.get("dump_ok") is True, f"case5 inspect failed: {insp}")
        ic = insp["integrity_check"][0]["rows"][0][0]["v"]
        ensure(ic == "ok", f"expected integrity_check=ok, got {ic}")
        low_rows = insp["tables"]["low_occ"][0]["rows"]
        big_rows = insp["tables"]["bigkey"][0]["rows"]
        ensure(insp["tables"]["bigkey"][0]["columns"][0] == "rowid", "expected rowid on bigkey")
        ensure(len(low_rows) == 1 and len(big_rows) == 1 and len(big_rows[0][2]["v"]) == 20353, "case5 row mismatch")
        ensure(ov_count == 40, f"expected 40 overflow pages, got {ov_count}")
        ensure(used_bytes == 46 and occupancy_pct == 8.98, f"expected 46B (8.98%), got {used_bytes}B ({occupancy_pct}%)")

        return {
            "fixture_path": os.path.relpath(committed_path, REPO_ROOT),
            "file_bytes": len(gen_bytes),
            "page_size": page_size,
            "header_chg_eq_vvf": chg == vvf,
            "leaf_used_bytes": used_bytes,
            "leaf_occupancy_pct": occupancy_pct,
            "interior_root_pgno": 1,
            "interior_root_ncell": 0,
            "index_overflow_pages": ov_count,
            "integrity_check": ic,
            "byte_exact_with_committed": True,
            "pass": True,
        }


def verify_case_6_ignore_check_constraints(oracle: OracleClient, committed_path: str, update: bool) -> dict:
    """Case 6: 2-page DB with CHECK constraint violated via PRAGMA ignore_check_constraints = ON."""
    with tempfile.TemporaryDirectory(prefix="sqlite_ce6_") as td:
        tmp_db = os.path.join(td, "gen.db")
        ensure(oracle.call({"cmd": "open", "path": tmp_db})["ok"], "case6 open failed")
        res = oracle.call({
            "cmd": "exec_batch",
            "stmts": [
                "PRAGMA page_size = 4096;",
                "CREATE TABLE ck(id INTEGER PRIMARY KEY, x INTEGER CHECK(x > 0));",
                "PRAGMA ignore_check_constraints = ON;",
                "INSERT INTO ck VALUES (1, -42);",
            ],
        })
        check_batch_ok(res, "case6")
        ensure(oracle.call({"cmd": "close"})["ok"], "case6 close failed")

        with open(tmp_db, "rb") as f:
            gen_bytes = f.read()
        ensure(len(gen_bytes) == 8192, f"expected 2-page (8192B) DB, got {len(gen_bytes)}")

        if update:
            with open(committed_path, "wb") as f:
                f.write(gen_bytes)
        else:
            ensure(os.path.exists(committed_path), f"committed fixture missing: {committed_path}")
            with open(committed_path, "rb") as f:
                disk_bytes = f.read()
            ensure(disk_bytes == gen_bytes, f"committed {committed_path} differs from regenerated bytes (run with --update)")

        # Copy committed fixture to temp dir for rw integrity_check (never mutating committed file)
        verify_copy = os.path.join(td, "verify_copy.db")
        shutil.copy2(committed_path, verify_copy)
        insp = oracle.call({"cmd": "inspect_db", "path": verify_copy, "readonly": False})
        ensure(insp["ok"] and insp.get("dump_ok") is True, f"case6 inspect failed: {insp}")
        ic_rows = [r[0]["v"] for r in insp["integrity_check"][0]["rows"]]
        ensure(any("CHECK constraint failed" in msg for msg in ic_rows), f"expected CHECK failure, got {ic_rows}")
        ensure(insp["tables"]["ck"][0]["columns"][0] == "rowid", "expected rowid on ck")
        ck_rows = [[c["v"] for c in r[1:]] for r in insp["tables"]["ck"][0]["rows"]]
        ensure(ck_rows == [[1, -42]], f"case6 rows mismatch: {ck_rows}")

        return {
            "fixture_path": os.path.relpath(committed_path, REPO_ROOT),
            "file_bytes": len(gen_bytes),
            "pages": len(gen_bytes) // 4096,
            "integrity_check": ic_rows,
            "rows": ck_rows,
            "byte_exact_with_committed": True,
            "pass": True,
        }


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("oracle_bin", help="Path to compiled sqlite_oracle binary")
    parser.add_argument("--update", action="store_true", help="Overwrite committed .db fixtures with newly generated bytes")
    args = parser.parse_args()

    oracle = OracleClient(args.oracle_bin)
    try:
        report = {
            "case_1_wal_64k": verify_case_1_wal_64k(oracle),
            "case_2_affinity_unary_plus": verify_case_2_affinity_unary_plus(oracle),
            "case_3_int64_double_cmp": verify_case_3_int64_double_cmp(oracle),
            "case_4_insert_or_fail_vs_fk": verify_case_4_insert_or_fail_vs_fk(oracle),
            "case_5_pathological_512b_btree": verify_case_5_pathological_512b_btree(
                oracle, os.path.join(SCRIPT_DIR, "pathological_512b_btree.db"), args.update
            ),
            "case_6_ignore_check_constraints": verify_case_6_ignore_check_constraints(
                oracle, os.path.join(SCRIPT_DIR, "ignore_check_2page.db"), args.update
            ),
        }
        print(json.dumps(report, indent=2))
        return 0
    finally:
        oracle.close()


if __name__ == "__main__":
    sys.exit(main())
