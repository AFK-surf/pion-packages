#!/usr/bin/env python3
"""Checks the Lean proofs about the named packages (all of them without names).

Four kinds of Lean module are kept by hand:

- `proofs/Models/<Pkg>.lean`: a package's functions as pure functions of plain values;
- `proofs/Reps/<Pkg>.lean`: how the values of its types lie in a program's heap;
- `proofs/Ref/<Pkg>.lean`: `Px.<fn>.ref`, what `pionc extract-lean` gives for `<fn>` does what its model does;
- the proofs themselves, in `proofs/` and `packages/*/proofs/`, about the models.

Every module that rests on a model of a named package is built, and with it the translation of the
functions that the `Ref` modules name. Then:

- none of the theorems uses an axiom other than Lean's three;
- every function of a model has its `Px.<fn>.ref`, and that says that `Px.<fn>` refines it for all arguments, where
  an argument that it changes shares nothing with the others: a theorem about the model says something about the program;
- `packages/*/proofs/native.pion` prints natively what `EvalDiff.lean` beside it prints of the models, line by line.

env: PIONC          the compiler (default: the one on PATH)
     PION_SOURCE    the Pion checkout it was built from
     AENEAS_SOURCE  the Aeneas checkout, or a directory with its `backends/lean`
     LEAN_PACKAGES  a `.lake/packages` for Pion's lake-manifest.json (default: Lake fetches it)
     LEAN_OVERRIDES the `package-overrides.json` that goes with it, if it has no Git metadata
     LEAN_SEED      a `.lake/build` of an earlier run to start from: it is moved into the work directory
"""

import argparse
import concurrent.futures
import itertools
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import time

PROOFS = pathlib.Path(__file__).resolve().parent
REPO = PROOFS.parent
FORBIDDEN = re.compile(r"\b(sorry|admit|axiom|unsafe|native_decide|bv_decide|implemented_by|extern)\b")


def hand_written():
    """Module name to file, for everything kept in this repository."""
    mods = {}

    def add(name, path):
        if name in mods:
            sys.exit(f"FAIL: two modules named {name}: {mods[name]} and {path}")
        mods[name] = path

    for root in [PROOFS, PROOFS / "sqlite", *sorted(REPO.glob("packages/*/proofs"))]:
        for path in sorted(root.rglob("*.lean")):
            rel = path.relative_to(root)
            if root == PROOFS and rel.parts[0] == "sqlite":
                continue
            if str(rel) == "EvalDiff.lean":
                rel = pathlib.Path("EvalDiff", root.parent.name + ".lean")
            add(".".join(rel.with_suffix("").parts), path)
    return mods


def imports(path):
    return re.findall(r"^import (\S+)", path.read_text(), re.M)


def closure(mod, mods, memo):
    if mod not in memo:
        memo[mod] = {mod}
        for dep in imports(mods[mod]) if mod in mods else []:
            memo[mod] |= closure(dep, mods, memo)
    return memo[mod]


def lean_name(pkg):
    return "".join(part[:1].upper() + part[1:] for part in pkg.split("_"))


def step(name, started):
    print(f"[{time.time() - started:6.1f}s] {name}", flush=True)


# The functions whose `ref` holds only where a division is defined, each with the place of the divisor among its
# arguments, from 0: `README.md` names them too.
DIVIDES = {"effect.ring_slot_add": 2, "effect.ring_slot_prev": 1, "ical.jump_grid_to": 2, "quic.reno_ack_window": 0,
           "sqlite_verify_core.pending_byte_page": 0}

# `PionLean.Audit`, of the Pion checkout, says what it refuses.
AUDIT = """
run_cmd do
  let (refs, others) ← PionLean.Audit.audit divides
  Lean.logInfo m!"AUDIT {others.size} theorems and {refs.size} refinements, standard axioms only"
"""


def printed_by(log):
    """Module name to the lines that its `#eval`s printed, of all that `lake build` said."""
    out, mod = {}, None
    for line in log:
        if m := re.match(r"info: EvalDiff/([^/]+)\.lean:\d+:\d+: (.*)", line):
            mod = m[1]
            out.setdefault(mod, []).append(m[2])
        elif re.match(r"(info|warning|error|trace): |\S+ \[\d+/\d+\] |Build completed", line):
            mod = None
        elif mod:
            out[mod].append(line)
    return out


def native(pkg, work, pionc, printed):
    """native.pion prints `name=value` lines, and EvalDiff the same for these names, in this order."""
    src = REPO / "packages" / pkg / "proofs" / "native.pion"
    if not src.exists():
        return 0
    proj = work / "native" / pkg
    (proj / "src").mkdir(parents=True, exist_ok=True)
    shutil.copy(src, proj / "src" / "main.pion")
    (proj / "pion.toml").write_text(
        f'[package]\nname = "{pkg}_diff"\nversion = "0.1.0"\n\n[dependencies]\n'
        f'{pkg} = {{ path = "{REPO / "packages" / pkg}" }}\n'
    )
    exe = proj / "diff"
    subprocess.run([pionc, "build", str(proj), "-o", str(exe)], check=True, stdout=subprocess.DEVNULL)
    lines = subprocess.run([str(exe)], check=True, capture_output=True, text=True).stdout.splitlines()
    names = {line.split("=")[0] for line in lines}
    model = [line for line in printed.get(pkg, []) if line.split("=")[0] in names]
    if lines != model or not lines:
        wrong = [pair for pair in itertools.zip_longest(lines, model) if pair[0] != pair[1]]
        raise SystemExit(f"FAIL: {pkg}: native and model differ, first at {wrong[:1]}")
    return len(lines)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--work", help="build here and keep it (default: a temporary directory)")
    ap.add_argument("packages", nargs="*")
    args = ap.parse_args()
    started = time.time()

    mods = hand_written()
    memo = {}
    pkgs = {lean_name(p) for p in args.packages}
    models = {m[len("Models."):] for m in mods if m.startswith("Models.")}
    if pkgs - models:
        sys.exit(f"FAIL: no proofs/Models for {sorted(pkgs - models)}")
    wanted = {"Models." + p for p in pkgs or models}
    targets = sorted(m for m in mods if closure(m, mods, memo) & wanted)
    used = set().union(*(closure(m, mods, memo) for m in targets)) & mods.keys()
    # What a theorem says of a model it says of the program only through the package's Ref module.
    refs = {"Ref." + m.split(".")[1] for m in used if m.startswith("Models.")}
    for m in refs:
        used |= closure(m, mods, memo) & mods.keys()
    targets = sorted(set(targets) | refs)

    for m in sorted(used):
        text = re.sub(r"/-.*?-/|--.*", lambda c: "\n" * c[0].count("\n"), mods[m].read_text(), flags=re.S)
        for n, line in enumerate(re.sub(r"--.*", "", text).split("\n"), 1):
            if FORBIDDEN.search(line):
                sys.exit(f"FAIL: {mods[m]}:{n}: {line.strip()}")

    only = set()
    for m in used:
        if m.startswith("Ref."):
            only |= set(re.findall(r"^theorem _root_\.Px\.(\S+?)\.(?:ref|eq_pure)\b", mods[m].read_text(), re.M))
    only = sorted(n.replace("«", "").replace("»", "") for n in only if not n.endswith((".body", ".init")))

    pionc = shutil.which(os.environ.get("PIONC", "pionc")) or sys.exit("FAIL: no pionc")
    pionc = os.path.abspath(pionc)
    pion = pathlib.Path(os.environ["PION_SOURCE"]).resolve()
    aeneas = pathlib.Path(os.environ["AENEAS_SOURCE"]).resolve() / "backends" / "lean"
    tmp = None if args.work else tempfile.TemporaryDirectory()
    work = pathlib.Path(args.work or tmp.name).resolve()
    if REPO in [work, *work.parents]:
        sys.exit(f"FAIL: use a work directory outside {REPO}")
    proj = work / "proj"
    for old in [*(proj.iterdir() if proj.exists() else [])]:
        if old.name not in (".lake", ".deps", "lake-manifest.json"):
            shutil.rmtree(old) if old.is_dir() and not old.is_symlink() else old.unlink()
    (proj / ".lake").mkdir(parents=True, exist_ok=True)
    (proj / ".deps").mkdir(exist_ok=True)
    (proj / ".deps" / "aeneas").unlink(missing_ok=True)
    (proj / ".deps" / "aeneas").symlink_to(aeneas)
    shutil.copytree(pion / "lean" / "PionLean", proj / "PionLean")
    for f in ("PionLean.lean", "lake-manifest.json", "lean-toolchain"):
        shutil.copy(pion / "lean" / f, proj)
    if "LEAN_PACKAGES" in os.environ and not (proj / ".lake" / "packages").exists():
        (proj / ".lake" / "packages").symlink_to(os.path.abspath(os.environ["LEAN_PACKAGES"]))
    if "LEAN_OVERRIDES" in os.environ:
        shutil.copy(os.environ["LEAN_OVERRIDES"], proj / ".lake" / "package-overrides.json")
    if "LEAN_SEED" in os.environ and not (proj / ".lake" / "build").exists():
        shutil.move(os.environ["LEAN_SEED"], proj / ".lake" / "build")
    for m in used:
        dst = proj / (m.replace(".", "/") + ".lean")
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(mods[m], dst)
    libs = sorted({m.split(".")[0] for m in used})
    (proj / "lakefile.lean").write_text(
        (pion / "lean" / "lakefile.lean").read_text()
        + "\nlean_lib Pt where\n  globs := #[.submodules `Pt]\nlean_lib Px where\n  globs := #[.submodules `Px]\n"
        + "".join(f"lean_lib {l} where\n  leanOptions := #[⟨`Elab.async, true⟩]\n" for l in libs)
    )
    step(f"{len(used)} modules, {len(only)} functions", started)

    flags = sorted({"--pkg=" + n.split(".")[0] for n in only}) + ["--only=" + n.replace(".", "::") for n in only]
    subprocess.run([pionc, "extract-lean", "--out", str(proj), *flags, str(REPO)], check=True, stdout=subprocess.DEVNULL)
    step("extracted", started)

    log = []
    build = subprocess.Popen(["lake", "build", "+PionLean.Audit", *("+" + m for m in targets)], cwd=proj, text=True,
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    for line in build.stdout:
        log.append(line.rstrip("\n"))
        if re.match(r"(error|warning)|\S+\.lean:\d+", line):
            print(line, end="", flush=True)
    if build.wait() != 0:
        sys.exit("FAIL: lake build")
    step(f"built {len(targets)} modules and what they rest on", started)

    audited = [m for m in sorted(used) if not m.startswith("EvalDiff.")]
    (proj / "Audit.lean").write_text(
        "import PionLean.Audit\n" + "".join(f"import {m}\n" for m in audited)
        + "def divides : List (Lean.Name × Nat) := [" + ", ".join(f"(`Px.{f}, {i})" for f, i in DIVIDES.items()) + "]\n" + AUDIT
    )
    audit = subprocess.run(["lake", "env", "lean", "Audit.lean"], cwd=proj, capture_output=True, text=True)
    print(audit.stdout + audit.stderr, end="")
    if audit.returncode != 0 or "AUDIT " not in audit.stdout:
        sys.exit("FAIL: audit")
    step("audited", started)

    printed = printed_by(log)
    diff = [m.split(".")[1] for m in targets if m.startswith("EvalDiff.")]
    with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool:
        n = sum(pool.map(lambda p: native(p, work, pionc, printed), diff))
    step(f"{n} values of {len(diff)} packages, native as in Lean", started)


main()
