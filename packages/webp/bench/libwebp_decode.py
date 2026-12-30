#!/usr/bin/env python3
"""Decode a benchmark fixture in-process with libwebp and emit raw RGBA once."""

import ctypes
from ctypes.util import find_library
from pathlib import Path
import sys


def decode(path, iterations):
    library = find_library("webp")
    if library is None:
        raise SystemExit("libwebp is required for VP8 decode comparisons")
    webp = ctypes.CDLL(library)
    webp.WebPDecodeRGBA.argtypes = [
        ctypes.c_void_p,
        ctypes.c_size_t,
        ctypes.POINTER(ctypes.c_int),
        ctypes.POINTER(ctypes.c_int),
    ]
    webp.WebPDecodeRGBA.restype = ctypes.c_void_p
    webp.WebPFree.argtypes = [ctypes.c_void_p]
    encoded = Path(path).read_bytes()
    width, height = ctypes.c_int(), ctypes.c_int()
    for iteration in range(iterations):
        rgba = webp.WebPDecodeRGBA(
            encoded, len(encoded), ctypes.byref(width), ctypes.byref(height)
        )
        if not rgba:
            raise SystemExit(f"libwebp could not decode {path}")
        try:
            if iteration == iterations - 1:
                sys.stdout.buffer.write(ctypes.string_at(rgba, width.value * height.value * 4))
        finally:
            webp.WebPFree(rgba)


if __name__ == "__main__":
    if len(sys.argv) != 3 or int(sys.argv[2]) < 1:
        raise SystemExit(f"usage: {sys.argv[0]} <webp_file> <positive_iterations>")
    decode(sys.argv[1], int(sys.argv[2]))
