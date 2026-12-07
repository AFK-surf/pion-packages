#!/usr/bin/env python3
"""First pages of hayro's own test PDFs (`tests/pdfs/custom/*.pdf` at the pinned commit): Folio wasm32 against the
unmodified Rust product worker built for wasm32 (+simd128) with the product's Rust 1.95.0, at 256 and 1024 px.

    custom_review.py --out DIR [--hayro DIR] [--sizes 256,1024] [--jobs 4] [--offline]

Builds into --out (outside the repository): `folio-cli.wasm` with PIONC, and the product worker crate
`rust-oracle/monoid-pdf-wasm` with `cargo +1.95.0` (`--toolchain`; `wasm-release`, `+simd128`; the crate's own lock). Without --hayro,
the PDFs are fetched by a sparse, blob-filtered clone of https://github.com/LaurenzV/hayro at the commit pinned in
corpus/README.md into --out/hayro.

Writes --out/custom.tsv, one row per PDF and size:

    file  px  oracle_status  folio_status  oracle_sha256  folio_sha256  verdict

and prints the counts per verdict. Verdicts:
    match         Folio `ok`, same size and RGBA SHA-256 as the oracle
    OK_DIFFERS    Folio `ok`, different size or pixels: a silent mismatch
    partial_same  Folio `partial:unsupported`, pixels nevertheless equal
    partial       Folio `partial:unsupported`, pixels differ (the page reports what it could not draw)
    both_error    neither engine renders the page
    folio_error   only Folio fails (an error status, a crash or a timeout)
    oracle_error  only the oracle fails
Exit status 1 when any row is OK_DIFFERS. Zero dependencies (Python 3.8+).
"""
import argparse
import collections
import concurrent.futures
import os
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
HAYRO_URL = "https://github.com/LaurenzV/hayro"
HAYRO_COMMIT = "3f3825c3e50bb41ed6ec6c3f4b6007978bd13def"
FIELDS = 8


def fetch_hayro(dest):
    if (dest / "tests" / "pdfs" / "custom").is_dir():
        return
    dest.mkdir(parents=True, exist_ok=True)
    git = ["git", "-C", str(dest)]
    subprocess.run(["git", "init", "-q", str(dest)], check=True)
    subprocess.run([*git, "remote", "add", "origin", HAYRO_URL], check=True)
    subprocess.run([*git, "sparse-checkout", "set", "--no-cone", "/tests/pdfs/custom/*.pdf"], check=True)
    subprocess.run([*git, "fetch", "-q", "--depth", "1", "--filter=blob:none", "origin", HAYRO_COMMIT], check=True)
    subprocess.run([*git, "checkout", "-q", "FETCH_HEAD"], check=True)


def build(args):
    folio = args.out / "folio-cli.wasm"
    subprocess.run([args.pionc, "build", "--target", "wasm32", "-o", str(folio), str(ROOT / "packages/folio/cli")],
                   cwd=ROOT, check=True)
    crate = HERE / "rust-oracle" / "monoid-pdf-wasm"
    target = args.out / "cargo-target"
    cargo = ["cargo"] + ([f"+{args.toolchain}"] if args.toolchain else [])
    cmd = [*cargo, "build", "--locked", "--profile", "wasm-release", "--target", "wasm32-unknown-unknown",
           "--manifest-path", str(crate / "Cargo.toml"), "--target-dir", str(target)]
    if args.offline:
        cmd.append("--offline")
    subprocess.run(cmd, check=True, env={**os.environ, "CARGO_ENCODED_RUSTFLAGS": "-Ctarget-feature=+simd128"})
    oracle = target / "wasm32-unknown-unknown" / "wasm-release" / "stillfail_pdf_wasm.wasm"
    node = os.environ.get("NODE", "node")
    return [node, args.pion_wasm_rt, str(folio)], [node, str(HERE / "rust-oracle" / "run_wasm.mjs"), str(oracle)]


def first_page(command, path, px, timeout):
    """(status, width, height, sha) of page 0; a crash or a timeout is an error status."""
    try:
        proc = subprocess.run([*command, "--px", str(px), "--pages", "0", str(path)], capture_output=True,
                              timeout=timeout)
    except subprocess.TimeoutExpired:
        return ("error:timeout", "-", "-", "-")
    lines = [line for line in proc.stdout.decode("utf-8", "replace").split("\n") if line]
    if not lines:
        return (f"error:crash:exit{proc.returncode}", "-", "-", "-")
    fields = lines[0].split("\t")
    if len(fields) != FIELDS:
        return ("error:malformed", "-", "-", "-")
    return (fields[7], fields[2], fields[3], fields[6])


def verdict(oracle, folio):
    o_ok = oracle[0] == "ok"
    if folio[0] == "ok":
        if not o_ok:
            return "OK_DIFFERS"
        return "match" if folio[1:] == oracle[1:] else "OK_DIFFERS"
    if folio[0].startswith("partial"):
        if not o_ok:
            return "oracle_error"
        return "partial_same" if folio[1:] == oracle[1:] else "partial"
    return "both_error" if not o_ok else "folio_error"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="build and report directory outside this checkout")
    parser.add_argument("--hayro", type=Path, help="an existing hayro checkout at the pinned commit")
    parser.add_argument("--sizes", default="256,1024")
    parser.add_argument("--jobs", type=int, default=4)
    parser.add_argument("--timeout", type=float, default=300.0, help="seconds per page and engine")
    parser.add_argument("--pionc", default=os.environ.get("PIONC", "pionc"))
    parser.add_argument("--pion-wasm-rt", default=os.environ.get("PION_WASM_RT"), help="pinned pion_wasm_rt.mjs")
    parser.add_argument("--offline", action="store_true", help="build the Rust worker offline")
    parser.add_argument("--toolchain", default=os.environ.get("FOLIO_ORACLE_TOOLCHAIN", "1.95.0"),
                        help="rustup toolchain of the product build (goldens/README.md); empty for the default")
    args = parser.parse_args()
    args.out = args.out.resolve()
    if args.out == ROOT or ROOT in args.out.parents:
        parser.error("--out must be outside the repository")
    if not args.pion_wasm_rt or not Path(args.pion_wasm_rt).is_file():
        parser.error("set PION_WASM_RT or pass --pion-wasm-rt pointing to pion_wasm_rt.mjs")
    args.pion_wasm_rt = str(Path(args.pion_wasm_rt).resolve())
    if Path(args.pionc).is_file():
        args.pionc = str(Path(args.pionc).resolve())
    sizes = [int(s) for s in args.sizes.split(",") if s]
    args.out.mkdir(parents=True, exist_ok=True)
    hayro = args.hayro.resolve() if args.hayro else args.out / "hayro"
    if not args.hayro:
        fetch_hayro(hayro)
    pdfs = sorted((hayro / "tests" / "pdfs" / "custom").glob("*.pdf"))
    if not pdfs:
        parser.exit(1, f"no PDFs under {hayro}/tests/pdfs/custom\n")
    folio, oracle = build(args)

    jobs = [(pdf, px) for pdf in pdfs for px in sizes]

    def run(job):
        pdf, px = job
        return pdf, px, first_page(oracle, pdf, px, args.timeout), first_page(folio, pdf, px, args.timeout)

    counts = collections.defaultdict(collections.Counter)
    rows = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        for pdf, px, o, f in pool.map(run, jobs):
            v = verdict(o, f)
            counts[px][v] += 1
            rows.append((pdf.name, px, o[0], f[0], o[3], f[3], v))
    with (args.out / "custom.tsv").open("w", encoding="utf-8") as out:
        print("file\tpx\toracle_status\tfolio_status\toracle_sha256\tfolio_sha256\tverdict", file=out)
        for row in rows:
            print(*row, sep="\t", file=out)
    print(f"{len(pdfs)} PDFs, first page")
    for px in sizes:
        print(px, " ".join(f"{k}={v}" for k, v in sorted(counts[px].items())))
    print(args.out / "custom.tsv")
    bad = sum(c["OK_DIFFERS"] for c in counts.values())
    if bad:
        parser.exit(1, f"{bad} rows are ok but differ from the oracle\n")


if __name__ == "__main__":
    main()
