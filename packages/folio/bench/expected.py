#!/usr/bin/env python3
"""The one validation path of the Folio bench drivers.

Every driver (the listing driver, the A/B collector, its RSS mode and the offline
statistics) works the same way: build the exact set of keys that the manifest,
the sizes, the repeat count and the engine's phases call for, parse what was
produced into a dict keyed by the full key (a second insertion of a key is an
error, at insertion), and compare expected and actual exactly. Missing, extra,
duplicate, malformed or wrongly valued items are problems; any problem makes the
driver exit non-zero. Nothing here uses a set difference of what happened to
arrive, and nothing sums rows that were not first accepted into such a dict.

Keys

  page line     (page)                  page = an int of the manifest range, or "-"
  timing line   (phase, page, iter)     page = "-" for document phases
  sample row    (round, px, id, side, kind, page, iter)

Expected statuses of an entry: `ok` for every page of `pages.first..last`, or,
when the manifest declares `expected_status` (always an `error:` status), exactly
one document line with page "-" and that status, standing for all pages. A
document line is accepted in no other case, whatever its status. A page with
`partial:unsupported` retains dimensions and a pixel hash and fails the expected
`ok` status check. Statuses the
drivers synthesize themselves (`error:missing_page`, `error:missing_file`,
`error:crash:*`, `error:timeout`) are never accepted from an engine.

Phases an engine times (`--timing`), per engine kind:

  native, cmd   document: copy_in, open              page x iteration: render, copy
  wasm          document: compile, instantiate,      page x iteration: render, copy,
                          copy_in, open                                memory_pages

Page phases exist for every page whose status is `ok`, for every iteration
0..repeat-1; a document that fails to open has the document phases only.
Durations are integers greater than zero; `memory_pages` is a count greater
than zero. Zero dependencies (Python 3.8+).
"""
import re

FIELDS = 8
DOCUMENT = "-"
HEX64 = re.compile(r"[0-9a-f]{64}\Z")
HEX8 = re.compile(r"[0-9a-f]{8}\Z")
PARTIAL = "partial:unsupported"
STATUS = re.compile(r"(ok|partial:unsupported|error:[A-Za-z0-9_:.-]+)\Z")
DRIVER_STATUSES = ("error:missing_page", "error:missing_file", "error:crash", "error:timeout")
PHASES = {
    "native": {"document": ("copy_in", "open"), "page": ("render", "copy")},
    "wasm": {"document": ("compile", "instantiate", "copy_in", "open"), "page": ("render", "copy", "memory_pages")},
}
COUNTS = ("memory_pages",)


def engine_kind(spec):
    """`native:...` and `cmd:...` follow the native CLI's contract, `wasm:...` the Node runner's."""
    kind = spec.partition(":")[0]
    if kind in ("native", "cmd"):
        return "native"
    if kind == "wasm":
        return "wasm"
    raise ValueError(f"unknown engine {spec!r}: use native:<binary>, wasm:<file.wasm> or cmd:<executable>")


def plan_sizes(text):
    """`--px 256,1024` -> [256, 1024]; a size named twice would produce every key twice."""
    sizes = [int(value) for value in text.split(",")]
    if len(set(sizes)) != len(sizes) or any(size < 0 for size in sizes):
        raise ValueError(f"sizes must be distinct and not negative: {text}")
    return sizes


def check_manifest(manifest, only=()):
    """The manifest must itself be a key set: unique ids, a non-empty page range per entry, and (through
    expected_statuses) a legal expected status. `only` must name existing entries. Raises ValueError."""
    ids = [entry["id"] for entry in manifest["entries"]]
    repeated = sorted({ident for ident in ids if ids.count(ident) > 1})
    if repeated:
        raise ValueError(f"manifest ids are not unique: {repeated}")
    unknown = sorted(set(only) - set(ids))
    if unknown:
        raise ValueError(f"no such manifest entry: {unknown}")
    for entry in manifest["entries"]:
        if not 0 <= entry["pages"]["first"] <= entry["pages"]["last"]:
            raise ValueError(f"{entry['id']}: empty or negative page range")
        if not HEX64.match(entry["sha256"]):
            raise ValueError(f"{entry['id']}: sha256 is not 64 hex digits")
        expected_statuses(entry)


def insert(table, key, value, problems, what):
    """The only way anything enters a keyed table: a key that is already there is a problem."""
    if key in table:
        problems.append(f"duplicate {what} {key_text(key)}")
        return False
    table[key] = value
    return True


def key_text(key):
    return " ".join(str(part) for part in key) if isinstance(key, tuple) else str(key)


def page_range(entry):
    return list(range(entry["pages"]["first"], entry["pages"]["last"] + 1))


def expected_statuses(entry):
    """{page key: status} the manifest calls for; keys in output order."""
    declared = entry.get("expected_status", "ok")
    if declared == "ok":
        return {page: "ok" for page in page_range(entry)}
    if not declared.startswith("error:") or declared.startswith(DRIVER_STATUSES):
        raise ValueError(f"{entry['id']}: expected_status must be a whole-document engine error, not {declared!r}")
    return {DOCUMENT: declared}


def expected_timing(kind, entry, repeat):
    """Exact set of (phase, page, iteration) keys one `--timing --repeat N` run must report."""
    keys = {(phase, DOCUMENT, 0) for phase in PHASES[kind]["document"]}
    for page, status in expected_statuses(entry).items():
        if page != DOCUMENT and status == "ok":
            for iteration in range(repeat):
                keys |= {(phase, page, iteration) for phase in PHASES[kind]["page"]}
    return keys


def parse_page_lines(text, sha):
    """Engine stdout -> ({page key: line}, problems). Every non-empty line must be a well-formed page line
    of the document `sha`; a repeated page is rejected at insertion."""
    table, problems = {}, []
    for number, line in enumerate(text.split("\n"), start=1):
        if not line:
            continue
        fields = line.split("\t")
        if len(fields) != FIELDS:
            problems.append(f"malformed output line {number}: {len(fields)} fields, expected {FIELDS}")
            continue
        file_sha, page, width, height, lw, lh, pixels, status = fields
        if file_sha != sha:
            problems.append(f"input hash mismatch on page {page}: line has {file_sha}, manifest has {sha}")
            continue
        if page != DOCUMENT and not (page.isdigit() and str(int(page)) == page):
            problems.append(f"malformed page number {page!r} on output line {number}")
            continue
        if not STATUS.match(status):
            problems.append(f"malformed status {status!r} on page {page}")
            continue
        if status in ("ok", PARTIAL):
            well_formed = (page != DOCUMENT and width.isdigit() and height.isdigit() and int(width) > 0
                           and int(height) > 0 and HEX8.match(lw) and HEX8.match(lh) and HEX64.match(pixels))
        else:
            well_formed = (width, height, lw, lh, pixels) == ("0", "0", "-", "-", "-")
        if not well_formed:
            problems.append(f"malformed {status} line for page {page}")
            continue
        insert(table, DOCUMENT if page == DOCUMENT else int(page), line, problems, "line for page")
    return table, problems


def status_of(line):
    return line.rsplit("\t", 1)[1]


def matches_golden(actual, golden):
    """An exact listing match, excluding partial renders even if both lines are identical."""
    return status_of(actual) != PARTIAL and actual == golden


def check_statuses(entry, actual):
    """Exact comparison of parsed page lines with the manifest. Returns problems."""
    expected = expected_statuses(entry)
    problems = []
    for page, status in expected.items():
        if page not in actual:
            problems.append("missing document line" if page == DOCUMENT else f"missing page {page}")
        elif status_of(actual[page]) != status:
            problems.append(f"page {page}: status {status_of(actual[page])}, expected {status}")
    for page in actual:
        if page not in expected:
            what = "document line" if page == DOCUMENT else f"line for page {page}"
            problems.append(f"unexpected extra {what} (status {status_of(actual[page])})")
    return problems


def parse_timing(text, sha):
    """Engine stderr -> ({(phase, page, iteration): value}, problems). Lines that do not start with
    `timing<TAB>` are not timing lines; those that do must be well formed and unique."""
    table, problems = {}, []
    for line in text.split("\n"):
        if not line.startswith("timing\t"):
            continue
        fields = line.split("\t")
        if len(fields) != 6:
            problems.append(f"malformed timing line: {line!r}")
            continue
        _, file_sha, phase, page, iteration, value = fields
        if file_sha != sha:
            problems.append(f"timing line for other input {file_sha}")
            continue
        if not (page == DOCUMENT or page.isdigit()) or not iteration.isdigit() or not re.match(r"[0-9]+\Z", value):
            problems.append(f"malformed timing line: {line!r}")
            continue
        key = (phase, DOCUMENT if page == DOCUMENT else int(page), int(iteration))
        if int(value) <= 0:
            problems.append(f"timing {key_text(key)}: value {value} is not greater than zero")
            continue
        insert(table, key, int(value), problems, "timing")
    return table, problems


def check_timing(kind, entry, repeat, actual):
    expected = expected_timing(kind, entry, repeat)
    problems = [f"missing timing {key_text(key)}" for key in sorted(expected - set(actual), key=key_text)]
    problems += [f"unexpected timing {key_text(key)}" for key in sorted(set(actual) - expected, key=key_text)]
    return problems


def check_run(kind, entry, stdout, stderr=None, returncode=0, repeat=1):
    """Validates one complete engine run (the whole page range of one entry at one size).

    Returns (page lines, timings, problems). `stderr=None` means the run was not asked for timings."""
    problems = []
    if returncode != 0:
        problems.append(f"engine exited with status {returncode}")
    lines, found = parse_page_lines(stdout, entry["sha256"])
    problems += found + check_statuses(entry, lines)
    timings = {}
    if stderr is not None:
        timings, found = parse_timing(stderr, entry["sha256"])
        problems += found + check_timing(kind, entry, repeat, timings)
    return lines, timings, problems


# ---- sample files of aa_timing.py -------------------------------------------------------------

SAMPLE_COLUMNS = ["round", "phase", "px", "id", "bucket", "side", "position", "kind", "page", "iter", "value", "status"]
SIDES = ("A", "B")


def sample_plan(manifest, kinds, sizes, warmup, rounds, repeat, mode):
    """The description of a sampling run that is written into the file and from which the exact
    expected rows are rebuilt offline (so the statistics need nothing but the file)."""
    return {
        "version": 2, "mode": mode, "kinds": kinds, "px": sizes, "warmup": warmup, "rounds": rounds,
        "repeat": repeat,
        "entries": [{"id": entry["id"], "bucket": entry["bucket"], "sha256": entry["sha256"],
                     "pages": entry["pages"], **({"expected_status": entry["expected_status"]}
                                                 if "expected_status" in entry else {})}
                    for entry in manifest["entries"]],
    }


def expected_rows(plan):
    """{(round, px, id, side, kind, page, iter): (round phase, bucket, status)} for a plan."""
    rows = {}
    if plan["mode"] == "rss":
        for px in plan["px"]:
            for entry in plan["entries"]:
                for side in SIDES:
                    rows[(0, px, entry["id"], side, "rss_kb", DOCUMENT, 0)] = ("rss", entry["bucket"], DOCUMENT)
        return rows
    for round_index in range(plan["warmup"] + plan["rounds"]):
        phase = "warmup" if round_index < plan["warmup"] else "measure"
        rows[(round_index, 0, DOCUMENT, DOCUMENT, "load1_x100", DOCUMENT, 0)] = (phase, DOCUMENT, DOCUMENT)
        for px in plan["px"]:
            for entry in plan["entries"]:
                statuses = expected_statuses(entry)
                document = statuses.get(DOCUMENT, "ok")
                for side in SIDES:
                    keys = expected_timing(plan["kinds"][side], entry, plan["repeat"])
                    keys |= {("wall", DOCUMENT, 0), ("cpu", DOCUMENT, 0)}
                    for kind, page, iteration in keys:
                        status = document if page == DOCUMENT else statuses[page]
                        rows[(round_index, px, entry["id"], side, kind, page, iteration)] = (
                            phase, entry["bucket"], status)
    return rows


def parse_rows(lines, plan):
    """Sample rows -> ({key: value}, problems), checked exactly against the plan: every expected row once,
    nothing else, with its round phase, bucket and status, and a value that is a valid measurement."""
    expected = expected_rows(plan)
    table, problems = {}, []
    for number, line in enumerate(lines, start=3):
        fields = line.rstrip("\n").split("\t")
        if len(fields) != len(SAMPLE_COLUMNS):
            problems.append(f"line {number}: {len(fields)} columns, expected {len(SAMPLE_COLUMNS)}")
            continue
        rnd, phase, px, ident, bucket, side, _position, kind, page, iteration, value, status = fields
        if not (rnd.isdigit() and px.isdigit() and iteration.isdigit() and (page == DOCUMENT or page.isdigit())):
            problems.append(f"line {number}: malformed key")
            continue
        key = (int(rnd), int(px), ident, side, kind, DOCUMENT if page == DOCUMENT else int(page), int(iteration))
        if key not in expected:
            problems.append(f"line {number}: unexpected row {key_text(key)}")
            continue
        if (phase, bucket, status) != expected[key]:
            problems.append(f"line {number}: row {key_text(key)} has {(phase, bucket, status)}, "
                            f"expected {expected[key]}")
            continue
        if not re.match(r"[0-9]+\Z", value) or (int(value) <= 0 and kind not in ("load1_x100", "cpu")):
            problems.append(f"line {number}: row {key_text(key)} has the invalid value {value!r}")
            continue
        insert(table, key, int(value), problems, "row")
    missing = [key for key in expected if key not in table]
    for key in missing[:20]:
        problems.append(f"missing row {key_text(key)}")
    if len(missing) > 20:
        problems.append(f"... and {len(missing) - 20} more missing rows")
    return table, problems
