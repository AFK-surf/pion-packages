"""Validate package README sections consumed by CI and audit scripts."""

from hashlib import sha256
import html
import posixpath
import re
from urllib.parse import unquote, urlsplit

from doc_lib.markdown import ESCAPE, SECTION, markdown_content, prose
from doc_lib.schema import DocError, object_fields, read_json, schema_version

SOURCES = ("docs/data/claims/pkg_readmes.json",)
OUTPUTS = ()
FOLIO_REPORT_DIR = "packages/folio/bench/reports/"
RETIRED_FOLIO_REPORT = re.compile(
    r"native-render-01[1-9]\.md|w4-(?:.+-gate|render-alloc)\.md"
)
GITHUB_REPO = "/AFK-surf/pion-packages/"


def sections(data):
    """Yield ATX sections with descendants, preserving the original bytes."""
    lines = data.splitlines(keepends=True)
    headings = [
        (number - 1, line.lstrip())
        for number, line in prose(data.decode("utf-8"))
        if SECTION.fullmatch(line)
    ]
    for index, (start, heading) in enumerate(headings):
        level = len(heading) - len(heading.lstrip("#"))
        # A package title protects its introduction, independently of later sections.
        child = "#" * (level + 1)
        end = next(
            (line for line, title in headings[index + 1:] if level == 1 or not title.startswith(child)),
            len(lines),
        )
        body = b"".join(lines[start:end]).rstrip(b"\r\n")
        yield heading, body


def check_sections(path, data, expected):
    matched = []
    for heading, body in sections(data):
        if heading in expected:
            if sha256(body).hexdigest() != expected[heading]:
                raise DocError(f"{path}: script-read section changed: {heading}")
            matched.append(heading)
    if matched != list(expected):
        raise DocError(f"{path}: script-read sections missing, duplicated or reordered")


def retired_folio_link(source, destination):
    try:
        parts = urlsplit(html.unescape(ESCAPE.sub(r"\1", destination)))
    except ValueError:
        return False  # The shared Markdown checker reports malformed links.
    path = unquote(parts.path)
    if parts.scheme or parts.netloc:
        if parts.hostname not in {"github.com", "raw.githubusercontent.com"}:
            return False
        if not path.lower().startswith(GITHUB_REPO.lower()):
            return False
        path = path[len(GITHUB_REPO):]
        if parts.hostname == "github.com":
            kind, _, path = path.partition("/")
            if kind not in {"blob", "raw"}:
                return False
        revision, directory, leaf = path.partition("/" + FOLIO_REPORT_DIR)
        if not directory or re.fullmatch(r"[0-9a-fA-F]{40}", revision):
            return False
        path = FOLIO_REPORT_DIR + leaf
    elif path.startswith("/"):
        path = path.lstrip("/")
    else:
        path = posixpath.join(posixpath.dirname(source), path)
    path = posixpath.normpath(path)
    return path.startswith(FOLIO_REPORT_DIR) and RETIRED_FOLIO_REPORT.fullmatch(
        path[len(FOLIO_REPORT_DIR):]
    ) is not None


def validate(root):
    manifest = object_fields(read_json(root / SOURCES[0]), ("schema_version", "packages"))
    schema_version(manifest["schema_version"], 1)
    packages = manifest["packages"]
    if not isinstance(packages, dict) or len(packages) != 14:
        raise DocError("expected 14 package README read contracts")
    for package, expected in packages.items():
        if not re.fullmatch(r"[a-z0-9_]+", package) or not isinstance(expected, dict) or not expected:
            raise DocError(f"invalid package README read contract: {package}")
        path = f"packages/{package}/README.md"
        check_sections(path, (root / path).read_bytes(), expected)

    for file in sorted((root / "packages").glob("*/README.md")):
        path = file.relative_to(root).as_posix()
        if path == "packages/netstack/README.md":
            continue
        _, links, _ = markdown_content(file.read_text(encoding="utf-8"))
        for line, destination in links:
            if retired_folio_link(path, destination):
                raise DocError(f"{path}:{line}: link to retired Folio report: {destination}")


def render(root):
    return {}
