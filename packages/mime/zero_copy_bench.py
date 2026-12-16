#!/usr/bin/env python3
"""Generate the zero-copy hash control outside the original benchmark tree."""
import argparse
import json
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="new scratch directory outside the repo")
    dest = parser.parse_args().output.resolve()
    package = Path(__file__).resolve().parent
    if dest.is_relative_to(package.parents[1]):
        parser.error("choose a scratch directory outside the repository")
    driver = package / "bench" / "pion_bench"
    source = (driver / "src" / "main.pion").read_text()
    start = source.index("fn hash_str(")
    end = source.index("\n}", start)
    body = source[start:end]
    for old, new, count in [
        ("  let b = s.to_bytes()\n", "", 1),
        ("b.length()", "s.length()", 2),
        ("b[i].to_int()", "s.code_unit_at(i)", 1),
    ]:
        if body.count(old) != count:
            parser.error("hash_str changed, review the control before measuring")
        body = body.replace(old, new)
    manifest = (driver / "pion.toml").read_text()
    if manifest.count('"../.."') != 1:
        parser.error("unexpected benchmark dependency path")
    dest.mkdir()
    (dest / "src").mkdir()
    (dest / "pion.toml").write_text(manifest.replace('"../.."', json.dumps(str(package), ensure_ascii=False)))
    (dest / "src" / "main.pion").write_text(source[:start] + body + source[end:])


if __name__ == "__main__":
    main()
