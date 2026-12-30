#!/usr/bin/env python3
"""Reproduce the Folio/Hayro encrypted PDF checks using the existing text-event dumps."""

import argparse
from collections import Counter
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

PACKAGES = Path(__file__).resolve().parents[2]
TEXT = PACKAGES / "folio_text" / "bench"
CORPUS = PACKAGES / "folio" / "bench" / "corpus"


def replace_once(source, old, new):
    if source.count(old) != 1:
        raise RuntimeError(f"Text dump changed around {old!r}")
    return source.replace(old, new, 1)


def build_dumps(out):
    # Reuse both W2 dumps and add only password parsing to disposable copies.
    folio = out / "folio-dump"
    oracle = out / "hayro-dump"
    (folio / "src").mkdir(parents=True, exist_ok=True)
    (oracle / "src").mkdir(parents=True, exist_ok=True)
    folio_src = TEXT / "dump"
    oracle_src = TEXT / "hayro-text-oracle"
    manifest = (folio_src / "pion.toml").read_text()
    manifest = re.sub(
        r'path = "\.\./\.\./\.\./([^"]+)"',
        lambda m: "path = " + json.dumps(str(PACKAGES / m[1])),
        manifest,
    )
    (folio / "pion.toml").write_text(manifest)
    source = (folio_src / "src/main.pion").read_text()
    source = replace_once(
        source,
        "let doc = match folio_syntax::open(bytes, None, folio_syntax::Limits::default()) {",
        """let result = if args.length() > 2 {
    folio_syntax::Document::open_with_password(bytes, args[2].to_bytes(), folio_syntax::Limits::default())
  } else {
    folio_syntax::open(bytes, None, folio_syntax::Limits::default())
  }
  let doc = match result {""",
    )
    source = replace_once(
        source,
        'Err(_) => {\n      io_println(world, "open_failed")',
        '''Err(e) => {
      if e.kind is folio_syntax::ErrorKind::Decryption {
        io_eprintln(world, "Decryption")
      }
      io_println(world, "open_failed")''',
    )
    (folio / "src/main.pion").write_text(source)

    for name in ("Cargo.toml", "Cargo.lock"):
        shutil.copyfile(oracle_src / name, oracle / name)
    source = (oracle_src / "src/main.rs").read_text()
    source = replace_once(
        source,
        "let pdf = match Pdf::new(data) {",
        """let password = std::env::args().nth(2).unwrap_or_default();
    let pdf = match Pdf::new_with_password(data, &password) {""",
    )
    (oracle / "src/main.rs").write_text(source)

    rust_target = out / "target"
    subprocess.run(
        ["cargo", "build", "--locked", "--release", "--manifest-path", oracle / "Cargo.toml",
         "--target-dir", rust_target],
        check=True,
    )
    folio_exe = out / "folio-text-dump"
    subprocess.run(
        [os.environ.get("PIONC", "pionc"), "build", "--release", "-o", folio_exe, folio],
        check=True,
    )
    return folio_exe, rust_target / "release/hayro-text-oracle"


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def load_expected(path):
    expected = {}
    for line in path.read_text().splitlines():
        if line and not line.startswith("#"):
            digest, kind, _ = line.split(maxsplit=2)
            if digest in expected:
                raise RuntimeError(f"Duplicate expectation for {digest}")
            expected[digest] = kind
    return expected


def validate_dump(output):
    if output == b"open_failed\n":
        return
    lines = output.decode("utf-8").splitlines()
    if not lines or lines[0] != "open\tok":
        raise ValueError("missing open status")
    page = 0
    last_run = -1
    for line in lines[1:]:
        fields = line.split("\t")
        if fields == ["page", str(page), "ok"]:
            page += 1
            last_run = -1
        elif len(fields) == 7 and fields[0] == str(page) and fields[1].isdigit():
            run = int(fields[1])
            if run < last_run:
                raise ValueError(f"glyph runs out of order on page {page}")
            last_run = run
        else:
            raise ValueError(f"invalid text event or page status: {line}")
    if not page or last_run != -1:
        raise ValueError("missing final page status")


def dump(exe, path, password=None):
    command = [exe, path]
    if password is not None:
        command.append(password)
    result = subprocess.run(command, capture_output=True, timeout=120, check=True)
    try:
        validate_dump(result.stdout)
    except ValueError as error:
        raise RuntimeError(f"{exe.name}: {path.name}: {error}") from error
    return result


def assert_decryption(result, name):
    if result.stdout != b"open_failed\n" or result.stderr.strip() != b"Decryption":
        raise RuntimeError(f"{name}: expected the Folio Decryption error")


def corpus_cases(manifest, hayro, cache):
    # Hayro's reviewed git tree defines the local custom corpus. The Folio
    # manifest defines its own corpus independently, including duplicate PDFs.
    custom_paths = subprocess.check_output(
        ["git", "-C", hayro, "ls-tree", "-rz", "--name-only", "HEAD", "--", "tests/pdfs/custom"],
    )
    custom_paths = [os.fsdecode(p) for p in custom_paths.split(b"\0") if p.endswith(b".pdf")]
    if not custom_paths:
        raise RuntimeError("Pinned Hayro tree contains no custom PDF fixtures")
    subprocess.run(
        ["git", "-C", hayro, "diff", "--quiet", "HEAD", "--",
         "tests/pdfs/custom", "tests/manifest_custom.json"],
        check=True,
    )
    passwords = {
        "tests/" + entry["file"]: entry["password"]
        for entry in read_json(hayro / "tests/manifest_custom.json")
        if "password" in entry
    }
    cases = [("hayro:" + path, hayro / path, passwords.get(path), None, False) for path in custom_paths]
    seen_ids = set()
    for entry in manifest["entries"]:
        case_id = entry["id"]
        if case_id in seen_ids:
            raise RuntimeError(f"Duplicate Folio corpus member: {case_id}")
        seen_ids.add(case_id)
        source = entry["source"]
        digest = entry["sha256"]
        path = (CORPUS / source["path"] if source["kind"] == "selfmade" else cache / "sha256" / digest)
        password = entry.get("password", passwords.get(source.get("upstream_path")))
        cases.append(("folio:" + case_id, path, password, digest, entry["bucket"] == "encrypted"))
    return cases


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path, help="scratch directory outside this worktree")
    parser.add_argument("--cache", type=Path, help="reuse the content-addressed Folio corpus cache")
    parser.add_argument("--hayro", type=Path, help="reuse an existing checkout at the pinned revision")
    args = parser.parse_args()
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    cache = args.cache.resolve() if args.cache else out / "corpus"

    manifest = read_json(CORPUS / "manifest.json")
    pinned = manifest["upstream"]
    hayro = args.hayro.resolve() if args.hayro else out / "hayro"
    if not hayro.exists():
        subprocess.run(["git", "clone", "-q", "--filter=blob:none", pinned["repository"], hayro], check=True)
        subprocess.run(["git", "-C", hayro, "checkout", "-q", pinned["commit"]], check=True)
    head = subprocess.check_output(["git", "-C", hayro, "rev-parse", "HEAD"], text=True).strip()
    if head != pinned["commit"]:
        raise RuntimeError(f"Expected Hayro at {pinned['commit']}, got {head}")
    subprocess.run([sys.executable, CORPUS / "fetch.py", "--cache", cache], check=True)
    cases = corpus_cases(manifest, hayro, cache)

    folio, oracle = build_dumps(out)
    expected = load_expected(TEXT / "parity_expected.txt")
    counts = Counter()
    bucket = {}
    files = []
    seen_exemptions = set()
    for member, path, password, expected_digest, encrypted_bucket in cases:
        name = path.name if expected_digest is None else member[len("folio:"):] + ".pdf"
        digest = sha256(path.read_bytes()).hexdigest()
        if expected_digest is not None and digest != expected_digest:
            raise RuntimeError(f"{member}: SHA-256 differs from the corpus manifest")
        default_folio = dump(folio, path)
        default_hayro = dump(oracle, path)
        if expected.get(digest[:16]) == "both_open_failed" and password is not None:
            seen_exemptions.add(digest[:16])
            assert_decryption(default_folio, name)
            if default_hayro.stdout != b"open_failed\n":
                raise RuntimeError(f"{name}: Hayro unexpectedly opened with no password")
            counts["password_required"] += 1
            got = dump(folio, path, password).stdout
            ref = dump(oracle, path, password).stdout
        elif digest[:16] not in expected and password is None:
            got, ref = default_folio.stdout, default_hayro.stdout
            counts["empty_password_identical"] += 1
        else:
            raise RuntimeError(f"{name}: password manifest and default expectations disagree")
        if got != ref or not got.startswith(b"open\tok\n"):
            raise RuntimeError(f"{name}: expected both open and byte-identical text events")
        counts["identical"] += 1
        counts["glyphs"] += sum(line.count(b"\t") == 6 for line in got.splitlines())
        if encrypted_bucket:
            if password is not None:
                assert_decryption(dump(folio, path, "wrong-password"), name)
            bucket[name] = "explicit password" if password is not None else "empty password"
        files.append({"member": member, "file": name, "pdf_sha256": digest, "text_sha256": sha256(got).hexdigest(),
                      "password_required": password is not None})

    if set(expected) != seen_exemptions:
        raise RuntimeError(f"Missing password fixtures: {sorted(set(expected) - seen_exemptions)}")
    result = {"files": len(files), "byte_diff": 0, **counts, "encrypted_bucket": bucket}
    (out / "decryption-parity.json").write_text(
        json.dumps({"summary": result, "files": files}, indent=2) + "\n",
    )
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
