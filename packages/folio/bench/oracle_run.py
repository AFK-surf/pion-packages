#!/usr/bin/env python3
"""Runs a Folio oracle engine over the corpus manifest and prints per-page hash lines.

    oracle_run.py --engine native:/path/to/folio-rust-oracle --px 256,1024,4096 > listing.tsv
    oracle_run.py --engine wasm:/path/to/pdf-worker.wasm --px 1024 > listing.tsv
    oracle_run.py --engine cmd:/path/to/any-engine > listing.tsv      # same arguments as the native CLI

stdout: `px <TAB> id <TAB> <engine line>`, in manifest order.

What a complete listing is. The manifest defines the expected lines exactly
(see expected.py, the validation path shared by all drivers): for every
requested size and every entry, one `ok` line per page of
`pages.first..pages.last`; or, only when the manifest declares a whole-document
error with `expected_status` (the password-protected entry: the worker ABI has
no password field), exactly one document line with `-` in the page column and
that status. A document line is accepted in no other case, whatever it says.
Each line must carry the SHA-256 of the manifest entry in its first column, so
a run on the wrong bytes cannot pass.

The exit status is 0 only if expected and actual lines are the same set with
the expected statuses. It is 1 when
  * a page is missing (listed as `error:missing_page`, or as what the driver saw
    happen to it: `error:crash:*`, `error:timeout`, `error:missing_file`),
  * a line is repeated, belongs to no expected page, or is malformed,
  * a line was produced from other bytes than the manifest's,
  * a status differs from the expected one; that includes an engine printing
    one of the driver's own statuses, and a document line where pages are due,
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
sys.path.insert(0, HERE)
import expected  # noqa: E402

DEFAULT_MANIFEST = os.path.join(HERE, "corpus", "manifest.json")
DEFAULT_CACHE = os.environ.get("FOLIO_CORPUS_DIR") or os.path.expanduser("~/.cache/folio-corpus")


def engine_command(spec):
    kind, _, path = spec.partition(":")
    expected.engine_kind(spec)
    if kind == "wasm":
        node = os.environ.get("NODE", "node")
        return [node, os.path.join(HERE, "rust-oracle", "run_wasm.mjs"), path]
    return [path]


def entry_path(entry, manifest_dir, cache):
    if entry["source"]["kind"] == "selfmade":
        return os.path.join(manifest_dir, entry["source"]["path"])
    return os.path.join(cache, "sha256", entry["sha256"])


def error_line(sha, page, category):
    return f"{sha}\t{page}\t0\t0\t-\t-\t-\terror:{category}"


def run_pages(command, entry, path, px, timeout_per_page):
    """Runs the engine over the entry's page range. Returns (stdout text, failures, problems).

    After a crash, a non-zero exit or a timeout the first page without a line is
    recorded in `failures` ({page: what happened}) and the engine is started again
    after it. A failure that cannot be pinned on a page is returned as a problem."""
    first, last = entry["pages"]["first"], entry["pages"]["last"]
    text, failures, problems = "", {}, []
    current = first
    while current <= last:
        argv = [*command, "--px", str(px), "--pages", f"{current}-{last}", path]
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
        out = out.decode("utf-8", "replace")
        text += out
        if failure is None:
            break
        # The engine flushes one line per finished page: the first page without a line is the one that failed.
        done, _ = expected.parse_page_lines(out, entry["sha256"])
        failed = next((page for page in range(current, last + 1) if page not in done), None)
        if expected.DOCUMENT in done or failed is None:
            problems.append(f"engine failed ({failure}) although it reported "
                            + ("the whole document" if expected.DOCUMENT in done else "every page"))
            break
        failures[failed] = failure
        current = failed + 1
    return text, failures, problems


def listing(entry, text, failures=None, run_problems=()):
    """The one place where an entry's output becomes listing lines: parse into a keyed table, compare
    exactly with the manifest. Returns (the expected keys' lines in order, problems)."""
    failures = failures or {}
    lines, problems = expected.parse_page_lines(text, entry["sha256"])
    wanted = expected.expected_statuses(entry)
    for problem in expected.check_statuses(entry, lines):
        page = next((key for key in failures if problem == f"missing page {key}"), None)
        if page is None:
            problems.append(problem)
        else:  # say what the driver saw happen instead of the bare absence
            problems.append(f"page {page}: status error:{failures[page]}, expected {wanted[page]}")
    out = [lines[key] if key in lines else error_line(entry["sha256"], key, failures.get(key, "missing_page"))
           for key in wanted]
    return out, problems + list(run_problems)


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
    only = {name for name in args.only.split(",") if name}
    try:
        command = engine_command(args.engine)
        sizes = expected.plan_sizes(args.px)
        expected.check_manifest(manifest, only)
    except ValueError as error:
        sys.stderr.write(f"oracle_run: {error}\n")
        return 2
    status = collections.Counter()
    problems = []
    count = 0
    out = sys.stdout
    for px in sizes:
        for entry in manifest["entries"]:
            if only and entry["id"] not in only:
                continue
            path = entry_path(entry, manifest_dir, args.cache)
            if not os.path.isfile(path):
                wanted = expected.expected_statuses(entry)
                lines, found = listing(entry, "", {key: "missing_file" for key in wanted})
            else:
                text, failures, run_problems = run_pages(command, entry, path, px, args.timeout)
                lines, found = listing(entry, text, failures, run_problems)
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
