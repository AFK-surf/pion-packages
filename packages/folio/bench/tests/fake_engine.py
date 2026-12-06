#!/usr/bin/env python3
"""A stand-in oracle engine for the driver tests: same arguments as the real CLI, crafted output.

The behaviour is chosen with the environment variable FAKE_MODE:
  ok            one `ok` line per requested page
  missing_last  omits the last page and exits 0
  duplicate     prints the first page twice
  extra         prints a line for a page nobody asked for
  wrong_hash    prints lines whose file hash is not the input's
  password      prints one document line `error:open_failed:Decryption`
  abort_second  prints the first page, then aborts (SIGABRT) while "rendering" page 1
  bad_status    page 1 is `error:other`
  exit3         prints every page, then exits with status 3
With `--timing` it prints fixed timing lines to stderr (`--repeat N` adds iterations).
"""
import hashlib
import os
import sys


def main():
    args = sys.argv[1:]
    px, first, last, timing, repeat, path = 0, 0, 0, False, 1, None
    index = 0
    while index < len(args):
        arg = args[index]
        if arg == "--px":
            px = int(args[index + 1]); index += 1
        elif arg == "--pages":
            first, _, end = args[index + 1].partition("-")
            first, last = int(first), int(end or first); index += 1
        elif arg == "--repeat":
            repeat = int(args[index + 1]); index += 1
        elif arg == "--timing":
            timing = True
        else:
            path = arg
        index += 1
    mode = os.environ.get("FAKE_MODE", "ok")
    with open(path, "rb") as handle:
        sha = hashlib.sha256(handle.read()).hexdigest()
    if mode == "wrong_hash":
        sha = hashlib.sha256(b"some other document").hexdigest()

    def line(page, status="ok"):
        if status != "ok":
            return f"{sha}\t{page}\t0\t0\t-\t-\t-\t{status}\n"
        pixels = hashlib.sha256(f"{sha}:{page}:{px}".encode()).hexdigest()
        return f"{sha}\t{page}\t{px}\t{px}\t43480000\t42c80000\t{pixels}\tok\n"

    def emit(text):
        sys.stdout.write(text)
        sys.stdout.flush()

    if timing:
        sys.stderr.write(f"timing\t{sha}\topen\t-\t0\t2000000\n")
    if mode == "password":
        emit(line("-", "error:open_failed:Decryption"))
        return 0
    for page in range(first, last + 1):
        if mode == "missing_last" and page == last:
            continue
        if mode == "abort_second" and page == 1:
            os.abort()
        if timing:
            for iteration in range(repeat):
                cost = 5000000 if iteration == 0 else 1000000
                sys.stderr.write(f"timing\t{sha}\trender\t{page}\t{iteration}\t{cost + page}\n")
        emit(line(page, "error:other" if mode == "bad_status" and page == 1 else "ok"))
        if mode == "duplicate" and page == first:
            emit(line(page))
    if mode == "extra":
        emit(line(last + 5))
    return 3 if mode == "exit3" else 0


if __name__ == "__main__":
    sys.exit(main())
