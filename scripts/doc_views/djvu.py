"""Benchmark table of packages/djvu, rendered from docs/data/djvu_bench.json."""

from hashlib import sha256
import re
import statistics

from doc_lib.schema import (DocError, finite_number, key_order, object_fields, read_json, repo_path,
                            schema_version, validate_head_to_head)
from doc_views.tiff import TIMES

SOURCES = ("docs/data/djvu_bench.json",)
OUTPUTS = ("packages/djvu/README.md",)
SIDES = ("ref", "pion")


def load(root):
    data = object_fields(read_json(root / SOURCES[0]),
                         ("schema_version", "host", "pinned_cpus", "warmup", "rounds", "source_rev",
                          "pionc", "reference", "encoders", "input", "cases"))
    schema_version(data["schema_version"], 1)
    if type(data["pinned_cpus"]) is not int or data["pinned_cpus"] < 1:
        raise DocError(f"{SOURCES[0]}: pinned_cpus must be a positive integer")
    for field in ("source_rev", "pionc"):
        if not isinstance(data[field], str) or not re.fullmatch(r"[0-9a-f]{40}", data[field]):
            raise DocError(f"{SOURCES[0]}: {field} must be a full commit id")
    source = object_fields(data["input"], ("path", "bytes", "sha256"))
    blob = (root / repo_path(source["path"])).read_bytes()
    if (len(blob), sha256(blob).hexdigest()) != (source["bytes"], source["sha256"]):
        raise DocError(f"{SOURCES[0]}: {source['path']} is not the measured input")
    for row in key_order(data["cases"], "name"):
        object_fields(row, ("name", "page", "content", "stdout_bytes", "input_sha256",
                            "raw_stdout_sha256", *SIDES, "unpinned_median_ms"))
        if row["input_sha256"] != source["sha256"]:
            raise DocError(f"{SOURCES[0]}: {row['name']} was not measured on the recorded input")
        if type(row["stdout_bytes"]) is not int or row["stdout_bytes"] <= 0:
            raise DocError(f"{SOURCES[0]}: {row['name']} needs a positive stdout size")
        if min(map(finite_number, object_fields(row["unpinned_median_ms"], SIDES).values())) <= 0:
            raise DocError(f"{SOURCES[0]}: {row['name']} needs positive unpinned medians")
        for side in SIDES:
            run = object_fields(row[side], (*TIMES, "samples_ms"))
            samples = run["samples_ms"]
            if (not isinstance(samples, list) or len(samples) != data["rounds"]
                    or min(map(finite_number, [*samples, *(run[field] for field in TIMES)])) <= 0):
                raise DocError(f"{SOURCES[0]}: {row['name']} {side} needs one positive sample a round")
            if (round(statistics.median(samples), 3), round(min(samples), 3)) != (
                    run["median_ms"], run["min_ms"]) or not run["median_ms"] <= run["p95_ms"] <= max(samples):
                raise DocError(f"{SOURCES[0]}: {row['name']} {side} summary does not follow its samples")
        run = {"host": data["host"], "input_sha256": row["input_sha256"],
               "raw_stdout_sha256": row["raw_stdout_sha256"]}
        validate_head_to_head(warmup=data["warmup"], rounds=data["rounds"], runs=[run, run])
    return data


def validate(root):
    load(root)


def render(root):
    data = load(root)
    source, cases = data["input"], data["cases"]
    cpus = "one logical CPU" if data["pinned_cpus"] == 1 else f"the same {data['pinned_cpus']} logical CPUs"
    lines = [
        f"{data['host']}, both sides pinned to {cpus}. The reference is {data['reference']}, an installed "
        f"command-line program run as a black box; Pion is djvu 0.1.0 at `{data['source_rev'][:8]}`, "
        f"`pionc build --release` at `{data['pionc'][:8]}`.",
        f"Each run is one process that decodes the page once (`all`: every page in order) from "
        f"`{source['path'].rsplit('/', 1)[1]}` ({source['bytes']:,} bytes) and writes PPM RGB24 to "
        f"stdout; {data['warmup']} warmup and {data['rounds']} interleaved rounds. "
        "Both write the same bytes in every case; MB/s counts those bytes.",
        "",
        "| Case | Page | | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS (MiB) | Speed vs reference |",
        "| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for row in cases:
        for side, name in (("ref", "Reference"), ("pion", "Pion")):
            run = row[side]
            rate = row["stdout_bytes"] / run["median_ms"] / 1000
            speed = row["ref"]["median_ms"] / run["median_ms"]
            lines.append(f"| `{row['name']}` | {row['page']} | {name} | {run['median_ms']:.3f} | "
                         f"{run['min_ms']:.3f} | {run['p95_ms']:.3f} | {rate:.0f} | "
                         f"{run['peak_rss_mib']:.2f} | {speed:.2f}x |")
    behind = sum(row["pion"]["median_ms"] > row["ref"]["median_ms"] for row in cases)
    loose = [row["unpinned_median_ms"]["ref"] / row["unpinned_median_ms"]["pion"] for row in cases]
    lines += [
        "",
        f"Pion is behind in {behind} of {len(cases)} cases. Not pinned, the same run gave "
        f"{min(loose):.2f}x to {max(loose):.2f}x.",
        "",
        "Pages: " + "; ".join(f"{row['page']}, {row['content']}" for row in cases if row["page"] != "all") + ".",
    ]
    return {OUTPUTS[0]: "\n".join(lines) + "\n"}
