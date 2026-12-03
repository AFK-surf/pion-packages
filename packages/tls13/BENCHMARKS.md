# TLS 1.3 record and handshake benchmarks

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
