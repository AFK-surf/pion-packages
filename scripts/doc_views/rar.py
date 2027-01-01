"""Render the RAR4/RAR5 comparison against libarchive (bsdtar)."""
import re

from doc_lib.schema import DocError, read_json, schema_version

OUTPUTS = ("packages/rar/BENCHMARKS.md",)
SOURCES = ("docs/data/rar_bench.json",)
WORKLOADS = ("rar4_list", "rar5_list", "rar4_extract", "rar5_extract")


def validate(root):
    render(root)


def render(root):
    report = read_json(root / SOURCES[0])
    schema_version(report["schema_version"], 1)
    lines = [
        f'{report["host"]}，Pion release `{report["compiler_rev"][:8]}` 对比 '
        f'`{report["reference"]}`。归档输入取自仓库 `{report["corpus_rev"][:8]}` 的 '
        f'{report["corpus_files"]} 个源文件（tar/zip/flate/json/markdown），'
        "分别打包为 RAR4 与 RAR5 Store 归档。计时包含进程启动与完整 stdout 写出。",
        f"[复现脚本](bench/run_bench.py) · [原始样本与输出 SHA-256](../../{SOURCES[0]})",
        "",
        "| 负载 | 实现 | 中位数 (ms) | Min (ms) | P95 (ms) | MB/s | 峰值 RSS (MiB) | 相对 bsdtar |",
        "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for name in WORKLOADS:
        run = report["runs"][name]
        if (
            run["warmup"] < 1
            or run["rounds"] < 5
            or not re.fullmatch(r"[0-9a-f]{64}", run["sha256"])
            or [row["name"] for row in run["results"]] != ["bsdtar", "pion"]
        ):
            raise DocError(f"{SOURCES[0]}: invalid {name} run")
        for row in run["results"]:
            if len(row["samples_ms"]) != run["rounds"]:
                raise DocError(f"{SOURCES[0]}: invalid {name} sample count")
            lines.append(
                f"| `{name}` | `{row['name']}` | {row['median_ms']:.3f} | {row['min_ms']:.3f} | "
                f"{row['p95_ms']:.3f} | {row['throughput_mb_s']:.2f} | "
                f"{row['peak_rss_bytes'] / 1048576:.2f} | {row['speedup_vs_baseline']:.2f}× |"
            )
    return {OUTPUTS[0]: "\n".join(lines) + "\n"}
