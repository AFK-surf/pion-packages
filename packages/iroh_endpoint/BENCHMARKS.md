# iroh_endpoint benchmarks

## Method

Use the [endpoint runner](bench/bench_compare.py) and its [Pion and Rust drivers](bench/).
The 0.3.7 run used Pion `4dead7c2` release and Rust noq-proto 1.7.0 with fat LTO
on one Linux x86-64 Xeon VM, with one warmup and nine rounds. Each workload
starts on a relay, moves to UDP and sends the named payload in each direction
plus 20,000 datagrams. Rust models migration with a path address change.
Compatibility runs use `poll_output` and borrowed `handle_udp` in place of the
batched output and owned input calls.

Both batched single-path medians led Rust. The multipath run and all three
compatibility runs trailed it. The [0.3.8 transfer report](../../BENCHMARKS.md#ml-kem-768-and-endpoint-benchmarks-crypto_accel-0116-quic-0315-iroh_endpoint-038)
uses a newer benchmark configuration.

<!-- docs:begin:pkg_benchmarks -->

## Current comparable results

No package run has archived per-round raw stdout evidence for a comparable result.

## Latest reported timings

Legacy medians from the last package report. [CSV measurements](../../docs/data/history/iroh_endpoint.csv) include the available timing distributions, throughput, memory and median ratios.

| Workload | Implementation | Wall (ms) | CPU (ms) |
| --- | --- | ---: | ---: |
| endpoint_64m | Pion | 412.091 | — |
| endpoint_64m | Rust | 395.889 | — |
| endpoint_64m | prior Pion | 428.285 | — |
| endpoint_64m_compat | Pion | 603.978 | — |
| endpoint_64m_compat | Rust | 396.423 | — |
| endpoint_64m_compat | prior Pion | 614.617 | — |
| endpoint_single_32m | Pion | 221.333 | — |
| endpoint_single_32m | Rust | 224.383 | — |
| endpoint_single_32m | prior Pion | 224.18 | — |
| endpoint_single_32m_compat | Pion | 301.307 | — |
| endpoint_single_32m_compat | Rust | 222.863 | — |
| endpoint_single_32m_compat | prior Pion | 303.622 | — |
| endpoint_single_64m | Pion | 385.903 | — |
| endpoint_single_64m | Rust | 400.081 | — |
| endpoint_single_64m | prior Pion | 387.44 | — |
| endpoint_single_64m_compat | Pion | 521.439 | — |
| endpoint_single_64m_compat | Rust | 394.009 | — |
| endpoint_single_64m_compat | prior Pion | 527.232 | — |

## History index

[Observation index and source blobs](../../docs/data/history/iroh_endpoint.csv). Legacy reports retain the original methods, comparisons, checks and diagnostics.

| Report | Original lines | Contents | Quality |
| --- | --- | --- | --- |
| <a id="iroh_endpoint-v037"></a>iroh_endpoint 0.3.7 | [L1–71](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/iroh_endpoint/BENCHMARKS.md#L1-L71) | Latest package report, paired transfer timings, compatibility and RC profiles | legacy |
| <a id="iroh_endpoint-v036"></a><a id="separate-allocation-and-reference-count-runs"></a>iroh_endpoint 0.3.6 | [L72–152](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/iroh_endpoint/BENCHMARKS.md#L72-L152) | Batch and immediate drivers, timings, allocation and RC profiles | legacy |
| <a id="iroh_endpoint-035-measurements"></a><a id="what-changed"></a><a id="final-comparison"></a><a id="allocation-and-reference-counts"></a><a id="unchanged-controls"></a>iroh_endpoint 0.3.5 | [L153–263](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/iroh_endpoint/BENCHMARKS.md#L153-L263) | Final comparison, CPU controls and allocation profiles | legacy |
| <a id="component-measurements"></a><a id="caches-on-the-batch-path"></a>iroh_endpoint 0.3.5 components | [L264–317](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/iroh_endpoint/BENCHMARKS.md#L264-L317) | Queue, receive, lookup and cache ablations | legacy |
<!-- docs:end:pkg_benchmarks -->
