#!/usr/bin/env python3
"""Benchmark the same SQLite data pages against a libsodium-backed codec."""

import hashlib
import hmac
import os
from pathlib import Path
import shlex
import sqlite3
import struct
import subprocess
import sys
import tempfile


HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
PAGE_SIZE = 4096
RESERVE = 48


def reference(database):
    sys.dont_write_bytecode = True
    sys.path.insert(0, str(HERE.parent / "fixtures"))
    from generate import xchacha

    image = database.read_bytes()
    master = bytes(range(32))
    prk = hmac.digest(bytes([0x80]) + bytes(15), master, "sha256")
    key = hmac.digest(prk, b"PionSqliteAEAD v1/page\1", "sha256")
    header = b"PSAE\1\0\0\0"
    digest = hashlib.sha256()
    for offset in range(PAGE_SIZE, len(image), PAGE_SIZE):
        number = struct.pack(">I", offset // PAGE_SIZE + 1)
        nonce = bytes(20) + number
        aad = header + struct.pack(">IB", PAGE_SIZE, RESERVE) + number
        sealed = xchacha(key, nonce, aad, image[offset:offset + PAGE_SIZE - RESERVE])
        digest.update(sealed[:-16] + header + nonce + sealed[-16:])
    print(digest.hexdigest())


def benchmark():
    with tempfile.TemporaryDirectory(prefix="sqlite-crypto-bench-") as work:
        database = Path(work) / "measured.db"
        binary = str(Path(work) / "sqlite-crypto")
        with sqlite3.connect(database) as conn:
            conn.executescript("""
                PRAGMA page_size=4096;
                CREATE TABLE events(id INTEGER PRIMARY KEY, topic TEXT, detail TEXT);
                WITH RECURSIVE n(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM n WHERE i<50000)
                INSERT INTO events
                SELECT i, printf('topic-%02d', i%97), printf('event %d: %0240d', i, i)
                FROM n;
            """)
        subprocess.run([os.environ.get("PIONC", "pionc"), "build", "--release",
                        "-o", binary, str(HERE)], check=True)
        size = database.stat().st_size
        subprocess.run([
            sys.executable, str(REPO / "scripts" / "bench_compare.py"),
            "--title", "SQLite 4096-byte data-page sealing and SHA-256",
            "--impl", "libsodium=" + shlex.join([sys.executable, __file__, "--reference", str(database)]),
            "--impl", "Pion=" + shlex.join([binary, str(database)]),
            "--warmup", "1", "--rounds", "5",
            "--bytes", str(size - PAGE_SIZE), "--ops", str(size // PAGE_SIZE - 1),
            *sys.argv[1:],
        ], check=True)


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "--reference":
        reference(Path(sys.argv[2]))
    else:
        benchmark()
