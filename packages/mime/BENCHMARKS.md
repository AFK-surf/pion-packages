# MIME benchmarks

## Method

Use the [package runner](bench/run_bench.sh), the [corpus generator](bench/gen_corpus.py)
and the [original and direct hash recipes](#history-index) when comparing the
parser. Direct hashing avoids the temporary strings used by the original
driver. Reuse the archived dynamic and unregistered inputs for ablations.

The latest report compares `5839904e` and `b97b5921` on a shared Ryzen 7 PRO
8845HS with Pion `7174faf9` release, Rust mime/infer and Go's standard library.
It rotates implementations on CPU 6 after one excluded warmup. Load varied
across groups. Dynamic parsing improved on CPU and still trailed Rust.
The ten-template direct path led Rust. The original ten-template comparison against Rust and the four baseline
guards have intervals that include parity.

<!-- docs:begin:pkg_benchmarks -->

## Current comparable results

No package run has archived per-round raw stdout evidence for a comparable result.

## Latest reported timings

Legacy medians from the last package report. [CSV measurements](../../docs/data/history/mime.csv) include the available timing distributions, throughput, memory and median ratios.

| Workload | Implementation | Wall (ms) | CPU (ms) |
| --- | --- | ---: | ---: |
| Dynamic direct | 0.3.0 | 61.428 | 57.69 |
| Dynamic direct | 0.3.1 | 57.482 | 54.2 |
| Dynamic direct | Go | 121.597 | 113.954 |
| Dynamic direct | Rust | 49.957 | 46.743 |
| Ten direct | 0.3.0 | 26.125 | 24.7 |
| Ten direct | 0.3.1 | 25.724 | 24.469 |
| Ten direct | Go | 83.555 | 75.468 |
| Ten direct | Rust | 29.584 | 27.537 |
| Ten original | 0.3.0 | 29.159 | 27.915 |
| Ten original | 0.3.1 | 28.974 | 27.452 |
| Ten original | Go | 79.042 | 73.144 |
| Ten original | Rust | 28.957 | 27.212 |
| Unregistered direct | 0.3.0 | 49.193 | 47.018 |
| Unregistered direct | Go | 121.729 | 112.71 |
| Unregistered direct | Rust | 39.323 | 36.398 |
| Unregistered direct | candidate | 48.657 | 45.432 |
| headers_full | 0.3.0 | 102.076 | 101.721 |
| headers_full | 0.3.1 | 102.476 | 99.811 |
| headers_full | Go | 141.223 | 138.337 |
| multipart | 0.3.0 | 67.966 | 65.011 |
| multipart | 0.3.1 | 66.766 | 64.591 |
| multipart | Go | 127.581 | 123.434 |
| qp | 0.3.0 | 74.489 | 73.325 |
| qp | 0.3.1 | 72.724 | 71.823 |
| qp | Go | 119.23 | 117.996 |
| sniff | 0.3.0 | 10.386 | 10.063 |
| sniff | 0.3.1 | 10.518 | 10.144 |
| sniff | Rust | 15.763 | 15.423 |

## History index

[Observation index and source blobs](../../docs/data/history/mime.csv). Legacy reports retain the original methods, comparisons, checks and diagnostics.

| Report | Original lines | Contents | Quality |
| --- | --- | --- | --- |
| <a id="mime-030-benchmark-results"></a><a id="paired-speed-ratios"></a><a id="timing-and-memory"></a><a id="allocation-and-cpu-samples"></a><a id="stdout-sha-256"></a>MIME 0.3.0 | [L1–123](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/mime/BENCHMARKS.md#L1-L123) | Original and direct hash measurements, paired intervals and profiles | legacy |
| <a id="mime-030-on-pion-7174faf9--2026-12-16"></a><a id="work-and-inputs"></a><a id="measurement"></a>MIME 0.3.0 compiler control | [L124–175](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/mime/BENCHMARKS.md#L124-L175) | Input recipes and compiler control measurements | legacy |
| <a id="mime-031-general-path-ablation-on-pion-7174faf9--2026-12-16"></a><a id="what-changed"></a><a id="cost-of-the-dynamic-path"></a><a id="reproduction-and-checks"></a><a id="paired-speed-ratios-1"></a><a id="whole-process-measurements"></a><a id="run-checks"></a>MIME 0.3.1 | [L176–298](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/mime/BENCHMARKS.md#L176-L298) | Latest package report, paired intervals, dynamic-path ablations and checks | legacy |
<!-- docs:end:pkg_benchmarks -->
