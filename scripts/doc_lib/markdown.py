"""Offline Markdown size, heading and repository-link checks."""

from collections import Counter
from functools import lru_cache
from hashlib import sha256
import html
import os
import posixpath
import re
import unicodedata
from urllib.parse import unquote, urlsplit

from doc_lib.schema import DocError, object_fields, read_json, repo_path, schema_version


BASELINE = "scripts/doc_lib/markdown_baseline.json"
DEFAULT_LIMIT = (250, 24_000)
LIMITS = {
    "README.md": (180, 46_000),
    "BENCHMARKS.md": (600, 133_000),
    "packages/folio_text/bench/GATE.md": (120, 13_000),
}
# Keep exceptions specific to the purpose of the document.
SIZE_HEADING_EXEMPT = re.compile(
    r"(?:^|/)(?:CHANGELOG|LICENSE(?:[-_][^/]*)?|THIRD_PARTY_NOTICES)\.md$"
)
TEST_INPUT = re.compile(
    r"^packages/(?:png/tests|wasm_vm/tests/(?:e2e|spec|units))/[^/]+\.md$"
    r"|^tests/sqlite_fixtures/README\.md$"
)
HEADING_EXEMPT = {
    "packages/y_protocols/README.md": re.compile(r"^Protocol (?:v\d|\d{4}-\d{2}-\d{2})"),
}
SECTION = re.compile(r"^ {0,3}#{1,6}[ \t]+(.+?)[ \t]*#*[ \t]*$")
JOURNAL = re.compile(
    r"(?i)^\W*wave(?=\b|\d)"
    r"|\bwave[ -]*\d+\b|\b(?-i:Track[ -]+[A-Z]{1,3})\b|\btrack[ -]*\d+\b"
    r"|(?<!\d)20\d{2}(?:[-./]\d{1,2}[-./]\d{1,2}|年\d{1,2}月\d{1,2}日?)(?!\d)"
)
BENCH_VERSION = re.compile(r"^\W*v?\d+\.\d+\.\d+\b", re.IGNORECASE)
PACKAGE_VERSION = re.compile(r"^\W*[\w.-]+[`*]*[ \t]+[`*]*v\d+\.\d+\.\d+\b", re.IGNORECASE)
BENCHMARK_DOC = re.compile(r"^(?:packages/[^/]+/)?BENCHMARKS\.md$")
TABLE_RULE = re.compile(r"^\|?\s*:?-+:?\s*(?:\|\s*:?-+:?\s*)+\|?$")
RESULT_METRIC = re.compile(
    r"\b(?:median|min(?:imum)?|(?:p|P)[0-9]{2}|throughput|latency|speedup|ratio|RSS|"
    r"wins|timing|time|allocations|ops/s|ns/op|ms|[µμ]s|MiB/s|MB/s)\b|中位|耗时|吞吐|峰值|倍率|提速",
    re.IGNORECASE,
)
RESULT_VALUE = re.compile(r"\b\d+(?:\.\d+)?\s*(?:ns\b|[µμ]s\b|ms\b|ops/s\b|MiB/s\b|MB/s\b)")
RESULT_CONTEXT = re.compile(r"\b(?:benchmark|workload|implementation|pion|reference)\b|场景|实现",
                            re.IGNORECASE)
NUMERIC_CELL = re.compile(r"[~≈<>±*\s-]*\d[\d,.]*[%*\s]*")
SCOPE = r"[a-z][a-z0-9_-]*"
MARKER = re.compile(r"<!-- docs:(begin|end):([a-zA-Z0-9_-]+) -->")
FENCE = re.compile(r"^\s*(`{3,}|~{3,})(.*)$")
CODE = re.compile(r"(?<!`)(`+)(?!`).*?(?<!`)\1(?!`)")
CODE_OR_COMMENT = re.compile(CODE.pattern + r"|(?P<comment><!--.*?(?:-->|$))")
ESCAPE = re.compile(r"\\([!-/:-@\[-`{-~])")
# Inline and reference links share the same destination syntax.
DESTINATION = (
    r'<([^<>\n]*)>|'
    r'((?:\\[^\n]|[^\s()<>\\]|\((?:\\.|[^()\\]|\([^()]*\))*\))+)'
)
INLINE = re.compile(r"(?<!\\)\]\([ \t]*(?:" + DESTINATION + r")")
REFERENCE = re.compile(r"^ {0,3}\[[^\]\n]+\]:[ \t]*(?:" + DESTINATION + r")")
HTML_ATTRIBUTE = re.compile(
    r"""\s(href|src|id|name)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s=>]+))""",
    re.IGNORECASE,
)
HTML_TAG = re.compile(r"""<[a-zA-Z][\w:-]*(?:[^<>"']|"[^"]*"|'[^']*')*>""")
SETEXT = re.compile(r"^ {0,3}(?:=+|-+)[ \t]*$")
SKIP_DIRS = {".git", ".venv", "node_modules", "target", "_build", "__pycache__"}
COUNT_FIELDS = ("journal heading", "benchmark result table", "broken link")


def markdown_files(root):
    for directory, dirs, files in os.walk(root):
        dirs[:] = sorted(name for name in dirs if name not in SKIP_DIRS)
        for name in sorted(files):
            if name.lower().endswith(".md"):
                path = root.joinpath(directory, name)
                if not path.is_symlink():
                    yield path.relative_to(root).as_posix(), path.read_bytes()


def prose(text, *, keep_markers=False):
    """Yield prose lines with their original line numbers and fence boundaries."""
    fence = None
    in_comment = False

    def strip_comment(match):
        nonlocal in_comment
        if match["comment"] is None:
            return match[0]
        if keep_markers and MARKER.fullmatch(match[0]):
            return match[0]
        in_comment = not match[0].endswith("-->")
        return ""

    for number, line in enumerate(text.split("\n"), 1):
        line = line.removesuffix("\r")
        line = re.sub(r"^(?: {0,3}>[ \t]?)+", "", line)
        if fence:
            marker = FENCE.match(line)
            if (marker and marker[1][0] == fence[0]
                    and len(marker[1]) >= len(fence) and not marker[2].strip()):
                fence = None
            yield number, ""
            continue
        if in_comment:
            end = line.find("-->")
            if end < 0:
                yield number, ""
                continue
            line = line[end + 3:]
            in_comment = False
        marker = FENCE.match(line)
        if marker and (marker[1][0] == "~" or "`" not in marker[2]):
            fence = marker[1]
            yield number, ""
            continue
        if "<!--" in line:
            line = CODE_OR_COMMENT.sub(strip_comment, line)
        if line.startswith(("    ", "\t")):
            line = ""
        yield number, line


def generation_markers(text):
    if "<!-- docs:" in text:
        for number, line in prose(text, keep_markers=True):
            if "<!-- docs:" in line:
                line = CODE.sub("", line)
                for match in MARKER.finditer(line):
                    yield number, match[1], match[2]


def result_tables(lines):
    """Fingerprint complete metric tables so adding rows changes the allowance key."""
    table = []
    previous = (0, "")
    for number, line in lines + [(0, "")]:
        if table:
            if "|" in line:
                table.append(line.strip())
                continue
            if len(table) > 2 and has_results(table[0], table[2:]):
                fingerprint = sha256("\n".join(table).encode("utf-8")).hexdigest()
                yield start, fingerprint
            table = []
        if "|" in previous[1] and TABLE_RULE.fullmatch(line.strip()):
            start, header = previous
            table = [header.strip(), line.strip()]
        previous = number, line


def has_results(header, rows):
    if RESULT_METRIC.search(header) or any(RESULT_VALUE.search(row) for row in rows):
        return True
    return bool(RESULT_CONTEXT.search(header)) and any(
        sum(bool(NUMERIC_CELL.fullmatch(cell)) for cell in row.split("|")) >= 2 for row in rows
    )


def slug(heading):
    heading = re.sub(r"!?\[([^\]]+)\](?:\([^)]*\)|\[[^\]]*\])", r"\1", heading)
    heading = html.unescape(HTML_TAG.sub("", heading)).lower()
    return "".join("-" if char == " " else char for char in heading
                   if char in "-_ " or unicodedata.category(char)[0] in "LMN")


def markdown_content(text):
    headings, links, anchors = [], [], set()
    used_slugs = set()
    previous = ""
    for number, line in prose(text):
        heading = SECTION.match(line)
        title = heading[1] if heading else previous.strip() if SETEXT.fullmatch(line) else ""
        previous = line if line.strip() and not heading and not SETEXT.fullmatch(line) else ""
        if title:
            headings.append((number if heading else number - 1, title))
            base = slug(title)
            anchor = base
            suffix = 0
            while anchor in used_slugs:
                suffix += 1
                anchor = f"{base}-{suffix}"
            used_slugs.add(anchor)
        line = CODE.sub(lambda match: " " * len(match[0]), line)
        for tag in HTML_TAG.finditer(line):
            for attr, double, single, bare in HTML_ATTRIBUTE.findall(tag[0]):
                value = double or single or bare
                if attr.lower() == "id" or (attr.lower() == "name" and tag[0].lower().startswith("<a ")):
                    anchors.add(html.unescape(value))
                elif attr.lower() in {"href", "src"}:
                    links.append((number, value))
        reference = REFERENCE.match(line)
        if reference:
            links.append((number, reference[1] or reference[2] or ""))
        for match in INLINE.finditer(line):
            if "[" in line[:match.start()]:
                links.append((number, match[1] or match[2] or ""))
    return headings, links, used_slugs | anchors


def load_baseline(root):
    baseline_file = root / BASELINE
    if not baseline_file.is_file():
        return {}
    baseline = read_json(baseline_file)
    object_fields(baseline, ("schema_version", "paths"))
    schema_version(baseline["schema_version"], 1)
    paths = baseline["paths"]
    if not isinstance(paths, dict):
        raise DocError(f"{BASELINE}: paths must be an object")
    for path, allowances in paths.items():
        repo_path(path)
        try:
            object_fields(allowances, (), ("lines", "bytes", *COUNT_FIELDS))
        except DocError as error:
            raise DocError(f"{BASELINE}: {path}: {error}") from error
        for kind, entries in allowances.items():
            if kind in COUNT_FIELDS:
                if not isinstance(entries, dict):
                    raise DocError(f"{BASELINE}: {path}: {kind} must be an object")
                counts = entries.values()
            else:
                counts = (entries,)
            if any(type(count) is not int or count < 1 for count in counts):
                raise DocError(f"{BASELINE}: {path}: {kind} needs positive integer allowances")
    return paths


def stale_allowances(baseline, current):
    for path, allowances in baseline.items():
        observed = current.get(path, {})
        for kind, previous in allowances.items():
            if kind in COUNT_FIELDS:
                counts = observed.get(kind, {})
                stale = [key for key, count in previous.items() if counts.get(key, 0) < count]
                if stale:
                    yield f"{path}: tighten {BASELINE}: stale {kind}: {', '.join(stale)}"
            elif observed.get(kind, 0) < previous:
                new = observed.get(kind, 0)
                yield f"{path}: tighten {BASELINE}: stale {kind} allowance {previous}, now {new}"


def check_markdown(root, owners=None):
    """Compare to the frozen allowances and return human-readable violations."""
    baseline = load_baseline(root)
    errors, current = inspect_markdown(root, baseline, owners or {})
    return errors + list(stale_allowances(baseline, current))


def inspect_markdown(root, baseline, owners):
    """Inspect the tree with path-specific allowances and collect current debt."""
    docs = {path: (data, data.decode("utf-8")) for path, data in markdown_files(root)}
    parsed = {path: markdown_content(text) for path, (_, text) in docs.items()}

    @lru_cache(maxsize=None)
    def exists(path):
        # Directory links (for example toolbox or package directories) are valid.
        target = root / path
        try:
            return target.exists() and target.resolve().is_relative_to(root)
        except (OSError, ValueError, RuntimeError):
            return False

    errors, current = [], {}
    for path, (data, text) in docs.items():
        owner = owners.get(path)
        markers = list(generation_markers(text))
        for number, kind, scope in markers:
            if owner != scope:
                errors.append(f"{path}:{number}: unowned generation marker docs:{kind}:{scope}")

        if TEST_INPUT.search(path):
            continue
        allowance = baseline.get(path, {})
        debt = {}
        headings, links, _ = parsed[path]
        journals, tables = [], []
        if not SIZE_HEADING_EXEMPT.search(path):
            target = LIMITS.get(path, DEFAULT_LIMIT)
            size = (data.count(b"\n") + bool(data and not data.endswith(b"\n")), len(data))
            for label, actual, limit in zip(("lines", "bytes"), size, target):
                ceiling = limit if owner else max(limit, allowance.get(label, 0))
                if actual > ceiling:
                    errors.append(f"{path}: {actual} {label} exceeds limit {ceiling}")
                if actual > limit:
                    debt[label] = actual

            benchmark = BENCHMARK_DOC.fullmatch(path)
            versioned = benchmark or path.endswith("/bench/GATE.md") or "/bench/reports/" in path
            exemption = HEADING_EXEMPT.get(path)
            begin, end = 0, 0
            if owner and [(kind, scope) for _, kind, scope in markers] == [
                ("begin", owner), ("end", owner)
            ]:
                begin, end = markers[0][0], markers[1][0]
            for line, title in headings:
                if not (exemption and exemption.match(title)) and (
                    JOURNAL.search(title)
                    or (not begin < line < end and (versioned and BENCH_VERSION.match(title)
                                                    or benchmark and PACKAGE_VERSION.match(title)))
                ):
                    journals.append((line, title))
            if benchmark:
                outside = [(line, "" if begin <= line <= end else content)
                           for line, content in prose(text)]
                tables = result_tables(outside)

        broken = ((line, url) for line, url in links if broken_link(path, url, parsed, exists))
        for kind, items in zip(COUNT_FIELDS, (journals, tables, broken)):
            counts = Counter()
            for line, value in items:
                counts[value] += 1
                allowed = allowance.get(kind, {}).get(value, 0)
                if kind in {"journal heading", "benchmark result table"} and owner:
                    allowed = 0
                if counts[value] > allowed:
                    errors.append(f"{path}:{line}: {kind}: {value}")
            if counts:
                debt[kind] = dict(counts)
        if debt:
            current[path] = debt
    return errors, current


def broken_link(source, url, parsed, exists):
    url = html.unescape(ESCAPE.sub(r"\1", url))
    try:
        parts = urlsplit(url)
    except ValueError:
        return True
    if parts.scheme or parts.netloc:
        return False
    relative = unquote(parts.path)
    if parts.path.startswith("/"):
        target = posixpath.normpath(relative.lstrip("/") or ".")
    else:
        target = posixpath.normpath(posixpath.join(posixpath.dirname(source), relative)) if relative else source
    if target == ".." or target.startswith(("../", "/")) or not exists(target):
        return True
    fragment = unquote(parts.fragment)
    if not fragment:
        return False
    if target in parsed:
        return fragment not in parsed[target][2]
    readme = posixpath.normpath(posixpath.join(target, "README.md"))
    if not relative or readme not in parsed:
        return False
    return fragment not in parsed[readme][2]
