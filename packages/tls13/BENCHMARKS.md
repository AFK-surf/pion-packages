# TLS 1.3 benchmarks

## Method

Run `CPU=6 ROUNDS=9 sh packages/tls13/bench/run_bench.sh` from the repository root.
The [runner](bench/run_bench.sh) uses one pinned logical CPU and rotating rounds
with one warmup. The 0.6.0 report used a shared Linux x86-64 Ryzen 7 PRO 8845HS
host with Pion `835e38ca` release, rustls 0.23.49 with aws-lc-rs and Go 1.24.4.
Client and server operate in one process, with no session tickets.
Bulk rows perform one handshake then 16,384 writes of a 16 KiB block.

Pion trailed rustls in all five workloads. It led Go in the X25519 ping and
AES-GCM bulk scenarios with Go coverage. The earlier allocation experiment
reported opposite throughput directions across two pinned logical CPUs.
See the [root TLS report](../../BENCHMARKS.md#tls13-v065-running-transcript-hash)
for measurements of later releases.

<!-- docs:begin:pkg_benchmarks -->

## Current comparable results

No package run has archived per-round raw stdout evidence for a comparable result.

## Latest reported timings

Legacy medians from the last package report. [CSV measurements](../../docs/data/history/tls13.csv) include the available timing distributions, throughput, memory and median ratios.

| Workload | Implementation | Wall (ms) | CPU (ms) |
| --- | --- | ---: | ---: |
| 2,000 QUIC v1 TLS handshakes | pion | 491.8 | — |
| 2,000 QUIC v1 TLS handshakes | rustls | 353.3 | — |
| 2,000 handshakes (X25519MLKEM768) | pion | 1224.4 | — |
| 2,000 handshakes (X25519MLKEM768) | rustls | 403.5 | — |
| 2,000 handshakes + 4 B ping (X25519) | go_crypto_tls | 648.6 | — |
| 2,000 handshakes + 4 B ping (X25519) | pion | 468.9 | — |
| 2,000 handshakes + 4 B ping (X25519) | rustls | 308.3 | — |
| 256 MiB, AES-128-GCM | go_crypto_tls | 130 | — |
| 256 MiB, AES-128-GCM | pion | 118.7 | — |
| 256 MiB, AES-128-GCM | rustls | 98.9 | — |
| 256 MiB, ChaCha20-Poly1305 | pion | 348.1 | — |
| 256 MiB, ChaCha20-Poly1305 | rustls | 239.9 | — |

## History index

[Observation index and source blobs](../../docs/data/history/tls13.csv). Legacy reports retain the original methods, comparisons, checks and diagnostics.

| Report | Original lines | Contents | Quality |
| --- | --- | --- | --- |
| <a id="v060-tlsserver-native-kernels-against-rustls"></a>TLS 1.3 0.6.0 | [L1–67](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/tls13/BENCHMARKS.md#L1-L67) | Latest package report, in-memory TLS and QUIC comparison, profiles and prior changes | legacy |
| <a id="history-record-layer-allocation-work-v05x-before-tlsserver"></a>TLS 1.3 0.5.x record layer | [L68–100](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/tls13/BENCHMARKS.md#L68-L100) | Bulk runs with mixed throughput results, allocation and Wasm size | legacy |
<!-- docs:end:pkg_benchmarks -->
