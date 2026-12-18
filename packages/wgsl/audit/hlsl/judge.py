#!/usr/bin/env python3
"""Host side of the d3dcompiler_47 gate for `compile_to_hlsl` (see run.sh).

  judge.py extract <test.pion> <dir>            write every `#|` WGSL block of the unit tests
  judge.py jobs <out_dir> <container_out_dir>   write <out_dir>/jobs.txt: every @vertex entry as
                                                vs_4_0, @fragment as ps_4_0, @compute as cs_5_0
  judge.py check <out_dir>                      read <out_dir>/fxc.log and report

`check` fails on any `compile_to_hlsl` error outside the expected refusals, any d3dcompiler error
or warning, any constant-folded result of `semantic_const_fold.wgsl` that differs from the values
computed in Python, and any `uniform_layout.wgsl` cbuffer member offset or size (D3DReflect) that
differs from the WGSL uniform layout.
"""
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
# compile_to_hlsl refuses these on purpose (Direct3D 11 has only b0..b13).
EXPECTED_ERRORS = {"hlsl_uniform_slot_above_b13_is_refused.wgsl"}


def entries(src):
    for m in re.finditer(r"@(vertex|fragment|compute)\s*(?:@[^\n]*\s*)*fn\s+(\w+)", src):
        yield m.group(2), {"vertex": "vs_4_0", "fragment": "ps_4_0", "compute": "cs_5_0"}[m.group(1)]


def jobs(out, cout):
    n = 0
    with open(os.path.join(out, "jobs.txt"), "w") as fh:
        for w in sorted(glob.glob(os.path.join(out, "wgsl", "*.wgsl"))):
            name = os.path.basename(w)
            if not os.path.exists(os.path.join(out, "hlsl", name + ".hlsl")):
                continue
            for entry, prof in entries(open(w).read()):
                fh.write("Z:%s/hlsl/%s.hlsl %s %s\n" % (cout, name, entry, prof))
                n += 1
    print("jobs: %d entry points" % n)


def check(out):
    bad = 0
    names = sorted(os.path.basename(p) for p in glob.glob(os.path.join(out, "wgsl", "*.wgsl")))
    errs = sorted(os.path.basename(p)[:-4] for p in glob.glob(os.path.join(out, "hlsl", "*.err")))
    for e in errs:
        if e not in EXPECTED_ERRORS:
            bad += 1
            print("COMPILE_TO_HLSL ERROR", e, open(os.path.join(out, "hlsl", e + ".err")).read().strip())
    for e in EXPECTED_ERRORS:
        if e in names and e not in errs:
            bad += 1
            print("EXPECTED REFUSAL MISSING", e)
    log = open(os.path.join(out, "fxc.log"), encoding="latin-1").read().replace("\r", "")
    blocks = re.split(r"^=== (?=Z:)", log, flags=re.M)[1:]
    ok = fail = warn = 0
    sem_ok = layout_ok = 0
    sem_exp = json.load(open(os.path.join(HERE, "corpus", "semantic_const_fold.expected.json")))
    lay_exp = json.load(open(os.path.join(HERE, "corpus", "uniform_layout.expected.json")))
    for b in blocks:
        head = b.split("\n", 1)[0].split()
        path, entry = head[0], head[1]
        rc = re.search(r"^=== rc (\d+)", b, flags=re.M)
        w = re.findall(r"warning X\d+[^\n]*", b)
        if not rc or rc.group(1) != "0":
            fail += 1
            print("D3DCOMPILE FAILED", path, entry)
            print("\n".join(l for l in b.split("\n") if "error" in l)[:2000])
            continue
        ok += 1
        if w:
            warn += len(w)
            print("WARNING", path, entry, w)
        if path.endswith("semantic_const_fold.wgsl.hlsl"):
            m = re.search(r"mov o0\.xyzw, l\(([^)]*)\)", b)
            want = [float(x) for x in sem_exp[entry]]
            got = [float(x) for x in m.group(1).split(",")] if m else None
            if got and all(abs(g - x) <= 1e-5 * max(1.0, abs(x)) for g, x in zip(got, want)):
                sem_ok += 1
            else:
                bad += 1
                print("SEMANTIC MISMATCH", entry, "got", got, "want", want)
        if path.endswith("uniform_layout.wgsl.hlsl"):
            sizes = dict(re.findall(r"^bind b\d+ (\w+) size=(\d+)", b, flags=re.M))
            members = dict(re.findall(r"^    member (\w+) off=(\d+)", b, flags=re.M))
            for k, v in lay_exp["cbuffers"].items():
                if int(sizes.get(k, -1)) != v:
                    bad += 1
                    print("LAYOUT cbuffer", k, "size", sizes.get(k), "want", v)
                else:
                    layout_ok += 1
            for k, v in lay_exp["members"].items():
                if int(members.get(k, -1)) != v:
                    bad += 1
                    print("LAYOUT member", k, "offset", members.get(k), "want", v)
                else:
                    layout_ok += 1
    print("compile_to_hlsl: %d WGSL modules, %d refused (expected %d)" % (len(names), len(errs), len(EXPECTED_ERRORS)))
    print("d3dcompiler_47: %d entry points ok, %d failed, %d warnings" % (ok, fail, warn))
    print("semantic (constant-folded results): %d / %d" % (sem_ok, len(sem_exp)))
    print("uniform layout (D3DReflect): %d / %d" % (layout_ok, len(lay_exp["cbuffers"]) + len(lay_exp["members"])))
    total_bad = bad + fail + warn
    print("HLSL AUDIT %s" % ("PASS" if total_bad == 0 else "FAIL"))
    return 1 if total_bad else 0


def extract(test_file, d):
    s = open(test_file).read()
    n = 0
    for t in re.split(r'\ntest "', s)[1:]:
        name = t.split('"')[0]
        lines = [l.strip()[2:] for l in t.split("\n") if l.strip().startswith("#|")]
        if lines:
            open(os.path.join(d, name + ".wgsl"), "w").write("\n".join(lines) + "\n")
            n += 1
    print("extracted %d unit-test shaders" % n)


if __name__ == "__main__":
    if sys.argv[1] == "extract":
        extract(sys.argv[2], sys.argv[3])
    elif sys.argv[1] == "jobs":
        jobs(sys.argv[2], sys.argv[3])
    else:
        sys.exit(check(sys.argv[2]))
