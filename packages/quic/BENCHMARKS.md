# QUIC benchmarks

## Method

Use the [package runner](bench/run_bench.sh) and its [Pion, Rust and Go drivers](bench/).
The 0.3.14 report used Pion `4dead7c2` release and Rust noq-proto 1.7.0 with fat
LTO and one codegen unit on a Linux x86-64 Xeon VM. It measured nine rounds after
one warmup and alternated the two Pion builds before the reference each round.
Throughput counts the payload specified by the workload. The Go references
cover packet protection and varints. Rust covers bulk, datagram and handshakes.

The latest package report shows lower medians for all seven workloads against
the prior Pion build. Both bulk cases trail Rust at the median. Go leads on
packet protection and varints. See the [0.3.15 report](../../BENCHMARKS.md#ml-kem-768-and-endpoint-benchmarks-crypto_accel-0116-quic-0315-iroh_endpoint-038)
for the newer endpoint and compiler comparison.

<!-- docs:begin:pkg_benchmarks -->

## Current comparable results

No package run has archived per-round raw stdout evidence for a comparable result.

## Latest reported timings

Legacy medians from the last package report. [CSV measurements](../../docs/data/history/quic.csv) include the available timing distributions, throughput, memory and median ratios.

| Workload | Implementation | Wall (ms) | CPU (ms) |
| --- | --- | ---: | ---: |
| bulk_1200 | Pion | 174.653 | — |
| bulk_1200 | Rust | 174.335 | — |
| bulk_1200 | prior Pion | 176.436 | — |
| bulk_1452 | Pion | 160.69 | — |
| bulk_1452 | Rust | 156.113 | — |
| bulk_1452 | prior Pion | 162.678 | — |
| datagram | Pion | 202.126 | — |
| datagram | Rust | 241.407 | — |
| datagram | prior Pion | 204.533 | — |
| handshake_1000 | Pion | 518.76 | — |
| handshake_1000 | Rust | 632.934 | — |
| handshake_1000 | prior Pion | 521.975 | — |
| handshake_200 | Pion | 106.059 | — |
| handshake_200 | Rust | 129.699 | — |
| handshake_200 | prior Pion | 106.896 | — |
| packets | Go | 296.053 | — |
| packets | Pion | 452.691 | — |
| packets | prior Pion | 454.505 | — |
| varint | Go | 123.927 | — |
| varint | Pion | 200.145 | — |
| varint | prior Pion | 204.31 | — |

## History index

[Observation index and source blobs](../../docs/data/history/quic.csv). Legacy reports retain the original methods, comparisons, checks and diagnostics.

| Report | Original lines | Contents | Quality |
| --- | --- | --- | --- |
| <a id="quic-v0314"></a>QUIC 0.3.14 | [L1–60](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/quic/BENCHMARKS.md#L1-L60) | Latest package report, paired results and allocation profiles | legacy |
| <a id="quic-v0313"></a>QUIC 0.3.13 | [L61–126](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/quic/BENCHMARKS.md#L61-L126) | Timings for transport and controls with paired ratios and profiles | legacy |
| <a id="quic-v0312"></a><a id="timings"></a><a id="allocation-and-reference-counts"></a><a id="selection"></a>QUIC 0.3.12 | [L127–316](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/quic/BENCHMARKS.md#L127-L316) | Timings, allocation and reference counts, selected candidate | legacy |
| <a id="individual-changes"></a><a id="incremental-builds"></a><a id="split-changes"></a><a id="combined-changes"></a><a id="first-nine-round-comparison-and-ring-sizing"></a><a id="first-candidate-nine-rounds"></a><a id="initial-ring-capacity-five-rounds"></a><a id="ring-control"></a>QUIC 0.3.12 ablations | [L317–550](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/quic/BENCHMARKS.md#L317-L550) | Incremental, split, combined and ring-sizing runs | legacy |
| <a id="quic-v0311"></a><a id="what-changed"></a><a id="measurement"></a><a id="timings-1"></a><a id="allocation-and-reference-counts-1"></a><a id="individual-changes-1"></a>QUIC 0.3.11 | [L551–671](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/quic/BENCHMARKS.md#L551-L671) | Timings and allocation profiles, individual header changes | legacy |
<!-- docs:end:pkg_benchmarks -->
