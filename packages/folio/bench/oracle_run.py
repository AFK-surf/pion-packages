#!/usr/bin/env python3
"""Runs a Folio oracle engine over the corpus manifest and prints per-page hash lines.

    oracle_run.py --engine native:/path/to/folio-rust-oracle --px 256,1024,4096 > listing.tsv
    oracle_run.py --engine wasm:/path/to/pdf-worker.wasm --px 1024 > listing.tsv
    oracle_run.py --engine cmd:/path/to/any-engine > listing.tsv      # same arguments as the native CLI

stdout: `px <TAB> id <TAB> <engine line>`, in manifest order.

What a complete listing is. The manifest defines the expected lines: for every
requested size and every entry, either
  * one line per page of `pages.first..pages.last`, or
  * exactly one document line (page column `-`) when the engine cannot open the
    document; that single line stands for all pages of the entry.
Each line must carry the SHA-256 of the manifest entry in its first column, so a
run on the wrong bytes cannot pass. An entry's expected outcome is `ok` on every
page unless the manifest says otherwise with `expected_status` (for example the
password-protected entry, whose reference result is the document line
`error:open_failed:Decryption` because the worker ABI has no password field).

The exit status is 0 only if the listing is complete and as expected. It is 1 when
  * a page is missing (it is listed as `error:missing_page`),
  * a line is duplicated, or belongs to no expected page (extra),
  * a line was produced from other bytes than the manifest's (`input hash mismatch`),
  * a status differs from the expected one, which includes every crash
    (`error:crash:*`), timeout, trap or missing file,
  * the engine exits non-zero in any other way.
Problems are listed on stderr with the summary. Nothing is skipped silently:
after a crash or timeout the run continues with the next page.
Zero dependencies (Python 3.8+).
"""
import argparse
import collections
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_MANIFEST = os.path.join(HERE, "corpus", "manifest.json")
DEFAULT_CACHE = os.environ.get("FOLIO_CORPUS_DIR") or os.path.expanduser("~/.cache/folio-corpus")
FIELDS = 8


def engine_command(spec):
    kind, _, path = spec.partition(":")
    if kind in ("native", "cmd"):
        return [path]
    if kind == "wasm":
        node = os.environ.get("NODE", "node")
        return [node, os.path.join(HERE, "rust-oracle", "run_wasm.mjs"), path]
    raise SystemExit(f"unknown engine {spec!r}: use native:<binary>, wasm:<file.wasm> or cmd:<executable>")


def entry_path(entry, manifest_dir, cache):
    if entry["source"]["kind"] == "selfmade":
        return os.path.join(manifest_dir, entry["source"]["path"])
    return os.path.join(cache, "sha256", entry["sha256"])


def expected_pages(entry):
    return list(range(entry["pages"]["first"], entry["pages"]["last"] + 1))


def error_line(sha, page, category):
    return f"{sha}\t{page}\t0\t0\t-\t-\t-\terror:{category}"


def run_pages(command, path, px, first, last, timeout_per_page, extra=()):
    """Returns (the engine's well-formed stdout lines for pages first..last, problems).

    After a crash, a non-zero exit or a timeout the first page without a line gets
    an `error:<what happened>` line and the engine is started again after it. A
    failure that cannot be pinned on a page is returned as a problem."""
    lines = []
    problems = []
    current = first
    while current <= last:
        argv = [*command, *extra, "--px", str(px), "--pages", f"{current}-{last}", path]
        failure = None
        try:
            proc = subprocess.run(argv, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                  timeout=timeout_per_page * (last - current + 1))
            out = proc.stdout
            if proc.returncode < 0:
                failure = f"crash:signal{-proc.returncode}"
            elif proc.returncode != 0:
                failure = f"crash:exit{proc.returncode}"
        except subprocess.TimeoutExpired as expired:
            out = expired.stdout or b""
            failure = "timeout"
        except OSError as error:
            out = b""
            failure = f"crash:spawn:{type(error).__name__}"
        got = [line for line in out.decode("utf-8", "replace").split("\n") if line.count("\t") == FIELDS - 1]
        lines.extend(got)
        if failure is None:
            break
        if any(line.split("\t")[1] == "-" for line in got):
            problems.append(f"engine failed ({failure}) after reporting the whole document")
            break
        # The engine flushes one line per finished page: the first page without a line is the one that failed.
        done = {int(line.split("\t")[1]) for line in got if line.split("\t")[1].isdigit()}
        failed = next((page for page in range(current, last + 1) if page not in done), None)
        if failed is None:
            # Every page has a line (for example a trap the engine reported itself): nothing to add but the fact.
            problems.append(f"engine failed ({failure}) although every page has a line")
            break
        file_sha = got[0].split("\t")[0] if got else "-"
        lines.append(error_line(file_sha, failed, failure))
        current = failed + 1
    return lines, problems


def validate(entry, lines):
    """Checks one entry's lines against the manifest. Returns (lines to print, problems)."""
    sha = entry["sha256"]
    pages = expected_pages(entry)
    expected_status = entry.get("expected_status", "ok")
    problems = []
    by_page = collections.OrderedDict()
    document = []
    for line in lines:
        fields = line.split("\t")
        file_sha, page, status = fields[0], fields[1], fields[7]
        synthesized = status.startswith(("error:crash", "error:timeout")) and file_sha == "-"
        if file_sha != sha and not synthesized:
            problems.append(f"input hash mismatch on page {page}: line has {file_sha}, manifest has {sha}")
            continue
        if synthesized:
            line = "\t".join([sha, *fields[1:]])
        if page == "-":
            document.append(line)
        elif page.isdigit() and int(page) in pages:
            if int(page) in by_page:
                problems.append(f"duplicate line for page {page}")
            else:
                by_page[int(page)] = line
        else:
            problems.append(f"unexpected extra line for page {page}")
    out = []
    if document:
        if len(document) > 1:
            problems.append(f"{len(document)} document lines, expected at most one")
        if by_page:
            problems.append("a document line and page lines for the same entry")
        out.append(document[0])
        statuses = [document[0].split("\t")[7]]
    else:
        statuses = []
        for page in pages:
            if page in by_page:
                out.append(by_page[page])
            else:
                problems.append(f"missing page {page}")
                out.append(error_line(sha, page, "missing_page"))
            statuses.append(out[-1].split("\t")[7])
    for status in sorted(set(statuses)):
        if status != expected_status and status != "error:missing_page":
            problems.append(f"status {status}, expected {expected_status}")
    return out, problems


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--engine", required=True)
    parser.add_argument("--manifest", default=DEFAULT_MANIFEST)
    parser.add_argument("--cache", default=DEFAULT_CACHE)
    parser.add_argument("--px", default="256,1024,4096")
    parser.add_argument("--only", default="", help="comma-separated entry ids")
    parser.add_argument("--timeout", type=float, default=120.0, help="seconds per page")
    args = parser.parse_args()

    with open(args.manifest, encoding="utf-8") as handle:
        manifest = json.load(handle)
    manifest_dir = os.path.dirname(os.path.abspath(args.manifest))
    command = engine_command(args.engine)
    only = {name for name in args.only.split(",") if name}
    status = collections.Counter()
    problems = []
    count = 0
    out = sys.stdout
    for px in [int(value) for value in args.px.split(",")]:
        for entry in manifest["entries"]:
            if only and entry["id"] not in only:
                continue
            path = entry_path(entry, manifest_dir, args.cache)
            first, last = entry["pages"]["first"], entry["pages"]["last"]
            if not os.path.isfile(path):
                raw = [error_line(entry["sha256"], page, "missing_file") for page in range(first, last + 1)]
                found = []
            else:
                raw, found = run_pages(command, path, px, first, last, args.timeout)
            lines, checked = validate(entry, raw)
            found = found + checked
            problems.extend(f"px {px} {entry['id']}: {problem}" for problem in found)
            for line in lines:
                out.write(f"{px}\t{entry['id']}\t{line}\n")
                status[line.rsplit("\t", 1)[1]] += 1
                count += 1
            out.flush()
    sys.stderr.write(f"lines: {count}\n")
    for name, number in sorted(status.items()):
        sys.stderr.write(f"  {name}: {number}\n")
    for problem in problems:
        sys.stderr.write(f"PROBLEM {problem}\n")
    sys.stderr.write(f"problems: {len(problems)}\n")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
