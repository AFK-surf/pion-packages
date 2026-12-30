#!/usr/bin/env python3
"""Benchmark GIF encoding or frame-by-frame decoding and verify Go/Pion interoperability."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import shlex
import struct
import subprocess
import sys
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
CASES = (
    ("small", 64, 64, 1, 800),
    ("hd", 1920, 1080, 1, 4),
    ("animation", 640, 360, 24, 2),
)
# 960x540 inputs from `go_gif gen_<kind>`: kind and frame count.
PLAY_CASES = (("delta", 30), ("delta", 300), ("full", 30), ("full", 300))
PLAY_ROUNDS = 9


def run(*args, **kwargs):
    return subprocess.run(args, check=True, **kwargs)


def fixture(path, width, height, frames):
    palette = bytes(
        channel
        for i in range(256)
        for channel in ((i * 73 + 17) & 255, (i * 151 + 53) & 255, (i * 211 + 97) & 255)
    )
    with path.open("wb") as out:
        out.write(struct.pack("<HHH", width, height, frames))
        out.write(palette)
        for frame in range(frames):
            for y in range(height):
                # A moving overlay and textured background exercise both long
                # matches and changing index sequences.
                left = (frame * 19 + y // 9) % width
                out.write(bytes(
                    (x // 6 + y // 7 + ((x ^ (y * 3)) >> 3)
                     + (113 if x < left else 0)) & 255
                    for x in range(width)
                ))


def pixels(binary, path):
    return run(binary, "decode_all", path, "1", stdout=subprocess.PIPE).stdout


def verify_interop(pion, go, tmp):
    run(go, "gen", tmp)
    for name in ("static_512x512", "anim_256x256_24f"):
        source = tmp / f"{name}.gif"
        encoded = tmp / f"{name}_pion.gif"
        expected = pixels(go, source)
        with encoded.open("wb") as out:
            run(pion, "repack_local", source, "1", stdout=out)
        for label, actual in (
            ("Go to Pion", pixels(pion, source)),
            ("Pion to Go", pixels(go, encoded)),
            ("Pion to Pion", pixels(pion, encoded)),
        ):
            if actual != expected:
                raise SystemExit(f"{name}: {label} pixel mismatch")
        print(f"{name}: 3 paths, {len(expected) // 4:,} RGBA pixels each, "
              f"SHA-256 {hashlib.sha256(expected).hexdigest()}", flush=True)


def stream_frames(binary, mode, path):
    """Digest every composited frame and sample the anonymous memory of the process.

    Peak RSS also counts the pages of the mapped input, which the kernel can drop."""
    digest, anonymous = hashlib.sha256(), 0
    with subprocess.Popen([binary, mode, path, "1"], stdout=subprocess.PIPE) as process:
        while chunk := process.stdout.read(960 * 540 * 4):
            digest.update(chunk)
            status = Path(f"/proc/{process.pid}/status").read_text()
            if "RssAnon:" in status:
                anonymous = max(anonymous, int(status.split("RssAnon:")[1].split()[0]) * 1024)
    if process.returncode:
        raise SystemExit(f"{path.name}: {mode} failed")
    return digest.hexdigest(), anonymous


def bench_play(pion, go, tmp, out_dir):
    cases = []
    for kind, frames in PLAY_CASES:
        path = tmp / f"{kind}_{frames}.gif"
        run(go, f"gen_{kind}", path, str(frames))
        # Every composited frame must match, not only the last one the timed runs print.
        digest, _ = stream_frames(go, "decode_all", path)
        whole_digest, _ = stream_frames(pion, "whole_all", path)
        frames_digest, anonymous = stream_frames(pion, "frames_all", path)
        if not digest == whole_digest == frames_digest:
            raise SystemExit(f"{path.name}: composited frames differ")
        seek = run(pion, "seek", path, str(frames - 2), stdout=subprocess.PIPE, text=True).stdout
        report_path = out_dir / f"play_{kind}_{frames}.json"
        run(
            sys.executable, "-B", ROOT / "scripts/bench_compare.py",
            "--title", f"GIF playback {kind} (960×540 × {frames} frames)",
            "--impl", f"pion_frames={shlex.join([str(pion), 'play', str(path), '1'])}",
            "--impl", f"pion_decode={shlex.join([str(pion), 'play_whole', str(path), '1'])}",
            "--impl", f"go={shlex.join([str(go), 'play', str(path), '1'])}",
            "--baseline", "go", "--bytes", str(960 * 540 * 4 * frames),
            "--warmup", "1", "--rounds", str(PLAY_ROUNDS), "--json-out", report_path,
        )
        report = json.loads(report_path.read_text())
        cases.append({
            "kind": kind, "width": 960, "height": 540, "frames": frames,
            "gif_bytes": path.stat().st_size,
            "input_sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            "all_frames_sha256": digest,
            "pion_frames_anonymous_bytes": anonymous,
            "step_back_ms": int(seek.strip().removeprefix("seek_us=")) / 1000,
            "stdout_sha256": report["sha256"],
            "results": report["results"],
        })
    (out_dir / "play_results.json").write_text(json.dumps(cases, indent=2) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pionc", default=os.environ.get("PIONC", "pionc"))
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--interop-only", action="store_true")
    parser.add_argument("--play", action="store_true", help="benchmark decoding instead of encoding (needs Linux /proc)")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix="gif-encode-") as directory:
        tmp = Path(directory)
        pion = tmp / "pion_gif"
        go = tmp / "go_gif"
        run(args.pionc, "build", "--release", "-o", pion, HERE / "pion_bench", cwd=ROOT)
        run("go", "build", "-o", go, ".", cwd=HERE / "go")
        verify_interop(pion, go, tmp)
        if args.interop_only:
            return
        if args.play:
            bench_play(pion, go, tmp, args.out)
            return

        cases = []
        for name, width, height, frames, iterations in CASES:
            path = tmp / f"{name}.indexed"
            fixture(path, width, height, frames)
            common = ["encode_raw", str(path), str(iterations)]
            report = args.out / f"{name}.json"
            run(
                sys.executable, "-B", ROOT / "scripts/bench_compare.py",
                "--title", f"GIF encoding {name} ({width}×{height} × {frames} frames, {iterations} iterations)",
                "--impl", f"pion={shlex.join([str(pion), *common])}",
                "--impl", f"go={shlex.join([str(go), *common])}",
                "--baseline", "go", "--bytes", str(width * height * frames * iterations),
                "--warmup", "1", "--rounds", "5", "--json-out", report,
            )
            cases.append({
                "width": width, "height": height, "frames": frames, "iterations": iterations,
                "input_sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
                "report": json.loads(report.read_text()),
            })
        (args.out / "results.json").write_text(json.dumps(cases, indent=2) + "\n")


if __name__ == "__main__":
    main()
