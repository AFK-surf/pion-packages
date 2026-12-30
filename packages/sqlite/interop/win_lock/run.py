#!/usr/bin/env python3
"""Two-process byte-range lock mutual exclusion and force-kill release test."""
import argparse
import os
import pathlib
import subprocess
import tempfile
import time


def run_cmd(*args):
    proc = subprocess.run(args, capture_output=True, text=True, timeout=15)
    assert proc.returncode == 0, f"command failed ({proc.returncode}): {args}\nstdout={proc.stdout!r}\nstderr={proc.stderr!r}"
    return proc.stdout.strip()


def wait_file(path, proc, label, timeout_s=10.0):
    deadline = time.monotonic() + timeout_s
    while not path.exists():
        if proc.poll() is not None:
            out, err = proc.communicate(timeout=5)
            raise AssertionError(f"{label}: holder exited early ({proc.returncode}): out={out!r} err={err!r}")
        if time.monotonic() >= deadline:
            raise AssertionError(f"{label}: holder did not signal ready within {timeout_s}s")
        time.sleep(0.01)


def test_range_exclusive_and_kill(exe, directory):
    lock_file = str(directory / "range-excl.lock")
    ready = directory / "range-excl.ready"
    release = directory / "range-excl.release"
    holder = subprocess.Popen(
        [exe, "hold-range", lock_file, "excl", "120", "1", str(ready), str(release)],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    try:
        wait_file(ready, holder, "range-excl")
        assert run_cmd(exe, "probe-range", lock_file, "excl", "120", "1") == "BUSY"
        assert run_cmd(exe, "probe-range", lock_file, "shared", "120", "1") == "BUSY"
        assert run_cmd(exe, "probe-range", lock_file, "excl", "121", "1") == "ACQUIRED"
        t0 = time.monotonic()
        holder.kill()
        holder.wait(timeout=10)
        got = run_cmd(exe, "probe-range", lock_file, "excl", "120", "1")
        elapsed_ms = (time.monotonic() - t0) * 1000.0
        assert got == "ACQUIRED", f"range-excl: lock not released immediately after kill: {got!r}"
        print(f"PASS range-excl: mutual exclusion verified; immediate re-acquire after kill in {elapsed_ms:.1f} ms", flush=True)
    finally:
        if holder.poll() is None:
            holder.kill()
            holder.wait()


def test_range_shared_and_kill(exe, directory):
    lock_file = str(directory / "range-shared.lock")
    ready = directory / "range-shared.ready"
    release = directory / "range-shared.release"
    holder = subprocess.Popen(
        [exe, "hold-range", lock_file, "shared", "128", "1", str(ready), str(release)],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    try:
        wait_file(ready, holder, "range-shared")
        assert run_cmd(exe, "probe-range", lock_file, "shared", "128", "1") == "ACQUIRED"
        assert run_cmd(exe, "probe-range", lock_file, "excl", "128", "1") == "BUSY"
        t0 = time.monotonic()
        holder.kill()
        holder.wait(timeout=10)
        got = run_cmd(exe, "probe-range", lock_file, "excl", "128", "1")
        elapsed_ms = (time.monotonic() - t0) * 1000.0
        assert got == "ACQUIRED", f"range-shared: lock not released immediately after kill: {got!r}"
        print(f"PASS range-shared: shared-vs-shared & shared-vs-excl verified; immediate re-acquire after kill in {elapsed_ms:.1f} ms", flush=True)
    finally:
        if holder.poll() is None:
            holder.kill()
            holder.wait()


def test_db_write_lock_and_kill(exe, directory, journal_mode, new_val):
    tag = f"db-{journal_mode.lower()}"
    db_file = str(directory / f"{tag}.db")
    ready = directory / f"{tag}.ready"
    release = directory / f"{tag}.release"
    assert run_cmd(exe, "db-init", db_file, journal_mode) == "OK"
    holder = subprocess.Popen(
        [exe, "db-hold-write", db_file, str(ready), str(release)],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    try:
        wait_file(ready, holder, tag)
        assert run_cmd(exe, "db-try-write", db_file, str(new_val)) == "BUSY"
        t0 = time.monotonic()
        holder.kill()
        holder.wait(timeout=10)
        got = run_cmd(exe, "db-try-write", db_file, str(new_val))
        elapsed_ms = (time.monotonic() - t0) * 1000.0
        assert got == "COMMITTED", f"{tag}: peer write failed immediately after holder kill: {got!r}"
        check = run_cmd(exe, "db-check", db_file)
        assert check == f"ok|{new_val}", f"{tag}: post-kill integrity check failed: {check!r}"
        print(f"PASS {tag}: 2-process write exclusion + immediate post-kill recovery ({check}) in {elapsed_ms:.1f} ms", flush=True)
    finally:
        if holder.poll() is None:
            holder.kill()
            holder.wait()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--pionc", default="pionc")
    args = parser.parse_args()

    pkg_dir = pathlib.Path(__file__).resolve().parent
    suffix = ".exe" if os.name == "nt" else ""
    with tempfile.TemporaryDirectory(prefix="sqlite-win-lock-") as tmp:
        tmp_dir = pathlib.Path(tmp)
        exe = str(tmp_dir / f"win_lock{suffix}")
        subprocess.run([args.pionc, "build", "-o", exe, str(pkg_dir)], check=True)
        test_range_exclusive_and_kill(exe, tmp_dir)
        test_range_shared_and_kill(exe, tmp_dir)
        test_db_write_lock_and_kill(exe, tmp_dir, "DELETE", 20)
        test_db_write_lock_and_kill(exe, tmp_dir, "WAL", 30)
    print("ALL 4 two-process lock & force-kill tests passed", flush=True)


if __name__ == "__main__":
    main()
