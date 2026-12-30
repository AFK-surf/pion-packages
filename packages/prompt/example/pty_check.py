#!/usr/bin/env python3
"""Run the example in a pseudo-terminal and check what a user would see.

Usage: python3 pty_check.py <prompt_example binary>

Standard input and standard error are a pseudo-terminal (50x12); standard output is a
pipe, so the prompts must appear on the terminal and only the answers on stdout. The
keys include a bracketed paste with CJK, backspacing over it, a fuzzy filter, toggles,
an ignored key and `n`. The captured terminal output is replayed through
`vt100::Terminal` (`prompt_example --screen`) and the final screen is compared. Then
the same questions are answered from piped standard input. Exit status 0 when all
checks pass. POSIX only (uses the `pty` module).
"""
import fcntl
import os
import pty
import select
import struct
import subprocess
import sys
import tempfile
import termios
import time

ROWS, COLS = 12, 50
KEYS = [
    b"Lin\x1b[200~ \xe4\xb8\xad\xe6\x96\x87\x1b[201~", b"\x7f\x7f\x7f", b"us\r",
    b"\x1b[B", b"\x1b[B", b"\r",
    b"ni", b" ", b"\x7f\x7f", b"\x1b[B", b" ", b"\r",
    b"x", b"n",
]
WANT_SCREEN = [
    "✔ Your name · Linus",
    "✔ Favourite language · Go",
    "✔ Tools you use · make, nix",
    "✔ Save? · no",
] + [""] * (ROWS - 4) + ["cursor 4,0 visible=true"]
WANT_STDOUT = "Linus Go 2 false\n"


def drain(fd, buf, seconds):
    end = time.time() + seconds
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.05)
        if r:
            try:
                data = os.read(fd, 65536)
            except OSError:
                return
            if not data:
                return
            buf += data


def main():
    exe = os.path.abspath(sys.argv[1])
    failures = []
    master, slave = pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", ROWS, COLS, 0, 0))
    env = dict(os.environ, TERM="xterm-256color")
    env.pop("NO_COLOR", None)
    proc = subprocess.Popen([exe], stdin=slave, stderr=slave, stdout=subprocess.PIPE,
                            env=env, start_new_session=True)
    os.close(slave)
    out = bytearray()
    for k in [b""] + KEYS:
        drain(master, out, 0.4)
        if k:
            os.write(master, k)
    drain(master, out, 0.5)
    stdout, _ = proc.communicate(timeout=10)
    drain(master, out, 0.2)
    os.close(master)
    if proc.returncode != 0:
        failures.append("exit status %d" % proc.returncode)
    if stdout.decode() != WANT_STDOUT:
        failures.append("stdout %r, want %r" % (stdout.decode(), WANT_STDOUT))
    if b"\x1b[?2004h" not in out or not out.rstrip(b"\r\n").endswith(b"\x1b[?2004l"):
        failures.append("bracketed paste not switched on and back off")
    with tempfile.NamedTemporaryFile(delete=False) as f:
        f.write(out)
        capture = f.name
    try:
        shown = subprocess.run([exe, "--screen", capture, str(ROWS), str(COLS)],
                               capture_output=True, check=True).stdout.decode().split("\n")[:-1]
    finally:
        os.unlink(capture)
    if shown != WANT_SCREEN:
        failures.append("screen:\n" + "\n".join("|" + s for s in shown))

    piped = subprocess.run([exe], input=b"Grace\n2\ngit, nix\ny\n", capture_output=True)
    if piped.returncode != 0 or piped.stdout != b"Grace Rust 2 true\n" or piped.stderr:
        failures.append("piped: %r" % (piped,))
    bad = subprocess.run([exe], input=b"\nKiwi\n", capture_output=True)
    if bad.returncode != 2 or b'no option "Kiwi"' not in bad.stderr or bad.stdout:
        failures.append("piped error: %r" % (bad,))

    for f in failures:
        print("FAIL:", f)
    print("pty_check: %s" % ("FAIL" if failures else "OK"))
    sys.exit(1 if failures else 0)


main()
