#!/usr/bin/env python3
"""Closed byte ledger of a WebAssembly module with a name section (zero dependencies).

    wasm_ledger.py named.wasm [--map link.map] [--assets DIR ...] [--crates Cargo.lock]
                   [--same-code-as other.wasm] [--top N]

Prints, in this order:
  1. the file header and every section (id byte + size field, payload), summing to the file size;
  2. code bytes grouped by crate, from the demangled function names;
  3. data bytes grouped by origin: asset files found verbatim (searched under --assets),
     named statics (from the linker map), anonymous constants, padding and segment headers.

Attribution rules (they decide a priority order for optimization work, nothing more;
inlining, generics and LTO move code between crates):
  * `a::b::f`                     -> crate `a`
  * `<T as Trait>::f`             -> crate of T; when T is a primitive or a std type, crate of Trait
  * core/alloc/std generic code naming another crate in its type arguments
                                  -> `std generics for <that crate>` (kept apart from both)
  * names without a path          -> `(runtime / exports / compiler-builtins)`
  * functions without a name      -> `(unnamed)`
"""
import argparse
import collections
import os
import re
import sys

STD = {"core", "alloc", "std"}
SECTION_NAMES = {0: "custom", 1: "type", 2: "import", 3: "function", 4: "table", 5: "memory", 6: "global",
                 7: "export", 8: "start", 9: "elem", 10: "code", 11: "data", 12: "datacount", 13: "tag"}
PRIMITIVES = {"bool", "char", "str", "u8", "u16", "u32", "u64", "u128", "usize", "i8", "i16", "i32", "i64",
              "i128", "isize", "f32", "f64", "T", "F", "dyn", "impl", "fn", "unsafe", "extern", "mut", "const"}


def leb(data, pos):
    result = shift = 0
    while True:
        byte = data[pos]
        pos += 1
        result |= (byte & 0x7F) << shift
        shift += 7
        if not byte & 0x80:
            return result, pos


def demangle_legacy(symbol):
    if not (symbol.startswith("_ZN") and symbol.endswith("E")):
        return symbol
    pos, parts = 3, []
    while pos < len(symbol) - 1:
        match = re.match(r"\d+", symbol[pos:])
        if not match:
            return symbol
        length = int(match.group())
        pos += len(match.group())
        parts.append(symbol[pos:pos + length])
        pos += length
    text = "::".join(parts)
    for old, new in (("$LT$", "<"), ("$GT$", ">"), ("$LP$", "("), ("$RP$", ")"), ("$C$", ","), ("$u20$", " "),
                     ("$u27$", "'"), ("$u5b$", "["), ("$u5d$", "]"), ("$u7b$", "{"), ("$u7d$", "}"),
                     ("$RF$", "&"), ("$BP$", "*"), ("$u3b$", ";"), ("$u2b$", "+"), ("$u21$", "!"), ("..", "::")):
        text = text.replace(old, new)
    return text.lstrip("_") if text.startswith("_<") else text


def leading_crate(text):
    for ident in re.findall(r"[A-Za-z_][A-Za-z0-9_]*", text):
        if ident not in PRIMITIVES and not re.fullmatch(r"[A-Z][A-Z0-9]?", ident):
            return ident
    return None


def split_impl(name):
    """`<T as Trait>::rest` -> (T, Trait); `<T>::rest` -> (T, None); otherwise None."""
    if not name.startswith("<"):
        return None
    depth, split_at = 0, None
    for index, char in enumerate(name):
        if char in "<([":
            depth += 1
        elif char in ">)]" and not (char == ">" and name[index - 1] == "-"):
            depth -= 1
            if depth == 0:
                inner = name[1:index]
                if split_at is None:
                    return inner, None
                return name[1:split_at], name[split_at + 4:index]
        elif depth == 1 and split_at is None and name.startswith(" as ", index):
            split_at = index
    return None


def crate_of(name, known):
    if name is None:
        return "(unnamed)"
    name = re.sub(r"::h[0-9a-f]{16}$", "", demangle_legacy(name))
    if "::" not in name:
        return "(runtime / exports / compiler-builtins)"
    impl = split_impl(name)
    if impl:
        self_crate = leading_crate(impl[0])
        trait_crate = leading_crate(impl[1]) if impl[1] else None
        primary = self_crate if self_crate and self_crate not in STD else (trait_crate or self_crate)
    else:
        primary = leading_crate(name)
    if primary in STD:
        for ident in re.findall(r"([A-Za-z_][A-Za-z0-9_]*)::", name):
            if ident in known and ident not in STD:
                return f"std generics for {ident}"
        return "std (core/alloc/std)"
    if primary == "compiler_builtins":
        return "(runtime / exports / compiler-builtins)"
    return primary or "(unnamed)"


def parse(data):
    assert data[:4] == b"\0asm", "not a wasm module"
    pos, sections = 8, []
    while pos < len(data):
        start = pos
        ident = data[pos]
        size, payload = leb(data, pos + 1)
        name = SECTION_NAMES.get(ident, f"id{ident}")
        if ident == 0:
            length, at = leb(data, payload)
            name = "custom:" + data[at:at + length].decode("utf-8", "replace")
        sections.append({"id": ident, "name": name, "start": start, "payload": payload, "size": size})
        pos = payload + size
    assert pos == len(data), "trailing bytes"
    return sections


def function_names(data, section):
    pos, end = section["payload"], section["payload"] + section["size"]
    length, pos = leb(data, pos)
    pos += length
    names = {}
    while pos < end:
        kind = data[pos]
        size, pos = leb(data, pos + 1)
        if kind == 1:
            count, at = leb(data, pos)
            for _ in range(count):
                index, at = leb(data, at)
                length, at = leb(data, at)
                names[index] = data[at:at + length].decode("utf-8", "replace")
                at += length
        pos += size
    return names


def imported_functions(data, section):
    pos = section["payload"]
    count, pos = leb(data, pos)
    functions = 0
    for _ in range(count):
        for _ in range(2):
            length, pos = leb(data, pos)
            pos += length
        kind = data[pos]
        pos += 1
        if kind == 0:
            functions += 1
            _, pos = leb(data, pos)
        elif kind == 1:
            pos += 1
            flags, pos = leb(data, pos)
            _, pos = leb(data, pos)
            if flags & 1:
                _, pos = leb(data, pos)
        elif kind == 2:
            flags, pos = leb(data, pos)
            _, pos = leb(data, pos)
            if flags & 1:
                _, pos = leb(data, pos)
        elif kind == 3:
            pos += 2
    return functions


def code_bodies(data, section):
    pos = section["payload"]
    count, pos = leb(data, pos)
    header = pos - section["payload"]
    bodies = []
    for _ in range(count):
        start = pos
        size, pos = leb(data, pos)
        pos += size
        bodies.append(pos - start)
    return header, bodies


def data_segments(data, section):
    pos = section["payload"]
    count, pos = leb(data, pos)
    segments = []
    for _ in range(count):
        flags, pos = leb(data, pos)
        address = None
        if flags & 2:
            _, pos = leb(data, pos)
        if not flags & 1:
            assert data[pos] == 0x41, "unexpected data offset expression"
            address, pos = leb(data, pos + 1)
            assert data[pos] == 0x0B
            pos += 1
        size, pos = leb(data, pos)
        segments.append({"address": address, "offset": pos, "size": size})
        pos += size
    return segments


def object_name(text):
    """`/path/libfoo-<hash>.rlib(...):(.text.x)` -> `foo`; `<internal>:(...)` -> `<internal>`."""
    path = text.split(":(")[0]
    base = os.path.basename(path.split("(")[0])
    match = re.match(r"lib(.+?)-[0-9a-f]{8,}\.rlib$", base)
    if match:
        return match.group(1) + " (rlib object, compiled without LTO)"
    match = re.match(r"(.+?)\.\1\..*rcgu\.o$", base)
    if match:
        return match.group(1) + " (root crate codegen unit)"
    return base or text


def map_chunks(path, lo, hi, with_object=False):
    """Input chunks of the linker map lying in file range [lo, hi): (offset, size, section, symbol).

    With `with_object`, the third field is the input object's short name instead of the section."""
    chunks = []
    row = re.compile(r"^\s*([0-9a-f]+|-)\s+([0-9a-f]+)\s+([0-9a-f]+) (\s*)(\S.*)$")
    with open(path, encoding="utf-8", errors="replace") as handle:
        for line in handle:
            match = row.match(line)
            if not match:
                continue
            offset, size, indent, text = int(match.group(2), 16), int(match.group(3), 16), len(match.group(4)), match.group(5)
            if not lo <= offset < hi:
                continue
            if indent >= 16 and chunks and chunks[-1][3] is None and offset == chunks[-1][0]:
                chunks[-1] = (*chunks[-1][:3], text)
            elif 8 <= indent < 16:
                section = re.search(r":\((.*)\)\s*$", text)
                if size:
                    third = object_name(text) if with_object else (section.group(1) if section else text)
                    chunks.append((offset, size, third, None))
    return chunks


def find_assets(blob, roots):
    found = []
    skip = (".rs", ".toml", ".md", ".lock", ".orig", ".yml", ".yaml", ".json", ".sh", ".py", ".txt")
    for root in roots:
        for folder, _dirs, files in os.walk(root):
            for name in files:
                path = os.path.join(folder, name)
                if name.endswith(skip) or name.startswith(".") or os.path.islink(path):
                    continue
                size = os.path.getsize(path)
                if size < 256 or size > len(blob):
                    continue
                with open(path, "rb") as handle:
                    content = handle.read()
                at = blob.find(content)
                if at >= 0:
                    found.append((at, size, os.path.relpath(path, root)))
    return sorted(found)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("wasm")
    parser.add_argument("--map")
    parser.add_argument("--assets", action="append", default=[])
    parser.add_argument("--crates", help="Cargo.lock listing the crate names")
    parser.add_argument("--same-code-as")
    parser.add_argument("--top", type=int, default=40)
    args = parser.parse_args()
    with open(args.wasm, "rb") as handle:
        data = handle.read()
    sections = parse(data)
    known = set()
    if args.crates:
        with open(args.crates, encoding="utf-8") as handle:
            known = {name.replace("-", "_") for name in re.findall(r'^name = "([^"]+)"', handle.read(), re.M)}
    pct = lambda part, whole: f"{part * 100 / whole:.2f}%" if whole else "-"  # noqa: E731

    print(f"# {os.path.basename(args.wasm)}: {len(data)} bytes\n")
    print("## 1. Sections (closed: rows sum to the file size)\n")
    print("| part | header bytes | payload bytes | total | % of file |\n|---|---:|---:|---:|---:|")
    print(f"| file header (magic + version) | 8 | 0 | 8 | {pct(8, len(data))} |")
    total = 8
    for section in sections:
        header = section["payload"] - section["start"]
        total += header + section["size"]
        print(f"| {section['name']} | {header} | {section['size']} | {header + section['size']} | "
              f"{pct(header + section['size'], len(data))} |")
    print(f"| **sum** | | | **{total}** | {pct(total, len(data))} |")
    assert total == len(data)

    by_id = {section["name"]: section for section in sections}
    code, datasec = by_id.get("code"), by_id.get("data")
    if args.same_code_as:
        with open(args.same_code_as, "rb") as handle:
            other = handle.read()
        others = {section["name"]: section for section in parse(other)}
        print(f"\nCompared with {os.path.basename(args.same_code_as)} ({len(other)} bytes):")
        for name in ("type", "import", "function", "table", "memory", "global", "export", "elem", "code", "data"):
            if name in by_id and name in others:
                mine = data[by_id[name]["payload"]:by_id[name]["payload"] + by_id[name]["size"]]
                theirs = other[others[name]["payload"]:others[name]["payload"] + others[name]["size"]]
                print(f"- {name}: {'identical' if mine == theirs else 'DIFFERENT'} ({len(mine)} vs {len(theirs)} bytes)")
        only = sorted(set(by_id) ^ set(others))
        print(f"- sections present in only one of the two: {only or 'none'}")

    names = function_names(data, by_id["custom:name"]) if "custom:name" in by_id else {}
    imports = imported_functions(data, by_id["import"]) if "import" in by_id else 0
    header, bodies = code_bodies(data, code)
    crates, counts, functions = collections.Counter(), collections.Counter(), []
    for index, size in enumerate(bodies):
        name = names.get(imports + index)
        crate = crate_of(name, known)
        crates[crate] += size
        counts[crate] += 1
        functions.append((size, crate, demangle_legacy(name) if name else f"func[{imports + index}]"))
    print(f"\n## 2. Code section by crate ({code['size']} payload bytes, {len(bodies)} functions, "
          f"{len(names)} names in the name section)\n")
    print("| crate | functions | bytes | % of code | % of file |\n|---|---:|---:|---:|---:|")
    for crate, size in crates.most_common():
        print(f"| {crate} | {counts[crate]} | {size} | {pct(size, code['size'])} | {pct(size, len(data))} |")
    print(f"| (function count field) | | {header} | {pct(header, code['size'])} | |")
    print(f"| **sum** | {len(bodies)} | **{sum(crates.values()) + header}** | | |")
    assert sum(crates.values()) + header == code["size"]
    if args.map:
        objects = collections.Counter()
        lo_code, hi_code = code["payload"], code["payload"] + code["size"]
        for _offset, size, section, _symbol in map_chunks(args.map, lo_code, hi_code, with_object=True):
            objects[section] += size
        rest = code["size"] - sum(objects.values())
        print("\n### Code bytes by linker input object (which compilation unit emitted the machine code)\n")
        print("| input object | bytes | % of code |\n|---|---:|---:|")
        for name, size in objects.most_common():
            print(f"| {name} | {size} | {pct(size, code['size'])} |")
        print(f"| (function size fields, count field, bytes outside every chunk) | {rest} | {pct(rest, code['size'])} |")
    print(f"\n### Largest {args.top} functions\n\n| bytes | crate | function |\n|---:|---|---|")
    for size, crate, name in sorted(functions, reverse=True)[:args.top]:
        print(f"| {size} | {crate} | `{name[:160]}` |")

    segments = data_segments(data, datasec)
    lo, hi = datasec["payload"], datasec["payload"] + datasec["size"]
    payload_bytes = sum(segment["size"] for segment in segments)
    print(f"\n## 3. Data section ({datasec['size']} payload bytes, {len(segments)} segments, "
          f"{payload_bytes} bytes of segment contents)\n")
    print("| segment | memory address | file offset | bytes |\n|---:|---:|---:|---:|")
    for index, segment in enumerate(segments):
        print(f"| {index} | {segment['address']} | {segment['offset']} | {segment['size']} |")
    assets = find_assets(data[lo:hi], args.assets)
    assets = [(lo + at, size, name) for at, size, name in assets]
    origin = collections.Counter()
    covered = bytearray(hi - lo)  # 0 = unattributed, 1 = attributed

    def claim(start, size, label):
        fresh = 0
        for position in range(max(start, lo) - lo, min(start + size, hi) - lo):
            if not covered[position]:
                covered[position] = 1
                fresh += 1
        origin[label] += fresh
        return fresh

    asset_rows = []
    for at, size, name in assets:
        fresh = claim(at, size, "asset: " + name.split(os.sep)[0])
        asset_rows.append((size, fresh, name))
    anonymous = []
    if args.map:
        for offset, size, section, symbol in map_chunks(args.map, lo, hi):
            mangled = re.search(r"(_ZN[A-Za-z0-9_$.]+E)", (symbol or "") + " " + section)
            if mangled:
                label = "static: " + crate_of(mangled.group(1), known)
            elif section == ".rodata" or section.startswith(".rodata.str") or section.startswith(".rodata.cst"):
                label = "merged string and constant pool (linker)"
            else:
                label = "anonymous constants (no symbol)"
            fresh = claim(offset, size, label)
            if not mangled and fresh:
                anonymous.append((fresh, offset, section))
    rest = covered.count(0)
    origin["segment headers, padding and bytes outside every map chunk"] = rest
    print("\n### Data bytes by origin (closed: rows sum to the data payload)\n")
    print("| origin | bytes | % of data | % of file |\n|---|---:|---:|---:|")
    for label, size in origin.most_common():
        print(f"| {label} | {size} | {pct(size, datasec['size'])} | {pct(size, len(data))} |")
    print(f"| **sum** | **{sum(origin.values())}** | | |")
    assert sum(origin.values()) == datasec["size"]
    if asset_rows:
        print("\n### Asset files found verbatim in the data section\n\n| file bytes | newly attributed | file |\n|---:|---:|---|")
        for size, fresh, name in sorted(asset_rows, reverse=True):
            print(f"| {size} | {fresh} | {name} |")
    if anonymous:
        print(f"\n### Largest {args.top} unidentified constants\n\n| bytes | file offset | section | first bytes |\n|---:|---:|---|---|")
        for size, offset, section in sorted(anonymous, reverse=True)[:args.top]:
            print(f"| {size} | {offset} | {section[:60]} | {data[offset:offset + 12].hex()} |")
    return 0


if __name__ == "__main__":
    sys.exit(main())
