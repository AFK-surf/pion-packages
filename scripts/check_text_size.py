#!/usr/bin/env python3
"""Binary size gate for the terminal packages (ansi, table, progress).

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
#   macOS bounds: measured on Apple M5 Max, macOS 27, Xcode 27 linker: the
#     approved budgets (table 40,000, bar and spinner 45,000) and, for
#     paint + detect_level, the measurement (26,660) plus ~3%.
#   Linux bounds: the Debian 13 host's measurement plus that probe's
#     measured runner offset (ansi +1,516, table +515, bar +1,516, spinner
#     +1,580), plus ~3%; the CI log prints the runner's own sizes.
# All with the compiler pinned in .github/workflows/ci.yml (PION_REV).
PROBES = [
    ("packages/ansi/size", "paint + detect_level", 27500, 41500),
    ("packages/table/size", "plain Table, natural width", 40000, 40200),
    ("packages/progress/size_bar", "default Bar + Frame", 45000, 55500),
    ("packages/progress/size_spinner", "default spinner + Frame", 45000, 58400),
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
