"""Run independent checks after the workflow has fetched all registry tags."""

from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import subprocess

CHECKS = [
    "python3 -B scripts/docs.py --check",
    "python3 -B scripts/test_docs.py",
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
    "python3 -B packages/psl/scripts/gen_psl_index.py --check",
    "python3 -B packages/crypto/scripts/gen_base_tables.py --check",
    "python3 -B packages/brotli/scripts/gen_tables.py --check",
    "python3 -B packages/sctp/tools/gen_crc32c.py --check",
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


def check(item):
    index, command = item
    log = Path(os.environ["RUNNER_TEMP"]) / f"check-{index}.log"
    with log.open("wb") as out:
        result = subprocess.run(command.split(), stdout=out, stderr=subprocess.STDOUT)
    return command, log, result.returncode


if __name__ == "__main__":
    failed = False
    with ThreadPoolExecutor(max_workers=4) as pool:
        for command, log, rc in pool.map(check, enumerate(CHECKS)):
            print(f"{command} exited with {rc}")
            if rc:
                print(log.read_text(errors="replace"))
                failed = True
    raise SystemExit(int(failed))
