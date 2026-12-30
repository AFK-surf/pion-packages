"""Preserve standalone documentation and allow versioned changelog additions."""

from collections import Counter
from hashlib import sha256
import re

from doc_lib.markdown import JOURNAL, SECTION, broken_link, load_baseline, markdown_content, prose, result_tables
from doc_lib.schema import DocError, object_fields, read_json, repo_path, schema_version

SOURCES = ("docs/data/protected_docs.json",)
OUTPUTS = ()
COUNTS = {"changelog": 2, "package": 15, "repository": 5}
RELEASE = re.compile(r"^v?\d+\.\d+\.\d+(?: - \d{4}-\d{2}-\d{2})?$")


def check_changelog(data, entry, path):
    """Verify the pinned prefix and release history around optional new releases."""
    size, offset = entry["bytes"], entry["release_offset"]
    if type(size) is not int or type(offset) is not int or not 0 < offset < size:
        raise DocError(f"{path}: invalid protected changelog size or release offset")
    end = len(data) - (size - offset)
    if end < offset or sha256(data[:offset] + data[end:]).hexdigest() != entry["sha256"]:
        raise DocError(f"{path}: protected changelog history changed")
    if end == offset:
        return

    addition = data[offset:end]
    lines = list(prose(addition.decode("utf-8")))
    if not addition.endswith(b"\n\n") or not lines[0][1].startswith("## "):
        raise DocError(f"{path}: add complete release sections before the protected history")
    for number, line in lines:
        if re.match(r"^ {0,3}#{1,2}[ \t]+", line):
            match = SECTION.fullmatch(line)
            heading = match[1] if match else ""
            if JOURNAL.search(heading) and not RELEASE.fullmatch(heading):
                raise DocError(f"{path}: journal heading: {heading}")
            if not line.lstrip().startswith("##") or not RELEASE.fullmatch(heading):
                raise DocError(f"{path}: expected a version heading in new release section at line {number}")
    if next(result_tables(lines), None) is not None:
        raise DocError(f"{path}: table in new release section")


def validate(root):
    root = root.resolve()
    manifest = object_fields(read_json(root / SOURCES[0]), ("schema_version", *COUNTS))
    schema_version(manifest["schema_version"], 1)
    baseline = load_baseline(root)
    parsed = {}
    seen = set()

    def parse(path):
        if path not in parsed:
            parsed[path] = markdown_content((root / path).read_text(encoding="utf-8"))
        return parsed[path]

    def exists(path):
        target = root / path
        if not target.exists() or not target.resolve().is_relative_to(root):
            return False
        if target.is_file() and target.suffix.lower() == ".md":
            parse(path)
        if target.is_dir():
            readme = target / "README.md"
            if readme.is_file() and readme.resolve().is_relative_to(root):
                parse(readme.relative_to(root).as_posix())
        return True

    for category, count in COUNTS.items():
        entries = manifest[category]
        if not isinstance(entries, dict) or len(entries) != count:
            raise DocError(f"{category}: expected {count} protected documents")
        for path, entry in entries.items():
            target = root / repo_path(path)
            if path in seen:
                raise DocError(f"{path}: duplicate protected document")
            seen.add(path)
            if target.suffix != ".md" or not target.is_file() or target.resolve() != target:
                raise DocError(f"{path}: missing protected document")
            fields = ("bytes", "release_offset") if category == "changelog" else ()
            object_fields(entry, ("title", "sha256", *fields))
            title = entry["title"]
            data = target.read_bytes()
            text = data.decode("utf-8")
            headings, links, anchors = markdown_content(text)
            parsed[path] = (headings, links, anchors)
            if not isinstance(title, str) or not title.strip() or not headings or headings[0][1] != title:
                raise DocError(f"{path}: missing protected title {title!r}")
            if not any(line.strip() and not line.lstrip().startswith("#") for _, line in prose(text)):
                raise DocError(f"{path}: missing protected document body")
            journals = Counter()
            for number, heading in headings:
                if category == "changelog" and RELEASE.fullmatch(heading):
                    continue
                if JOURNAL.search(heading):
                    journals[heading] += 1
                    if journals[heading] > baseline.get(path, {}).get("journal heading", {}).get(heading, 0):
                        raise DocError(f"{path}:{number}: journal heading: {heading}")
            for number, url in links:
                if broken_link(path, url, parsed, exists):
                    raise DocError(f"{path}:{number}: broken link: {url}")
            if category == "changelog":
                check_changelog(data, entry, path)
            elif sha256(data).hexdigest() != entry["sha256"]:
                raise DocError(f"{path}: protected text changed; review the change and update sha256")


def render(root):
    return {}
