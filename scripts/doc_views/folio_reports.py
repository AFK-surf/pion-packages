"""Index of Folio render reports, checked against the archived raw samples.

Each report has one record in docs/data/folio. Its checks are either `raw`,
recomputed here from the archives beside the reports, or `report`, quoted from
fixed lines of a report at a fixed commit because the samples behind them are
not in this repository. native-pages.csv holds the per-page comparisons from
which wins are counted. mirror-artifacts.csv lists samples kept elsewhere.
"""

from collections import Counter, defaultdict
import csv
import gzip
import hashlib
import io
import json
import math
import re
from statistics import median

from doc_lib.schema import (DocError, finite_number, object_fields, read_csv, read_json,
                            repo_path, schema_version, unit)

REPORTS = "packages/folio/bench/reports"
DATA = "docs/data/folio"
README = f"{REPORTS}/README.md"
RUNS = (
    "native-render-011", "native-render-012", "native-render-013", "native-render-014",
    "native-render-015", "native-render-016", "native-render-017", "native-render-018",
    "native-render-019", "native-render-020", "w0-cross-target-diffs", "w4-gate-37576d44",
    "w4-gate-38caa7f2", "w4-gate-5222e4f0", "w4-gate-5b57c979", "w4-gate-6057c1ee",
    "w4-gate-74ca0674", "w4-gate-7a164387", "w4-gate-a2532568", "w4-gate-ad4975b3",
    "w4-gate-cd90f684", "w4-gate-ef54fc95", "w4-gate-f6e58b89", "w4-gate-fbab9744",
    "w4-render-alloc",
)
PAGES = f"{DATA}/native-pages.csv"
MIRROR = f"{DATA}/mirror-artifacts.csv"
OUTPUTS = (README,)
SOURCES = (*(f"{DATA}/{run}.json" for run in RUNS), PAGES, MIRROR)

# Page geometry, pixel digests and pixel status of the shared 77-page matrix.
GEOMETRY = f"{REPORTS}/native-render-012.tsv"
SITE = "https://github.com/AFK-surf/pion-packages/blob"
SHA1, SHA256 = re.compile(r"[0-9a-f]{40}"), re.compile(r"[0-9a-f]{64}")
KINDS = {"gate", "native", "allocation", "method"}
PLATFORMS = {"linux-x86_64", "macos-arm64", "native", "wasm32"}
SCOPES = {"product", "exact", "diagnostic", "mixed", "regression"}
DISPOSITIONS = {"open", "accepted", "resolved", "not_repeated"}
WORDS = dict(zip("zero one two three four five six seven eight nine ten eleven twelve".split(), range(13)))
ROLES = {"ccitt4", "custom-memory", "custom-steady", "native-inputs", "native-paired",
         "native-parity", "native-regression", "paired-samples", "stage-diff",
         "toolchain-samples", "toolchain-w1", "w1-default", "w1-no-liftoff"}

# Limits belong to the metric, so a record cannot relax one. None means the
# record states its own total or previous value, or that there is no target.
METRICS = {
    "native_tests": ("tests", ">=", None),
    "wasm_tests": ("tests", ">=", None),
    "sanitizer_tests": ("tests", ">=", None),
    "workspace_tests": ("tests", None, None),
    "manifest_matches": ("cases", ">=", 201),
    "custom_unexpected": ("cases", "<=", 0),
    "custom_partial_documents": ("documents", "<=", 0),
    "worker_raw": ("B", "<=", 3101793),
    "worker_gzip": ("B", "<=", 1489246),
    "worker_brotli": ("B", "<=", 1243890),
    "wasm_pages_within_rust_256": ("cases", ">=", 313),
    "wasm_pages_within_rust_1024": ("cases", ">=", 313),
    "w1_default_geomean": ("ratio", "<=", 1),
    "w1_no_liftoff_geomean": ("ratio", "<=", 1),
    "custom_no_liftoff_geomean_256": ("ratio", "<=", 1),
    "custom_no_liftoff_geomean_1024": ("ratio", "<=", 1),
    "wasm_instantiate_ratio": ("ratio", "<=", 1),
    "steady_geomean": ("ratio", "<=", 1),
    "ccitt4_steady_ratio": ("ratio", "<=", 1),
    "exact_leads": ("pages", ">=", None),
    "exact_wins": ("pages", ">=", None),
    "strip_wins": ("modes", ">=", None),
    "diagnostic_leads": ("pages", None, None),
    "diagnostic_wins": ("pages", None, None),
    "exact_pages": ("pages", None, None),
    "diagnostic_pages": ("pages", None, None),
    "cross_target_differences": ("cases", None, None),
    "toolchain_total_ratio": ("ratio", None, None),
    "hayro_over_folio_steady": ("ratio", ">=", 1),
    "vello_over_strip_wall": ("ratio", ">=", 1),
    "candidate_over_baseline_steady_lb95": ("ratio", "<=", 1),
    "candidate_over_baseline_cpu_lb95": ("ratio", "<=", 1),
    "brotli_package_ratio": ("ratio", "<=", 1),
    "adverse_guard_pages": ("pages", "<=", 0),
    "steady_ms": ("ms", "<=", None),
    "previous_ratio": ("ratio", "<=", None),
    "managed_mb_per_render": ("MB", "<=", None),
    "wasm_pages": ("wasm-pages", "<=", None),
    "folio_over_rust_wasm_steady": ("ratio", "<=", 1),
    "folio_over_rust_native_steady": ("ratio", "<=", 1),
}
UNITS = {entry[0] for entry in METRICS.values()}

# Count and SHA-256 of the evidence that nothing in this repository can
# recompute, as built by frozen_evidence(). Change one only together with a
# reviewed change to that history, such as a new report.
FROZEN = {
    "report sources": (
        26, "3e37eb24b01964ee4eedb2d0f950ef96093846bff1724429267c26b315b1feb5"),
    "report-only checks": (
        299, "bc4fe849a93b43afa5436e9aecefdb124db73ce470227d3ff1f94bc4bfa91c2d"),
    "superseded report values": (
        3, "e7ba1e2688c8970fbd68665ef16eeab2292715eaa1a0152d62704baf15bf5387"),
    "mirror artifacts": (
        93, "bcda09ef3951aef0a3559bfe65dab625401d31163333ad2e4642b20203567c4d"),
}


def boolean(value):
    if value not in {"true", "false", "unknown"}:
        raise DocError(f"expected true, false or unknown, got {value!r}")
    return value


PAGE_COLUMNS = {
    "run_id": str, "platform": str, "case_id": str, "page": int, "px": int, "phase": str,
    "repeat": int, "geometry_equal": boolean, "rgba_equal": boolean, "cohort": str,
    "rounds": int, "ratio": float, "lb95": float, "ub95": float, "median_ratio": float,
    "outcome": str,
}
PAGE_KEY = ("run_id", "platform", "case_id", "page", "px")
MIRROR_COLUMNS = {"run_id": str, "name": str, "bytes": int, "sha256": str}


# Raw samples


def read_rows(root, path):
    data = (root / path).read_bytes()
    text = (gzip.decompress(data) if path.endswith(".gz") else data).decode("utf-8")
    lines = [line for line in text.splitlines() if not line.startswith("#")]
    return list(csv.DictReader(lines, delimiter="\t"))


def geomean(values):
    return math.exp(math.fsum(map(math.log, values)) / len(values))


def t_quantile_95(dof):
    """One-sided 95% Student t quantile, the expansion used by bench/aa_stats.py."""
    z = 1.6448536269514722
    return (z + (z ** 3 + z) / 4 / dof + (5 * z ** 5 + 16 * z ** 3 + 3 * z) / 96 / dof ** 2
            + (3 * z ** 7 + 19 * z ** 5 + 17 * z ** 3 - 15 * z) / 384 / dof ** 3)


def paired(folio, reference):
    """Geometric mean of paired ratios with one-sided 95% bounds, and the ratio of medians."""
    if len(folio) != len(reference) or len(folio) < 2 or min(*folio, *reference) <= 0:
        raise DocError("paired samples need at least two complete positive rounds")
    logs = [math.log(a / b) for a, b in zip(folio, reference)]
    mean = math.fsum(logs) / len(logs)
    spread = math.sqrt(math.fsum((x - mean) ** 2 for x in logs) / (len(logs) - 1))
    half = t_quantile_95(len(logs) - 1) * spread / math.sqrt(len(logs))
    return (math.exp(mean), math.exp(mean - half), math.exp(mean + half),
            median(folio) / median(reference))


def side_totals(rows, sides):
    """Per-cell lists of steady totals, one entry per round, in the order of `sides`."""
    cells = defaultdict(lambda: defaultdict(dict))
    for row in rows:
        cell = cells[row["id"], int(row["page"]), int(row["px"])]
        cell[row["side"]][int(row["round"])] = int(row["steady_render_sum_ns"])
    result = {}
    for key, cell in cells.items():
        if set(cell) != set(sides) or len({tuple(sorted(side)) for side in cell.values()}) != 1:
            raise DocError(f"{key}: incomplete paired rounds")
        result[key] = [[cell[side][index] for index in sorted(cell[side])] for side in sides]
    return result


def page_row(run, platform, key, repeat, geometry, rgba, samples):
    ratio, lower, upper, medians = paired(*samples)
    exact = geometry == rgba == "true"
    outcome = "excluded" if not exact else "win" if upper < 1 else "loss" if lower > 1 else "unresolved"
    values = (run, platform, *key, "steady", repeat, geometry, rgba,
              "exact" if exact else "diagnostic", len(samples[0]),
              *(round(value, 6) for value in (ratio, lower, upper, medians)), outcome)
    return dict(zip(PAGE_COLUMNS, values))


def geometry_table(root):
    return {(row["id"], int(row["page"]), int(row["px"])): row for row in read_rows(root, GEOMETRY)}


def gate_pages(root, run, platform, samples, parity, geometry):
    digests = {}
    for row in read_rows(root, parity):
        key = row["id"], int(row["page"]), int(row["px"])
        folio, rust = row["folio_native_rgba_sha256"], row["rust_o3_rgba_sha256"]
        if (folio == rust) != (row["same_output"] == "1"):
            raise DocError(f"{parity}: {key}: same_output disagrees with the digests")
        # The ledger has no page size. Matching both digests of the shared
        # matrix, which does, carries its geometry over.
        known = geometry.get(key, {})
        match = known.get("pion_rgba_sha256") == folio and known.get("hayro_rgba_sha256") == rust
        digests[key] = "true" if match else "unknown", str(folio == rust).lower()
    rows = [row for row in read_rows(root, samples) if row["target"] != "wasm"]
    cells = side_totals(rows, ("folio", "rust"))
    if cells.keys() != digests.keys():
        raise DocError(f"{samples}: pages differ from {parity}")
    repeat = 1 + len(rows[0]["steady_renders_ns"].split(","))
    return [page_row(run, platform, key, repeat, *digests[key], cells[key]) for key in cells]


def native_pages(root, run, samples, geometry):
    by_row = {row["row"]: (key, row) for key, row in geometry.items()}
    times = defaultdict(lambda: ([], []))
    for row in read_rows(root, samples):
        if row["round"] != "0" and row["H_ns"] != "-":
            times[row["row"]][0].append(int(row["B_ns"]))
            times[row["row"]][1].append(int(row["H_ns"]))
    if times.keys() != by_row.keys():
        raise DocError(f"{samples}: pages differ from {GEOMETRY}")
    result = []
    for number, pair in times.items():
        key, row = by_row[number]
        same = str(row["pion_rgba_sha256"] == row["hayro_rgba_sha256"]).lower()
        result.append(page_row(run, "linux-x86_64", key, 5, "true", same, pair))
    return result


def w1_cells(root, path):
    """Per-cell (folio, rust) lists of the median warmed render of each round."""
    renders = defaultdict(lambda: defaultdict(list))
    for row in read_rows(root, path):
        if row["kind"] == "render" and row["phase"] == "measure" and int(row["iter"]) >= 2:
            renders[row["id"], row["page"], row["px"], row["side"]][int(row["round"])].append(int(row["value"]))
    cells = {key[:3] for key in renders}
    return [[[median(renders[(*cell, side)][index]) for index in sorted(renders[(*cell, side)])]
             for side in "AB"] for cell in cells]


def derive(root, record, geometry):
    """Recompute every metric and page row that a run's archives support."""
    run, files, metrics, pages = record["run_id"], defaultdict(dict), {}, []
    for ref in record["artifact_refs"]:
        platform = ref.get("platform")
        if platform in files[ref["role"]]:
            raise DocError(f"{run}: duplicate {ref['role']} archive for {platform}")
        files[ref["role"]][platform] = ref["path"]

    def put(metric, platform, scope, value, limit=None, case=None):
        key = metric, platform, scope, case
        metrics[key] = round(value, 4) if isinstance(value, float) else value, limit

    def count(platform, rows):
        for cohort in ("exact", "diagnostic"):
            group = [row for row in rows if row["cohort"] == cohort]
            limit = len(group) if cohort == "exact" else None
            put(f"{cohort}_leads", platform, cohort, sum(row["median_ratio"] <= 1 for row in group), limit)
            put(f"{cohort}_wins", platform, cohort, sum(row["ub95"] < 1 for row in group), limit)

    for platform, path in files["paired-samples"].items():
        rows = gate_pages(root, run, platform, path, files["native-parity"].get(platform, ""), geometry)
        pages += rows
        count(platform, rows)
        for scope, group in (("exact", ["exact"]), ("diagnostic", ["diagnostic"]),
                             ("mixed", ["exact", "diagnostic"])):
            put("steady_geomean", platform, scope,
                geomean([row["ratio"] for row in rows if row["cohort"] in group]))
        wasm = [row for row in read_rows(root, path) if row["target"] == "wasm"]
        if wasm:
            cells = side_totals(wasm, ("folio", "rust")).values()
            put("w1_default_geomean", "wasm32", "exact", geomean([paired(*cell)[0] for cell in cells]))
    for platform, path in files["ccitt4"].items():
        cell, = side_totals(read_rows(root, path), ("folio", "rust")).values()
        put("ccitt4_steady_ratio", platform, "exact", paired(*cell)[0])
    for role, metric in (("w1-default", "w1_default_geomean"), ("w1-no-liftoff", "w1_no_liftoff_geomean")):
        for path in files[role].values():
            put(metric, "wasm32", "exact", geomean([paired(*cell)[0] for cell in w1_cells(root, path)]))
    for path in files["toolchain-w1"].values():
        put("toolchain_total_ratio", "wasm32", "product",
            geomean([paired(*cell)[0] for cell in w1_cells(root, path)]), case="W1 cell geomean")
    for path in files["toolchain-samples"].values():
        rows = read_rows(root, path)
        for target in sorted({row["target"] for row in rows}):
            group = [row for row in rows if row["target"] == target]
            # Archives list the new compiler first.
            cells = side_totals(group, list(dict.fromkeys(row["side"] for row in sorted(
                group, key=lambda row: row["side"] in {"folio_5222", "folio_ce0d"})))).values()
            totals = [[sum(values) for values in zip(*side)] for side in zip(*cells)]
            platform = {"wasm": "wasm32", "native_arm64": "macos-arm64"}.get(target, "linux-x86_64")
            put("toolchain_total_ratio", platform, "product", paired(*totals)[0])
    for path in files["custom-memory"].values():
        for px in ("256", "1024"):
            rows = [row for row in read_rows(root, path) if row["px"] == px]
            put(f"wasm_pages_within_rust_{px}", "wasm32", "product",
                sum(0 < int(row["folio_pages"]) <= int(row["rust_pages"]) for row in rows))
        put("custom_partial_documents", "wasm32", "product",
            len({row["name"] for row in read_rows(root, path) if row["expected"].startswith("partial")}))
    for path in files["custom-steady"].values():
        for px in ("256", "1024"):
            rows = [row for row in read_rows(root, path) if row["px"] == px and row["expected"] == "ok"]
            put(f"custom_no_liftoff_geomean_{px}", "wasm32", "exact", geomean(
                [int(row["folio_steady_med_ns"]) / int(row["rust_steady_med_ns"]) for row in rows]))
    for path in files["native-inputs"].values():
        same = Counter(row["pion_rgba_sha256"] == row["hayro_rgba_sha256"] for row in read_rows(root, path))
        put("exact_pages", "linux-x86_64", "product", same[True])
        put("diagnostic_pages", "linux-x86_64", "product", same[False])
    for path in files["native-paired"].values():
        rows = native_pages(root, run, path, geometry)
        pages += rows
        count("linux-x86_64", rows)
    for path in files["native-regression"].values():
        data = json.loads(gzip.decompress((root / path).read_bytes()))
        for row, rounds in data["folio"]["regression"].items():
            if any(item["old"]["stdout"] != item["p5"]["stdout"] for item in rounds):
                raise DocError(f"{path}: row {row}: output differs between builds")
            times = [[sum(item[side]["ns"][1:]) for item in rounds[1:]] for side in ("p5", "old")]
            put("candidate_over_baseline_steady_lb95", "linux-x86_64", "product",
                paired(*times)[1], case=f"#{row}")
    for path in files["stage-diff"].values():
        put("cross_target_differences", "native", "diagnostic", len(read_rows(root, path)))
    return metrics, pages


# Validation


def status(check):
    """Evaluate a check. Only regressions carry a reviewed disposition."""
    actual, limit, operator = check["actual"], check["limit"], check["operator"]
    if check["scope"] in {"diagnostic", "mixed"}:
        return "diagnostic"
    if operator is None:
        return "recorded"
    met = actual <= limit if operator == "<=" else actual >= limit
    if check["scope"] == "regression":
        if met:
            raise DocError("a regression must miss its limit")
        return check["status"]
    lower, upper = check.get("interval", (actual, actual))
    if check.get("quality") == "loaded-host" or lower < limit < upper:
        return "unresolved"
    return "pass" if met else "fail"


def matches(pattern, value):
    if not isinstance(value, str) or not pattern.fullmatch(value):
        raise DocError(f"invalid digest or revision {value!r}")


def validate_check(check, reports):
    object_fields(check, ("metric", "platform", "scope", "unit", "operator", "limit", "actual",
                          "status", "evidence"),
                  ("case", "interval", "quality", "reported", "source"))
    if check["metric"] not in METRICS:
        raise DocError("unknown metric")
    expected, operator, limit = METRICS[check["metric"]]
    if unit(check["unit"], UNITS) != expected:
        raise DocError(f"unit must be {expected}")
    if check["platform"] not in PLATFORMS or check["scope"] not in SCOPES:
        raise DocError("unknown platform or scope")
    if check["scope"] in {"diagnostic", "mixed"}:
        operator = limit = None
    if check["operator"] != operator:
        raise DocError(f"operator must be {operator!r}")
    if operator is None:
        limit = None
    elif limit is None:
        limit = finite_number(check["limit"])
    if check["limit"] != limit or type(check["limit"]) is bool:
        raise DocError(f"limit must be {limit}")
    finite_number(check["actual"])
    if "interval" in check:
        lower, upper = map(finite_number, check["interval"])
        if not lower <= check["actual"] <= upper:
            raise DocError("interval must contain the actual value")
    if check.get("quality", "loaded-host") != "loaded-host":
        raise DocError("unknown quality")
    if check["scope"] == "regression" and check["status"] not in DISPOSITIONS:
        raise DocError("regressions need a reviewed disposition")
    if check["status"] != status(check):
        raise DocError(f"status must be {status(check)}")
    quotes = check["evidence"] == "report" or "reported" in check
    if check["evidence"] not in {"raw", "report"} or quotes != ("source" in check) \
            or check["evidence"] == "report" and "reported" in check:
        raise DocError("evidence is raw, or report with a source")
    if quotes:
        source = object_fields(check.get("source"), ("path", "line_start", "line_end"))
        first, last = source["line_start"], source["line_end"]
        if source["path"] not in reports or type(first) is not int or type(last) is not int \
                or not 1 <= first <= last:
            raise DocError("source must name lines of one of the run's reports")


def quoted(check, lines):
    """Require the recorded numbers on the cited report lines."""
    source = check["source"]
    text = "\n".join(lines[source["line_start"] - 1:source["line_end"]]).replace(",", "")
    numbers = {float(number) for number in re.findall(r"\d+(?:\.\d+)?", text)}
    numbers |= {WORDS[word] for word in re.findall(r"[a-z]+", text.lower()) if word in WORDS}
    return all(value in numbers for value in
               (check.get("reported", check["actual"]), *check.get("interval", ())))


def check_key(check):
    return check["metric"], check["platform"], check["scope"], check.get("case")


def validate_record(root, record, run):
    object_fields(record, ("schema_version", "run_id", "sequence", "kind", "track", "release",
                           "source_rev", "compiler_rev", "reference_rev", "platform", "corpus_rev",
                           "mode", "policy_id", "reports", "artifact_refs", "checks"))
    schema_version(record["schema_version"], 1)
    if record["run_id"] != run or record["kind"] not in KINDS or type(record["sequence"]) is not int:
        raise DocError("run_id, kind or sequence does not match")
    for field in ("source_rev", "compiler_rev", "corpus_rev"):
        if record[field] is not None:
            matches(SHA1, record[field])
    if not record["platform"] or not set(record["platform"]) <= PLATFORMS:
        raise DocError("unknown platform")
    reports = {}
    for report in record["reports"]:
        object_fields(report, ("path", "commit", "blob"))
        matches(SHA1, report["commit"])
        matches(SHA1, report["blob"])
        file = root / repo_path(report["path"])
        data = file.read_bytes() if file.is_file() else b""
        same = hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest() == report["blob"]
        # A moved or edited report stays readable at the recorded commit.
        reports[report["path"]] = data.decode("utf-8").split("\n") if same else None
    for ref in record["artifact_refs"]:
        object_fields(ref, ("path", "sha256", "role"), ("platform",))
        matches(SHA256, ref["sha256"])
        if ref["role"] not in ROLES or ref.get("platform", "native") not in PLATFORMS:
            raise DocError(f"unknown role or platform for {ref['path']}")
        file = root / repo_path(ref["path"])
        if not file.is_file() or hashlib.sha256(file.read_bytes()).hexdigest() != ref["sha256"]:
            raise DocError(f"missing artifact or SHA-256 mismatch: {ref['path']}")
    seen = set()
    for check in record["checks"]:
        try:
            validate_check(check, reports)
            if check_key(check) in seen:
                raise DocError("duplicate check")
            seen.add(check_key(check))
            lines = reports.get(check["source"]["path"]) if "source" in check else None
            if lines and not quoted(check, lines):
                raise DocError("recorded value is not on the cited lines")
        except DocError as error:
            raise DocError(f"{check_key(check) if 'metric' in check else check}: {error}") from error


def load(root):
    records = {}
    for run in RUNS:
        records[run] = record = read_json(root / DATA / f"{run}.json")
        try:
            validate_record(root, record, run)
        except DocError as error:
            raise DocError(f"{run}: {error}") from error
    return records


def derived(root, records):
    geometry = geometry_table(root)
    metrics, pages = {}, []
    for run, record in records.items():
        metrics[run], rows = derive(root, record, geometry)
        pages += rows
    return metrics, sorted(pages, key=lambda row: tuple(row[field] for field in PAGE_KEY))


def frozen_evidence(root, records):
    """Rows of each frozen set, led by their stable key so that file order is irrelevant."""
    checks = [(run, *check_key(check), check) for run, record in records.items() for check in record["checks"]]
    return {
        "report sources": {(report["commit"], report["path"], report["blob"])
                           for record in records.values() for report in record["reports"]},
        "report-only checks": [row for row in checks if row[-1]["evidence"] == "report"],
        "superseded report values": [row for row in checks if "reported" in row[-1]],
        "mirror artifacts": [tuple(row.values()) for row in
                             read_csv(root / MIRROR, MIRROR_COLUMNS, primary_key=("run_id", "name"))],
    }


def frozen_digest(rows):
    lines = sorted(json.dumps(row, ensure_ascii=False, sort_keys=True, separators=(",", ":")) for row in rows)
    return len(lines), hashlib.sha256("\n".join(lines).encode()).hexdigest()


def validate(root):
    records = load(root)
    for name, rows in frozen_evidence(root, records).items():
        if (found := frozen_digest(rows)) != FROZEN[name]:
            raise DocError(f"{name} differ from the frozen history: expected {FROZEN[name]}, found {found}")
    refs = Counter(ref["path"] for record in records.values() for ref in record["artifact_refs"])
    files = {path.relative_to(root).as_posix() for path in (root / REPORTS).iterdir()
             if path.suffix != ".md"}
    if refs != Counter(files):
        raise DocError(f"artifacts must be referenced exactly once: {sorted(refs.keys() ^ files)}")
    metrics, pages = derived(root, records)
    for run, record in records.items():
        stated = {check_key(check): (check["actual"], check["limit"])
                  for check in record["checks"] if check["evidence"] == "raw"}
        for key in stated.keys() | metrics[run].keys():
            if key not in stated or key not in metrics[run]:
                raise DocError(f"{run}: {key}: raw checks must match the archives' metrics")
            actual, limit = metrics[run][key]
            if stated[key][0] != actual or limit is not None and stated[key][1] != limit:
                raise DocError(f"{run}: {key}: archives give {actual} of {limit}, record says {stated[key]}")
    recorded = read_csv(root / PAGES, PAGE_COLUMNS, primary_key=PAGE_KEY)
    if recorded != pages:
        changed = next((a or b for a, b in zip([*recorded, *[None] * len(pages)], [*pages, None])
                        if a != b), None)
        raise DocError(f"{PAGES}: differs from the archives at {changed}")
    for row in read_csv(root / MIRROR, MIRROR_COLUMNS, primary_key=("run_id", "name")):
        matches(SHA256, row["sha256"])
        if row["run_id"] not in RUNS or row["bytes"] <= 0:
            raise DocError(f"{MIRROR}: invalid row {row['name']}")


def pages_csv(rows):
    out = io.StringIO()
    writer = csv.DictWriter(out, PAGE_COLUMNS, lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    return out.getvalue()


# Rendering


def table(header, rows):
    aligns = ["---" if index == 0 else "---:" for index in range(len(header))]
    return ["", *("| " + " | ".join(row) + " |" for row in (header, aligns, *rows)), ""]


def number(value):
    return f"{value:,}" if isinstance(value, int) else f"{value:,.4f}".rstrip("0").rstrip(".")


def ratio(value):
    """Up to four decimals, at least two, as precise as the source gave it."""
    whole, decimals = f"{value:.4f}".split(".")
    return f"{whole}.{decimals.rstrip('0').ljust(2, '0')}×"


def cell(check):
    """Value with its total or interval. A dagger marks report-only evidence."""
    if check is None:
        return "—"
    text = number(check["actual"])
    if check["unit"] in {"tests", "cases", "pages", "modes"} and check["limit"]:
        text += f"/{number(check['limit'])}"
    elif check["unit"] == "ratio":
        text = ratio(check["actual"])
    elif check["unit"] == "wasm-pages" and check["limit"]:
        text += f" vs {number(check['limit'])}"
    if check["status"] == "pass":
        text = f"**{text}**"
    return text + ("?" if check["status"] == "unresolved" else "") + ("†" if check["evidence"] == "report" else "")


def label(record):
    return record["release"] or record["run_id"].removeprefix("w4-gate-")


def report_link(record, text=None):
    return f"[{text or label(record)}][{record['run_id']}]"


def natural(check):
    """Order case names such as #4 and #18 by number."""
    return [int(part) if part.isdigit() else part for part in re.split(r"(\d+)", check.get("case", ""))]


def short(revision):
    return f"`{revision[:8]}`" if revision else "—"


def render(root):
    records = sorted(load(root).values(), key=lambda record: -record["sequence"])
    kinds = defaultdict(list)
    lookup = {}
    for record in records:
        kinds[record["kind"]].append(record)
        for check in record["checks"]:
            lookup[(record["run_id"], *check_key(check))] = check

    def get(record, metric, platform, scope="product", case=None):
        return cell(lookup.get((record["run_id"], metric, platform, scope, case)))

    pages = read_csv(root / PAGES, PAGE_COLUMNS, primary_key=PAGE_KEY)
    mirror = read_csv(root / MIRROR, MIRROR_COLUMNS, primary_key=("run_id", "name"))
    artifacts = sum(len(record["artifact_refs"]) for record in records)
    checks = Counter(check["evidence"] for record in records for check in record["checks"])
    current = kinds["native"][0]
    lines = [
        "## Reading the tables", "",
        "- W4 ratios are Folio time ÷ Rust time, so lower is better. Native release ratios are "
        "Hayro or Vello time ÷ Folio time, so higher is better.",
        "- **Exact** pages have equal geometry and equal RGBA SHA-256. Only they count. A lead is a "
        "median at or ahead of the reference. A win also clears the one-sided 95% bound.",
        "- Pages whose pixels differ are **diagnostic** and never count, however fast they are.",
        "- Bold values meet their target. `?` marks an interval that crosses parity or a loaded host. "
        "`—` means the report has no such value.",
        f"- {checks['raw']} values are recomputed from the {artifacts} archives in this directory. The "
        f"{checks['report']} marked † are quoted from the linked report at a fixed commit, because "
        "their samples are not in this repository.",
        *(f"- The {report_link(record)} report states " + ", ".join(
            f"{ratio(check['reported'])} for `{check['metric']}` ({check['platform']}, {check['scope']}) "
            f"where its archive gives {ratio(check['actual'])}" for check in differing)
          + ". The tables use the archive."
          for record in records
          if (differing := [check for check in record["checks"] if "reported" in check])),
        "", "## Current native release", "",
        f"[{current['release']}](native-render-020.md) is the latest release measurement. "
        f"Source {short(current['source_rev'])}, Pion {short(current['compiler_rev'])}. "
        "Pages use the numbering of the [shared matrix](native-render-012.tsv).",
    ]
    rows = []
    for check in sorted(current["checks"], key=natural):
        if check["metric"] in {"hayro_over_folio_steady", "vello_over_strip_wall"}:
            interval = check.get("interval")
            rows.append([check["case"], "Hayro ÷ Folio, steady" if check["metric"].startswith("hayro")
                         else "Vello ÷ strip, wall", cell(check),
                         f"{interval[0]:.4f} to {interval[1]:.4f}" if interval else "—", check["status"]])
    lines += table(["Case", "Measure", "Ratio", "95% interval", "Status"], rows)

    lines += ["## W4 gates: correctness, size and memory", "",
              "Newest first. Sizes are the optimized worker. Memory counts custom PDFs whose Wasm peak "
              "is at or below Rust. Gates that only timed native code are left out."]
    rows = []
    for record in kinds["gate"]:
        size = lookup.get((record["run_id"], "worker_raw", "wasm32", "product", None))
        if not size:  # a gate that measured native time only
            continue
        rows.append([
            report_link(record), short(record["compiler_rev"]),
            get(record, "native_tests", "native"), get(record, "wasm_tests", "wasm32"),
            get(record, "manifest_matches", "native"), get(record, "custom_partial_documents", "wasm32"),
            f"{size['actual'] / 1000:,.1f} KB ({100 * size['actual'] / size['limit'] - 100:+.1f}%)†",
            get(record, "wasm_pages_within_rust_256", "wasm32"),
            get(record, "wasm_pages_within_rust_1024", "wasm32")])
    lines += table(["Gate", "Pion", "Native tests", "Wasm tests", "Manifest", "Partial PDFs", "Worker vs Rust",
                    "Memory @256", "Memory @1024"], rows)

    lines += ["## W4 gates: steady time on exact output", "",
              "W1 is the Wasm worker, with V8's default tiers and with `--no-liftoff`. Native columns "
              "cover the 34 exact pages. CCITT is one further exact page."]
    rows = []
    for record in kinds["gate"]:
        row = [report_link(record),
               get(record, "w1_default_geomean", "wasm32", "exact"),
               get(record, "w1_no_liftoff_geomean", "wasm32", "exact")]
        for platform in ("linux-x86_64", "macos-arm64"):
            row += [get(record, metric, platform, "exact") for metric in
                    ("steady_geomean", "exact_leads", "exact_wins", "ccitt4_steady_ratio")]
        rows.append(row)
    lines += table(["Gate", "W1 default", "W1 no-liftoff", "Linux", "Leads", "Wins", "CCITT", "macOS",
                    "Leads", "Wins", "CCITT"], rows)

    lines += ["## W4 gates: diagnostics", "",
              "The 12 pages here differ in pixels because the Rust build uses fused multiply-add. "
              "The combined 46-page mean includes them and is not a result either."]
    rows = [[report_link(record),
             *(get(record, "steady_geomean", platform, scope)
               for platform in ("linux-x86_64", "macos-arm64") for scope in ("diagnostic", "mixed"))]
            for record in kinds["gate"]]
    lines += table(["Gate", "Linux, 12 differing", "Linux, all 46", "macOS, 12 differing", "macOS, all 46"], rows)

    lines += ["## Native releases", "",
              "Folio against Hayro on Linux x86-64. Page sets differ between releases, so compare "
              "counts with their totals."]
    rows = [[report_link(record), short(record["compiler_rev"]),
             *(get(record, metric, "linux-x86_64", scope) for metric, scope in
               (("exact_leads", "exact"), ("exact_wins", "exact"), ("diagnostic_leads", "diagnostic"),
                ("strip_wins", "exact"))),
             get(record, "native_tests", "native")] for record in kinds["native"]]
    lines += table(["Release", "Pion", "Exact leads", "Exact wins", "Differing, faster", "Strip wins vs Vello",
                    "Tests"], rows)

    lines += ["## Render allocation", ""]
    allocation = kinds["allocation"][0]
    lines += [f"The {report_link(allocation, 'per-pixel allocation change')} on {short(allocation['source_rev'])}. "
              "Managed memory is per render. Wasm pages are against Rust."]
    rows = []
    for case in dict.fromkeys(check["case"] for check in allocation["checks"] if check.get("case")):
        managed = lookup.get((allocation["run_id"], "managed_mb_per_render", "native", "product", case))
        rows.append([f"`{case}`", f"{number(managed['limit'])} → {number(managed['actual'])} MB†" if managed else "—",
                     get(allocation, "wasm_pages", "wasm32", "product", case),
                     get(allocation, "folio_over_rust_wasm_steady", "wasm32", "exact", case),
                     get(allocation, "folio_over_rust_native_steady", "linux-x86_64", "exact", case)])
    lines += table(["Page", "Managed memory", "Wasm pages", "Wasm ÷ Rust", "Native ÷ Rust"], rows)

    lines += ["## Regressions", "",
              "Slowdowns and growth against an earlier Folio build, with the disposition at the time of "
              "that report. A later release may have changed it. A `not_repeated` signal did not recur, "
              "which does not prove equivalence."]
    rows = []
    for record in records:
        for check in record["checks"]:
            if check["scope"] == "regression":
                rows.append([report_link(record), check.get("case", "—"),
                             f"`{check['metric']}`", check["platform"], cell({**check, "limit": None}),
                             number(check["limit"]), check["status"]])
    lines += table(["Report", "Case", "Metric", "Platform", "Actual", "Limit", "Disposition"], rows)

    outcomes = Counter(row["outcome"] for row in pages)
    lines += [
        "## Data and verification", "",
        f"- [`native-pages.csv`](../../../../{PAGES}) has {len(pages)} page comparisons: {outcomes['win']} wins, "
        f"{outcomes['loss']} losses, {outcomes['unresolved']} unresolved and {outcomes['excluded']} "
        "excluded for differing pixels.",
        f"- [`mirror-artifacts.csv`](../../../../{MIRROR}) lists the {len(mirror)} archives of later gates, "
        "kept in the private corpus mirror, by size and SHA-256.",
        f"- [`docs/data/folio`](../../../../{DATA}) has one record per report with its revisions, archive "
        "digests, checks and source lines.",
        "- `python3 -B scripts/docs.py --check` hashes every archive, recomputes the raw values and "
        "fails if a record, a page or a digest disagrees.", "",
        *(f"[{record['run_id']}]: {SITE}/{record['reports'][0]['commit']}/{record['reports'][0]['path']}"
          for record in records if record["kind"] != "method"),
    ]
    return {README: "\n".join(lines) + "\n"}
