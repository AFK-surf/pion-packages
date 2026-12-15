#!/usr/bin/env python3
"""Buckets a CPU profile of the Rust oracle by crate and by pipeline stage (zero dependencies).

    profile_buckets.py callgrind.out.file      # valgrind --tool=callgrind, native oracle (self Ir)
    profile_buckets.py file.cpuprofile         # node --cpu-prof, wasm oracle (self time samples)

Both kinds attribute self cost to the function that contains it, by the
function's name: inlined code (iterators, slice helpers, SIMD wrappers) counts
for the function it was inlined into, so a crate's share includes the generic
std code its hot loops are made of. The driver's own work (hashing the output,
start-up, the Node runner) is reported as host and excluded from the
percentages. In callgrind profiles, the cost of fearless_simd closures (the
vectorized bodies of vello's kernels) is charged to their callers in
proportion to the inclusive call costs. These are estimates used to rank what to optimize, not exact
accounting.
"""
import collections
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wasm_ledger import crate_of, demangle_legacy  # noqa: E402

IMAGE_CRATES = {"zune_jpeg": "DCT", "zune_core": "DCT", "hayro_jpeg2000": "JPX", "hayro_jbig2": "JBIG2",
                "hayro_ccitt": "CCITT"}
FLATE_CRATES = {"miniz_oxide", "zlib_rs", "flate2", "fdeflate", "png", "simd_adler32", "crc32fast", "adler2",
                "weezl"}
FONT_CRATES = {"hayro_font", "skrifa", "read_fonts", "font_types", "hayro_cmap", "hayro_postscript"}
COLOR_CRATES = {"moxcms", "pxfm", "color"}
STD_CRATES = {"core", "alloc", "std", "hashbrown", "std (core/alloc/std)", "compiler_builtins"}


def stage_of(crate, sub):
    sub = sub.lower()
    if crate in IMAGE_CRATES:
        return f"image decode: {IMAGE_CRATES[crate]}"
    if crate in FLATE_CRATES:
        return "stream filters (flate, lzw, predictors)"
    if crate == "hayro_syntax":
        if "filter" in sub:
            for key, label in (("dct", "DCT"), ("jpx", "JPX"), ("ccitt", "CCITT"), ("jbig2", "JBIG2")):
                if key in sub:
                    return f"image decode: {label}"
            return "stream filters (flate, lzw, predictors)"
        if "content" in sub:
            return "content stream tokenizing"
        if "crypto" in sub:
            return "decryption"
        return "parse / xref / objects"
    if crate == "hayro_interpret":
        if "font" in sub:
            return "font / glyph outline"
        if "color" in sub or "/cs" in sub:
            return "color / ICC"
        if "shading" in sub or "pattern" in sub or "function" in sub:
            return "shading / pattern / function evaluation"
        if "image" in sub or "x_object" in sub:
            return "image pipeline (interpret)"
        return "content interpretation"
    if crate in FONT_CRATES:
        return "font / glyph outline"
    if crate == "hayro":
        if "glyph" in sub:
            return "font / glyph outline"
        if "image" in sub:
            return "image scaling and conversion (hayro)"
        return "render device (hayro)"
    if crate == "kurbo":
        return "flatten / stroke / geometry (kurbo)"
    if crate in ("vello_common", "vello_cpu"):
        if "flatten" in sub:
            return "vello: flatten"
        if "strip" in sub or "tile" in sub:
            return "vello: tile / strip generation"
        if "coarse" in sub or "bucket_commands" in sub:
            return "vello: coarse"
        if "pack" in sub:
            return "vello: pack / unpack"
        if "fine" in sub:
            return "vello: fine (compositing kernels)"
        if "rasterize" in sub:
            return "vello: rasterize dispatch (fine and pack kernels inlined)"
        if "clip" in sub:
            return "vello: clip"
        return "vello: other (render, layers, pixmap, encode)"
    if crate == "fearless_simd":
        return "SIMD wrappers (fearless_simd)"
    if crate == "pic_scale":
        return "image scaling (pic-scale)"
    if crate in COLOR_CRATES:
        return "color / ICC"
    if crate in ("libc", "dlmalloc", "(runtime / exports / compiler-builtins)"):
        return "allocation / memcpy / memset"
    if crate in STD_CRATES or crate.startswith("std generics"):
        return "std (containers, fmt, sort, hashing)"
    if crate in ("(host)", "(idle)"):
        return crate
    return f"other: {crate}"


HOST_PREFIXES = ("folio_rust_oracle::", "folio_oracle_worker::", "std::rt::", "main", "_start", "__libc_start")
LIBC_HOT = ("mem", "__mem", "malloc", "free", "realloc", "calloc", "_int_", "__libc_", "brk", "sbrk", "mmap", "munmap",
            "sysmalloc", "unlink_chunk", "alloc_perturb", "madvise", "mprotect", "tcache", "systrim")


def classify_native(function, obj):
    """(crate, module path) of a native function, from its (demangled) name and object."""
    name = re.sub(r"::h[0-9a-f]{16}$", "", demangle_legacy(function))
    base = os.path.basename(obj)
    if base.startswith(("libc.", "libc-", "ld-linux", "libm.", "libgcc")) or (
            "::" not in name and name.lstrip("_").startswith(LIBC_HOT)):
        return "libc", name
    if "::worker::" in name or name.startswith("folio_oracle_worker::"):
        return "hayro", "worker glue (frame copy, render call)"
    if name.startswith(HOST_PREFIXES):
        return "(host)", name
    return crate_of(function, set()), name.replace("::", "/")


def read_callgrind(path, edges=None):
    """Yields (file, object, function, self_cost); fills `edges[(caller, callee)]` with inclusive call costs."""
    names = {"fl": {}, "fn": {}, "ob": {}}

    def resolve(kind, text):
        match = re.match(r"\((\d+)\)\s*(.*)", text)
        if not match:
            return text
        if match.group(2):
            names[kind][match.group(1)] = match.group(2)
        return names[kind].get(match.group(1), "?")

    current = {"fl": "???", "ob": "", "fn": "?"}
    inline_file = None
    skip_next = False
    callee = "?"
    with open(path, encoding="utf-8", errors="replace") as handle:
        for line in handle:
            line = line.rstrip("\n")
            if not line:
                continue
            head, _, rest = line.partition("=")
            if head in ("fl", "fi", "fe"):
                name = resolve("fl", rest)
                if head == "fl":
                    current["fl"] = name
                    inline_file = None
                else:
                    inline_file = name
            elif head == "ob":
                current["ob"] = resolve("ob", rest)
            elif head == "fn":
                current["fn"] = resolve("fn", rest)
                inline_file = None
            elif head in ("cob", "cfi", "cfl"):
                resolve("ob" if head == "cob" else "fl", rest)
            elif head == "cfn":
                callee = resolve("fn", rest)
            elif head == "calls":
                skip_next = True
            elif line[0].isdigit() or line[0] in "+-*":
                parts = line.split()
                if skip_next:
                    skip_next = False
                    if edges is not None and len(parts) >= 2:
                        edges[(current["fn"], callee)] += int(parts[1])
                    continue
                if len(parts) >= 2:
                    yield inline_file or current["fl"], current["ob"], current["fn"], int(parts[1])


def load(path):
    """Returns (unit, [(crate, sub, label, cost)])."""
    rows = []
    if path.endswith(".cpuprofile"):
        with open(path, encoding="utf-8") as handle:
            profile = json.load(handle)
        nodes = {node["id"]: node for node in profile["nodes"]}
        cost = collections.Counter()
        for node_id, delta in zip(profile["samples"], profile["timeDeltas"]):
            cost[node_id] += max(delta, 0)
        for node_id, micros in cost.items():
            frame = nodes[node_id]["callFrame"]
            name, url = frame.get("functionName", ""), frame.get("url", "")
            if url.startswith("wasm://"):
                pretty = re.sub(r"::h[0-9a-f]{16}$", "", demangle_legacy(name))
                crate = crate_of(name, set())
                rows.append((crate, pretty.replace("::", "/"), pretty, micros))
            elif name == "(idle)":
                rows.append(("(idle)", "", name, micros))
            else:
                rows.append(("(host)", "", name or "(anonymous JS)", micros))
        return "us self time", rows
    edges = collections.Counter()
    selfcost = collections.Counter()
    for _file, obj, function, cost in read_callgrind(path, edges):
        selfcost[(function, obj)] += cost
    callers = collections.defaultdict(list)
    for (caller, callee), cost in edges.items():
        if classify_native(caller, "")[0] != "fearless_simd":
            callers[callee].append((caller, cost))
    for (function, obj), cost in selfcost.items():
        crate, sub = classify_native(function, obj)
        label = re.sub(r"::h[0-9a-f]{16}$", "", demangle_legacy(function))
        if crate == "fearless_simd" and callers.get(function):
            # SIMD closures run a caller's kernel: charge them to the callers, by inclusive call cost.
            weight = sum(share for _caller, share in callers[function])
            for caller, share in callers[function]:
                caller_crate, caller_sub = classify_native(caller, "")
                rows.append((caller_crate, caller_sub, label + " [SIMD kernel of " +
                             re.sub(r"::h[0-9a-f]{16}$", "", demangle_legacy(caller))[:60] + "]",
                             cost * share // weight))
        else:
            rows.append((crate, sub, label, cost))
    return "Ir (instructions, self)", rows


def main():
    if len(sys.argv) < 2:
        sys.stderr.write(__doc__)
        return 2
    top = 25
    for path in sys.argv[1:]:
        unit, rows = load(path)
        everything = sum(row[3] for row in rows if row[0] != "(idle)") or 1
        host = sum(row[3] for row in rows if row[0] == "(host)")
        rows = [row for row in rows if row[0] not in ("(idle)", "(host)")]
        total = sum(row[3] for row in rows) or 1
        crates, stages, functions = collections.Counter(), collections.Counter(), collections.Counter()
        for crate, sub, label, cost in rows:
            crates[crate] += cost
            stages[stage_of(crate, sub)] += cost
            functions[(crate, label)] += cost
        print(f"\n## {os.path.basename(path)} ({total} {unit}; host code excluded: {host}, "
              f"{host * 100 / everything:.1f} % of the run)\n")
        print("| stage | cost | % |\n|---|---:|---:|")
        for stage, cost in stages.most_common():
            print(f"| {stage} | {cost} | {cost * 100 / total:.2f} |")
        print("\n| crate | cost | % |\n|---|---:|---:|")
        for crate, cost in crates.most_common(20):
            print(f"| {crate} | {cost} | {cost * 100 / total:.2f} |")
        print(f"\n| top {top} functions | crate | % |\n|---|---|---:|")
        for (crate, label), cost in functions.most_common(top):
            print(f"| `{label[:110]}` | {crate} | {cost * 100 / total:.2f} |")
    return 0


if __name__ == "__main__":
    sys.exit(main())
