# Email benchmarks

## Method

Build the [Pion, Go and Rust drivers](bench/) with the [package runner](bench/run_bench.sh).
W1 parses 250 MIME messages 20 times against Rust mail-parser. W2 parses 100,000
address lists and dates against Go net/mail. W3 builds, signs and verifies
2,000 emails. Compare reused-key and per-message seed drivers separately.
The W3 checksum covers canonical message outcomes. Signed headers may differ.
The isolated sign, verify and build controls use separate workloads.

The latest package report used Linux x86-64, a shared Ryzen 7 PRO 8845HS host
pinned to CPU 6 and Pion `7174faf9` release. The rotating protocol discarded one
warmup and measured 30 rounds. Wall and CPU timings include process startup.
Its paired intervals favor reused-key W3 against Go. The seed path and isolated
sign and verify comparisons trail Go. The archived profile separates build and
DKIM overhead from the signature operations.

<!-- docs:begin:pkg_benchmarks -->

## Current comparable results

No package run has archived per-round raw stdout evidence for a comparable result.

## Latest reported timings

Legacy medians from the last package report. [CSV measurements](../../docs/data/history/email.csv) include the available timing distributions, throughput, memory and median ratios.

| Workload | Implementation | Wall (ms) | CPU (ms) |
| --- | --- | ---: | ---: |
| W1 | Rust | 50.395 | 44.541 |
| W1 | base | 41.305 | 38.098 |
| W1 | new | 39.821 | 37.222 |
| W2 | Go | 847.467 | 786.828 |
| W2 | base | 130.989 | 120.971 |
| W2 | new | 130.388 | 123.397 |
| W3 | Go | 368.37 | 348.483 |
| W3 | base | 403.831 | 359.085 |
| W3 | baseSeed | 456.938 | 436.851 |
| W3 | cryptoOnly | 329.119 | 296.18 |
| W3 | new | 323.743 | 301.603 |
| W3 | newSeed | 395.842 | 359.283 |
| build | Go | 12.297 | 10.409 |
| build | base | 9.491 | 8.024 |
| build | new | 9.949 | 8.084 |
| sign | Go | 62.469 | 58.615 |
| sign | base | 89.17 | 86.627 |
| sign | new | 79.677 | 76.758 |
| verify | Go | 133.784 | 124.892 |
| verify | base | 220.994 | 210.323 |
| verify | new | 179.485 | 168.562 |

## History index

[Observation index and source blobs](../../docs/data/history/email.csv). Legacy reports retain the original methods, comparisons, checks and diagnostics.

| Report | Original lines | Contents | Quality |
| --- | --- | --- | --- |
| <a id="email-018-with-crypto-087"></a><a id="measurement"></a><a id="stdout-sha-256"></a><a id="in-process-stage-breakdown"></a><a id="allocation-code-generation-and-checks"></a>Email 0.1.8 / crypto 0.8.7 | [L1–94](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/email/BENCHMARKS.md#L1-L94) | Latest package report, paired results, stage timings and allocation profiles | legacy |
| <a id="email-016-with-crypto-086"></a><a id="work-and-measurement"></a><a id="paired-comparisons"></a><a id="distributions"></a><a id="output-checks"></a><a id="cost-breakdown"></a>Email 0.1.6 / crypto 0.8.6 | [L95–189](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/email/BENCHMARKS.md#L95-L189) | Prior reference comparisons, seed and reused-key modes, distributions and profiles | legacy |
| <a id="dkim-with-crypto-086"></a><a id="protocol"></a><a id="paired-results"></a><a id="distribution"></a><a id="stdout-sha-256-1"></a><a id="remaining-cost"></a>DKIM / crypto 0.8.6 | [L190–255](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/email/BENCHMARKS.md#L190-L255) | Isolated signing and verification, DKIM timings and profiles | legacy |
| <a id="w3-on-pion-7174faf9"></a>Email 0.1.6 compiler comparison | [L256–260](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/email/BENCHMARKS.md#L256-L260) | Fixed-driver compiler control and paired interval | legacy |
<!-- docs:end:pkg_benchmarks -->
