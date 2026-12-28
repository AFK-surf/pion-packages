"""Constant-time gate for the secret-key paths of packages/crypto (release QBE SSA).

Builds `packages/crypto/wasm_smoke` in `--release` mode for both Native (`PION_KEEP_NATIVE_SSA=1`)
and `wasm32` targets in separate throw-away PION_CACHE_DIRs, reads the generated QBE SSA, and checks:

1. Every helper that handles secret operands contains no `jnz` on data: the only conditional jumps
   allowed are the ones the compiler emits for loops (`wh_*`), array allocation (`amk_*`), bounds
   checks (`arr_oob*`, `bytes_oob*`, `bytes_ro*`), reference counting (`_rcd_*`, `_rci_*`, `adopt_fz_*`), and the
   inlined `to_fixed_limbs` clamp on a BigUint's public limb count (`if_t*` on a `len` field load).
2. The signing and key-exchange entry points never call variable-time BigUint routines on secret values.
3. All wipe primitives (`wipe_bytes`, `wipe_byte_arr`, `wipe_u32_arr`, `wipe_u64_arr`, `wipe_int_arr`
   or its Native identical-code-folded `wipe_u32_arr` target) retain buffer-zeroing `store[bwl] 0`,
   and secret-clearing call sites (`p384_ecdh`, `p384_scalarmult_ct`, `p384_wipe_point`) preserve
   every field/limb wipe (accounting for Native inlining of `p384_wipe_point` -> 3x `wipe_u64_arr`).

Usage: python3 packages/crypto/audit/ct_ssa_check.py   (exit status 0 = pass)
"""
import os, re, subprocess, sys, tempfile

PKG = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SYM_PREFIX_RE = r"(?:p_crypto__[0-9a-f]+__)?pion_pkg_(?:0L\d+_)?crypto(?:_u_u[0-9a-f]+)?_"
FN_PREFIX_RE = SYM_PREFIX_RE + r"fn_"
METHOD_PREFIX_RE = SYM_PREFIX_RE + r"m_"
TARGETS = ("native", "wasm32")
CT_FUNCS = [
    "fe51_add", "fe51_sub", "fe51_neg", "fe51_cmov", "fe51_cneg", "fe51_carry",
    "fe51_mul", "fe51_sq", "fe51_sq_blocks5", "fe51_invert", "fe51_pow22523",
    "fe51_frombytes", "fe51_reduce", "fe51_is_zero", "fe51_tobytes", "fe51_is_negative", "ge51_dbl", "ge51_tobytes",
    "ge51_x", "ge51_y", "ge51_z", "ge51_t", "ge51_set", "ge51_new", "ge51_finish",
    "ge51_select_base", "ge51_mixed_in_place", "ge51_accumulate_base", "ge51_scalarmult_base",
    "big_mod_ct", "mont_ctx_ct", "mont_mul_mod_ct", "mod_add_ct", "mod_sub_ct", "mont_pow_ct",
    "limbs_mul_add_ct", "mont_mul_limbs", "mont_n0_inv", "ct_eq_nibble",
    # P-256: `fe52_add` and `p256_acc_x/y/z` are inlined into the functions below.
    "fe52_sub", "fe52_neg", "fe52_sub_weak", "fe52_select", "fe52_carry", "fe52_cond_sub", "fe52_lt",
    "fe52_limbs_zero", "fe52_load_word", "fe52_from_be", "fe52_from_words", "fe52_store_word", "fe52_to_be",
    "fe52_mul", "fe52_sqr", "fe52_sqr_n", "fe52_inv", "fe52_from_mont", "fe52_to_mont", "fe52_is_zero",
    "fn52_mul", "fn52_sqr", "fn52_sqr_n", "fn52_inv", "fn52_to_mont", "fn52_canon", "fn52_in_range",
    "p256_acc_new", "p256_acc_set", "p256_acc_wipe", "p256_acc_cmov",
    "p256_acc_dbl", "p256_acc_add_affine", "p256_acc_add_jac", "p256_acc_add_tail", "p256_acc_add_base_ct",
    "p256_acc_add_base_digits_ct",
    "p256_acc_add_window_ct", "p256_table_store", "p256_table_load", "p256_scalarmult_base_ct",
    "p256_scalarmult_ct", "p256_affine_x", "p256_affine", "p256_scalar_valid_ct", "p256_sign_with_nonce",
    "p384_scalar_valid_ct", "p384_be48_to_limbs_ct", "p384_limbs_to_be48_ct",
    "p384_limbs_is_zero_ct", "p384_add", "p384_scalarmult_ct", "p384_from_m", "p384_fmul",
    "ge_select_base",
    "fe51_cswap_pair", "fe51_mul_121665", "poly1305_block", "blake3_g", "b3_compress",
    # ristretto255 (RFC 9496): secret scalars, secret-derived points and hashed (possibly password) input
    "r255_fe_is_zero_ct", "r255_fe_is_negative_ct", "r255_sqrt_ratio_m1", "r255_ge_cmov",
    "r255_scalarmult_ct", "r255_encode_ct", "r255_elligator_ct", "r255_sc_lt_l_ct", "r255_sc_mul_ct",
    "r255_sc_reduce_limbs", "sc_mod_l", "ge_scalarmult_base",
]
# No P-256 secret path touches a BigUint or a helper that exists for public verification input.
P256_VARTIME = {
    "big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "big_mod_pow", "mont_r2", "big_cmp", "big_is_zero",
    "big_from_be", "big_to_be", "big_trim", "fe52_is_zero_vartime", "p256_acc_fix_sum_vartime",
    "p256_acc_add_affine_vartime", "p256_acc_add_jac_vartime", "p256_naf5_vartime",
    "p256_double_scalarmult_vartime", "p256_x_is_r_vartime",
}
FORBIDDEN_CALLS = {
    "rsa_crt_private": {"big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "mont_r2"},
    "rsa_sign_pkcs1_inner": {"big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "mont_r2", "big_mod_pow"},
    "rsa_sign_rs256": {"big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "mont_r2", "big_mod_pow"},
    "rsa_sign_rs384": {"big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "mont_r2", "big_mod_pow"},
    "rsa_sign_rs512": {"big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "mont_r2", "big_mod_pow"},
    "p256_sign_es256": P256_VARTIME,
    "p256_sign_with_nonce": P256_VARTIME,
    "p256_public_key": P256_VARTIME,
    "p256_ecdh": P256_VARTIME,
    "p256_affine": P256_VARTIME,
    "p256_affine_x": P256_VARTIME,
    "p256_scalarmult_base_ct": P256_VARTIME,
    "p256_scalarmult_ct": P256_VARTIME,
    "p384_ecdh": {"big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "big_mod_pow", "mont_r2", "big_cmp", "big_from_be", "big_from_be_slice", "big_to_be", "big_trim"},
    "p384_scalarmult_ct": {"big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "big_mod_pow", "mont_r2", "big_cmp", "to_fixed_limbs"},
    "p384_public_key": {"big_mod", "big_mul_mod", "big_add_mod", "big_sub_mod", "big_mod_pow", "mont_r2", "big_cmp"},
    "p384_sign_es384": {"big_mul_mod", "big_add_mod", "big_sub_mod", "big_mod_pow", "mont_r2", "big_cmp"},
}
WIPE_FUNCS = {
    "wipe_bytes": {"storeb"},
    "wipe_byte_arr": {"storeb"},
    "wipe_u32_arr": {"storew"},
    "wipe_u64_arr": {"storel"},
    "wipe_int_arr": {"storew", "storel"},
}
# Weighted call checks: inlining `p384_wipe_point` expands to 3 `wipe_u64_arr` calls, and `p256_acc_wipe` to its
# one `p256_acc_set` with the zero constant.
REQUIRED_WIPE_CHECKS = {
    "ge51_scalarmult_base": [("digits", {"wipe_int_arr": 1, "wipe_u32_arr": 1}, 1)],
    "x25519_raw": [("scalar", {"wipe_int_arr": 1, "wipe_u32_arr": 1}, 1)],
    "x25519_public_key": [("scalar", {"wipe_int_arr": 1, "wipe_u32_arr": 1}, 1)],
    # P-256: RFC 6979 state and seed, the nonce, and every accumulator that held a multiple by a secret.
    "p256_sign_es256": [("wipe_bytes|p256_hmac_next", {"wipe_bytes": 1, "p256_hmac_next": 1}, 10)],
    "p256_hmac_next": [("wipe_bytes", {"wipe_bytes": 1}, 1)],
    "p256_hmac_step": [("wipe_bytes", {"wipe_bytes": 1}, 1)],
    "p256_sign_with_nonce": [("p256_acc_wipe|inlined", {"p256_acc_wipe": 1, "p256_acc_set": 1}, 1)],
    "p256_public_key": [("p256_acc_wipe|inlined", {"p256_acc_wipe": 1, "p256_acc_set": 1}, 1)],
    "p256_ecdh": [("p256_acc_wipe|inlined", {"p256_acc_wipe": 1, "p256_acc_set": 1}, 2)],
    "p384_ecdh": [
        ("wipe_u64_arr", {"wipe_u64_arr": 1}, 5),
        ("p384_wipe_point|inlined", {"p384_wipe_point": 3, "wipe_u64_arr": 1}, 11),
    ],
    "p384_scalarmult_ct": [
        ("p384_wipe_point|inlined", {"p384_wipe_point": 3, "wipe_u64_arr": 1}, 9),
    ],
    "p384_wipe_point": [
        ("wipe_u64_arr", {"wipe_u64_arr": 1}, 3),
    ],
    # One-shot hashes pre-hash long HMAC / PBKDF2 keys: digest state and schedule are erased on return.
    "sha1": [("wipe_u32_arr", {"wipe_u32_arr": 1}, 1), ("wipe_bytes", {"wipe_bytes": 1}, 1)],
    "sha256": [("wipe_u32_arr", {"wipe_u32_arr": 1}, 2)],
    "sha384": [("wipe_u64_arr", {"wipe_u64_arr": 1}, 2)],
    "sha512": [("wipe_u64_arr", {"wipe_u64_arr": 1}, 2)],
    "sha256_finalize_into": [("wipe_u32_arr", {"wipe_u32_arr": 1}, 1)],
    "sha512_core_finalize_into": [("wipe_u64_arr", {"wipe_u64_arr": 1}, 1)],
    # expand_message_xmd: every b_i, the xor block and b_0 (the message may be a password, as in CPace).
    "expand_message_xmd_sha512": [("wipe_bytes", {"wipe_bytes": 1}, 4)],
    # hash_to_ristretto255 zeroes its 64 uniform bytes; scalar reduction zeroes its 32-limb result scratch.
    "ristretto255_hash_to_group": [("wipe_bytes", {"wipe_bytes": 1}, 1)],
    "r255_sc_reduce_limbs": [("wipe_int_arr", {"wipe_int_arr": 1, "wipe_u32_arr": 1}, 1)],
}
# Legacy `qbe.pion` labels, then their PIR (`pir_qbe.pion`, the default backend since AFK-surf/pion #419) forms:
# loop headers, array-construction fill loops, bounds checks and read-only byte views.
STRUCTURAL = (
    "wh_", "amk_", "arr_oob", "bytes_oob", "bytes_ro", "_rcd_", "_rci_",
    "pir_wh_", "pir_amk_", "pir_oob_", "pir_ro_",
)


def build_ssa(target):
    env = dict(os.environ)
    if "PIONC" not in env:
        env["PATH"] = os.path.expanduser("~/.pion/bin") + os.pathsep + env.get("PATH", "")
    pionc = env.get("PIONC", "pionc")
    with tempfile.TemporaryDirectory(prefix="pion-ct-%s-" % target) as tmp:
        env["PION_CACHE_DIR"] = os.path.join(tmp, "cas")
        if target == "native":
            env["PION_KEEP_NATIVE_SSA"] = "1"
            cmd = [pionc, "build", "--release", "-o", os.path.join(tmp, "smoke"), os.path.join(PKG, "wasm_smoke")]
        elif target == "wasm32":
            env.pop("PION_KEEP_NATIVE_SSA", None)
            cmd = [pionc, "build", "--release", "--target", "wasm32", "-o", os.path.join(tmp, "smoke.wasm"), os.path.join(PKG, "wasm_smoke")]
        else:
            raise ValueError("unknown target: %s" % target)
        subprocess.run(cmd, check=True, env=env, stdout=subprocess.DEVNULL)
        ssa_dir = os.path.join(tmp, "cas", "ssa")
        files = [os.path.join(ssa_dir, f) for f in sorted(os.listdir(ssa_dir)) if f.endswith(".ssa")] if os.path.isdir(ssa_dir) else []
        if not files:
            raise RuntimeError("[%s] no .ssa files emitted under %s" % (target, ssa_dir))
        return "\n".join(open(f).read() for f in files)


def extract_symbols(src, prefix_re):
    out = {}
    pat = re.compile(r"function (?:\w+ )?\$" + prefix_re + r"(\w+)\(")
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
        # Buffer writes target an indexed element (`add %base, %off`, or on wasm32 the compact element-address
        # helper `call $..._w_arr_ep{1,4,8,n}(...)` of AFK-surf/pion #285), not stack `alloc` counters.
        addr = defs.get(dst, "")
        if addr.startswith("add ") or re.match(r"call \$\S+_w_arr_ep[148n]\(", addr):
            hits.append(op)
    return hits


def data_branches(body, name=None):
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
        # Only these fixed-width byte operations: input offset/length and
        # destination length/read-only flag are public. No data comparisons.
        if name in ("fe51_frombytes", "fe51_tobytes") and re.fullmatch(
            r"br8_oob_\d+" if name == "fe51_frombytes" else r"(bw8_oob|bw_ro)_\d+", label
        ) and re.fullmatch(r"csltl %\S+, 0", cond):
            continue
        # RC multithread ownership check (`AFK-surf/pion#533` `$pion_mt_flag`, replaced by
        # `inline_rc.pion:6945` `$pion_rc_key` entry prologue): branches solely on a public global.
        if (label.startswith("_rct_mt") and cond == "loaduw $pion_mt_flag") or (
            label == "_rct_st" and cond == "loadw $pion_rc_key"
        ):
            continue
        # Compiler value-struct sret ABI check (`qbe_sret_val.pion`): branches solely on whether caller passed `%__sret == 0`.
        if label.startswith(("sret_vs_alloc_", "sret_vs_pass_")) and cond == "ceql %__sret, 0":
            continue
        # Object stored into a container (`qbe_p2.pion` `qbe_emit_adopt_calls`): branches solely on the owner word of the
        # container's own RC header, 24 bytes before it (0 = frozen). The header holds no element.
        if re.fullmatch(r"adopt_fz_\d+", label):
            owner = re.fullmatch(r"ceqw (%\S+), 0", cond)
            header = owner and re.fullmatch(r"loaduw (%\S+)", defs.get(owner.group(1), ""))
            if header and re.fullmatch(r"sub %\S+, 24", defs.get(header.group(1), "")):
                continue
        # Inlined `to_fixed_limbs`: `if a.len < k` compares the BigUint `len` field (offset 8).
        if label.startswith(("if_t", "pir_if_t")) and re.match(r"cs\w+w %\S+, %\S+", cond):
            lhs = cond.split()[1].rstrip(",")
            if re.match(r"loadsw %\S+", defs.get(lhs, "")):
                addr = defs.get(lhs).split()[1]
                if re.match(r"add %\S+, 8$", defs.get(addr, "")):
                    continue
        bad.append(label + " <= " + cond)
    return bad


def check_target(target):
    print("=== target: %s ===" % target)
    try:
        src = build_ssa(target)
    except Exception as exc:
        print("FAIL     [%s] %-24s %s" % (target, "ssa build", exc))
        return False
    funcs = extract_symbols(src, FN_PREFIX_RE)
    methods = extract_symbols(src, METHOD_PREFIX_RE)
    ok = True
    for name in CT_FUNCS:
        if name not in funcs:
            print("MISSING  [%s] %s (not emitted; inlined or renamed?)" % (target, name))
            ok = False
            continue
        bad = data_branches(funcs[name], name)
        print("%-8s [%s] %-24s %s" % ("PASS" if not bad else "FAIL", target, name, "; ".join(bad[:4])))
        ok = ok and not bad
    for name, forbidden in FORBIDDEN_CALLS.items():
        if name not in funcs:
            print("MISSING  [%s] %s" % (target, name))
            ok = False
            continue
        calls = set(re.findall(r"call \$" + FN_PREFIX_RE + r"(\w+)", funcs[name]))
        hit = sorted(calls & forbidden)
        print("%-8s [%s] %-24s %s" % ("PASS" if not hit else "FAIL", target, name + " calls", ", ".join(hit) or "no variable-time helper"))
        ok = ok and not hit
    for name, expected_ops in WIPE_FUNCS.items():
        if name in funcs:
            stores = wipe_zero_stores(funcs[name], expected_ops)
            print("%-8s [%s] %-24s %s" % ("PASS" if stores else "FAIL", target, name + " zero-stores", "%d zero store(s) (%s)" % (len(stores), ",".join(sorted(set(stores)))) if stores else "no zero-store to buffer retained"))
            ok = ok and bool(stores)
            continue
        if target == "native" and name == "wipe_int_arr":
            # Native codegen folds identical-signature 32-bit wipe helpers (`wipe_int_arr` -> `wipe_u32_arr`).
            dangling = re.findall(r"call \$" + FN_PREFIX_RE + r"wipe_int_arr\b", src)
            u32_ok = "wipe_u32_arr" in funcs and bool(wipe_zero_stores(funcs["wipe_u32_arr"], {"storew"}))
            caller_body = methods.get("Ed25519KeyPair__wipe", "")
            caller_calls_u32 = bool(re.search(r"call \$" + FN_PREFIX_RE + r"wipe_u32_arr\b", caller_body))
            folded_ok = (not dangling) and u32_ok and caller_calls_u32
            detail = (
                "folded into wipe_u32_arr (Ed25519KeyPair__wipe -> wipe_u32_arr)"
                if folded_ok else
                "unexpected omission (dangling=%d u32_ok=%s caller_ok=%s)" % (len(dangling), u32_ok, caller_calls_u32)
            )
            print("%-8s [%s] %-24s %s" % ("PASS" if folded_ok else "FAIL", target, name + " zero-stores", detail))
            ok = ok and folded_ok
            continue
        print("MISSING  [%s] %s (not emitted; dead-code eliminated or renamed?)" % (target, name))
        ok = False
    for name, rules in REQUIRED_WIPE_CHECKS.items():
        if name not in funcs:
            print("MISSING  [%s] %s" % (target, name))
            ok = False
            continue
        calls = re.findall(r"call \$" + FN_PREFIX_RE + r"(\w+)", funcs[name])
        rule_ok = True
        parts = []
        for label, weights, minimum in rules:
            score = sum(calls.count(callee) * w for callee, w in weights.items())
            if score < minimum:
                rule_ok = False
            parts.append("%s=%d (min %d)" % (label, score, minimum))
        print("%-8s [%s] %-24s %s" % ("PASS" if rule_ok else "FAIL", target, name + " wipes", ", ".join(parts)))
        ok = ok and rule_ok
    return ok


def main():
    ok = True
    for target in TARGETS:
        if not check_target(target):
            ok = False
    print("RESULT:", "PASS" if ok else "FAIL")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
