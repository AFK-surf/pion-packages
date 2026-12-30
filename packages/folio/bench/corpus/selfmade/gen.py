#!/usr/bin/env python3
"""Regenerates the tiny self-made PDFs of the Folio first-batch corpus.

Zero dependencies, deterministic output: running it again must reproduce the
committed files byte for byte (`gen.py --check` verifies that).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def build(objects):
    """objects: list of bodies (bytes); object N is objects[N-1]; object 1 is the catalog."""
    out = bytearray(b"%PDF-1.4\n%\xe2\xe3\xcf\xd3\n")
    offsets = []
    for number, body in enumerate(objects, start=1):
        offsets.append(len(out))
        out += b"%d 0 obj\n" % number + body + b"\nendobj\n"
    xref = len(out)
    out += b"xref\n0 %d\n0000000000 65535 f \n" % (len(objects) + 1)
    for offset in offsets:
        out += b"%010d 00000 n \n" % offset
    out += b"trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n" % (len(objects) + 1, xref)
    return bytes(out)


def stream(content):
    data = content.encode("ascii")
    return b"<< /Length %d >>\nstream\n" % len(data) + data + b"\nendstream"


def vector_paths():
    content = "\n".join([
        "q 0.10 0.30 0.80 rg 20 20 120 80 re f Q",
        "q 0.85 0.20 0.20 RG 6 w 1 J 1 j 30 150 m 90 230 l 150 150 l 210 230 l S Q",
        "q 0 0.55 0.25 RG 3 w [9 4 2 4] 2 d 20 250 m 80 330 180 170 280 250 c S Q",
        "q 0.95 0.75 0.10 rg 200 40 m 280 40 l 240 110 l h 215 55 m 265 55 l 240 95 l h f* Q",
        "q 0.40 0.10 0.60 rg 0.5 w 0 0 0 RG 1 0 0.35 1 170 120 cm 0 0 m 30 40 60 40 90 0 c 60 -25 30 -25 0 0 c h B Q",
        "q 0 0 0 RG 0.25 w 20 345 m 280 346.5 l S 20 350 m 280 356 l S Q",
        "q 0.2 0.2 0.2 rg 150 300 m 170 300 l 170 320 l 150 320 l h W n 140 290 60 60 re f Q",
    ])
    return build([
        b"<< /Type /Catalog /Pages 2 0 R >>",
        b"<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
        b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 300 360] /Resources << >> /Contents 4 0 R >>",
        stream(content),
    ])


def text_standard14():
    content = "\n".join([
        "BT /F1 18 Tf 24 250 Td (Folio W0: Helvetica 18) Tj ET",
        "BT /F2 12 Tf 24 225 Td 14 TL (Times-Roman 12, two lines) Tj T* (AVAT fi fl ffi 0123456789) Tj ET",
        "BT /F3 9 Tf 24 185 Td (Courier 9: {}[]()<>|\\\\/~^) Tj ET",
        "BT /F1 10 Tf 24 160 Td [(K) 120 (erned) -250 (TJ) 80 (array)] TJ ET",
        "BT /F1 26 Tf 0.9 0.1 0.1 rg 0 0 0.6 RG 0.6 w 2 Tr 24 120 Td (Stroke) Tj ET",
        "BT /F2 14 Tf 0 g 0.94 0.34 -0.34 0.94 150 60 Tm 2 Tc 4 Tw (rotated text) Tj ET",
        "BT /F1 6 Tf 24 30 Td 120 Tz (small 6 pt, 120% horizontal scaling) Tj ET",
    ])
    fonts = b"<< /F1 5 0 R /F2 6 0 R /F3 7 0 R >>"
    return build([
        b"<< /Type /Catalog /Pages 2 0 R >>",
        b"<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
        b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 320 280] /Resources << /Font " + fonts
        + b" >> /Contents 4 0 R >>",
        stream(content),
        b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>",
        b"<< /Type /Font /Subtype /Type1 /BaseFont /Times-Roman /Encoding /WinAnsiEncoding >>",
        b"<< /Type /Font /Subtype /Type1 /BaseFont /Courier /Encoding /WinAnsiEncoding >>",
    ])


def cropbox_rotate_2page():
    # Same shape as the product crate's unit-test sample: page 2 has a CropBox and /Rotate 90.
    res = b"/Resources << /Font << /F1 5 0 R >> >>"
    return build([
        b"<< /Type /Catalog /Pages 2 0 R >>",
        b"<< /Type /Pages /Kids [3 0 R 4 0 R] /Count 2 >>",
        b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] " + res + b" /Contents 6 0 R >>",
        b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] /CropBox [10 10 190 90] /Rotate 90 "
        + res + b" /Contents 7 0 R >>",
        b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
        stream("0.1 0.3 0.8 rg 10 10 80 40 re f 0 0 0 rg BT /F1 16 Tf 20 65 Td (Hello) Tj ET"),
        stream("0.8 0.2 0.2 rg 20 20 60 40 re f"),
    ])


FILES = {
    "vector_paths.pdf": vector_paths,
    "text_standard14.pdf": text_standard14,
    "cropbox_rotate_2page.pdf": cropbox_rotate_2page,
}


def main():
    check = "--check" in sys.argv[1:]
    bad = 0
    for name, make in FILES.items():
        path = os.path.join(HERE, name)
        data = make()
        if check:
            with open(path, "rb") as handle:
                if handle.read() != data:
                    print(f"MISMATCH {name}")
                    bad += 1
        else:
            with open(path, "wb") as handle:
                handle.write(data)
            print(f"wrote {name} ({len(data)} bytes)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
