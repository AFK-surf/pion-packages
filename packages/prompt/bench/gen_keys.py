#!/usr/bin/env python3
"""Generate a deterministic key script for the line-editor benchmark.

Usage: gen_keys.py <lines> <out>

Keys are the bytes a terminal sends (raw mode). The script keeps to what
golang.org/x/term's line editor and prompt::LineEditor define the same way:
rune == grapheme cluster (no combining marks), Ctrl-W never reaches a line that
starts with a space (x/term deletes the leading space too there), every
submitted line is non-empty (x/term also stores empty lines in its history),
history recall stays within the last 3 lines, no bracketed paste, no Ctrl-D.
A small model of the line tracks the cursor so those rules can be enforced.
"""
import sys

ALPHA = "abcdefghijklmnopqrstuvwxyz0123456789-_./:,é ßλ中文"
KEYS = {
    "left": b"\x1b[D", "right": b"\x1b[C", "home": b"\x1b[H", "end": b"\x1b[F",
    "ca": b"\x01", "ce": b"\x05", "cb": b"\x02", "cf": b"\x06", "bs": b"\x7f",
    "del": b"\x1b[3~", "ck": b"\x0b", "cu": b"\x15", "cw": b"\x17", "ct": b"\x14",
    "up": b"\x1b[A", "down": b"\x1b[B",
}


def main():
    n = int(sys.argv[1])
    seed = 12345
    out = bytearray()
    history = []

    def rnd(k):
        nonlocal seed
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
        return (seed >> 8) % k

    for _ in range(n):
        line, pos = [], 0
        hidx, pending = len(history), ""
        for _ in range(8 + rnd(40)):
            r = rnd(100)
            if r < 55:
                ch = ALPHA[rnd(len(ALPHA))]
                if ch == " " and pos == 0:
                    ch = "x"
                line.insert(pos, ch)
                pos += 1
                out += ch.encode()
                continue
            op = ["left", "right", "home", "end", "ca", "ce", "cb", "cf", "bs", "del", "ck",
                  "cu", "cw", "ct", "up", "down"][rnd(16)]
            if op in ("left", "cb"):
                pos = max(0, pos - 1)
            elif op in ("right", "cf"):
                pos = min(len(line), pos + 1)
            elif op in ("home", "ca"):
                pos = 0
            elif op in ("end", "ce"):
                pos = len(line)
            elif op == "bs":
                if pos > 0:
                    del line[pos - 1]
                    pos -= 1
            elif op == "del":
                if pos < len(line):
                    del line[pos]
            elif op == "ck":
                del line[pos:]
            elif op == "cu":
                del line[:pos]
                pos = 0
            elif op == "cw":
                if line and line[0] == " ":
                    continue
                p = pos
                while p > 0 and line[p - 1] == " ":
                    p -= 1
                while p > 0 and line[p - 1] != " ":
                    p -= 1
                del line[p:pos]
                pos = p
            elif op == "ct":
                if len(line) < 2 or pos < 1:
                    pass
                else:
                    s = pos if pos < len(line) else pos - 1
                    line[s - 1], line[s] = line[s], line[s - 1]
                    if pos < len(line):
                        pos += 1
            elif op == "up":
                if hidx == 0 or len(history) - hidx >= 3:
                    continue
                if hidx == len(history):
                    pending = "".join(line)
                hidx -= 1
                line = list(history[hidx])
                pos = len(line)
            elif op == "down":
                if hidx >= len(history):
                    continue
                hidx += 1
                line = list(pending if hidx == len(history) else history[hidx])
                pos = len(line)
            out += KEYS[op]
        if not line:
            line, pos = ["z"], 1
            out += b"z"
        history.append("".join(line))
        out += b"\r"
    open(sys.argv[2], "wb").write(out)


main()
