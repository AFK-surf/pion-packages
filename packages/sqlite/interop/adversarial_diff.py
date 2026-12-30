#!/usr/bin/env python3
"""Compare Pion's Db API to the SQLite 3.55.0 shared library built by CI.

Set SQLITE_ORACLE_LIB (or pass --oracle-lib) to that library. With PIONC or
pionc on PATH, this script builds its driver. Set SQLITE_DIFF_DRIVER (or pass
--driver) to reuse a prebuilt driver.
"""

import argparse
from contextlib import contextmanager
import ctypes as C
from dataclasses import dataclass
import json
import os
from pathlib import Path
import random
import struct
import subprocess
import tempfile
import time

SQLITE_VERSION = b"3.55.0"
DEFAULT_SEED = 3550000
SMOKE_CASES = 128
ROW, DONE = 100, 101
UTF8, DETERMINISTIC = 1, 0x800
OPEN_READONLY, OPEN_READWRITE, OPEN_CREATE = 1, 2, 4

# C and Pion signatures are [extended error code, tick calls, boom calls, typed rows].
# These differences occur in both journal modes. Match both signatures exactly.
KNOWN_DIVERGENCES = {
    # C evaluates the suffix once per IN probe. Pion evaluates it per candidate.
    "tick-index-suffix": ([0, 1, 0, [["i1"]]], [0, 2, 0, []]),
    "tick-index-suffix-plus": ([0, 1, 0, []], [0, 2, 0, [["i1"]]]),
    # C uses a single prefix seek key. Pion falls back to scanning the index and
    # evaluates the volatile expression once per row (zero speculative planning calls).
    "tick-index-prefix": ([0, 1, 0, [["i1"]]], [0, 5, 0, [["i1"]]]),
    "tick-index-prefix-plus": ([0, 1, 0, [["i4"]]], [0, 5, 0, [["i4"]]]),
    # C evaluates the equality bound per a value. Pion evaluates it per index row.
    "group-index-tick": ([0, 2, 0, [["i1"]]], [0, 4, 0, [["i1"]]]),
    "group-index-tick-multiple-candidates": (
        [0, 2, 0, [["i1", "i2"]]], [0, 3, 0, [["i1", "i2"], ["i2", "i2"]]],
    ),
}


class Mismatch(Exception):
    pass


class Oracle:
    def __init__(self, library):
        lib = C.CDLL(str(library.resolve()))
        pointer, number, text = C.c_void_p, C.c_int, C.c_char_p
        i64 = C.c_int64
        scalar = C.CFUNCTYPE(None, pointer, number, C.POINTER(pointer))
        specs = {
            "libversion": (text,),
            "open_v2": (number, text, C.POINTER(pointer), number, text),
            "close": (number, pointer),
            "extended_errcode": (number, pointer),
            "prepare_v2": (number, pointer, text, number, C.POINTER(pointer), C.POINTER(text)),
            "bind_parameter_count": (number, pointer),
            "bind_null": (number, pointer, number),
            "bind_int64": (number, pointer, number, i64),
            "step": (number, pointer),
            "finalize": (number, pointer),
            "column_count": (number, pointer),
            "column_type": (number, pointer, number),
            "column_int64": (i64, pointer, number),
            "column_double": (C.c_double, pointer, number),
            "column_text": (pointer, pointer, number),
            "column_blob": (pointer, pointer, number),
            "column_bytes": (number, pointer, number),
            "create_function_v2": (
                number, pointer, text, number, number, pointer, scalar, pointer, pointer, pointer,
            ),
            "result_int64": (None, pointer, i64),
            "result_error": (None, pointer, text, number),
        }
        for name, (result, *args) in specs.items():
            function = getattr(lib, f"sqlite3_{name}")
            function.restype, function.argtypes = result, args
            setattr(self, name, function)
        if self.libversion() != SQLITE_VERSION:
            raise ValueError(f"expected SQLite 3.55.0, got {self.libversion()!r}")

        @scalar
        def tick(ctx, argc, argv):
            self.ticks += 1
            self.result_int64(ctx, self.ticks % 2)

        @scalar
        def boom(ctx, argc, argv):
            self.booms += 1
            self.result_error(ctx, b"boom", -1)

        self.tick, self.boom = tick, boom

    @contextmanager
    def connection(self, path, flags=OPEN_READWRITE | OPEN_CREATE):
        db = C.c_void_p()
        try:
            self.require(self.open_v2(os.fsencode(path), C.byref(db), flags, None), f"open {path.name}")
            for name, function, function_flags in (
                (b"tick", self.tick, UTF8), (b"boom", self.boom, UTF8 | DETERMINISTIC),
            ):
                self.require(
                    self.create_function_v2(db, name, 1, function_flags, None, function, None, None, None),
                    f"register {name!r}",
                )
            yield db
        finally:
            if db:
                self.require(self.close(db), "close")

    @staticmethod
    def require(code, operation):
        if code != 0:
            raise RuntimeError(f"C SQLite {operation} failed with code {code}")

    def query(self, db, sql, params=()):
        self.ticks = self.booms = 0
        stmt = C.c_void_p()
        tail = C.c_char_p()
        rows = []
        encoded = sql.encode()  # Keep the buffer behind tail alive.
        try:
            code = self.prepare_v2(db, encoded, -1, C.byref(stmt), C.byref(tail))
            if code == 0:
                if not stmt or tail.value.strip() or self.bind_parameter_count(stmt) != len(params):
                    raise ValueError(f"expected one statement with {len(params)} parameters: {sql}")
                for i, param in enumerate(params, 1):
                    bound = self.bind_null(stmt, i) if param is None else self.bind_int64(stmt, i, param)
                    self.require(bound, f"bind parameter {i}")
                while (code := self.step(stmt)) == ROW:
                    rows.append([self.cell(stmt, i) for i in range(self.column_count(stmt))])
            code = 0 if code == DONE else self.extended_errcode(db)
            return [code, self.ticks, self.booms, rows]
        finally:
            self.finalize(stmt)

    def cell(self, stmt, i):
        kind = self.column_type(stmt, i)
        if kind == 1:
            return f"i{self.column_int64(stmt, i)}"
        if kind == 2:
            bits, = struct.unpack("=q", struct.pack("=d", self.column_double(stmt, i)))
            return f"r{bits}"
        if kind in (3, 4):
            # Pass the byte count explicitly so embedded NUL and empty values survive.
            data = (self.column_text if kind == 3 else self.column_blob)(stmt, i)
            return ("t" if kind == 3 else "b") + C.string_at(data, self.column_bytes(stmt, i)).hex()
        if kind == 5:
            return "n"
        raise ValueError(f"unknown SQLite column type {kind}")


@dataclass(frozen=True)
class Case:
    name: str
    sql: str
    params: tuple = ()
    code: int = 0


def fixed_cases():
    yield Case("value-types", "SELECT NULL, '', X'', X'610062', 'a' || char(0) || 'b', -1, 1.5")
    yield Case("create-probe", "CREATE TABLE t(a INT, b INT, c INT)")
    yield Case("probe-index", "CREATE INDEX ix ON t(a,b,c)")
    yield Case("populate-probe", "INSERT INTO t VALUES (1,1,1),(1,1,0),(1,2,1),(2,1,1),(NULL,1,1)")
    yield Case("tick-index-suffix", "SELECT rowid FROM t INDEXED BY ix WHERE a=1 AND b IN (SELECT 1) AND c=tick(0)")
    yield Case("tick-index-suffix-plus", "SELECT rowid FROM t INDEXED BY ix WHERE a=1 AND b IN (SELECT 1) AND c=tick(0)+1")
    yield Case("tick-index-suffix-single", "SELECT rowid FROM t INDEXED BY ix WHERE a=2 AND b IN (SELECT 1) AND c=tick(0)")
    yield Case("tick-index-prefix-plus", "SELECT rowid FROM t INDEXED BY ix WHERE a=tick(0)+1 AND b IN (SELECT 1) AND c=1")
    yield Case("tick-index-prefix", "SELECT rowid FROM t INDEXED BY ix WHERE a=tick(0) AND b IN (SELECT 1) AND c=1 ORDER BY rowid")
    yield Case("boom-join-key", "SELECT t.rowid FROM json_each('[1]') j CROSS JOIN t INDEXED BY ix WHERE t.a=boom(j.value)", code=1)
    yield Case("boom-join-short-circuit", "SELECT t.rowid FROM json_each('[1]') j CROSS JOIN t INDEXED BY ix WHERE 0 AND t.a=boom(j.value)")
    yield Case("join-expr-key", "SELECT j.key,t.rowid FROM json_each('[[1],[2],[null]]') j CROSS JOIN t INDEXED BY ix WHERE t.a=json_extract(j.value,'$[0]') AND t.b=1 ORDER BY j.key,t.rowid")

    yield Case("create-single-probe", "CREATE TABLE single_probe(a INT,b INT,c INT)")
    yield Case("single-probe-index", "CREATE INDEX single_ix ON single_probe(a,b,c)")
    yield Case("populate-single-probe", "INSERT INTO single_probe VALUES (1,1,2),(1,2,2),(2,1,2)")
    yield Case(
        "tick-index-suffix-plus-single",
        "SELECT rowid FROM single_probe INDEXED BY single_ix WHERE a=1 AND b IN (SELECT 1) AND c=tick(0)+1",
    )
    yield Case(
        "group-index-tick-multiple-candidates",
        "SELECT a,c FROM single_probe INDEXED BY single_ix WHERE a IN (1,2) AND b=tick(0) AND c=2 GROUP BY a,c",
    )
    yield Case(
        "group-index-tick-single",
        "SELECT a,c FROM single_probe INDEXED BY single_ix WHERE a IN (2) AND b=tick(0) AND c=2 GROUP BY a,c",
    )

    for action in ("SELECT b FROM", "DELETE FROM"):
        for value, params in (("NULL", ()), ("?1", (None,))):
            for expression in ("abs(-9223372036854775808)", "json_extract('!','$')", "boom(0)"):
                rhs = f"b IN (SELECT {expression})"
                name = f"{action.split()[0].lower()}/{value}/{expression}"
                yield Case(f"null-prefix/{name}", f"{action} t INDEXED BY ix WHERE a={value} AND {rhs}", params)
                yield Case(f"null-suffix/{name}", f"{action} t INDEXED BY ix WHERE a=1 AND {rhs} AND c={value}", params, 1)
    yield Case("rows-after-delete", "SELECT rowid,a,b,c FROM t ORDER BY rowid")

    yield Case("create-items", "CREATE TABLE items(k INT NOT NULL,id INT NOT NULL,PRIMARY KEY(k,id))")
    yield Case("populate-items", "INSERT INTO items VALUES (1,2),(1,1)")
    yield Case("create-logs", "CREATE TABLE logs(id INTEGER PRIMARY KEY,n INT,payload TEXT)")
    yield Case("populate-logs", "INSERT INTO logs VALUES (1,1,'1'),(2,-9223372036854775808,'!')")
    compound = (
        "SELECT i.id FROM items i INDEXED BY sqlite_autoindex_items_1 WHERE i.k=1 AND i.id IN "
        "(SELECT 1 UNION ALL SELECT id FROM (SELECT id FROM items WHERE k=1 ORDER BY id DESC LIMIT 1) UNION ALL SELECT 2)"
    )
    for expr in ("abs(n)", "json_extract(payload,'$')", "tick(0)"):
        scan = f"SELECT id FROM logs NOT INDEXED WHERE {expr} >= 0"
        correlated = compound + f" AND (SELECT {expr} FROM logs WHERE logs.id=i.id) >= 0"
        for label, sql in (("scan", scan), ("compound-correlated", correlated)):
            yield Case(f"limit/{label}/{expr}", sql + " LIMIT 1")
            yield Case(f"offset/{label}/{expr}", sql + " LIMIT 1 OFFSET 1", code=0 if expr == "tick(0)" else 1)

    yield Case("create-groups", "CREATE TABLE g(a INT,b INT,c INT,d INT,e INT)")
    yield Case("group-index", "CREATE INDEX gx ON g(a,b,c,d DESC)")
    yield Case("populate-groups", "INSERT INTO g VALUES (2,1,0,0,0),(1,1,0,1,9223372036854775807),(1,1,0,2,1),(1,1,0,3,-1)")
    yield Case("group-index-order", "SELECT a,c,json_group_array(d),sum(e) FROM g INDEXED BY gx WHERE a IN (1,2) AND b>=0 GROUP BY a,c")
    yield Case("group-other-order-overflows", "SELECT a,c,json_group_array(d),sum(e) FROM g NOT INDEXED WHERE a=1 AND b>=0 GROUP BY a,c", code=1)
    yield Case("group-index-tick", "SELECT a FROM g INDEXED BY gx WHERE a IN (1,2) AND b=tick(0) GROUP BY a,c")
    yield Case("index-order-desc", "SELECT a,b,c,d FROM g INDEXED BY gx WHERE a=1 ORDER BY b,c,d DESC LIMIT 2")
    yield Case("rowid-range", "SELECT rowid,d FROM g WHERE rowid>?1 ORDER BY rowid DESC LIMIT 2", (1,))
    yield Case("create-without-rowid", "CREATE TABLE w(a INT,b INT,c INT,v TEXT,PRIMARY KEY(a,b,c)) WITHOUT ROWID")
    yield Case("populate-without-rowid", "INSERT INTO w VALUES (1,1,2,'b'),(2,0,1,'d'),(1,2,0,'c'),(1,1,1,'a')")
    yield Case("row-value-range", "SELECT a,b,c,v FROM w WHERE (a,b,c)>(?1,?2,?3) ORDER BY a,b,c LIMIT 2", (1, 1, 1))
    yield Case("without-rowid-order", "SELECT a,b,c,v FROM w WHERE a=1 ORDER BY b DESC,c DESC LIMIT 2")

    yield Case("create-fts5", "CREATE VIRTUAL TABLE f USING fts5(body)")
    yield Case("populate-fts5", "INSERT INTO f(rowid,body) VALUES (3,'alpha'),(1,'beta'),(2,'alpha')")
    yield Case("fts5-rowid-desc", "SELECT rowid,body FROM f WHERE rowid>0 ORDER BY rowid DESC LIMIT 1")
    yield Case("fts5-match-desc", "SELECT rowid,body FROM f WHERE f MATCH 'alpha' AND rowid>0 ORDER BY rowid DESC LIMIT 1")
    yield Case("create-rtree", "CREATE VIRTUAL TABLE rt USING rtree(id,lo,hi)")
    yield Case("populate-rtree", "INSERT INTO rt VALUES (3,3,4),(1,1,2),(2,2,3)")
    yield Case("rtree-rowid-desc", "SELECT rowid,id,lo,hi FROM rt WHERE rowid>0 ORDER BY rowid DESC LIMIT 1")
    yield Case("rtree-id-desc", "SELECT id FROM rt WHERE id>0 ORDER BY id DESC LIMIT 1")

    yield Case("create-trigger-base", "CREATE TABLE source(x INT, y INT)")
    yield Case("create-trigger-log", "CREATE TABLE audit(v INT)")
    yield Case(
        "create-forward-cte-trigger",
        "CREATE TRIGGER tr1 AFTER INSERT ON source BEGIN "
        "INSERT INTO audit WITH q AS (SELECT x FROM source), source(x,y) AS (VALUES(6,8)) SELECT * FROM q; "
        "INSERT INTO audit VALUES(NEW.[x]); END",
    )
    yield Case(
        "create-keyword-trigger",
        'CREATE TRIGGER tr2 AFTER UPDATE OF `X` ON source WHEN OLD."x" != NEW.X '
        'BEGIN INSERT INTO audit VALUES(NEW.`x`); END',
    )
    yield Case("rename-keyword", 'ALTER TABLE source RENAME COLUMN x TO "order"')
    yield Case("fire-insert-trigger", "INSERT INTO source VALUES(42,8)")
    yield Case("fire-update-trigger", 'UPDATE source SET "order"=99')
    yield Case("trigger-effects", "SELECT v FROM audit ORDER BY rowid")


def instr_cases():
    """Each operand pair as text/text, text/blob, blob/text, and blob/blob."""
    for name, hay, need in (
        ("continuation-needle-later", "61c3a9", "a9"),
        ("continuation-needle-first", "a961a9", "a9"),
        ("continuation-needle-second-match", "a961a962", "a962"),
        ("continuation-needle-whole", "a9a9", "a9a9"),
        ("continuation-needle-longer", "a9", "a9a9"),
        ("invalid-utf8-lead", "c2c261", "c261"),
        ("invalid-utf8-mixed", "80806180ff62", "ff62"),
        ("truncated-character-needle", "61e4bda0", "e4bd"),
        ("needle-longer", "61", "6162"),
        ("needle-empty", "6162", ""),
        ("haystack-empty", "", "61"),
        ("both-empty", "", ""),
        ("embedded-nul", "61006200", "6200"),
        ("almost-match-long", "61" * 70 + "c3a9" + "61" * 20 + "62", "61" * 20 + "62"),
    ):
        operands = [(f"CAST(X'{value}' AS TEXT)", f"X'{value}'") for value in (hay, need)]
        columns = ",".join(f"instr({h},{n})" for h in operands[0] for n in operands[1])
        yield Case(f"instr/{name}", f"SELECT {columns}")


def predicate_mutation_cases():
    """Automated predicate-safety mutation suite across index/rowid/IN/DML tuple-IN.

    Uses 100% synthetic table/column names and wraps fast-path predicates before
    and after with non-deterministic `tick(0)`, `abs(-9223372036854775808)`, and
    `json_extract('bad', '$')` across ordinary and WITHOUT ROWID tables,
    including DML with RETURNING.
    """
    yield Case("mut-create-ord", "CREATE TABLE mut_ord(id INTEGER PRIMARY KEY, k1 INT, k2 INT, val INT)")
    yield Case("mut-idx-ord", "CREATE INDEX idx_mut_ord ON mut_ord(k1, k2)")
    yield Case("mut-pop-ord", "INSERT INTO mut_ord VALUES (1,1,1,10),(2,1,2,20),(3,2,1,30),(4,2,2,40)")
    yield Case("mut-create-wr", "CREATE TABLE mut_wr(k1 INT, k2 INT, val INT, PRIMARY KEY(k1, k2)) WITHOUT ROWID")
    yield Case("mut-pop-wr", "INSERT INTO mut_wr VALUES (1,1,10),(1,2,20),(2,1,30),(2,2,40)")
    yield Case("mut-create-tick", "CREATE TABLE mut_tick_ord(id INTEGER PRIMARY KEY, k1 INT, k2 INT)")
    yield Case("mut-idx-tick", "CREATE INDEX idx_mut_tick_ord ON mut_tick_ord(k1, k2)")
    yield Case("mut-pop-tick", "INSERT INTO mut_tick_ord VALUES (1,1,1),(2,1,2),(3,1,3)")
    yield Case("mut-create-sel-ord", "CREATE TABLE mut_sel_ord(k1 INT, k2 INT)")
    yield Case("mut-idx-sel-ord", "CREATE INDEX idx_mut_sel_ord ON mut_sel_ord(k1, k2)")
    yield Case("mut-pop-sel-ord", "INSERT INTO mut_sel_ord VALUES (1,2),(2,1)")
    yield Case("mut-create-sel-wr", "CREATE TABLE mut_sel_wr(k1 INT, k2 INT, PRIMARY KEY(k1, k2)) WITHOUT ROWID")
    yield Case("mut-pop-sel-wr", "INSERT INTO mut_sel_wr VALUES (1,2),(2,1)")
    yield Case("mut-create-sink", "CREATE TABLE mut_sink(src TEXT, k2 INT)")
    yield Case("mut-create-dml-ord", "CREATE TABLE mut_dml_ord(id INTEGER PRIMARY KEY, k1 INT, k2 INT, val INT)")
    yield Case("mut-idx-dml-ord", "CREATE UNIQUE INDEX idx_mut_dml_ord ON mut_dml_ord(k1, k2)")
    yield Case("mut-pop-dml-ord", "INSERT INTO mut_dml_ord VALUES (1,1,1,10),(2,1,2,20),(3,2,1,30),(4,2,2,40)")
    yield Case("mut-create-dml-wr", "CREATE TABLE mut_dml_wr(k1 INT, k2 INT, val INT, PRIMARY KEY(k1, k2)) WITHOUT ROWID")
    yield Case("mut-pop-dml-wr", "INSERT INTO mut_dml_wr VALUES (1,1,10),(1,2,20),(2,1,30),(2,2,40)")

    err_wrappers = (
        ("overflow", "abs(-9223372036854775808)"),
        ("badjson", "json_extract('bad', '$')"),
    )

    select_targets = (
        ("ord-idx-eq-hit", "mut_ord", "k1, k2, val", "k1 = 1", "k1, k2", True),
        ("ord-idx-eq-miss", "mut_ord", "k1, k2, val", "k1 = 99", "k1, k2", False),
        ("ord-idx-rng-hit", "mut_ord", "k1, k2, val", "k1 = 1 AND k2 >= 1", "k1, k2", True),
        ("ord-idx-rng-miss", "mut_ord", "k1, k2, val", "k1 = 1 AND k2 > 99", "k1, k2", False),
        ("ord-rowid-gt-hit", "mut_ord", "id, val", "id > 1", "id", True),
        ("ord-rowid-btw-hit", "mut_ord", "id, val", "id BETWEEN 1 AND 3", "id", True),
        ("ord-rowid-gt-miss", "mut_ord", "id, val", "id > 99", "id", False),
        ("ord-in-list-hit", "mut_ord", "k1, k2, val", "k1 IN (1, 2)", "k1, k2", True),
        ("ord-in-list-miss", "mut_ord", "k1, k2, val", "k1 IN (98, 99)", "k1, k2", False),
        ("ord-in-sub-hit", "mut_ord", "k1, k2, val", "k1 IN (SELECT 1 UNION ALL SELECT 2)", "k1, k2", True),
        ("ord-in-sub-miss", "mut_ord", "k1, k2, val", "k1 IN (SELECT 99)", "k1, k2", False),
        ("wr-pk-eq-hit", "mut_wr", "k1, k2, val", "k1 = 1", "k1, k2", True),
        ("wr-pk-eq-miss", "mut_wr", "k1, k2, val", "k1 = 99", "k1, k2", False),
        ("wr-pk-rng-hit", "mut_wr", "k1, k2, val", "k1 = 1 AND k2 >= 1", "k1, k2", True),
        ("wr-pk-rng-miss", "mut_wr", "k1, k2, val", "k1 = 1 AND k2 > 99", "k1, k2", False),
        ("wr-in-list-hit", "mut_wr", "k1, k2, val", "k1 IN (1, 2)", "k1, k2", True),
        ("wr-in-sub-hit", "mut_wr", "k1, k2, val", "k1 IN (SELECT 1 UNION ALL SELECT 2)", "k1, k2", True),
    )

    for label, table, proj, pred, order_by, has_match in select_targets:
        for wname, wexpr in err_wrappers:
            yield Case(
                f"mut-sel-pre/{label}/{wname}",
                f"SELECT {proj} FROM {table} WHERE {wexpr} AND {pred} ORDER BY {order_by}",
                code=1,
            )
            if has_match:
                yield Case(
                    f"mut-sel-post/{label}/{wname}",
                    f"SELECT {proj} FROM {table} WHERE {pred} AND {wexpr} ORDER BY {order_by}",
                    code=1,
                )
        yield Case(
            f"mut-sel-post/{label}/tick",
            f"SELECT {proj} FROM {table} WHERE {pred} AND tick(0) ORDER BY {order_by}",
        )

    # Selective index seek / covering GROUP BY parity with C SQLite 3.55.0:
    # per-row guarded CASE errors, leading tick(0), and scalar-subquery GROUP BY.
    for tlabel, table in (("ord", "mut_sel_ord"), ("wr", "mut_sel_wr")):
        for wname, wexpr in err_wrappers:
            yield Case(
                f"mut-sel-case/{tlabel}/{wname}",
                f"SELECT k2 FROM {table} WHERE CASE WHEN k1=2 THEN {wexpr} ELSE 1 END AND k1=1",
            )
        yield Case(
            f"mut-sel-tick-eq/{tlabel}",
            f"SELECT k2 FROM {table} WHERE tick(0) AND k1=1",
        )
        yield Case(
            f"mut-sel-tick-insert/{tlabel}",
            f"INSERT INTO mut_sink SELECT '{tlabel}', k2 FROM {table} WHERE tick(0) AND k1=1",
        )
        yield Case(
            f"mut-sel-tick-group/{tlabel}",
            f"SELECT k1 FROM {table} WHERE tick(0) GROUP BY k1",
        )
        yield Case(
            f"mut-sel-subq-group/{tlabel}",
            f"SELECT k1 FROM {table} WHERE k1=(SELECT coalesce(?1,'')) GROUP BY k1 ORDER BY k1",
            params=(1,),
        )
    yield Case("mut-sel-sink-verify", "SELECT src, k2 FROM mut_sink ORDER BY src, k2")

    # Prefix and suffix tick(0) where every row satisfies the base fast-path predicate.
    for label, pred in (
        ("idx-eq", "k1 = 1"),
        ("idx-rng", "k1 = 1 AND k2 >= 1"),
        ("rowid-rng", "id > 0"),
        ("in-list", "k1 IN (1, 9)"),
        ("in-sub", "k1 IN (SELECT 1)"),
    ):
        yield Case(
            f"mut-tick-pre/{label}",
            f"SELECT id, k1, k2 FROM mut_tick_ord WHERE tick(0) AND {pred} ORDER BY id",
        )
        yield Case(
            f"mut-tick-post/{label}",
            f"SELECT id, k1, k2 FROM mut_tick_ord WHERE {pred} AND tick(0) ORDER BY id",
        )

    # DML (UPDATE / DELETE with RETURNING) on ordinary and WITHOUT ROWID tables.
    dml_preds = (
        ("idx-eq-hit", "k1 = 1 AND k2 = 1", True),
        ("idx-eq-miss", "k1 = 9 AND k2 = 9", False),
        ("in-list-hit", "k1 IN (1, 2)", True),
        ("in-list-miss", "k1 IN (98, 99)", False),
        ("tuple-in-hit", "(k1, k2) IN (VALUES (1, 1), (2, 1))", True),
        ("tuple-in-miss", "(k1, k2) IN (VALUES (9, 9))", False),
    )
    for tlabel, table in (("ord", "mut_dml_ord"), ("wr", "mut_dml_wr")):
        for plabel, pred, has_match in dml_preds:
            for dml_kind, head in (
                ("upd", f"UPDATE {table} SET val = val + 1 WHERE"),
                ("del", f"DELETE FROM {table} WHERE"),
            ):
                for wname, wexpr in err_wrappers:
                    yield Case(
                        f"mut-dml-pre/{tlabel}/{dml_kind}/{plabel}/{wname}",
                        f"{head} {wexpr} AND {pred} RETURNING k1, k2, val",
                        code=1,
                    )
                    if has_match:
                        yield Case(
                            f"mut-dml-post/{tlabel}/{dml_kind}/{plabel}/{wname}",
                            f"{head} {pred} AND {wexpr} RETURNING k1, k2, val",
                            code=1,
                        )
        # Non-erroring DML with tick(0) suffix + RETURNING on tuple-IN and index seek.
        yield Case(
            f"mut-dml-post/{tlabel}/upd/tuple-in/tick",
            f"UPDATE {table} SET val = val + 100 WHERE (k1, k2) IN (VALUES (1, 1), (1, 2)) AND tick(0) RETURNING k1, k2, val",
        )
        yield Case(
            f"mut-dml-post/{tlabel}/del/tuple-in/tick",
            f"DELETE FROM {table} WHERE (k1, k2) IN (VALUES (2, 1), (2, 2)) AND tick(0) RETURNING k1, k2, val",
        )
        yield Case(
            f"mut-dml-post/{tlabel}/del/idx-eq/tick",
            f"DELETE FROM {table} WHERE k1 = 9 AND k2 = 9 AND tick(0) RETURNING k1, k2, val",
        )
        yield Case(
            f"mut-dml-verify/{tlabel}",
            f"SELECT k1, k2, val FROM {table} ORDER BY k1, k2",
        )


def generated_cases(seed, count):
    rng = random.Random(seed)
    yield Case("create-generated-left", "CREATE TABLE l(id INTEGER PRIMARY KEY,a INT,b INT,c INT)")
    yield Case("create-generated-right", "CREATE TABLE r(id INTEGER PRIMARY KEY,a INT,b INT)")
    yield Case("generated-composite", "CREATE INDEX lab ON l(a,b,c DESC)")
    yield Case("generated-partial", "CREATE INDEX lnonnull ON l(b,a) WHERE b IS NOT NULL")
    for table, width in (("l", 3), ("r", 2)):
        rows = []
        for rowid in range(1, 31):
            values = [str(rowid)] + [rng.choice(("NULL", "0", "1", "2", "3", "4")) for _ in range(width)]
            rows.append(f"({','.join(values)})")
        yield Case(f"populate-generated-{table}", f"INSERT INTO {table} VALUES {','.join(rows)}")

    # Cycle shapes for coverage. Randomize bound values, membership, and scan
    # direction within each shape. ORDER BY includes a unique tiebreaker.
    for i in range(count):
        a, b, c = (rng.choice((None, 0, 1, 2, 3, 4)) for _ in range(3))
        limit = rng.randint(1, 9)
        direction = rng.choice(("ASC", "DESC"))
        shape = i % 8
        if shape == 0:
            sql = f"SELECT id,a,b,c FROM l INDEXED BY lab WHERE a=?1 AND b IN (?2,?3) ORDER BY b {direction},c DESC,id LIMIT {limit}"
            params = (a, b, c)
        elif shape == 1:
            sql = f"SELECT l.id,r.id,l.b FROM l JOIN r ON l.a=r.a WHERE r.b IS ?1 ORDER BY r.id {direction},l.id LIMIT {limit}"
            params = (b,)
        elif shape == 2:
            sql = f"SELECT id,b FROM l WHERE a IN (SELECT a FROM r WHERE b IS ?1) ORDER BY b {direction},id LIMIT {limit}"
            params = (b,)
        elif shape == 3:
            sql = f"SELECT a,b,count(*),sum(c) FROM l WHERE c IS NOT ?1 GROUP BY a,b ORDER BY a {direction},b LIMIT {limit}"
            params = (c,)
        elif shape == 4:
            sql = f"SELECT id,a,b FROM l INDEXED BY lnonnull WHERE b IS NOT NULL AND b>=?1 ORDER BY b {direction},a,id LIMIT {limit}"
            params = (b,)
        elif shape == 5:
            sql = f"SELECT l.id,r.id FROM l LEFT JOIN r ON r.a=l.a AND r.b IS ?1 WHERE l.b IS ?2 ORDER BY l.id {direction},r.id LIMIT {limit}"
            params = (a, b)
        elif shape == 6:
            sql = f"SELECT id,a,b,c FROM l WHERE (a,b)>(?1,?2) ORDER BY a,b,c DESC,id LIMIT {limit}"
            params = (a, b)
        else:
            sql = f"SELECT a,count(*),sum(c) FROM l WHERE b IN (?1,?2) GROUP BY a HAVING count(*)>=?3 ORDER BY a {direction} LIMIT {limit}"
            params = (b, c, rng.randint(1, 3))
        yield Case(f"generated-{i:04d}", sql, params)


def verify_reopen(oracle, path, mode):
    if not path.is_file() or path.stat().st_size == 0:
        raise Mismatch(f"{path.name}: missing or empty database after close")
    checks = {
        "PRAGMA integrity_check": [["t6f6b"]],  # SQLite text "ok".
        "PRAGMA journal_mode": [["t" + mode.encode().hex()]],
        "SELECT v FROM audit ORDER BY rowid": [["i6"], ["i42"], ["i99"]],
        "SELECT (SELECT count(*) FROM l), (SELECT count(*) FROM r)": [["i30", "i30"]],
        "SELECT count(*), sum(val) FROM mut_dml_ord": [["i3", "i170"]],
        "SELECT count(*), sum(val) FROM mut_dml_wr": [["i3", "i170"]],
        "SELECT src, k2 FROM mut_sink ORDER BY src, k2": [["t6f7264", "i2"], ["t7772", "i2"]],
    }
    with oracle.connection(path, flags=OPEN_READONLY) as db:
        for sql, rows in checks.items():
            got = oracle.query(db, sql)
            if got != [0, 0, 0, rows]:
                raise Mismatch(f"{path.name}: C SQLite reopen {sql} returned {got!r}, expected {rows!r}")


def self_test(oracle, directory):
    missing, empty, unrelated = (directory / f"{name}.db" for name in ("missing", "empty", "unrelated"))
    empty.touch()
    with oracle.connection(unrelated) as db:
        oracle.require(oracle.query(db, "CREATE TABLE unrelated(id INTEGER)")[0], "create unrelated table")

    for path, expected_error in (
        (missing, "missing or empty database"),
        (empty, "missing or empty database"),
        (unrelated, "SELECT v FROM audit"),
    ):
        try:
            verify_reopen(oracle, path, "delete")
        except Mismatch as error:
            if expected_error in str(error):
                continue
            raise
        raise Mismatch(f"self-test: verify_reopen accepted {path.name}")
    print("PASS reopen self-test: rejected missing, empty, and unrelated database files")


def compare(oracle, driver, directory, mode, cases, seed):
    c_path, pion_path = (directory / f"{name}-{mode}.db" for name in ("c", "pion"))
    batch = directory / "queries.json"
    batch.write_text(json.dumps([(case.sql, case.params) for case in cases]), encoding="utf-8")
    with oracle.connection(c_path) as db:
        expected = [oracle.query(db, case.sql, case.params) for case in cases]
    if expected[0] != [0, 0, 0, [["t" + mode.encode().hex()]]]:
        raise Mismatch(f"C SQLite could not switch to {mode}: {expected[0]!r}")
    proc = subprocess.run([driver, pion_path, batch], text=True, capture_output=True, timeout=120)
    if proc.returncode:
        raise RuntimeError(f"Pion driver exited {proc.returncode} in {mode}: {proc.stderr}")
    actual = [json.loads(line) for line in proc.stdout.splitlines()]
    if len(actual) != len(cases):
        raise Mismatch(f"{mode}: expected {len(cases)} driver results, got {len(actual)}")
    xfails = xpasses = 0
    failures = []
    for case, want, got in zip(cases, expected, actual):
        label = f"{mode} / seed {seed} / {case.name}\n{case.sql}\nparams={case.params!r}"
        known = KNOWN_DIVERGENCES.get(case.name)
        if want[0] != case.code:
            failures.append(f"{label}\nC error code {want[0]} != fixture expectation {case.code}: {want!r}")
        elif known and want == known[0] and got == known[1]:
            xfails += 1
            print(f"XFAIL {mode} / {case.name}: C {want!r}, Pion {got!r}")
        elif want == got:
            if known:
                xpasses += 1
                print(f"XPASS {mode} / {case.name}: remove the resolved entry from KNOWN_DIVERGENCES")
        else:
            failures.append(
                f"{label}\nC    {want!r}\nPion {got!r}\n"
                "Fields: error code, tick calls, boom calls, typed rows"
            )
    for path in (c_path, pion_path):
        try:
            verify_reopen(oracle, path, mode)
        except Mismatch as error:
            failures.append(str(error))
    return len(cases) + 2, xfails, xpasses, failures


def main():
    start = time.perf_counter()
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--smoke", action="store_true", help=f"generate {SMOKE_CASES} queries")
    parser.add_argument("--self-test", action="store_true", help="check that invalid database files are rejected")
    parser.add_argument("--seed", type=int, default=DEFAULT_SEED)
    parser.add_argument("--cases", type=int, help="number of generated queries, replayed in both modes")
    parser.add_argument("--pionc", default=os.getenv("PIONC", "pionc"))
    parser.add_argument("--driver", type=Path, default=os.getenv("SQLITE_DIFF_DRIVER"))
    parser.add_argument("--oracle-lib", type=Path, default=os.getenv("SQLITE_ORACLE_LIB"))
    args = parser.parse_args()
    if args.oracle_lib is None:
        parser.error("set SQLITE_ORACLE_LIB or pass --oracle-lib")
    count = args.cases if args.cases is not None else SMOKE_CASES if args.smoke else 1024
    if count < 1:
        parser.error("--cases must be positive")
    oracle = Oracle(args.oracle_lib)
    with tempfile.TemporaryDirectory(prefix="sqlite-adversarial-") as tmp:
        directory = Path(tmp)
        if args.self_test:
            self_test(oracle, directory)
            return
        driver = args.driver.resolve() if args.driver else directory / "pion-driver"
        if args.driver is None:
            source = Path(__file__).resolve().parent / "adversarial_driver"
            subprocess.run([args.pionc, "build", "-o", driver, source], check=True, timeout=120)
        cases = [*fixed_cases(), *instr_cases(), *predicate_mutation_cases(), *generated_cases(args.seed, count)]
        total = xfails = xpasses = 0
        failures = []
        for mode in ("delete", "wal"):
            journal = Case("journal-mode", f"PRAGMA journal_mode={mode}")
            checked, mode_xfails, mode_xpasses, mode_failures = compare(
                oracle, driver, directory, mode, [journal, *cases], args.seed,
            )
            total += checked
            xfails += mode_xfails
            xpasses += mode_xpasses
            failures.extend(mode_failures)
        summary = (
            f"{total - len(failures)}/{total} checks passed in {time.perf_counter() - start:.3f}s "
            f"({total - xfails - len(failures)} matched, {xfails} XFAIL, {xpasses} XPASS; "
            f"SQLite 3.55.0, DELETE + WAL, seed {args.seed}, {count} generated queries per mode)"
        )
        if failures:
            raise Mismatch("\n\n".join([*failures, summary]))
        print(f"PASS {summary}")


if __name__ == "__main__":
    try:
        main()
    except (Mismatch, OSError, RuntimeError, ValueError, subprocess.SubprocessError) as error:
        raise SystemExit(str(error))
