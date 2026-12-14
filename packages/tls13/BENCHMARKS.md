# TLS 1.3 benchmarks

## v0.6.0: TlsServer, native kernels, against rustls

Run 2026-12-14 with `CPU=6 ROUNDS=9 sh packages/tls13/bench/run_bench.sh` binaries on station
hardware: AMD Ryzen 7 PRO 8845HS, Linux 6.12 x86_64, one pinned logical CPU, shared host (load
average 10–13 during the run). Pion `835e38ca` (`pionc 0.1.0 amd64_sysv, abi pionc-v0.42`)
`--release`; rustls 0.23.49 with aws-lc-rs, rustc 1.100.0 `--release` (thin LTO); Go 1.24.4.
Every implementation runs client and server in one process over memory: Pion `TlsClient` <->
`TlsServer` (and `QuicTlsClient` <-> `QuicTlsServer`), rustls `ClientConnection` <->
`ServerConnection` (`rustls::quic` for QUIC), Go `crypto/tls` over `net.Pipe`. TLS 1.3 only,
Ed25519 leaf pinned by SHA-256 on the client (rustls: a custom verifier checking the pin and
CertificateVerify), no session tickets. Bulk: one handshake, then 16,384 writes of one
16 KiB block client -> server; the checksum reads one byte per KiB so the driver does no
per-byte work. One warmup, nine strictly interleaved rounds, stdout SHA-256 identical across
implementations and rounds (hashes below).

| Workload | Implementation | Median / min / p95 (ms) | ns/op | MB/s | Peak RSS (MiB) | vs rustls |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 2,000 handshakes + 4 B ping (X25519) | `pion` | 468.9 / 446.7 / 491.5 | 234,455 | — | 2.79 | 0.66× |
| 2,000 handshakes + 4 B ping (X25519) | `rustls` | 308.3 / 294.2 / 360.8 | 154,163 | — | 4.61 | 1.00× |
| 2,000 handshakes + 4 B ping (X25519) | `go_crypto_tls` | 648.6 / 613.1 / 697.1 | 324,302 | — | 11.49 | 0.48× |
| 2,000 handshakes (X25519MLKEM768) | `pion` | 1224.4 / 1177.2 / 1318.2 | 612,218 | — | 2.66 | 0.33× |
| 2,000 handshakes (X25519MLKEM768) | `rustls` | 403.5 / 382.5 / 424.0 | 201,769 | — | 4.93 | 1.00× |
| 2,000 QUIC v1 TLS handshakes | `pion` | 491.8 / 427.2 / 649.3 | 245,900 | — | 2.79 | 0.72× |
| 2,000 QUIC v1 TLS handshakes | `rustls` | 353.3 / 301.5 / 435.8 | 176,671 | — | 4.38 | 1.00× |
| 256 MiB, AES-128-GCM | `pion` | 118.7 / 109.1 / 131.0 | — | 2,262 | 2.79 | 0.83× |
| 256 MiB, AES-128-GCM | `rustls` | 98.9 / 95.2 / 106.8 | — | 2,715 | 4.70 | 1.00× |
| 256 MiB, AES-128-GCM | `go_crypto_tls` | 130.0 / 120.6 / 143.9 | — | 2,065 | 6.95 | 0.76× |
| 256 MiB, ChaCha20-Poly1305 | `pion` | 348.1 / 329.4 / 375.5 | — | 771 | 2.84 | 0.69× |
| 256 MiB, ChaCha20-Poly1305 | `rustls` | 239.9 / 224.3 / 246.8 | — | 1,119 | 4.56 | 1.00× |

- `hs` `13a28d4889e7bf818f8c336668ce5ea8d977f2391a67ff9e92f69db48d75474c`
- `hs-hybrid` `13a28d4889e7bf818f8c336668ce5ea8d977f2391a67ff9e92f69db48d75474c`
- `quic-hs` `f522186410e8cdecd91e5866e400a97316f87f18ba1cf958790b0b0674efa9cd`
- `bulk` `a7f9f622281b1d08acebce509cc65c1ab08e04018af0f466e66754ce6229fd6a`
- `bulk-chacha` `a7f9f622281b1d08acebce509cc65c1ab08e04018af0f466e66754ce6229fd6a`

Pion leads Go `crypto/tls` on handshakes (1.38×) and AES-GCM bulk (1.10×) and is behind
rustls on every row.

**Where the time goes** (perf, same host):

- Handshake (X25519): more than half is Curve25519 field arithmetic in `crypto_accel`'s
  portable C (radix 2^51, compiler-scheduled 64x64->128-bit multiplies; aws-lc uses
  hand-written assembly), then SHA-256 and allocations. Both sides of the connection are in the measurement: two key generations,
  two ECDH, one Ed25519 signature and one verification per handshake.
- Hybrid handshake: the extra 378 µs over the X25519 row is ML-KEM-768 key generation,
  encapsulation and decapsulation, which run in pure Pion (`mlkem_core`: Keccak, NTT, base
  multiplication).
- AES-GCM bulk: 86% in the fused seal/open kernels (VAES + VPCLMULQDQ on 256-bit registers,
  bit-reflected GHASH) and one 16 KiB plaintext copy per record on each side.
- ChaCha20-Poly1305 bulk: split between the AVX2 ChaCha20 (8 blocks word-sliced) and the
  scalar two-way Poly1305.

**Changes behind the numbers** (same host, before -> after, same harness except where noted):

| Change | Before | After |
| --- | ---: | ---: |
| Handshake vs rustls (old one-sided responder -> TlsServer, X25519 native) | 0.11× | 0.66× |
| X25519 / Ed25519 sign / Ed25519 verify per op (Pion `crypto` -> `crypto_accel`) | 166 / 184 / 189 µs | 45 / 36 / 48 µs |
| SHA-256 throughput (`crypto` -> `crypto_accel`, SHA-NI) | 268 MB/s | 2,019 MB/s |
| CPUID on every AES key setup (VM exit) | 5% of handshake time | once per process |
| AES-GCM 16 KiB records: 4-block two-pass -> 8-block single pass + VAES | 0.41× rustls | 0.83× rustls |
| Record receive: body copy + `slice` (`rep movsb`) -> in place + `blit_to` | 2 copies/record | 1 copy/record |
| ChaCha20-Poly1305: pure Pion -> AVX2 + two-way Poly1305 | 0.12× rustls | 0.69× rustls |

## History: record layer allocation work (v0.5.x, before TlsServer)

Baseline `6176f91`, Linux x86_64 on an AMD Ryzen 7 PRO 8845HS, Pion `22eabaa7` native release, and Go 1.26.0. Each comparison pins all implementations to the same logical CPU and runs one warmup and five rotating rounds with `scripts/bench_compare.py`. GNU Time 1.9 records peak RSS. The host was shared.

The timing and allocation workloads use `bench/run_bench.sh` binaries built at `b477a89`. The Wasm size includes the subsequent protected-write buffer limit fix. The second bulk run uses a different logical CPU on the same host. For bulk transfers, an operation is one 16 KiB application record sealed and opened. Throughput counts application bytes once.

| Workload | Implementation | Median / min / p95 (ms) | ns/op | MB/s | Peak RSS (MiB) | Speed vs baseline |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 64 MiB records, run 1 | before | 2724.3 / 2688.2 / 3500.9 | 665,103 | 24.63 | 66.34 | 1.00× |
| 64 MiB records, run 1 | after | 2787.2 / 2592.4 / 3362.2 | 680,466 | 24.08 | 66.25 | 0.98× |
| 64 MiB records, run 1 | go | 188.0 / 163.6 / 197.4 | 45,908 | 356.89 | 71.44 | 14.49× |
| 64 MiB records, run 2 | before | 3299.6 / 2648.4 / 3329.6 | 805,568 | 20.34 | 66.22 | 1.00× |
| 64 MiB records, run 2 | after | 2982.7 / 2360.5 / 3153.2 | 728,197 | 22.50 | 66.26 | 1.11× |
| 64 MiB records, run 2 | go | 188.3 / 142.5 / 213.3 | 45,980 | 356.33 | 71.32 | 17.52× |
| Full handshake and 4 B ping | before | 3687.7 / 3481.5 / 3918.2 | 1,843,849 | — | 2.42 | 1.00× |
| Full handshake and 4 B ping | after | 3635.9 / 3232.3 / 3894.7 | 1,817,960 | — | 2.35 | 1.01× |
| Full handshake and 4 B ping | go | 848.6 / 807.3 / 1024.7 | 424,311 | — | 12.01 | 4.35× |

All timed outputs matched byte for byte.

- 64 MiB records, run 1 `a2312e61a71c3b9755362a242f629e65db93d89d20de822434d4fa0742903a34`
- Full handshake and 4 B ping `a08ad42c5e9d8b34ba39e73b1917714fc71e7b50fc0bdc6771cd35b6df1451ed`

The two bulk comparisons measured −2.3% and +10.6% throughput. Their sample ranges overlap and the two runs disagree on direction. The allocation profiles show a reduction. The timing runs do not establish a stable throughput gain. A separate CPU profile attributed 31% of samples to the constant-time AES S-box and 25% to the GHASH multiply and block update.

The Pion allocation profiler at sample rate 1 measured the 64 MiB transfer and subtracted a zero-payload run and the 64 MiB input allocation. The result includes the benchmark driver and both seal and open operations.

| Metric | Before | After | Change |
| --- | ---: | ---: | ---: |
| Managed bytes allocated per application record | 3,232 | 1,664 | −48.5% |
| Backing bytes allocated per application record | 166,946 | 82,650 | −50.5% |
| Total heap bytes allocated per application record | 170,178 | 84,314 | −50.5% |
| Release Wasm smoke build | 102,572 B | 103,972 B | +1,400 B (+1.36%) |
