"""Shared helpers of the bench driver tests: a temporary manifest and fake engines."""
import hashlib
import json
import os
import shutil
import stat
import subprocess
import sys

sys.dont_write_bytecode = True
TESTS = os.path.dirname(os.path.abspath(__file__))
BENCH = os.path.dirname(TESTS)
SELFMADE = os.path.join(BENCH, "corpus", "selfmade")


def make_manifest(tmp, entries):
    """entries: [(id, selfmade file name, first, last, expected_status or None)] -> manifest path."""
    os.makedirs(os.path.join(tmp, "selfmade"), exist_ok=True)
    out = []
    for ident, name, first, last, expected in entries:
        shutil.copy(os.path.join(SELFMADE, name), os.path.join(tmp, "selfmade", name))
        with open(os.path.join(SELFMADE, name), "rb") as handle:
            data = handle.read()
        entry = {"id": ident, "bucket": "test", "source": {"kind": "selfmade", "path": f"selfmade/{name}"},
                 "sha256": hashlib.sha256(data).hexdigest(), "bytes": len(data),
                 "pages": {"first": first, "last": last}}
        if expected:
            entry["expected_status"] = expected
        out.append(entry)
    path = os.path.join(tmp, "manifest.json")
    with open(path, "w", encoding="utf-8") as handle:
        json.dump({"schema": 1, "entries": out}, handle)
    return path


def fake_engine(tmp, mode):
    """An executable that behaves like fake_engine.py in the given mode; returns `cmd:<path>`."""
    path = os.path.join(tmp, f"engine-{mode}.sh")
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(f'#!/bin/sh\nFAKE_MODE={mode} exec "{sys.executable}" -B "{TESTS}/fake_engine.py" "$@"\n')
    os.chmod(path, os.stat(path).st_mode | stat.S_IXUSR)
    return "cmd:" + path


def run(script, *args):
    """Runs a bench script; returns (exit status, stdout, stderr)."""
    proc = subprocess.run([sys.executable, "-B", os.path.join(BENCH, script), *args],
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    return proc.returncode, proc.stdout, proc.stderr
