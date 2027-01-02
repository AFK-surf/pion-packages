#!/usr/bin/env python3
"""Generate a deterministic, purely synthetic multi-sheet XLSX benchmark corpus.

Zero external dependencies (Python 3 stdlib only).
Usage: python3 gen_corpus.py <out.xlsx> [rows_per_sheet=500]
"""

import sys
import zipfile


def build_xlsx(out_path: str, rows_per_sheet: int = 500) -> None:
    sheets_meta = [
        ("Ledger_Q1", 100),
        ("Ledger_Q2", 200),
        ("Inventory", 300),
        ("Summary", 400),
    ]
    departments = ["Engineering", "Design", "Operations", "Finance", "Research", "Support"]
    statuses = ["Approved", "Settled", "Pending", "Reviewed"]
    regions = ["North", "South", "East", "West"]

    # Build deduplicated shared string table
    sst_list = []
    sst_index = {}

    def intern(s: str) -> int:
        idx = sst_index.get(s)
        if idx is None:
            idx = len(sst_list)
            sst_index[s] = idx
            sst_list.append(s)
        return idx

    headers = ["Record ID", "Date", "Department", "Region", "Status", "Units", "Amount", "Tax"]
    header_ids = [intern(h) for h in headers]
    for d in departments:
        intern(d)
    for st in statuses:
        intern(st)
    for rg in regions:
        intern(rg)
    for s_idx, (s_name, _) in enumerate(sheets_meta):
        intern(f"{s_name} Consolidated Synthetic Report")
        for r in range(rows_per_sheet):
            intern(f"REC-{s_idx + 1}-{r + 1:04d}")

    content_types = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
        '<Override PartName="/xl/sharedStrings.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sharedStrings+xml"/>'
        + "".join(
            f'<Override PartName="/xl/worksheets/sheet{i + 1}.xml" '
            'ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
            for i in range(len(sheets_meta))
        )
        + "</Types>"
    )

    root_rels = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
        "</Relationships>"
    )

    core_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/">'
        "<dc:title>Synthetic Benchmark Workbook</dc:title>"
        "<dc:creator>Benchmark Generator</dc:creator>"
        "</cp:coreProperties>"
    )

    wb_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        "<sheets>"
        + "".join(
            f'<sheet name="{name}" sheetId="{i + 1}" r:id="rId{i + 1}"/>'
            for i, (name, _) in enumerate(sheets_meta)
        )
        + "</sheets></workbook>"
    )

    wb_rels = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        + "".join(
            f'<Relationship Id="rId{i + 1}" '
            'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" '
            f'Target="worksheets/sheet{i + 1}.xml"/>'
            for i in range(len(sheets_meta))
        )
        + '<Relationship Id="rId100" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
        + '<Relationship Id="rId101" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/sharedStrings" Target="sharedStrings.xml"/>'
        + "</Relationships>"
    )

    styles_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '<numFmts count="1">'
        '<numFmt numFmtId="164" formatCode="$#,##0.00"/>'
        "</numFmts>"
        '<fonts count="2">'
        "<font><sz val=\"11\"/><name val=\"Calibri\"/></font>"
        "<font><b/><sz val=\"11\"/><name val=\"Calibri\"/></font>"
        "</fonts>"
        '<fills count="2">'
        '<fill><patternFill patternType="none"/></fill>'
        '<fill><patternFill patternType="solid"><fgColor rgb="FFF2EFE8"/></patternFill></fill>'
        "</fills>"
        '<borders count="1"><border/></borders>'
        '<cellXfs count="4">'
        '<xf numFmtId="0" fontId="0" fillId="0" borderId="0"/>'
        '<xf numFmtId="0" fontId="1" fillId="1" borderId="0"><alignment horizontal="center"/></xf>'
        '<xf numFmtId="14" fontId="0" fillId="0" borderId="0"/>'
        '<xf numFmtId="164" fontId="0" fillId="0" borderId="0"/>'
        "</cellXfs>"
        "</styleSheet>"
    )

    sst_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        f'<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" count="{len(sst_list)}" uniqueCount="{len(sst_list)}">'
        + "".join(f"<si><t>{s}</t></si>" for s in sst_list)
        + "</sst>"
    )

    with zipfile.ZipFile(out_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
        zf.writestr("[Content_Types].xml", content_types)
        zf.writestr("_rels/.rels", root_rels)
        zf.writestr("docProps/core.xml", core_xml)
        zf.writestr("xl/workbook.xml", wb_xml)
        zf.writestr("xl/_rels/workbook.xml.rels", wb_rels)
        zf.writestr("xl/styles.xml", styles_xml)
        zf.writestr("xl/sharedStrings.xml", sst_xml)

        for s_idx, (s_name, seed) in enumerate(sheets_meta):
            parts = [
                '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>',
                '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">',
                '<sheetViews><sheetView tabSelected="1" workbookViewId="0"><pane ySplit="2" topLeftCell="A3" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>',
                '<cols><col min="1" max="1" width="16" customWidth="1"/><col min="2" max="5" width="14" customWidth="1"/><col min="6" max="8" width="12" customWidth="1"/></cols>',
                "<sheetData>",
                f'<row r="1"><c r="A1" t="s" s="1"><v>{intern(f"{s_name} Consolidated Synthetic Report")}</v></c></row>',
                '<row r="2">'
                + "".join(
                    f'<c r="{chr(65 + ci)}2" t="s" s="1"><v>{hid}</v></c>'
                    for ci, hid in enumerate(header_ids)
                )
                + "</row>",
            ]

            for r in range(rows_per_sheet):
                row_num = r + 3
                rec_id = intern(f"REC-{s_idx + 1}-{r + 1:04d}")
                serial_day = 46023 + ((seed + r) % 365)
                dept_id = intern(departments[(seed + r) % len(departments)])
                reg_id = intern(regions[(seed + r * 3) % len(regions)])
                st_id = intern(statuses[(seed + r * 7) % len(statuses)])
                units = 1 + ((r * 13 + seed) % 250)
                # Use exact quarter-unit amounts so IEEE-754 decimals are bit-exact across languages
                amt_q = ((r * 37 + seed * 11) % 20000) + 4
                amount = amt_q / 4.0
                tax = (amt_q // 4) / 4.0
                parts.append(
                    f'<row r="{row_num}">'
                    f'<c r="A{row_num}" t="s"><v>{rec_id}</v></c>'
                    f'<c r="B{row_num}" s="2"><v>{serial_day}</v></c>'
                    f'<c r="C{row_num}" t="s"><v>{dept_id}</v></c>'
                    f'<c r="D{row_num}" t="s"><v>{reg_id}</v></c>'
                    f'<c r="E{row_num}" t="s"><v>{st_id}</v></c>'
                    f'<c r="F{row_num}"><v>{units}</v></c>'
                    f'<c r="G{row_num}" s="3"><v>{amount:.2f}</v></c>'
                    f'<c r="H{row_num}" s="3"><f>G{row_num}*0.25</f><v>{tax:.2f}</v></c>'
                    "</row>"
                )

            footer_row = rows_per_sheet + 3
            parts.append(
                f'<row r="{footer_row}"><c r="A{footer_row}" t="s" s="1"><v>{intern(f"{s_name} Consolidated Synthetic Report")}</v></c></row>'
            )
            parts.append("</sheetData>")
            parts.append(
                '<mergeCells count="2">'
                '<mergeCell ref="A1:H1"/>'
                f'<mergeCell ref="A{footer_row}:H{footer_row}"/>'
                "</mergeCells>"
            )
            parts.append("</worksheet>")
            zf.writestr(f"xl/worksheets/sheet{s_idx + 1}.xml", "".join(parts))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.stderr.write("usage: gen_corpus.py <out.xlsx> [rows_per_sheet]\n")
        sys.exit(2)
    rows = int(sys.argv[2]) if len(sys.argv) >= 3 else 500
    build_xlsx(sys.argv[1], rows)
