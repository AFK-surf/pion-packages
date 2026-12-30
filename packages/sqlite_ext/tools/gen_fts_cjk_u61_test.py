#!/usr/bin/env python3
"""Turn the C oracle's TSV into Pion assertions. Pipe output through pionc fmt."""

import sys


def pion_string(hex_bytes):
    raw = bytes.fromhex(hex_bytes)
    # Escape invalid UTF-8 bytes individually and keep valid CJK readable.
    text = raw.decode("utf-8", errors="surrogateescape")
    out = ['"']
    for c in text:
        cp = ord(c)
        if 0xDC80 <= cp <= 0xDCFF:
            out.append(f"\\x{cp - 0xDC00:02x}")
        elif cp < 32 or cp == 127:
            out.append(f"\\x{cp:02x}")
        elif c in '"\\':
            out.append("\\" + c)
        else:
            out.append(c)
    return "".join(out) + '"'


def emit(label, mode, raw, tokens):
    if label == "long":
        # Verify the same compact expectation used by the hand-written long-stream
        # test against every C token. Avoid checking an 8191-row literal into source.
        assert raw == ("甲乙" * 2048).encode().hex()
        expected = []
        for i in range(4096):
            first, second = ("甲", "乙") if i % 2 == 0 else ("乙", "甲")
            expected.append((("01" + first.encode().hex()), i, i * 3, i * 3 + 3))
            if i < 4095:
                expected.append((("02" + (first + second).encode().hex()), i, i * 3, i * 3 + 6))
        assert tokens == expected
        return

    print(f'test "cjk_u61 C oracle {label} mode {mode}" {{')
    if not tokens:
        print(f'  assert_cjk_oracle("{label}", {mode}, {pion_string(raw)}, [])')
    else:
        print(f'  assert_cjk_oracle("{label}", {mode}, {pion_string(raw)}, [')
        for key, pos, start, end in tokens:
            print(f"    ({pion_string(key)}, {pos}, {start}, {end}),")
        print("  ])")
    print("}\n")


def main():
    print("///| Generated from fts_cjk_u61_reference.c by gen_fts_cjk_u61_test.py.\n")
    label = None
    for row in sys.stdin:
        fields = row.rstrip("\n").split("\t")
        if fields[0] == "case":
            if label is not None:
                emit(label, mode, raw, tokens)
            _, label, mode, raw = fields
            tokens = []
        else:
            key, pos, start, end = fields
            tokens.append((key, int(pos), int(start), int(end)))
    assert label == "long", "incomplete C oracle output"
    emit(label, mode, raw, tokens)


if __name__ == "__main__":
    main()
