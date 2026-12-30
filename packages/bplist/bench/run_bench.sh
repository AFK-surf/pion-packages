#!/bin/sh
# Head-to-head benchmark + differential verification for packages/bplist:
# Pion Native (packages/bplist) vs Python 3 stdlib plistlib.
# All temporary artifacts are placed in a mktemp directory to keep the git worktree clean.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
PIONC_BIN="${PIONC:-pionc}"
OUT_DIR=$(mktemp -d "${TMPDIR:-/tmp}/pion-bplist-bench.XXXXXX")
trap 'rm -rf "$OUT_DIR"' EXIT

BIN="$OUT_DIR/pion_bplist"
CORPUS="$OUT_DIR/corpus.bplist"
PY_BENCH="$OUT_DIR/py_bench.py"

echo "==> Building Pion Native bplist driver (--release)"
"$PIONC_BIN" build --release -o "$BIN" "$BENCH_DIR/pion_bplist"

echo "==> Running Python3 plistlib bidirectional differential test"
python3 "$BENCH_DIR/diff_plistlib.py" "$BIN"

echo "==> Generating realistic AirDrop/macOS bplist00 benchmark corpus"
python3 - "$CORPUS" <<'PY'
import datetime, plistlib, sys
corpus = {
    "SenderID": "a1b2c3d4e5f6",
    "SenderComputerName": "MacBook Pro (研发测试机) 🚀",
    "SenderModelName": "Mac16,1",
    "BundleID": "com.apple.finder",
    "Timestamp": datetime.datetime(2026, 12, 30, 4, 45, 0),
    "ConvertMediaFormats": False,
    "Files": [
        {
            "FileName": f"Document_{i:04d}_测试🚀.pdf",
            "FileType": "com.adobe.pdf",
            "FileBomPath": f"./folder_{i % 10}/Document_{i:04d}_测试🚀.pdf",
            "FileIsDirectory": False,
            "FileSize": 1024 * (i + 1),
            "Score": float(i) * 0.25,
            "Uid": plistlib.UID(i + 1),
        }
        for i in range(120)
    ],
    "Metadata": {
        "Version": 2,
        "Flags": [True, False, 0, -1, 65536, 1 << 63],
        "Icon": bytes([i % 256 for i in range(1024)]),
    },
}
with open(sys.argv[1], "wb") as f:
    plistlib.dump(corpus, f, fmt=plistlib.FMT_BINARY)
PY

cat > "$PY_BENCH" <<'PY'
import datetime, plistlib, struct, sys

MASK64 = (1 << 64) - 1

def walk_value(v):
    if v is None:
        return 1, 19
    if isinstance(v, bool):
        return 1, (13 if v else 17)
    if isinstance(v, int):
        if v < (1 << 63):
            return 1, ((v & MASK64) + 1) & MASK64
        return 1, ((v & MASK64) + 2) & MASK64
    if isinstance(v, float):
        bits = struct.unpack(">Q", struct.pack(">d", v))[0]
        return 1, bits
    if isinstance(v, datetime.datetime):
        secs = (v - datetime.datetime(2001, 1, 1)).total_seconds()
        bits = struct.unpack(">Q", struct.pack(">d", secs))[0]
        return 1, (bits ^ 0x5A5A) & MASK64
    if isinstance(v, bytes):
        h = (len(v) * 7) & MASK64
        if len(v) > 0:
            h = (h + v[0] + v[-1]) & MASK64
        return 1, h
    if isinstance(v, str):
        return 1, (len(v.encode("utf-8")) * 11) & MASK64
    if isinstance(v, plistlib.UID):
        return 1, ((v.data * 29) + 3) & MASK64
    if isinstance(v, list):
        nodes = 1
        s = (len(v) * 37) & MASK64
        for item in v:
            dn, ds = walk_value(item)
            nodes += dn
            s = (s + ds) & MASK64
        return nodes, s
    if isinstance(v, dict):
        nodes = 1
        s = (len(v) * 41) & MASK64
        for k, val in v.items():
            dn, ds = walk_value(val)
            nodes += 1 + dn
            s = (s + (len(k.encode("utf-8")) * 11) + ds) & MASK64
        return nodes, s
    raise TypeError(type(v))

mode = sys.argv[1]
path = sys.argv[2]
iters = int(sys.argv[3])
raw = open(path, "rb").read()
total_nodes = 0
total_sum = 0
if mode == "bench_decode":
    for _ in range(iters):
        v = plistlib.loads(raw, fmt=plistlib.FMT_BINARY)
        dn, ds = walk_value(v)
        total_nodes += dn
        total_sum = (total_sum + ds) & MASK64
elif mode == "bench_roundtrip":
    for _ in range(iters):
        v = plistlib.loads(raw, fmt=plistlib.FMT_BINARY)
        enc = plistlib.dumps(v, fmt=plistlib.FMT_BINARY)
        v2 = plistlib.loads(enc, fmt=plistlib.FMT_BINARY)
        dn, ds = walk_value(v2)
        total_nodes += dn
        total_sum = (total_sum + ds) & MASK64
print(f"iters={iters} nodes={total_nodes} checksum={total_sum}")
PY

CORPUS_BYTES=$(wc -c < "$CORPUS" | tr -d ' ')
ITERS=500
TOTAL_BYTES=$((CORPUS_BYTES * ITERS))

echo ""
echo "=== WORKLOAD 1: bplist00 Decode + Tree Walk ($ITERS x ${CORPUS_BYTES}B) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "bplist00: Decode + Tree Walk ($ITERS iters)" \
  --impl "pion=$BIN bench_decode $CORPUS $ITERS" \
  --impl "python_plistlib=python3 $PY_BENCH bench_decode $CORPUS $ITERS" \
  --baseline python_plistlib \
  --warmup 1 --rounds 5 --ops "$ITERS" --bytes "$TOTAL_BYTES"

echo ""
echo "=== WORKLOAD 2: bplist00 Decode + Encode + Re-decode ($ITERS x ${CORPUS_BYTES}B) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "bplist00: Decode + Encode + Re-decode ($ITERS iters)" \
  --impl "pion=$BIN bench_roundtrip $CORPUS $ITERS" \
  --impl "python_plistlib=python3 $PY_BENCH bench_roundtrip $CORPUS $ITERS" \
  --baseline python_plistlib \
  --warmup 1 --rounds 5 --ops "$ITERS" --bytes "$TOTAL_BYTES"
