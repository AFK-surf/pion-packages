# Table scenarios: comfy-table 7.x tests/all/*.rs transcribed (inputs only;
# expected output comes from comfy-table itself) plus seeded random ones.
import json, random, sys

def C(kind, w=None, lo=None, hi=None):
    d = {"kind": kind}
    if w is not None: d["w"] = w
    if lo is not None: d["lo"] = lo
    if hi is not None: d["hi"] = hi
    return d
F = lambda n: ["f", n]
P = lambda n: ["p", n]

up = []
def add(name, **kw):
    kw["name"] = name
    up.append(kw)

h3 = ["Header1", "Header2", "Header3"]
add("simple_table", header=h3, rows=[["This is a text", "This is another text", "This is the third text"], ["This is another text", "Now\nadd some\nmulti line stuff", "This is awesome"]])
add("missing_column_table", header=h3, rows=[["One One", "One Two", "One Three"], ["Two One", "Two Two"], ["Three One"]])
add("single_column_table", header=["Header1"], rows=[["One One"], ["Two One"], ["Three One"]])
add("lines", header=["heading 1", "heading 2", "heading 3"], rows=[["test 1,1", "test 1,2", "test 1,3"], ["test 2,1", "test 2,2", "test 2,3"], ["test 3,1", "test 3,2", "test 3,3"]])
add("cell_alignment", header=h3, rows=[["Very long line Test"] * 3, [{"t": "Right", "a": "r"}, {"t": "Left", "a": "l"}, {"t": "Center", "a": "c"}], ["Left", "Center", "Right"]], columns=[{"align": "l"}, {"align": "c"}, {"align": "r"}])
add("simple_dynamic_table", header=["Header1", "Header2", "Head"], arrangement="dynamic", width=25, rows=[["This is a very long line with a lot of text", "This is anotherverylongtextwithlongwords text", "smol"], ["This is another text", "Now let's\nadd a really long line in the middle of the cell \n and add more multi line stuff", "smol"]])
add("distribute_space_after_split", header=["Header1", "Header2", "Head"], arrangement="dynamic", width=80, rows=[["This is a very long line with a lot of text", "This is text with a anotherverylongtexttesttest", "smol"]])
add("unused_space_after_split", header=["Header1"], arrangement="dynamic", width=30, rows=[["This is text with a anotherverylongtext"]])
add("dynamic_full_width_after_split", header=["Header1"], arrangement="full", width=50, rows=[["This is text with a anotherverylongtexttesttestaa"]])
add("dynamic_full_width", header=["Header1", "Header2", "smol"], arrangement="full", width=80, rows=[["This is a short line", "small", "smol"]])
hdr = ["a\n---\ni64", "b\n---\ni64", "b_squared\n---\nf64"]
rws = [["1", "2", "4.0"], ["3", "4", "16.0"], ["5", "6", "36.0"]]
for w in range(25, 40):
    add("dynamic_exact_width_%d" % w, preset="UTF8_FULL", arrangement="dynamic", width=w, header=hdr, rows=rws)
add("dynamic_slightly_smaller", preset="UTF8_FULL", arrangement="dynamic", width=24, header=hdr, rows=rws)
add("polar_python_test_tbl_width_chars", preset="UTF8_FULL", arrangement="dynamic", width=100,
    header=["a really long col\n---\ni64", "b\n---\nstr", "this is 10\n---\ni64"],
    rows=[["1", "", "4"], ["2", "this is a string value that will...", "5"], ["3", "null", "6"]],
    columns=[{"constraint": C("lower", F(12))}, {"constraint": C("lower", F(5))}, {"constraint": C("lower", F(10))}])
add("multi_character_utf8_symbols", header=h3, rows=[["This is a text", "This is another text", "This is the third text"], ["This is another text", "Now\nadd some\nmulti line stuff", "✅"]])
add("multi_character_utf8_word_splitting", width=8, arrangement="dynamic", header=["test"], rows=[["abc✅def"]])
add("multi_character_cjk_word_splitting", width=8, arrangement="dynamic", header=["test"], rows=[["abc新年快乐edf"]])
add("zwj_utf8_word_splitting", width=8, arrangement="dynamic", header=["test"], rows=[["ab\U0001F642‍↕️def"]])
ct = dict(header=["smol", "Header2", "Header3"], rows=[["smol", "This is another text", "This is the third text"], ["smol", "Now\nadd some\nmulti line stuff", "This is awesome"]])
fmm = [{"constraint": C("lower", F(10))}, {"constraint": C("upper", F(8))}, {"constraint": C("abs", F(10))}]
add("fixed_max_min_constraints", columns=fmm, **ct)
add("fixed_max_min_constraints_dynamic", columns=fmm, arrangement="dynamic", width=28, **ct)
for arr in ["dynamic", "disabled"]:
    add("unnecessary_max_min_constraints_" + arr, width=80, arrangement=arr, columns=[{"constraint": C("lower", F(1))}, {"constraint": C("upper", F(30))}], **ct)
add("constraints_bigger_than_table_width", arrangement="dynamic", width=28, columns=[{"constraint": C("upper", F(50))}, {"constraint": C("lower", F(30))}, {"constraint": C("content")}], **ct)
add("percentage", arrangement="dynamic", width=40, columns=[{"constraint": C("abs", P(20))}], **ct)
add("max_100_percentage", header=["smol"], rows=[["smol"]], arrangement="dynamic", width=40, columns=[{"constraint": C("abs", P(200))}])
add("percentage_second", arrangement="dynamic", width=40, columns=[{"constraint": C("lower", P(40))}, {"constraint": C("upper", P(30))}, {"constraint": C("abs", P(30))}], **ct)
add("max_percentage", arrangement="dynamic", width=40, columns=[{"constraint": C("content")}, {"constraint": C("upper", P(30))}, {"constraint": C("abs", P(30))}], **ct)
add("min_max_boundary", arrangement="dynamic", width=40, columns=[{"constraint": C("bounds", lo=P(50), hi=F(2))}, {"constraint": C("bounds", lo=F(15), hi=P(50))}, {"constraint": C("abs", P(30))}], **ct)
for arr in ["dynamic", "disabled"]:
    add("empty_table_" + arr, header=None, rows=[[""]], arrangement=arr, columns=[{"constraint": C("abs", F(0))}])
add("lower_fixed_boundary", header=None, rows=[["123", "123", "1234", "1234567891234"]], arrangement="dynamic", width=33, columns=[{}, {}, {"constraint": C("lower", F(5))}, {"constraint": C("lower", F(14))}])
add("lower_fixed_boundary_with_split", header=None, rows=[["123", "123", "123 343"]], arrangement="dynamic", width=5, columns=[{}, {}, {"constraint": C("lower", F(6))}])
pt = dict(header=["Hello", "there"], rows=[["a", "b"], ["c", "d"]])
for p in ["ASCII_FULL", "ASCII_FULL_CONDENSED", "ASCII_MARKDOWN", "UTF8_FULL", "UTF8_FULL_CONDENSED", "NOTHING"]:
    add("preset_" + p, preset=p, **pt)
add("preset_UTF8_ROUND", preset="UTF8_FULL", round=True, **pt)

# Seeded random scenarios.
rnd = random.Random(20261210)
words = ["a", "bb", "ccc", "word", "longer", "status", "Running", "kubernetes-node-1", "0.0.0.0:8080", "新年快乐", "数据", "表格", "✅", "🎉", "x" * 23, "ok", "-", "3.14159", "default", "Ready"]
def text():
    n = rnd.choice([0, 1, 1, 2, 3, 5, 8])
    t = " ".join(rnd.choice(words) for _ in range(n))
    if rnd.random() < 0.15:
        t += "\n" + " ".join(rnd.choice(words) for _ in range(rnd.randint(1, 4)))
    return t
def wid():
    return F(rnd.randint(0, 30)) if rnd.random() < 0.8 else P(rnd.randint(0, 120))
fz = []
for i in range(150):
    ncol = rnd.choice([1, 1, 2, 3, 3, 4, 5, 7])
    preset = rnd.choice(["ASCII_FULL", "ASCII_FULL_CONDENSED", "UTF8_FULL", "UTF8_FULL_CONDENSED", "NOTHING", "ASCII_MARKDOWN"])
    sc = {"name": "fuzz_%d" % i, "preset": preset}
    if rnd.random() < 0.8:
        sc["header"] = [text() or "h" for _ in range(ncol)]
    else:
        sc["header"] = None
    sc["rows"] = [[text() for _ in range(rnd.randint(max(1, ncol - 1), ncol))] for _ in range(rnd.randint(0, 6))]
    if not sc["rows"] and sc["header"] is None:
        sc["rows"] = [["x"]]
    sc["arrangement"] = rnd.choice(["disabled", "dynamic", "dynamic", "full"])
    if sc["arrangement"] != "disabled" or rnd.random() < 0.3:
        sc["width"] = rnd.choice([0, 1, 2, 5, 8, 10, 15, 20, 25, 30, 40, 60, 80, 120])
    if preset == "UTF8_FULL" and rnd.random() < 0.3:
        sc["round"] = True
    cols = []
    for c in range(ncol):
        col = {}
        if preset != "ASCII_MARKDOWN":
            col["align"] = rnd.choice(["l", "l", "r", "c"])
        r = rnd.random()
        if r < 0.1: col["constraint"] = C("lower", wid())
        elif r < 0.2: col["constraint"] = C("upper", wid())
        elif r < 0.27: col["constraint"] = C("abs", wid())
        elif r < 0.33: col["constraint"] = C("bounds", lo=wid(), hi=wid())
        elif r < 0.36: col["constraint"] = C("content")
        cols.append(col)
    sc["columns"] = cols
    if preset == "ASCII_MARKDOWN":
        sc["rows"] = [[c.replace("\n", " ") for c in r] for r in sc["rows"]]
        if sc["header"]: sc["header"] = [c.replace("\n", " ") for c in sc["header"]]
    fz.append(sc)
json.dump(up + fz, sys.stdout, ensure_ascii=False)
