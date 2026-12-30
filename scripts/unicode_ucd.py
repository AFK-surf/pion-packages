"""Shared input validation and byte-table encoding for the Unicode 16.0.0 generators."""

import hashlib
import os
import zipfile
from pathlib import Path

VERSION = "16.0.0"
URL = f"https://www.unicode.org/Public/{VERSION}/ucd/UCD.zip"
DEFAULT_PATH = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / f"ucd-{VERSION}.zip"
CODEPOINTS = 0x110000
HASHES = {
    "UnicodeData.txt": "ff58e5823bd095166564a006e47d111130813dcf8bf234ef79fa51a870edb48f",
    "DerivedNormalizationProps.txt": "4d4c03892dea9146d674b686e495df2d55a28d071ac474041d73518f887abddc",
    "NormalizationTest.txt": "d811971453e7075e1ad56fb1b301eece5aa80757b81f6156e74a1bfb3ae5ceb1",
    "PropertyValueAliases.txt": "440fd3e5460b9bfe31da67b6f923992e1989d31fe2ed91e091c4b8f8e2620bf9",
    "ScriptExtensions.txt": "049117ce26b9769fe2749b06eef51a50a89faef4a97764dd2d81daa715980700",
    "Scripts.txt": "9e88f0a677df47311106340be8ede2ecdacd9c1c931831218d2be6d5508e0039",
}


def add_ucd_arg(parser):
    parser.add_argument("--ucd", type=Path, default=DEFAULT_PATH,
                        help=f"official UCD.zip or extracted directory (download from {URL})")


def rows(source, name):
    if source.is_dir():
        data = (source / name).read_bytes()
    elif source.is_file():
        with zipfile.ZipFile(source) as archive:
            data = archive.read(name)
    else:
        raise SystemExit(f"UCD input {source} missing; use --ucd with {URL} or its extracted files")
    if hashlib.sha256(data).hexdigest() != HASHES[name]:
        raise SystemExit(f"UCD {VERSION} SHA-256 mismatch: {name}")
    for line in data.decode("utf-8").splitlines():
        body = line.split("#", 1)[0].strip()
        if body:
            yield [field.strip() for field in body.split(";")]


def ranges(source, name):
    for spec, *values in rows(source, name):
        begin, _, end = spec.partition("..")
        yield int(begin, 16), int(end or begin, 16), values


def unicode_data(source):
    """Yield inclusive ranges, merging UnicodeData First/Last records."""
    pending = None
    for cp_hex, name, *fields in rows(source, "UnicodeData.txt"):
        cp = int(cp_hex, 16)
        if name.endswith(", First>"):
            assert pending is None
            pending = (cp, fields)
        elif name.endswith(", Last>"):
            assert pending is not None and pending[1] == fields
            yield pending[0], cp, fields
            pending = None
        else:
            assert pending is None
            yield cp, cp, fields
    assert pending is None


def normalization_vectors(source):
    part = None
    for row in rows(source, "NormalizationTest.txt"):
        if row[0].startswith("@Part"):
            part = int(row[0][5:])
        else:
            assert part is not None and len(row) == 6
            yield part, [tuple(int(cp, 16) for cp in column.split()) for column in row[:5]]


def string_bytes(name, data):
    literal = "".join(f"\\x{value:02X}" for value in data)
    return f'let {name} : String = "{literal}"\n'


def byte_trie(name, values):
    """Encode a byte property with blocks of 32 codepoints and 32 block IDs."""
    limit = len(values.rstrip(b"\0"))
    values = values[:limit] + bytes((-limit) % 1024)
    leaves = {}
    leaf_ids = []
    for i in range(0, len(values), 32):
        block = bytes(values[i:i + 32])
        leaf_ids.append(leaves.setdefault(block, len(leaves)))
    root = []
    groups = {}
    for i in range(0, len(leaf_ids), 32):
        group = tuple(leaf_ids[i:i + 32])
        root.append(groups.setdefault(group, len(groups)))
    root = bytes(root)
    middle = b"".join(index.to_bytes(2, "little") for group in groups for index in group)
    data_name = f"{name}_blob"
    source = string_bytes(data_name, root + middle + b"".join(leaves))
    source += f"""
fn {name}(cp : Int) -> Int {{
  if cp.reinterpret_as_uint() >= {limit}U {{
    return 0
  }}
  let blob = {data_name}
  let pos = {len(root)} + ((blob.code_unit_at(cp >> 10) << 5) | ((cp >> 5) & 31)) * 2
  let leaf = blob.code_unit_at(pos) | (blob.code_unit_at(pos + 1) << 8)
  blob.code_unit_at({len(root + middle)} + ((leaf << 5) | (cp & 31)))
}}
"""
    return source


def int_trie(name, values, width=1, leaf_bits=4):
    """Encode integer values (`width` little-endian bytes each) with leaves of
    2**leaf_bits codepoints and groups of 32 leaf IDs. Codepoints at or past the
    last nonzero value read as zero."""
    leaf = 1 << leaf_bits
    span = leaf * 32
    limit = len(values)
    while limit and values[limit - 1] == 0:
        limit -= 1
    values = list(values[:limit]) + [0] * ((-limit) % span)
    leaves = {}
    leaf_ids = []
    for i in range(0, len(values), leaf):
        block = tuple(values[i:i + leaf])
        leaf_ids.append(leaves.setdefault(block, len(leaves)))
    root = []
    groups = {}
    for i in range(0, len(leaf_ids), 32):
        group = tuple(leaf_ids[i:i + 32])
        root.append(groups.setdefault(group, len(groups)))
    assert max(root) < 256 and len(leaves) < 65536
    root = bytes(root)
    middle = b"".join(index.to_bytes(2, "little") for group in groups for index in group)
    data = b"".join(v.to_bytes(width, "little") for block in leaves for v in block)
    blob = root + middle + data
    shift = leaf_bits + 5
    data_name = f"{name}_blob"
    if width == 1:
        read = f"{data_name}.code_unit_at(at)"
    else:
        assert width == 2
        read = f"{data_name}.code_unit_at(at) | ({data_name}.code_unit_at(at + 1) << 8)"
    at = f"{len(root + middle)} + ((leaf << {leaf_bits}) | (cp & {leaf - 1}))"
    if width != 1:
        at = f"{len(root + middle)} + ((leaf << {leaf_bits}) | (cp & {leaf - 1})) * {width}"
    tail = f"  {read}\n"
    return string_bytes(data_name, blob) + f"""
fn {name}(cp : Int) -> Int {{
  if cp.reinterpret_as_uint() >= {limit}U {{
    return 0
  }}
  let group = {data_name}.code_unit_at(cp >> {shift})
  let pos = {len(root)} + ((group << 5) | ((cp >> {leaf_bits}) & 31)) * 2
  let leaf = {data_name}.code_unit_at(pos) | ({data_name}.code_unit_at(pos + 1) << 8)
  let at = {at}
""" + tail + "}\n"


def two_stage_table(name, values, table, block_bits):
    """Map codepoints to an index into `table` (a list of ints) with a byte per block of
    2**block_bits codepoints naming a deduplicated block of byte indices. Codepoints at or
    past the last nonzero index read as table[0]."""
    block = 1 << block_bits
    limit = len(values)
    while limit and values[limit - 1] == 0:
        limit -= 1
    values = list(values[:limit]) + [0] * ((-limit) % block)
    blocks = {}
    stage1 = []
    for i in range(0, len(values), block):
        stage1.append(blocks.setdefault(tuple(values[i:i + block]), len(blocks)))
    assert len(blocks) <= 256 and max(values) < len(table) <= 256
    blob = bytes(stage1) + bytes(v for b in blocks for v in b)
    entries = ", ".join(str(v) for v in table)
    return string_bytes(f"{name}_blob", blob) + f"""
let {name}_table : ImmArray[Int] = [{entries}]

fn {name}(cp : Int) -> Int {{
  if cp.reinterpret_as_uint() >= {limit}U {{
    return {table[0]}
  }}
  let block = {name}_blob.code_unit_at(cp >> {block_bits})
  {name}_table[{name}_blob.code_unit_at({len(stage1)} + ((block << {block_bits}) | (cp & {block - 1})))]
}}
"""


def emit(path, contents, check):
    if not check:
        path.write_text(contents, encoding="utf-8")
    elif not path.is_file() or path.read_text(encoding="utf-8") != contents:
        raise SystemExit(f"generated file differs: {path}")
