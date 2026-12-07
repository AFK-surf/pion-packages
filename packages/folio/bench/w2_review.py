#!/usr/bin/env python3
"""Reproduce the W2 Wasm corpus and pre-resampling image reports into --out."""
import argparse
import collections
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

import expected
import oracle_run

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
PROBE = HERE / "w2_oracle"
MANIFEST = HERE / "corpus" / "manifest.json"
SIZES = (256, 1024, 4096)
IMAGE_BUCKETS = {"image-ccitt", "image-dct", "image-jbig2", "image-jpx",
                 "transparency-softmask-icc", "gradient-pattern"}


def w2_entries(cache):
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    expected.check_manifest(manifest)
    for entry in manifest["entries"]:
        path = Path(oracle_run.entry_path(entry, MANIFEST.parent, cache))
        if not path.is_file():
            raise ValueError(f"{entry['id']}: missing fixture {path}. Populate the cache with corpus/fetch.py.")
        if hashlib.sha256(path.read_bytes()).hexdigest() != entry["sha256"]:
            raise ValueError(f"{entry['id']}: input SHA-256 differs from the manifest")
        yield entry, path


def build(args):
    out = args.out
    folio = out / "folio-cli.wasm"
    images = out / "folio-images.wasm"
    for package, wasm in [(ROOT / "packages/folio/cli", folio), (PROBE / "pion", images)]:
        subprocess.run([args.pionc, "build", "--target", "wasm32", "-o", str(wasm), str(package)],
                       cwd=ROOT, check=True)

    # Copy the reference lock and build profile. Only the instrumentation entry point changes.
    pinned = HERE / "rust-oracle" / "monoid-pdf-wasm"
    crate = out / "hayro-image-probe"
    (crate / "src").mkdir(parents=True, exist_ok=True)
    for name in ("Cargo.toml", "Cargo.lock"):
        shutil.copyfile(pinned / name, crate / name)
    shutil.copyfile(PROBE / "hayro_images.rs", crate / "src" / "lib.rs")
    target = out / "cargo-target"
    cmd = ["cargo", "build", "--locked", "--profile", "wasm-release", "--target", "wasm32-unknown-unknown",
           "--target-dir", str(target)]
    if args.offline:
        cmd.append("--offline")
    subprocess.run(cmd, cwd=crate, check=True,
                   env={**os.environ, "CARGO_ENCODED_RUSTFLAGS": "-Ctarget-feature=+simd128"})
    oracle = target / "wasm32-unknown-unknown" / "wasm-release" / "stillfail_pdf_wasm.wasm"
    node = os.environ.get("NODE", "node")
    return [node, args.pion_wasm_rt, str(folio)], [node, args.pion_wasm_rt, str(images)], [
        node, str(PROBE / "dump.mjs"), str(oracle)]


def capture(command, args, timeout):
    proc = subprocess.run([*command, *map(str, args)], check=True, capture_output=True,
                          text=True, timeout=timeout)
    return proc.stdout, proc.stderr


def write_row(out, *fields):
    print(*fields, sep="\t", file=out)


def write_counts(out, counts):
    print("# " + json.dumps(counts, sort_keys=True), file=out)


def compare_pages(out, entries, folio, timeout):
    golden_lines = collections.defaultdict(list)
    with (HERE / "goldens" / "wasm32-simd128.tsv").open(encoding="utf-8") as golden:
        for line in golden:
            px, name, rest = line.rstrip("\n").split("\t", 2)
            golden_lines[int(px), name].append(rest)

    write_row(out, "bucket", "id", "px", "page", "status", "golden_sha256", "current_sha256", "full_match")
    counts = collections.defaultdict(collections.Counter)
    mismatches = []
    for px in SIZES:
        for entry, path in entries:
            name, bucket, sha = entry["id"], entry["bucket"], entry["sha256"]
            golden, problems = expected.parse_page_lines("\n".join(golden_lines[px, name]), sha)
            problems += expected.check_statuses(entry, golden)
            if problems:
                raise ValueError(f"{name} at {px}: invalid golden: {'; '.join(problems)}")
            first, last = entry["pages"]["first"], entry["pages"]["last"]
            text, _ = capture(folio, ["--px", px, "--pages", f"{first}-{last}", path], timeout)
            actual, problems = expected.parse_page_lines(text, sha)
            # An engine that cannot open the PDF has one document-level error.
            # Preserve that status for the expected page rows instead of inventing missing pages.
            if actual.keys() == {expected.DOCUMENT} and expected.DOCUMENT not in golden:
                document_error = actual[expected.DOCUMENT]
                actual = dict.fromkeys(golden, document_error)
            if problems or actual.keys() != golden.keys():
                raise ValueError(f"{name} at {px}: invalid Folio output: {problems or 'page keys differ'}")
            for page, reference in golden.items():
                line = actual[page]
                status = expected.status_of(line)
                reference_hash, current_hash = reference.split("\t")[6], line.split("\t")[6]
                full_match = expected.matches_golden(line, reference)
                if status == "ok" and not full_match:
                    mismatches.append(f"{name} at {px}, page {page}: ok differs from golden")
                count = counts[bucket]
                count["total"] += 1
                count["pixel_matches"] += status == "ok" and current_hash == reference_hash
                count["full_matches"] += full_match
                count[status] += 1
                write_row(out, bucket, name, px, page, status, reference_hash, current_hash, int(full_match))
    write_counts(out, counts)
    return mismatches


def image_events(command, path, page, timeout):
    text, _ = capture(command, [path, page], timeout)
    events = [line.split(maxsplit=4) for line in text.splitlines()]
    for index, event in enumerate(events):
        if len(event) < 4 or event[0] != str(index) or event[1] not in ("0", "1", "2"):
            raise ValueError(f"{path}, page {page}: invalid image event {event!r}")
    return events


def compare_images(out, entries, folio, hayro, timeout):
    write_row(out, "bucket", "document", "page", "event", "status", "rust_rgb", "folio_rgb",
              "rust_alpha", "folio_alpha", "note")
    counts = collections.defaultdict(collections.Counter)
    for entry, path in entries:
        name, bucket = entry["id"], entry["bucket"]
        if bucket not in IMAGE_BUCKETS:
            continue
        for page in expected.page_range(entry):
            rust = image_events(hayro, path, page, timeout)
            pion = image_events(folio, path, page, timeout)
            if len(rust) != len(pion):
                counts[bucket]["event-count"] += 1
                write_row(out, bucket, name, page, "-", "event-count", "-", "-", "-", "-",
                          f"rust={len(rust)};folio={len(pion)}")
                continue
            if not rust:
                counts[bucket]["no-image-events"] += 1
                write_row(out, bucket, name, page, "-", "no-image-events", "-", "-", "-", "-", "-")
                continue
            for reference, actual in zip(rust, pion):
                index, rust_kind, rust_rgb, rust_alpha = reference
                _, pion_kind, pion_rgb, pion_alpha, *note = actual
                if rust_kind != pion_kind:
                    status = "event-kind"
                elif rust_kind == "0":
                    status = "no-samples"
                elif rust_rgb != pion_rgb and rust_alpha != pion_alpha:
                    status = "color-and-alpha"
                elif rust_rgb != pion_rgb:
                    status = "color"
                elif rust_alpha != pion_alpha:
                    status = "alpha"
                else:
                    status = "match"
                counts[bucket][status] += 1
                write_row(out, bucket, name, page, index, status, rust_rgb, pion_rgb,
                          rust_alpha, pion_alpha, " ".join(note) or "-")
    write_counts(out, counts)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True, help="build and report directory outside this checkout")
    parser.add_argument("--cache", default=oracle_run.DEFAULT_CACHE, help="verified corpus cache from corpus/fetch.py")
    parser.add_argument("--pionc", default=os.environ.get("PIONC", "pionc"))
    parser.add_argument("--pion-wasm-rt", default=os.environ.get("PION_WASM_RT"), help="pinned pion_wasm_rt.mjs")
    parser.add_argument("--offline", action="store_true", help="build the Rust probe offline")
    parser.add_argument("--timeout", type=float, default=120.0, help="timeout per document/size or image page")
    args = parser.parse_args()
    args.out = args.out.resolve()
    if args.out == ROOT or ROOT in args.out.parents:
        parser.error("--out must be outside the repository")
    if not args.pion_wasm_rt or not Path(args.pion_wasm_rt).is_file():
        parser.error("set PION_WASM_RT or pass --pion-wasm-rt pointing to pion_wasm_rt.mjs")
    args.pion_wasm_rt = str(Path(args.pion_wasm_rt).resolve())
    if Path(args.pionc).is_file():
        args.pionc = str(Path(args.pionc).resolve())
    try:
        entries = list(w2_entries(args.cache))
        args.out.mkdir(parents=True, exist_ok=True)
        folio, folio_images, hayro_images = build(args)
        with (args.out / "corpus.tsv").open("w", encoding="utf-8") as out:
            mismatches = compare_pages(out, entries, folio, args.timeout)
        with (args.out / "folio-stage.tsv").open("w", encoding="utf-8") as out:
            compare_images(out, entries, folio_images, hayro_images, args.timeout)
    except subprocess.CalledProcessError as error:
        if error.stderr:
            print(error.stderr.rstrip(), file=sys.stderr)
        parser.exit(1, f"{error}\n")
    except (OSError, ValueError, subprocess.TimeoutExpired) as error:
        parser.exit(1, f"{error}\n")
    print(args.out / "corpus.tsv")
    print(args.out / "folio-stage.tsv")
    if mismatches:
        parser.exit(1, "\n".join(mismatches) + "\n")


if __name__ == "__main__":
    main()
