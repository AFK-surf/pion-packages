"""Constant-time gate for the secret-key paths of packages/crypto (release QBE SSA).

Builds `packages/crypto/wasm_smoke` in release mode with a throw-away PION_CACHE_DIR, reads the
generated QBE SSA and checks two properties:

1. Every helper that handles secret operands contains no `jnz` on data: the only conditional jumps
   allowed are the ones the compiler emits for loops (`wh_*`), array allocation (`amk_*`), bounds
   checks (`arr_oob*`, `bytes_oob*`), reference counting (`_rcd_*`, `_rci_*`), and the inlined
   `to_fixed_limbs` clamp on a BigUint's public limb count (`if_t*` on a `len` field load).
2. The signing entry points never call the variable-time BigUint routines on secret values
   (`big_mod`, `big_mul_mod`, `big_add_mod`, `big_sub_mod`, `mont_r2`; `big_mod_pow` is only allowed
   for the Bellcore check `s^e mod n`, which works on the public signature and exponent).

Usage: python3 packages/crypto/audit/ct_ssa_check.py   (exit status 0 = pass)
"""
import os, re, subprocess, sys, tempfile

PKG = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SYM_PREFIX_RE = r"(?:p_crypto__[0-9a-f]+__)?pion_pkg_(?:0L\d+_)?crypto(?:_u_u[0-9a-f]+)?_fn_"
CT_FUNCS = [
    "big_mod_ct", "mont_ctx_ct", "mont_mul_mod_ct", "mod_add_ct", "mod_sub_ct", "mont_pow_ct",
    "limbs_mul_add_ct", "mont_mul_limbs", "mont_n0_inv", "ct_eq_nibble",
    "fp_add", "fp_sub", "fp_mul", "fp_cmov", "p256_cmov", "p256_add", "p256_dbl",
    "fe_cswap_pair", "poly1305_block", "blake3_g", "b3_compress",
]
FORBIDDEN_CALLS = {
    "rsa_crt_private": {"big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "mont_r2"},
    "rsa_sign_pkcs1_inner": {"big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "mont_r2", "big_mod_pow"},
    "rsa_sign_rs256": {"big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "mont_r2", "big_mod_pow"},
    "rsa_sign_rs384": {"big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "mont_r2", "big_mod_pow"},
    "rsa_sign_rs512": {"big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "mont_r2", "big_mod_pow"},
    "p256_sign_es256": {"big_mul_mod", "big_add_mod", "big_sub_mod", "big_mod_pow", "mont_r2"},
    "p256_affine": {"big_mod_pow", "big_mod", "mont_r2"},
    "p256_scalarmult_base_ct": {"big_mod_pow", "big_mul_mod", "big_add_mod", "big_sub_mod"},
}
WIPE_FUNCS = {
    "wipe_bytes": {"storeb"},
    "wipe_byte_arr": {"storeb"},
    "wipe_u32_arr": {"storew"},
    "wipe_u64_arr": {"storel"},
    "wipe_int_arr": {"storew", "storel"},
}
STRUCTURAL = ("wh_", "amk_", "arr_oob", "bytes_oob", "_rcd_", "_rci_")


def build_ssa():
    env = dict(os.environ)
    if "PIONC" not in env:
        env["PATH"] = os.path.expanduser("~/.pion/bin") + os.pathsep + env.get("PATH", "")
    pionc = env.get("PIONC", "pionc")
    with tempfile.TemporaryDirectory(prefix="pion-ct-") as tmp:
        env["PION_CACHE_DIR"] = os.path.join(tmp, "cas")
        subprocess.run(
            [pionc, "build", "--release", "-o", os.path.join(tmp, "smoke"), os.path.join(PKG, "wasm_smoke")],
            check=True, env=env, stdout=subprocess.DEVNULL,
        )
        ssa_dir = os.path.join(tmp, "cas", "ssa")
        files = [os.path.join(ssa_dir, f) for f in sorted(os.listdir(ssa_dir)) if f.endswith(".ssa")] if os.path.isdir(ssa_dir) else []
        if not files:
            # Modern pionc emits native .o directly without caching .ssa; wasm32 release emits full package QBE SSA to cas/ssa.
            subprocess.run(
                [pionc, "build", "--release", "--target", "wasm32", "-o", os.path.join(tmp, "smoke.wasm"), os.path.join(PKG, "wasm_smoke")],
                check=True, env=env, stdout=subprocess.DEVNULL,
            )
            files = [os.path.join(ssa_dir, f) for f in sorted(os.listdir(ssa_dir)) if f.endswith(".ssa")] if os.path.isdir(ssa_dir) else []
        return "\n".join(open(f).read() for f in files)


def functions(src):
    out = {}
    pat = re.compile(r"function (?:\w+ )?\$" + SYM_PREFIX_RE + r"(\w+)\(")
    for chunk in re.split(r"\n(?=(?:export )?function )", src):
        m = pat.search(chunk)
        if m:
            out[m.group(1)] = chunk
    return out


def ssa_defs(body):
    defs = {}
    for line in body.split("\n"):
        m = re.match(r"\s*(%\S+)\s*=\w?\s*(.*)", line)
        if m:
            defs[m.group(1)] = m.group(2).strip()
    return defs


def is_zero_ssa(val, defs, depth=0):
    if depth > 4:
        return False
    if val == "0":
        return True
    rhs = defs.get(val, "")
    m = re.match(r"(?:copy|ext(?:s|u)[bhw])\s+(\S+)$", rhs)
    if m:
        return is_zero_ssa(m.group(1), defs, depth + 1)
    return False


def wipe_zero_stores(body, expected_ops):
    """Return buffer-zeroing store instructions (`store[bwl] zero, indexed_addr`)."""
    defs = ssa_defs(body)
    hits = []
    for line in body.split("\n"):
        m = re.match(r"\s*(store[bwl])\s+(\S+),\s*(%\S+)", line)
        if not m:
            continue
        op, val, dst = m.group(1), m.group(2), m.group(3)
        if op not in expected_ops:
            continue
        if not is_zero_ssa(val, defs):
            continue
        # Buffer writes target an indexed element (`add %base, %off`), not stack `alloc` counters.
        if defs.get(dst, "").startswith("add "):
            hits.append(op)
    return hits


def data_branches(body):
    defs = ssa_defs(body)
    bad = []
    for line in body.split("\n"):
        m = re.search(r"jnz (%\S+),\s*@(\S+?),", line)
        if not m:
            continue
        label = m.group(2)
        if label.startswith(STRUCTURAL):
            continue
        cond = defs.get(m.group(1), "")
        # Inlined `to_fixed_limbs`: `if a.len < k` compares the BigUint `len` field (offset 8).
        if label.startswith("if_t") and re.match(r"cs\w+w %\S+, %\S+", cond):
            lhs = cond.split()[1].rstrip(",")
            if re.match(r"loadsw %\S+", defs.get(lhs, "")):
                addr = defs.get(lhs).split()[1]
                if re.match(r"add %\S+, 8$", defs.get(addr, "")):
                    continue
        bad.append(label + " <= " + cond)
    return bad


def main():
    funcs = functions(build_ssa())
    ok = True
    for name in CT_FUNCS:
        if name not in funcs:
            print("MISSING  %s (not emitted; inlined or renamed?)" % name)
            ok = False
            continue
        bad = data_branches(funcs[name])
        print("%-5s %-24s %s" % ("PASS" if not bad else "FAIL", name, "; ".join(bad[:4])))
        ok = ok and not bad
    for name, forbidden in FORBIDDEN_CALLS.items():
        if name not in funcs:
            print("MISSING  %s" % name)
            ok = False
            continue
        calls = set(re.findall(r"call \$" + SYM_PREFIX_RE + r"(\w+)", funcs[name]))
        hit = sorted(calls & forbidden)
        print("%-5s %-24s %s" % ("PASS" if not hit else "FAIL", name + " calls", ", ".join(hit) or "no variable-time helper"))
        ok = ok and not hit
    for name, expected_ops in WIPE_FUNCS.items():
        if name not in funcs:
            print("MISSING  %s (not emitted; dead-code eliminated or renamed?)" % name)
            ok = False
            continue
        stores = wipe_zero_stores(funcs[name], expected_ops)
        print("%-5s %-24s %s" % ("PASS" if stores else "FAIL", name + " zero-stores", "%d zero store(s) (%s)" % (len(stores), ",".join(sorted(set(stores)))) if stores else "no zero-store to buffer retained"))
        ok = ok and bool(stores)
    print("RESULT:", "PASS" if ok else "FAIL")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
