"""Benchmark table of packages/sctp, from the summary of its bench/bench_compare.py."""

from doc_lib.schema import (DocError, finite_number, object_fields, read_json, schema_version,
                            validate_head_to_head)

SOURCES = ("docs/data/sctp_bench.json",)
OUTPUTS = ("packages/sctp/README.md",)
RUN = ("impl", "median_ms", "ci95_ms", "min_ms", "p95_ms", "peak_rss_mib", "pion_speedup", "pion_speedup_ci95")
WORKLOADS = {
    "crc": "CRC-32C of 2,000,000 packets of 1200 bytes",
    "bulk": "16,000 messages of 64 KiB",
    "small": "3,000,000 messages of 100 bytes",
    "lossy": "4,000 messages of 64 KiB, every 50th packet lost",
}
IMPLS = ["pion", "sctp-proto"]


def load(root):
    data = object_fields(read_json(root / SOURCES[0]),
                         ("schema_version", "host", "cpu_pinning", "warmup", "rounds", "pionc", "rust",
                          "sctp_proto", "source_rev", "workloads"))
    schema_version(data["schema_version"], 1)
    object_fields(data["workloads"], WORKLOADS)
    for name, work in data["workloads"].items():
        object_fields(work, ("stdout_sha256", "bytes", "messages", "runs"))
        if [run["impl"] for run in work["runs"]] != IMPLS:
            raise DocError(f"{SOURCES[0]}: {name}: expected runs of {IMPLS}")
        for run in work["runs"]:
            object_fields(run, RUN)
            for field in RUN[1:]:
                values = run[field] if field.endswith(("ci95", "ci95_ms")) else [run[field]]
                if min(map(finite_number, values)) <= 0:
                    raise DocError(f"{SOURCES[0]}: {name}: {field} must be positive")
        # The programs generate their input, so the digest of what they report about it stands for both.
        evidence = {"host": data["host"], "input_sha256": work["stdout_sha256"],
                    "raw_stdout_sha256": work["stdout_sha256"]}
        validate_head_to_head(warmup=data["warmup"], rounds=data["rounds"], runs=[evidence] * len(work["runs"]))
    return data


def validate(root):
    load(root)


def render(root):
    data = load(root)
    lines = [
        f"{data['host']}, {data['cpu_pinning']}. Pion is `pionc build --release` at `{data['pionc'][:8]}`, "
        f"Rust {data['rust']} with LTO, sctp-proto {data['sctp_proto']}. "
        f"{data['warmup']} warmup and {data['rounds']} interleaved rounds; medians with 95% bootstrap intervals. "
        "Both programs print the same counters and checksum of the received data.",
        "",
        "| Workload | | Median (ms) | 95% CI | MB/s | Peak RSS (MiB) | Time vs Pion | 95% CI |",
        "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for name, title in WORKLOADS.items():
        work = data["workloads"][name]
        for run in work["runs"]:
            low, high = run["ci95_ms"]
            ratio = "1.00x | " if run["impl"] == "pion" else (
                f"{run['pion_speedup']:.2f}x | {run['pion_speedup_ci95'][0]:.2f}–{run['pion_speedup_ci95'][1]:.2f}")
            lines.append(f"| `{name}` | {run['impl']} | {run['median_ms']:.1f} | {low:.1f}–{high:.1f} | "
                         f"{work['bytes'] / run['median_ms'] / 1000:.0f} | {run['peak_rss_mib']:.2f} | {ratio} |")
    lines += ["", *(f"- `{name}`: {title}. Output `sha256:{data['workloads'][name]['stdout_sha256']}`."
                    for name, title in WORKLOADS.items())]
    return {OUTPUTS[0]: "\n".join(lines) + "\n"}
