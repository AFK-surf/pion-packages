#!/usr/bin/env python3
"""Binary size gate for the terminal packages (ansi, table, progress, prompt).

Builds each size probe with `$PIONC build --release` into a temporary
directory and checks the size of its code section (`.text`, Mach-O
`__TEXT,__text`) against an upper bound. Prints code / read-only data / file
sizes, so the README tables can be refreshed from the same numbers.

    PIONC=... python3 scripts/check_text_size.py          # gate
    PIONC=... python3 scripts/check_text_size.py --report # numbers only

Zero dependencies: ELF and Mach-O section headers are read directly.
"""

import concurrent.futures
import os
import struct
import subprocess
import sys
import tempfile

# (probe directory, what it measures, .text upper bound in bytes on macOS
# arm64, on Linux x86-64). Where each bound was measured matters: the same
# commit links to different sizes on different machines (the GitHub
# ubuntu-latest runner's binaries are 0.5-1.6 KB larger than those of a
# Debian 13 x86-64 host with the same compiler).
#   macOS bounds: measured on Apple M5 Max, macOS 27, Xcode 27 linker, plus ~2%.
#   Linux bounds: the Debian 13 host's measurement plus that probe's measured
#     runner offset (ansi +1,516, table +515, bar +1,516, spinner +1,580;
#     prompt, not yet sampled on the runner, the largest of those, +1,580),
#     plus ~2%; the CI log prints the runner's own sizes.
# All with the compiler pinned in .github/workflows/ci.yml (PION_REV), measured
# at pion@4dccb291 (macOS / Debian .text):
#   ansi paint + detect_level 25,088 / 36,996; paint at 16 colors 18,272 / 23,603;
#   table 32,032 / 38,067; bar 37,736 / 51,268; spinner 41,896 / 54,148;
#   prompt Confirm 37,748 / 42,227, Input 52,720 / 56,691, Select + MultiSelect
#   67,004 / 70,707.
PROBES = [
    ("packages/ansi/size", "paint + detect_level", 25590, 39290),
    ("packages/ansi/size_paint16", "paint, 16 colors, fixed level", 18640, 25630),
    ("packages/table/size", "plain Table, natural width", 32680, 39360),
    ("packages/progress/size_bar", "default Bar + Frame", 38500, 53840),
    ("packages/progress/size_spinner", "default spinner + Frame", 42740, 56850),
    ("packages/prompt/size_confirm", "Confirm through run", 38510, 44690),
    ("packages/prompt/size_input", "Input through run", 53780, 59440),
    ("packages/prompt/size_lists", "Select + MultiSelect through run", 68350, 73740),
]

# Symbols a probe must not link: (probe, substrings of symbol names, why). Checked with
# `nm`; a match fails the gate even when .text is under its bound.
QUANTIZATION = ["fn_rgb_to_256", "fn_rgb_to_16", "fn_index256_to_16", "fn_ansi16_rgb"]
# vt100's decoding of capability-probe replies (installed by `InputParser::probe` only).
PROBE_REPLIES = ["fn_probe_replies", "m_InputParser__dcs", "m_InputParser__osc", "m_InputParser__private_report"]
ABSENT = [
    ("packages/ansi/size_paint16", QUANTIZATION, "a 16-color style must not link RGB / 256-color quantization"),
    ("packages/prompt/size_confirm", ["LineEditor", "ListCore"] + QUANTIZATION + PROBE_REPLIES, "a Confirm must not link the line editor, the list widgets, quantization or probe-reply decoding"),
    ("packages/prompt/size_input", ["ListCore"] + QUANTIZATION + PROBE_REPLIES, "an Input must not link the list widgets, quantization or probe-reply decoding"),
    ("packages/prompt/size_lists", QUANTIZATION + PROBE_REPLIES, "the default theme must not link quantization; reading keys must not link probe-reply decoding"),
]


def elf_sections(data):
    if data[4] != 2:
        raise ValueError("only 64-bit ELF is supported")
    end = "<" if data[5] == 1 else ">"
    shoff = struct.unpack_from(end + "Q", data, 0x28)[0]
    shentsize, shnum, shstrndx = struct.unpack_from(end + "HHH", data, 0x3A)
    heads = []
    for i in range(shnum):
        off = shoff + i * shentsize
        name, _typ, flags = struct.unpack_from(end + "IIQ", data, off)
        size = struct.unpack_from(end + "Q", data, off + 0x20)[0]
        heads.append((name, flags, size))
    strtab_off = struct.unpack_from(end + "Q", data, shoff + shstrndx * shentsize + 0x18)[0]
    out = []
    for name, flags, size in heads:
        n = data[strtab_off + name:data.index(b"\0", strtab_off + name)].decode()
        out.append((n, flags, size))
    text = sum(s for n, _f, s in out if n == ".text")
    ro = sum(s for n, _f, s in out if n == ".rodata" or n.startswith(".rodata."))
    return text, ro


def macho_sections(data):
    magic = struct.unpack_from("<I", data, 0)[0]
    if magic != 0xFEEDFACF:
        raise ValueError("only 64-bit little-endian Mach-O is supported")
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    text = ro = 0
    for _ in range(ncmds):
        cmd, size = struct.unpack_from("<II", data, off)
        if cmd == 0x19:  # LC_SEGMENT_64
            nsects = struct.unpack_from("<I", data, off + 64)[0]
            for k in range(nsects):
                s = off + 72 + k * 80
                sect = data[s:s + 16].rstrip(b"\0").decode()
                seg = data[s + 16:s + 32].rstrip(b"\0").decode()
                ssize = struct.unpack_from("<Q", data, s + 40)[0]
                if seg == "__TEXT" and sect == "__text":
                    text += ssize
                elif seg == "__TEXT" and sect in ("__const", "__cstring"):
                    ro += ssize
        off += size
    return text, ro


def measure(path):
    data = open(path, "rb").read()
    if data[:4] == b"\x7fELF":
        text, ro = elf_sections(data)
    else:
        text, ro = macho_sections(data)
    return text, ro, len(data)


def linked_symbols(path):
    r = subprocess.run(["nm", path], capture_output=True, text=True)
    return [line.split()[-1] for line in r.stdout.splitlines() if line.split()]


def main():
    report = "--report" in sys.argv[1:]
    pionc = os.environ.get("PIONC", "pionc")
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    fail = False
    with tempfile.TemporaryDirectory() as tmp:
        def build(probe):
            out = os.path.join(tmp, probe.replace("/", "_"))
            r = subprocess.run([pionc, "build", "--release", "-o", out, os.path.join(root, probe)],
                               capture_output=True, text=True)
            return out, r
        with concurrent.futures.ThreadPoolExecutor(max_workers=len(PROBES)) as ex:
            built = list(ex.map(build, [p[0] for p in PROBES]))
        print("| probe | measures | .text | read-only data | file | .text bound |")
        print("|---|---|---:|---:|---:|---:|")
        for (probe, what, mac_bound, linux_bound), (out, r) in zip(PROBES, built):
            if r.returncode != 0:
                print(r.stdout + r.stderr)
                print("::error title=size probe build failed::%s" % probe)
                fail = True
                continue
            text, ro, size = measure(out)
            bound = mac_bound if sys.platform == "darwin" else linux_bound
            print("| `%s` | %s | %d | %d | %d | %d |" % (probe, what, text, ro, size, bound))
            for aprobe, names, why in ABSENT:
                if aprobe != probe:
                    continue
                syms = linked_symbols(out)
                hits = sorted({n for n in names for sym in syms if n in sym})
                if hits:
                    print("::error title=unused code linked::%s links %s (%s)" % (probe, ", ".join(hits), why))
                    fail = True
                else:
                    print("absent in `%s`: %s" % (probe, ", ".join(names)))
            if text > bound and not report:
                where = "macOS arm64" if sys.platform == "darwin" else "Linux x86-64 (bounds measured on GitHub ubuntu-latest)"
                print("::error title=.text over bound::%s: .text %d bytes > bound %d bytes (+%d, %.1f%%) on %s; "
                      "a probe of unchanged code over its bound means a different toolchain or runner image, "
                      "a jump with a code change means the code grew"
                      % (probe, text, bound, text - bound, 100.0 * (text - bound) / bound, where))
                fail = True
    return 1 if fail else 0


if __name__ == "__main__":
    sys.exit(main())
