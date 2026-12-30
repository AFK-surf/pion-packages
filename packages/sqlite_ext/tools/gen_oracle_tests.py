#!/usr/bin/env python3
"""Generate extension test vectors by executing SQL against the pinned SQLite Oracle."""

import argparse
import json
import os
from pathlib import Path
import subprocess
import tempfile


def sql(value):
    if value is None:
        return "NULL"
    if isinstance(value, bytes):
        return "x'" + value.hex() + "'"
    if isinstance(value, str):
        return "'" + value.replace("'", "''") + "'"
    return repr(value)


def quote(text):
    buf = ['"']
    for char in text:
        if char in ('"', '\\'):
            buf.append('\\' + char)
        elif ord(char) < 32:
            buf.append('\\u{' + format(ord(char), "x") + '}')
        else:
            buf.append(char)
    return ''.join(buf) + '"'


def value_pion(value):
    if value is None:
        return 'sqlite_sql::Value::Null'
    if isinstance(value, int):
        if value == -(2**63):
            return 'sqlite_sql::Value::Integer(-9223372036854775807L - 1L)'
        return f'sqlite_sql::Value::Integer({value}L)'
    if isinstance(value, float):
        return f'sqlite_sql::Value::Real({value!r})'
    if isinstance(value, str):
        return f'sqlite_sql::Value::Text({quote(value)})'
    return f'sqlite_sql::Value::Blob(diff_blob({quote(value.hex())}))'


def oracle_value(cell):
    kind = cell["t"]
    if kind == "null":
        return value_pion(None)
    if kind == "blob":
        return value_pion(bytes.fromhex(cell["hex"]))
    if kind == "real":
        return f'sqlite_sql::Value::Real(Double::from_bits(0x{cell["bits"]}L))'
    return value_pion(cell["v"])


def pion_values(values):
    return '[' + ', '.join(map(value_pion, values)) + ']'


class Oracle:
    def __init__(self, binary):
        self.binary = binary

    def __enter__(self):
        self.process = subprocess.Popen(
            [self.binary], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True
        )
        version = self.send({"cmd": "version"})
        required = {"ENABLE_FTS5", "ENABLE_RTREE"}
        if version["version"] != "3.55.0" or not required <= set(version["compile_options"]):
            raise SystemExit(f"SQLite 3.55.0 with FTS5 and R-Tree required: {version}")
        self.send({"cmd": "open"})
        return self

    def __exit__(self, *unused):
        self.process.stdin.close()
        if self.process.wait():
            raise SystemExit("SQLite Oracle failed")

    def send(self, request):
        self.process.stdin.write(json.dumps(request) + "\n")
        self.process.stdin.flush()
        line = self.process.stdout.readline()
        result = json.loads(line)
        if not result["ok"]:
            raise SystemExit(result)
        return result

    def run(self, statement):
        responses = self.send({"cmd": "exec", "sql": statement})["results"]
        for response in responses[:-1]:
            if response["rc"]:
                raise SystemExit(response)
        return responses[-1]

    def execute(self, statement):
        result = self.run(statement)
        if result["rc"] != 0:
            raise SystemExit(f"Oracle failed ({result['rc']}): {result['errmsg']}\n{statement}")
        return result


def json_cases(oracle, out):
    raw = [
        'null', 'true', 'false', '1', '-0', '1e+00', '0.0', '-4E-5', '"a"', '"a\\n"',
        '[]', '{}', '[1,2,3]', '{"a":1,"b":["x",true,null]}', '{"x":1,"x":2}', '"é中🙂"',
        "{a:+2,b:[1.,.5,0Xc,-0xff,0.5e+1],c:'yes',}", "[NaN,QNaN,SNaN,inf,-Infinity, +INF]",
        "{'single': '\"double\"', \\u0061: '\\x41\\0\\v\\\nX'}", "\ufeff{a: /* comment */ 2}",
        '[9223372036854775807,9223372036854775808,-9223372036854775808,9007199254740993]',
        '[0.12345678901234567891,1e-300,1e+300,1e-999]', '{"a.b":{"b[0]":1},"":0}',
        '["' + 12 * 'a' + '","' + 255 * 'b' + '","' + 256 * 'c' + '"]',
    ]
    cases = []
    for document in raw:
        cases.extend((name, (document,)) for name in ("json", "jsonb", "json_type"))
        cases.append(("json_valid", (document, 1)))
        cases.append(("json_valid", (document, 6)))
        encoded = oracle.execute(f"SELECT hex(jsonb({sql(document)}))")["rows"][0][0]["v"]
        binary = bytes.fromhex(encoded)
        cases.extend((name, (binary,)) for name in ("json", "jsonb", "json_type", "json_error_position"))
        cases.append(("json_valid", (binary, 8)))

    document = "{a:[1,{b:2},3],b:{c:1},n:null,'a.b':4,'':5}"
    for path in ("$", "$.a", "$.b", "$.a[0]", "$.a[1].b", "$.a[#-1]", "$.a[#]", "$.b.c",
                 '$."a.b"', '$.""', "$.n", "$.missing", "$.a[bad]", "$.missing[bad]", "invalid", None):
        cases.extend((name, (document, path)) for name in ("json_extract", "jsonb_extract", "json_type", "json_array_length", "->", "->>"))
    for path in ("a", "a.b", "[0]", 0, -1, "0"):
        cases.extend((name, (doc, path)) for doc in (document, "[1,2]") for name in ("->", "->>"))
    for args in ((document, "$.a", "$.n", "$.missing"), (document, None, "$"), (document,)):
        cases.extend((name, args) for name in ("json_extract", "jsonb_extract"))
    for args in ((document, "$.a"), (document, "$"), (document, None), (document, "$.a[0]", "$.a[0]")):
        cases.extend((name, args) for name in ("json_remove", "jsonb_remove"))
    for args in ((document, "$.a[1].b", 3), ("{}", "$.x[0].y", "text"),
                 ("{}", "$.x[1]", 2), ('{}', '$."a\\u0062"', 2),
                 ("[]", "$[#]", "abc"), ("[]", "$[0].a[0]", None),
                 (document, "$.a[2]", b'\x2b\x13\x32'), (document, None, 1), ("null", "$", 1),
                 (document, "$.new", 1, "$.new", 2), (document, "$.a[2]", 1.0)):
        cases.extend((name, args) for name in ("json_" + op for op in ("set", "insert", "replace")))
        cases.extend((name, args) for name in ("jsonb_" + op for op in ("set", "insert", "replace")))
    for args in ((document, '{a:null,b:{d:4},z:[1,2]}'), ('{"a":[1]}', '{a:{b:null,c:2},n:null}'),
                 ('1', '{"x":{ "a": null, "b": 2}}'), (document, '[1,2]'), (None, '{}')):
        cases.extend((name, args) for name in ("json_patch", "jsonb_patch"))
    for args in ((), (1, 1.0, "x", "a\nb", None), ("[1]", b'\x2b\x13\x32'), (b"invalid",)):
        cases.extend((name, args) for name in ("json_array", "jsonb_array"))
    for args in ((), ("a", 1, "a", "two"), ("objects", b'\x2b\x13\x32'), (1, "a"), ("a",)):
        cases.extend((name, args) for name in ("json_object", "jsonb_object"))
    # JSONB decoders accept legal non-minimal size headers, including 64-bit headers.
    for binary in (bytes.fromhex("c70161"), bytes.fromhex("d7000161"),
                   bytes.fromhex("e70000000161"), bytes.fromhex("f7000000000000000161"),
                   bytes.fromhex("c100"), bytes.fromhex("281234"), bytes.fromhex("1830"),
                   bytes.fromhex("1bff"), bytes.fromhex("1c17"), bytes.fromhex("1c20")):
        cases.extend((name, (binary,)) for name in ("json_error_position",))
        cases.extend(("json_valid", (binary, mask)) for mask in (1, 4, 6, 8, 12))
    for binary in (bytes.fromhex("c70161"), bytes.fromhex("d7000161"),
                   bytes.fromhex("e70000000161"), bytes.fromhex("f7000000000000000161")):
        cases.extend((name, (binary,)) for name in ("json", "jsonb", "json_type"))
    for arg in (None, 0, 0.0, -0.0, "x", "[1,2]", b"invalid", b'\x2b\x13\x32'):
        cases.append(("json_quote", (arg,)))
    for document in ("", "nullish", "'unterminated", "00", "-00", "[1e+,]", "[1,",
                     "{a:}", " ", '{"🙂":}', "[1]extra", "[null,]", b"[]", b'\x1b\xff'):
        cases.append(("json_error_position", (document,)))
        for mask in (1, 2, 4, 6, 8, 12):
            cases.append(("json_valid", (document, mask)))
    for indent in ("->", "", None, "\t"):
        cases.append(("json_pretty", ("{a:[1,{},[2]],b:[]}", indent)))
    for arg in (None, 0, 1.0, 1.25, 1e300):
        cases.extend((name, (arg,)) for name in ("json", "jsonb", "json_error_position"))
    cases.append(("json_valid", (None, 0)))
    cases.append(("json_valid", (None, 6)))

    for i in range(0, len(cases), 20):
        out.append(f'test "SQLite 3.55.0 JSON cases {i}-{min(i+19,len(cases)-1)}" {{')
        for index, (name, args) in enumerate(cases[i:i + 20], i):
            if name in ("->", "->>"):
                lhs, rhs = args
                call = f"{sql(lhs)} {name} {sql(rhs)}"
            else:
                call = f'{name}(' + ','.join(map(sql, args)) + ')'
            response = oracle.run("SELECT " + call)
            actual = f'json_call({quote(name)}, {pion_values(args)})'
            label = quote(f"JSON fixture {index} ({name})")
            if response["rc"] == 0:
                out.append(f'  diff_result({actual}, {oracle_value(response["rows"][0][0])}, {label})')
            else:
                out.append(f'  debug_assert({actual} is Err(_), {label})')
        out.append("}\n")
    return len(cases)


def json_table_cases(oracle, out):
    docs = [
        ("{a:[1,{b:2}],a:3,\"a.b\":0,\"\":true,\"abc_12\":null}", "$"),
        ("{a:[1,{b:2}],a:3}", "$.a[1]"),
        ("{a:[1,2],b:3}", "$.b"),
        ("[1,[1,2],5]", "$[#-1]"),
        ("true", "$"),
        ("[{},[]]", "$[0]"),
        ("{a:[1,2]}", "$.not_found"),
    ]
    count = 0
    for doc, path in docs:
        for table in ("json_each", "json_tree"):
            rows = oracle.run(
                f"SELECT key,value,type,atom,id,parent,fullkey,path FROM {table}({sql(doc)},{sql(path)})"
            )["rows"]
            out.append(f'test "SQLite 3.55.0 {table} fixture {count}" {{')
            out.append(f'  let rows = diff_ok(json_rows({value_pion(doc)}, {value_pion(path)}, {str(table=="json_tree").lower()}))')
            out.append(f'  debug_assert(rows.length() == {len(rows)}, "table row count")')
            for i, row in enumerate(rows):
                out.append(f'  diff_json_row(rows[{i}], [' + ", ".join(map(oracle_value, row)) + '])')
            out.append("}\n")
            count += 1
    return count


def fts_cases(oracle, out):
    corpus = [
        ("Café noir", "café latte and noir. alpha beta alpha beta!"),
        ("Noir", "dark roast only, alpha x x beta"),
        ("Tea", "tea herbal blend"),
        ("Alpha", "beta alpha new"),
        ("Caffè", "coffee CAFÉ and Δελτα"),
        ("star sea", "a b c d e f g h i"),
        ("prefix", "alphabet alphanumeric and beta coffee"),
        ("no match", None),
    ]
    oracle.execute("CREATE VIRTUAL TABLE doc USING fts5(title,body)")
    for rowid, doc in enumerate(corpus, 1):
        oracle.execute(f"INSERT INTO doc(rowid,title,body) VALUES({rowid},{sql(doc[0])},{sql(doc[1])})")
    queries = [
        "cafe", "noir", "cafe OR noir", "noir NOT cafe", '"alpha beta"', "alp*",
        '"alp beta"*', "alpha + beta", "NEAR(alpha beta, 0)", "NEAR(beta alpha, 2)",
        'NEAR(alpha "x x" beta, 2)', 'NEAR(a b c d, 2)', 'NEAR(b+c a+b+c+d i, 5)',
        "alpha beta NOT alphabet", "alpha AND beta OR tea", "alpha OR beta AND tea",
        "title:alpha", "body:alpha", 'body:NEAR(alpha beta, 0) OR title:tea',
        "title:(tea OR noir)", "{title body}:alpha", "-title:alpha", "^alpha", "^beta",
        'title:"Café noir"', "ΔΕΛΤΑ", "missing", '"no match"', '"-"', "NEAR(alpha beta, 1) OR noir",
        "(", "unknown:alpha", "alpha OR", "NEAR(alpha beta, x)", "near(alpha beta)",
    ]
    checks = 0
    for start in range(0, len(queries), 7):
        out.append(f'test "SQLite 3.55.0 FTS5 query cases {start}" {{')
        out.append('  let index = diff_ok(FtsIndex::new(["title", "body"], Unicode61::new()))')
        for rowid, doc in enumerate(corpus, 1):
            out.append(f'  diff_ok(index.upsert({rowid}L, {pion_values(doc)}))')
        for count, query in enumerate(queries[start:start + 7], start):
            response = oracle.run(
                "SELECT rowid,bm25(doc),bm25(doc,2.0,0.5),highlight(doc,1,'[',']'),"
                "snippet(doc,-1,'[',']','..',4),snippet(doc,1,'[',']','..',4) FROM doc "
                f"WHERE doc MATCH {sql(query)} ORDER BY bm25(doc),rowid"
            )
            actual = f'index.search({quote(query)})'
            if response["rc"]:
                out.append(f'  debug_assert({actual} is Err(_), {quote(query)})')
            else:
                rows = response["rows"]
                out.append(f'  let hits{count} = diff_ok({actual})')
                out.append(f'  debug_assert(hits{count}.length() == {len(rows)}, {quote(query + " count")})')
                for i, row in enumerate(rows):
                    expected = ", ".join(map(oracle_value, row))
                    out.append(f'  diff_fts_hit(hits{count}[{i}], [{expected}], {quote(query)})')
            checks += 1
        out.append("}\n")
    examples = ("Café_noir Cafe\u0301 café. Ἑλλάς 中文 𐐀Ａ",
                "a.-a A_B coöperate Łódź Straße Æsir",
                "Đặng ộ ệ ὀ Łódź İSTANBUL")
    for mode in range(3):
        for tokenchars, separators in (("", ""), ("_.", "-"), ("-", "é")):
            desc = f"unicode61 remove_diacritics {mode}"
            if tokenchars:
                desc += f" tokenchars '{tokenchars}'"
            if separators:
                desc += f" separators '{separators}'"
            oracle.execute("DROP TABLE IF EXISTS vocab; DROP TABLE IF EXISTS tokenized")
            oracle.execute(f"CREATE VIRTUAL TABLE tokenized USING fts5(body, tokenize={sql(desc)})")
            oracle.execute("CREATE VIRTUAL TABLE vocab USING fts5vocab(tokenized,instance)")
            out.append(f'test "SQLite 3.55.0 unicode61 options {checks}" {{')
            for i, text in enumerate(examples):
                oracle.execute("DELETE FROM tokenized")
                oracle.execute(f"INSERT INTO tokenized VALUES({sql(text)})")
                expected = oracle.run("SELECT term FROM vocab ORDER BY offset")["rows"]
                out.append(f'  let tokens{i} = tokenize_unicode61({quote(text)}, remove_diacritics={mode}, '
                           f'tokenchars={quote(tokenchars)}, separators={quote(separators)})')
                terms = ", ".join(quote(row[0]["v"]) for row in expected)
                out.append(f'  debug_assert(tokens{i} == [{terms}], "unicode61 token sequence")')
                checks += 1
            out.append("}\n")
    return checks


def spatial_cases(oracle, out):
    checks = 0
    for dimensions in range(1, 6):
        for mode in ("rtree", "rtree_i32"):
            oracle.execute("DROP TABLE IF EXISTS spatial")
            names = ["id"] + [c + str(axis) for axis in range(dimensions) for c in "lh"]
            oracle.execute(f"CREATE VIRTUAL TABLE spatial USING {mode}(" + ",".join(names) + ")")
            marker = "Real32" if mode == "rtree" else "Integer32"
            out.append(f'test "SQLite 3.55.0 {mode} {dimensions}D" {{')
            out.append(f'  let index = diff_ok(SpatialIndex::new({dimensions}, RTreeMode::{marker}))')
            samples = [-2147483700.0, -10.4, -0.1, 0.0, 0.1, 100000.1, 2147483700.0]
            for i, sample in enumerate(samples):
                if mode == "rtree_i32":
                    coords = [sample + d / 20 + edge * 0.3 for d in range(dimensions) for edge in range(2)]
                else:
                    coords = [sample + d * 0.1 + edge * 0.1 for d in range(dimensions) for edge in range(2)]
                oracle.execute("INSERT INTO spatial VALUES(" + ",".join(map(sql, [i + 1] + coords)) + ")")
                out.append(f'  diff_ok(index.insert({i+1}L, {pion_values(coords)}))')
            for kind in ("point", "intersect", "contained_in"):
                for val in (-10.5, -0.1, 0.1, 100000.1, 2147483700.0):
                    hi = val if kind == "point" else val + 1.0
                    if kind == "contained_in":
                        restrictions = [f"l{d}>={val} AND h{d}<={hi}" for d in range(dimensions)]
                    else:
                        restrictions = [f"l{d}<={hi} AND h{d}>={val}" for d in range(dimensions)]
                    rows = oracle.run("SELECT * FROM spatial WHERE " + " AND ".join(restrictions) + " ORDER BY id")["rows"]
                    arg = repr(val) if kind == "point" else f"Interval::{{ lower: {val!r}, upper: {hi!r} }}"
                    out.append(f'  let rows{checks} = index.{kind}([' + ", ".join([arg]*dimensions) + '])')
                    out.append(f'  debug_assert(rows{checks}.length() == {len(rows)}, "{mode} {dimensions}D {kind} {val}")')
                    for i, row in enumerate(rows):
                        out.append(f'  diff_spatial(rows{checks}[{i}], [' + ", ".join(map(oracle_value, row)) + '])')
                    checks += 1
            out.append("}\n")
    return checks


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("oracle")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    source = Path(__file__).resolve().parents[1] / "src"
    generator_groups = (
        ("json", json_cases),
        ("json_table", json_table_cases),
        ("fts", fts_cases),
        ("rtree", spatial_cases),
    )
    counts = []
    with Oracle(args.oracle) as oracle, tempfile.TemporaryDirectory(prefix="sqlite-ext-oracle-") as scratch:
        files = []
        for name, generate in generator_groups:
            out = [
                "///| Generated by tools/gen_oracle_tests.py from SQLite 3.55.0.",
                'import "sqlite_sql"',
                "",
            ]
            counts.append(generate(oracle, out))
            fixture = Path(scratch, f"oracle_{name}_generated_test.pion")
            fixture.write_text("\n".join(out))
            files.append(fixture)
        subprocess.run([os.environ.get("PIONC", "pionc"), "fmt", *files],
                       check=True, stdout=subprocess.DEVNULL)
        for fixture in files:
            target = source / fixture.name
            if args.check:
                if fixture.read_bytes() != target.read_bytes():
                    raise SystemExit(f"Oracle output changed: {target}")
            else:
                target.write_bytes(fixture.read_bytes())

    print(f"SQLite 3.55.0 fixture cases: JSON scalars {counts[0]}, JSON tables {counts[1]}, "
          f"FTS5 query/tokenizer cases {counts[2]}, R-Tree queries {counts[3]}")


if __name__ == "__main__":
    main()
