"""Validate the historical folio_text measurements and render their gate decisions."""

import posixpath
import re

from doc_lib.schema import DocError, finite_number, object_fields, read_json, repo_path, schema_version, unit

OUTPUTS = ("packages/folio_text/bench/GATE.md",)
DATA = "docs/data/text"
TRACKS = ("W2", "BN", "BP", "BR")
SOURCES = (f"{DATA}/index.json", *(f"{DATA}/{track.lower()}.json" for track in TRACKS))
STRICT = "pdftext_no_regression"
BROTLI = "integrated_brotli_plus_100"
DATA_BUDGET = 28_000


def line_range(value, last_line):
    if (not isinstance(value, list) or len(value) != 2
            or any(type(item) is not int for item in value)
            or not 1 <= value[0] <= value[1] <= last_line):
        raise DocError(f"invalid historical source range: {value!r}")
    return value


def validate_track(report, track, last_line):
    object_fields(report, (
        "schema_version", "track", "source_lines", "source_rev", "compiler_rev", "reference_rev",
        "corpus_rev", "platform", "mode", "policy_ids", "notes", "tables",
    ), ("base_rev", "historical_base_rev", "integrated_compiler_rev"))
    schema_version(report["schema_version"], 1)
    policies = [STRICT, BROTLI] if track in ("BP", "BR") else [STRICT]
    if report["track"] != track or report["policy_ids"] != policies:
        raise DocError(f"{track}: unexpected track or policy IDs")
    line_range(report["source_lines"], last_line)
    for field, rev in report.items():
        if field.endswith("_rev") and field != "corpus_rev":
            if field == "source_rev" and rev is None:
                continue
            if not isinstance(rev, str) or not re.fullmatch(r"[0-9a-f]{7,40}|main", rev):
                raise DocError(f"{track}: invalid {field}: {rev!r}")
    if (not isinstance(report["platform"], dict) or not report["platform"]
            or not isinstance(report["notes"], list) or not report["notes"]):
        raise DocError(f"{track}: missing platform or method notes")
    for label in (report["mode"], report["corpus_rev"], *report["notes"], *report["platform"].values()):
        if not isinstance(label, str) or not label.strip():
            raise DocError(f"{track}: empty method or provenance field")
    tables = report["tables"]
    if not isinstance(tables, dict) or not tables:
        raise DocError(f"{track}: expected measurement tables")
    for name, table in tables.items():
        object_fields(table, ("columns", "rows"))
        columns, rows = table["columns"], table["rows"]
        if not isinstance(columns, list) or not columns or not isinstance(rows, dict) or not rows:
            raise DocError(f"{track}/{name}: missing columns or rows")
        seen = set()
        for column in columns:
            if (not isinstance(column, list) or len(column) != 2 or not isinstance(column[0], str)
                    or not column[0] or column[0] in seen):
                raise DocError(f"{track}/{name}: invalid or duplicate column {column!r}")
            seen.add(column[0])
            unit(column[1], {"B", "KB", "count", "ms", "ratio"})
        for row, values in rows.items():
            if not row or not isinstance(values, list) or len(values) != len(columns):
                raise DocError(f"{track}/{name}: invalid row {row!r}")
            for (_, measurement_unit), value in zip(columns, values):
                if value is None:
                    continue
                if (finite_number(value) < 0
                        or (measurement_unit in ("B", "count") and type(value) is not int)):
                    raise DocError(f"{track}/{name}/{row}: invalid {measurement_unit} value {value!r}")


def load(root):
    index, *reports = (read_json(root / source) for source in SOURCES)
    return index, dict(zip(TRACKS, reports))


def value(report, table, row, column, expected_unit):
    try:
        data = report["tables"][table]
        position = data["columns"].index([column, expected_unit])
        return finite_number(data["rows"][row][position])
    except (KeyError, ValueError) as error:
        raise DocError(f"{report['track']}: missing {table}/{row}/{column} ({expected_unit})") from error


def validate(root):
    root = root.resolve()
    if sum((root / source).stat().st_size for source in SOURCES) > DATA_BUDGET:
        raise DocError(f"folio_text gate data exceeds {DATA_BUDGET:,} bytes")
    index, reports = load(root)
    object_fields(index, ("schema_version", "historical_source", "policies", "reproduction_paths"))
    schema_version(index["schema_version"], 1)
    source = object_fields(index["historical_source"], ("path", "rev", "blob", "sha256", "lines"))
    if repo_path(source["path"]).as_posix() != OUTPUTS[0]:
        raise DocError("unexpected folio_text gate archive path")
    for field, length in (("rev", 40), ("blob", 40), ("sha256", 64)):
        if not isinstance(source[field], str) or not re.fullmatch(fr"[0-9a-f]{{{length}}}", source[field]):
            raise DocError(f"invalid gate archive {field}")
    if type(source["lines"]) is not int or source["lines"] < 1:
        raise DocError("invalid gate archive line count")

    policies = object_fields(index["policies"], (STRICT, BROTLI))
    strict = object_fields(policies[STRICT], ("size_delta_limit_bytes", "first_press_ratio_limit", "source_lines"))
    budget = object_fields(policies[BROTLI], ("limit_bytes", "source_lines"))
    # The later budget uses the historical report's 1024-byte KB scale.
    if (type(strict["size_delta_limit_bytes"]) is not int or strict["size_delta_limit_bytes"] != 0
            or finite_number(strict["first_press_ratio_limit"]) != 1
            or type(budget["limit_bytes"]) is not int or budget["limit_bytes"] != 102_400):
        raise DocError("the two historical gate rules are frozen")
    for policy in policies.values():
        line_range(policy["source_lines"], source["lines"])

    paths = index["reproduction_paths"]
    if not isinstance(paths, list) or not paths:
        raise DocError("expected reproduction paths")
    for raw_path in paths:
        path = root / repo_path(raw_path)
        if not path.exists() or not path.resolve().is_relative_to(root):
            raise DocError(f"missing folio_text reproduction path: {raw_path}")

    previous_end = 0
    for track, report in reports.items():
        validate_track(report, track, source["lines"])
        start, end = report["source_lines"]
        if start != previous_end + 1:
            raise DocError(f"{track}: gap or overlap in historical source ranges")
        previous_end = end
    if previous_end != source["lines"]:
        raise DocError("historical source ranges must cover the full gate")

    # These three timing tables all cover the same 13 Track BA inputs.
    case_sets = [report["tables"].get(table, {}).get("rows", {}) for report, table in (
        (reports["BN"], "cold_text_per_pdf"), (reports["BP"], "xeon_per_pdf"),
        (reports["BP"], "paravirtual_per_pdf"),
    )]
    if len(case_sets[0]) != 13 or any(rows.keys() != case_sets[0].keys() for rows in case_sets[1:]):
        raise DocError("BN and both BP hosts must cover the same 13 per-PDF timings")


def relative(path):
    return posixpath.relpath(path, posixpath.dirname(OUTPUTS[0]))


def archive(source, label, span):
    start, end = span
    return (f"[{label}](https://github.com/AFK-surf/pion-packages/blob/"
            f"{source['rev']}/{source['path']}#L{start}-L{end})")


def ratio(value):
    return f"{value:.3f}".rstrip("0").rstrip(".") + "×"


def get_brotli_pair(report, table, variant):
    base, actual = (value(report, table, row, "brotli_11", "B") for row in ("pdftext", variant))
    if base <= 0 or actual <= 0:
        raise DocError(f"{report['track']}: missing measured Brotli bytes for {table}")
    return base, actual


def delta_bytes(pair):
    base, candidate = pair
    delta = candidate - base
    return f"{delta:+,} B ({delta / 1024:+.2f} KiB, {delta / base:+.2%})"


def render(root):
    index, reports = load(root)
    source = index["historical_source"]
    strict, budget = (index["policies"][policy] for policy in (STRICT, BROTLI))
    w2, bn, bp, br = (reports[track] for track in TRACKS)
    br_size = get_brotli_pair(br, "integrated_sizes", "candidate")
    br_delta = br_size[1] - br_size[0]
    native, wasm = (value(br, "cold_selection", f"{target}_cold_all", "candidate_over_pdftext", "ratio")
                    for target in ("native", "wasm32"))
    size_limit = strict["size_delta_limit_bytes"]
    latency_limit = strict["first_press_ratio_limit"]
    size_pass = br_delta <= size_limit
    native_pass = native <= latency_limit
    wasm_pass = wasm <= latency_limit
    strict_status = "PASS" if size_pass and native_pass and wasm_pass else "FAIL"
    budget_status = "PASS" if br_delta <= budget["limit_bytes"] else "FAIL"
    base_budget = delta_bytes(get_brotli_pair(br, "integrated_sizes", "base"))
    native_eight = value(br, "cold_selection", "native_8_pages_unencrypted", "candidate_over_pdftext", "ratio")
    native_eight_pdfs = value(br, "cold_selection", "native_8_pages_unencrypted", "pdfs", "count")
    wasm_base = value(br, "cold_selection", "wasm32_cold_all", "candidate_over_base", "ratio")
    two_way = [value(br, "wasm32_two_way_ratios", row, "candidate_over_base", "ratio")
               for row in ("cold_all", "cold_unencrypted", "8_pages_unencrypted")]
    heavy = [value(br, "heavy_page_ratios", "across_runs", edge, "ratio") for edge in ("min", "max")]
    cmaps, light = (value(w2, "module_sizes", row, "brotli_11", "B")
                    for row in ("folio_text + folio_cmaps", "folio_text"))

    lines = [
        "",
        "## Current decision",
        "",
        f"**Frozen replacement gate — {strict_status}.** Design §7.3 and §8.3 require both the first-screen bundle",
        "increment and cold first-press-to-selectable-word latency to be no worse than `pdftext`.",
        "Selection behaviour and hayro text-event parity are reported alongside.",
        archive(source, "Frozen rule and original decision", strict["source_lines"]) + ".",
        "",
        f"BR R2 (`{br['source_rev']}`), the latest recorded run, adds **{delta_bytes(br_size)}** to the integrated",
        f"Brotli-11 bundle. On the full 13-PDF cold first-press set it takes **{ratio(native)} Native** and",
        f"**{ratio(wasm)} Wasm32** versus `pdftext`.",
        f"Under the frozen rule, bundle size **{'passes' if size_pass else 'fails'}**",
        f"({br_delta:+,} B {'≤' if size_pass else '>'} {size_limit:,} B) and Wasm32 cold first press",
        f"**{'passes' if wasm_pass else 'fails'}** ({ratio(wasm)} {'≤' if wasm_pass else '>'} {ratio(latency_limit)}).",
        f"Native cold first press **{'passes' if native_pass else 'fails'}**",
        f"({ratio(native)} {'≤' if native_pass else '>'} {ratio(latency_limit)}).",
        "",
        f"**Later integrated bundle budget — {budget_status} for BR R2.** The separate **+100 KB** Brotli-11",
        f"budget allows up to {budget['limit_bytes']:,} additional bytes in `application.wasm`.",
        f"The historical `{br['historical_base_rev']}` build adds {base_budget}.",
        archive(source, "Integrated budget and measurements", budget["source_lines"]) + ".",
        "",
        "## Blockers and capability coverage",
        "",
        f"- **Wasm32 cold first press.** The BR three-way fresh-process run also measured {ratio(wasm_base)}",
        f"  versus Folio base across all 13 PDFs. The two-way run versus Folio base took {ratio(two_way[0])}",
        f"  across all 13, {ratio(two_way[1])} on the 10 unencrypted PDFs and {ratio(two_way[2])} for up",
        f"  to eight pages of those 10. Heavy-page ratios span {ratio(heavy[0])}–{ratio(heavy[1])} across",
        "  both runs. Timed first calls include lazy Wasm compilation. Earlier runs also identify syntax",
        "  and xref repair costs, including on files without embedded fonts.",
        f"- **Native multipage.** For up to eight pages on {native_eight_pdfs} unencrypted PDFs, BR took",
        f"  {native_eight:.3f}× the time of `pdftext` ({native_eight - 1:+.1%}).",
        "- **Predefined CJK CMaps.** The light configuration reports `MissingCMap` on the",
        "  [CJK sample](gate/samples/cjk_unijis_utf16_h.pdf). `pdftext` shows text by guessing UTF-16 codes.",
        f"  Injecting `folio_cmaps` in the W2 probe grows the module from {light:,} B to {cmaps:,} B Brotli-11.",
        "- **Encrypted PDFs.** W2 recorded decryption as unported. In BP, Folio extracted text from the two",
        "  empty-password files and refused the password-protected file. `pdftext` refused all three.",
        "  Full-set cold ratios include refusal latency. Unencrypted cohorts are recorded separately.",
        "",
        "## Historical results",
        "",
        "| Run and evidence | Brotli-11 comparison | Native cold vs `pdftext` | Wasm32 cold vs `pdftext` |",
        "|---|---|---:|---:|",
    ]
    rows = [
        (w2, "W2", "Standalone module, " + delta_bytes(get_brotli_pair(w2, "module_sizes", "folio_text")),
         [value(w2, "paired_first_press", f"{target}_cold", "geomean", "ratio") for target in ("native", "wasm32")]),
        (bn, "BN", "Integrated bundle, " + delta_bytes(get_brotli_pair(bn, "integrated_sizes", "candidate")),
         [value(bn, "cold_text_ratios", "pdftext", f"{target}_cold_first", "ratio") for target in ("native", "wasm32")]),
    ]
    for label, host in (("Xeon", "xeon"), ("paravirtual CPU", "paravirtual")):
        cold = [value(bp, f"{host}_ratios", f"{target}_cold_first_full_set", "candidate_over_pdftext", "ratio")
                for target in ("native", "wasm32")]
        rows.append((bp, f"BP, {label}", "Candidate integrated size unmeasured", cold))
    rows.append((br, "BR R2", "Integrated bundle, " + delta_bytes(br_size), (native, wasm)))
    for report, label, size, (native, wasm) in rows:
        data = relative(f"{DATA}/{report['track'].lower()}.json")
        evidence = archive(source, "original", report["source_lines"])
        lines.append(f"| [{label}]({data}) · {evidence} | {size} | {ratio(native)} | {ratio(wasm)} |")

    selection_count, render_count = (
        "/".join(str(value(br, "verification", row, col, "count")) for col in ("matched", "total"))
        for row in ("selection_pdfs", "render_rows")
    )
    selection = value(w2, "selection", "identical_word_and_rects", "count", "count")
    presses = value(w2, "selection", "presses", "count", "count")
    parity = value(w2, "parity", "identical_pdfs", "count", "count")
    parity_total = value(w2, "parity", "pdfs", "count", "count")
    lines.extend([
        "",
        "W2 reports first press to a selectable word across 343 paired opens. BN times open plus first-page",
        "text on 13 PDFs. BP and BR report fresh-process first word on the 13-file set. Each ratio uses its",
        f"own baseline, host and corpus. See the [data index]({relative(SOURCES[0])}) for the pinned source.",
        "",
        f"BR selection is byte-identical on {selection_count} PDFs, and",
        f"render agrees on {render_count} rows. W2 reports {selection:,}/{presses:,}",
        f"presses with matching word and rects and {parity}/{parity_total} PDFs byte-identical to hayro 0.9.0.",
        "See the [selection](gate/expected_differences.txt) and [text-event](parity_expected.txt) expectations",
        "for the frozen differences.",
        "",
    ])
    return {OUTPUTS[0]: "\n".join(lines)}
