#!/usr/bin/env python3
"""Turns TrueType fonts into fonts that need their instructions (zero dependencies).

    make_reliant.py <out-dir> [--mutants N] [--generated N] [--seed S] [--max-size BYTES] [--plain DIR] <list>

`<list>` is a file with one font path per line. Real fonts of that kind are old and rare, but skrifa recognizes them
by name. For every input with a `glyf` table and some instructions this writes copies whose `name` table states the
family MingLiU, so that both sides of run_hint_parity.sh run the instructions for the unhinted outline (the last
column of the dumps):

  <name>.keep.ttf        the font as it is
  <name>.upem-<n>.ttf    with another unitsPerEm, and so another scale
  <name>.mut-<i>.ttf     N mutants: changed, inserted or swapped bytes in `fpgm`, `prep`, `cvt ` and the glyph programs,
                         changed `maxp` limits, `gasp` or metrics, sometimes with another unitsPerEm. The same seed
                         gives the same files.
  <name>.gen-<i>.ttf     N fonts with new programs for every glyph and setup: random instructions with operands that
                         suit them, so that most of them run

Many fonts turn their instructions off at large sizes (ttfautohint does above 200 ppem, and outlines are hinted at 1000),
so half of the mutants cannot, and set the delta base near 1000 so that `DELTAP` and `DELTAC` apply.

Fonts with the same glyphs and programs are taken once. Mutants of a font with many glyphs change many glyph
programs at once. `--max-size` leaves larger fonts without mutants. `--plain` writes the same fonts with an ordinary
family name to another directory: their outlines are those without instructions.
"""
import argparse
import hashlib
import os
import random
import struct
import sys

UPEMS = [1000, 1024, 2048, 3001, 200, 16, 16384]

# Opcodes that do something to points or state, which a random byte seldom is in a way that survives.
OPCODES = (list(range(0x00, 0x28)) + list(range(0x2E, 0x40)) + list(range(0x42, 0x58)) + list(range(0x5A, 0x78)) +
           [0x78, 0x79, 0x7A, 0x7C, 0x7D, 0x80, 0x81, 0x82, 0x85, 0x86, 0x87, 0x88, 0x8A, 0x8B, 0x8C, 0x8E, 0x91, 0x92, 0x93] +
           list(range(0xC0, 0x100)))
VALUES = [0, 1, 2, 3, 4, 5, 7, 8, 15, 16, 31, 32, 63, 64, 100, 127, 128, 200, 254, 255]


def read_tables(data):
    """The tables by tag in file order, or None."""
    if data[:4] == b"ttcf" and len(data) >= 16:
        start = struct.unpack_from(">I", data, 12)[0]
    else:
        start = 0
    if data[start:start + 4] not in (b"\0\1\0\0", b"true"):
        return None
    count = struct.unpack_from(">H", data, start + 4)[0]
    tables = {}
    for i in range(count):
        record = data[start + 12 + i * 16:start + 28 + i * 16]
        if len(record) < 16:
            return None
        tag, _, offset, length = struct.unpack(">4sIII", record)
        if offset + length <= len(data) and tag not in tables:
            tables[tag] = data[offset:offset + length]
    return tables


def write_font(tables):
    tags = sorted(tables)
    out = bytearray(struct.pack(">IHHHH", 0x10000, len(tags), 0, 0, 0))
    offset = 12 + 16 * len(tags)
    for tag in tags:
        out += struct.pack(">4sIII", tag, 0, offset, len(tables[tag]))
        offset += (len(tables[tag]) + 3) & ~3
    for tag in tags:
        out += tables[tag] + b"\0" * (-len(tables[tag]) & 3)
    return bytes(out)


def name_table(family):
    family = family.encode("utf-16-be")
    return struct.pack(">HHH", 0, 1, 18) + struct.pack(">HHHHHH", 3, 1, 0x409, 1, len(family), 0) + family


def glyph_ranges(tables):
    loca = tables[b"loca"]
    long = struct.unpack_from(">h", tables[b"head"], 50)[0] == 1
    size = 4 if long else 2
    offsets = [int.from_bytes(loca[i:i + size], "big") * (1 if long else 2) for i in range(0, len(loca) - size + 1, size)]
    return list(zip(offsets, offsets[1:]))


def glyph_programs(tables):
    """`(start, length)` of every glyph program in `glyf`."""
    glyf = tables[b"glyf"]
    programs = []
    for start, end in glyph_ranges(tables):
        if end > len(glyf) or end - start < 12:
            continue
        contours = struct.unpack_from(">h", glyf, start)[0]
        pos = start + 10
        if contours >= 0:
            pos += contours * 2
        else:
            announced, flags = False, 0x20
            while flags & 0x20 and pos + 4 <= end:
                flags = struct.unpack_from(">H", glyf, pos)[0]
                announced |= bool(flags & 0x100)
                pos += 5 if flags & 0x2000 else 4
                pos += 4 if flags & 1 else 2
                pos += 2 if flags & 8 else 4 if flags & 0x40 else 8 if flags & 0x80 else 0
            if not announced:
                continue
        if pos + 2 > end:
            continue
        length = struct.unpack_from(">H", glyf, pos)[0]
        if length and pos + 2 + length <= end:
            programs.append((pos + 2, length))
    return programs


def mutate_code(rng, code, start, length):
    """Changes the program `code[start:start + length]` in place, keeping its length."""
    kind = rng.random()
    at = start + rng.randrange(length)
    if kind < 0.35:
        code[at] = rng.choice(OPCODES)
    elif kind < 0.55:
        code[at] = rng.choice(VALUES)
    elif kind < 0.65:
        code[at] = rng.randrange(256)
    elif kind < 0.75:
        other = start + rng.randrange(length)
        code[at], code[other] = code[other], code[at]
    elif kind < 0.9:
        # Insert an instruction: the rest moves up and the last byte falls off.
        code[at + 1:start + length] = code[at:start + length - 1]
        code[at] = rng.choice(OPCODES)
    else:
        # Remove a byte, so that operands and opcodes change places.
        code[at:start + length] = code[at + 1:start + length] + bytes([rng.choice(OPCODES)])


def allow_instructions(rng, tables):
    """Replaces `INSTCTRL` in the setup programs by `LT`, which takes its operands too, and sets the delta base."""
    for tag in (b"fpgm", b"prep"):
        code = bytearray(tables.get(tag, b""))
        pos = 0
        while pos < len(code):
            op = code[pos]
            if op == 0x8E:
                code[pos] = 0x50
            if op in (0x40, 0x41):
                pos += 1 + (code[pos + 1] if pos + 1 < len(code) else 0) * (op - 0x3F)
            elif 0xB0 <= op <= 0xB7:
                pos += op - 0xAF
            elif 0xB8 <= op <= 0xBF:
                pos += (op - 0xB7) * 2
            pos += 1
        if tag == b"prep":
            code += push(rng.randrange(950, 1001)) + b"\x5E"
        tables[tag] = bytes(code)


def push(*values):
    """Instructions that push `values`, as far as 16 bits hold them."""
    values = [(v + 0x8000) % 0x10000 - 0x8000 for v in values]
    if all(0 <= v < 256 for v in values):
        return (bytes([0xAF + len(values)]) if 0 < len(values) <= 8 else bytes([0x40, len(values)])) + bytes(values)
    return (bytes([0xB7 + len(values)]) if len(values) <= 8 else bytes([0x41, len(values)])) + struct.pack(
        ">%dh" % len(values), *values)


# Operands by instruction, in the order they are pushed: p point, z zone, c control value, s storage, d distance,
# b small number, v vector component, a any number, k contour, e delta base.
OPERANDS = {
    0x06: "pp", 0x07: "pp", 0x08: "pp", 0x09: "pp", 0x86: "pp", 0x87: "pp", 0x0A: "vv", 0x0B: "vv", 0x0F: "ppppp",
    0x10: "p", 0x11: "p", 0x12: "p", 0x1A: "d", 0x1D: "d", 0x1E: "d", 0x1F: "a",
    0x27: "pp", 0x29: "p", 0x2E: "p", 0x2F: "p", 0x34: "k", 0x35: "k", 0x36: "z", 0x37: "z",
    0x3A: "pd", 0x3B: "pd", 0x3E: "pc", 0x3F: "pc", 0x42: "sd", 0x44: "cd", 0x70: "ca", 0x48: "pd", 0x5F: "b",
    0x76: "a", 0x77: "a", 0x81: "pp", 0x82: "pp", 0x5E: "e", 0x4F: "a", 0x7E: "a", 0x85: "a", 0x8D: "a",
}
# Instructions that leave a value, which is then used as a distance, a point or a control value.
VALUE_OPERANDS = {
    0x43: "s", 0x45: "c", 0x46: "p", 0x47: "p", 0x49: "pp", 0x4A: "pp", 0x4B: "", 0x4C: "", 0x24: "", 0x88: "a",
    0x50: "dd", 0x51: "dd", 0x52: "dd", 0x53: "dd", 0x54: "dd", 0x55: "dd", 0x56: "d", 0x57: "d", 0x5A: "bb", 0x5B: "bb",
    0x5C: "b", 0x60: "dd", 0x61: "dd", 0x62: "dd", 0x63: "dd", 0x64: "d", 0x65: "d", 0x66: "d", 0x67: "d", 0x68: "d",
    0x69: "d", 0x6A: "d", 0x6B: "d", 0x6C: "d", 0x6D: "d", 0x6E: "d", 0x6F: "d", 0x8B: "dd", 0x8C: "dd", 0x20: "d",
}


# Programs that fail or run into a limit, sooner or later.
FAILURES = [
    bytes([0x2D]),  # ENDF outside of a function
    push(1) + bytes([0x2C, 0x2D]),  # FDEF in a glyph program
    push(0x94) + bytes([0x89, 0x2D]),  # IDEF
    push(99, 0x2B),  # an operand that is an opcode
    push(99) + bytes([0x2B]),  # CALL of nothing
    push(30000, 1) + bytes([0x2A]),  # LOOPCALL over the limit
    push(0) + bytes([0x1C]),  # a jump to itself
    push(-1) + bytes([0x17]),  # a negative loop counter
    push(0) + bytes([0x58, 0x60]),  # IF without EIF
    push(9) + bytes([0x5F]),  # a delta shift over 6
    push(5, 0) + bytes([0x62]),  # a division by 0
    bytes([0x28]),  # an undefined instruction
    push(1, 1, 64) + bytes([0x38]) + push(-9) + bytes([0x1C]),  # SHPIX and back, until the budget ends
    push(8, 8, 64) + bytes([0x38]) + push(-9, 1) + bytes([0x78]),  # the same with JROT, into the operands
    push(*range(1, 255)) + push(*range(1, 255)),  # more than most stacks hold
]


class Generator:
    """Programs for `points` points; with `setup` for the twilight zone, and without what could fail there."""

    def __init__(self, rng, points, contours, functions, setup=False):
        self.rng, self.points, self.contours, self.functions, self.setup = rng, points, contours, functions, setup

    def operand(self, kind):
        rng = self.rng
        wrong = not self.setup and rng.random() < 0.005
        if kind == "p":
            return rng.choice([-1, self.points, 300, 20000]) if wrong else rng.randrange(self.points)
        if kind == "z":
            return 2 if wrong else rng.randrange(2)
        if kind in "cs":
            return rng.choice([-1, 64, 5000]) if wrong else rng.randrange(24)
        if kind == "k":
            return rng.randrange(-1, self.contours + 2)
        if kind == "e":
            return rng.randrange(930, 1001)
        if kind == "b":
            return rng.randrange(7)
        if kind == "v":
            return rng.choice([0, 0x4000, -0x4000, rng.randrange(-32768, 32768), rng.randrange(-200, 200)])
        if kind == "d":
            return rng.choice([0, 64, -64, 32, rng.randrange(-300, 300), rng.randrange(-300, 300), rng.randrange(-8000, 8000)])
        return rng.randrange(-32768, 32768)

    def operands(self, kinds):
        return push(*[self.operand(kind) for kind in kinds]) if kinds else b""

    def value(self):
        op = self.rng.choice(list(VALUE_OPERANDS))
        if op == 0x62:
            return push(self.operand("d"), self.rng.choice([64, -32, 7, 300]) if self.setup or self.rng.random() < 0.98 else 0) + bytes([op])
        return self.operands(VALUE_OPERANDS[op]) + bytes([op])

    def looped(self, op, extra=b""):
        """An instruction that the loop counter repeats."""
        count = self.rng.choice([1, 1, 2, 3, 5])
        code = push(*[self.operand("p") for _ in range(count)]) + extra
        return (push(count) + b"\x17" if count > 1 else b"") + code + bytes([op])

    def instruction(self, depth):
        rng = self.rng
        kind = rng.random()
        while self.setup and (kind >= 0.83 and not 0.87 <= kind < 0.94):
            # Zones stay, and calls, stack instructions and jumps have been tested elsewhere.
            kind = rng.random()
        if kind < 0.2:
            return self.operands("p") + bytes([rng.randrange(0xC0, 0xE0)])
        if kind < 0.35:
            return self.operands("pc") + bytes([rng.randrange(0xE0, 0x100)])
        if kind < 0.6:
            op = rng.choice(list(OPERANDS))
            while self.setup and op in (0x81, 0x82):
                op = rng.choice(list(OPERANDS))
            kinds = OPERANDS[op]
            if kinds[-1] == "d" and rng.random() < 0.4:
                return self.operands(kinds[:-1]) + self.value() + bytes([op])
            return self.operands(kinds) + bytes([op])
        if kind < 0.7:
            op = rng.choice([0x32, 0x33, 0x38, 0x39, 0x39, 0x3C, 0x39 if self.setup else 0x80])
            return self.looped(op, self.operands("d") if op == 0x38 else b"")
        if kind < 0.8:
            return bytes([rng.choice([0, 1, 0, 1, 2, 3, 4, 5, 0x0E, 0x18, 0x19, 0x3D, 0x7A, 0x7C, 0x7D, 0x4D, 0x4E])])
        if kind < 0.83:
            return bytes([rng.choice([0x30, 0x31])])
        if kind < 0.87:
            # Zones, most often back to the glyph.
            return push(rng.choice([0, 1, 1, 1])) + bytes([rng.choice([0x13, 0x14, 0x15, 0x16])])
        if kind < 0.91:
            count = rng.randrange(1, 5)
            op = rng.choice([0x5D, 0x71, 0x72, 0x73, 0x74, 0x75])
            values = []
            for _ in range(count):
                values += [rng.randrange(256), self.operand("c" if 0x73 <= op <= 0x75 else "p")]
            return push(*(values + [count])) + bytes([op])
        if kind < 0.94 and depth < 2:
            other = b"\x1B" + self.program(rng.randrange(4), depth + 1) if rng.random() < 0.5 else b""
            return self.value() + b"\x58" + self.program(rng.randrange(1, 4), depth + 1) + other + b"\x59"
        if kind < 0.96 and self.functions:
            function = rng.randrange(self.functions)
            if rng.random() < 0.4:
                return push(rng.randrange(6), function) + b"\x2A"
            return push(function) + b"\x2B"
        if kind < 0.97:
            skipped = self.program(1, 2)
            op = rng.choice([0x1C, 0x78, 0x79])
            return push(len(skipped) + 1) + (b"" if op == 0x1C else push(rng.randrange(2))) + bytes([op]) + skipped
        if kind < 0.971:
            return rng.choice(FAILURES)
        if kind < 0.975:
            return push(rng.choice([0, 4]), 3) + b"\x8E"
        if kind < 0.98:
            return bytes([rng.choice([0x93, 0x93, 0x20, 0x23, 0x8A, 0x22, 0x0C, 0x0D, 0x91, 0x92, 0x7F])])
        if kind < 0.985:
            return push(1, 2, 3) + self.value() + push(rng.randrange(1, 4) if rng.random() < 0.95 else 300) + bytes([rng.choice([0x25, 0x26])])
        return push(self.operand("d")) + self.value() + bytes([0x21])

    def program(self, count, depth=0):
        return b"".join(self.instruction(depth) for _ in range(count))


def generate(rng, tables):
    """The font with new programs for its setup and for every glyph that reads."""
    tables = dict(tables)
    functions = 6
    # Functions call the ones before them, so that calls end.
    fpgm = b""
    for i in range(functions):
        body = Generator(rng, 12, 1, i).program(rng.randrange(1, 4), 1)
        fpgm += push(i) + b"\x2C" + body + b"\x2D"
    fpgm += push(0x93) + b"\x89" + Generator(rng, 12, 1, functions).program(1, 1) + b"\x2D"
    # The font program runs in backward compatibility mode, the control value program does not.
    if rng.random() < 0.5:
        fpgm += push(0) + b"\x16" + Generator(rng, 12, 1, 0, True).program(rng.randrange(1, 12))
    tables[b"fpgm"] = fpgm
    # Twilight points from control values, then state that carries no risk of an error.
    prep = push(0) + b"\x16"
    for p in range(12):
        prep += bytes([rng.randrange(2)]) + push(p, rng.randrange(24)) + bytes([rng.choice([0x3E, 0x3F])])
    if rng.random() < 0.5:
        prep += Generator(rng, 12, 1, 0, True).program(rng.randrange(1, 12))
    for i in range(24):
        prep += push(i, rng.randrange(-300, 300)) + b"\x42"
    for op, low, high in ((0x1A, 0, 100), (0x1D, 0, 400), (0x1E, 0, 60), (0x1F, -200, 200), (0x5E, 950, 1001), (0x5F, 0, 7)):
        if rng.random() < 0.7:
            prep += push(rng.randrange(low, high)) + bytes([op])
    if rng.random() < 0.1:
        prep += push(2, 2) + b"\x8E"
    tables[b"prep"] = prep
    tables[b"cvt "] = b"".join(struct.pack(">h", rng.choice([0, rng.randrange(-100, 100), rng.randrange(-1500, 1500)])) for _ in range(24))
    maxp = bytearray(tables[b"maxp"][:32].ljust(32, b"\0"))
    struct.pack_into(">I", maxp, 0, 0x10000)
    struct.pack_into(">6H", maxp, 14, 2, 12, 24, functions, 1, rng.choice([200, 200, 10]))
    tables[b"maxp"] = bytes(maxp)

    glyf, out, offsets = tables[b"glyf"], bytearray(), [0]
    counts = {}

    def extent(index, depth=0):
        """The points and contours of a glyph."""
        if index in counts or depth > 8 or index >= len(ranges):
            return counts.get(index, (0, 0))
        start, end = ranges[index]
        result = (0, 0)
        if start + 12 <= end <= len(glyf):
            contours = struct.unpack_from(">h", glyf, start)[0]
            if contours > 0 and start + 12 + contours * 2 <= end:
                result = (struct.unpack_from(">H", glyf, start + 8 + contours * 2)[0] + 1, contours)
            elif contours < 0:
                parts = [extent(child, depth + 1) for child in components(start, end)[0]]
                result = (sum(p for p, _ in parts), sum(c for _, c in parts))
        counts[index] = result
        return result

    def components(start, end):
        pos, flags, children, last = start + 10, 0x20, [], 0
        while flags & 0x20 and pos + 6 <= end:
            last = pos
            flags = struct.unpack_from(">H", glyf, pos)[0]
            wide = flags & 0x2000
            children.append(int.from_bytes(glyf[pos + 2:pos + (5 if wide else 4)], "big"))
            pos += (5 if wide else 4) + (4 if flags & 1 else 2)
            pos += 2 if flags & 8 else 4 if flags & 0x40 else 8 if flags & 0x80 else 0
        return children, last, pos

    ranges = glyph_ranges(tables)
    for index, (start, end) in enumerate(ranges):
        data = glyf[start:end] if start < end <= len(glyf) else b""
        points, contours = extent(index)
        if len(data) >= 12 and points:
            code = Generator(rng, points + 4, contours, functions).program(rng.choice([3, 8, 20, 40])) if rng.random() < 0.9 else b""
            simple = struct.unpack_from(">h", data)[0]
            if simple >= 0:
                pos = 10 + simple * 2
                old = struct.unpack_from(">H", data, pos)[0]
                data = data[:pos] + struct.pack(">H", len(code)) + code + data[pos + 2 + old:]
            else:
                _, last, pos = components(start, end)
                data = bytearray(data[:pos - start])
                struct.pack_into(">H", data, last - start, struct.unpack_from(">H", data, last - start)[0] | 0x100)
                if rng.random() < 0.5:
                    data[last - start + 1] ^= 4
                data += struct.pack(">H", len(code)) + code
        out += data + b"\0" * (-len(data) & 3)
        offsets.append(len(out))
    tables[b"glyf"] = bytes(out)
    tables[b"loca"] = b"".join(struct.pack(">I", offset) for offset in offsets)
    head = bytearray(tables[b"head"])
    struct.pack_into(">h", head, 50, 1)
    tables[b"head"] = bytes(head)
    return with_metrics(rng, tables)


def mutate(rng, tables, programs):
    tables = dict(tables)
    if rng.random() < 0.5:
        allow_instructions(rng, tables)
    glyf = bytearray(tables[b"glyf"])
    changed = False
    while not changed:
        if programs and rng.random() < 0.8:
            # Every glyph shows its own difference, so most of them may change.
            share = rng.choice([0.1, 0.5, 1.0])
            for start, length in programs:
                if rng.random() < share:
                    for _ in range(rng.choice([1, 1, 2, 4])):
                        mutate_code(rng, glyf, start, length)
                    changed = True
        for tag, chance in ((b"prep", 0.2), (b"fpgm", 0.2)):
            if tables.get(tag) and rng.random() < chance:
                code = bytearray(tables[tag])
                for _ in range(rng.choice([1, 1, 2])):
                    mutate_code(rng, code, 0, len(code))
                tables[tag] = bytes(code)
                changed = True
        if tables.get(b"cvt ") and rng.random() < 0.2:
            cvt = bytearray(tables[b"cvt "])
            for _ in range(rng.choice([1, 4, 16])):
                cvt[rng.randrange(len(cvt))] = rng.randrange(256)
            tables[b"cvt "] = bytes(cvt[:-1]) if rng.random() < 0.05 else bytes(cvt)
            changed = True
        if len(tables.get(b"maxp", b"")) >= 32 and rng.random() < 0.1:
            # Twilight points, storage, function and instruction definitions, stack.
            maxp = bytearray(tables[b"maxp"])
            field = rng.choice([16, 18, 20, 22, 24])
            struct.pack_into(">H", maxp, field, rng.choice([0, 1, 2, 8, 64, 300, 65535]))
            tables[b"maxp"] = bytes(maxp)
            changed = True
        if rng.random() < 0.05:
            tables[b"gasp"] = struct.pack(">HHHH", rng.choice([0, 1]), 1, 0xFFFF, rng.randrange(16))
            changed = True
    tables[b"glyf"] = bytes(glyf)
    return with_metrics(rng, tables)


def with_metrics(rng, tables):
    """Sometimes other metrics for the phantom points, and another scale."""
    if rng.random() < 0.1 and len(tables.get(b"OS/2", b"")) >= 78:
        os2 = bytearray(tables[b"OS/2"])
        os2[63] ^= 0x80
        tables[b"OS/2"] = bytes(os2)
    if rng.random() < 0.1:
        # Vertical phantom points from metrics of their own.
        count = len(tables[b"loca"]) // 4
        tables[b"vhea"] = struct.pack(">I", 0x10000) + b"\0" * 30 + struct.pack(">H", 1)
        tables[b"vmtx"] = struct.pack(">Hh", 1000, 80) + b"".join(
            struct.pack(">h", rng.randrange(-200, 200)) for _ in range(rng.randrange(count + 1)))
    if rng.random() < 0.3:
        tables = with_upem(tables, rng.choice(UPEMS))
    return tables


def with_upem(tables, upem):
    head = bytearray(tables[b"head"])
    struct.pack_into(">H", head, 18, upem)
    return {**tables, b"head": bytes(head)}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("out")
    parser.add_argument("list", help="a file with one font path per line")
    parser.add_argument("--mutants", type=int, default=0)
    parser.add_argument("--generated", type=int, default=0)
    parser.add_argument("--plain")
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--max-size", type=int, default=1 << 20)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    if args.plain:
        os.makedirs(args.plain, exist_ok=True)
    seen = set()
    written = {"keep": 0, "upem": 0, "mut": 0, "gen": 0}

    def write(name, kind, tables):
        for directory, family in ((args.out, "MingLiU"), (args.plain, "Plain")):
            if directory:
                with open(os.path.join(directory, "%s.%s.ttf" % (name, kind)), "xb") as handle:
                    handle.write(write_font({**tables, b"name": name_table(family)}))
        written[kind.split("-")[0]] += 1

    with open(args.list, encoding="utf-8") as handle:
        fonts = handle.read().splitlines()
    for path in fonts:
        with open(path, "rb") as handle:
            tables = read_tables(handle.read())
        if not tables or not all(tables.get(tag) for tag in (b"glyf", b"loca", b"maxp")) or len(tables.get(b"head", b"")) < 54:
            continue
        programs = glyph_programs(tables)
        if not programs and not tables.get(b"fpgm") and not tables.get(b"prep"):
            continue
        key = hashlib.sha256(b"".join(tables.get(tag, b"") + tag for tag in (b"glyf", b"fpgm", b"prep", b"cvt "))).digest()
        if key in seen:
            continue
        seen.add(key)
        name = os.path.basename(path)
        write(name, "keep", tables)
        for upem in UPEMS:
            write(name, "upem-%d" % upem, with_upem(tables, upem))
        if sum(map(len, tables.values())) > args.max_size:
            continue
        for i in range(args.mutants):
            rng = random.Random("%d %s %d" % (args.seed, name, i))
            write(name, "mut-%d" % i, mutate(rng, tables, programs))
        for i in range(args.generated):
            write(name, "gen-%d" % i, generate(random.Random("%d %s gen %d" % (args.seed, name, i)), tables))
    print("%d instructed fonts: %s" % (len(seen), " ".join("%s=%d" % item for item in written.items())))
    return 0 if seen else 1


sys.exit(main())
