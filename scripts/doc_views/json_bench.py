"""Report JSON binary sizes and interleaved runs from the same input."""

import statistics

from doc_lib.schema import (DocError, finite_number, key_order, object_fields, read_json,
                            schema_version, validate_head_to_head)

SOURCES = ("docs/data/json_bench.json",)
OUTPUTS = ("packages/json/bench/README.md",)


def samples(values, count):
    if len(values) != count or any(finite_number(value) <= 0 for value in values):
        raise DocError(f"expected {count} positive JSON benchmark samples")


def validate(root):
    data = object_fields(read_json(root / SOURCES[0]), (
        "schema_version", "baseline_revision", "src_trees", "pion_compiler_revision",
        "host", "tools", "wasm_opt", "binary_bytes", "cases"))
    schema_version(data["schema_version"], 1)
    if [case["name"] for case in data["cases"]] != ["w1", "w2", "w3"]:
        raise DocError("expected all three JSON workloads")
    for case in data["cases"]:
        runs = key_order(case["runs"], "name")
        if [run["name"] for run in runs] != ["base", "base_wasm", "flat", "flat_wasm", "go", "rust"]:
            raise DocError("missing JSON benchmark implementation")
        validate_head_to_head(warmup=case["warmup"], rounds=case["rounds"], runs=[
            {"host": data["host"], "input_sha256": case["input_sha256"],
             "raw_stdout_sha256": case["sha256"]} for _ in runs])
        for run in runs:
            samples(run["samples_ms"], case["rounds"])
            samples(run["rss_samples_bytes"], case["rounds"])
        for pair in case["paired_native_cpu_ms"].values():
            samples(pair["base"], 24)
            samples(pair["flat"], 24)
    return data


def summary(root):
    sizes = read_json(root / SOURCES[0])["binary_bytes"]
    before, after = (sizes[key]["wasm_br11"] for key in ("base", "flat"))
    return (f"JSON 读写共用幂表后，基准程序的 Wasm 经 Brotli 11 压缩从 {before:,} 降至 "
            f"{after:,} 字节（{after / before - 1:.1%}）。")


def render(root):
    data = validate(root)
    lines = [
        summary(root) + "体积包括基准程序及其依赖。",
        "",
        f"{data['host']}。base 为 `{data['baseline_revision'][:9]}`，flat 为共用幂表的版本。"
        "在同一台共享机器上按轮交替执行，含进程启动。倍率为 Rust 中位数除以该行中位数。",
        "W1 解析并遍历事件，W2 读写筛选后的记录，W3 在五万键对象中查找并规范化输出。",
        "",
        "| 输入 | 实现 | 中位数 ms | 最小 ms | p95 ms | MB/s | 峰值 RSS MB | 倍率 |",
        "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for case in data["cases"]:
        runs = {run["name"]: run for run in case["runs"]}
        baseline = statistics.median(runs["rust"]["samples_ms"])
        for name, run in runs.items():
            ms = run["samples_ms"]
            median = statistics.median(ms)
            p95 = statistics.quantiles(ms, n=20, method="inclusive")[-1]
            lines.append(
                f"| {case['name']} | {name} | {median:.3f} | {min(ms):.3f} | {p95:.3f} | "
                f"{case['input_bytes'] / median / 1000:.2f} | {max(run['rss_samples_bytes']) / 1e6:.2f} | "
                f"{baseline / median:.2f}× |")
    lines += [
        "",
        "原生版在 W1 和 W3 的墙钟时间变长，W2 变短，Wasm 三项中位数均变短。"
        "同一程序各轮用时相差数倍，无法据此认定性能改善。另在两台机器上交替测量原生进程的用户和系统 CPU 时间，"
        "每组预热一次后保留 24 对。下表给出每对 flat 相对 base 用时变化的中位数，负值表示用时减少。",
        "",
        "| 机器 | W1 | W2 | W3 |",
        "| --- | ---: | ---: | ---: |",
    ]
    for host in data["cases"][0]["paired_native_cpu_ms"]:
        changes = []
        for case in data["cases"]:
            pair = case["paired_native_cpu_ms"][host]
            change = statistics.median(b / a - 1 for a, b in zip(pair["base"], pair["flat"]))
            changes.append(f"{change:+.2%}")
        lines.append(f"| {host} | " + " | ".join(changes) + " |")
    return {OUTPUTS[0]: "\n".join(lines) + "\n"}
