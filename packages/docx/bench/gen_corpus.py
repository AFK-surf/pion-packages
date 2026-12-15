#!/usr/bin/env python3
"""Deterministic realistic DOCX corpus generator for packages/docx benchmarks."""
import sys
import zipfile


def build_docx(out_path: str, sections: int = 80) -> None:
    content_types = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Default Extension="png" ContentType="image/png"/>'
        '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
        '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
        '<Override PartName="/word/numbering.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.numbering+xml"/>'
        '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
        '</Types>'
    )
    root_rels = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
        '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
        '</Relationships>'
    )
    doc_rels = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rIdStyles" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
        '<Relationship Id="rIdNum" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/numbering" Target="numbering.xml"/>'
        '<Relationship Id="rIdLink1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/hyperlink" Target="https://example.com/spec" TargetMode="External"/>'
        '<Relationship Id="rIdImg1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/chart.png"/>'
        '</Relationships>'
    )
    core_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/" '
        'xmlns:dcterms="http://purl.org/dc/terms/" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">'
        '<dc:title>Benchmark Report</dc:title>'
        '<dc:creator>Lin Example</dc:creator>'
        '<dc:subject>Performance</dc:subject>'
        '<dc:description>Deterministic OOXML benchmark corpus</dc:description>'
        '<dcterms:created xsi:type="dcterms:W3CDTF">2026-01-01T00:00:00Z</dcterms:created>'
        '<dcterms:modified xsi:type="dcterms:W3CDTF">2026-02-01T00:00:00Z</dcterms:modified>'
        '</cp:coreProperties>'
    )
    styles_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
        '<w:style w:type="paragraph" w:styleId="Heading1"><w:name w:val="heading 1"/><w:pPr><w:outlineLvl w:val="0"/></w:pPr></w:style>'
        '<w:style w:type="paragraph" w:styleId="Heading2"><w:name w:val="heading 2"/><w:pPr><w:outlineLvl w:val="1"/></w:pPr></w:style>'
        '<w:style w:type="character" w:styleId="CodeChar"><w:rPr><w:rFonts w:ascii="Consolas"/></w:rPr></w:style>'
        '</w:styles>'
    )
    numbering_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<w:numbering xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
        '<w:abstractNum w:abstractNumId="0"><w:lvl w:ilvl="0"><w:numFmt w:val="bullet"/></w:lvl></w:abstractNum>'
        '<w:abstractNum w:abstractNumId="1"><w:lvl w:ilvl="0"><w:numFmt w:val="decimal"/></w:lvl></w:abstractNum>'
        '<w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num>'
        '<w:num w:numId="2"><w:abstractNumId w:val="1"/></w:num>'
        '</w:numbering>'
    )

    body_parts = []
    for i in range(sections):
        body_parts.append(
            f'<w:p><w:pPr><w:pStyle w:val="Heading1"/></w:pPr>'
            f'<w:r><w:t>Section {i}: 架构与性能概览</w:t></w:r></w:p>'
        )
        body_parts.append(
            f'<w:p>'
            f'<w:r><w:rPr><w:b/></w:rPr><w:t>Summary {i}: </w:t></w:r>'
            f'<w:r><w:t>The quick brown fox jumps over the lazy dog while parsing OOXML parts with strict limits. </w:t></w:r>'
            f'<w:r><w:rPr><w:i/><w:u w:val="single"/></w:rPr><w:t>Emphasis block {i}</w:t></w:r>'
            f'<w:r><w:rPr><w:rStyle w:val="CodeChar"/></w:rPr><w:t> parse_with_limits()</w:t></w:r>'
            f'<w:hyperlink r:id="rIdLink1"><w:r><w:t> Reference</w:t></w:r></w:hyperlink>'
            f'</w:p>'
        )
        for j in range(3):
            body_parts.append(
                f'<w:p><w:pPr><w:numPr><w:ilvl w:val="0"/><w:numId w:val="{1 if j % 2 == 0 else 2}"/></w:numPr></w:pPr>'
                f'<w:r><w:t>Item {i}.{j} covering XML namespaces, ZIP decompression, and table extraction.</w:t></w:r></w:p>'
            )
        if i % 2 == 0:
            rows = []
            rows.append(
                '<w:tr><w:trPr><w:tblHeader/></w:trPr>'
                '<w:tc><w:p><w:r><w:t>Metric</w:t></w:r></w:p></w:tc>'
                '<w:tc><w:p><w:r><w:t>Value</w:t></w:r></w:p></w:tc>'
                '<w:tc><w:p><w:r><w:t>Notes</w:t></w:r></w:p></w:tc>'
                '</w:tr>'
            )
            for r in range(4):
                rows.append(
                    f'<w:tr>'
                    f'<w:tc><w:p><w:r><w:t>Row-{i}-{r}</w:t></w:r></w:p></w:tc>'
                    f'<w:tc><w:p><w:r><w:t>{(i * 17 + r * 31) % 997}</w:t></w:r></w:p></w:tc>'
                    f'<w:tc><w:p><w:r><w:t>Verified sample data {r}</w:t></w:r></w:p></w:tc>'
                    f'</w:tr>'
                )
            body_parts.append("<w:tbl>" + "".join(rows) + "</w:tbl>")

    doc_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<w:body>' + "".join(body_parts) + '</w:body></w:document>'
    )
    png_stub = b"\x89PNG\r\n\x1a\n" + bytes((k * 37) & 0xFF for k in range(256))

    with zipfile.ZipFile(out_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
        zf.writestr("[Content_Types].xml", content_types)
        zf.writestr("_rels/.rels", root_rels)
        zf.writestr("word/_rels/document.xml.rels", doc_rels)
        zf.writestr("docProps/core.xml", core_xml)
        zf.writestr("word/styles.xml", styles_xml)
        zf.writestr("word/numbering.xml", numbering_xml)
        zf.writestr("word/document.xml", doc_xml)
        zf.writestr("word/media/chart.png", png_stub)


if __name__ == "__main__":
    out = sys.argv[1]
    secs = int(sys.argv[2]) if len(sys.argv) > 2 else 80
    build_docx(out, secs)
