#!/usr/bin/env python3
"""Fetches the Folio corpus into a content-addressed cache outside the repository.

    fetch.py [--manifest manifest.json] [--cache DIR] [--mirror BASE] [--offline]

Every entry is stored as `<cache>/sha256/<hash>`; the cache defaults to
`$FOLIO_CORPUS_DIR`, else `~/.cache/folio-corpus`. Each file is checked against
the SHA-256 and byte size in the manifest on every run: a download that does
not match is discarded and reported, never kept. Self-made entries live in the
repository and are only verified. Missing or mismatching items are failures
(exit status 1). `--mirror BASE` (or `$FOLIO_CORPUS_MIRROR`) is tried first as
`BASE/sha256/<hash>`; a mirror is only trusted through the same hash check.
When fetching from a private GitHub mirror (`github.com` /
`raw.githubusercontent.com`), `FOLIO_CORPUS_TOKEN`, `GITHUB_TOKEN`, `GH_TOKEN`,
or `gh auth token` is sent as a Bearer token to the mirror request only.
Zero dependencies (Python 3.8+).
"""
import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import urllib.parse
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
USER_AGENT = "folio-corpus-fetch/0.1"
GITHUB_MIRROR_HOSTS = {"github.com", "raw.githubusercontent.com", "api.github.com"}


def sha256_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def matches(path, entry):
    return (os.path.isfile(path) and os.path.getsize(path) == entry["bytes"]
            and sha256_file(path) == entry["sha256"])


def mirror_token(mirror_url):
    token = os.environ.get("FOLIO_CORPUS_TOKEN", "").strip()
    if token:
        return token
    host = urllib.parse.urlparse(mirror_url).hostname or ""
    if host not in GITHUB_MIRROR_HOSTS:
        return ""
    for name in ("GITHUB_TOKEN", "GH_TOKEN"):
        value = os.environ.get(name, "").strip()
        if value:
            return value
    if shutil.which("gh"):
        try:
            proc = subprocess.run(["gh", "auth", "token"], stdout=subprocess.PIPE,
                                  stderr=subprocess.DEVNULL, text=True, timeout=5)
            if proc.returncode == 0 and proc.stdout.strip():
                return proc.stdout.strip()
        except Exception:  # noqa: BLE001 - optional gh fallback
            pass
    return ""


def download(url, dest, entry, headers=None):
    partial = dest + ".part"
    req_headers = {"User-Agent": USER_AGENT}
    if headers:
        req_headers.update(headers)
    request = urllib.request.Request(url, headers=req_headers)
    try:
        with urllib.request.urlopen(request, timeout=120) as response, open(partial, "wb") as out:
            while True:
                chunk = response.read(1 << 16)
                if not chunk:
                    break
                out.write(chunk)
                if out.tell() > entry["bytes"]:
                    raise ValueError("larger than the manifest size")
        if not matches(partial, entry):
            raise ValueError(f"sha256 mismatch (got {sha256_file(partial)})")
        os.replace(partial, dest)
        return None
    except Exception as error:  # noqa: BLE001 - every failure is reported per entry
        if os.path.exists(partial):
            os.remove(partial)
        return f"{url}: {error}"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--manifest", default=os.path.join(HERE, "manifest.json"))
    parser.add_argument("--cache", default=os.environ.get("FOLIO_CORPUS_DIR")
                        or os.path.expanduser("~/.cache/folio-corpus"))
    parser.add_argument("--mirror", default=os.environ.get("FOLIO_CORPUS_MIRROR", ""))
    parser.add_argument("--offline", action="store_true", help="verify only, download nothing")
    parser.add_argument("--mirror-only", action="store_true",
                        help="do not fall back to upstream URLs if the mirror fails")
    args = parser.parse_args()

    with open(args.manifest, encoding="utf-8") as handle:
        manifest = json.load(handle)
    manifest_dir = os.path.dirname(os.path.abspath(args.manifest))
    store = os.path.join(args.cache, "sha256")
    os.makedirs(store, exist_ok=True)
    token = mirror_token(args.mirror) if args.mirror else ""
    counts = {"ok": 0, "fetched": 0, "failed": 0}
    for entry in manifest["entries"]:
        source = entry["source"]
        if source["kind"] == "selfmade":
            good = matches(os.path.join(manifest_dir, source["path"]), entry)
            counts["ok" if good else "failed"] += 1
            if not good:
                print(f"FAIL {entry['id']}: in-repo file does not match the manifest")
            continue
        dest = os.path.join(store, entry["sha256"])
        if matches(dest, entry):
            counts["ok"] += 1
            continue
        if os.path.exists(dest):
            os.remove(dest)  # a corrupt cache file is never used
        if args.offline:
            counts["failed"] += 1
            print(f"FAIL {entry['id']}: missing from the cache (offline)")
            continue
        attempts = []
        if args.mirror:
            mirror_headers = {"Authorization": f"Bearer {token}"} if token else None
            attempts.append((args.mirror.rstrip("/") + "/sha256/" + entry["sha256"], mirror_headers))
        if not args.mirror_only:
            attempts.append((source["url"], None))
        errors = []
        for url, req_headers in attempts:
            error = download(url, dest, entry, headers=req_headers)
            if error is None:
                break
            errors.append(error)
        if matches(dest, entry):
            counts["fetched"] += 1
            print(f"fetched {entry['id']} ({entry['bytes']} bytes)")
        else:
            counts["failed"] += 1
            print(f"FAIL {entry['id']}: " + "; ".join(errors))
    print(f"cache: {store}")
    print(f"ok={counts['ok']} fetched={counts['fetched']} failed={counts['failed']} "
          f"of {len(manifest['entries'])}")
    return 1 if counts["failed"] else 0


if __name__ == "__main__":
    sys.exit(main())
