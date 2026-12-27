"""Render the ThreeP pure-Pion CPU benchmark report from docs/data/threep_bench.json."""

import re

from doc_lib.schema import DocError, finite_number, object_fields, read_json, schema_version

OUTPUTS = ("packages/threep/BENCHMARKS.md",)
SOURCES = ("docs/data/threep_bench.json",)
MODES = ("scene", "wgsl", "render")


def load(root):
    data = object_fields(read_json(root / SOURCES[0]), (
        "schema_version", "host", "pionc", "warmup", "rounds", "workloads",
    ))
    schema_version(data["schema_version"], 1)
    for mode in MODES:
        run = object_fields(data["workloads"][mode], (
            "description", "ops", "warmup", "rounds", "samples_ms",
            "median_ms", "min_ms", "max_ms", "ms_per_op", "stdout", "stdout_sha256",
        ))
        if (run["rounds"] != data["rounds"] or run["warmup"] != data["warmup"]
                or len(run["samples_ms"]) != data["rounds"]
                or not re.fullmatch(r"[0-9a-f]{64}", run["stdout_sha256"])):
            raise DocError(f"{SOURCES[0]}: invalid {mode} run")
        for key in ("median_ms", "min_ms", "max_ms", "ms_per_op"):
            if finite_number(run[key]) <= 0:
                raise DocError(f"{SOURCES[0]}: invalid {mode}/{key}")
    return data


def validate(root):
    load(root)


def summary(root):
    data = load(root)
    parts = [f"`{m}` {data['workloads'][m]['median_ms']:.2f} ms" for m in MODES]
    return f"ThreeP 纯 Pion CPU 基准（无硬件 GPU 对照）：" + "、".join(parts) + "。"


def render(root):
    data = load(root)
    lines = [
        f"{data['host']}，Pion `{data['pionc'][:8]}` release。纯 Pion CPU 基线"
        f"（未含跨语言或硬件 GPU 对照），每项预热 {data['warmup']} 轮、"
        f"采样 {data['rounds']} 轮，计时含进程启动，各轮 stdout SHA-256 一致。"
        f"[复现脚本](bench/run_bench.sh) · [原始样本与 SHA-256](../../{SOURCES[0]})",
        "",
        "| 负载 | 工作量 | 中位数 (ms) | Min (ms) | Max (ms) | ms/op | stdout SHA-256 |",
        "| --- | --- | ---: | ---: | ---: | ---: | --- |",
    ]
    for mode in MODES:
        run = data["workloads"][mode]
        lines.append(
            f"| `{mode}` | {run['description']} | {run['median_ms']:.3f} | "
            f"{run['min_ms']:.3f} | {run['max_ms']:.3f} | {run['ms_per_op']:.4f} | "
            f"`{run['stdout_sha256'][:16]}` |"
        )
    return {OUTPUTS[0]: "\n".join(lines) + "\n"}
