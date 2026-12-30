#!/usr/bin/env python3
"""Run all 10 SQLite RIIP M0 hot-loop benchmarks (C -O2 vs Pion --release) + A/A noise + 2-point alloc/rc profile."""

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.dirname(os.path.dirname(SCRIPT_DIR))
BENCH_COMPARE = os.path.join(REPO_ROOT, "scripts", "bench_compare.py")

BENCHMARKS = [
    ("varint_decode", "1-9B Varint Decode", 4500),
    ("record_hdr_decode", "Record Header Decode (6-col)", 15000),
    ("key_cmp_binary", "Composite Key Compare (BINARY)", 30000),
    ("key_cmp_nocase", "Composite Key Compare (NOCASE)", 20000),
    ("int64_double_cmp", "Int64 vs Double Exact Compare", 35000),
    ("btree_slot_bsearch", "B-Tree 4KB Page Slot BSearch", 14000),
    ("wal_checksum", "WAL 32-bit Rolling Checksum", 18000),
    ("btree_page_defrag", "B-Tree 4KB Page Defragment", 450000),
    ("vdbe_loop_dispatch", "VDBE Bytecode Loop Dispatch", 250),
    ("xchacha20_page_aead", "XChaCha20-Poly1305 4KB Page AEAD (C scalar vs Pion crypto_accel)", 35000),
]

# Two-point round counts (R1, R2 = 2*R1) to mathematically isolate per-round inner-loop alloc/RC from setup
PROFILE_R1 = {
    "varint_decode": 50,
    "record_hdr_decode": 100,
    "key_cmp_binary": 200,
    "key_cmp_nocase": 200,
    "int64_double_cmp": 200,
    "btree_slot_bsearch": 100,
    "wal_checksum": 100,
    "btree_page_defrag": 1000,
    "vdbe_loop_dispatch": 2,
    "xchacha20_page_aead": 200,
}


def run_bench_compare(title: str, impls: list[str], warmup: int, rounds: int, ops: int, json_out: str) -> dict:
    cmd = [
        sys.executable, BENCH_COMPARE,
        "--title", title,
        "--warmup", str(warmup),
        "--rounds", str(rounds),
        "--baseline", impls[0].split("=")[0],
        "--ops", str(ops),
        "--json-out", json_out,
    ]
    for imp in impls:
        cmd.extend(["--impl", imp])
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL)
    with open(json_out, encoding="utf-8") as f:
        return json.load(f)


def parse_ops(bin_path: str, name: str, rounds: int) -> int:
    out = subprocess.check_output([bin_path, name, str(rounds)], text=True).strip().split()
    return int(out[1])


def run_pion_profile_once(pionc: str, pkg_dir: str, name: str, prof_rounds: int, prof_json: str) -> dict:
    cmd = [
        pionc, "run", "--release",
        "--profile=alloc,rc",
        "--profile-out", prof_json,
        pkg_dir, "--", name, str(prof_rounds),
    ]
    proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if proc.returncode != 0 or not os.path.exists(prof_json):
        raise RuntimeError(f"pionc --profile=alloc,rc failed for {name} (rounds={prof_rounds}): {proc.stderr.strip()}")
    with open(prof_json, encoding="utf-8") as f:
        data = json.load(f)

    # Strict schema validation against Pion profile.pion v1 schema
    for req_key in ("managed", "backing", "rc"):
        if req_key not in data or not isinstance(data[req_key], dict):
            raise RuntimeError(f"missing required profile field {req_key!r} in {prof_json}; keys={list(data.keys())}")
    m = data["managed"]
    b = data["backing"]
    rc = data["rc"]
    for k in ("alloc_bytes", "alloc_count", "inuse_bytes"):
        if k not in m:
            raise RuntimeError(f"missing managed.{k} in {prof_json}")
    for k in ("alloc_bytes", "alloc_count"):
        if k not in b:
            raise RuntimeError(f"missing backing.{k} in {prof_json}")
    for k in ("inc", "dec", "atomic_inc", "atomic_dec", "destroy"):
        if k not in rc:
            raise RuntimeError(f"missing rc.{k} in {prof_json}")

    total_rc_ops = rc["inc"] + rc["dec"] + rc["atomic_inc"] + rc["atomic_dec"]
    return {
        "managed_alloc_bytes": m["alloc_bytes"],
        "managed_alloc_count": m["alloc_count"],
        "managed_inuse_bytes": m["inuse_bytes"],
        "backing_alloc_bytes": b["alloc_bytes"],
        "backing_alloc_count": b["alloc_count"],
        "rc_ops": total_rc_ops,
        "rc_destroy": rc["destroy"],
        "hints": [h.get("code", str(h)) if isinstance(h, dict) else str(h) for h in data.get("hints", [])],
        "top_functions": data.get("top_functions", [])[:3],
    }


def run_pion_profile_diff(pionc: str, pkg_dir: str, name: str, r1: int, td: str) -> dict:
    r2 = r1 * 2
    p1 = run_pion_profile_once(pionc, pkg_dir, name, r1, os.path.join(td, f"{name}.r1.prof.json"))
    p2 = run_pion_profile_once(pionc, pkg_dir, name, r2, os.path.join(td, f"{name}.r2.prof.json"))
    dr = r2 - r1
    return {
        "r1": r1,
        "r2": r2,
        "total_r1_managed_bytes": p1["managed_alloc_bytes"],
        "total_r1_backing_bytes": p1["backing_alloc_bytes"],
        "total_r1_rc_ops": p1["rc_ops"],
        "inner_managed_bytes_per_round": round((p2["managed_alloc_bytes"] - p1["managed_alloc_bytes"]) / dr, 2),
        "inner_backing_bytes_per_round": round((p2["backing_alloc_bytes"] - p1["backing_alloc_bytes"]) / dr, 2),
        "inner_alloc_count_per_round": round((p2["managed_alloc_count"] - p1["managed_alloc_count"]) / dr, 2),
        "inner_rc_ops_per_round": round((p2["rc_ops"] - p1["rc_ops"]) / dr, 2),
        "inuse_bytes_end": p2["managed_inuse_bytes"],
        "hints": p2["hints"],
        "top_functions": p2["top_functions"],
    }


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--pionc", default=os.environ.get("PIONC", shutil.which("pionc") or ""))
    parser.add_argument("--cc", default=os.environ.get("CC", "gcc"))
    parser.add_argument("--warmup", type=int, default=1)
    parser.add_argument("--rounds", type=int, default=5)
    parser.add_argument("--json-out", default=None)
    args = parser.parse_args()

    if not args.pionc or not os.path.isfile(args.pionc):
        print("error: specify --pionc or PIONC env var", file=sys.stderr)
        return 2

    with tempfile.TemporaryDirectory(prefix="sqlite_hotloops_run_") as td:
        c_bin = os.path.join(td, "bench_c")
        p_bin = os.path.join(td, "bench_pion")

        subprocess.run(
            [args.cc, "-O2", "-Wall", "-Wextra",
             os.path.join(SCRIPT_DIR, "c", "sqlite_hotloops.c"), "-lm", "-o", c_bin],
            check=True,
        )
        subprocess.run(
            [args.pionc, "build", "--release", "-o", p_bin, os.path.join(SCRIPT_DIR, "pion")],
            check=True,
        )

        # 1. A/A noise calibration on varint_decode
        ops_aa = parse_ops(c_bin, "varint_decode", 4500)
        aa_c = run_bench_compare(
            "A/A Noise (C -O2)",
            [f"c_a={c_bin} varint_decode 4500", f"c_b={c_bin} varint_decode 4500"],
            args.warmup, args.rounds, ops_aa, os.path.join(td, "aa_c.json"),
        )
        aa_p = run_bench_compare(
            "A/A Noise (Pion --release)",
            [f"pion_a={p_bin} varint_decode 4500", f"pion_b={p_bin} varint_decode 4500"],
            args.warmup, args.rounds, ops_aa, os.path.join(td, "aa_p.json"),
        )
        aa_c_pct = abs(1.0 - aa_c["results"][1]["median_ms"] / aa_c["results"][0]["median_ms"]) * 100.0
        aa_p_pct = abs(1.0 - aa_p["results"][1]["median_ms"] / aa_p["results"][0]["median_ms"]) * 100.0

        rows = []
        for name, label, default_rounds in BENCHMARKS:
            ops = parse_ops(c_bin, name, default_rounds)
            rep = run_bench_compare(
                label,
                [f"c={c_bin} {name} {default_rounds}", f"pion={p_bin} {name} {default_rounds}"],
                args.warmup, args.rounds, ops, os.path.join(td, f"{name}.json"),
            )
            c_res = rep["results"][0]
            p_res = rep["results"][1]
            ratio = p_res["median_ms"] / c_res["median_ms"]
            prof = run_pion_profile_diff(
                args.pionc,
                os.path.join(SCRIPT_DIR, "pion"),
                name,
                PROFILE_R1[name],
                td,
            )
            rows.append({
                "name": name,
                "label": label,
                "rounds": default_rounds,
                "ops": ops,
                "sha256": rep["sha256"],
                "c_median_ms": c_res["median_ms"],
                "c_min_ms": c_res["min_ms"],
                "c_p95_ms": c_res["p95_ms"],
                "c_ns_per_op": c_res["ns_per_op"],
                "c_peak_rss_bytes": c_res["peak_rss_bytes"],
                "pion_median_ms": p_res["median_ms"],
                "pion_min_ms": p_res["min_ms"],
                "pion_p95_ms": p_res["p95_ms"],
                "pion_ns_per_op": p_res["ns_per_op"],
                "pion_peak_rss_bytes": p_res["peak_rss_bytes"],
                "pion_over_c": round(ratio, 3),
                "profile": prof,
            })

        full = {
            "aa_noise": {
                "c_delta_pct": round(aa_c_pct, 2),
                "pion_delta_pct": round(aa_p_pct, 2),
            },
            "benchmarks": rows,
        }
        if args.json_out:
            with open(args.json_out, "w", encoding="utf-8") as f:
                json.dump(full, f, indent=2)
                f.write("\n")

        print(json.dumps(full, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
