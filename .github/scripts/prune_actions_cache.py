"""Prune repository Actions caches using GitHub's REST API."""

import argparse
from collections import defaultdict
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
import json
import os
import re
import sys
import time
from urllib.error import HTTPError
from urllib.parse import urlencode
from urllib.request import Request, urlopen


STALE_AFTER = timedelta(hours=72)
HASH = r"[0-9a-f]{16}"
PLATFORM = r"(?:linux|darwin|win32)-(?:x64|arm64)"
RUNNER = r"(?:Linux|macOS|Windows)-(?:X64|ARM64)"
CAS_KEY = re.compile(
    rf"(pion-packages-cas-.+-{PLATFORM})-[a-z0-9_.]{{1,40}}-({HASH})-"
    rf"(?:none|{HASH})-\d{{4}}-\d{{2}}-\d{{2}}(?:-h(?:[01]\d|2[0-3]))?"
)
FAMILY_KEYS = [
    re.compile(pattern) for pattern in (
        rf"(pion-packages-git-{PLATFORM})-(?:none|{HASH})",
        rf"(pionc-{RUNNER})-[0-9a-f]{{40}}-(v\d+)",
        rf"(quic-interop-go(?:-v2)?-{RUNNER})-[0-9a-f]{{64}}",
        rf"(proofs-packages-v[45]-{RUNNER})-[0-9a-f]{{40}}-[0-9a-f]{{64}}",
        rf"(proofs-(?:sqlite-)?lake-v1-{RUNNER})-[0-9a-f]{{40}}-[A-Za-z0-9._-]+-[0-9a-f]{{40}}-\d+-\d+",
        r"((?:ucd-16\.0\.0|pinyin-data|tzdb-data))-[0-9a-f]{64}",
    )
]


@dataclass(frozen=True)
class Cache:
    id: int
    key: str
    ref: str
    version: str
    size: int
    created: datetime
    accessed: datetime

    @property
    def last_activity(self):
        return max(self.created, self.accessed)

    @classmethod
    def from_json(cls, item):
        return cls(
            item["id"], item["key"], item["ref"], item["version"], item["size_in_bytes"],
            datetime.fromisoformat(item["created_at"].replace("Z", "+00:00")),
            datetime.fromisoformat(item["last_accessed_at"].replace("Z", "+00:00")),
        )


def family(key):
    # setup-pion CAS keys vary by toolchain, lock state and time bucket.
    # Keep the slot, platform and compiler ABI separate.
    for pattern in (CAS_KEY, *FAMILY_KEYS):
        match = pattern.fullmatch(key)
        if match:
            return match.groups()
    return (key,)


def plan(caches, branches, default_ref, now, min_age_hours, keep_per_family):
    cutoff = now - timedelta(hours=min_age_hours)
    stale_cutoff = now - STALE_AFTER
    families = defaultdict(list)
    for entry in caches:
        families[entry.ref, entry.version, family(entry.key)].append(entry)

    candidates = []
    for (ref, _, _), entries in families.items():
        orphan = ref.startswith("refs/heads/") and ref not in branches and ref != default_ref
        active = any(entry.last_activity >= stale_cutoff for entry in entries)
        newest_first = sorted(entries, key=lambda entry: (entry.created, entry.id), reverse=True)
        for generation, entry in enumerate(newest_first):
            if entry.last_activity >= cutoff:
                continue
            if orphan:
                reason = "deleted branch"
            # Keep one warm fallback for low-frequency default-branch jobs.
            elif ref == default_ref and generation == 0 and not entry.key.startswith("pion-packages-cas-"):
                continue
            elif generation < keep_per_family and active:
                continue
            elif entry.last_activity < stale_cutoff:
                reason = "inactive for more than 72 hours"
            else:
                reason = "superseded generation"
            candidates.append((entry, reason))
    return sorted(candidates, key=lambda item: (item[0].last_activity, item[0].id))


class GitHub:
    def __init__(self, token, repository):
        if not re.fullmatch(r"[\w.-]+/[\w.-]+", repository):
            raise ValueError("GITHUB_REPOSITORY must be owner/repo")
        api_url = os.environ.get("GITHUB_API_URL", "https://api.github.com")
        self.url = f"{api_url.rstrip('/')}/repos/{repository}"
        self.headers = {
            "Accept": "application/vnd.github+json",
            "Authorization": f"Bearer {token}",
            "X-GitHub-Api-Version": "2022-11-28",
        }
        self.last_delete = 0.0

    def request(self, path, method="GET"):
        with urlopen(Request(self.url + path, headers=self.headers, method=method), timeout=10) as response:
            if method == "GET":
                return json.load(response)
            if response.status != 204:
                raise ValueError(f"DELETE {path} returned unexpected status {response.status}")
            return None

    def pages(self, path, field=None, **filters):
        page = 1
        while True:
            query = urlencode(dict(filters, per_page=100, page=page))
            data = self.request(f"{path}?{query}")
            entries = data[field] if field else data
            yield from entries
            if len(entries) < 100:
                return
            page += 1

    def caches(self, **filters):
        entries = self.pages("/actions/caches", "actions_caches", sort="created_at",
                             direction="asc", **filters)
        return list({item["id"]: Cache.from_json(item) for item in entries}.values())

    def branch_refs(self):
        return {f"refs/heads/{branch['name']}" for branch in self.pages("/branches")}

    def refresh(self, entry):
        return next((current for current in self.caches(ref=entry.ref, key=entry.key)
                     if current.id == entry.id), None)

    def delete(self, cache_id):
        # Each GET + DELETE pair normally costs six secondary rate-limit points.
        # Space write starts 450 ms apart, including time already spent on requests.
        delay = self.last_delete + 0.45 - time.monotonic()
        if delay > 0:
            time.sleep(delay)
        self.last_delete = time.monotonic()
        self.request(f"/actions/caches/{cache_id}", method="DELETE")


def positive_int(value):
    number = int(value)
    if number <= 0:
        raise argparse.ArgumentTypeError("must be a positive integer")
    return number


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dry-run", action="store_true", help="list candidates without deleting")
    parser.add_argument("--max-deletes", type=positive_int, default=90)
    parser.add_argument("--min-age-hours", type=positive_int, default=24)
    parser.add_argument("--keep-per-family", type=positive_int, default=2)
    parser.add_argument("--default-branch", default="main")
    args = parser.parse_args(argv)

    try:
        api = GitHub(os.environ["GITHUB_TOKEN"], os.environ["GITHUB_REPOSITORY"])
        caches = api.caches()
        branch_refs = api.branch_refs()
        default_ref = f"refs/heads/{args.default_branch}"
        if default_ref not in branch_refs:
            raise ValueError(f"Default branch {default_ref!r} is missing from the branch inventory")
        now = datetime.now(timezone.utc)
        candidates = plan(caches, branch_refs, default_ref, now, args.min_age_hours, args.keep_per_family)
    except (KeyError, OSError, ValueError, OverflowError) as error:
        print(f"Cache planning failed before deletion: {error}", file=sys.stderr)
        return 1

    selected = candidates[:args.max_deletes]
    print(f"Cache plan: total={len(caches)} eligible={len(candidates)} planned={len(selected)} "
          f"planned_bytes={sum(entry.size for entry, _ in selected)} dry_run={args.dry_run}", flush=True)
    deleted = deleted_bytes = skipped = failed = 0
    for entry, reason in selected:
        label = f"id={entry.id} ref={entry.ref!r} key={entry.key!r} bytes={entry.size}"
        if args.dry_run:
            print(f"Would delete {label} ({reason})")
            continue

        try:
            latest = api.refresh(entry)
            if latest is None or latest.last_activity >= now - timedelta(hours=args.min_age_hours):
                print(f"Skipped {label} (gone or recently active)", flush=True)
                skipped += 1
                continue
            try:
                api.delete(entry.id)
            except HTTPError as error:
                # A 404 can also hide a permission error. Confirm the ID disappeared.
                if error.code != 404 or api.refresh(entry) is not None:
                    raise
                print(f"Skipped {label} (already gone)", flush=True)
                skipped += 1
                continue
        except (KeyError, OSError, ValueError) as error:
            print(f"Cache refresh or deletion failed for {label}: {error}", file=sys.stderr)
            failed += 1
            break

        deleted += 1
        deleted_bytes += entry.size
        print(f"Deleted {label} ({reason})", flush=True)

    print(f"Cache result: deleted={deleted} deleted_bytes={deleted_bytes} skipped={skipped} "
          f"failed={failed} unattempted={0 if args.dry_run else len(selected) - deleted - skipped - failed}")
    return int(failed != 0)


if __name__ == "__main__":
    sys.exit(main())
