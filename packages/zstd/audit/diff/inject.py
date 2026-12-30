#!/usr/bin/env python3
"""RT-zstd mutation proof: inject real bugs into an isolated copy of packages/zstd and require the audit control
tests (`pionc test audit`, control_* only) to catch every one. The repository is never touched.
usage: inject.py <pkg_dir> <work_dir>"""
import json
import os
import shutil
import subprocess
import sys

PKG, WORK = sys.argv[1], sys.argv[2]
D, H, X, E = "src/decode.pion", "src/huffman.pion", "src/xxhash64.pion", "src/encode.pion"
M = [
    ("I-1 xxHash64 round uses rotl 30", X, [("input * xxh_prime2, 31)", "input * xxh_prime2, 30)")]),
    ("I-2 xxHash64 avalanche uses an arithmetic shift", X,
     [("h64 = (h64 ^ (h64 >> 33)) * xxh_prime2", "h64 = (h64 ^ (h64.to_int64() >> 33).to_uint64()) * xxh_prime2")]),
    ("I-3 FHD Reserved_bit accepted", D, [("if (fhd & 0x08) != 0 {", "if false {")]),
    ("I-4 Block_Type 3 (Reserved) decoded as Raw", D, [("if block_type == 3 {", "if false {")]),
    ("I-5 offset > Window_Size accepted", D,
     [("      if rep1 > win {", "      if false {")]),
    ("I-6 offset > decoded history accepted (reads stale buffer)", D,
     [("    if rep1 > d {", "    if rep1 > d + lo.to_int64() {")]),
    ("I-7 Treeless literals without a previous table use a default tree", D,
     [("  } else if !core.huff_valid {", "  } else if false {")]),
    ("I-8 Repeat_Mode without a previous table uses Predefined", D,
     [("  } else if slot.valid {\n    Ok(pos)", "  } else if true {\n    Ok(pos)")]),
    ("I-9 tables / repeat offsets carried across frames", D,
     [("    core.reset_frame()\n    let mut last_block = false", "    let mut last_block = false")]),
    ("I-10 LL == 0 repeat-offset shift ignored", D, [("let k = if ll == 0L { ov + 1L } else { ov }", "let k = ov")]),
    ("I-11 offset 0 (rep1 - 1 == 0) accepted", D,
     [("        if off <= 0L {", "        if off < 0L {")]),
    ("I-12 max_output_bytes not enforced", D, [("if needed > self.max_output.to_int64() {", "if false {")]),
    ("I-13 4-stream Huffman segment size rounds down", D,
     [("let seg = (regen_size + 3) >> 2", "let seg = regen_size >> 2")]),
    ("I-14 FSE Huffman weights: tail symbol from the wrong state", H,
     [("        weights[count] = fse_entries[state2] & 255\n        count = count + 1\n        break",
       "        weights[count] = fse_entries[state1] & 255\n        count = count + 1\n        break")]),
    ("I-15 Frame_Content_Size mismatch accepted", D,
     [("if h.has_fcs && frame_written.to_int64().to_uint64() != h.fcs {", "if false {")]),
    ("I-16 Skippable frames not recognised", D,
     [("if magic >= skippable_magic_low && magic <= skippable_magic_high {", "if false {")]),
    ("I-17 content checksum not verified", D, [("if actual_chk != expected_chk {", "if false {")]),
    ("I-18 non-zero Dictionary_ID accepted", D, [("if dict_id != 0U {", "if false {")]),
    ("I-19 2-byte Frame_Content_Size without +256", D,
     [("fcs = (data.read_u16_le(pos).to_int() + 256).to_int64().to_uint64()", "fcs = data.read_u16_le(pos).to_int().to_int64().to_uint64()")]),
    ("I-20 Window_Descriptor mantissa ignored", D,
     [("window = window_base + (window_base >> 3) * (wd & 7).to_int64()", "window = window_base")]),
    ("I-21 Block_Size off by one", D, [("      if block_size > block_max {", "      if block_size > block_max + 1 {")]),
    ("I-22 sequence bitstream not required to be consumed", D,
     [("  if used < 0L {\n    return e_not_exhausted", "  if false {\n    return e_not_exhausted")]),
    ("I-23 Huffman stream not required to be consumed", D,
     [("  if ptr != start || bc != 64 {\n    return e_huff_not_exhausted", "  if false {\n    return e_huff_not_exhausted")]),
    ("I-24 max_frames off by one", D, [("if frame_count > limits.max_frames {", "if frame_count > limits.max_frames + 1 {")]),
    ("I-25 compressor emits repeat code 2 for rep2 at LL == 0", E,
     [("      2 - shift\n", "      2\n")]),
]


def failing_controls(d):
    """Names of the control tests failing in the package copy `d`, or None if they did not run."""
    pionc = os.environ.get("PIONC", "pionc")
    r = subprocess.run([pionc, "test", "--json", os.path.join(d, "audit")], capture_output=True, text=True)
    try:
        tests = [t for t in json.loads(r.stdout)["tests"] if t["name"].startswith("control_")]
    except (ValueError, KeyError):
        tests = []
    if not tests:
        print("  " + (r.stdout + r.stderr)[-200:].strip())
        return None
    return [t["name"] for t in tests if not t["ok"]]


def copy_package():
    d = os.path.join(WORK, "pkg")
    shutil.rmtree(d, ignore_errors=True)
    shutil.copytree(PKG, d, ignore=shutil.ignore_patterns("bench", "wasm_smoke", "rust", "*.md", "__pycache__"))
    return d


# A control test failing on the unmodified package would "catch" every bug below.
clean = failing_controls(copy_package())
if clean is None or clean:
    sys.exit("  control tests fail on the unmodified package: %s" % (clean or "build failed"))
caught = 0
for title, f, edits in M:
    d = copy_package()
    p = os.path.join(d, f)
    s = open(p).read()
    skipped = False
    for old, new in edits:
        if s.count(old) < 1:
            print("  %-62s SKIPPED: anchor not found in %s (source changed?)" % (title, f))
            skipped = True
            break
        s = s.replace(old, new)
    if skipped:
        continue
    open(p, "w").write(s)
    failed = failing_controls(d)
    if failed is None:
        print("  %-62s BUILD FAILED: proves nothing" % title)
        continue
    if failed:
        caught += 1
    print("  %-62s %s" % (title, ("CAUGHT by " + ", ".join(failed)) if failed else "MISSED"))
shutil.rmtree(os.path.join(WORK, "pkg"), ignore_errors=True)
print("  injected bugs caught: %d/%d" % (caught, len(M)))
sys.exit(0 if caught == len(M) else 1)
