# WireGuard data-plane benchmarks

Baseline `6176f91`, Linux x86_64 on an AMD Ryzen 7 PRO 8845HS, Pion `22eabaa7` native release, and Go 1.26.0. Each comparison pins all implementations to the same logical CPU and runs one warmup and five rotating rounds with `scripts/bench_compare.py`. GNU Time 1.9 records peak RSS. The host was shared.

TransportScratch uses the workload from `scripts/bench_network.sh` with 60,000 in-place seal/open pairs. The supplemental Peer measurement uses the `peer_test.pion` session setup followed by 60,000 `step` Send/Receive pairs, hashing each tag and checking delivery. Throughput counts the payload once for seal and once for open. The Go reference measures the transport workload.

| Workload | Implementation | Median / min / p95 (ms) | ns/op | MB/s | Peak RSS (MiB) | Speed vs baseline |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| TransportScratch, 1,200 B payload | before | 1068.5 / 1014.6 / 1161.4 | 17,809 | 134.76 | 1.90 | 1.00× |
| TransportScratch, 1,200 B payload | after | 967.3 / 918.5 / 1046.9 | 16,122 | 148.86 | 1.87 | 1.10× |
| TransportScratch, 1,200 B payload | go | 71.1 / 67.6 / 76.4 | 1,185 | 2026.01 | 3.89 | 15.03× |
| Peer Send/Receive, 1,200 B IPv4 | before | 1106.7 / 1080.9 / 1171.9 | 18,445 | 130.12 | 2.07 | 1.00× |
| Peer Send/Receive, 1,200 B IPv4 | after | 1032.7 / 959.4 / 1111.3 | 17,212 | 139.44 | 2.23 | 1.07× |

All timed outputs matched byte for byte.

- TransportScratch, 1,200 B payload `12f1eafb7069abe2cc24622246669f95cf06a447b33b569d2b53f000755f56c8`
- Peer Send/Receive, 1,200 B IPv4 `a183680db7fc55998ad48e6c33715e11d2b73c5c1fe080ecb8f2ecb979339689`

The Pion allocation profiler at sample rate 1 recorded zero transport-loop allocations in both versions. For the Peer workload, the numbers include the effect records and copies needed by the event API. A zero-packet run accounts for session setup and output.

| Metric | Before | After | Change |
| --- | ---: | ---: | ---: |
| Heap bytes allocated per TransportScratch pair | 0 | 0 | 0 |
| Heap bytes allocated per Peer event pair | 5,056 | 4,896 | −160 (−3.16%) |
| Release Wasm smoke build | 86,673 B | 85,965 B | −708 B (−0.82%) |
