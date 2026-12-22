"""Offline Markdown size, heading and repository-link checks."""

from collections import Counter
from functools import lru_cache
import html
import os
import posixpath
import re
import unicodedata
from urllib.parse import unquote, urlsplit

from doc_lib.schema import object_fields, read_json, schema_version


BASELINE = "scripts/doc_lib/markdown_baseline.json"
DEFAULT_LIMIT = (250, 24_000)
LIMITS = {
    "README.md": (180, 46_000),
    "BENCHMARKS.md": (600, 133_000),
    "packages/folio_text/bench/GATE.md": (120, 13_000),
}
# Keep exceptions specific to the purpose of the document.
EXEMPT = re.compile(
    r"(?:^|/)(?:CHANGELOG|LICENSE(?:[-_][^/]*)?|THIRD_PARTY_NOTICES)\.md$"
    r"|^packages/(?:png/tests|wasm_vm/tests/(?:e2e|spec|units))/[^/]+\.md$"
    r"|^tests/sqlite_fixtures/README\.md$"
)
HEADING_EXEMPT = {
    "packages/y_protocols/README.md": re.compile(r"^Protocol (?:v\d|\d{4}-\d{2}-\d{2})"),
}
SECTION = re.compile(r"^ {0,3}#{1,6}[ \t]+(.+?)[ \t]*#*[ \t]*$")
JOURNAL = re.compile(
    r"(?i)^\W*(?:wave|track)(?=\b|\d)"
    r"|\b[Ww]ave[ -]*\d+\b|\bTrack[ -]+[A-Z]{1,3}\b"
    r"|(?<!\d)20\d{2}(?:[-./]\d{1,2}[-./]\d{1,2}|年\d{1,2}月\d{1,2}日?)(?!\d)"
)
BENCH_VERSION = re.compile(r"^\W*v?\d+\.\d+\.\d+\b", re.IGNORECASE)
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
SKIP_DIRS = {"node_modules", "target", "_build", "__pycache__"}


def markdown_files(root):
    for directory, dirs, files in os.walk(root):
        dirs[:] = sorted(name for name in dirs if not name.startswith(".") and name not in SKIP_DIRS)
        for name in sorted(files):
            if name.lower().endswith(".md"):
                path = root.joinpath(directory, name)
                if not path.is_symlink():
                    yield path.relative_to(root).as_posix(), path.read_bytes()


def prose(text):
    """Yield prose lines with their original line numbers and fence boundaries."""
    fence = None
    in_comment = False

    def strip_comment(match):
        nonlocal in_comment
        if match["comment"] is None:
            return match[0]
        in_comment = not match[0].endswith("-->")
        return ""

    for number, line in enumerate(text.splitlines(), 1):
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


def check_markdown(root, migrated=()):
    """Compare to the frozen allowances and return human-readable violations."""
    baseline_file = root / BASELINE
    baseline = read_json(baseline_file) if baseline_file.is_file() else {"schema_version": 1, "paths": {}}
    object_fields(baseline, ("schema_version", "paths"))
    schema_version(baseline["schema_version"], 1)
    errors, _ = inspect_markdown(root, baseline["paths"], set(migrated))
    return errors


def inspect_markdown(root, baseline, migrated):
    """Inspect the tree with path-specific allowances and collect current debt."""
    docs = dict(markdown_files(root))
    parsed = {path: markdown_content(data.decode("utf-8")) for path, data in docs.items()}

    @lru_cache(maxsize=None)
    def exists(path):
        # Directory links (for example toolbox or package directories) are valid.
        target = root / path
        try:
            return target.exists() and target.resolve().is_relative_to(root)
        except (OSError, ValueError, RuntimeError):
            return False

    errors, current = [], {}
    for path, data in docs.items():
        if EXEMPT.search(path):
            continue
        allowance = baseline.get(path, {})
        debt = {}
        target = LIMITS.get(path, DEFAULT_LIMIT)
        size = (data.count(b"\n") + bool(data and not data.endswith(b"\n")), len(data))
        for label, actual, limit in zip(("lines", "bytes"), size, target):
            ceiling = limit if path in migrated else max(limit, allowance.get(label, 0))
            if actual > ceiling:
                errors.append(f"{path}: {actual} {label} exceeds limit {ceiling}")
            if actual > limit:
                debt[label] = actual

        headings, links, _ = parsed[path]
        benchmark = path.endswith(("BENCHMARKS.md", "/bench/GATE.md")) or "/bench/reports/" in path
        exemption = HEADING_EXEMPT.get(path)
        journals = ((line, title) for line, title in headings
                    if (JOURNAL.search(title) or (benchmark and BENCH_VERSION.match(title)))
                    and not (exemption and exemption.match(title)))
        broken = ((line, url) for line, url in links if broken_link(path, url, parsed, exists))
        for kind, items in (("journal heading", journals), ("broken link", broken)):
            counts = Counter()
            for line, value in items:
                counts[value] += 1
                allowed = allowance.get(kind, {}).get(value, 0)
                if kind == "journal heading" and path in migrated:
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
    if parts.scheme or parts.netloc or url.startswith("/"):
        return False
    relative = unquote(parts.path)
    target = posixpath.normpath(posixpath.join(posixpath.dirname(source), relative)) if relative else source
    if target == ".." or target.startswith(("../", "/")) or not exists(target):
        return True
    fragment = unquote(parts.fragment)
    if not fragment:
        return False
    if target in parsed:
        return fragment not in parsed[target][2]
    if not relative or not exists(posixpath.join(target, "README.md")):
        return False
    return fragment not in parsed.get(posixpath.join(target, "README.md"), ((), (), ()))[2]
