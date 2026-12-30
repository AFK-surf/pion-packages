#!/usr/bin/env python3
"""Trim partial Lake build artifacts and compute a deterministic `.trace` digest.

Pure standard library Python 3 so `proofs.yml` works identically across platforms
without GNU `xargs -r` assumptions.
"""

from __future__ import annotations

import argparse
import hashlib
import os
import pathlib
import sys
import tempfile


def _dir_stems(parent: pathlib.Path) -> set[str]:
    """Return every `.olean` and `.trace` stem present in `parent`."""
    stems: set[str] = set()
    for entry in parent.iterdir():
        if not (entry.is_file() or entry.is_symlink()):
            continue
        if entry.name.endswith(".olean"):
            stems.add(entry.name[: -len(".olean")])
        elif entry.name.endswith(".trace"):
            stems.add(entry.name[: -len(".trace")])
    return stems


def _remove_companions(parent: pathlib.Path, stem: str, stems: set[str]) -> int:
    """Remove all files sharing `stem.` in `parent` without touching longer module stems."""
    prefix = stem + "."
    removed = 0
    for entry in sorted(parent.iterdir(), key=lambda p: p.name):
        if not (entry.is_file() or entry.is_symlink()):
            continue
        name = entry.name
        if not name.startswith(prefix):
            continue
        if any(
            other != stem
            and (
                name == other + ".olean"
                or name == other + ".trace"
                or (other.startswith(prefix) and name.startswith(other + "."))
            )
            for other in stems
        ):
            continue
        entry.unlink()
        removed += 1
    return removed


def trim_build(root: pathlib.Path) -> tuple[int, int, int]:
    """Delete partial/stale `.olean` modules and orphan `lib/lean` `.trace` files.

    Returns `(partial_modules, orphan_traces, removed_files)`.
    """
    if not root.is_dir():
        return 0, 0, 0

    partial_modules = 0
    orphan_traces = 0
    removed_files = 0
    stems_by_dir: dict[pathlib.Path, set[str]] = {}

    for olean in sorted(root.rglob("*.olean"), key=lambda p: p.as_posix()):
        if not olean.is_file():
            continue
        stem = olean.name[: -len(".olean")]
        trace = olean.with_name(stem + ".trace")
        try:
            trace_ok = trace.is_file() and olean.stat().st_mtime_ns <= trace.stat().st_mtime_ns
        except OSError:
            trace_ok = False
        if trace_ok:
            continue
        parent = olean.parent
        if parent not in stems_by_dir:
            stems_by_dir[parent] = _dir_stems(parent)
        removed_files += _remove_companions(parent, stem, stems_by_dir[parent])
        partial_modules += 1

    lib_lean = root / "lib" / "lean"
    if lib_lean.is_dir():
        for trace in sorted(lib_lean.rglob("*.trace"), key=lambda p: p.as_posix()):
            if not trace.is_file():
                continue
            olean = trace.with_name(trace.name[: -len(".trace")] + ".olean")
            if not olean.exists():
                trace.unlink()
                orphan_traces += 1
                removed_files += 1

    return partial_modules, orphan_traces, removed_files


def digest_traces(root: pathlib.Path) -> str:
    """Compute a deterministic SHA-256 over sorted `.trace` paths and contents."""
    if not root.is_dir():
        return "empty"
    traces = sorted(
        ((p.relative_to(root).as_posix(), p) for p in root.rglob("*.trace") if p.is_file()),
        key=lambda item: item[0],
    )
    if not traces:
        return "empty"
    hasher = hashlib.sha256()
    for rel_posix, path in traces:
        rel_bytes = rel_posix.encode("utf-8")
        data = path.read_bytes()
        hasher.update(f"{len(rel_bytes)}:".encode("ascii"))
        hasher.update(rel_bytes)
        hasher.update(b"\0")
        hasher.update(f"{len(data)}:".encode("ascii"))
        hasher.update(data)
        hasher.update(b"\0")
    return hasher.hexdigest()


def _touch(path: pathlib.Path, content: bytes = b"x", mtime_ns: int | None = None) -> pathlib.Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(content)
    if mtime_ns is not None:
        os.utime(path, ns=(mtime_ns, mtime_ns))
    return path


def self_test() -> None:
    """Run regression checks covering trimming, mtime boundaries, orphans, and digests."""
    with tempfile.TemporaryDirectory() as tmp:
        base = pathlib.Path(tmp)

        # Missing and empty directories.
        missing = base / "missing"
        assert digest_traces(missing) == "empty"
        assert trim_build(missing) == (0, 0, 0)

        empty = base / "empty"
        empty.mkdir()
        assert digest_traces(empty) == "empty"
        assert trim_build(empty) == (0, 0, 0)

        # Populate a representative `.lake/build` tree.
        build = base / "build"
        lib_lean = build / "lib" / "lean"
        t0 = 1_700_000_000_000_000_000

        # Healthy module (olean older than trace).
        _touch(lib_lean / "Good.olean", b"ok", t0)
        _touch(lib_lean / "Good.olean.server", b"srv", t0)
        _touch(lib_lean / "Good.ilean", b"il", t0)
        _touch(lib_lean / "Good.trace", b"t-good", t0 + 1)

        # Equal mtime boundary (must be kept).
        _touch(lib_lean / "Equal.olean", b"eq", t0)
        _touch(lib_lean / "Equal.trace", b"t-eq", t0)

        # Partial module without `.trace` (plus companions).
        _touch(lib_lean / "NoTrace.olean", b"nt", t0)
        _touch(lib_lean / "NoTrace.olean.server", b"nts", t0)
        _touch(lib_lean / "NoTrace.olean.private", b"ntp", t0)
        _touch(lib_lean / "NoTrace.ilean", b"nti", t0)
        _touch(lib_lean / "NoTrace.c.o", b"nto", t0)

        # Sibling modules sharing prefixes with a partial module must survive.
        _touch(lib_lean / "Foo.olean", b"foo", t0)
        _touch(lib_lean / "Foo.olean.hash", b"fooh", t0)
        _touch(lib_lean / "Foo.Bar.olean", b"fb", t0)
        _touch(lib_lean / "Foo.Bar.olean.server", b"fbs", t0)
        _touch(lib_lean / "Foo.Bar.trace", b"t-fb", t0)
        _touch(lib_lean / "FooBar.olean", b"fbar", t0)
        _touch(lib_lean / "FooBar.trace", b"t-fbar", t0)

        # Sub-second newer `.olean` (1 ns newer than `.trace` -> trimmed with companions).
        _touch(lib_lean / "Sub" / "Newer.olean", b"new", t0 + 1)
        _touch(lib_lean / "Sub" / "Newer.olean.hash", b"newh", t0 + 1)
        _touch(lib_lean / "Sub" / "Newer.ilean", b"newi", t0 + 1)
        _touch(lib_lean / "Sub" / "Newer.trace", b"t-new", t0)

        # Orphan `.trace` inside `lib/lean` (must be removed).
        _touch(lib_lean / "Orphan.trace", b"t-orphan", t0)
        _touch(lib_lean / "Foo.Baz.trace", b"t-foobaz", t0)

        # `.trace` outside `lib/lean` (must be preserved).
        _touch(build / "ir" / "Good.c.o.trace", b"t-ir", t0)
        _touch(build / "bin" / "tool.trace", b"t-bin", t0)

        partial, orphans, removed = trim_build(build)
        assert (partial, orphans, removed) == (3, 2, 13), (partial, orphans, removed)

        # Kept files.
        for kept in (
            lib_lean / "Good.olean",
            lib_lean / "Good.olean.server",
            lib_lean / "Good.ilean",
            lib_lean / "Good.trace",
            lib_lean / "Equal.olean",
            lib_lean / "Equal.trace",
            lib_lean / "Foo.Bar.olean",
            lib_lean / "Foo.Bar.olean.server",
            lib_lean / "Foo.Bar.trace",
            lib_lean / "FooBar.olean",
            lib_lean / "FooBar.trace",
            build / "ir" / "Good.c.o.trace",
            build / "bin" / "tool.trace",
        ):
            assert kept.is_file(), f"expected kept file missing: {kept}"

        # Removed files.
        for gone in (
            lib_lean / "NoTrace.olean",
            lib_lean / "NoTrace.olean.server",
            lib_lean / "NoTrace.olean.private",
            lib_lean / "NoTrace.ilean",
            lib_lean / "NoTrace.c.o",
            lib_lean / "Foo.olean",
            lib_lean / "Foo.olean.hash",
            lib_lean / "Sub" / "Newer.olean",
            lib_lean / "Sub" / "Newer.olean.hash",
            lib_lean / "Sub" / "Newer.ilean",
            lib_lean / "Sub" / "Newer.trace",
            lib_lean / "Orphan.trace",
            lib_lean / "Foo.Baz.trace",
        ):
            assert not gone.exists(), f"expected removed file still present: {gone}"

        # Second trim is a no-op.
        assert trim_build(build) == (0, 0, 0)

        # Digest determinism and sensitivity.
        d1 = base / "d1"
        d2 = base / "d2"
        _touch(d1 / "lib" / "lean" / "A.trace", b"alpha")
        _touch(d1 / "ir" / "B.trace", b"beta")
        _touch(d2 / "lib" / "lean" / "A.trace", b"alpha")
        _touch(d2 / "ir" / "B.trace", b"beta")
        _touch(d2 / "lib" / "lean" / "A.olean", b"ignored-non-trace")
        h1 = digest_traces(d1)
        h2 = digest_traces(d2)
        assert len(h1) == 64 and h1 == h2

        # Content change.
        _touch(d2 / "lib" / "lean" / "A.trace", b"alpha!")
        assert digest_traces(d2) != h1

        # Rename change.
        _touch(d2 / "lib" / "lean" / "A.trace", b"alpha")
        assert digest_traces(d2) == h1
        (d2 / "ir" / "B.trace").rename(d2 / "ir" / "C.trace")
        assert digest_traces(d2) != h1

        # Addition change.
        (d2 / "ir" / "C.trace").rename(d2 / "ir" / "B.trace")
        _touch(d2 / "lib" / "lean" / "Extra.trace", b"extra")
        assert digest_traces(d2) != h1

        # Removal change.
        (d2 / "lib" / "lean" / "Extra.trace").unlink()
        assert digest_traces(d2) == h1
        (d2 / "ir" / "B.trace").unlink()
        assert digest_traces(d2) != h1

        # Boundary collision resistance: ("a", "bc") vs ("ab", "c").
        c1 = base / "c1"
        c2 = base / "c2"
        _touch(c1 / "a.trace", b"bc")
        _touch(c2 / "ab.trace", b"c")
        assert digest_traces(c1) != digest_traces(c2)

    print("proofs_build_trim: self-test OK")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    group = ap.add_mutually_exclusive_group(required=True)
    group.add_argument("--trim", metavar="DIR", help="remove partial modules and orphan lib/lean traces")
    group.add_argument("--digest", metavar="DIR", help="print deterministic SHA-256 of sorted .trace files")
    group.add_argument("--self-test", action="store_true", help="run built-in regression checks")
    args = ap.parse_args(argv)

    if args.self_test:
        self_test()
        return 0
    if args.trim is not None:
        partial, orphans, removed = trim_build(pathlib.Path(args.trim))
        print(f"trimmed {partial} partial module(s), {orphans} orphan trace(s) ({removed} file(s))")
        return 0
    print(digest_traces(pathlib.Path(args.digest)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
