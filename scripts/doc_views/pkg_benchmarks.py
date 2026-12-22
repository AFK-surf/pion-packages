"""Render package measurements and their pinned historical sources."""

from hashlib import sha256
from html import escape
import re
from shlex import split
from statistics import median

from bench_compare import percentile

from doc_lib.schema import (
    DocError, finite_number, json_text, key_order, object_fields, read_csv, read_json,
    repo_path, schema_version, unit, validate_head_to_head,
)


PACKAGES = ("email", "iroh_endpoint", "mime", "quic", "tls13", "wireguard")
OUTPUTS = tuple(f"packages/{pkg}/BENCHMARKS.md" for pkg in PACKAGES)
HISTORY = {pkg: f"docs/data/history/{pkg}.csv" for pkg in PACKAGES}
# List reports here once their original measurements and parity evidence are available.
BENCH_SOURCES = ()
SOURCES = (*HISTORY.values(), *BENCH_SOURCES)
SNAPSHOT = "f7b653e7dd65509cd56ee07775a5babf2a252b54"
SNAPSHOT_LINES = dict(zip(PACKAGES, (260, 317, 298, 671, 100, 26)))
# SHA-256 of the parsed snapshot rows in primary-key order, serialized with json_text.
SNAPSHOT_DIGESTS = {
    "email": "2f6ef0c99f71c06da7206072bb1c43192647e78e923be8799275b8fbfa10adf7",
    "iroh_endpoint": "0922649242d49a01ebaaabf1e4a22f0686d86fa8ab8e0fa2279ce4a67cb1357c",
    "mime": "9ccd1a4b0e93160a285fc1cb8b54e32929f6a6e25f2984505440c3eba752fbb1",
    "quic": "9e18786725ee2f534c69136f1021875ce3a4a22968b04010a3659ea66e51134c",
    "tls13": "4aa962c9e2b9f531a2e3d4644efb1b2b3bdc947f8c26ed2465b13ac7b5ff2f62",
    "wireguard": "a6f89d98da0653f1532ce24339b9c7f27bb7be3176fe119c9e6e4cbadc53ba2d",
}
KEY = ("run_id", "scenario", "impl", "metric")
UNITS = {
    "wall_median": "ms", "wall_min": "ms", "wall_p95": "ms",
    "cpu_median": "ms", "cpu_min": "ms", "cpu_p95": "ms",
    "throughput": "MB/s", "wall_per_op": "ns/op", "rss_mb": "MB", "rss_mib": "MiB",
    "median_ratio": "x",
}
RUN_FIELDS = (
    "schema_version", "run_id", "package", "version", "source_rev", "compiler_rev",
    "scenario", "input_sha256", "host", "cpu", "flags", "reference_rev", "kind",
    "evidence_ref", "platform", "warmup", "rounds", "input_bytes", "ops",
    "baseline", "sha256", "stdout_bytes", "results",
)
RESULT_FIELDS = (
    "name", "command", "samples_ms", "median_ms", "min_ms", "p95_ms",
    "throughput_mb_s", "ns_per_op", "peak_rss_bytes", "speedup_vs_baseline",
    "raw_stdout_sha256",
)
REPORT_OPTIONAL = ("title",)
RESULT_OPTIONAL = ("max_ms", "mean_ms", "rss_samples_bytes")
LOCAL_PATH = re.compile(r"(?:^|[\s=:\"'])(?:/(?!\s|$)|~/|\\\\)|\b[A-Za-z]:[/\\]")


def text_field(value):
    if (not isinstance(value, str) or not value.strip() or "|" in value
            or any(ord(char) < 32 for char in value) or LOCAL_PATH.search(value)):
        raise DocError(f"expected single-line text without local paths: {value!r}")
    return value


def matches(value, pattern, label):
    if not isinstance(value, str) or not re.fullmatch(pattern, value):
        raise DocError(f"invalid {label}: {value!r}")
    return value


def digest(value, width=64):
    return matches(value, rf"[0-9a-f]{{{width}}}", "digest")


def count(value, minimum=0):
    if type(value) is not int or value < minimum:
        raise DocError(f"expected integer >= {minimum}, got {value!r}")
    return value


def number(value, minimum=0):
    if finite_number(value) < minimum:
        raise DocError(f"expected number >= {minimum}, got {value!r}")
    return value


def optional_number(value):
    return number(float(value)) if value else None


COLUMNS = {
    "run_id": str, "scenario": str, "impl": str, "metric": str, "value": optional_number,
    "unit": str, "baseline": str, "quality": str, "source_commit": str, "path": str,
    "line_start": int, "line_end": int, "source_blob": str, "anchors": str, "note": str, "role": str,
}


def load_history(root, pkg):
    rows = read_csv(root / HISTORY[pkg], COLUMNS, primary_key=KEY)
    archive = [row for row in rows if row["metric"] == "archive"]
    if sum(row["role"] == "latest" for row in archive) != 1:
        raise DocError(f"{pkg}: expected one latest package report")
    by_run = key_order(archive, "run_id")
    ranges = {row["run_id"]: row for row in by_run}
    path = f"packages/{pkg}/BENCHMARKS.md"
    snapshot = sorted(
        (row for row in archive if row["source_commit"] == SNAPSHOT),
        key=lambda row: row["line_start"],
    )
    next_line = 1
    aliases = set()
    for row in snapshot:
        if row["line_start"] != next_line:
            raise DocError(f"{pkg}: historical snapshot must cover each line once")
        next_line = row["line_end"] + 1
    if next_line != SNAPSHOT_LINES[pkg] + 1:
        raise DocError(f"{pkg}: incomplete historical snapshot")

    for row in rows:
        for field in KEY:
            text_field(row[field])
        if row["quality"] != "legacy":
            raise DocError(f"{pkg}: historical observations must be marked legacy")
        digest(row["source_commit"], 40)
        if str(repo_path(row["path"])) != path:
            raise DocError(f"{pkg}: history must reference {path}")
        start, end = row["line_start"], row["line_end"]
        count(start, 1)
        count(end, start)
        if row["metric"] == "archive":
            digest(row["source_blob"], 40)
            text_field(row["note"])
            unit(row["role"], {"latest", "history"})
            if row["value"] is not None or row["unit"] or row["baseline"] or row["impl"] != "all":
                raise DocError(f"{pkg}: archive rows only index source material")
            for anchor in row["anchors"].split():
                matches(anchor, r"[a-z0-9_-]+", "archive anchor")
                if anchor in aliases:
                    raise DocError(f"{pkg}: duplicate archive anchor {anchor}")
                aliases.add(anchor)
            continue
        if row["value"] is None or row["metric"] not in UNITS:
            raise DocError(f"{pkg}: expected a measurement with a known metric")
        unit(row["unit"], {UNITS[row["metric"]]})
        if row["metric"] == "median_ratio":
            text_field(row["baseline"])
        elif row["baseline"]:
            raise DocError(f"{pkg}: baseline is only used for median_ratio")
        source = ranges.get(row["run_id"])
        if (source is None or source["source_commit"] != row["source_commit"]
                or not source["line_start"] <= start <= end <= source["line_end"]
                or row["anchors"] or row["note"] or row["source_blob"] or row["role"]):
            raise DocError(f"{pkg}: measurement must point inside its archived report")
    if len({row["source_blob"] for row in snapshot}) != 1:
        raise DocError(f"{pkg}: historical snapshot ranges must share one blob")
    return rows, archive


def validate_report(root, pkg, path, run):
    object_fields(run, RUN_FIELDS, REPORT_OPTIONAL)
    if "title" in run:
        text_field(run["title"])
    schema_version(run["schema_version"], 1)
    if run["package"] != pkg or path != f"docs/data/bench/{pkg}/{run['run_id']}.json":
        raise DocError("run package and ID must match the data path")
    matches(run["run_id"], r"[a-z0-9][a-z0-9_-]*", "run ID")
    matches(run["version"], r"\d+\.\d+\.\d+(?:[-+][a-zA-Z0-9.-]+)?", "package version")
    for field in ("source_rev", "compiler_rev"):
        digest(run[field], 40)
    for field in ("scenario", "host", "cpu", "flags", "reference_rev", "baseline"):
        text_field(run[field])
    platform = object_fields(run["platform"], ("system", "release", "machine", "python"))
    for value in platform.values():
        text_field(value)
    if run["kind"] != "head-to-head":
        raise DocError("bench reports require head-to-head evidence")
    for field in ("input_bytes", "ops"):
        if run[field] is not None:
            count(run[field], 1)
    count(run["stdout_bytes"], 1)
    digest(run["input_sha256"])
    stdout = digest(run["sha256"])
    warmup, rounds = count(run["warmup"], 1), count(run["rounds"], 5)
    evidence = object_fields(run["evidence_ref"], ("path", "sha256"))
    artifact = root / repo_path(evidence["path"])
    if (artifact.is_relative_to(root / "docs/data/bench")
            or not artifact.resolve().is_relative_to(root) or not artifact.is_file()):
        raise DocError("missing original comparison artifact")
    if sha256(artifact.read_bytes()).hexdigest() != digest(evidence["sha256"]):
        raise DocError("mismatched original comparison artifact digest")
    original = read_json(artifact)
    evidence_fields = (
        "package", "scenario", "source_rev", "compiler_rev",
        "host", "input_sha256", "warmup", "rounds", "sha256", "stdout_bytes",
    )
    if not isinstance(original, dict):
        raise DocError("original comparison artifact must be a JSON object")
    for field in evidence_fields:
        if original.get(field) != run[field]:
            raise DocError(f"original artifact does not match comparison metadata for {field}")
    if not isinstance(original.get("results"), list):
        raise DocError("original artifact must contain the per-implementation evidence")
    original_results = key_order(original["results"], "name")

    if not isinstance(run["results"], list):
        raise DocError("expected a list of benchmark results")
    results = key_order(run["results"], "name")
    baselines = [row for row in results if row["name"] == run["baseline"]]
    if len(baselines) != 1:
        raise DocError("baseline must name one benchmark implementation")
    baseline_ms = number(baselines[0].get("median_ms"), 0.0001)
    if [row["name"] for row in results] != [row["name"] for row in original_results]:
        raise DocError("original artifact does not match implementation names")
    parity = []
    for result, original_result in zip(results, original_results):
        object_fields(result, RESULT_FIELDS, RESULT_OPTIONAL)
        text_field(result["name"])
        command = text_field(result["command"])
        try:
            for word in split(command):
                text_field(word)
        except ValueError as error:
            raise DocError("invalid repository-relative command template") from error
        samples = result["samples_ms"]
        if not isinstance(samples, list) or len(samples) != rounds:
            raise DocError("results require one timing sample per measured round")
        for sample in samples:
            number(sample)
        samples = sorted(samples)
        med_ms = number(result["median_ms"], 0.0001)
        summary = {"min_ms": samples[0], "median_ms": median(samples),
                   "p95_ms": percentile(samples, 95.0)}
        for metric, expected in summary.items():
            if abs(number(result[metric]) - expected) > 0.0001:
                raise DocError(f"{metric} does not match measured samples")
        for metric in ("max_ms", "mean_ms"):
            if metric in result:
                number(result[metric])
        if "rss_samples_bytes" in result:
            rss = result["rss_samples_bytes"]
            if not isinstance(rss, list) or len(rss) > rounds:
                raise DocError("invalid RSS samples")
            for sample in rss:
                count(sample)
            if max(rss, default=None) != result["peak_rss_bytes"]:
                raise DocError("peak RSS does not match RSS samples")
        for field in ("throughput_mb_s", "ns_per_op"):
            if result[field] is not None:
                number(result[field])
        if result["peak_rss_bytes"] is not None:
            count(result["peak_rss_bytes"])
        # The helper independently rounds medians and ratios to four decimals.
        ratio = number(result["speedup_vs_baseline"])
        low = (baseline_ms - 0.00005) / (med_ms + 0.00005)
        high = (baseline_ms + 0.00005) / (med_ms - 0.00005)
        if not low - 0.00005 <= ratio <= high + 0.00005:
            raise DocError("speedup must equal baseline median divided by implementation median")
        hashes = result["raw_stdout_sha256"]
        if not isinstance(hashes, list) or hashes != [stdout] * (warmup + rounds):
            raise DocError("each warmup and measured round must have matching raw stdout")
        if (hashes != original_result.get("raw_stdout_sha256")
                or result["samples_ms"] != original_result.get("samples_ms")):
            raise DocError("timing samples or raw stdout do not match the original artifact")
        parity.append({"host": run["host"], "input_sha256": run["input_sha256"],
                       "raw_stdout_sha256": hashes[0]})
    validate_head_to_head(warmup=warmup, rounds=rounds, runs=parity)
    return results


def load_reports(root, pkg):
    reports = []
    for path in sorted(set(BENCH_SOURCES)):
        if not path.startswith(f"docs/data/bench/{pkg}/"):
            continue
        try:
            run = read_json(root / path)
            reports.append((path, run, validate_report(root, pkg, path, run)))
        except DocError as error:
            raise DocError(f"{path}: {error}") from error
    return reports


def source_link(row):
    start, end = row["line_start"], row["line_end"]
    return (f"[L{start}–{end}](https://github.com/AFK-surf/pion-packages/blob/"
            f"{row['source_commit']}/{row['path']}#L{start}-L{end})")


def render_package(pkg, reports, rows, archive):
    data = "../../" + HISTORY[pkg]
    lines = ["", "## Current comparable results", ""]
    if reports:
        lines += ["| Run | Workload | Implementation | Median (ms) | vs baseline |",
                  "| --- | --- | --- | ---: | ---: |"]
        for path, run, results in reports:
            for result in results:
                lines.append(f"| [{run['run_id']}](../../{path}) | {escape(run['scenario'])} | "
                             f"{escape(result['name'])} | {result['median_ms']:.4f} | "
                             f"{result['speedup_vs_baseline']:.4f}× |")
    else:
        lines.append("No package run has archived per-round raw stdout evidence for a comparable result.")

    # Each migration has one latest package report. Other runs remain in the index.
    medians = {}
    latest = next(row["run_id"] for row in archive if row["role"] == "latest")
    for row in rows:
        if row["run_id"] == latest and row["metric"] in {"wall_median", "cpu_median"}:
            scenario, impl = row["scenario"], row["impl"]
            medians.setdefault((scenario, impl), {})[row["metric"]] = row["value"]
    if medians:
        lines += ["", "## Latest reported timings", "",
                  "Legacy medians from the last package report. "
                  f"[CSV measurements]({data}) include the available timing distributions, "
                  "throughput, memory and median ratios.", "",
                  "| Workload | Implementation | Wall (ms) | CPU (ms) |",
                  "| --- | --- | ---: | ---: |"]
        for (scenario, impl), timing in sorted(medians.items()):
            wall, cpu = (format(timing[key], ".12g") if key in timing else "—"
                         for key in ("wall_median", "cpu_median"))
            lines.append(f"| {escape(scenario)} | {escape(impl)} | {wall} | {cpu} |")

    lines += ["", "## History index", "", f"[Observation index and source blobs]({data}). "
              "Legacy reports retain the original methods, comparisons, checks and diagnostics.", "",
              "| Report | Original lines | Contents | Quality |",
              "| --- | --- | --- | --- |"]
    for row in sorted(archive, key=lambda row: (row["source_commit"], row["line_start"])):
        anchors = "".join(f'<a id="{anchor}"></a>' for anchor in row["anchors"].split())
        lines.append(f"| {anchors}{escape(row['scenario'])} | {source_link(row)} | "
                     f"{escape(row['note'])} | {row['quality']} |")
    return "\n".join(lines) + "\n"


def validate(root):
    for pkg in PACKAGES:
        rows, _ = load_history(root, pkg)
        fixed = [row for row in rows if row["source_commit"] == SNAPSHOT]
        if sha256(json_text(fixed).encode("utf-8")).hexdigest() != SNAPSHOT_DIGESTS[pkg]:
            raise DocError(f"{HISTORY[pkg]}: historical snapshot digest mismatch")
        load_reports(root, pkg)


def render(root):
    return {path: render_package(pkg, load_reports(root, pkg), *load_history(root, pkg))
            for pkg, path in zip(PACKAGES, OUTPUTS)}
