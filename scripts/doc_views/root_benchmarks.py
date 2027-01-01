"""Render the root benchmark index and verify its fixed historical snapshot."""

from hashlib import sha256
from html import escape
import math
import re
import statistics

from doc_lib.schema import (DocError, finite_number, json_text, key_order, object_fields, read_csv,
                            read_json, schema_version, validate_head_to_head)
from doc_views import (chisel, crypto_sha1, djvu, dtls, folio_reports, folio_text_gate, json_bench, mldsa65,
                       pkg_benchmarks, png, sctp, threep, tiff)

OUTPUTS = ("BENCHMARKS.md",)
HISTORY = "docs/data/history/root"
GIF = "docs/data/gif_encode_bench.json"
GIF_LZW_FAST_PATH = "docs/data/gif_lzw_fast_path.json"
GIF_PLAY = "docs/data/gif_play_bench.json"
PROP = "docs/data/prop_bench.json"
ZSTD = "docs/data/zstd_bench.json"
RANGES = f"{HISTORY}/ranges.csv"
RETEST = f"{HISTORY}/retest.json"
TURN = "docs/data/turn_bench.json"
SQLITE_INDEX = "docs/data/sqlite_index_bench.json"
SOURCES = (RANGES, RETEST, GIF, GIF_LZW_FAST_PATH, GIF_PLAY, PROP, TURN, SQLITE_INDEX, ZSTD,
           *pkg_benchmarks.HISTORY.values(), *folio_reports.SOURCES, *folio_text_gate.SOURCES,
           *tiff.SOURCES, *djvu.SOURCES, *png.SOURCES, *crypto_sha1.SOURCES, *dtls.SOURCES,
           *sctp.SOURCES, *json_bench.SOURCES, *mldsa65.SOURCES, *threep.SOURCES, *chisel.SOURCES)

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
    "djvu": djvu.OUTPUTS[0],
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
    render_gif(root)
    render_gif_lzw_fast_path(root)
    render_gif_play(root)
    render_prop(root)
    render_turn(root)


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


def render_djvu(root):
    data = djvu.load(root)
    rows = [(row, row["ref"]["median_ms"] / row["pion"]["median_ms"]) for row in data["cases"]]
    verdicts = [direction(ratio) for _, ratio in rows]
    lines = [
        "### DjVu 解码",
        "",
        f"{data['host']}，三种配置绑定相同的 {data['pinned_cpus']} 个逻辑核。"
        f"Pion 基线提交 `{data['baseline_rev'][:8]}`，优化版解码器源码树 `{data['source_tree'][:8]}`。"
        f"两版使用 Pion `{data['pionc'][:8]}` release，与 {data['reference']} 在同轮交替对拍。"
        "参考程序以命令行黑盒运行。每次运行都是一个进程，解码一次并向标准输出写 PPM RGB24。"
        f"预热 {data['warmup']} 轮，交替采样 {data['rounds']} 轮，各输入的输出逐字节一致。"
        f"{len(rows)} 项中 Pion 快 {verdicts.count('快')} 项，慢 {verdicts.count('慢')} 项，"
        f"持平 {verdicts.count('持平')} 项。"
        f"[完整指标]({djvu.OUTPUTS[0]}) · [数据]({djvu.SOURCES[0]})",
        "",
        "| 输入 | Pion (ms) | 参考 (ms) | 倍率 | Pion / 参考峰值 RSS (MiB) | 判读 |",
        "| --- | ---: | ---: | ---: | ---: | --- |",
    ]
    for (row, ratio), verdict in zip(rows, verdicts):
        pion, ref = row["pion"], row["ref"]
        lines.append(f"| `{row['name']}` | {pion['median_ms']:.3f} | {ref['median_ms']:.3f} | {ratio:.2f}× | "
                     f"{pion['peak_rss_mib']:.2f} / {ref['peak_rss_mib']:.2f} | {verdict} |")
    return lines


def render_gif(root):
    data = object_fields(read_json(root / GIF), (
        "schema_version", "host", "pionc", "go", "cc", "warmup", "rounds", "cases",
    ))
    schema_version(data["schema_version"], 1)
    lines = [
        "### GIF89a 索引帧编码",
        "",
        f"{data['host']}，Pion `{data['pionc'][:8]}` release、Go {data['go']} `image/gif`，"
        f"{data['cc']}。预热 {data['warmup']} 轮，交替采样 {data['rounds']} 轮。"
        "两端输出的 GIF 逐字节一致。计时含进程启动与输入读取，"
        "RSS 含基准预载的输入帧。",
        f"[复现脚本](packages/gif/bench/bench_compare.py) · [采样与 SHA-256]({GIF})",
        "",
        "| 输入 | Pion / Go 中位数 (ms) | Pion / Go 吞吐 (MB/s) | Pion / Go 峰值 RSS (MiB) | 倍率 |",
        "| --- | ---: | ---: | ---: | ---: |",
    ]
    for case in data["cases"]:
        object_fields(case, ("width", "height", "frames", "iterations", "input_sha256",
                             "stdout_sha256", "stdout_bytes", "results"))
        pion, go = case["results"]
        if (pion["name"], go["name"]) != ("pion", "go"):
            raise DocError(f"{GIF}: expected Pion and Go results")
        for digest in (case["input_sha256"], case["stdout_sha256"]):
            if not re.fullmatch(r"[0-9a-f]{64}", digest):
                raise DocError(f"{GIF}: invalid SHA-256")
        for result in (pion, go):
            if len(result["samples_ms"]) != data["rounds"] or min(
                finite_number(result[field]) for field in (
                    "median_ms", "throughput_mb_s", "peak_rss_bytes",
                )
            ) <= 0:
                raise DocError(f"{GIF}: invalid measurement")
        ratio = go["median_ms"] / pion["median_ms"]
        lines.append(
            f"| {case['width']}×{case['height']} × {case['frames']} 帧，重复 {case['iterations']} 次 | "
            f"{pion['median_ms']:.3f} / {go['median_ms']:.3f} | "
            f"{pion['throughput_mb_s']:.2f} / {go['throughput_mb_s']:.2f} | "
            f"{pion['peak_rss_bytes'] / 2**20:.2f} / {go['peak_rss_bytes'] / 2**20:.2f} | {ratio:.2f}× |"
        )
    return lines


def render_gif_lzw_fast_path(root):
    data = object_fields(read_json(root / GIF_LZW_FAST_PATH), (
        "schema_version", "compiler_rev", "fixture", "baseline_version", "candidate_version", "arm", "linux",
    ))
    schema_version(data["schema_version"], 1)
    arm = object_fields(data["arm"], ("host", "baseline_ms", "candidate_ms"))
    linux = object_fields(data["linux"], ("host", "baseline_ir", "candidate_ir"))
    times = [arm["baseline_ms"], arm["candidate_ms"]]
    if any(len(samples) != 9 or min(map(finite_number, samples)) <= 0 for samples in times):
        raise DocError(f"{GIF_LZW_FAST_PATH}: expected nine positive samples per encoder")
    old_ir, new_ir = (finite_number(linux[key]) for key in ("baseline_ir", "candidate_ir"))
    if min(old_ir, new_ir) <= 0:
        raise DocError(f"{GIF_LZW_FAST_PATH}: expected positive instruction counts")
    change = 100 * (statistics.median(new / old for old, new in zip(*times)) - 1)
    return [
        "### GIF LZW 编码热路径",
        "",
        f"{data['fixture']}，Pion `{data['compiler_rev'][:8]}` release。"
        f"对照 `{data['baseline_version']}` 与 `{data['candidate_version']}` 的同一编码入口，"
        f"九轮配对墙钟取每轮比值的中位数。[测量数据]({GIF_LZW_FAST_PATH})",
        "",
        "| 指标 | 基线 | 新版 | 变化 |",
        "| --- | ---: | ---: | ---: |",
        f"| {arm['host']} 墙钟中位数（ms） | {statistics.median(times[0]):.3f} | "
        f"{statistics.median(times[1]):.3f} | {change:+.1f}%（配对） |",
        f"| {linux['host']} Callgrind 指令数 | {old_ir:,.0f} | "
        f"{new_ir:,.0f} | {100 * (new_ir / old_ir - 1):+.2f}% |",
    ]


def paired_ratio(reference, measured):
    """Geometric mean and 95% confidence interval of nine paired speed ratios."""
    logs = [math.log(a / b) for a, b in zip(reference, measured, strict=True)]
    if len(logs) != 9:
        raise DocError("paired ratios need nine rounds")
    margin = 2.306 * statistics.stdev(logs) / 3  # Student t, 8 degrees of freedom
    mean = statistics.fmean(logs)
    return tuple(math.exp(value) for value in (mean, mean - margin, mean + margin))


def render_gif_play(root):
    data = object_fields(read_json(root / GIF_PLAY), (
        "schema_version", "host", "pionc", "go", "cc", "warmup", "rounds", "cases",
    ))
    schema_version(data["schema_version"], 1)
    lines = [
        "### GIF 逐帧解码",
        "",
        f"{data['host']}，Pion `{data['pionc'][:8]}` release、Go {data['go']} `image/gif`，"
        f"{data['cc']}。预热 {data['warmup']} 轮，交替采样 {data['rounds']} 轮。"
        "960×540 动画依次合成每一帧。三路实现全部合成帧的 SHA-256 一致，计时轮次比较末帧。"
        "逐帧接口通过 mmap 读取输入，峰值 RSS 含已映射的文件页，匿名内存不含。",
        f"[复现脚本](packages/gif/bench/bench_compare.py) · [采样与 SHA-256]({GIF_PLAY})",
        "",
        "| 输入 | 逐帧 / `decode` / Go 中位数 (ms) | 逐帧 / `decode` / Go 峰值 RSS (MiB) | "
        "逐帧匿名内存 (MiB) | 对 Go 配对倍率 [95% 区间] |",
        "| --- | ---: | ---: | ---: | ---: |",
    ]
    kinds = {"delta": "局部更新", "full": "整帧重绘"}
    for case in data["cases"]:
        object_fields(case, ("kind", "width", "height", "frames", "gif_bytes", "input_sha256",
                             "all_frames_sha256", "pion_frames_anonymous_bytes", "step_back_ms",
                             "stdout_sha256", "results"))
        if [row["name"] for row in case["results"]] != ["pion_frames", "pion_decode", "go"]:
            raise DocError(f"{GIF_PLAY}: unexpected implementations")
        for digest in (case["input_sha256"], case["all_frames_sha256"], case["stdout_sha256"]):
            if not re.fullmatch(r"[0-9a-f]{64}", digest):
                raise DocError(f"{GIF_PLAY}: invalid SHA-256")
        for result in case["results"]:
            if len(result["samples_ms"]) != data["rounds"] or min(
                finite_number(result["median_ms"]), finite_number(result["peak_rss_bytes"]),
            ) <= 0:
                raise DocError(f"{GIF_PLAY}: invalid measurement")
        times = " / ".join(f"{row['median_ms']:.1f}" for row in case["results"])
        memory = " / ".join(f"{row['peak_rss_bytes'] / 2**20:.1f}" for row in case["results"])
        ratio, low, high = paired_ratio(
            case["results"][2]["samples_ms"], case["results"][0]["samples_ms"],
        )
        lines.append(
            f"| {kinds[case['kind']]} × {case['frames']} 帧（{case['gif_bytes'] / 1e6:.1f} MB） | {times} | "
            f"{memory} | {finite_number(case['pion_frames_anonymous_bytes']) / 2**20:.1f} | "
            f"{ratio:.4f} [{low:.4f}, {high:.4f}] |"
        )
    return lines


def render_png(root):
    data = png.load(root)
    whole, rows = (data[side] for side in png.SIDES)
    ratio = whole["median_ms"] / rows["median_ms"]
    growth = 100 * (rows["encoded_bytes"] / whole["encoded_bytes"] - 1)
    return [
        "### PNG 按行编码",
        "",
        f"{data['host']}，png 0.1.4（`{data['source_rev'][:8]}`），Pion `{data['pionc'][:8]}` release。"
        f"生成并编码 {data['width']}×{data['height']} RGBA，`PngRowWriter` 每批 {data['batch_rows']} 行，"
        f"`encode_rgba` 一次整图。预热 {data['warmup']} 轮，交替采样 {data['rounds']} 轮。"
        "两个文件字节不同，计时前各自解码并与源像素逐字节比对。"
        f"[完整指标]({png.OUTPUTS[0]}) · [数据]({png.SOURCES[0]})",
        "",
        "| 指标 | `PngRowWriter` | `encode_rgba` | 判读 |",
        "| --- | ---: | ---: | --- |",
        f"| 中位数 (ms) | {rows['median_ms']:.3f} | {whole['median_ms']:.3f} | "
        f"{ratio:.2f}×，{direction(ratio)} |",
        f"| 文件 (B) | {rows['encoded_bytes']:,} | {whole['encoded_bytes']:,} | {growth:+.1f}% |",
        f"| 峰值 RSS (MiB) | {rows['peak_rss_mib']:.2f} | {whole['peak_rss_mib']:.2f} | "
        f"{100 * (rows['peak_rss_mib'] / whole['peak_rss_mib'] - 1):+.1f}% |",
    ]


def render_sha1(root):
    data = crypto_sha1.load(root)
    runs = {(run["target"], run["impl"]): run for run in data["runs"]}
    record = data["pr_record"]
    go = record["go"]
    lines = [
        "### SHA-1",
        "",
        f"{data['host']}，crypto 0.8.8（`{data['source_revs']['0.8.8'][:8]}`）对 0.8.7 内核"
        f"（`{data['source_revs']['0.8.7'][:8]}`）和 Go {data['go']}，Pion `{data['pionc'][:8]}` release。"
        f"流式哈希 {data['input_bytes'] // 2**20} MiB，预热 {data['warmup']} 轮，"
        f"交替采样 {data['rounds']} 轮，输出逐字节一致。Wasm32 用 Node {data['node']}，"
        "未经 `wasm-opt`。时间含进程启动，Node 启动会压低 Wasm32 倍率。"
        f"倍率为对照中位数 ÷ 0.8.8 中位数。[数据]({crypto_sha1.SOURCES[0]})",
        "",
        "| 目标 | 对照 | 0.8.8 (ms) | 对照 (ms) | 倍率 | 判读 |",
        "| --- | --- | ---: | ---: | ---: | --- |",
    ]
    for target, impl in crypto_sha1.RUNS:
        if impl != "0.8.8":
            new, other = runs[target, "0.8.8"]["median_ms"], runs[target, impl]["median_ms"]
            name = "Go" if impl == "go" else impl
            lines.append(f"| {target} | {name} | {new:.3f} | {other:.3f} | {other/new:.2f}× | "
                         f"{direction(other/new)} |")
    lines += [
        "",
        f"[PR #515]({record['url']}) 另记录了各消息长度的新旧内核对比：{record['rounds']} 轮交替，"
        "单核，每轮摘要一致，未记录 CPU 型号和 stdout SHA-256，仓内基准不含这些负载。"
        f"同一记录中 {go['input_bytes'] // 2**20} MiB 流式哈希对 {go['version']} 为 {go['new_ms']} 对 "
        f"{go['go_ms']} ms（{go['go_ms'] / go['new_ms']:.2f}×）。",
        "",
        "| 负载 | Native 旧 → 新 (ms) | 倍率 | Wasm32 旧 → 新 (ms) | 倍率 |",
        "| --- | ---: | ---: | ---: | ---: |",
    ]
    for row in record["workloads"]:
        old, new, wasm_old, wasm_new = (row[field] for field in crypto_sha1.RECORDED)
        lines.append(f"| {row['name']} | {old} → {new} | {old/new:.2f}× | "
                     f"{wasm_old} → {wasm_new} | {wasm_old/wasm_new:.2f}× |")
    return lines


def render_prop(root):
    data = object_fields(read_json(root / PROP), (
        "schema_version", "package_version", "host", "load_note", "pionc", "node",
        "warmup", "rounds", "ops", "workload", "workload_spec", "reproduce",
        "stdout_bytes", "results",
    ))
    schema_version(data["schema_version"], 1)
    if not isinstance(data["workload_spec"], str) or not data["workload_spec"].strip():
        raise DocError(f"{PROP}: workload_spec must be a non-empty string")
    spec_sha256 = sha256(data["workload_spec"].encode("utf-8")).hexdigest()
    if [row["name"] for row in data["results"]] != ["node_ref", "pion_native"]:
        raise DocError(f"{PROP}: expected node_ref and pion_native results")
    evidence_runs = []
    for row in data["results"]:
        object_fields(row, (
            "name", "host", "input_sha256", "raw_stdout_sha256",
            "samples_ms", "median_ms", "min_ms", "p95_ms",
            "ns_per_op", "peak_rss_bytes", "speedup_vs_baseline",
        ))
        evidence_runs.append({
            "host": row["host"],
            "input_sha256": row["input_sha256"],
            "raw_stdout_sha256": row["raw_stdout_sha256"],
        })
    validate_head_to_head(warmup=data["warmup"], rounds=data["rounds"], runs=evidence_runs)
    for row in data["results"]:
        if row["host"] != data["host"]:
            raise DocError(f"{PROP}: {row['name']} host does not match top-level host")
        if row["input_sha256"] != spec_sha256:
            raise DocError(f"{PROP}: {row['name']} input_sha256 does not match workload_spec SHA-256")
        if row["input_sha256"] == row["raw_stdout_sha256"]:
            raise DocError(f"{PROP}: {row['name']} input_sha256 must not reuse raw_stdout_sha256")
        if len(row["samples_ms"]) != data["rounds"] or min(
            finite_number(value) for value in (
                *row["samples_ms"], row["median_ms"], row["min_ms"], row["p95_ms"],
                row["ns_per_op"], row["peak_rss_bytes"], row["speedup_vs_baseline"],
            )
        ) <= 0:
            raise DocError(f"{PROP}: invalid measurement for {row['name']}")
    lines = [
        "### prop",
        "",
        f"{data['host']}，`prop` `{data['package_version']}`，Pion `{data['pionc'][:8]}` release 对 Node.js {data['node']}。"
        f"工作负载：`{data['workload']}`（{data['ops']:,} ops）。"
        f"预热 {data['warmup']} 轮，交替采样 {data['rounds']} 轮，stdout（{data['stdout_bytes']} B）逐字节一致。"
        f"{data['load_note']}。"
        f"[复现脚本]({data['reproduce']}) · [原始样本与 SHA-256]({PROP})",
        "",
        "| 实现 | 中位数 (ms) | Min (ms) | P95 (ms) | ns/op | 峰值 RSS (MiB) | 倍率 |",
        "| --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for row in data["results"]:
        lines.append(
            f"| `{row['name']}` | {row['median_ms']:.3f} | {row['min_ms']:.3f} | {row['p95_ms']:.3f} | "
            f"{row['ns_per_op']:.2f} | {row['peak_rss_bytes'] / 2**20:.2f} | {row['speedup_vs_baseline']:.2f}× |"
        )
    return lines


def render_turn(root):
    data = read_json(root / TURN)
    schema_version(data["schema_version"], 1)
    lines = [
        "### TURN",
        "",
        f"{data['host']}，固定 Pion 工具链 `{data['pionc'][:8]}`，对照 {data['go']}。"
        "每项热身 1 次，交替测量 9 轮，每轮校验完整 stdout。",
        f"[复现命令](packages/turn/bench/README.md) · [原始样本与 SHA-256]({TURN})",
        "",
        "| 负载 | 实现 | 中位数 (ms) | Min (ms) | P95 (ms) | MB/s | ns/包 | 峰值 RSS (MB) |",
        "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    names = {"channel": "ChannelData", "indication": "Send/Data", "allocate": "Allocate"}
    for mode, label in names.items():
        run = data["workloads"][mode]
        if run["rounds"] != 9 or run["warmup"] != 1 or not re.fullmatch(r"[0-9a-f]{64}", run["sha256"]):
            raise DocError(f"{TURN}: invalid {mode} run")
        if [row["name"] for row in run["results"]] != ["Pion", "Go"]:
            raise DocError(f"{TURN}: expected Pion and Go for {mode}")
        for row in run["results"]:
            if len(row["samples_ms"]) != run["rounds"]:
                raise DocError(f"{TURN}: missing {mode} samples")
            median, low, p95, throughput, ns, rss = (
                finite_number(row[key]) for key in
                ("median_ms", "min_ms", "p95_ms", "throughput_mb_s", "ns_per_op", "peak_rss_bytes")
            )
            name = "Go (pion/turn)" if row["name"] == "Go" else row["name"]
            lines.append(f"| {label} | {name} | {median:.3f} | {low:.3f} | "
                         f"{p95:.3f} | {throughput:.2f} | {ns:.2f} | {rss / 1e6:.2f} |")
    return lines


def render_dtls(root):
    data = dtls.load(root)
    lines = [
        "### DTLS 1.2",
        "",
        f"{data['host']}，Pion `{data['pionc'][:8]}` release 对 {data['openssl']} 和 webrtc-rs "
        f"{data['webrtc_rs']}。客户端与服务端同进程、单核，握手为 P-256 证书双向认证加 X25519，"
        f"记录为 {dtls.RECORD_BYTES:,} 字节明文封装后解开。预热 {data['warmup']} 轮，交替采样 "
        f"{data['rounds']} 轮，输出逐字节一致，计时含进程启动。倍率为参考中位数 ÷ Pion 中位数。"
        f"[完整指标与置信区间]({dtls.OUTPUTS[0]}) · [数据]({dtls.SOURCES[0]})",
        "",
        "| 负载 | 对照 | Pion (ms) | 对照 (ms) | Pion / 对照 | 倍率 | 判读 |",
        "| --- | --- | ---: | ---: | ---: | ---: | --- |",
    ]
    for work in data["workloads"]:
        name = f"{work['count']:,} " + ("次握手" if work["mode"] == "hs" else "条记录")
        pion = work["results"]["pion"]["median_ms"]
        for key in ("openssl", "webrtc_rs"):
            other = work["results"][key]["median_ms"]
            lines.append(f"| {name} | {dtls.IMPLS[key]} | {pion:.1f} | {other:.1f} | "
                         f"{dtls.rate(work, pion)} / {dtls.rate(work, other)} | {other / pion:.2f}× | "
                         f"{direction(other / pion)} |")
    return lines


def render_zstd(root):
    data = object_fields(read_json(root / ZSTD), (
        "schema_version", "pionc", "old", "libzstd", "warmup", "rounds", "hosts", "cases",
    ))
    schema_version(data["schema_version"], 1)
    lines = [
        "### Zstandard 解码与压缩热循环",
        "",
        f"同一编译器 Pion `{data['pionc'][:8]}` release 构建本版与 {data['old']}，对照 {data['libzstd']}。"
        f"1 MiB 语料，预热 {data['warmup']} 轮，交替采样 {data['rounds']} 轮，stdout 逐字节一致。"
        "倍率为逐轮配对比值的中位数与自助法 95% 区间，含进程启动。"
        f"[复现脚本](packages/zstd/bench/run_bench.sh) · [原始采样、RSS 与 SHA-256]({ZSTD})",
        "",
        *(f"- {host}：{about}" for host, about in data["hosts"].items()),
        "",
        "| 主机 | 负载 | 本版 (MB/s) | 相对旧版 | 相对 libzstd | 峰值 RSS 旧 → 新 (MiB) | 对 libzstd |",
        "| --- | --- | ---: | ---: | ---: | ---: | --- |",
    ]
    for case in data["cases"]:
        object_fields(case, ("host", "name", "stdout_sha256", "mb_per_run", "samples_ms",
                             "vs_old", "vs_libzstd", "peak_rss_mib"))
        if case["host"] not in data["hosts"] or not re.fullmatch(r"[0-9a-f]{64}", case["stdout_sha256"]):
            raise DocError(f"{ZSTD}: invalid host or SHA-256")
        for impl in ("old", "new", "libzstd"):
            if len(case["samples_ms"][impl]) != data["rounds"] or min(
                    map(finite_number, case["samples_ms"][impl])) <= 0:
                raise DocError(f"{ZSTD}: invalid samples")
        speed = case["mb_per_run"] * 1000 / statistics.median(case["samples_ms"]["new"])
        old, ref = ("{:.2f}× [{:.2f}, {:.2f}]".format(*case[key]) for key in ("vs_old", "vs_libzstd"))
        rss = case["peak_rss_mib"]
        lines.append(f"| {case['host']} | {case['name']} | {speed:.0f} | {old} | {ref} | "
                     f"{rss['old']:.2f} → {rss['new']:.2f} | {direction(case['vs_libzstd'][0])} |")
    return lines


def render_sctp(root):
    data = sctp.load(root)
    lines = [
        "### SCTP 与 WebRTC 数据通道",
        "",
        f"{data['host']}，sctp 0.1.0，Pion `{data['pionc'][:8]}` release 对 sctp-proto "
        f"{data['sctp_proto']}（webrtc-rs/sctp 的 Sans-IO 分支）。"
        f"同进程两端互传并逐条比对内容，预热 {data['warmup']} 轮，交替采样 {data['rounds']} 轮，输出逐字节一致。"
        f"倍率为 sctp-proto 中位数 ÷ Pion 中位数，附 95% 置信区间。[完整指标]({sctp.OUTPUTS[0]}#benchmark) · "
        f"[数据]({sctp.SOURCES[0]})",
        "",
        "| 负载 | Pion (ms) | sctp-proto (ms) | 倍率 | 95% 区间 | 判读 |",
        "| --- | ---: | ---: | ---: | ---: | --- |",
    ]
    for name in sctp.WORKLOADS:
        pion, other = data["workloads"][name]["runs"]
        low, high = other["pion_speedup_ci95"]
        verdict = "持平" if low <= 1 <= high else direction(other["pion_speedup"])
        lines.append(f"| `{name}` | {pion['median_ms']:.1f} | {other['median_ms']:.1f} | "
                     f"{other['pion_speedup']:.2f}× | {low:.2f}–{high:.2f} | {verdict} |")
    return lines


def render_sqlite_index(root):
    data = object_fields(read_json(root / SQLITE_INDEX), ("schema_version", "host", "baseline_revision", "pion_compiler_revision", "cases"))
    schema_version(data["schema_version"], 1)
    lines = [
        "## SQLite 索引统计与唯一索引",
        "",
        f"在 {data['host']} 上预填同一数据库文件，每组预热 1 轮并交替采样 7 轮。"
        "计时包含进程启动、执行 SQL、校验输出与回滚。",
        "",
        "| 操作 | 行数 | 实现 | CPU 中位数（ms） | Wall 最小值（ms） | Wall p95（ms） | ns/行 | 峰值 RSS（MB） | CPU 相对基线 |",
        "| --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for case in data["cases"]:
        runs = case["results"]
        validate_head_to_head(warmup=case["warmup"], rounds=case["rounds"], runs=[
            {"host": data["host"], "input_sha256": case["input_sha256"], "raw_stdout_sha256": case["sha256"]}
            for _ in runs
        ])
        baseline = runs[0]["cpu_median_ms"]
        for run in runs:
            lines.append(
                f"| {case['operation']} | {case['ops']:,} | {run['name']} | "
                f"{run['cpu_median_ms']:.3f} | {run['min_ms']:.3f} | {run['p95_ms']:.3f} | "
                f"{run['ns_per_op']:.0f} | {run['peak_rss_bytes'] / 1e6:.2f} | "
                f"{baseline / run['cpu_median_ms']:.2f}× |"
            )
    lines += ["", f"[复现方法](packages/sqlite/bench/README.md) · [原始样本与 SHA-256]({SQLITE_INDEX})"]
    return lines


def render(root):
    ranges, retest = load_history(root)
    lines = [
        "按工作负载查找同机基准、比较条件和原始证据。各批次分别报告，"
        "不同机器、工具链、输入和版本的数据不合算，也不据此推导版本间收益。"
        f"新结果写入各域的数据源。{source_link(21, 32, '采样与输出校验方法')}",
        "",
        "## 包级基准",
        "",
        f"- {json_bench.summary(root)}[用时、内存与复现方法]({json_bench.OUTPUTS[0]})",
        f"- {mldsa65.summary(root)}[完整指标]({mldsa65.OUTPUTS[0]}) · [数据]({mldsa65.SOURCES[0]})",
        f"- {threep.summary(root)}[完整指标]({threep.OUTPUTS[0]}) · [数据]({threep.SOURCES[0]})",
        f"- {chisel.summary(root)}[完整指标]({chisel.OUTPUTS[0]}) · [数据]({chisel.SOURCES[0]})",
        "- 归档容器流式读取对照：CPIO 对比 GNU cpio（[完整指标](packages/cpio/BENCHMARKS.md)）、"
        "RAR4/RAR5 对比 libarchive `bsdtar`（[完整指标](packages/rar/BENCHMARKS.md)）。",
        "- 邮件解析和协议路径的历史结果覆盖签验、MIME 树、握手、数据报和吞吐。"
        "各包页给出比较口径、历史数据和当前样本缺口。",
        "  " + " · ".join(f"[`{pkg}`]({REPORTS[pkg]})" for pkg in pkg_benchmarks.PACKAGES),
        "- Folio 的页面渲染、稳态内核、Wasm 体积与内存由报告索引汇总。"
        "渲染按页呈现领先、落后和区间跨过持平线的结果，附像素校验与原始样本。",
        f"  [Folio 报告索引]({REPORTS['folio']})",
        "- Folio Text 覆盖文本提取、选区和输出一致性，按各自语料和参考实现查看。",
        f"  [Folio Text 门禁]({REPORTS['folio_text']}) · [数据索引]({folio_text_gate.SOURCES[0]})",
        "",
        *render_sqlite_index(root),
        "",
        *render_turn(root),
        "",
        *render_tiff(root),
        "",
        *render_djvu(root),
        "",
        *render_gif(root),
        "",
        *render_gif_lzw_fast_path(root),
        "",
        *render_gif_play(root),
        "",
        *render_png(root),
        "",
        *render_sha1(root),
        "",
        *render_dtls(root),
        "",
        *render_zstd(root),
        "",
        *render_sctp(root),
        "",
        *render_prop(root),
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
