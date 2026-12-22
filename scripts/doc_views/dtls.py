"""Benchmark table of packages/dtls, rendered from docs/data/dtls_bench.json."""

import re
import statistics

from doc_lib.schema import DocError, finite_number, object_fields, read_json, schema_version

SOURCES = ("docs/data/dtls_bench.json",)
OUTPUTS = ("packages/dtls/README.md",)
IMPLS = {"pion": "Pion", "openssl": "OpenSSL", "webrtc_rs": "webrtc-rs"}
MODES = ("hs", "bulk")
RECORD_BYTES = 1163
NUMBERS = ("median_ms", "min_ms", "p95_ms", "mean_ms", "time_vs_openssl", "peak_rss_mib")
INTERVALS = ("mean_ci95_ms", "time_vs_openssl_ci95")


def load(root):
    data = object_fields(read_json(root / SOURCES[0]), (
        "schema_version", "host", "pionc", "openssl", "webrtc_rs", "rustc", "cc", "command", "warmup", "rounds",
        "workloads"))
    schema_version(data["schema_version"], 1)
    if data["warmup"] < 1 or data["rounds"] < 5 or tuple(w["mode"] for w in data["workloads"]) != MODES:
        raise DocError(f"{SOURCES[0]}: expected both workloads, a warmup and at least 5 rounds")
    for work in data["workloads"]:
        object_fields(work, ("mode", "count", "stdout_sha256", "results"))
        if not re.fullmatch(r"[0-9a-f]{64}", work["stdout_sha256"]) or set(work["results"]) != set(IMPLS):
            raise DocError(f"{SOURCES[0]}: invalid digest or implementations")
        for run in work["results"].values():
            object_fields(run, (*NUMBERS, *INTERVALS, "samples_ms"))
            low_high = [bound for field in INTERVALS for bound in run[field]]
            if len(low_high) != 4 or min(map(finite_number, [*low_high, *(run[f] for f in NUMBERS)])) <= 0:
                raise DocError(f"{SOURCES[0]}: invalid measurement")
            samples = [finite_number(ms) for ms in run["samples_ms"]]
            if len(samples) != data["rounds"] or abs(statistics.median(samples) - run["median_ms"]) > 0.002:
                raise DocError(f"{SOURCES[0]}: samples do not match the rounds or the median")
    return data


def rate(work, median_ms):
    """Microseconds per handshake, or MB/s of application data."""
    if work["mode"] == "hs":
        return f"{median_ms * 1000 / work['count']:.0f} µs"
    return f"{RECORD_BYTES * work['count'] / median_ms / 1000:.0f} MB/s"


def validate(root):
    load(root)


def render(root):
    data = load(root)
    lines = [
        f"{data['host']}. Pion is `pionc build --release` at `{data['pionc'][:8]}`; {data['openssl']}, called from C "
        f"({data['cc']}); webrtc-rs `dtls` {data['webrtc_rs']} (Rust {data['rustc']}).",
        f"{data['warmup']} warmup and {data['rounds']} interleaved rounds; process start is included, and all three "
        "print the same bytes. A run fails unless both sides of every handshake export the same 56 bytes. Time is relative to OpenSSL, lower is better.",
        "",
        "| Work | | Median (ms) | Min (ms) | P95 (ms) | Mean (ms), 95% CI | Each | Peak RSS (MiB) | Time vs OpenSSL, 95% CI |",
        "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for work in data["workloads"]:
        what = f"{work['count']:,} " + ("handshakes" if work["mode"] == "hs" else "records")
        for key, name in IMPLS.items():
            run = work["results"][key]
            (low, high), (rlow, rhigh) = (run[field] for field in INTERVALS)
            versus = "1.00x" if key == "openssl" else f"{run['time_vs_openssl']:.2f}x ({rlow:.2f} to {rhigh:.2f})"
            lines.append(f"| {what} | {name} | {run['median_ms']:.1f} | {run['min_ms']:.1f} | {run['p95_ms']:.1f} | "
                         f"{run['mean_ms']:.1f} ({low:.1f} to {high:.1f}) | {rate(work, run['median_ms'])} | "
                         f"{run['peak_rss_mib']:.2f} | {versus} |")
    return {OUTPUTS[0]: "\n".join(lines) + "\n"}
