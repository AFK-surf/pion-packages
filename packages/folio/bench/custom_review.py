#!/usr/bin/env python3
"""First pages of hayro's own test PDFs (`tests/pdfs/custom/*.pdf` at the pinned commit): Folio wasm32 against the
unmodified Rust product worker built for wasm32 (+simd128) with the product's Rust 1.95.0, at 256 and 1024 px.

    custom_review.py --out DIR [--hayro DIR] [--sizes 256,1024] [--jobs 4] [--offline]

Builds into --out (outside the repository): `folio-cli.wasm` with PIONC, and the product worker crate
`rust-oracle/monoid-pdf-wasm` with `cargo +1.95.0` (`--toolchain`; `wasm-release`, `+simd128`; the crate's own lock). Without --hayro,
the PDFs are fetched by a sparse, blob-filtered clone of https://github.com/LaurenzV/hayro at the commit pinned in
corpus/README.md into --out/hayro.

`custom_expected.tsv` pins the input: the exact file set, every file's SHA-256 and Folio's expected status
(`ok`, `partial:unsupported` or a document-level `error:` such as the password files). Any other file set or content
fails before anything is built.

Writes --out/custom.tsv, one row per PDF and size:

    file  px  oracle_status  folio_status  oracle_sha256  folio_sha256  verdict

and prints the counts per verdict. Each engine's run is checked like the corpus drivers' (expected.py): exit status
0, only well-formed eight-field page lines of the input's SHA-256, exactly page 0 (or exactly one document line for an
expected document error). Verdicts:
    match           expected `ok`; the whole page line equals the oracle's (size, logical size, RGBA SHA-256)
    OK_DIFFERS      Folio `ok`, but its line differs from the oracle's: a silent mismatch
    partial         expected `partial:unsupported` and reported; the oracle renders the page
    expected_error  expected document error, reported identically by both engines as a document line (page `-`)
    STATUS_CHANGED  a valid run whose Folio status differs from custom_expected.tsv
    RUN_FAILED      either engine broke the contract (exit status, crash, timeout, malformed, missing or extra
                    lines, wrong input hash, oracle not `ok` on a page Folio should draw); the reason is on stderr
Exit status 1 unless every row is match, partial or expected_error. Zero dependencies (Python 3.8+).
"""
import argparse
import collections
import concurrent.futures
import hashlib
import os
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(HERE))
import expected  # noqa: E402

EXPECTED = HERE / "custom_expected.tsv"
HAYRO_URL = "https://github.com/LaurenzV/hayro"
HAYRO_COMMIT = "3f3825c3e50bb41ed6ec6c3f4b6007978bd13def"
GOOD = ("match", "partial", "expected_error")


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


def load_expected(path=None):
    """{file name: (sha256, expected Folio status)}; a repeated name or a bad status is an error."""
    path = path or EXPECTED
    table = {}
    for number, line in enumerate(path.read_text(encoding="utf-8").split("\n"), start=1):
        if not line or line.startswith("#"):
            continue
        name, sha, status = line.split("\t")
        if name in table or not expected.HEX64.match(sha) or not expected.STATUS.match(status):
            raise ValueError(f"{path.name}:{number}: bad or repeated row")
        table[name] = (sha, status)
    return table


def check_inputs(directory, table):
    """Problems of the PDF set under `directory` against the pinned table: missing, extra or changed files."""
    found = {path.name: path for path in directory.glob("*.pdf")}
    problems = [f"missing {name}" for name in sorted(set(table) - set(found))]
    problems += [f"unexpected {name}" for name in sorted(set(found) - set(table))]
    for name in sorted(set(table) & set(found)):
        if hashlib.sha256(found[name].read_bytes()).hexdigest() != table[name][0]:
            problems.append(f"{name}: SHA-256 differs from {EXPECTED.name}")
    return problems


def first_page(command, path, sha, px, timeout):
    """(page line or None, problems) of one engine run on page 0, checked like the corpus drivers'."""
    try:
        proc = subprocess.run([*command, "--px", str(px), "--pages", "0", str(path)], capture_output=True,
                              timeout=timeout)
    except subprocess.TimeoutExpired:
        return None, ["timeout"]
    except OSError as error:
        return None, [f"cannot start: {type(error).__name__}"]
    problems = [] if proc.returncode == 0 else [f"exit status {proc.returncode}"]
    lines, found = expected.parse_page_lines(proc.stdout.decode("utf-8", "replace"), sha)
    problems += found
    if len(lines) != 1 or not (set(lines) <= {0, expected.DOCUMENT}):
        problems.append(f"expected one line for page 0, got pages {sorted(map(str, lines))}")
        return None, problems
    (key, line), = lines.items()
    if key == expected.DOCUMENT and not expected.status_of(line).startswith("error:"):
        problems.append(f"document line with status {expected.status_of(line)}")
    return line, problems


def verdict(want, oracle, folio):
    """(verdict, problems) of one PDF and size from the two checked runs."""
    (o_line, o_problems), (f_line, f_problems) = oracle, folio
    problems = [f"oracle: {p}" for p in o_problems] + [f"folio: {p}" for p in f_problems]
    if problems:
        return "RUN_FAILED", problems
    o_status, f_status = expected.status_of(o_line), expected.status_of(f_line)
    if want.startswith("error:"):
        for who, line in (("oracle", o_line), ("folio", f_line)):
            if field(line, 1) != expected.DOCUMENT:
                return "RUN_FAILED", [f"{who}: {expected.status_of(line)} on page {field(line, 1)}, expected a document line"]
        if o_status == f_status == want and o_line == f_line:
            return "expected_error", []
        if o_status != want:
            return "RUN_FAILED", [f"oracle: status {o_status}, expected {want}"]
        return "STATUS_CHANGED", [f"folio: status {f_status}, expected {want}"]
    if o_status != "ok":
        return "RUN_FAILED", [f"oracle: status {o_status}, expected ok"]
    if f_status == "ok":
        if f_line != o_line:
            return "OK_DIFFERS", ["folio: ok but its page line differs from the oracle's"]
        return ("match", []) if want == "ok" else ("STATUS_CHANGED", [f"folio: ok, expected {want}"])
    if f_status == want:
        return "partial", []
    return "STATUS_CHANGED", [f"folio: status {f_status}, expected {want}"]


def field(line, index):
    return line.split("\t")[index] if line else "-"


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
    table = load_expected()
    directory = hayro / "tests" / "pdfs" / "custom"
    problems = check_inputs(directory, table)
    if problems:
        parser.exit(1, f"{directory}: not the pinned input set ({len(problems)} problems):\n  "
                    + "\n  ".join(problems[:20]) + "\n")
    folio, oracle = build(args)

    jobs = [(name, px) for name in sorted(table) for px in sizes]

    def run(job):
        name, px = job
        path, sha = directory / name, table[name][0]
        return name, px, first_page(oracle, path, sha, px, args.timeout), first_page(folio, path, sha, px, args.timeout)

    counts = collections.defaultdict(collections.Counter)
    rows, failures = [], []
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        for name, px, o, f in pool.map(run, jobs):
            v, why = verdict(table[name][1], o, f)
            counts[px][v] += 1
            failures += [f"{name} at {px}: {p}" for p in why]
            rows.append((name, px, field(o[0], 7), field(f[0], 7), field(o[0], 6), field(f[0], 6), v))
    with (args.out / "custom.tsv").open("w", encoding="utf-8") as out:
        print("file\tpx\toracle_status\tfolio_status\toracle_sha256\tfolio_sha256\tverdict", file=out)
        for row in rows:
            print(*row, sep="\t", file=out)
    print(f"{len(table)} PDFs, first page")
    for px in sizes:
        print(px, " ".join(f"{k}={v}" for k, v in sorted(counts[px].items())))
    print(args.out / "custom.tsv")
    bad = sum(n for c in counts.values() for k, n in c.items() if k not in GOOD)
    if bad:
        parser.exit(1, "\n".join(failures) + f"\n{bad} rows are not match, partial or expected_error\n")


if __name__ == "__main__":
    main()
