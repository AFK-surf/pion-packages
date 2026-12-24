"""Benchmark table of packages/djvu, rendered from docs/data/djvu_bench.json."""

from hashlib import sha256
import re
import statistics

from doc_lib.schema import (DocError, finite_number, key_order, object_fields, read_json, repo_path,
                            schema_version, validate_head_to_head)
from doc_views.tiff import TIMES

SOURCES = ("docs/data/djvu_bench.json",)
OUTPUTS = ("packages/djvu/README.md",)
SIDES = ("ref", "pion_before", "pion")


def load(root):
    data = object_fields(read_json(root / SOURCES[0]),
                         ("schema_version", "host", "pinned_cpus", "warmup", "rounds", "baseline_rev",
                          "source_tree", "driver_tree", "pionc", "reference", "encoders", "inputs", "cases",
                          "measurement_note", "shared_dictionary_note"))
    schema_version(data["schema_version"], 3)
    if type(data["pinned_cpus"]) is not int or data["pinned_cpus"] < 1:
        raise DocError(f"{SOURCES[0]}: pinned_cpus must be a positive integer")
    for field in ("baseline_rev", "source_tree", "driver_tree", "pionc"):
        if not isinstance(data[field], str) or not re.fullmatch(r"[0-9a-f]{40}", data[field]):
            raise DocError(f"{SOURCES[0]}: {field} must be a full Git object id")
    hashes = set()
    for source in key_order(data["inputs"], "path"):
        object_fields(source, ("path", "bytes", "sha256"))
        blob = (root / repo_path(source["path"])).read_bytes()
        if (len(blob), sha256(blob).hexdigest()) != (source["bytes"], source["sha256"]):
            raise DocError(f"{SOURCES[0]}: {source['path']} is not the measured input")
        hashes.add(source["sha256"])
    for row in key_order(data["cases"], "name"):
        object_fields(row, ("name", "page", "content", "stdout_bytes", "input_sha256",
                            "raw_stdout_sha256", *SIDES, "unpinned_median_ms"))
        if row["input_sha256"] not in hashes:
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
        validate_head_to_head(warmup=data["warmup"], rounds=data["rounds"], runs=[run] * len(SIDES))
    return data


def validate(root):
    load(root)


def render(root):
    data = load(root)
    cases = data["cases"]
    inputs = ", ".join(f"`{source['path'].rsplit('/', 1)[1]}` ({source['bytes']:,} bytes)"
                       for source in data["inputs"])
    cpus = "one logical CPU" if data["pinned_cpus"] == 1 else f"the same {data['pinned_cpus']} logical CPUs"
    lines = [
        f"{data['host']}, all runs pinned to {cpus}. The reference is {data['reference']}, an installed "
        f"command-line program run as a black box. Pion before is commit `{data['baseline_rev'][:8]}`. "
        f"Pion after uses decoder tree `{data['source_tree'][:8]}` and driver tree `{data['driver_tree'][:8]}`. "
        f"Both Pion builds use `pionc build --release` at `{data['pionc'][:8]}`.",
        f"Each run is one process that decodes the page once (`all`: every page in order) from "
        f"{inputs} and writes PPM RGB24 to "
        f"stdout; {data['warmup']} warmup and {data['rounds']} interleaved rounds. "
        "All three write the same bytes in every case. MB/s counts those bytes.",
        "",
        data["measurement_note"],
        data["shared_dictionary_note"],
        "",
        "| Case | Page | | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS (MiB) | Speed vs reference |",
        "| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for row in cases:
        for side, name in zip(SIDES, ("Reference", "Pion before", "Pion")):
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
        "| Case | Change in Pion median time | Change in Pion MB/s | Change in Pion peak RSS |",
        "| --- | ---: | ---: | ---: |",
    ]
    for row in cases:
        before, after = row["pion_before"], row["pion"]
        time_ratio = after["median_ms"] / before["median_ms"]
        rss_ratio = after["peak_rss_mib"] / before["peak_rss_mib"]
        lines.append(f"| `{row['name']}` | {after['median_ms'] - before['median_ms']:+.3f} ms "
                     f"({time_ratio - 1:+.1%}) | {1 / time_ratio - 1:+.1%} | "
                     f"{after['peak_rss_mib'] - before['peak_rss_mib']:+.2f} MiB ({rss_ratio - 1:+.1%}) |")
    lines += [
        "",
        f"Pion is behind in {behind} of {len(cases)} cases. Not pinned, the same run gave "
        f"{min(loose):.2f}x to {max(loose):.2f}x.",
        "",
        "Pages: " + "; ".join(f"{row['page']}, {row['content']}" for row in cases if row["page"] != "all") + ".",
    ]
    return {OUTPUTS[0]: "\n".join(lines) + "\n"}
