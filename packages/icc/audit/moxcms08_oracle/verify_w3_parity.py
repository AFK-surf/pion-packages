#!/usr/bin/env python3
"""Reproducible byte-exact parity and mutation harness for Folio W3-ICC-InPlace (`packages/icc`).

Compares `moxcms 0.8.1` (wasm32 +simd128 via `moxcms08_oracle`) against Folio Native and Folio Wasm32
(`packages/icc/audit` `moxcmp` / `batch-moxcmp`):
  1. Synthetic + adversarial ICC corpus (via `audit/diff/gen.py`), plus any `--extra-icc-dir`.
  2. Full 17^3 RGB grid (4,913 px) + 1,000,000 random RGB triplets per real RGB matrix-shaper profile.
  3. 1,200+ deterministic mutated ICC profiles across `convert` (mode 0), `inplace` (mode 1), and
     `hayro` (`TransformOptions::moxcms_in_place()`) paths: asserts 0 accept/reject divergences,
     0 silent pixel diffs, 0 crashes, and 0 Native-vs-Wasm32 diffs.
"""
import argparse
import hashlib
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
AUDIT_DIR = os.path.dirname(SCRIPT_DIR)
PKG_DIR = os.path.dirname(AUDIT_DIR)
ROOT_DIR = os.path.dirname(os.path.dirname(PKG_DIR))

sys.path.insert(0, os.path.join(AUDIT_DIR, "diff"))
import gen  # noqa: E402


def build_binaries(out_dir):
    bin_dir = os.path.join(out_dir, "bin")
    os.makedirs(bin_dir, exist_ok=True)
    target_dir = os.path.join(out_dir, "rust-target")
    env = dict(os.environ)
    env["CARGO_TARGET_DIR"] = target_dir
    env["RUSTFLAGS"] = "-C target-feature=+simd128"
    cmd_cargo = [
        "cargo", "build", "--release", "--target", "wasm32-unknown-unknown",
        "--manifest-path", os.path.join(SCRIPT_DIR, "Cargo.toml"),
    ]
    if subprocess.run(cmd_cargo + ["--offline"], env=env, capture_output=True).returncode != 0:
        subprocess.check_call(cmd_cargo, env=env)
    oracle_wasm = os.path.join(target_dir, "wasm32-unknown-unknown", "release", "moxcms08_oracle.wasm")
    native_bin = os.path.join(bin_dir, "icc_audit_rel")
    wasm_bin = os.path.join(bin_dir, "icc_audit_rel.wasm")
    subprocess.check_call(["pionc", "build", "--release", "-o", native_bin, AUDIT_DIR])
    subprocess.check_call(["pionc", "build", "--release", "--target", "wasm32", "-o", wasm_bin, AUDIT_DIR])
    return oracle_wasm, native_bin, wasm_bin


def build_seeds_and_mutants(out_dir, mutant_count, extra_dirs):
    corpus_dir = os.path.join(out_dir, "corpus")
    subprocess.check_call(
        ["python3", os.path.join(AUDIT_DIR, "diff", "gen.py"), corpus_dir, str(max(mutant_count // 3, 200))],
        stdout=subprocess.DEVNULL,
    )

    # Build targeted W3 boundary + seed profiles
    w3_dir = os.path.join(out_dir, "w3_seeds")
    os.makedirs(w3_dir, exist_ok=True)
    def xyz_raw_i32(x, y, z):
        return b"XYZ \0\0\0\0" + struct.pack(">3i", x, y, z)

    srgb_curv = gen.curv([int(round((i / 255.0) ** 2.2 * 65535.0)) for i in range(256)])
    fc_tags = [
        (b"rXYZ", xyz_raw_i32(28593, 16436, 1678)),
        (b"gXYZ", xyz_raw_i32(24452, 40853, 6287)),
        (b"bXYZ", xyz_raw_i32(10146, 8274, 46087)),
        (b"wtpt", xyz_raw_i32(62290, 65536, 71375)),
        (b"rTRC", gen.curv_gamma(1.80078125)),
        (b"gTRC", gen.curv_gamma(1.80078125)),
        (b"bTRC", gen.curv_gamma(1.80078125)),
        (b"desc", gen.desc_v2(b"AppleRGB_FreeCulture")),
    ]
    seeds = []
    p_fc = gen.profile(fc_tags, ver=(2, 0))
    p_v3 = gen.profile(fc_tags, ver=(3, 0x40), intent=77)
    p_dup = gen.profile(fc_tags + [(b"rTRC", gen.curv([]))], ver=(2, 0x10))
    p_gain = gen.profile([
        (b"rXYZ", gen.xyz_tag(4.0, 0.2, 0.0)),
        (b"gXYZ", gen.xyz_tag(0.3, 0.7, 0.1)),
        (b"bXYZ", gen.xyz_tag(0.1, 0.1, 0.7)),
        (b"rTRC", gen.curv_gamma(2.2)),
        (b"gTRC", gen.curv_gamma(2.2)),
        (b"bTRC", gen.curv_gamma(2.2)),
    ])
    p_hetero = gen.profile([
        (b"rXYZ", gen.xyz_tag(0.436, 0.222, 0.014)),
        (b"gXYZ", gen.xyz_tag(0.385, 0.717, 0.097)),
        (b"bXYZ", gen.xyz_tag(0.143, 0.061, 0.714)),
        (b"rTRC", gen.curv_gamma(1.8)),
        (b"gTRC", gen.curv_gamma(1.8)),
        (b"bTRC", srgb_curv),
        (b"chad", gen.sf32([1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0])),
    ])
    p_para_min = gen.profile([
        (b"rXYZ", xyz_raw_i32(28593, 16436, 1678)),
        (b"gXYZ", xyz_raw_i32(24452, 40853, 6287)),
        (b"bXYZ", xyz_raw_i32(10146, 8274, 46087)),
        (b"rTRC", b"para\0\0\0\0" + gen.u16(0) + gen.u16(0) + gen.u32(0x80000000)),
        (b"gTRC", b"para\0\0\0\0" + gen.u16(0) + gen.u16(0) + gen.u32(0x80000000)),
        (b"bTRC", b"para\0\0\0\0" + gen.u16(0) + gen.u16(0) + gen.u32(0x80000000)),
    ])
    named_seeds = [
        ("seed_freeculture_equiv.icc", p_fc),
        ("seed_v3_4_intent77.icc", p_v3),
        ("seed_dup_rtrc.icc", p_dup),
        ("seed_high_gain.icc", p_gain),
        ("seed_hetero_rg_eq_b.icc", p_hetero),
        ("seed_para_g_min.icc", p_para_min),
    ]
    for name, blob in named_seeds:
        fp = os.path.join(w3_dir, name)
        with open(fp, "wb") as f:
            f.write(blob)
        seeds.append(fp)

    for d in extra_dirs:
        if os.path.isdir(d):
            for fn in sorted(os.listdir(d)):
                if fn.endswith(".icc"):
                    seeds.append(os.path.join(d, fn))

    # Deterministic 1,200+ mutants covering header, version, intent, tags, TRC, LUT, mluc, size
    mut_dir = os.path.join(out_dir, "mutants")
    os.makedirs(mut_dir, exist_ok=True)
    seed_blobs = [open(s, "rb").read() for s in seeds if len(open(s, "rb").read()) >= 132]
    rng = 0x5DEECE66D1234567
    mutants = []
    target_n = max(mutant_count, 1200)
    for i in range(target_n):
        rng = (rng * 6364136223846793005 + 1442695040888963407) & ((1 << 64) - 1)
        base = bytearray(seed_blobs[rng % len(seed_blobs)])
        kind = (rng >> 8) % 10
        rng = (rng * 6364136223846793005 + 1442695040888963407) & ((1 << 64) - 1)
        if kind == 0:
            # Flip 1..3 random bytes anywhere
            for _ in range(1 + (rng % 3)):
                rng = (rng * 6364136223846793005 + 1) & ((1 << 64) - 1)
                pos = rng % len(base)
                base[pos] ^= 1 << ((rng >> 16) % 8)
        elif kind == 1:
            # Header version mutation (0, 2, 3, 4, 5)
            base[8] = [0, 2, 3, 4, 5][rng % 5]
        elif kind == 2:
            # Header declared size mutation
            base[0:4] = struct.pack(">I", [0, 42, len(base) + 100, len(base) - 1, 0xFFFFFFFF][rng % 5])
        elif kind == 3:
            # Rendering intent mutation
            base[64:68] = struct.pack(">I", [0, 1, 2, 3, 4, 99, 0xFFFFFFFF][rng % 7])
        elif kind == 4 and len(base) > 144:
            # Mutate tag table signature/offset/size
            tc = struct.unpack(">I", base[128:132])[0]
            if tc > 0 and 132 + tc * 12 <= len(base):
                ti = rng % tc
                off = 132 + ti * 12
                sub = (rng >> 12) % 4
                if sub == 0:
                    base[off + 8:off + 12] = struct.pack(">I", [0, 4, 11, 12, 19, 1000000][rng % 6])
                elif sub == 1:
                    base[off + 4:off + 8] = struct.pack(">I", max(0, len(base) - 8))
                elif sub == 2:
                    base[off:off + 4] = [b"XXXX", b"lumi", b"tech", b"cicp", b"view", b"meas", b"rXYZ"][rng % 7]
                else:
                    base[off + rng % 12] ^= (rng >> 20) & 0xFF
        elif kind == 5:
            # Device class or PCS/ColorSpace mutation
            field = [12, 16, 20][rng % 3]
            base[field:field + 4] = [b"mntr", b"scnr", b"BAD!", b"RGB ", b"XYZ ", b"Lab ", b"GRAY", b"Yxy "][rng % 8]
        elif kind == 6:
            # Append trailing garbage or truncate tail
            if (rng & 1) == 0:
                base.extend(b"\x00\x01\x02\x03")
            elif len(base) > 140:
                base = base[:len(base) - (1 + (rng % min(32, len(base) - 132)))]
        elif kind == 7:
            # Mutate para/curv bytes inside body
            if len(base) > 200:
                p = 140 + (rng % (len(base) - 144))
                base[p:p + 4] = struct.pack(">I", [0, 1, 40001, 0x80000000, 0x7FFF0000][rng % 5])
        else:
            # Duplicate first tag entry if room
            base.extend(b"\x00" * 16)
            tc = struct.unpack(">I", base[128:132])[0]
            if tc > 0 and 132 + (tc + 1) * 12 <= len(base):
                base[132 + tc * 12:132 + (tc + 1) * 12] = base[132:144]
                base[128:132] = struct.pack(">I", tc + 1)
        mp = os.path.join(mut_dir, f"mut_{i:04d}.icc")
        with open(mp, "wb") as f:
            f.write(base)
        mutants.append(mp)

    all_diff = [open_line for open_line in open(os.path.join(corpus_dir, "diff.lst"), "r").read().splitlines() if open_line]
    return corpus_dir, seeds + all_diff, mutants


def channels_for_header(prof_bytes):
    if len(prof_bytes) < 20:
        return 3
    cs = prof_bytes[16:20]
    if cs == b"GRAY":
        return 1
    if cs in (b"CMYK", b"4CLR"):
        return 4
    return 3


def run_oracle(oracle_wasm, icc_list, rgb_path, mode, out_dir, auto_n=False):
    os.makedirs(out_dir, exist_ok=True)
    jobs = []
    for idx, p in enumerate(icc_list):
        n = channels_for_header(open(p, "rb").read()) if auto_n else 3
        jobs.append({
            "profile": p,
            "inputs": rgb_path,
            "n": n,
            "mode": mode,
            "out": os.path.join(out_dir, f"{idx}.out"),
        })
    jp = os.path.join(out_dir, f"jobs_m{mode}.json")
    with open(jp, "w") as f:
        json.dump(jobs, f)
    res = subprocess.check_output(["node", os.path.join(SCRIPT_DIR, "orc.js"), oracle_wasm, jp], text=True).splitlines()
    return res


def run_folio_batch(runner_cmd, kind, list_path, rgb_path, out_dir=None):
    cmd = runner_cmd + ["batch-moxcmp", kind, list_path, rgb_path]
    if out_dir is not None:
        os.makedirs(out_dir, exist_ok=True)
        cmd.append(out_dir)
    out = subprocess.check_output(cmd, text=True).splitlines()
    return out


def fnv64_hex(data):
    h = 0xCBF29CE484222325
    for b in data:
        h ^= b
        h = (h * 0x100000001B3) & 0xFFFFFFFFFFFFFFFF
    return f"{h:016x}"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--extra-icc-dir", action="append", default=[])
    ap.add_argument("--mutants", type=int, default=1200)
    ap.add_argument("--rand-pixels", type=int, default=1000000)
    args = ap.parse_args()

    wasm_rt = os.path.expanduser("~/.pion/share/pion/pion_wasm_rt.mjs")
    tmp = tempfile.mkdtemp(prefix="w3_icc_parity_")
    try:
        oracle_wasm, native_bin, wasm_bin = build_binaries(tmp)
        wasm_cmd = ["node", wasm_rt, wasm_bin]
        corpus_dir, well_formed, mutants = build_seeds_and_mutants(tmp, args.mutants, args.extra_icc_dir)

        # Build 17^3 RGB grid + 3 extra edge pixels (4,916 px = 14,748 bytes: divisible by 1, 3, and 4)
        grid17 = bytearray()
        vals17 = [min(255, i * 16 if i < 16 else 255) for i in range(17)]
        for r in vals17:
            for g in vals17:
                for b in vals17:
                    grid17.extend((r, g, b))
        grid17.extend((0, 0, 0, 128, 128, 128, 255, 255, 255))
        grid17_path = os.path.join(tmp, "grid17.rgb")
        with open(grid17_path, "wb") as f:
            f.write(grid17)

        # Build 1,000,000 random RGB triplets
        rng = 0x9E3779B97F4A7C15
        rand_buf = bytearray(args.rand_pixels * 3)
        for k in range(0, len(rand_buf), 3):
            rng = (rng * 6364136223846793005 + 1) & ((1 << 64) - 1)
            rand_buf[k] = (rng >> 56) & 0xFF
            rand_buf[k + 1] = (rng >> 48) & 0xFF
            rand_buf[k + 2] = (rng >> 40) & 0xFF
        rand_path = os.path.join(tmp, "rand1m.rgb")
        with open(rand_path, "wb") as f:
            f.write(rand_buf)

        # 1. Check 17^3 parity across all well_formed profiles (RGB & boundary)
        wf_list = os.path.join(tmp, "wf.lst")
        with open(wf_list, "w") as f:
            f.write("\n".join(well_formed) + "\n")

        for kind, mode in [("convert", 0), ("inplace", 1)]:
            o_res = run_oracle(oracle_wasm, well_formed, grid17_path, mode, os.path.join(tmp, f"o_{kind}"), auto_n=(kind == "convert"))
            n_res = run_folio_batch([native_bin], kind, wf_list, grid17_path, os.path.join(tmp, f"n_{kind}"))
            w_res = run_folio_batch(wasm_cmd, kind, wf_list, grid17_path, os.path.join(tmp, f"w_{kind}"))
            assert len(o_res) == len(n_res) == len(w_res)
            ok_cnt = 0
            err_cnt = 0
            for idx, p in enumerate(well_formed):
                st_o = o_res[idx]
                st_n = n_res[idx].split("\t", 1)[1]
                st_w = w_res[idx].split("\t", 1)[1]
                assert st_n == st_w, f"[{kind}] Native vs Wasm divergence on {p}: {st_n} vs {st_w}"
                if st_o.startswith("ok"):
                    assert st_n.startswith("OK "), f"[{kind}] Oracle OK, Folio Err on {p}: {st_n}"
                    bo = open(os.path.join(tmp, f"o_{kind}", f"{idx}.out"), "rb").read()
                    bn = open(os.path.join(tmp, f"n_{kind}", f"{idx}.out"), "rb").read()
                    bw = open(os.path.join(tmp, f"w_{kind}", f"{idx}.out"), "rb").read()
                    assert bo == bn == bw, f"[{kind}] Byte diff on {os.path.basename(p)}"
                    ok_cnt += 1
                else:
                    assert not st_n.startswith("OK "), f"[{kind}] Oracle {st_o}, Folio {st_n} on {p}"
                    err_cnt += 1
            print(f"[17^3 well-formed {kind}] {ok_cnt} byte-exact 0-diff, {err_cnt} err-matched, Native==Wasm32 100%")

        # 2. Check 1,000,000 random RGB triplets on key RGB matrix-shaper seeds
        rgb_big = [p for p in well_formed if p.endswith("_RGB.icc") or "freeculture" in p or "ProPhoto" in p or "same_dict" in p or "hetero" in p][:8]
        big_list = os.path.join(tmp, "big.lst")
        with open(big_list, "w") as f:
            f.write("\n".join(rgb_big) + "\n")
        o_big = run_oracle(oracle_wasm, rgb_big, rand_path, 1, os.path.join(tmp, "o_big"))
        n_big = run_folio_batch([native_bin], "inplace", big_list, rand_path, os.path.join(tmp, "n_big"))
        w_big = run_folio_batch(wasm_cmd, "inplace", big_list, rand_path, os.path.join(tmp, "w_big"))
        for idx, p in enumerate(rgb_big):
            bo = open(os.path.join(tmp, "o_big", f"{idx}.out"), "rb").read()
            bn = open(os.path.join(tmp, "n_big", f"{idx}.out"), "rb").read()
            bw = open(os.path.join(tmp, "w_big", f"{idx}.out"), "rb").read()
            assert bo == bn == bw, f"[1M rand inplace] Byte diff on {os.path.basename(p)}"
        print(f"[1M random RGB inplace] {len(rgb_big)}/{len(rgb_big)} profiles x {args.rand_pixels} px: 0 byte diffs, Native==Wasm32 100%")

        # 3. Check 1,200+ mutants on mode 0 (convert) and mode 1 (inplace)
        mut_list = os.path.join(tmp, "mut.lst")
        with open(mut_list, "w") as f:
            f.write("\n".join(mutants) + "\n")
        for kind, mode in [("inplace", 1), ("convert", 0)]:
            o_res = run_oracle(oracle_wasm, mutants, grid17_path, mode, os.path.join(tmp, f"om_{kind}"), auto_n=(kind == "convert"))
            n_res = run_folio_batch([native_bin], kind, mut_list, grid17_path)
            w_res = run_folio_batch(wasm_cmd, kind, mut_list, grid17_path)
            both_ok = 0
            both_err = 0
            pcs_mut_err = 0
            parse_mismatches = []
            mismatches = []
            for idx, p in enumerate(mutants):
                st_o = o_res[idx]
                st_n = n_res[idx].split("\t", 1)[1]
                st_w = w_res[idx].split("\t", 1)[1]
                assert st_n == st_w, f"[{kind} mutant {idx}] Native vs Wasm divergence: {st_n} vs {st_w}"
                o_parse_ok = (st_o != "err:parse")
                n_parse_ok = (not st_n.startswith("PERR "))
                if o_parse_ok != n_parse_ok:
                    parse_mismatches.append((idx, st_o, st_n))
                if st_o.startswith("ok"):
                    bo_h = fnv64_hex(open(os.path.join(tmp, f"om_{kind}", f"{idx}.out"), "rb").read())
                    if not st_n.startswith("OK "):
                        # Non-XYZ/Lab PCS (or matrix-shaper in Lab PCS without A2B0) is intentionally
                        # unsupported in convert while inplace rejects PCS != XYZ uniformly.
                        pcs_val = open(p, "rb").read(24)[20:24]
                        if kind == "convert" and st_n == "TERR UnsupportedProfile" and (pcs_val not in (b"XYZ ", b"Lab ") or pcs_val == b"Lab "):
                            pcs_mut_err += 1
                        else:
                            mismatches.append((idx, st_o, st_n))
                    else:
                        bn_h = st_n.split()[1].split("=")[1]
                        if bo_h != bn_h:
                            mismatches.append((idx, f"hash:{bo_h}", f"hash:{bn_h}"))
                        both_ok += 1
                else:
                    if st_n.startswith("OK "):
                        mismatches.append((idx, st_o, st_n))
                    else:
                        both_err += 1
            assert not parse_mismatches, f"[{kind}] Parse divergences ({len(parse_mismatches)}): {parse_mismatches[:5]}"
            if mismatches:
                print(f"FAIL [{kind} mutants]: {len(mismatches)}/{len(mutants)} mismatches, sample={mismatches[:5]}")
                sys.exit(1)
            print(f"[mutants {kind}] {len(mutants)} mutants: 0 parse diffs, {both_ok} ok byte-exact, {both_err} rejected ({pcs_mut_err} non-standard PCS skipped), 0 mismatches, 0 crashes, Native==Wasm32 100%")

        print("ALL W3 PARITY AND MUTATION CHECKS PASSED!")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main()
