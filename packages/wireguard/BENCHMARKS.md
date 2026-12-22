# WireGuard benchmarks

## Method

Start with the [network runner](../../scripts/bench_network.sh) and
[WireGuard benchmark drivers](bench/). The transport case sends and opens
60,000 1,200-byte payloads in place. The supplemental peer case uses the
`peer_test.pion` session setup and counts 60,000 Send/Receive pairs. Throughput
counts bytes once in each direction. Go covers the transport workload.

The reported runs used Linux x86-64, a shared AMD Ryzen 7 PRO 8845HS host,
Pion `22eabaa7` native release and Go 1.26.0. Each group used a common pinned
logical CPU, one warmup and five rotating rounds. The scratch implementation
improved both medians relative to the older Pion build. Go led the transport
comparison. The transport loop reported zero allocations in both versions.

<!-- docs:begin:pkg_benchmarks -->

## Current comparable results

No package run has archived per-round raw stdout evidence for a comparable result.

## Latest reported timings

Legacy medians from the last package report. [CSV measurements](../../docs/data/history/wireguard.csv) include the available timing distributions, throughput, memory and median ratios.

| Workload | Implementation | Wall (ms) | CPU (ms) |
| --- | --- | ---: | ---: |
| Peer Send/Receive, 1,200 B IPv4 | after | 1032.7 | — |
| Peer Send/Receive, 1,200 B IPv4 | before | 1106.7 | — |
| TransportScratch, 1,200 B payload | after | 967.3 | — |
| TransportScratch, 1,200 B payload | before | 1068.5 | — |
| TransportScratch, 1,200 B payload | go | 71.1 | — |

## History index

[Observation index and source blobs](../../docs/data/history/wireguard.csv). Legacy reports retain the original methods, comparisons, checks and diagnostics.

| Report | Original lines | Contents | Quality |
| --- | --- | --- | --- |
| <a id="wireguard-data-plane-benchmarks"></a>WireGuard scratch and peer events | [L1–26](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/wireguard/BENCHMARKS.md#L1-L26) | Latest package report, transport and peer timings, allocation and Wasm size | legacy |
<!-- docs:end:pkg_benchmarks -->
