# SQLite RIIP M0 Core Hot-Loop Benchmarks (`benchmarks/sqlite`)

Objective head-to-head microbenchmarks of 10 real SQLite kernel hot loops comparing **C (`gcc -O2`)** vs **Pion (`pionc build --release`, embedded QBE)** on the same machine, identical deterministic inputs, and mandatory stdout SHA-256 verification via `scripts/bench_compare.py`.

## Running

```sh
python3 benchmarks/sqlite/run_bench.py \
  --pionc /path/to/pionc \
  --warmup 1 --rounds 5 \
  --json-out /tmp/sqlite_bench_results.json
```

## Measured Baseline (2026-12-20, v2 after Astra audit fixes)

- **Host**: Linux x86_64, AMD Ryzen 7 PRO 8845HS (16 threads, shared station)
- **Compilers**: `gcc 14.2.0 -O2` vs `pionc 0.1.0 (amd64_sysv, abi pionc-v0.44, PION_REV 7174faf9)` `--release`
- **Methodology**:
  - `scripts/bench_compare.py --warmup 1 --rounds 5` strictly interleaved, every benchmark `>= 133 ms` (both C and Pion), 10/10 stdout SHA-256 bit-for-bit identical.
  - `--profile=alloc,rc` validated against Pion v1 schema (`managed`, `backing`, `rc`) and run at two round counts `(R1, 2*R1)` to mathematically isolate per-round inner-loop allocations and RC operations from one-time setup.
  - `xchacha20_page_aead` derives the XChaCha20 subkey via HChaCha20 **once per page** in both C and Pion; note the explicit apples-to-oranges hardware caveat: **C scalar (`-O2`) vs Pion `crypto_accel` (native SIMD)**.
- **A/A Noise Band (`varint_decode`)**: C `±24.70%` (shared-host load spike during A/A probe), Pion `±2.25%`.

| # | Hot Loop | Ops / Run | C `-O2` Med / Min / P95 (ms) | Pion `--release` Med / Min / P95 (ms) | Pion / C | C / Pion (ns/op) | Peak RSS C / Pion (KiB) | Inner-Loop Alloc / RC (per round, 2-pt diff) | Primary Bottleneck Attribution |
|---:|---|---:|---:|---:|---:|---:|---:|---|---|
| 1 | `varint_decode` (1–9B SQLite varint) | 77,602,500 | 133.04 / 126.30 / 173.07 | 242.25 / 229.01 / 248.94 | **1.82x** | 1.71 / 3.12 | 1864 / 1772 | 0 B / 0 alloc / 0 RC | Non-inlined `get_varint` call + `Bytes` bounds checks |
| 2 | `record_hdr_decode` (6-col Record header) | 15,360,000 | 141.58 / 135.65 / 145.97 | 340.47 / 324.10 / 421.11 | **2.40x** | 9.22 / 22.17 | 1772 / 1748 | 0 B / 0 alloc / 0 RC | `get_varint` call overhead + `FixedArray` out-slot write |
| 3 | `key_cmp_binary` (3-col `BINARY`, 16–20B prefix + col-3 tie-break) | 61,410,000 | 359.81 / 340.22 / 411.47 | 957.31 / 848.95 / 995.06 | **2.66x** | 5.86 / 15.59 | 1868 / 1844 | 0 B / 0 alloc / 0 RC | Non-inlined `cmp_bytes_binary` + per-byte bounds checks |
| 4 | `key_cmp_nocase` (3-col `NOCASE`, case-only diff + col-3 tie-break) | 40,940,000 | 581.12 / 551.01 / 604.32 | 842.77 / 813.89 / 845.22 | **1.45x** | 14.19 / 20.59 | 1784 / 1748 | 0 B / 0 alloc / 0 RC | Per-byte bounds checks + ASCII case folding |
| 5 | `int64_double_cmp` (`sqlite3IntFloatCompare`) | 143,360,000 | 200.58 / 180.03 / 241.45 | 377.37 / 357.12 / 402.82 | **1.88x** | 1.40 / 2.63 | 1872 / 1844 | 0 B / 0 alloc / 0 RC | Function call + `isnan`/saturation guard branches |
| 6 | `btree_slot_bsearch` (4KB leaf binary search) | 14,336,000 | 194.49 / 174.31 / 227.41 | 674.60 / 667.14 / 747.20 | **3.47x** | 13.57 / 47.06 | 1772 / 1844 | 0 B / 0 alloc / 0 RC | **Largest gap**: 2× non-inlined `get_varint` per probe + bounds checks |
| 7 | `wal_checksum` (32-bit LE rolling checksum) | 288,000 (4KB pages) | 183.67 / 165.56 / 210.63 | 358.79 / 295.36 / 408.68 | **1.95x** | 637.74 / 1245.80 | 1724 / 1844 | 0 B / 0 alloc / 0 RC | 8× byte loads + bounds checks (GCC coalesces into 2× `movl`) |
| 8 | `btree_page_defrag` (4KB page compaction) | 450,000 (pages) | 219.33 / 213.58 / 236.93 | 164.30 / 160.79 / 174.79 | **0.75x** | 487.40 / 365.11 | 1744 / 1724 | 0 B / 0 alloc / 0 RC | Pion **1.33x faster**: GCC `-O2` inlines fixed 4KB `memcpy` as `rep movsq`, whereas Pion `Bytes::blit_to` calls glibc AVX2 `memmove` |
| 9 | `vdbe_loop_dispatch` (register VM loop) | 150,001,750 (ops) | 183.03 / 174.71 / 219.85 | 259.42 / 236.48 / 278.04 | **1.42x** | 1.22 / 1.73 | 1764 / 1740 | 0 B / 0 alloc / 0 RC | `FixedArray` register bounds checks + QBE `match` dispatch |
| 10 | `xchacha20_page_aead` (4KB seal+open, **C scalar `-O2` vs Pion `crypto_accel` native SIMD**) | 35,000 (pages) | 687.84 / 612.96 / 815.14 | 187.93 / 134.83 / 192.57 | **0.27x** | 19652.49 / 5369.46 | 1656 / 1752 | 1280 B / 14 alloc / 20 RC per page (`ChaCha20Poly1305Key::new` -> `cc_scratch_new`) | Pion **3.66x faster** via `crypto_accel` SIMD (1× HChaCha20/page symmetric in C & Pion) |

## Full Verified Stdout SHA-256 Digests

- `varint_decode`: `619ab8a6d951bacc827735ebdb7bed926e15af8d3ebdd0b9bd54cfba747ec9b6`
- `record_hdr_decode`: `203df5233b619fd5a4d34e923db284b7f933a507a37c0cbb236c609a7955ce63`
- `key_cmp_binary`: `276544bcb3669ba0d48bac6fc36167fdd3f49919beed8c35d5164eb022a0dfe3`
- `key_cmp_nocase`: `df48d12d963098f006bc53f3c0005ce11c4a818a7c273985a53090153fe9e331`
- `int64_double_cmp`: `11117376de09aaaa4b94df12c907afcd6281739d09610114e210958ad8abcaf1`
- `btree_slot_bsearch`: `70e73528f08d1eb697e265796156c8cf51b36cdfdf4f9a74554fae89941ebccc`
- `wal_checksum`: `af161e3af34320895e4cc6951bac709485b095f9b4998573c93c119bd4a374bc`
- `btree_page_defrag`: `d16ecb69a2d0d2886cd887ebfe1ee31cea9bbbe96f33c54e67ab061509af0725`
- `vdbe_loop_dispatch`: `2cbd96b051147fa995938bb70a3972007c804aba4b5612116e54996e2ed767ca`
- `xchacha20_page_aead`: `2e2fc2beb4b5d32c55963ce52b6774374e02478280d0023f3a719a8b2ce406c6`
