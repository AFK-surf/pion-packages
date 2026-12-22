#!/usr/bin/env python3
"""Corpus of really encoded images: `gen_real_corpus.py <dir>`. Prints the byte count.

The HEIC and the AVIF are libheif's example photos at a pinned commit, downloaded and
checked against their SHA-256 (or copied from $IMAGE_PROBE_LIBHEIF_DIR, a directory with
example.heic and example.avif). ffmpeg decodes the AVIF photo and encodes it in the other
formats. Every file's SHA-256 goes to stderr; a different ffmpeg may encode other bytes,
which is reported there and is not an error. Nothing is written outside <dir>.
"""
import hashlib
import os
import pathlib
import subprocess
import sys
import urllib.request

COMMIT = "12a259a5882dd99d45ec5fc77e296a3b620d1e2e"
URL = "https://api.github.com/repos/strukturag/libheif/contents/examples/{}?ref=" + COMMIT
SOURCES = {"g.heic": "example.heic", "h.avif": "example.avif"}
ENCODED = {
    "a.png": ["-pix_fmt", "rgb24", "-c:v", "png"],
    "b.gif": ["-c:v", "gif"],
    # An alpha plane makes libwebp write the extended layout (VP8X, ALPH, VP8).
    "c_vp8x.webp": ["-vf", "format=rgba,geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*X/W',format=yuva420p", "-c:v", "libwebp", "-quality", "80"],
    "d_vp8l.webp": ["-pix_fmt", "bgra", "-c:v", "libwebp", "-lossless", "1"],
    "e_vp8.webp": ["-pix_fmt", "yuv420p", "-c:v", "libwebp", "-quality", "80"],
    "f.jpg": ["-pix_fmt", "yuvj420p", "-c:v", "mjpeg", "-q:v", "3"],
}
# Encoded with ffmpeg 7.1.6-0+deb13u1 (Debian 13, x86_64).
SHA256 = {
    "a.png": "4272336394facb0dc7f1405eaafe82f47ccefa6241a7841840b474f86d6a8e41",
    "b.gif": "74e7834e6cb70bee1e1d9e11112b3ec142f7e64538ebc8366c49ec80f32209fe",
    "c_vp8x.webp": "1af37f7b5a38139d26dbd1281881988b1ee6f7d65d62d033c8ecec067f390fd0",
    "d_vp8l.webp": "3cc29bd234b736a2fab58eb5eb11fb6e41c7ff817e9cc5e693b4767fc6faf146",
    "e_vp8.webp": "f51bf56009f19d81fa50b172296ae5350bb3007250baf251dbdd17bfd0a7b641",
    "f.jpg": "2d3cc06430f86dfe7397472ac70b4d573967abd2d757b67a3b13ec37b21b93e7",
    "g.heic": "7f8b363e4936c0666a25f64f3a92fda10bd8e5453be4592530b65a55dd98f3f2",
    "h.avif": "54a0dc31d02b6f5d9d4b66027d4787861b7af15ffd8fab8eab963d10c5411469",
}


def main():
    out = pathlib.Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    local = os.environ.get("IMAGE_PROBE_LIBHEIF_DIR")
    for name, source in SOURCES.items():
        if local:
            data = (pathlib.Path(local) / source).read_bytes()
        else:
            request = urllib.request.Request(URL.format(source), headers={"Accept": "application/vnd.github.raw", "User-Agent": "image-probe-bench"})
            with urllib.request.urlopen(request, timeout=60) as response:
                data = response.read()
        if hashlib.sha256(data).hexdigest() != SHA256[name]:
            sys.exit(f"{source}: unexpected SHA-256")
        (out / name).write_bytes(data)
    for name, options in ENCODED.items():
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(out / "h.avif"), "-frames:v", "1", "-threads", "1", "-map_metadata", "-1",
                        "-fflags", "+bitexact", "-flags:v", "+bitexact", *options, str(out / name)], check=True, stdin=subprocess.DEVNULL)
    version = subprocess.run(["ffmpeg", "-version"], check=True, capture_output=True, text=True).stdout.split("\n")[0]
    print(version, file=sys.stderr)
    total = 0
    for name in sorted(SHA256):
        data = (out / name).read_bytes()
        digest = hashlib.sha256(data).hexdigest()
        total += len(data)
        print(f"{digest}  {name}  {len(data)} B" + ("" if digest == SHA256[name] else "  (differs from the recorded run)"), file=sys.stderr)
    print(total)


main()
