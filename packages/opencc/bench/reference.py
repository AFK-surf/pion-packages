#!/usr/bin/env python3
"""Run the reading-steiner Python reference matcher on the same trusted pack."""

from pathlib import Path
import runpy
import struct
import sys


def load_stages(data):
    stage_count, = struct.unpack_from("<I", data, 8)
    pos = 12
    stages = []
    for _ in range(stage_count):
        _, entry_count = struct.unpack_from("<II", data, pos)
        pos += 8
        stage = {}
        for _ in range(entry_count):
            key_len, value_len = struct.unpack_from("<HH", data, pos)
            key = pos + 4
            value = key + key_len
            pos = value + value_len
            stage[data[key:value].decode("utf-8")] = data[value:pos].decode("utf-8")
        stages.append(stage)
    return stages


if __name__ == "__main__":
    packer = Path(__file__).resolve().parents[1] / "scripts" / "pack_opencc.py"
    convert = runpy.run_path(str(packer))["convert_with_stages"]
    stages = load_stages(Path(sys.argv[1]).read_bytes())
    text = Path(sys.argv[2]).read_bytes().decode("utf-8")
    sys.stdout.buffer.write(convert(stages, text).encode("utf-8"))
