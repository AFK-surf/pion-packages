#!/usr/bin/env python3
"""Writes a deterministic GLB for the head-to-head benchmark: an N x N grid mesh
with interleaved POSITION + NORMAL (24-byte stride), a separate TEXCOORD_0 view,
UNSIGNED_INT indices, and a second primitive with UNSIGNED_SHORT indices."""
import json
import math
import struct
import sys

out, n = sys.argv[1], int(sys.argv[2])
verts, bin_ = n * n, bytearray()
for y in range(n):
    for x in range(n):
        u, v = x / (n - 1), y / (n - 1)
        h = 0.25 * math.sin(6.0 * u) * math.cos(4.0 * v)
        bin_ += struct.pack("<6f", u * 2 - 1, h, v * 2 - 1, -0.3 * h, 1.0, 0.2 * h)
uv_off = len(bin_)
for y in range(n):
    for x in range(n):
        bin_ += struct.pack("<2f", x / (n - 1), 1 - y / (n - 1))
idx_off = len(bin_)
quads = 0
for y in range(n - 1):
    for x in range(n - 1):
        a = y * n + x
        bin_ += struct.pack("<6I", a, a + 1, a + n, a + 1, a + n + 1, a + n)
        quads += 1
small_off = len(bin_)
small = min(n, 200)
for i in range(small * 3):
    bin_ += struct.pack("<H", (i * 7) % verts if verts < 65536 else (i * 7) % 65536)
while len(bin_) % 4:
    bin_ += b"\0"
doc = {
    "asset": {"version": "2.0", "generator": "pion-packages gltf bench"},
    "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0}],
    "meshes": [{"primitives": [
        {"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "indices": 3},
        {"attributes": {"POSITION": 0}, "indices": 4, "mode": 0}]}],
    "accessors": [
        {"bufferView": 0, "componentType": 5126, "count": verts, "type": "VEC3", "min": [-1, -1, -1], "max": [1, 1, 1]},
        {"bufferView": 0, "byteOffset": 12, "componentType": 5126, "count": verts, "type": "VEC3"},
        {"bufferView": 1, "componentType": 5126, "count": verts, "type": "VEC2"},
        {"bufferView": 2, "componentType": 5125, "count": quads * 6, "type": "SCALAR"},
        {"bufferView": 3, "componentType": 5123, "count": small * 3, "type": "SCALAR"}],
    "bufferViews": [
        {"buffer": 0, "byteOffset": 0, "byteLength": uv_off, "byteStride": 24, "target": 34962},
        {"buffer": 0, "byteOffset": uv_off, "byteLength": idx_off - uv_off, "target": 34962},
        {"buffer": 0, "byteOffset": idx_off, "byteLength": small_off - idx_off, "target": 34963},
        {"buffer": 0, "byteOffset": small_off, "byteLength": small * 6, "target": 34963}],
    "buffers": [{"byteLength": len(bin_)}],
}
js = json.dumps(doc, separators=(",", ":")).encode()
js += b" " * (-len(js) % 4)
total = 12 + 8 + len(js) + 8 + len(bin_)
with open(out, "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, total))
    f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
    f.write(struct.pack("<II", len(bin_), 0x004E4942) + bytes(bin_))
