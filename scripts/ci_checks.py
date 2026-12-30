"""Run independent checks after the workflow has fetched all registry tags."""

from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import re
import subprocess
import tempfile

CHECKS = [
    "python3 -B scripts/docs.py --check",
    "python3 -B scripts/test_docs.py",
    "python3 -B scripts/test_check_pion_rev_prewarm.py",
    "python3 -B scripts/test_main_reuse.py",
    "python3 -B scripts/test_ci_path_gate.py",
    "python3 -B scripts/test_sqlite_main_reuse.py",
    "python3 -B scripts/proofs_build_trim.py --self-test",
    "python3 -B scripts/test_proofs_gate_reuse.py",
    "python3 -B scripts/test_run_sqlite_win_suite.py",
    "python3 -B -m unittest discover -s scripts -p test_doc_view_*.py",
    "python3 -B scripts/check_native_sources.py",
    "python3 -B scripts/check_path_deps.py --self-test",
    "python3 -B scripts/check_path_deps.py",
    "python3 -B scripts/gen_catalog.py --check",
    "python3 -B packages/ecma_string/tools/gen_tables.py --check",
    "python3 -B scripts/check_index_compat.py --self-test",
    "python3 -B scripts/check_index_compat.py",
    "python3 -B scripts/check_fixture_budget.py",
    "python3 -B scripts/check_data_packages.py --self-test",
    "python3 -B scripts/check_data_packages.py",
    "python3 -B scripts/gen_folio_data.py --check",
    "python3 -B packages/katex_fonts/tools/verify_fonts.py --check",
    "python3 -B scripts/check_error_strings.py --self-test",
    "python3 -B scripts/check_error_strings.py",
    "python3 -B scripts/check_release_asserts.py --self-test",
    "python3 -B scripts/check_release_asserts.py",
    "python3 -B packages/psl/scripts/gen_psl_index.py --check",
    "python3 -B packages/crypto/scripts/gen_base_tables.py --check",
    "python3 -B packages/json/tools/gen_pow5.py --check",
    "python3 -B packages/brotli/scripts/gen_tables.py --check",
    "python3 -B packages/djvu/tools/gen_zp_table.py --check",
    "python3 -I -B packages/unicode_width/tools/gen_tables.py --check",
    "python3 -I -B packages/unicode_segment/tools/gen_tables.py --check",
    "python3 -I -B packages/unicode_segment/tools/gen_conformance.py --check",
    "python3 -B scripts/check_folio_deps.py",
    "python3 -B scripts/test_folio_checks.py",
    "python3 -B -m unittest discover -s packages/folio/bench/tests",
    "python3 -B -m unittest discover -s packages/folio/cli/bench",
    "python3 -B -m unittest discover -s packages/folio_text/bench/tests",
    "python3 -B -m unittest discover -s packages/folio_font/bench/tests",
]


_PRED_PURITY_FN_RE = re.compile(
    r"^\s*(?:pub\s+)?fn\s+(expr_is_merge_pure_infallible|join_key_expr_safe)\b"
)
_FN_DEF_RE = re.compile(r"^\s*(?:pub\s+)?fn\s+([A-Za-z0-9_]+)\b")
_PURITY_WHITELIST_ALLOW = {
    ("index_covering.pion", "call_is_subtype_insensitive"),
    ("select_access.pion", "covering_aggregate_expr"),
}
_BUILTIN_WHITELIST_RE = re.compile(
    r'"(?:coalesce|ifnull|substr|substring|instr|char)"', re.IGNORECASE
)


def check_predicate_safety_ssot() -> list[str]:
    """Ensure the function whitelist lives only in plan_facts.pion."""
    src_dir = Path("packages/sqlite_sql/src")
    errors: list[str] = []
    for path in sorted(src_dir.glob("*.pion")):
        if path.name in ("plan_facts.pion", "eval.pion") or path.name.endswith("_test.pion"):
            continue
        lines = path.read_text(encoding="utf-8").splitlines()
        cur_fn = ""
        cur_start = 0
        has_call_pat = False
        has_ext_check = False
        has_builtin_list = False

        def flush() -> None:
            if (
                cur_fn
                and has_call_pat
                and has_ext_check
                and has_builtin_list
                and (path.name, cur_fn) not in _PURITY_WHITELIST_ALLOW
            ):
                errors.append(
                    f"{path}:{cur_start}: duplicate predicate purity whitelist in `{cur_fn}` "
                    f"(use packages/sqlite_sql/src/plan_facts.pion)"
                )

        for lineno, line in enumerate(lines, 1):
            m_bad = _PRED_PURITY_FN_RE.match(line)
            if m_bad and path.name != "predicate_safety.pion":
                errors.append(
                    f"{path}:{lineno}: forbidden predicate purity helper `{m_bad.group(1)}` "
                    f"outside predicate_safety.pion"
                )
            m_fn = _FN_DEF_RE.match(line)
            if m_fn:
                flush()
                cur_fn = m_fn.group(1)
                cur_start = lineno
                has_call_pat = False
                has_ext_check = False
                has_builtin_list = False
            if "Call(" in line:
                has_call_pat = True
            if "ext_has_scalar" in line or "call_scalar_ext" in line or "scalar_ext_deterministic" in line:
                has_ext_check = True
            if _BUILTIN_WHITELIST_RE.search(line):
                has_builtin_list = True
        flush()
    return errors


_SETTING_READ_RE = re.compile(r"\bget_(?:foreign_keys|recursive_triggers|legacy_alter_table)\b")


def check_plan_reads_no_settings() -> list[str]:
    """A kept SELECT plan ignores connection settings, so the code that builds one must not read them."""
    src_dir = Path("packages/sqlite_sql/src")
    paths = {src_dir / "select_bind_cache.pion", src_dir / "in_subquery_cache.pion", *src_dir.glob("plan_*.pion")}
    return [
        f"{path}:{lineno}: plan-building code reads a connection setting"
        for path in sorted(paths)
        if not path.name.endswith("_test.pion")
        for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1)
        if _SETTING_READ_RE.search(line)
    ]


# Expression kinds a WHERE program leaves to the tree evaluator. Lower this when a kind
# gets an opcode; never raise it.
_EVAL_KIND_MAX = 20


def check_eval_kinds() -> list[str]:
    """Keep the list of expression kinds without an opcode from growing."""
    path = Path("packages/sqlite_sql/src/expr_prog.pion")
    body = re.search(r"^enum EvalKind \{\n(.*?)^\}", path.read_text(encoding="utf-8"), re.M | re.S)
    if body is None:
        return [f"{path}: enum EvalKind not found"]
    kinds = set(re.findall(r"^\s+(Eval\w+)", body.group(1), re.M)) - {"EvalUnlisted"}
    if len(kinds) != _EVAL_KIND_MAX:
        return [f"{path}: EvalKind lists {len(kinds)} kinds, expected {_EVAL_KIND_MAX} (it may only shrink)"]
    return []


def check_select_plan_tree() -> list[str]:
    """Ensure every prepared SELECT core comes from the plan tree, without an optional core."""
    errors: list[str] = []
    for path in sorted(Path("packages/sqlite_sql/src").glob("*.pion")):
        for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if "select_core_needs_subquery_cache" in line:
                errors.append(f"{path}:{lineno}: removed statement shape gate `select_core_needs_subquery_cache`")
            if path.name == "select_bind_cache.pion" and "core : Option[" in line:
                errors.append(f"{path}:{lineno}: a planned SELECT core is never optional")
    return errors


# Line budget for packages/sqlite_sql/src/exec.pion: it may only shrink as logic is split out;
# lower this cap alongside extractions and never raise it.
_EXEC_PION_MAX_LINES = 5715


def check_exec_pion_frozen() -> list[str]:
    """Keep packages/sqlite_sql/src/exec.pion from growing past its frozen line cap."""
    path = Path("packages/sqlite_sql/src/exec.pion")
    if not path.is_file():
        return [f"{path}: file not found"]
    lines = len(path.read_text(encoding="utf-8").splitlines())
    if lines > _EXEC_PION_MAX_LINES:
        return [
            f"{path}: {lines} lines exceeds frozen cap {_EXEC_PION_MAX_LINES} "
            f"(exec.pion may only shrink; split logic into dedicated modules)"
        ]
    return []


def check_plan_access_purity() -> list[str]:
    """Ensure sarg_terms and its helpers in plan_access.pion never take QueryParams, rows, or EvalCtx."""
    path = Path("packages/sqlite_sql/src/plan_access.pion")
    if not path.exists():
        return []
    text = path.read_text(encoding="utf-8")
    errors: list[str] = []
    forbidden = re.compile(r"\b(?:QueryParams|EvalRow|EvalCtx|OuterScope)\b")
    for m in re.finditer(r"^\s*(?:pub\s+)?fn\s+([A-Za-z0-9_]+)\b([^{]*)\{", text, re.M | re.S):
        fn_name = m.group(1)
        sig = m.group(2)
        lineno = text.count("\n", 0, m.start()) + 1
        bad = forbidden.search(sig)
        if bad:
            errors.append(
                f"{path}:{lineno}: `{fn_name}` signature takes `{bad.group(0)}` "
                f"(plan_access.pion must stay free of params and rows)"
            )
    return errors


def check(item):
    index, command = item
    tmp_dir = Path(os.environ.get("RUNNER_TEMP") or tempfile.gettempdir())
    log = tmp_dir / f"check-{index}.log"
    with log.open("wb") as out:
        result = subprocess.run(command.split(), stdout=out, stderr=subprocess.STDOUT)
    return command, log, result.returncode


if __name__ == "__main__":
    failed = False
    for source_check in (
        check_predicate_safety_ssot,
        check_plan_reads_no_settings,
        check_eval_kinds,
        check_select_plan_tree,
        check_exec_pion_frozen,
        check_plan_access_purity,
    ):
        errors = source_check()
        print(f"{source_check.__name__} exited with {1 if errors else 0}")
        for err in errors:
            print(err)
        failed = failed or bool(errors)
    with ThreadPoolExecutor(max_workers=4) as pool:
        for command, log, rc in pool.map(check, enumerate(CHECKS)):
            print(f"{command} exited with {rc}")
            if rc:
                print(log.read_text(errors="replace"))
                failed = True
    raise SystemExit(int(failed))
