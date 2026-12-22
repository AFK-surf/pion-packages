"""SHA-1 benchmark of packages/crypto; root_benchmarks renders it into BENCHMARKS.md."""

from doc_lib.schema import (DocError, finite_number, key_order, object_fields, read_json,
                            schema_version, validate_head_to_head)
from doc_views.tiff import TIMES

SOURCES = ("docs/data/crypto_sha1_bench.json",)
# packages/crypto/README.md is over the size limit for generated documents.
OUTPUTS = ()
RUNS = [("native", "0.8.7"), ("native", "0.8.8"), ("native", "go"),
        ("wasm32", "0.8.7"), ("wasm32", "0.8.8")]
RECORDED = ("native_old_ms", "native_new_ms", "wasm32_old_ms", "wasm32_new_ms")


def positive(row, fields):
    if min(finite_number(row[field]) for field in fields) <= 0:
        raise DocError(f"{SOURCES[0]}: measurements must be positive")


def load(root):
    data = object_fields(read_json(root / SOURCES[0]),
                         ("schema_version", "host", "cpu_pinning", "warmup", "rounds", "pionc",
                          "go", "node", "source_revs", "input_bytes", "input_sha256",
                          "raw_stdout_sha256", "runs", "pr_record"))
    schema_version(data["schema_version"], 1)
    object_fields(data["source_revs"], ("0.8.7", "0.8.8"))
    runs = key_order(data["runs"], "target", "impl")
    if [(run["target"], run["impl"]) for run in runs] != RUNS:
        raise DocError(f"{SOURCES[0]}: expected the runs {RUNS}")
    for run in runs:
        object_fields(run, ("target", "impl", *TIMES))
        positive(run, TIMES)
    evidence = {"host": data["host"], "input_sha256": data["input_sha256"],
                "raw_stdout_sha256": data["raw_stdout_sha256"]}
    validate_head_to_head(warmup=data["warmup"], rounds=data["rounds"], runs=[evidence] * len(runs))
    record = object_fields(data["pr_record"], ("url", "host", "rounds", "go", "workloads"))
    go = object_fields(record["go"], ("version", "input_bytes", "go_ms", "new_ms"))
    positive(go, ("input_bytes", "go_ms", "new_ms"))
    for row in key_order(record["workloads"], "name"):
        object_fields(row, ("name", *RECORDED))
        positive(row, RECORDED)
    return data


def validate(root):
    load(root)


def render(root):
    return {}
