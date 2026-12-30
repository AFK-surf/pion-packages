"""Check the structured index against the repository's third-party notices."""

from hashlib import sha256
import re

from doc_lib.markdown import SECTION, prose
from doc_lib.schema import DocError, object_fields, read_json, repo_path, schema_version

ROOT_NOTICE = "THIRD_PARTY_NOTICES.md"
FOLIO_NOTICE = "packages/folio_syntax/THIRD_PARTY_NOTICES.md"
ICC_NOTICE = "packages/icc/THIRD_PARTY_NOTICES.md"
NOTICE_FILES = (ROOT_NOTICE, FOLIO_NOTICE, ICC_NOTICE)
SOURCES = ("docs/data/notices/index.json", *NOTICE_FILES)
OUTPUTS = ()

SCOPES = {"benchmark", "data", "implementation", "reference", "test"}
LICENSE_ID = re.compile(r"(?:LicenseRef-)?[A-Za-z0-9][A-Za-z0-9.+-]*(?: (?:OR|AND) [A-Za-z0-9][A-Za-z0-9.+-]*)*")
ICC_ENTRY = re.compile(r"^\d+[.)] \*\*(.+?)\*\*")
HEADING_LEVEL = re.compile(r"^ {0,3}(#+)")


def sections(path, text):
    """Use exact Markdown headings or the package notice's numbered labels."""
    for _, line in prose(text):
        heading = SECTION.match(line)
        level = len(HEADING_LEVEL.match(line)[1]) if heading else 0
        if path == ROOT_NOTICE and (
            level >= 3 or level == 2 and heading[1] != "Third-Party Components, Data Tables, and Test Suites"
        ):
            yield heading[1]
        elif path == FOLIO_NOTICE and level == 1:
            yield heading[1]
        elif path == ICC_NOTICE and (entry := ICC_ENTRY.match(line)):
            yield entry[1]


def strings(value, field):
    if (not isinstance(value, list) or not value
            or any(not isinstance(item, str) or not item.strip() for item in value)
            or len(set(value)) != len(value)):
        raise DocError(f"{field}: expected a nonempty list of distinct strings")
    return value


def validate(root):
    root = root.resolve()
    index = object_fields(read_json(root / SOURCES[0]), ("schema_version", "entries", "notice_sha256"))
    schema_version(index["schema_version"], 1)
    digests = object_fields(index["notice_sha256"], NOTICE_FILES)
    expected = set()
    observed = {}
    for path in NOTICE_FILES:
        original = (root / path).read_bytes()
        observed[path] = sha256(original).hexdigest()
        keys = list(sections(path, original.decode("utf-8")))
        if not keys or len(keys) != len(set(keys)):
            raise DocError(f"{path}: missing or duplicate notice section")
        expected.update((path, key) for key in keys)

    entries = index["entries"]
    if not isinstance(entries, list):
        raise DocError("notice entries must be a list")
    seen = set()
    for entry in entries:
        object_fields(entry, ("component", "upstream", "license_id", "scope", "paths", "notice_ref"))
        reference = object_fields(entry["notice_ref"], ("path", "section"))
        path, section = reference["path"], reference["section"]
        repo_path(path)
        if not isinstance(section, str) or (path, section) not in expected:
            raise DocError(f"{path}: unknown notice section {section!r}")
        if (path, section) in seen:
            raise DocError(f"{path}: duplicate notice index entry for {section}")
        seen.add((path, section))
        try:
            if not isinstance(entry["component"], str) or not entry["component"].strip():
                raise DocError("missing component")
            strings(entry["upstream"], "upstream")
            if set(strings(entry["scope"], "scope")) - SCOPES:
                raise DocError(f"unknown scope {entry['scope']!r}")
            if any(not LICENSE_ID.fullmatch(item) for item in strings(entry["license_id"], "license_id")):
                raise DocError("invalid license expression")
            for indexed_path in strings(entry["paths"], "paths"):
                target = root / repo_path(indexed_path)
                if not target.exists() or not target.resolve().is_relative_to(root):
                    raise DocError(f"missing repository path {indexed_path}")
        except DocError as error:
            raise DocError(f"{path}: {section}: {error}") from error

    missing = expected - seen
    if missing:
        raise DocError("unindexed notice sections: " + "; ".join(f"{path}: {section}"
                                                                for path, section in sorted(missing)))
    for path in NOTICE_FILES:
        if digests[path] != observed[path]:
            raise DocError(f"{path}: notice text changed; review the index and update its notice_sha256")


def render(root):
    return {}
