"""Row writer benchmark of packages/png, rendered from docs/data/png_rows_bench.json."""

from doc_lib.schema import (DocError, finite_number, object_fields, read_json, schema_version,
                            validate_head_to_head)
from doc_views.tiff import TIMES

SOURCES = ("docs/data/png_rows_bench.json",)
OUTPUTS = ("packages/png/README.md",)
SIDES = ("encode_rgba", "row_writer")


def load(root):
    data = object_fields(read_json(root / SOURCES[0]),
                         ("schema_version", "host", "cpu_pinning", "warmup", "rounds", "pionc",
                          "source_rev", "width", "height", "batch_rows", "rgba_bytes",
                          "rgba_sha256", "raw_stdout_sha256", *SIDES, "pr_record"))
    schema_version(data["schema_version"], 1)
    if data["rgba_bytes"] != data["width"] * data["height"] * 4:
        raise DocError(f"{SOURCES[0]}: rgba_bytes does not match the picture size")
    record = object_fields(data["pr_record"], ("url", "host", "encode_rgba_ms", "row_writer_ms"))
    values = [record["encode_rgba_ms"], record["row_writer_ms"]]
    for side in SIDES:
        run = object_fields(data[side], (*TIMES, "encoded_bytes"))
        values += run.values()
    if min(map(finite_number, values)) <= 0:
        raise DocError(f"{SOURCES[0]}: measurements must be positive")
    run = {"host": data["host"], "input_sha256": data["rgba_sha256"],
           "raw_stdout_sha256": data["raw_stdout_sha256"]}
    validate_head_to_head(warmup=data["warmup"], rounds=data["rounds"], runs=[run, run])
    return data


def validate(root):
    load(root)


def render(root):
    data = load(root)
    whole, rows = (data[side] for side in SIDES)
    record = data["pr_record"]
    growth = 100 * (rows["encoded_bytes"] / whole["encoded_bytes"] - 1)
    lines = [
        f"A {data['width']}×{data['height']} picture made and encoded, whole or "
        f"{data['batch_rows']} rows at a time (`bench/run_bench.sh`, BENCH 7). {data['host']}, "
        f"{data['cpu_pinning']}; png 0.1.4 at `{data['source_rev'][:8]}`, `pionc build --release` "
        f"at `{data['pionc'][:8]}`; {data['warmup']} warmup and {data['rounds']} interleaved rounds.",
        "",
        "| | Median (ms) | Min (ms) | P95 (ms) | Peak RSS (MiB) | File (bytes) | Speed |",
        "| --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for name, run in (("`encode_rgba`", whole), ("`PngRowWriter`", rows)):
        lines.append(f"| {name} | {run['median_ms']:.3f} | {run['min_ms']:.3f} | {run['p95_ms']:.3f} | "
                     f"{run['peak_rss_mib']:.2f} | {run['encoded_bytes']:,} | "
                     f"{whole['median_ms'] / run['median_ms']:.2f}× |")
    lines += [
        "",
        f"The row writer is slower and its file is {growth:.1f}% larger. The two files differ, so "
        "before timing the script decodes each and stops unless it gives the source pixels. "
        "The timed runs print only the picture size.",
        f"[PR #515]({record['url']}) recorded {record['encode_rgba_ms']} and "
        f"{record['row_writer_ms']} ms ({record['encode_rgba_ms'] / record['row_writer_ms']:.2f}×) "
        "with the same file sizes, on a machine it does not name.",
    ]
    return {OUTPUTS[0]: "\n".join(lines) + "\n"}
