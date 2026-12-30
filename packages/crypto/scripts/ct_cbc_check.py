#!/usr/bin/env python3
"""Standalone constant-time SSA gate for AES-CBC PKCS#7 unpadding (`cbc_pkcs7_check_ct`).

Reuses the SSA build and branch-scanning helpers from `packages/crypto/audit/ct_ssa_check.py`
without modifying anything under `packages/crypto/audit/`. Verifies that `cbc_pkcs7_check_ct`
is emitted and contains zero secret-dependent conditional branches (`jnz`) in both Native and
Wasm32 `--release` QBE SSA builds of `packages/crypto/wasm_smoke`.

Usage: python3 -B packages/crypto/scripts/ct_cbc_check.py   (exit status 0 = pass)
"""
import os
import sys

sys.dont_write_bytecode = True

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
PKG_DIR = os.path.dirname(SCRIPT_DIR)
sys.path.insert(0, os.path.join(PKG_DIR, "audit"))

import ct_ssa_check  # noqa: E402

CBC_CT_FUNCS = ("cbc_pkcs7_check_ct",)


def check_target(target):
    print("=== target: %s ===" % target)
    try:
        src = ct_ssa_check.build_ssa(target)
    except Exception as exc:
        print("FAIL     [%s] %-24s %s" % (target, "ssa build", exc))
        return False
    funcs = ct_ssa_check.extract_symbols(src, ct_ssa_check.FN_PREFIX_RE)
    ok = True
    for name in CBC_CT_FUNCS:
        if name not in funcs:
            print("MISSING  [%s] %s (not emitted; inlined or renamed?)" % (target, name))
            ok = False
            continue
        bad = ct_ssa_check.data_branches(funcs[name])
        print("%-8s [%s] %-24s %s" % ("PASS" if not bad else "FAIL", target, name, "; ".join(bad[:4])))
        ok = ok and not bad
    return ok


def main():
    ok = True
    for target in ct_ssa_check.TARGETS:
        if not check_target(target):
            ok = False
    print("RESULT:", "PASS" if ok else "FAIL")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
