#!/usr/bin/env python3
"""Validate documentation data and regenerate explicitly owned Markdown blocks."""

import argparse
from dataclasses import dataclass
import difflib
import importlib.util
import os
from pathlib import Path
import re
import stat
import sys
from tempfile import NamedTemporaryFile

# Direct invocation without -B must leave the working tree clean too.
sys.dont_write_bytecode = True

from doc_lib.markdown import MARKER, SCOPE, check_markdown, generation_markers
from doc_lib.schema import DocError, json_text, object_fields, read_json, repo_path

ROOT = Path(__file__).resolve().parent.parent


@dataclass
class View:
    scope: str
    module: object
    outputs: tuple[str, ...]
    sources: tuple[str, ...]


def discover(root):
    views, owners = {}, {}
    for path in sorted((root / "scripts/doc_views").glob("*.py")):
        if path.name.startswith("_"):
            continue
        scope = path.stem
        if not re.fullmatch(SCOPE, scope):
            raise DocError(f"invalid scope filename: {path.name}")
        spec = importlib.util.spec_from_file_location(f"doc_views.{scope}", path)
        module = importlib.util.module_from_spec(spec)
        sys.modules[spec.name] = module
        spec.loader.exec_module(module)
        for field in ("OUTPUTS", "SOURCES"):
            if not isinstance(getattr(module, field, None), (tuple, list)):
                raise DocError(f"{scope}: declare {field} as a sequence of paths")
        for field in ("validate", "render"):
            if not callable(getattr(module, field, None)):
                raise DocError(f"{scope}: declare {field}(root)")
        outputs = tuple(sorted(str(repo_path(output)) for output in module.OUTPUTS))
        sources = tuple(sorted(str(repo_path(source)) for source in module.SOURCES))
        for output in outputs:
            if output in owners:
                raise DocError(f"duplicate output ownership for {output}: {owners[output]} and {scope}")
            file = root / output
            if file.suffix.lower() != ".md" or file.resolve() != file:
                raise DocError(f"{scope}: output must be a Markdown path without symlinks: {output}")
            owners[output] = scope
        views[scope] = View(scope, module, outputs, sources)
    return views, owners


def replace_block(original, scope, body):
    markers = list(generation_markers(original.decode("utf-8")))
    if [(kind, name) for _, kind, name in markers] != [("begin", scope), ("end", scope)]:
        raise DocError(f"expected exactly one ordered docs:begin:{scope} / docs:end:{scope} pair")
    begin, end = (entry[0] - 1 for entry in markers)
    lines = original.split(b"\n")
    for index in (begin, end):
        lines[index] = lines[index].removesuffix(b"\r")
        if not MARKER.fullmatch(lines[index].decode("utf-8")):
            raise DocError("generation markers must be on their own lines")
    if not isinstance(body, str):
        raise DocError("renderer must return Markdown text")
    rendered = body.replace("\r\n", "\n").replace("\r", "\n")
    if any(generation_markers(rendered)):
        raise DocError("rendered content must not include generation markers")
    body = rendered.removesuffix("\n").encode("utf-8").split(b"\n") if rendered else []
    return b"\n".join(lines[:begin + 1] + body + lines[end:])


def unowned_data(root, views):
    sources = {source for view in views.values() for source in view.sources}
    for file in sorted((root / "docs/data").rglob("*")):
        if file.suffix.lower() in {".json", ".csv"} and file.is_file():
            path = file.relative_to(root).as_posix()
            if path not in sources:
                yield f"{path}: unowned data file, declare it in a doc view's SOURCES"


def render_view(root, view):
    for source in view.sources:
        file = root / source
        if not file.is_file() or not file.resolve().is_relative_to(root):
            raise DocError(f"{view.scope}: missing repository data source {source}")
    view.module.validate(root)
    rendered = view.module.render(root)
    object_fields(rendered, view.outputs)
    for path in view.outputs:
        file = root / path
        original = file.read_bytes()
        try:
            expected = replace_block(original, view.scope, rendered[path])
        except DocError as error:
            raise DocError(f"{path}: {error}") from error
        if original != expected:
            yield file, original, expected


def drift_diff(path, original, expected):
    def lines(data):
        for line in data.decode("utf-8").splitlines(keepends=True):
            if line.endswith("\r\n"):
                yield line[:-2] + "\\r\n"
            elif not line.endswith("\n"):
                yield line + "\n\\ No newline at end of file\n"
            else:
                yield line

    return "".join(difflib.unified_diff(list(lines(original)), list(lines(expected)),
                                        fromfile=f"a/{path}", tofile=f"b/{path}"))


def write_file(path, expected):
    mode = stat.S_IMODE(path.stat().st_mode)
    with NamedTemporaryFile(dir=path.parent, delete=False) as temporary:
        staged = Path(temporary.name)
        try:
            temporary.write(expected)
            temporary.close()
            staged.chmod(mode)
            os.replace(staged, path)
        finally:
            staged.unlink(missing_ok=True)


def run(root, argv):
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true")
    mode.add_argument("--write", action="store_true")
    parser.add_argument("--scope")
    subparsers = parser.add_subparsers(dest="command")
    importer = subparsers.add_parser("import", help="validate and emit a structured import envelope")
    importer.add_argument("--report", required=True, type=Path, help="structured JSON report")
    importer.add_argument("--metadata", required=True, type=Path, help="JSON report metadata")
    args = parser.parse_args(argv)
    if args.command == "import":
        if args.check or args.write or args.scope:
            parser.error("import is a separate command")
        report, metadata = read_json(args.report), read_json(args.metadata)
        if not isinstance(report, dict) or not isinstance(metadata, dict):
            raise DocError("report and metadata must both be JSON objects")
        print(json_text({"schema_version": 1, "report": report, "metadata": metadata}), end="")
        return 0
    if args.write != bool(args.scope) or not (args.check or args.write):
        parser.error("use --check or --write --scope SCOPE")
    views, owners = discover(root)
    if args.write and args.scope not in views:
        raise DocError(f"unknown documentation scope: {args.scope}")
    selected = [views[args.scope]] if args.write else views.values()
    changes = [change for view in selected for change in render_view(root, view)]
    if args.write:
        for path, _, expected in changes:
            write_file(path, expected)
        return 0
    for file, original, expected in changes:
        print(drift_diff(file.relative_to(root), original, expected), end="")
    errors = list(unowned_data(root, views)) + check_markdown(root, owners)
    for error in errors:
        print(error, file=sys.stderr)
    return int(bool(changes or errors))


def main():
    try:
        return run(ROOT, sys.argv[1:])
    except (DocError, OSError, UnicodeError) as error:
        print(f"docs: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
