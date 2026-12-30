#!/usr/bin/env python3
"""Reproduce the Folio data modules from the assets in hayro-cmap 0.1.1 and hayro-font 0.5.0."""

import argparse
import base64
import hashlib
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
CMAP = ("cmaps.brotli", "cmaps_brotli_b64", 250740,
        "ddf37af521d904d5646c2fc37b2b7e912dc1b56f0d210190b61f598154758e46")
FONTS = (
    ("FoxitSans.pfb", "pfb_foxitsans", 15025,
     "a02339e95d20db14cbdfc1c6baf359cd36a091d5434925c3a4040f60e1a1af9e"),
    ("FoxitSansBold.pfb", "pfb_foxitsansbold", 16344,
     "7bdfa36de1d5757dcfaf8b8a4be95c6e41c40fa70dbed9d78bf979a7b9959054"),
    ("FoxitSansItalic.pfb", "pfb_foxitsansitalic", 16339,
     "7751cbefeda351708dae8c4a88db043411bc39ab2ae2097685da845d4d16f307"),
    ("FoxitSansBoldItalic.pfb", "pfb_foxitsansbolditalic", 16418,
     "555ce45924338e2e4b32821910221ce85da691fd59a9723c4c971a7c5627fc8b"),
    ("FoxitFixed.pfb", "pfb_foxitfixed", 17597,
     "b6c8fe53f134b8b6d4578cd2d544df4cee9624c4efa8d51a560fb40ea296101b"),
    ("FoxitFixedBold.pfb", "pfb_foxitfixedbold", 18055,
     "f1b7159702973f54fc86254ea38bcf3712b2a736eb3a0995751e9f4bb45ad603"),
    ("FoxitFixedItalic.pfb", "pfb_foxitfixeditalic", 18746,
     "5007faf8320fa1fcc08b8894b356ad976f60b992ba29ee5272578bbdebaf3876"),
    ("FoxitFixedBoldItalic.pfb", "pfb_foxitfixedbolditalic", 19151,
     "8a000945843bd31add06aee63bf9fd41b7578b4f3242a4b7cd46349ad9d24d4d"),
    ("FoxitSerif.pfb", "pfb_foxitserif", 19469,
     "4f57d2b9d884af8f907bf22df6019b52d86cbf6214fdbd02b1ae05472a543f35"),
    ("FoxitSerifBold.pfb", "pfb_foxitserifbold", 19395,
     "0bdf4b04e964139818d51eda03d566ba999fc3ba2421b1c6c51f9dc969022e80"),
    ("FoxitSerifItalic.pfb", "pfb_foxitserifitalic", 21227,
     "610ae0687198045c4db5d1a6650fd5e92536631706382eb8b72e38df578d0ae9"),
    ("FoxitSerifBoldItalic.pfb", "pfb_foxitserifbolditalic", 20733,
     "a406cac82583bf98175cb62c87ed5e95c45fbb34eece63a10b0a13e793cb2e10"),
    ("FoxitDingbats.pfb", "pfb_foxitdingbats", 29513,
     "845c752392b6c914fb989c75a08b7792b88f542d2499042ef2889f8c814a16ed"),
    ("FoxitSymbol.pfb", "pfb_foxitsymbol", 16729,
     "47967d055530e7357088a08403115425643ec2cdfd6201ba8af0fbd7116c1539"),
)


def source(path, upstream, pinned):
    # Offline checks decode the checked-in payload, verify it against the
    # upstream pin and regenerate the canonical Pion text.
    embedded = {} if upstream else dict(re.findall(
        r'^let (\w+) : String = "([A-Za-z0-9+/=]+)"$', path.read_text(), re.M
    ))
    for filename, name, size, expected in pinned:
        data = ((upstream / filename).read_bytes() if upstream
                else base64.b64decode(embedded[name], validate=True))
        if len(data) != size or hashlib.sha256(data).hexdigest() != expected:
            raise ValueError(f"{filename}: bytes differ from the pinned upstream asset")
        encoded = base64.b64encode(data).decode("ascii")
        yield filename, name, size, expected, encoded


def cmap_text(rows):
    filename, name, size, sha, encoded = next(rows)
    return (
        f"///| `assets/{filename}` of hayro-cmap 0.1.1 (Adobe cmap-resources as binary CMaps, brotli-compressed), base64.\n"
        f"///| {size} bytes, SHA-256 {sha}. Do not edit.\n"
        "///|\n"
        "///| Adobe cmap-resources, Copyright Adobe, BSD-3-Clause (see `THIRD_PARTY_NOTICES.md`).\n\n"
        f'let {name} : String = "{encoded}"\n'
    )


def font_text(rows):
    header = (
        "///| The Foxit PDFium fonts hayro-font 0.5.0 embeds for the 14 standard fonts (`embed-fonts`), "
        "bare CFF (named `.pfb` upstream), base64. Do not\n"
        "///| edit; `StandardFont::get_font_data` of hayro-font picks the same file for each font.\n"
        "///|\n"
        "///| Copyright 2014 PDFium Authors, BSD-3-Clause (see `THIRD_PARTY_NOTICES.md`)."
    )
    chunks = [header]
    for filename, name, size, sha, encoded in rows:
        chunks.append(f'///| `{filename}`, {size} bytes, SHA-256 {sha}.\nlet {name} : String = "{encoded}"')
    return "\n\n".join(chunks) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--cmap-assets", type=Path, help="hayro-cmap 0.1.1 assets directory")
    parser.add_argument("--std14-assets", type=Path, help="hayro-font 0.5.0 assets directory")
    args = parser.parse_args()
    if not args.check and not (args.cmap_assets and args.std14_assets):
        parser.error("generation requires both upstream asset directories")
    for package, upstream, pinned, generate in (
        ("folio_cmaps", args.cmap_assets, (CMAP,), cmap_text),
        ("folio_std14", args.std14_assets, FONTS, font_text),
    ):
        path = ROOT / "packages" / package / "src" / "data.pion"
        try:
            content = generate(source(path, upstream, pinned))
        except (ValueError, OSError, KeyError) as error:
            parser.exit(1, f"{package}: {error}\n")
        if args.check:
            if content != path.read_text():
                parser.exit(1, f"{path.relative_to(ROOT)} differs from generated data\n")
            print(f"{package}: verified {len(pinned)} pinned upstream assets")
        else:
            path.write_text(content)


if __name__ == "__main__":
    main()
