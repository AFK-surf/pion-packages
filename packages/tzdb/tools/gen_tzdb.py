#!/usr/bin/env python3
"""Regenerate the embedded IANA Time Zone Database (zero Python dependencies).

    python3 packages/tzdb/tools/gen_tzdb.py           # rewrite the generated files
    python3 packages/tzdb/tools/gen_tzdb.py --check   # exit 1 if they are out of date

Inputs are the official `tzdata<V>.tar.gz` and `tzcode<V>.tar.gz` of the pinned release
(`VERSION`), downloaded from data.iana.org into `$TZDB_CACHE` (default `~/.cache/pion-tzdb`)
and verified against the pinned SHA-256s. `zic` of the same release is built from tzcode with
`make zic`, then compiles the default data set (`make`'s TDATA: the primary regions, `etcetera`,
`factory` and `backward`, main form, no `backzone`) twice:

* `zic -b slim`: the embedded TZif files. Identical files are stored once in
  `data/tzdb.bin` (in the order of the first sorted name that uses them), after a compact
  index (layout in the header of `src/table.pion`).
* `zic -b fat`: the reference only. CPython's `zoneinfo` (an independent TZif and POSIX TZ
  reader) reads it and yields, for every name, the transitions that `tzdb_digest` in
  `reference_test.pion` recomputes through `time::TimeZone::from_tzif` on the slim file.

Outputs: `data/tzdb.bin`, `src/table.pion` (names, aliases and blob slices) and
`ref_data_test.pion` (per-name reference digests, test-only). Nothing of the tarballs or of
zic's output tree is committed.
"""
import concurrent.futures
import datetime
import hashlib
import os
import re
import shutil
import struct
import subprocess
import sys
import tarfile
import tempfile
import urllib.request

VERSION = "2026f"
SOURCES = {
    "tzdata": "01b4a91cec5167ed48c11e8ab78f2048cead78ce94b0cafcad0ae8c5a3044d3d",
    "tzcode": "5a18da01393679ef2559214dc687563f7f3d05691f6f58b7fbc0166f3e796cd6",
}
URL = "https://data.iana.org/time-zones/releases/{}{}.tar.gz"
# `make`'s TDATA for DATAFORM=main (Makefile: PRIMARY_YDATA, etcetera, NDATA, BACKWARD).
DATA_FILES = ["africa", "antarctica", "asia", "australasia", "europe", "northamerica",
              "southamerica", "etcetera", "factory", "backward"]

# Reference sampling, shared with `reference_test.pion` (keep in sync): the state
# `(utoff, isdst, abbrev)` is read on a grid every GRID_STEP seconds over [GRID_START, GRID_END]
# and at each transition instant `t` and `t - 1` of the slim file's 64-bit block inside that
# range; a state change between two consecutive samples is bisected to the second.
RECORD = 10  # bytes per name in the index of data/tzdb.bin
GRID_START = -5364662400  # 1800-01-01T00:00:00Z
GRID_END = 4102444800  # 2100-01-01T00:00:00Z
GRID_STEP = 7 * 86400
FNV_OFFSET = 0xCBF29CE484222325
FNV_PRIME = 0x100000001B3
MASK64 = (1 << 64) - 1

HERE = os.path.dirname(os.path.abspath(__file__))
PKG = os.path.dirname(HERE)


def fetch(kind, cache):
    name = f"{kind}{VERSION}.tar.gz"
    path = os.path.join(cache, name)
    if not os.path.exists(path):
        os.makedirs(cache, exist_ok=True)
        tmp = path + ".part"
        with urllib.request.urlopen(URL.format(kind, VERSION), timeout=60) as r, open(tmp, "wb") as f:
            shutil.copyfileobj(r, f)
        os.replace(tmp, path)
    digest = hashlib.sha256(open(path, "rb").read()).hexdigest()
    if digest != SOURCES[kind]:
        raise SystemExit(f"{path}: SHA-256 {digest}, want {SOURCES[kind]}")
    return path


def parse_names(src):
    """Zone names and Link (target, name) pairs of the default data set."""
    zones, links = set(), {}
    for fn in DATA_FILES:
        for line in open(os.path.join(src, fn), encoding="utf-8"):
            fields = line.split("#", 1)[0].split()
            if not fields:
                continue
            if fields[0] == "Zone":
                zones.add(fields[1])
            elif fields[0] == "Link":
                links[fields[2]] = fields[1]
    return zones, links


def canonical(name, zones, links):
    seen = set()
    while name not in zones:
        if name in seen or name not in links:
            raise SystemExit(f"unresolvable link {name}")
        seen.add(name)
        name = links[name]
    return name


def slim_transitions(blob):
    """Transition instants of the 64-bit (v2+) block of a TZif file."""
    def counts(off):
        return struct.unpack(">6l", blob[off + 20:off + 44])
    isut, isstd, leap, timecnt, typecnt, charcnt = counts(0)
    v1 = 44 + timecnt * 5 + typecnt * 6 + charcnt + leap * 8 + isstd + isut
    assert blob[v1:v1 + 4] == b"TZif" and blob[4] >= 0x32
    timecnt = counts(v1)[3]
    return list(struct.unpack(f">{timecnt}q", blob[v1 + 44:v1 + 44 + 8 * timecnt]))


def samples(blob):
    pts = set(range(GRID_START, GRID_END + 1, GRID_STEP))
    for t in slim_transitions(blob):
        for u in (t - 1, t):
            if GRID_START <= u <= GRID_END:
                pts.add(u)
    return sorted(pts)


def ref_digest(job):
    """`(transitions, FNV-1a 64)` of `name` as CPython `zoneinfo` reads the fat file."""
    fatdir, name, blob = job
    import zoneinfo
    with open(os.path.join(fatdir, name), "rb") as f:
        zi = zoneinfo.ZoneInfo.from_file(f, key=name)
    epoch = datetime.datetime(1970, 1, 1, tzinfo=datetime.timezone.utc)

    def state(t):
        local = (epoch + datetime.timedelta(seconds=t)).astimezone(zi)
        return (int(local.utcoffset().total_seconds()), local.dst() != datetime.timedelta(0),
                local.tzname())

    h = FNV_OFFSET

    def emit(t, s):
        nonlocal h
        for c in f"{t} {s[0]} {1 if s[1] else 0} {s[2]}\n".encode():
            h = ((h ^ c) * FNV_PRIME) & MASK64

    pts = samples(blob)
    prev_t, prev = pts[0], state(pts[0])
    emit(prev_t, prev)
    n = 0
    for t in pts[1:]:
        cur = state(t)
        if cur != prev:
            lo, hi = prev_t, t
            while hi - lo > 1:
                mid = lo + (hi - lo) // 2
                if state(mid) == prev:
                    lo = mid
                else:
                    hi = mid
            emit(hi, state(hi))
            n += 1
        prev_t, prev = t, cur
    return n, h


def pion_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def generate(work, cache):
    src = os.path.join(work, "src")
    os.makedirs(src)
    for kind in ("tzcode", "tzdata"):
        with tarfile.open(fetch(kind, cache)) as tf:
            tf.extractall(src, filter="data")
    subprocess.run(["make", "-s", "zic", "CC=cc", "CFLAGS=-O1"], cwd=src, check=True,
                   stdout=subprocess.DEVNULL)
    zic = os.path.join(src, "zic")
    ver = subprocess.run([zic, "--version"], check=True, capture_output=True, text=True).stdout
    if not ver.strip().endswith(VERSION):
        raise SystemExit(f"zic reports {ver!r}, want {VERSION}")
    if open(os.path.join(src, "version")).read().strip() != VERSION:
        raise SystemExit("tzdata version file mismatch")
    for form in ("slim", "fat"):
        subprocess.run([zic, "-b", form, "-d", os.path.join(work, form)] + DATA_FILES,
                       cwd=src, check=True)

    zones, links = parse_names(src)
    names = sorted(zones | set(links), key=lambda s: s.encode())
    built = sorted(os.path.relpath(os.path.join(d, f), os.path.join(work, "slim"))
                   for d, _, fs in os.walk(os.path.join(work, "slim")) for f in fs)
    if sorted(names) != built:
        raise SystemExit("zic output set differs from the parsed Zone/Link names")
    lowered = {}
    for n in names:
        if lowered.setdefault(n.lower(), n) != n:
            raise SystemExit(f"names differ only in case: {n} {lowered[n.lower()]}")

    blobs, blob_index, order = [], {}, []
    for n in names:
        b = open(os.path.join(work, "slim", n), "rb").read()
        if b[:5] not in (b"TZif2", b"TZif3", b"TZif4"):
            raise SystemExit(f"{n}: unexpected TZif header {b[:5]!r}")
        if b not in blob_index:
            blob_index[b] = len(blobs)
            blobs.append(b)
        order.append(blob_index[b])
    offsets, off = [], 0
    for b in blobs:
        offsets.append(off)
        off += len(b)
    tzif_bytes = b"".join(blobs)
    jobs = [(os.path.join(work, "fat"), n, blobs[order[i]]) for i, n in enumerate(names)]
    with concurrent.futures.ProcessPoolExecutor() as ex:
        refs = list(ex.map(ref_digest, jobs, chunksize=4))

    index_of = {n: i for i, n in enumerate(names)}
    canon = [index_of[canonical(n, zones, links)] for n in names]
    # Match find() in src/tzdb.pion. OR 32 also merges some punctuation
    # with controls, so a candidate always needs a full equality check.
    slots = [0xffff] * 2048
    if len(names) >= len(slots):
        raise SystemExit("grow the name index to leave at least one empty slot")
    mask = len(slots) - 1
    for i, name in enumerate(names):
        if len(name) < 2 or not all(c.isascii() and (c.isalnum() or c in "+-/_") for c in name):
            raise SystemExit(f"unsupported zone name: {name!r}")
        h = len(name)
        for c in (name[0], name[len(name) // 2], name[-2], name[-1]):
            h = (h * 37 + (ord(c) | 32)) & mask
        while slots[h] != 0xffff:
            h = (h + 1) & mask
        slots[h] = i
    n_names = len(names)
    tzif_base = n_names * RECORD + len(slots) * 2
    index = bytearray()
    name_off = 0
    for i, n in enumerate(names):
        o, ln = tzif_base + offsets[order[i]], len(blobs[order[i]])
        assert name_off < 1 << 16 and len(n) < 1 << 8 and o < 1 << 24 and ln < 1 << 16
        index += struct.pack("<HBH", name_off, len(n), canon[i]) + o.to_bytes(3, "little")
        index += struct.pack("<H", ln)
        name_off += len(n) + 1
    for i in slots:
        index += struct.pack("<H", i)
    assert len(index) == tzif_base
    blob_bytes = bytes(index) + tzif_bytes

    t = ["///| Generated by `tools/gen_tzdb.py` from IANA tzdata " + VERSION + " (public domain)",
         "///| compiled by `zic -b slim` of tzcode " + VERSION + "; do not edit.",
         f"///| {n_names} names ({len(zones)} Zone, {len(links)} Link), "
         f"{len(blobs)} distinct TZif files ({len(tzif_bytes)} bytes).",
         "///| `data/tzdb.bin` (little-endian): per name in `names_text` order a record of name offset",
         "///| (u16) and length (u8) in `names_text`, index of its Zone (u16), TZif offset (u24) and",
         "///| length (u16) in the blob; then a linear-probed hash table of name indices",
         "///| (u16 each, 0xffff for empty); then the distinct TZif files back to back.", "",
         "///| IANA tzdata release of the embedded data.",
         f'let tzdata_version : String = "{VERSION}"', "",
         "///| Number of names.",
         f"let name_count : Int = {n_names}", "",
         "///| Offset of the hash table in `blob`.",
         f"let slot_base : Int = {n_names * RECORD}", "",
         f"let slot_mask : Int = {mask}", "",
         f"let max_name_len : Int = {max(map(len, names))}", "",
         "///| Index records, hash slots and TZif files.",
         'let blob : ImmBytes = include_bytes("../data/tzdb.bin")', "",
         "///| Every Zone and Link name, sorted by bytes, one per line.",
         "let names_text : String ="]
    t += ["#|" + n for n in names]
    table = "\n".join(t) + "\n"

    r = ["///| Generated by `tools/gen_tzdb.py`; do not edit. Reference for `reference_test.pion`:",
         f"///| CPython zoneinfo on `zic -b fat` of tzdata {VERSION}, sampled every "
         f"{GRID_STEP // 86400} days over 1800..2100",
         "///| plus each slim transition `t - 1` / `t`, changes bisected to the second.",
         "///| `(name, transitions, FNV-1a 64 of the transition records)` in `names` order.",
         "fn ref_digests() -> Array[(String, Int, UInt64)] {", "  ["]
    for n, (cnt, h) in zip(names, refs):
        r.append(f"    ({pion_str(n)}, {cnt}, 0x{h:016X}UL),")
    r += ["  ]", "}"]
    ref = "\n".join(r) + "\n"
    stats = {"names": len(names), "zones": len(zones), "links": len(links),
             "blobs": len(blobs), "tzif_bytes": len(tzif_bytes), "bin_bytes": len(blob_bytes),
             "all_bytes": sum(len(blobs[o]) for o in order),
             "transitions": sum(c for c, _ in refs)}
    return {"data/tzdb.bin": blob_bytes, "src/table.pion": table.encode(),
            "ref_data_test.pion": ref.encode()}, stats


def main():
    check = "--check" in sys.argv[1:]
    cache = os.environ.get("TZDB_CACHE", os.path.expanduser("~/.cache/pion-tzdb"))
    with tempfile.TemporaryDirectory() as work:
        files, stats = generate(work, cache)
    stale = []
    for rel, data in files.items():
        path = os.path.join(PKG, rel)
        old = open(path, "rb").read() if os.path.exists(path) else None
        if old != data:
            stale.append(rel)
            if not check:
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "wb") as f:
                    f.write(data)
    print(" ".join(f"{k}={v}" for k, v in stats.items()))
    if check and stale:
        print("out of date: " + ", ".join(stale), file=sys.stderr)
        sys.exit(1)
    print("up to date" if check else ("wrote " + ", ".join(stale) if stale else "unchanged"))


if __name__ == "__main__":
    main()
