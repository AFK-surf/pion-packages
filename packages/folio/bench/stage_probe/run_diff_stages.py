#!/usr/bin/env python3
"""Build the 5-stage FNV-1a instrumented native+wasm oracles and reproduce diff-stages-57.tsv."""
import argparse
import collections
import csv
import json
import os
import pathlib
import shutil
import subprocess
import sys


STAGES = ["image_input", "outline", "line", "strip_alpha", "image_sample"]


def run(cmd, env=None):
    subprocess.run(cmd, env=env, check=True)


def parse_golden(path):
    rows = {}
    with open(path, encoding="utf-8") as handle:
        for lineno, raw in enumerate(handle, 1):
            line = raw.rstrip("\r\n")
            if not line:
                continue
            cols = line.split("\t")
            if len(cols) != 10:
                raise SystemExit(f"{path}:{lineno}: expected 10 columns, got {len(cols)}")
            key = (cols[0], cols[1], cols[3])
            if key in rows:
                raise SystemExit(f"{path}:{lineno}: duplicate golden key {key}")
            rows[key] = cols
    return rows


def derive_golden_diffs(native_golden_path, wasm_golden_path, by_id):
    nat_rows = parse_golden(native_golden_path)
    wasm_rows = parse_golden(wasm_golden_path)
    if set(nat_rows) != set(wasm_rows):
        only_nat = sorted(set(nat_rows) - set(wasm_rows))[:5]
        only_wasm = sorted(set(wasm_rows) - set(nat_rows))[:5]
        raise SystemExit(
            f"golden key mismatch between {native_golden_path} and {wasm_golden_path}: "
            f"only_native={only_nat} only_wasm={only_wasm}"
        )

    diffs = []
    for key, nat in nat_rows.items():
        wasm = wasm_rows[key]
        px, doc_id, page = key
        if doc_id not in by_id:
            raise SystemExit(f"golden entry {doc_id!r} missing from manifest")
        if nat[9] != wasm[9] or nat[4:8] != wasm[4:8]:
            raise SystemExit(
                f"metadata/status mismatch on {key}: native={(nat[9], nat[4:8])} wasm={(wasm[9], wasm[4:8])}"
            )
        if nat[9] != "ok" or nat[8] == wasm[8]:
            continue
        diffs.append(
            {
                "px": px,
                "id": doc_id,
                "bucket": by_id[doc_id]["bucket"],
                "page": page,
                "nat_sha": nat[8],
                "wasm_sha": wasm[8],
            }
        )
    return diffs


def resolve_pdf(entry, corpus_dir, cache_dir):
    source = entry["source"]
    if source["kind"] == "selfmade":
        return str(corpus_dir / source["path"])
    return os.path.join(cache_dir, "sha256", entry["sha256"])


def check_clean_workdir(workdir):
    p = pathlib.Path(workdir).resolve()
    if p.exists():
        if not p.is_dir():
            raise SystemExit(f"refusing non-directory workdir: {p}")
        if any(p.iterdir()):
            raise SystemExit(f"refusing to reuse non-empty workdir: {p}")
    return p


def main(argv=None):
    here = pathlib.Path(__file__).resolve().parent
    bench_dir = here.parent
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native-golden", default=str(bench_dir / "goldens/native-x86_64.tsv"))
    parser.add_argument("--wasm-golden", default=str(bench_dir / "goldens/wasm32-simd128.tsv"))
    parser.add_argument("--diffs", help="optional precomputed diffs TSV override instead of comparing goldens")
    parser.add_argument("--manifest", default=str(bench_dir / "corpus/manifest.json"))
    parser.add_argument("--cache", default=os.environ.get("FOLIO_CORPUS_DIR") or os.path.expanduser("~/.cache/folio-corpus"))
    parser.add_argument("--workdir", default=os.path.expanduser("~/.cache/folio-stage-probe"))
    parser.add_argument("--wasm-opt", default=os.environ.get("PION_WASM_OPT") or shutil.which("wasm-opt") or "")
    parser.add_argument("--out", default=str(bench_dir / "reports/diff-stages-57.tsv"))
    args = parser.parse_args(argv)

    # Preflight checks before building anything.
    if not args.wasm_opt or not os.path.exists(args.wasm_opt):
        raise SystemExit("wasm-opt is required (pass --wasm-opt or set PION_WASM_OPT)")
    workdir = check_clean_workdir(args.workdir)

    manifest_path = pathlib.Path(args.manifest).resolve()
    if not manifest_path.is_file():
        raise SystemExit(f"manifest not found: {manifest_path}")
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    by_id = {entry["id"]: entry for entry in manifest["entries"]}
    corpus_dir = manifest_path.parent

    if args.diffs:
        if not os.path.isfile(args.diffs):
            raise SystemExit(f"diffs file not found: {args.diffs}")
        with open(args.diffs, encoding="utf-8") as handle:
            rows = list(csv.DictReader(handle, delimiter="\t"))
    else:
        for gpath in (args.native_golden, args.wasm_golden):
            if not os.path.isfile(gpath):
                raise SystemExit(f"golden file not found: {gpath}")
        rows = derive_golden_diffs(args.native_golden, args.wasm_golden, by_id)

    for row in rows:
        pdf = resolve_pdf(by_id[row["id"]], corpus_dir, args.cache)
        if not os.path.isfile(pdf):
            raise SystemExit(f"missing corpus file for {row['id']}: {pdf} (run corpus/fetch.py first)")

    run([sys.executable, str(here / "setup_probe.py"), "--workdir", str(workdir)])

    env_nat = dict(os.environ, CARGO_TARGET_DIR=str(workdir / "target-nat"))
    run(["cargo", "build", "--manifest-path", str(workdir / "rust-oracle/Cargo.toml"), "--release", "--offline"], env=env_nat)

    env_wasm = dict(os.environ, CARGO_TARGET_DIR=str(workdir / "target-wasm"), PION_WASM_OPT=args.wasm_opt)
    run(["sh", str(workdir / "rust-oracle/monoid-pdf-wasm/build.sh"), str(workdir / "wasm-out")], env=env_wasm)

    diff_bin = workdir / "rgba_diff"
    run(["cc", "-O3", str(here / "rgba_diff.c"), "-o", str(diff_bin)])

    nat_bin = workdir / "target-nat/release/folio-rust-oracle"
    wasm_bin = workdir / "wasm-out/pdf-worker.wasm"
    dump_mjs = here / "dump_probe.mjs"
    frames_dir = workdir / "frames"
    frames_dir.mkdir(parents=True, exist_ok=True)
    out_path = pathlib.Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)

    summary = []
    with open(out_path, "w", encoding="utf-8") as out_tsv:
        out_tsv.write(
            "px\tid\tbucket\tpage\tw\th\ttotal_px\tdiff_px\tdiff_pct\tmax_ch_diff\t"
            "diff_ch_1\tdiff_ch_2\tdiff_ch_3plus\tmean_abs_ch_nonzero\tfirst_xy\t"
            "nat_rgba_xy\twasm_rgba_xy\tfirst_diverging_stage\timage_input_eq\t"
            "outline_eq\tline_eq\tstrip_alpha_eq\timage_sample_eq\tnat_probes\twasm_probes\n"
        )
        for row in rows:
            px = int(row["px"])
            doc_id = row["id"]
            bucket = row["bucket"]
            page = int(row["page"])
            pdf = resolve_pdf(by_id[doc_id], corpus_dir, args.cache)

            nat_env = dict(os.environ, FOLIO_PROBE_DIR=str(frames_dir))
            nat_proc = subprocess.run(
                [str(nat_bin), "--px", str(px), "--pages", str(page), pdf],
                env=nat_env, check=True, capture_output=True, text=True,
            )
            nat_lines = [line for line in nat_proc.stderr.splitlines() if line.startswith("probe\t")]
            if len(nat_lines) != 1:
                raise RuntimeError(f"expected 1 native probe line, got: {nat_proc.stderr}")
            np = nat_lines[0].split("\t")
            nw, nh, nat_sha = int(np[2]), int(np[3]), np[4]
            nat_stages = np[5:10]
            if nat_sha != row["nat_sha"]:
                raise AssertionError(f"native sha mismatch on {px} {doc_id} p{page}: {nat_sha} != {row['nat_sha']}")
            nat_rgba = str(frames_dir / f"nat_{nw}x{nh}_{page}.rgba")

            wasm_rgba = str(frames_dir / f"wasm_{px}_{page}.rgba")
            wasm_proc = subprocess.run(
                ["node", str(dump_mjs), str(wasm_bin), pdf, str(page), str(px), wasm_rgba],
                check=True, capture_output=True, text=True,
            )
            wp = wasm_proc.stdout.strip().split("\t")
            ww, wh, wasm_sha = int(wp[0]), int(wp[1]), wp[2]
            wasm_stages = wp[3:8]
            if (ww, wh) != (nw, nh):
                raise AssertionError(f"dimension mismatch on {px} {doc_id} p{page}")
            if wasm_sha != row["wasm_sha"]:
                raise AssertionError(f"wasm sha mismatch on {px} {doc_id} p{page}: {wasm_sha} != {row['wasm_sha']}")

            diff_proc = subprocess.run(
                [str(diff_bin), nat_rgba, wasm_rgba, str(nw), str(nh)],
                check=True, capture_output=True, text=True,
            )
            os.remove(nat_rgba)
            os.remove(wasm_rgba)
            dp = diff_proc.stdout.strip().split("\t")

            eqs = [nat_stages[i] == wasm_stages[i] for i in range(5)]
            first_stage = "rgba_fine_blend"
            for i, stage in enumerate(STAGES):
                if not eqs[i]:
                    first_stage = stage
                    break

            out_tsv.write(
                f"{px}\t{doc_id}\t{bucket}\t{page}\t{nw}\t{nh}\t"
                + "\t".join(dp) + "\t" + first_stage + "\t"
                + "\t".join("1" if eq else "0" for eq in eqs)
                + "\t" + ",".join(nat_stages) + "\t" + ",".join(wasm_stages) + "\n"
            )
            summary.append((px, doc_id, bucket, page, int(dp[1]), int(dp[3]), first_stage))

    print(f"Completed {len(summary)} differing pages with 0 probe-induced hash changes -> {out_path}")
    print("First diverging stage counts:", collections.Counter(item[-1] for item in summary))
    print("Max channel diff distribution:", collections.Counter(item[5] for item in summary))
    return 0


if __name__ == "__main__":
    sys.exit(main())
