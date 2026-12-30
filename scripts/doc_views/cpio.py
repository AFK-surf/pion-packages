"""Render the CPIO comparison against GNU cpio."""
import re

from doc_lib.schema import DocError, read_json, schema_version

OUTPUTS = ("packages/cpio/BENCHMARKS.md",)
SOURCES = ("docs/data/cpio_bench.json",)


def validate(root):
    render(root)


def render(root):
    report = read_json(root / SOURCES[0])
    schema_version(report["schema_version"], 1)
    lines = [
        f'{report["host"]}，Pion release `{report["compiler_rev"][:8]}` 对比 '
        f'{report["reference"]}。归档输入取自仓库 `{report["corpus_rev"][:8]}` 的 '
        "tar、zip 和 flate 源码。计时包含进程启动与 payload 写出。",
        f"[复现脚本](bench/run_bench.py) · [原始样本与输出 SHA-256](../../{SOURCES[0]})",
        "",
        "| 格式 | 实现 | 中位数 (ms) | Min (ms) | P95 (ms) | MB/s | 峰值 RSS (MB) | 相对 GNU |",
        "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for fmt in ("odc", "newc", "crc"):
        run = report["runs"][fmt]
        if (run["warmup"] < 1 or run["rounds"] < 5 or
                not re.fullmatch(r"[0-9a-f]{64}", run["sha256"]) or
                [row["name"] for row in run["results"]] != ["gnu", "pion"]):
            raise DocError(f"{SOURCES[0]}: invalid {fmt} run")
        for row in run["results"]:
            if len(row["samples_ms"]) != run["rounds"]:
                raise DocError(f"{SOURCES[0]}: invalid {fmt} sample count")
            lines.append(
                f"| {fmt} | {row['name']} | {row['median_ms']:.3f} | {row['min_ms']:.3f} | "
                f"{row['p95_ms']:.3f} | {row['throughput_mb_s']:.2f} | "
                f"{row['peak_rss_bytes'] / 1_000_000:.2f} | {row['speedup_vs_baseline']:.2f}× |"
            )
    return {OUTPUTS[0]: "\n".join(lines) + "\n"}
