# `lww`

Pure-Pion, zero-`World`, Wasm32-compatible Last-Write-Wins CRDT primitives (`v0.1.0`, MIT).

## Features

- `compare_bytes` & `compare_revision`: deterministic lexicographic comparison over `(version: Int64, nonce: UInt, actor: Bytes)`.
- `Revision`: Lamport revision tuple with zero-allocation `compare`, `is_newer_than`, and overflow-guarded `next`.
- `incoming_wins_bytes` (offline commutative/associative/idempotent winner with canonical byte tie-break) and `merge_bytes -> MergeDecision[Bytes]` (authority-path equal-clock conflict detection: `Keep`, `Write(Bytes)`, `Conflict`).
- `LwwRegister[T]`: generic LWW register with `apply`, `apply_with_tiebreak`, and `merge`.
- `LwwMap[K, V]`: generic tombstone-preserving LWW map (`set`, `delete`, `get`, `get_entry`, `apply_entry`, `apply_entry_with_tiebreak`, `merge`, `visit_live`, `len`, `live_len`) with deterministic tombstone-wins tie-break for equal-revision write/delete conflicts.

## Usage

```pion
import "lww"

let m : lww::LwwMap[String, Int] = lww::LwwMap::new()
let _ = m.set("x", 1, lww::Revision::new(1L, 0U, "alice"))
let _ = m.delete("x", lww::Revision::new(2L, 0U, "bob"))
```

## Benchmarks

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41)` `--release` vs a **same-algorithm JS port baseline** (`bench/ref.mjs`, Node.js `v24.22.1`) via `sh packages/lww/bench/run_bench.sh` (`--warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 `fe14902811f5f3cf...` verified identical).

| Implementation | Workload | Median | Min | P95 | ns/op | Peak RSS | Speedup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `node_ref` (同算法 JS 移植基线) | 10k `LwwMap` merge + 100k authority `merge_bytes` checks | 77.204 ms | 64.550 ms | 85.720 ms | 701.86 | 67.75 MiB | 1.00x |
| `pion_native` | 10k `LwwMap` merge + 100k authority `merge_bytes` checks | **14.547 ms** | 13.945 ms | 16.811 ms | **132.25** | **5.77 MiB** | **5.31x** |
