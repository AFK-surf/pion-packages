#!/usr/bin/env python3
"""Every released package must type-check with the compiler CI pins (zero dependencies, Python 3.8+).

A package takes its path dependencies from its own release commit. So when a new compiler rejects old
code, a fix in one package (say `flate`) does not reach the packages released before it (`zip`): their
newest tags still bring the old `flate`, and a downstream build fails although `main` is clean. Those
packages need a release of their own, even with no change in their sources.

For every `index/<name>.toml`, this script takes the package and its path dependencies from the tag the
index names and runs `pionc check` on them. A tag that does not exist yet (released by the change being
checked) is read from HEAD, so commit first. Run it when `PION_REV` changes, before the pull request
and again after tagging:

    git fetch origin --tags
    PIONC=/path/to/pionc python3 scripts/check_released_tags.py            # all packages
    PIONC=/path/to/pionc python3 scripts/check_released_tags.py zip dtls   # some packages
"""
import concurrent.futures
import json
import os
import posixpath
import re
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PIONC = os.environ.get("PIONC", "pionc")


def git(*args):
    return subprocess.run(["git", "-C", ROOT, *args], stdout=subprocess.PIPE, stderr=subprocess.PIPE)


def read(rev, path):
    out = git("show", f"{rev}:{path}")
    if out.returncode != 0:
        raise RuntimeError(out.stderr.decode().strip())
    return out.stdout.decode()


def path_deps(manifest):
    """Paths in `[dependencies]` (not `[dev-dependencies]`, which a downstream does not build)."""
    section = re.search(r"^\[dependencies\]\n(.*?)(?=^\[|\Z)", manifest, re.M | re.S)
    return re.findall(r'\bpath\s*=\s*"([^"]+)"', section[1]) if section else []


def closure(rev, subdir):
    found, queue = {subdir}, [subdir]
    while queue:
        at = queue.pop()
        for dep in path_deps(read(rev, at + "/pion.toml")):
            dep = posixpath.normpath(posixpath.join(at, dep))
            if dep not in found:
                found.add(dep)
                queue.append(dep)
    return sorted(found)


def check(name, tmp):
    """`(name, where it was read from, "" or what is wrong)`."""
    index = read("HEAD", f"index/{name}.toml")
    tag = re.search(r'^(?:tag|rev)\s*=\s*"([^"]+)"', index, re.M)[1]
    subdir = re.search(r'^subdir\s*=\s*"([^"]+)"', index, re.M)[1]
    released = git("rev-parse", "-q", "--verify", tag + "^{commit}").returncode == 0
    rev, where = (tag, tag) if released else ("HEAD", f"HEAD ({tag} does not exist yet)")
    try:
        archive = git("archive", rev, *closure(rev, subdir))
        if archive.returncode != 0:
            return name, where, archive.stderr.decode().strip()
        root = os.path.join(tmp, name)
        os.mkdir(root)
        subprocess.run(["tar", "-x", "-C", root], input=archive.stdout, check=True)
        run = subprocess.run(
            [PIONC, "check", "--json", os.path.join(root, subdir)],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=300,
        )
    except (RuntimeError, subprocess.SubprocessError) as error:
        return name, where, str(error)
    try:
        report = json.loads(run.stdout.decode().strip().splitlines()[-1])
    except (IndexError, ValueError):
        return name, where, (run.stdout + run.stderr).decode()[-400:] or f"exit code {run.returncode}"
    if report.get("ok") is True and run.returncode == 0:
        return name, where, ""
    codes = {}
    for item in report.get("diagnostics", []):
        code = item.get("code", "?")
        codes[code] = codes.get(code, 0) + 1
    return name, where, ", ".join(f"{code} x{n}" for code, n in sorted(codes.items())) or "not ok"


def main(names):
    names = names or sorted(f[:-5] for f in os.listdir(os.path.join(ROOT, "index")) if f.endswith(".toml"))
    failed, unreleased = 0, []
    with tempfile.TemporaryDirectory() as tmp, concurrent.futures.ThreadPoolExecutor(6) as pool:
        for name, where, problem in pool.map(lambda n: check(n, tmp), names):
            if where.startswith("HEAD"):
                unreleased.append(name)
            if problem:
                failed += 1
                print(f"FAIL {name} at {where}: {problem}", flush=True)
    print(f"checked: {len(names)}, read from HEAD (tag not created yet): {', '.join(unreleased) or 'none'}, "
          f"failures: {failed}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
