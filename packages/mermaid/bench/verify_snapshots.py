#!/usr/bin/env python3
"""Verify untimed AST and SVG snapshots produced by run_merman_bench.sh."""

import argparse
import hashlib
import json
import math
import re
import xml.etree.ElementTree as ET
from pathlib import Path

SVG = "{http://www.w3.org/2000/svg}svg"
NUMBER = re.compile(r"[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?")
NONFINITE = re.compile(r"\b(?:nan|inf(?:inity)?)\b", re.IGNORECASE)
PAINT = re.compile(
    r"(?:[a-z]{1,64}|\#(?:[0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})"
    r"|(?:rgba?|hsla?)\([0-9,.%/ +\-deg]+\))",
    re.IGNORECASE,
)
FRAGMENT = re.compile(r"url\(#[\w.:-]+\)")
COORDS = {
    "x", "y", "x1", "y1", "x2", "y2", "cx", "cy", "r", "rx", "ry",
    "width", "height", "dx", "dy", "viewBox", "d", "points", "transform",
    "refX", "refY", "markerWidth", "markerHeight", "stroke-width",
    "font-size", "opacity", "stroke-dasharray", "stroke-dashoffset",
}
PAINTS = {"fill", "stroke", "color", "stop-color", "flood-color", "lighting-color"}


def load_counts(path):
    rows = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        case, kind, *counts = line.split("\t")
        if not case or case in rows or len(counts) != 4 or any(not n.isdecimal() for n in counts):
            raise ValueError(f"{path}: invalid count row {line!r}")
        rows[case] = (kind, *(int(n) for n in counts))
    if not rows:
        raise ValueError(f"{path}: no snapshots")
    return rows


def check_paint(name, value, reference, diagnostics):
    if not PAINT.fullmatch(value) and not (reference and FRAGMENT.fullmatch(value)):
        message = f"invalid {name}={value!r}"
        if reference:
            diagnostics.add(message)
        else:
            raise ValueError(message)


def check_svg(raw, reference):
    if not raw.startswith(b"<svg ") or not raw.rstrip().endswith(b"</svg>"):
        raise ValueError("missing closed SVG root")
    if b"<!DOCTYPE" in raw.upper() or b"<!ENTITY" in raw.upper():
        raise ValueError("document type or entity declaration")
    diagnostics = set()
    root = ET.fromstring(raw)
    if root.tag != SVG:
        raise ValueError("expected SVG namespace")
    raw_box = root.get("viewBox", "")
    box = [float(x) for x in raw_box.replace(",", " ").split()]
    if len(box) != 4 or not all(map(math.isfinite, box)) or min(box[2:]) <= 0:
        raise ValueError(f"invalid viewBox {raw_box!r}")
    for element in root.iter():
        tag = element.tag.rsplit("}", 1)[-1].lower()
        if tag in {"script", "iframe", "object", "embed"}:
            raise ValueError(f"active element {tag!r}")
        for attr, raw_value in element.attrib.items():
            name = attr.rsplit("}", 1)[-1]
            value = raw_value.strip()
            if name.lower().startswith("on"):
                raise ValueError(f"event-handler attribute {name!r}")
            if name.lower() in {"href", "src"} and not value.startswith("#"):
                raise ValueError(f"external URI {value!r}")
            if name in COORDS and (
                NONFINITE.search(value) or any(not math.isfinite(float(n)) for n in NUMBER.findall(value))
            ):
                raise ValueError(f"nonfinite {name}={value!r}")
            if name in PAINTS:
                check_paint(name, value, reference, diagnostics)
            if name == "style":
                if re.search(r"(?:javascript\s*:|expression\s*\()", value, re.IGNORECASE):
                    raise ValueError(f"active style {value!r}")
                for declaration in value.split(";"):
                    prop, sep, paint = declaration.partition(":")
                    if sep and prop.strip() in PAINTS:
                        check_paint(prop.strip(), paint.removesuffix("!important").strip(), reference, diagnostics)
    record = {"sha256": hashlib.sha256(raw).hexdigest(), "bytes": len(raw), "viewBox": box}
    if diagnostics:
        record["paint_diagnostics"] = sorted(diagnostics)
    return record


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reference", type=Path)
    parser.add_argument("pion", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    ref_counts = load_counts(args.reference / "counts.tsv")
    pion_counts = load_counts(args.pion / "counts.tsv")
    if ref_counts.keys() != pion_counts.keys():
        raise SystemExit(f"snapshot case sets differ: {ref_counts.keys() ^ pion_counts.keys()}")
    snapshots = {}
    errors = []
    for case, expected in ref_counts.items():
        got = pion_counts[case]
        fields = ("kind", "nodes", "edges", "namespaces", "groups")
        for field, a, b in zip(fields, expected, got):
            if a != b:
                errors.append(f"{case}: {field}: Merman={a}, Pion={b}")
        record = dict(zip(fields, got))
        for implementation, path in (("merman", args.reference), ("pion", args.pion)):
            try:
                record[implementation] = check_svg(
                    (path / f"{case}.svg").read_bytes(), implementation == "merman",
                )
                for diagnostic in record[implementation].get("paint_diagnostics", []):
                    print(f"{case}: reference SVG: {diagnostic}")
            except (ValueError, ET.ParseError) as error:
                errors.append(f"{case}: {implementation}: {error}")
        snapshots[case] = record
    args.output.write_text(json.dumps(snapshots, indent=2) + "\n", encoding="utf-8")
    if errors:
        raise SystemExit("\n".join(errors))
    print(f"Verified AST counts, finite geometry and safe Pion SVG for {len(snapshots)} diagrams")


if __name__ == "__main__":
    main()
