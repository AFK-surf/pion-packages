"""Benchmark table of packages/tiff, rendered from docs/data/tiff_bench.json."""

from doc_lib.schema import (finite_number, key_order, object_fields, read_json, schema_version,
                            validate_head_to_head)

SOURCES = ("docs/data/tiff_bench.json",)
OUTPUTS = ("packages/tiff/README.md",)
TIMES = ("median_ms", "min_ms", "p95_ms", "peak_rss_mib")


def load(root):
    data = object_fields(read_json(root / SOURCES[0]),
                         ("schema_version", "host", "warmup", "rounds", "decodes_per_run",
                          "decoded_bytes_per_run", "go", "pionc", "inputs"))
    schema_version(data["schema_version"], 1)
    for row in key_order(data["inputs"], "name"):
        object_fields(row, ("name", "input_sha256", "raw_stdout_sha256", "go", "pion"))
        for side in ("go", "pion"):
            object_fields(row[side], TIMES)
            for field in TIMES:
                finite_number(row[side][field])
        run = {"host": data["host"], "input_sha256": row["input_sha256"],
               "raw_stdout_sha256": row["raw_stdout_sha256"]}
        validate_head_to_head(warmup=data["warmup"], rounds=data["rounds"], runs=[run, run])
    return data


def validate(root):
    load(root)


def render(root):
    data = load(root)
    lines = [
        f"{data['host']}. Go is {data['go']}; Pion is `pionc build --release` at `{data['pionc'][:8]}`.",
        f"{data['decodes_per_run']} decodes a run, {data['warmup']} warmup and {data['rounds']} "
        "interleaved rounds. Both write the same bytes for every file.",
        "",
        "| File | | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS (MiB) | Speed vs Go |",
        "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for row in data["inputs"]:
        for side, name in (("go", "Go"), ("pion", "Pion")):
            run = row[side]
            rate = data["decoded_bytes_per_run"] / run["median_ms"] / 1000
            speed = row["go"]["median_ms"] / run["median_ms"]
            lines.append(f"| `{row['name']}` | {name} | {run['median_ms']:.3f} | {run['min_ms']:.3f} | "
                         f"{run['p95_ms']:.3f} | {rate:.0f} | {run['peak_rss_mib']:.2f} | {speed:.2f}x |")
    return {OUTPUTS[0]: "\n".join(lines) + "\n"}
