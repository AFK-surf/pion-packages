#!/usr/bin/env python3
"""Head-to-head XLSX parsing reference runner using Python openpyxl (MIT)."""

import datetime
import io
import sys
import openpyxl


MASK64 = (1 << 64) - 1


def fnv1a_update(h: int, s: str) -> int:
    for b in s.encode("utf-8"):
        h ^= b
        h = (h * 0x100000001B3) & MASK64
    return h


def main() -> int:
    if len(sys.argv) < 3:
        sys.stderr.write("usage: bench_openpyxl.py <file.xlsx> <iters>\n")
        return 2
    path = sys.argv[1]
    iters = int(sys.argv[2])
    with open(path, "rb") as f:
        raw = f.read()

    total_sheets = 0
    total_rows = 0
    total_cells = 0
    total_merges = 0
    last_hash = 0

    for _ in range(iters):
        wb = openpyxl.load_workbook(io.BytesIO(raw), data_only=True)
        h = 0xCBF29CE484222325
        total_sheets += len(wb.worksheets)
        for ws in wb.worksheets:
            h = fnv1a_update(h, ws.title)
            h = fnv1a_update(h, "|")
            total_merges += len(ws.merged_cells.ranges)
            for r_idx, row in enumerate(ws.iter_rows(values_only=True)):
                row_has_cell = False
                for c_idx, val in enumerate(row):
                    if val is None:
                        continue
                    row_has_cell = True
                    total_cells += 1
                    h = fnv1a_update(h, str(r_idx))
                    h = fnv1a_update(h, ":")
                    h = fnv1a_update(h, str(c_idx))
                    h = fnv1a_update(h, "=")
                    if isinstance(val, bool):
                        token = "B:1" if val else "B:0"
                    elif isinstance(val, (datetime.datetime, datetime.date)):
                        token = "D:" + val.strftime("%Y-%m-%d")
                    elif isinstance(val, (int, float)):
                        token = f"N:{val:.2f}"
                    elif isinstance(val, str):
                        token = "S:" + val
                    else:
                        token = "S:" + str(val)
                    h = fnv1a_update(h, token)
                    h = fnv1a_update(h, ";")
                if row_has_cell:
                    total_rows += 1
        wb.close()
        last_hash = h

    print(
        f"sheets={total_sheets} rows={total_rows} cells={total_cells} "
        f"merges={total_merges} fnv1a64={last_hash}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
