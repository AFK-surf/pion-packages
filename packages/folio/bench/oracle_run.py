#!/usr/bin/env python3
"""Runs a Folio oracle engine over the corpus manifest and prints per-page hash lines.

    oracle_run.py --engine native:/path/to/folio-rust-oracle --px 256,1024,4096 > listing.tsv
    oracle_run.py --engine wasm:/path/to/pdf-worker.wasm --px 1024 > listing.tsv

stdout: `px <TAB> id <TAB> <engine line>` for every requested page, in manifest
order; byte-stable for a deterministic engine. Nothing is skipped silently: a
missing file, a crash or a timeout becomes an `error:<category>` line for the
page it hit, and the run continues with the next page. A summary with the
error categories goes to stderr. Zero dependencies (Python 3.8+).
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


def engine_command(spec):
    kind, _, path = spec.partition(":")
    if kind == "native":
        return [path]
    if kind == "wasm":
        node = os.environ.get("NODE", "node")
        return [node, os.path.join(HERE, "rust-oracle", "run_wasm.mjs"), path]
    raise SystemExit(f"unknown engine {spec!r}: use native:<binary> or wasm:<file.wasm>")


def entry_path(entry, manifest_dir, cache):
    if entry["source"]["kind"] == "selfmade":
        return os.path.join(manifest_dir, entry["source"]["path"])
    return os.path.join(cache, "sha256", entry["sha256"])


def run_pages(command, path, px, first, last, timeout_per_page, extra=()):
    """Returns the engine's stdout lines for pages first..last, restarting after a crash or timeout."""
    lines = []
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
        got = [line for line in out.decode("utf-8", "replace").split("\n") if line.count("\t") == 7]
        lines.extend(got)
        if failure is None:
            break
        # The engine flushes one line per finished page: the first missing page is the one that failed.
        done = [int(line.split("\t")[1]) for line in got if line.split("\t")[1].isdigit()]
        failed = (done[-1] + 1) if done else current
        file_sha = got[0].split("\t")[0] if got else "-"
        lines.append(f"{file_sha}\t{failed}\t0\t0\t-\t-\t-\terror:{failure}")
        current = failed + 1
    return lines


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
    pages = 0
    out = sys.stdout
    for px in [int(value) for value in args.px.split(",")]:
        for entry in manifest["entries"]:
            if only and entry["id"] not in only:
                continue
            path = entry_path(entry, manifest_dir, args.cache)
            first, last = entry["pages"]["first"], entry["pages"]["last"]
            if not os.path.isfile(path):
                lines = [f"{entry['sha256']}\t{page}\t0\t0\t-\t-\t-\terror:missing_file"
                         for page in range(first, last + 1)]
            else:
                lines = run_pages(command, path, px, first, last, args.timeout)
            for line in lines:
                out.write(f"{px}\t{entry['id']}\t{line}\n")
                status[line.rsplit("\t", 1)[1]] += 1
                pages += 1
            out.flush()
    sys.stderr.write(f"pages: {pages}\n")
    for name, count in sorted(status.items()):
        sys.stderr.write(f"  {name}: {count}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
