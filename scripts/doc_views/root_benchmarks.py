"""Render the root benchmark index and verify its fixed historical snapshot."""

from hashlib import sha256
from html import escape
import re

from doc_lib.schema import DocError, finite_number, json_text, key_order, object_fields, read_csv, read_json, schema_version
from doc_views import folio_reports, folio_text_gate, pkg_benchmarks, tiff

OUTPUTS = ("BENCHMARKS.md",)
HISTORY = "docs/data/history/root"
RANGES = f"{HISTORY}/ranges.csv"
RETEST = f"{HISTORY}/retest.json"
SOURCES = (RANGES, RETEST, *pkg_benchmarks.HISTORY.values(), *folio_reports.SOURCES,
           *folio_text_gate.SOURCES, *tiff.SOURCES)

SOURCE_COMMIT = "0e40f34d99e9774099fbc039245088ba772cdb44"
SOURCE_BLOB = "bc75a15ed2836d0fbe69c2c5e3c0148f967b861a"
SOURCE_LINES = 11894
SOURCE_URL = f"https://github.com/AFK-surf/pion-packages/blob/{SOURCE_COMMIT}/BENCHMARKS.md?plain=1"
SNAPSHOT_DIGEST = "e7cef72c30f99c87d7a6c3e3e72fe355e52d9d209017ce9670163c9e94394dc1"
RANGE_COLUMNS = {
    "line_start": int, "line_end": int, "source_commit": str, "source_blob": str,
    "title": str, "data_sources": str, "anchors": str,
}
REPORTS = {
    **dict(zip(pkg_benchmarks.PACKAGES, pkg_benchmarks.OUTPUTS)),
    "folio": folio_reports.README,
    "folio_text": folio_text_gate.OUTPUTS[0],
    "tiff": tiff.OUTPUTS[0],
}
QUALITIES = {"matched", "limited-parity", "different-work"}


def snapshot_digest(ranges, retest):
    # read_csv and key_order sort by source line before canonical serialization.
    return sha256(json_text({"ranges": ranges, "retest": retest}).encode("utf-8")).hexdigest()


def load_history(root):
    ranges = read_csv(root / RANGES, RANGE_COLUMNS, primary_key=("line_start",))
    next_line = 1
    seen_anchors = set()
    for row in ranges:
        start, end = row["line_start"], row["line_end"]
        if start != next_line or end < start or end > SOURCE_LINES:
            raise DocError(f"{RANGES}: expected continuous source range at line {next_line}")
        if (row["source_commit"], row["source_blob"]) != (SOURCE_COMMIT, SOURCE_BLOB):
            raise DocError(f"{RANGES}: source commit or source blob mismatch at line {start}")
        names = row["data_sources"].split()
        if not row["title"].strip() or names != sorted(set(names)) or set(names) - REPORTS.keys():
            raise DocError(f"{RANGES}: invalid title or data sources at line {start}")
        for anchor in row["anchors"].split():
            if anchor in seen_anchors or not re.fullmatch(r"[\w-]+", anchor):
                raise DocError(f"{RANGES}: invalid or duplicate historical anchor {anchor!r}")
            seen_anchors.add(anchor)
        next_line = end + 1
    if next_line != SOURCE_LINES + 1:
        raise DocError(f"{RANGES}: incomplete source line coverage")

    retest = object_fields(read_json(root / RETEST), (
        "schema_version", "host", "load", "source_rev", "compiler_rev",
        "toolchains", "warmup", "rounds", "observations",
    ))
    schema_version(retest["schema_version"], 1)
    if not isinstance(retest["observations"], list):
        raise DocError(f"{RETEST}: expected a list of observations")
    observations = key_order(retest["observations"], "line")
    for row in observations:
        object_fields(row, ("line", "package", "workload", "reference", "pion_ms",
                            "reference_ms", "note", "quality"))
        if type(row["line"]) is not int or not 39 <= row["line"] <= 65:
            raise DocError(f"{RETEST}: invalid retest source line")
        if row["quality"] not in QUALITIES or min(finite_number(row["pion_ms"]),
                                                  finite_number(row["reference_ms"])) <= 0:
            raise DocError(f"{RETEST}: invalid observation at line {row['line']}")
    retest["observations"] = observations
    if snapshot_digest(ranges, retest) != SNAPSHOT_DIGEST:
        raise DocError("root benchmark snapshot digest mismatch")
    return ranges, retest


def validate(root):
    load_history(root)


def source_link(start, end=None, label=None):
    fragment = f"L{start}" if end is None else f"L{start}-L{end}"
    return f"[{label or fragment}]({SOURCE_URL}#{fragment})"


def direction(ratio):
    # Use the precision of the published display, including exact 1.00×.
    displayed = f"{ratio:.2f}"
    return "持平" if displayed == "1.00" else "快" if ratio > 1 else "慢"


def table_text(value):
    return value.replace("|", r"\|")


def render_retest(retest):
    lines = [
        "## 独立复测",
        "",
        f"{retest['host']}（{retest['load']}）。包源码 `{retest['source_rev']}`，"
        f"Pion 编译器 `{retest['compiler_rev']}`，{retest['toolchains']}。"
        f"预热 {retest['warmup']} 轮，交替采样 {retest['rounds']} 轮。"
        f"倍率为参考中位数 ÷ Pion 中位数，保留两位小数。{source_link(33, 78, '复测口径与原文')}",
        "",
        "| 包 | 工作负载 | 参考实现 | Pion (ms) | 参考 (ms) | 倍率 | 判读与限制 |",
        "| --- | --- | --- | ---: | ---: | ---: | --- |",
    ]
    for row in retest["observations"]:
        pion, reference = row["pion_ms"], row["reference_ms"]
        ratio = reference / pion
        verdict = {
            "matched": direction(ratio),
            "limited-parity": "校验范围有限",
            "different-work": "工作负载有差异",
        }[row["quality"]]
        cells = [source_link(row["line"], label=f"`{row['package']}`"), row["workload"],
                 row["reference"], f"{pion:.2f}", f"{reference:.2f}", f"{ratio:.2f}×",
                 f"{verdict}。{row['note']}"]
        lines.append("| " + " | ".join(map(table_text, cells)) + " |")
    return lines


def render_tiff(root):
    data = tiff.load(root)
    lines = [
        "### TIFF 解码",
        "",
        f"{data['host']}，Pion `{data['pionc'][:8]}` release 对 {data['go']}。"
        f"每轮解码 {data['decodes_per_run']} 次，预热 {data['warmup']} 轮，"
        f"交替采样 {data['rounds']} 轮，各输入的输出逐字节一致。"
        f"[完整指标]({tiff.OUTPUTS[0]}) · [数据]({tiff.SOURCES[0]})",
        "",
        "| 输入 | Pion (ms) | Go (ms) | 倍率 | 判读 |",
        "| --- | ---: | ---: | ---: | --- |",
    ]
    for row in data["inputs"]:
        pion, go = row["pion"]["median_ms"], row["go"]["median_ms"]
        lines.append(f"| `{row['name']}` | {pion:.3f} | {go:.3f} | {go/pion:.2f}× | {direction(go/pion)} |")
    return lines


def render(root):
    ranges, retest = load_history(root)
    lines = [
        "按工作负载查找同机基准、比较条件和原始证据。各批次分别报告，"
        "不同机器、工具链、输入和版本的数据不合算，也不据此推导版本间收益。",
        f"新结果写入各域的数据源。{source_link(21, 32, '采样与输出校验方法')}",
        "",
        "## 包级基准",
        "",
        "- 邮件解析和协议路径的历史结果覆盖签验、MIME 树、握手、数据报和吞吐。"
        "各包页给出比较口径、历史数据和当前样本缺口。",
        "  " + " · ".join(f"[`{pkg}`]({REPORTS[pkg]})" for pkg in pkg_benchmarks.PACKAGES),
        "- Folio 的页面渲染、稳态内核、Wasm 体积与内存由报告索引汇总。"
        "渲染按页呈现领先、落后和区间跨过持平线的结果，附像素校验与原始样本。",
        f"  [Folio 报告索引]({REPORTS['folio']})",
        "- Folio Text 覆盖文本提取、选区和输出一致性，按各自语料和参考实现查看。",
        f"  [Folio Text 门禁]({REPORTS['folio_text']}) · [数据索引]({folio_text_gate.SOURCES[0]})",
        "",
        *render_tiff(root),
        "",
        *render_retest(retest),
        "",
        "## 缺少可比结果与失败记录",
        "",
        f"- **缺少对照或样本**。Markdown 树状 AST 和纯文本吞吐缺同构对手，"
        f"旧总榜也保留了缺中位数或 RSS 的记录。{source_link(97, 106, '旧总榜示例')}",
        f"- **纯数据包**。查找、覆盖和产物体积分别记录。"
        f"{source_link(8441, 8490, 'tzdb')} · {source_link(8915, 9200, 'pinyin')} · "
        f"{source_link(4955, 5028, 'Unicode 数据表')}",
        f"- **未覆盖**。Folio 纯矢量结果只适用于本批页面和模式。"
        f"{source_link(6951, 7003, '语料、范围及未纳入的页面')}",
        f"- **失败和超时**。历史 release 测试在 Native 和 Wasm32 各通过 176/186 个成员，"
        f"8 个失败、2 个超时。{source_link(11358, 11512, '完整审计、失败归类与复现')}",
        "",
        "## 历史索引",
        "",
        f"[固定提交的完整原文]({SOURCE_URL}) · [逐段去向]({RANGES}) · [独立复测数据]({RETEST})",
        "",
        "每条链接定位原文行段，包含旧小节标题及其场景、计时、校验、边界和复现说明。"
        "附带包级数据链接的段落也可能含有该段独有的对照或方法，均保存在固定行段。",
        "",
        "| 原文小节 | 固定行段 | 相关包级数据 |",
        "| --- | --- | --- |",
    ]
    for row in ranges:
        title = table_text(escape(row["title"].replace("`", ""), quote=False))
        if row["line_start"] == 79:
            title = "历史基准总榜"
        links = " · ".join(f"[{name}]({REPORTS[name]})" for name in row["data_sources"].split())
        anchors = "".join(f'<a name="{anchor}"></a>' for anchor in row["anchors"].split()
                          if anchor != "pion-packages-cross-language-benchmarks")
        lines.append(f"| {anchors}{title} | {source_link(row['line_start'], row['line_end'])} | {links} |")
    return {OUTPUTS[0]: "\n".join(lines) + "\n"}
