#!/usr/bin/env sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PKG_DIR="$ROOT/packages/threep"
PIONC="${PIONC:-pionc}"
WARMUP="${WARMUP:-1}"
ROUNDS="${ROUNDS:-5}"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/pion-threep-bench.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/threep_bench" "$PKG_DIR/bench/pion"

python3 - "$TMP/threep_bench" "$WARMUP" "$ROUNDS" <<'PY'
import hashlib, json, statistics, subprocess, sys, time

bin_path, warmup, rounds = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
workloads = [
    ("scene", 1000, "256 meshes, 1000 frames matrix update + traversal"),
    ("wgsl", 512, "512 Physical PBR WGSL calls (192 distinct variants)"),
    ("render", 500, "128 meshes, 500 frames via recording GpuBackend"),
]
out = {}
for mode, ops, desc in workloads:
    for _ in range(warmup):
        subprocess.run([bin_path, mode], check=True, capture_output=True)
    samples = []
    hashes = set()
    stdout_text = ""
    for _ in range(rounds):
        t0 = time.perf_counter()
        proc = subprocess.run([bin_path, mode], check=True, capture_output=True)
        dt_ms = (time.perf_counter() - t0) * 1000.0
        samples.append(round(dt_ms, 3))
        hashes.add(hashlib.sha256(proc.stdout).hexdigest())
        stdout_text = proc.stdout.decode().strip()
    if len(hashes) != 1:
        raise SystemExit(f"non-deterministic output for {mode}: {hashes}")
    med = statistics.median(samples)
    out[mode] = {
        "description": desc,
        "ops": ops,
        "warmup": warmup,
        "rounds": rounds,
        "samples_ms": samples,
        "median_ms": round(med, 3),
        "min_ms": round(min(samples), 3),
        "max_ms": round(max(samples), 3),
        "ms_per_op": round(med / ops, 4),
        "stdout": stdout_text,
        "stdout_sha256": next(iter(hashes)),
    }
print(json.dumps(out, indent=2))
PY
