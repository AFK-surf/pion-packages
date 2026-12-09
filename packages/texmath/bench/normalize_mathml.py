#!/usr/bin/env python3
"""Canonicalize the tightly shared KaTeX/math-core MathML subset."""

import re
import sys
from xml.etree import ElementTree as ET


NS = "{http://www.w3.org/1998/Math/MathML}"


def canonical_mathml(raw):
    xml = raw.decode("utf-8")
    xml = xml.replace("&ApplyFunction;", "&#x2061;").replace("&InvisibleTimes;", "&#x2062;")
    root = ET.fromstring(xml)
    if root.tag == "span" and root.attrib == {"class": "katex"}:
        if len(root) != 1 or root.text is not None or root[0].tail is not None:
            raise ValueError("unexpected KaTeX wrapper contents")
        root = root[0]
    if root.tag != NS + "math" or len(root) != 1 or root[0].tag != NS + "semantics":
        raise ValueError("expected an annotated MathML document")
    semantics = root[0]
    if len(semantics) != 2 or semantics[1].tag != NS + "annotation":
        raise ValueError("expected a presentation tree followed by the source annotation")
    if semantics[1].attrib != {"encoding": "application/x-tex"}:
        raise ValueError("expected a LaTeX source annotation")
    presentation = semantics[0]
    # KaTeX adds a root mrow even for an expression with a single presentation node.
    while (
        presentation.tag == NS + "mrow"
        and len(presentation) == 1
        and not presentation.attrib
        and presentation.text is None
        and presentation.tail is None
        and presentation[0].tail is None
    ):
        presentation = presentation[0]
    semantics[0] = presentation
    return ET.canonicalize(ET.tostring(root, encoding="unicode"))


def main():
    rows = sys.stdin.buffer.read().split(b"\n")
    if len(rows) < 3 or rows[-1] != b"":
        raise ValueError("expected renders and a newline-terminated count/length footer")
    formulas = rows[:-2]
    footer = re.fullmatch(rb"COUNT=(\d+) BYTES=(\d+)", rows[-2])
    if footer is None:
        raise ValueError("malformed count/length footer")
    count, byte_count = map(int, footer.groups())
    passes, remainder = divmod(count, len(formulas))
    if passes < 1 or remainder or byte_count != passes * sum(map(len, formulas)):
        raise ValueError("invalid render count or byte count")
    documents = [canonical_mathml(formula) for formula in formulas]
    documents.append(f"COUNT={count}")
    sys.stdout.buffer.write(("\n".join(documents) + "\n").encode("utf-8"))


if __name__ == "__main__":
    try:
        main()
    except (ValueError, ET.ParseError) as error:
        sys.exit(str(error))
