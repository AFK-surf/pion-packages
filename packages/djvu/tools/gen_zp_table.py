#!/usr/bin/env python3
"""Deterministic generator for `packages/djvu/src/zp_table.pion` from `djvu_v3_tables.json`.

Usage:
  python3 packages/djvu/tools/gen_zp_table.py          # write src/zp_table.pion
  python3 packages/djvu/tools/gen_zp_table.py --check  # verify byte-exact match
"""

from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TABLES_JSON = ROOT / "tools" / "djvu_v3_tables.json"
OUT_PION = ROOT / "src" / "zp_table.pion"


def render() -> str:
    data = json.loads(TABLES_JSON.read_text(encoding="utf-8"))
    zp = data["zp_state_table"]
    rows = zp["rows"]
    expected_sha = zp["rows_sha256"]

    if len(rows) != 251:
        raise SystemExit(f"expected 251 ZP states, got {len(rows)}")

    compact = json.dumps(rows, separators=(",", ":")).encode("utf-8")
    actual_sha = hashlib.sha256(compact).hexdigest()
    if actual_sha != expected_sha:
        raise SystemExit(
            f"rows_sha256 mismatch: computed {actual_sha}, expected {expected_sha}"
        )

    deltas = [r[0] for r in rows]
    thetas = [r[1] for r in rows]
    mus = [r[2] for r in rows]
    lambdas = [r[3] for r in rows]

    def fmt_array(name: str, vals: list[int], per_line: int = 12) -> list[str]:
        lines = [f"let {name} : FixedArray[Int] = ["]
        for i in range(0, len(vals), per_line):
            chunk = ", ".join(str(v) for v in vals[i : i + per_line])
            lines.append(f"  {chunk},")
        lines.append("]")
        return lines

    out: list[str] = [
        "///| Generated from `tools/djvu_v3_tables.json` by `tools/gen_zp_table.py`.",
        "///| Do not edit by hand; run `python3 packages/djvu/tools/gen_zp_table.py --check`.",
        f"///| Table 9 (251 states), compact JSON SHA-256: `{expected_sha}`.",
        "",
        "let ZP_STATE_COUNT : Int = 251",
        "",
        f'let ZP_TABLE_ROWS_SHA256 : String = "{expected_sha}"',
        "",
    ]
    out.extend(fmt_array("ZP_DELTA", deltas, 10))
    out.append("")
    out.extend(fmt_array("ZP_THETA", thetas, 10))
    out.append("")
    out.extend(fmt_array("ZP_MU", mus, 16))
    out.append("")
    out.extend(fmt_array("ZP_LAMBDA", lambdas, 16))
    out.append("")
    return "\n".join(out)


def main() -> int:
    check = "--check" in sys.argv[1:]
    content = render()
    if check:
        if not OUT_PION.exists():
            print(f"FAIL: missing {OUT_PION}", file=sys.stderr)
            return 1
        existing = OUT_PION.read_text(encoding="utf-8")
        if existing != content:
            print(
                f"FAIL: {OUT_PION} is out of date; run `python3 packages/djvu/tools/gen_zp_table.py`",
                file=sys.stderr,
            )
            return 1
        print("OK: zp_table.pion matches tools/djvu_v3_tables.json")
        return 0
    OUT_PION.parent.mkdir(parents=True, exist_ok=True)
    OUT_PION.write_text(content, encoding="utf-8")
    print(f"Wrote {OUT_PION} ({len(content)} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
