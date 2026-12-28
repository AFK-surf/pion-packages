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


AUDIT = """
open Lean Elab Command

/-- The functions whose `ref` holds only where a division is defined: `README.md` names them too. -/
def divides : List Name := [`Px.effect.ring_slot_add, `Px.effect.ring_slot_prev, `Px.ical.jump_grid_to,
  `Px.quic.reno_ack_window, `Px.sqlite_verify_core.pending_byte_page]

/-- `F`, `.none`, or some of these together. -/
partial def cells (e : Expr) : Bool :=
  e.isFVar || e.isConstOf ``PionLean.Sem.Locs.none ||
    (e.isAppOfArity ``PionLean.Sem.Locs.or 2 && e.getAppArgs.all cells)

/-- What is wrong with `type` as the statement that the program `px` does what the model `f` says, for all arguments
that represent each other. Other premises it may have: two arguments share no cell (one of them is changed), a division
is defined (only in `divides`), the context has the code of the package, and the cell of a constant holds its value. -/
def wrongRef (f px : Name) (type : Expr) : MetaM (Option MessageData) := Meta.forallTelescope type fun bs t => do
  if let some (_, l, r) := t.eq? then
    let ok := bs.isEmpty && l.isConstOf px && r.isAppOfArity ``pure 4 && (r.getArg! 3).isConstOf f
    return if ok then none else m!"it is not `{px} = pure {f}`"
  unless t.isAppOfArity ``PionLean.Sem.Refines 8 do return m!"it does not end in `Refines`"
  let #[ctx, _, _, _, h, r, m, q] := t.getAppArgs | unreachable!
  unless ctx.isFVar && h.isFVar && r.getAppFn.isConstOf f && m.getAppFn.isConstOf px && q.isAppOf ``PionLean.Sem.Ok do
    return m!"it is not `Refines Γ H ({f} ..) ({px} ..) (Ok ..)`"
  -- The cells that may be written, and those that the result may share: named, not described by a condition.
  let ok := q.getAppArgs
  unless ok.size ≥ 3 && ok[2]! == h && cells ok[0]! && cells ok[1]! do
    return m!"cells {← Meta.ppExpr q}"
  let (xs, ys) := (r.getAppArgs, m.getAppArgs)
  let free (l : Array Expr) := l.all (·.isFVar) && l.toList.eraseDups.length == l.size
  unless xs.size == ys.size && free xs && free ys do return m!"an argument is not arbitrary"
  let mut reps : Array (Expr × Expr × Expr) := #[]
  let mut loose : Array Expr := #[]
  -- The constants, with the variables that stand for their values.
  let mut vals : Array (Name × Expr) := #[]
  let mut held : Array (Name × Expr) := #[]
  for b in bs do
    let p ← Meta.inferType b
    unless ← Meta.isProp p do
      -- Nothing is taken for granted by naming a value that the statement is about, a type, or the cells of a value.
      unless b == ctx || b == h || xs.contains b || ys.contains b || p.isSort ||
          p.isConstOf ``PionLean.Sem.Locs do loose := loose.push b
      continue
    let ps := p.getAppArgs
    let bad := m!"premise {← Meta.ppExpr p}"
    if p.isAppOf ``PionLean.Sem.Heap.rep then
      let (F, x, y) := (ps[1]!, ps[ps.size - 2]!, ps.back!)
      unless ps[0]! == h && F.isFVar && !reps.any (·.1 == F) && (xs.zip ys).contains (x, y) do return bad
      reps := reps.push (F, x, y)
    else if p.isAppOf ``PionLean.Sem.Heap.at then
      let (a, v) := (ps[ps.size - 2]!, ps.back!)
      unless ps[0]! == h && a.isConst do return bad
      held := held.push (a.constName!, v)
    else if let some (_, c, v) := p.eq? then
      unless c.isConst && v.isAppOf ``Aeneas.Std.Result.ok && loose.contains v.appArg! do return bad
      loose := loose.filter (· != v.appArg!)
      vals := vals.push (`Px ++ c.constName!, v.appArg!)
    else if p.isAppOf ``PionLean.Sem.DivOk then
      unless divides.contains px do return bad
    else if p.isAppOf ``PionLean.Sem.Ctx.HasCode then
      unless ps[0]! == ctx && ps[1]!.isConst && ps[1]!.constName!.getRoot == `Px do return bad
    else unless p.isAppOf ``PionLean.Sem.Locs.Disj && free ps do return bad
  -- A constant's cell and its value come together: one alone says something of a cell, or of a name, that is not there.
  if let some (c, _) := held.find? (!vals.contains ·) then return m!"the value of {c}"
  if let some (c, _) := vals.find? (!held.contains ·) then return m!"the cell of {c}"
  if let some b := loose[0]? then return m!"{← Meta.ppExpr b} : {← Meta.ppExpr (← Meta.inferType b)}"
  for x in xs, y in ys do
    unless x == y || reps.any (·.2 == (x, y)) do return m!"{← Meta.ppExpr x} and {← Meta.ppExpr y} are not related"
  return none

run_cmd do
  let env ← getEnv
  let hand : NameSet := (targets.foldl (·.insert ·) {})
  let std := [``propext, ``Classical.choice, ``Quot.sound]
  let mut thms : Array Name := #[]
  let mut bare : Array Name := #[]
  for (n, c) in env.constants.map₁.toList do
    let some idx := env.getModuleIdxFor? n | continue
    let mod := env.header.moduleNames[idx.toNat]!
    if c matches .axiomInfo _ && (hand.contains mod || mod.getRoot == `Px || mod.getRoot == `Pt) then
      throwError "{n} is an axiom ({mod})"
    unless hand.contains mod && !n.isInternalDetail do continue
    -- What represents what is read in one place.
    if mod.getRoot != `Reps && (← liftTermElabM <| Meta.isInstance n) then
      if let some cls ← liftTermElabM <| Meta.isClass? c.type then
        if [``PionLean.Sem.Rep, ``PionLean.Sem.Plain, ``PionLean.Sem.Codec].contains cls then
          logError m!"{n} is an instance of {cls} outside of `Reps` ({mod})"
    if c matches .thmInfo _ then thms := thms.push n
    -- `f_loop0` and `f_loop0.body` are parts of the model of `f`.
    if mod.getRoot == `Models && c matches .defnInfo _ && (← findDeclarationRanges? n).isSome then
      let part := n.components.any fun p => ((p.toString.splitOn "_loop").getLast!).isNat
      let ty ← liftTermElabM <| Meta.forallTelescopeReducing c.type fun _ t => return t.isSort
      let inst ← liftTermElabM <| Meta.isInstance n
      -- What Lean makes of a type: its constructors, projections, eliminators and `==`.
      let ofType := (← isReducible n) && c.value!.getLambdaBody.getAppFn.constName?.any (·.getRoot == `Pt)
      let made := ofType || env.isProjectionFn n || (← liftTermElabM <| Meta.isInstance n.getPrefix) ||
        (env.find? n.getPrefix matches some (.ctorInfo _)) || n matches .str _ "ctorElim" ||
        isAuxRecursor env n || isNoConfusion env n
      let px := `Px ++ n
      if part || ty || inst || made then continue
      let some (s, ref) := [`ref, `eq_pure, `init.ref].findSome? fun s => (env.find? (px ++ s)).map (s, ·) | bare := bare.push n
      if let some why ← liftTermElabM <| wrongRef n (if s == `init.ref then px ++ `init else px) ref.type then
        logError m!"{px ++ s} does not say that the program refines the model: {why}"
  -- One walk over all that the theorems rest on. `collectAxioms` for each would do most of it again.
  let mut seen : NameSet := {}
  let mut todo := thms.map fun n => (n, n)
  while h : todo.size > 0 do
    let (n, thm) := todo[todo.size - 1]
    todo := todo.pop
    if seen.contains n then continue
    seen := seen.insert n
    let some c := env.find? n | throwError "{thm} rests on {n}, which is not there"
    if c matches .axiomInfo _ && !std.contains n then logError m!"{thm} depends on {n}"
    for u in c.getUsedConstantsAsSet.toList do
      unless seen.contains u do todo := todo.push (u, thm)
  unless bare.isEmpty do throwError "no Px.<fn>.ref for {bare.qsort Name.lt}"
  let refs := (thms.filter fun (n : Name) => n.getRoot == `Px && n.getString! == "ref").size
  logInfo m!"AUDIT {thms.size - refs} theorems and {refs} refinements, standard axioms only"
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
    build = subprocess.Popen(["lake", "build", *("+" + m for m in targets)], cwd=proj, text=True,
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
        "import Lean\n" + "".join(f"import {m}\n" for m in audited)
        + "def targets : List Lean.Name := [" + ", ".join("`" + m for m in audited) + "]\n" + AUDIT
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
