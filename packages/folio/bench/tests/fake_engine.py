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
  partial       page 1 has pixels and reports `partial:unsupported`
  exit3         prints every page, then exits with status 3
  doc_ok        prints one document line with status `ok` instead of the pages
  engine_missing_page   prints `error:missing_page` (a driver status) for page 1
  mixed         prints a document error line and then the page lines
  garbage       prints a line that is not a page line
  bad_ok        prints an `ok` line without a pixel hash
With `--timing` it prints the native CLI's timing lines to stderr with fixed values
(`--repeat N` adds iterations); these modes change only the timing lines:
  dup_timing    every render time twice        no_steady     iteration 0 only, whatever --repeat says
  dup_open      the open time twice            no_open       no open time
  zero_time     render times are 0             neg_time      render times are -5
  nan_time      render times are NaN           ghost_timing  a render time for a page that was not asked for
  error_timing  page 1 is `error:other` but still gets render times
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
        if status not in ("ok", "partial:unsupported"):
            return f"{sha}\t{page}\t0\t0\t-\t-\t-\t{status}\n"
        pixels = hashlib.sha256(f"{sha}:{page}:{px}".encode()).hexdigest()
        return f"{sha}\t{page}\t{px}\t{px}\t43480000\t42c80000\t{pixels}\t{status}\n"

    status_line = line

    def emit(text):
        sys.stdout.write(text)
        sys.stdout.flush()

    if timing:
        sys.stderr.write(f"timing\t{sha}\tcopy_in\t-\t0\t30000\n")
        for _ in range({"dup_open": 2, "no_open": 0}.get(mode, 1)):
            sys.stderr.write(f"timing\t{sha}\topen\t-\t0\t2000000\n")
    if mode == "doc_ok":
        emit(line("-").replace(f"\t{px}\t{px}\t", "\t64\t64\t"))
        return 0
    if mode == "mixed":
        emit(line("-", "error:open_failed:Decryption"))
    if mode == "garbage":
        emit("this is not a page line\n")
    if mode == "password":
        emit(line("-", "error:open_failed:Decryption"))
        return 0
    for page in range(first, last + 1):
        if mode == "missing_last" and page == last:
            continue
        if mode == "abort_second" and page == 1:
            os.abort()
        special = None
        if mode == "engine_missing_page" and page == 1:
            special = status_line(page, "error:missing_page")
        elif mode == "bad_ok" and page == first:
            special = f"{sha}\t{page}\t{px}\t{px}\t43480000\t42c80000\t-\tok\n"
        elif mode in ("bad_status", "error_timing") and page == 1:
            special = status_line(page, "error:other")
        if special is not None:
            if timing and mode == "error_timing":
                sys.stderr.write(f"timing\t{sha}\trender\t{page}\t0\t5000000\n")
            emit(special)
            continue
        if timing:
            for iteration in range(1 if mode == "no_steady" else repeat):
                cost = 5000000 if iteration == 0 else 1000000
                value = {"zero_time": "0", "neg_time": "-5", "nan_time": "NaN"}.get(mode, str(cost + page))
                if mode == "dup_timing":
                    sys.stderr.write(f"timing\t{sha}\trender\t{page}\t{iteration}\t{value}\n")
                sys.stderr.write(f"timing\t{sha}\tcopy\t{page}\t{iteration}\t{40000 + page}\n")
                sys.stderr.write(f"timing\t{sha}\trender\t{page}\t{iteration}\t{value}\n")
        status = {"bad_status": "error:other", "partial": "partial:unsupported"}.get(mode, "ok") if page == 1 else "ok"
        emit(line(page, status))
        if mode == "duplicate" and page == first:
            emit(line(page))
    if mode == "extra":
        emit(line(last + 5))
    if mode == "ghost_timing" and timing:
        sys.stderr.write(f"timing\t{sha}\trender\t{last + 3}\t0\t7000000\n")
    return 3 if mode == "exit3" else 0


if __name__ == "__main__":
    sys.exit(main())
