"""Render the ML-DSA-65 head-to-head benchmark report from docs/data/mldsa65_bench.json."""

import re

from doc_lib.schema import DocError, finite_number, object_fields, read_json, schema_version

OUTPUTS = ("packages/mldsa65/BENCHMARKS.md",)
SOURCES = ("docs/data/mldsa65_bench.json",)


def load(root):
    data = object_fields(read_json(root / SOURCES[0]), (
        "schema_version", "host", "pionc", "node", "noble", "warmup", "rounds", "ops", "workloads",
    ))
    schema_version(data["schema_version"], 1)
    for mode in ("keygen", "sign", "verify"):
        run = data["workloads"][mode]
        if (run["rounds"] != data["rounds"] or run["warmup"] != data["warmup"]
                or not re.fullmatch(r"[0-9a-f]{64}", run["stdout_sha256"])):
            raise DocError(f"{SOURCES[0]}: invalid {mode} run")
        pion, noble = run["results"]
        if (pion["name"], noble["name"]) != ("pion", "noble"):
            raise DocError(f"{SOURCES[0]}: expected pion and noble for {mode}")
        for row in (pion, noble):
            if len(row["samples_ms"]) != data["rounds"] or min(
                finite_number(row[k]) for k in ("median_ms", "min_ms", "p95_ms", "ns_per_op", "peak_rss_bytes")
            ) <= 0:
                raise DocError(f"{SOURCES[0]}: invalid measurement for {mode}/{row['name']}")
    return data


def validate(root):
    load(root)


def summary(root):
    data = load(root)
    parts = []
    for mode in ("keygen", "sign", "verify"):
        pion, noble = data["workloads"][mode]["results"]
        parts.append(f"{mode} {noble['median_ms'] / pion['median_ms']:.2f}×")
    return (
        f"ML-DSA-65 对 {data['noble']}（{data['ops']} 次操作，stdout 逐字节一致）："
        + "、".join(parts) + "。"
    )


def render(root):
    data = load(root)
    lines = [
        f"{data['host']}，Pion `{data['pionc'][:8]}` release 对 Node.js {data['node']} + {data['noble']}。"
        f"每项 {data['ops']} 次操作，预热 {data['warmup']} 轮，交替采样 {data['rounds']} 轮，stdout SHA-256 逐字节一致。"
        f"倍率为 Noble 中位数 ÷ Pion 中位数。[原始样本与 SHA-256](../../{SOURCES[0]})",
        "",
        "| 负载 | Pion 中位数 (ms) | Noble 中位数 (ms) | 倍率 | Pion / Noble 峰值 RSS (MiB) | stdout SHA-256 |",
        "| --- | ---: | ---: | ---: | ---: | --- |",
    ]
    for mode in ("keygen", "sign", "verify"):
        run = data["workloads"][mode]
        pion, noble = run["results"]
        ratio = noble["median_ms"] / pion["median_ms"]
        lines.append(
            f"| `{mode}` | {pion['median_ms']:.2f} | {noble['median_ms']:.2f} | {ratio:.2f}× | "
            f"{pion['peak_rss_bytes'] / 2**20:.2f} / {noble['peak_rss_bytes'] / 2**20:.2f} | "
            f"`{run['stdout_sha256'][:16]}` |"
        )
    return {OUTPUTS[0]: "\n".join(lines) + "\n"}
