#!/usr/bin/env python3
"""RT-zstd bounds check of the sequence loop's wide reads: in an isolated copy of packages/zstd every read of the
sequences bitstream is checked against its buffer, before it happens. The package's tests must pass there, and must
hit the check once `with_seq_margin` no longer adds bytes before a stream near the start of the input.
usage: reads.py <pkg_dir> <work_dir>"""
import json
import os
import re
import shutil
import subprocess
import sys

PKG, WORK = sys.argv[1], sys.argv[2]
SRC = "src/decode.pion"
MARK = "bitstream read outside its buffer"
CHECKED = '''
fn peek_checked(src : Bytes, s_start : Int, used : Int64) -> UInt64 {
  let at = (s_start - 8).to_int64() - (used >> 3)
  if at < 0L || at + 8L > src.length().to_int64() {
    panic("%s at " + at.to_string())
  }
  src.read_u64_le(at.to_int()) << (used.to_int() & 7)
}
''' % MARK
GUARD = "  if s_start >= seq_margin || s_end <= s_start {\n"


def run(name, guard):
    d = os.path.join(WORK, name)
    shutil.rmtree(d, ignore_errors=True)
    shutil.copytree(PKG, d, ignore=shutil.ignore_patterns("audit", "bench", "wasm_smoke", "rust", "*.md", "__pycache__"))
    p = os.path.join(d, SRC)
    s = open(p).read()
    s, reads = re.subn(r"(?<!fn )\bpeek\(ep, ", "peek_checked(src, s_start, ", s)
    if reads < 5 or s.count(GUARD) != 1:
        sys.exit("  source changed: %d reads, %d guards" % (reads, s.count(GUARD)))
    s += CHECKED
    if not guard:
        s = s.replace(GUARD, "  if true {\n")
    open(p, "w").write(s)
    pionc = os.environ.get("PIONC", "pionc")
    r = subprocess.run([pionc, "test", "--json", "--release", d], capture_output=True, text=True)
    shutil.rmtree(d, ignore_errors=True)
    try:
        tests = json.loads(r.stdout)["tests"]
    except (ValueError, KeyError):
        sys.exit("  %s: build failed: %s" % (name, (r.stdout + r.stderr)[-400:]))
    failed = [t for t in tests if not t["ok"]]
    stray = [t for t in failed if MARK in t.get("output", "")]
    print("  %-28s %d tests, %d failed, %d of them on a read outside the buffer"
          % (name, len(tests), len(failed), len(stray)))
    return len(tests), len(failed), len(stray)


total, failed, _ = run("checked", True)
_, _, stray = run("checked-without-margin", False)
ok = total > 0 and failed == 0 and stray > 0
print("  reads: " + ("every read stays inside its buffer, and the missing margin is caught" if ok else "FAIL"))
sys.exit(0 if ok else 1)
