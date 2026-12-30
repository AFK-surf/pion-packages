"""Render the Chisel pure-Pion self-benchmark report from docs/data/chisel_bench.json."""

import re

from doc_lib.schema import DocError, finite_number, object_fields, read_json, schema_version

OUTPUTS = ("packages/chisel/BENCHMARKS.md",)
SOURCES = ("docs/data/chisel_bench.json",)
WORKLOADS = ("flange_glb", "bracket_audit", "grid20_csg", "quad_preview_256")


def load(root):
    data = object_fields(read_json(root / SOURCES[0]), (
        "schema_version", "host", "pionc", "mode", "warmup", "rounds", "workloads",
    ))
    schema_version(data["schema_version"], 1)
    if data["mode"] != "pure-pion-self-benchmark":
        raise DocError(f"{SOURCES[0]}: unexpected mode {data['mode']!r}")
    for mode in WORKLOADS:
        run = data["workloads"][mode]
        if (run["rounds"] != data["rounds"] or run["warmup"] != data["warmup"]
                or not re.fullmatch(r"[0-9a-f]{64}", run["stdout_sha256"])):
            raise DocError(f"{SOURCES[0]}: invalid {mode} run")
        rows = run["results"]
        if len(rows) != 1 or rows[0]["name"] != "pion":
            raise DocError(f"{SOURCES[0]}: expected single pion row for {mode}")
        row = rows[0]
        if len(row["samples_ms"]) != data["rounds"] or min(
            finite_number(row[k]) for k in ("median_ms", "min_ms", "p95_ms", "peak_rss_bytes")
        ) <= 0:
            raise DocError(f"{SOURCES[0]}: invalid measurement for {mode}")
    return data


def validate(root):
    load(root)


def summary(root):
    data = load(root)
    parts = []
    for mode in WORKLOADS:
        med = data["workloads"][mode]["results"][0]["median_ms"]
        parts.append(f"`{mode}` {med:.2f} ms")
    return (
        f"Chisel 纯 Pion 自测基准（{data['host']}，Pion `{data['pionc'][:8]}` release，"
        f"预热 {data['warmup']} 轮、采样 {data['rounds']} 轮，未调用许可冲突外部二进制，stdout SHA-256 逐轮一致）："
        + "、".join(parts) + "。"
    )


def render(root):
    data = load(root)
    lines = [
        f"{data['host']}，Pion `{data['pionc'][:8]}` release（纯 Pion 自测基准，不调用任何许可冲突外部二进制）。"
        f"每项通过 `scripts/bench_compare.py` 预热 {data['warmup']} 轮、采样 {data['rounds']} 轮，"
        f"stdout SHA-256 逐轮逐字节一致。[原始样本与 SHA-256](../../{SOURCES[0]})",
        "",
        "| 负载 | 中位数 (ms) | 最小值 (ms) | P95 (ms) | 峰值 RSS (MiB) | stdout SHA-256 |",
        "| --- | ---: | ---: | ---: | ---: | --- |",
    ]
    for mode in WORKLOADS:
        run = data["workloads"][mode]
        row = run["results"][0]
        lines.append(
            f"| `{mode}` | {row['median_ms']:.2f} | {row['min_ms']:.2f} | {row['p95_ms']:.2f} | "
            f"{row['peak_rss_bytes'] / 2**20:.2f} | `{run['stdout_sha256'][:16]}` |"
        )
    lines += [
        "",
        "复现命令：",
        "",
        "```sh",
        "PIONC=/path/to/pionc PYTHON=python3 sh packages/chisel/bench/run_bench.sh",
        "```",
    ]
    return {OUTPUTS[0]: "\n".join(lines) + "\n"}
