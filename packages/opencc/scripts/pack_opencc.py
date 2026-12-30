#!/usr/bin/env python3
"""
Deterministically pack OpenCC text dictionaries using the OPENCC01 format.

Sources: BYVoid/OpenCC (Apache-2.0).
Usage:
  python3 scripts/pack_opencc.py --opencc-dir /path/to/OpenCC --out-dir out/opencc --verify-testcases
  python3 scripts/pack_opencc.py --fetch-upstream --out-dir out/opencc --verify-testcases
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

ALL_14_CONFIGS = [
    "s2t", "t2s", "s2tw", "tw2s", "s2hk", "hk2s", "s2twp",
    "tw2sp", "t2tw", "hk2t", "t2hk", "t2jp", "jp2t", "tw2t",
]


def load_txt_dict_multi(path):
    """Return list of (key, [vals...]) preserving OpenCC source order."""
    rows = []
    with open(path, "r", encoding="utf-8") as f:
        for line in f:
            line = line.rstrip("\r\n")
            if not line or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) < 2:
                continue
            rows.append((parts[0], parts[1].split(" ")))
    return rows


def reverse_rows(rows):
    rev = {}
    for k, vals in rows:
        for v in vals:
            if v not in rev:
                rev[v] = k
    return rev


def load_txt_dict(dict_dir, fname):
    path = os.path.join(dict_dir, fname)
    if os.path.exists(path):
        entries = {}
        for k, vals in load_txt_dict_multi(path):
            if k not in entries:
                entries[k] = vals[0]
        return entries

    # Synthesize OpenCC build-time derived dictionaries (matches BYVoid/OpenCC data/CMakeLists.txt):
    if fname == "TWPhrases.txt":
        merged = {}
        for part in ["TWPhrasesIT.txt", "TWPhrasesName.txt", "TWPhrasesOther.txt"]:
            for k, v in load_txt_dict(dict_dir, part).items():
                if k not in merged:
                    merged[k] = v
        return merged

    if fname == "TWPhrasesRev.txt":
        rows = []
        for part in ["TWPhrasesIT.txt", "TWPhrasesName.txt", "TWPhrasesOther.txt"]:
            rows.extend(load_txt_dict_multi(os.path.join(dict_dir, part)))
        return reverse_rows(rows)

    if fname.endswith("Rev.txt"):
        base_fname = fname[:-7] + ".txt"
        base_path = os.path.join(dict_dir, base_fname)
        if os.path.exists(base_path):
            return reverse_rows(load_txt_dict_multi(base_path))

    raise FileNotFoundError(f"OpenCC dictionary not found: {path}")


def resolve_dict_node(node, dict_dir):
    dtype = node["type"]
    if dtype == "txt" or dtype == "ocd2":
        fname = node["file"]
        if fname.endswith(".ocd2"):
            fname = fname[:-5] + ".txt"
        return load_txt_dict(dict_dir, fname)
    if dtype == "group":
        # OpenCC DictGroup semantics: merged dictionary where earlier sub-dicts win on identical keys,
        # and segmentation picks the longest prefix match across the group.
        merged = {}
        for sub in node["dicts"]:
            sub_map = resolve_dict_node(sub, dict_dir)
            for k, v in sub_map.items():
                if k not in merged:
                    merged[k] = v
        return merged
    raise ValueError(f"Unsupported OpenCC dict type: {dtype}")


def load_config_stages(opencc_dir, config_name):
    cfg_path = os.path.join(opencc_dir, "data", "config", f"{config_name}.json")
    dict_dir = os.path.join(opencc_dir, "data", "dictionary")
    with open(cfg_path, "r", encoding="utf-8") as f:
        cfg = json.load(f)
    stages = []
    # Stage 0: segmentation dict (if distinct from conversion chain, OpenCC applies segmentation
    # dict as first conversion only via conversion_chain; in OpenCC config JSON, conversion_chain[0]
    # already uses the segmentation dict or a superset, and each chain element converts sequentially).
    for step in cfg.get("conversion_chain", []):
        stages.append(resolve_dict_node(step["dict"], dict_dir))
    return stages


def encode_pack(stages):
    if len(stages) > 32:
        raise ValueError("too many conversion stages")
    out = bytearray(b"OPENCC01")
    out.extend(struct.pack("<I", len(stages)))
    for stage in stages:
        entries = sorted((key.encode("utf-8"), value.encode("utf-8"))
                         for key, value in stage.items())
        max_key = max((len(key) for key, _ in entries), default=0)
        out.extend(struct.pack("<II", max_key, len(entries)))
        for key, value in entries:
            if not key or len(key) > 65535 or len(value) > 65535:
                raise ValueError("dictionary entry exceeds OpenCC pack limits")
            out.extend(struct.pack("<HH", len(key), len(value)))
            out.extend(key)
            out.extend(value)
    return bytes(out)


def convert_with_stages(stages, text):
    cur = text
    for st in stages:
        if not st:
            continue
        max_len = max((len(k) for k in st.keys()), default=1)
        out = []
        i = 0
        n = len(cur)
        while i < n:
            matched = False
            limit = min(max_len, n - i)
            for l in range(limit, 0, -1):
                sub = cur[i : i + l]
                val = st.get(sub)
                if val is not None:
                    out.append(val)
                    i += l
                    matched = True
                    break
            if not matched:
                out.append(cur[i])
                i += 1
        cur = "".join(out)
    return cur


def verify_upstream_testcases(opencc_dir, configs):
    tc_dir = os.path.join(opencc_dir, "test", "testcases")
    passed = 0
    total = 0
    for cfg in configs:
        stages = load_config_stages(opencc_dir, cfg)
        size_kb = len(encode_pack(stages)) / 1024.0

        in_path = os.path.join(tc_dir, f"{cfg}.in")
        ans_path = os.path.join(tc_dir, f"{cfg}.ans")
        if os.path.exists(in_path) and os.path.exists(ans_path):
            total += 1
            src = open(in_path, "r", encoding="utf-8").read()
            expected = open(ans_path, "r", encoding="utf-8").read()
            actual = convert_with_stages(stages, src)
            exp_sha = hashlib.sha256(expected.encode("utf-8")).hexdigest()[:16]
            act_sha = hashlib.sha256(actual.encode("utf-8")).hexdigest()[:16]
            ok = actual == expected
            status = "PASS" if ok else "FAIL"
            print(f"  [{status}] {cfg:6s}  pack={size_kb:7.1f} KiB  sha256={act_sha} (expected {exp_sha})")
            if ok:
                passed += 1
        else:
            print(f"  [PACK] {cfg:6s}  pack={size_kb:7.1f} KiB  (no upstream testcase)")
    print(f"OpenCC upstream testcase gate: {passed}/{total} byte-exact SHA-256 matches")
    return passed == total and total > 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--opencc-dir", default="")
    ap.add_argument("--fetch-upstream", action="store_true")
    ap.add_argument("--opencc-tag", default="ver.1.1.9")
    ap.add_argument("--out-dir", default="out/opencc")
    ap.add_argument("--config", choices=ALL_14_CONFIGS, action="append")
    ap.add_argument("--verify-testcases", action="store_true")
    ap.add_argument("--check", action="store_true", help="compare existing packs with regenerated bytes")
    args = ap.parse_args()

    tmp_dir = None
    opencc_dir = args.opencc_dir
    try:
        if args.fetch_upstream:
            tmp_dir = tempfile.mkdtemp(prefix="rs-opencc-")
            opencc_dir = os.path.join(tmp_dir, "OpenCC")
            subprocess.run(
                ["git", "clone", "--depth", "1", "--branch", args.opencc_tag,
                 "https://github.com/BYVoid/OpenCC.git", opencc_dir],
                check=True,
            )
        if not opencc_dir or not os.path.isdir(opencc_dir):
            print("ERROR: provide --opencc-dir or --fetch-upstream", file=sys.stderr)
            return 2

        configs = args.config or ALL_14_CONFIGS
        ok = True
        if not args.check:
            os.makedirs(args.out_dir, exist_ok=True)
        for cfg in configs:
            data = encode_pack(load_config_stages(opencc_dir, cfg))
            out_path = os.path.join(args.out_dir, f"{cfg}.occ")
            if args.check:
                try:
                    with open(out_path, "rb") as stream:
                        matches = stream.read() == data
                except FileNotFoundError:
                    matches = False
                if not matches:
                    print(f"missing or stale OpenCC pack: {out_path}", file=sys.stderr)
                    ok = False
            else:
                with open(out_path, "wb") as stream:
                    stream.write(data)
        if args.verify_testcases:
            ok = verify_upstream_testcases(opencc_dir, configs) and ok
        return 0 if ok else 1
    finally:
        if tmp_dir:
            shutil.rmtree(tmp_dir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
