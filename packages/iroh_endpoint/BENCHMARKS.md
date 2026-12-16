# iroh_endpoint v0.3.7

A is `22414992` and B combines quic 0.3.14 with iroh_endpoint 0.3.7.
Both used Pion `4dead7c2` in release mode on one 12-vCPU Linux x86-64
Xeon. The driver used `scripts/bench_compare.py` with one warmup and
nine rounds, alternating A/B and B/A before the reference in each round.
All stdout SHA-256 hashes matched. The tables give hash prefixes.
Rust uses noq-proto 1.7.0, fat LTO and one codegen unit.
Each transfer starts on a relay, moves to UDP and sends the named MiB
in each direction plus 20,000 datagrams of 1000 bytes. Rust models
migration with an address change on one path. Pion enables multipath
except in the single-path rows. Compatibility runs substitute
`poll_output` and borrowed `handle_udp` for `drain_outputs` and
`ingest_udp_owned` with a receive batch flush.

Times are median / minimum / p95 in ms. Δ compares B with A.
Ref/B divides median times. Rates are MB/s except for handshakes
and varints (ns/op). Peak RSS is in MB.

| Workload | A ms | B ms | Δ ms (%) | Ref ms | Ref/B | Rate A/B/Ref | RSS A/B/Ref | SHA-256 |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| endpoint_64m | 428.285 / 423.656 / 433.120 | 412.091 / 406.683 / 429.616 | -16.195 (-3.78%) | 395.889 / 391.297 / 405.010 | 0.96068× | 360.08 / 374.23 / 389.55 | 6.18 / 6.07 / 16.36 | `e93724d73284` |
| endpoint_64m_compat | 614.617 / 611.046 / 620.542 | 603.978 / 600.730 / 609.576 | -10.639 (-1.73%) | 396.423 / 391.303 / 410.709 | 0.65635× | 250.92 / 255.34 / 389.02 | 5.73 / 5.73 / 16.71 | `e93724d73284` |
| endpoint_single_32m | 224.180 / 220.592 / 229.418 | 221.333 / 218.743 / 226.472 | -2.847 (-1.27%) | 224.383 / 221.800 / 227.734 | 1.01378× | 388.57 / 393.56 / 388.21 | 6.02 / 5.98 / 16.25 | `c363c976489e` |
| endpoint_single_32m_compat | 303.622 / 300.619 / 307.487 | 301.307 / 299.276 / 302.302 | -2.315 (-0.76%) | 222.863 / 219.528 / 226.006 | 0.73965× | 286.90 / 289.10 / 390.86 | 6.00 / 5.95 / 16.21 | `c363c976489e` |
| endpoint_single_64m | 387.440 / 382.510 / 400.663 | 385.903 / 382.216 / 392.826 | -1.536 (-0.40%) | 400.081 / 389.261 / 402.715 | 1.03674× | 398.04 / 399.63 / 385.47 | 5.98 / 6.11 / 16.54 | `e93724d73284` |
| endpoint_single_64m_compat | 527.232 / 523.420 / 530.611 | 521.439 / 518.994 / 542.965 | -5.794 (-1.10%) | 394.009 / 389.868 / 397.480 | 0.75562× | 292.50 / 295.75 / 391.41 | 5.90 / 5.90 / 16.55 | `e93724d73284` |

All six median times fell. The 64 MiB multipath transfer still took
16.202 ms longer than the single-path Rust reference. Both batched
single-path medians beat Rust. All three compatibility runs trailed it.
Peak RSS rose from 5.98 to 6.11 MB on the batched single-path 64 MiB run.

The paired ratios below use the median, minimum and p95 of nine
individual ratios. Wins count rounds in which B finished before A.

| Workload | Wins | Paired A/B | Paired Ref/B |
|---|---:|---:|---:|
| endpoint_64m | 8/9 | 1.03789 [0.97502, 1.05094] | 0.95684 [0.90713, 0.98362] |
| endpoint_64m_compat | 9/9 | 1.01496 [1.00926, 1.03185] | 0.65946 [0.63977, 0.67920] |
| endpoint_single_32m | 7/9 | 1.01225 [0.98033, 1.03672] | 1.01198 [0.98097, 1.03576] |
| endpoint_single_32m_compat | 7/9 | 1.00789 [0.99625, 1.01915] | 0.73965 [0.72569, 0.75119] |
| endpoint_single_64m | 4/9 | 0.99996 [0.97369, 1.04330] | 1.02269 [0.99088, 1.05295] |
| endpoint_single_64m_compat | 7/9 | 1.01174 [0.95249, 1.01956] | 0.75285 [0.72032, 0.75877] |

Separate release builds with profiling enabled ran each case once in
mode 2 and once in mode 4. Counts cover the entire process. RC sums
increments and decrements. All stdout hashes matched the timing runs.

| Workload | Allocations A → B (Δ) | Managed bytes A → B (Δ) | RC A → B (Δ) |
|---|---:|---:|---:|
|endpoint_64m|1089615 → 1089615 (+0, +0.00%)|69359000 → 69359000 (+0, +0.00%)|18361524 → 16210102 (-2151422, -11.72%)|
|endpoint_64m_compat|2065878 → 2065878 (+0, +0.00%)|124003680 → 124003680 (+0, +0.00%)|29152941 → 27633573 (-1519368, -5.21%)|
|endpoint_single_32m|682702 → 682702 (+0, +0.00%)|46209184 → 46209184 (+0, +0.00%)|9757231 → 9088075 (-669156, -6.86%)|
|endpoint_single_32m_compat|1188670 → 1188670 (+0, +0.00%)|73223528 → 73223528 (+0, +0.00%)|15069769 → 14188721 (-881048, -5.85%)|
|endpoint_single_64m|1132686 → 1132686 (+0, +0.00%)|75568400 → 75568400 (+0, +0.00%)|16807679 → 15670119 (-1137560, -6.77%)|
|endpoint_single_64m_compat|2053960 → 2053960 (+0, +0.00%)|126012184 → 126012184 (+0, +0.00%)|26159467 → 24636627 (-1522840, -5.82%)|

The 64 MiB multipath run kept allocation counts and managed bytes
unchanged. The following RC counts use the compiler's per-site map.

| Function | A | B | Δ |
|---|---:|---:|---:|
| `primary_path` | 426831 | 1599 | -425232 (-99.63%) |
| `mp_report_primary` | 142279 | 535 | -141744 (-99.62%) |
| `mp_after_events` | 63277 | 478 | -62799 (-99.24%) |
| `flush_path` | 993904 | 165634 | -828270 (-83.34%) |
| `receive_on` | 837157 | 522343 | -314814 (-37.61%) |
| `receive_packet` | 278121 | 278121 | +0 (+0.00%) |
| `mp_own` | 148196 | 148196 | +0 (+0.00%) |

# iroh_endpoint v0.3.6

A is `bb612e91` (quic 0.3.12 and iroh_endpoint 0.3.5). B uses quic 0.3.13
and iroh_endpoint 0.3.6. All binaries ran on CPU 0 of one Linux x86-64
VM with 12 Intel Xeon 2.20 GHz vCPUs. The cgroup throttle counter stayed
at zero. Pion used `d73fd5ed` in release mode. Rust used 1.100.1, locked
noq-proto 1.7.0, fat LTO and one codegen unit.

The repository benchmark driver ran one warmup and nine measured rounds.
Only the run order changed. A and B alternated first relative to each other,
with the reference rotating through all three positions. Every implementation
and round for each workload produced identical stdout. Ratios divide elapsed
times. A ratio above one favors the denominator. Paired ratios use the median
of same-round quotients. P95 uses linear interpolation. MB and MB/s use
decimal units. RSS is the largest measured resident set.

The transfer sends 32 or 64 MiB each way plus 20,000 datagrams of
1,000 bytes. Pion establishes a relay connection and migrates to UDP.
The default keeps multipath enabled. The single-path variant disables it.
Rust uses one path and models migration by changing the address.
The batch driver uses `drain_outputs`, `ingest_udp_owned` and `flush`.
The compatibility driver uses `poll_output` and borrowed `handle_udp` on
both revisions. Each driver has a separate Rust measurement. Rates are MB/s.

| Workload | Build | Median / min / P95 ms | Rate | Peak RSS MB | Δ ms from A | Ref / build | Paired ref / build [min, P95] | Paired A / build [min, P95] |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| endpoint_64m | A | 443.645 / 438.888 / 448.878 | 347.62 | 6.177 | +0.000 (+0.00%) | 0.87870 | 0.88017 [0.86291, 0.90316] | 1.00000 [1.00000, 1.00000] |
| endpoint_64m | B | 425.513 / 421.621 / 427.660 | 362.43 | 6.181 | -18.132 (-4.09%) | 0.91614 | 0.91622 [0.89761, 0.95486] | 1.04095 [1.03804, 1.05745] |
| endpoint_64m | Rust | 389.829 / 382.824 / 404.981 | 395.60 | 16.278 | -53.816 (-12.13%) | 1.00000 | 1.00000 [1.00000, 1.00000] | 1.13614 [1.10273, 1.15161] |
| endpoint_64m_compat | A | 627.667 / 623.041 / 635.225 | 245.70 | 5.849 | +0.000 (+0.00%) | 0.61238 | 0.61434 [0.60412, 0.62132] | 1.00000 [1.00000, 1.00000] |
| endpoint_64m_compat | B | 613.137 / 607.776 / 616.676 | 251.52 | 5.857 | -14.530 (-2.31%) | 0.62689 | 0.62870 [0.62214, 0.63628] | 1.02306 [1.01762, 1.03267] |
| endpoint_64m_compat | Rust | 384.371 / 382.762 / 388.663 | 401.22 | 16.286 | -243.296 (-38.76%) | 1.00000 | 1.00000 [1.00000, 1.00000] | 1.62775 [1.60548, 1.65415] |
| endpoint_single_32m | A | 230.867 / 229.263 / 232.483 | 377.31 | 6.128 | +0.000 (+0.00%) | 0.95929 | 0.95379 [0.94334, 0.98142] | 1.00000 [1.00000, 1.00000] |
| endpoint_single_32m | B | 222.677 / 221.197 / 223.991 | 391.19 | 6.119 | -8.191 (-3.55%) | 0.99458 | 0.99659 [0.97871, 1.01638] | 1.03750 [1.02699, 1.04430] |
| endpoint_single_32m | Rust | 221.470 / 216.488 / 226.602 | 393.32 | 15.876 | -9.398 (-4.07%) | 1.00000 | 1.00000 [1.00000, 1.00000] | 1.04845 [1.01789, 1.05898] |
| endpoint_single_32m_compat | A | 307.264 / 305.738 / 311.009 | 283.50 | 5.894 | +0.000 (+0.00%) | 0.71477 | 0.71268 [0.70704, 0.72523] | 1.00000 [1.00000, 1.00000] |
| endpoint_single_32m_compat | B | 302.949 / 301.605 / 306.250 | 287.54 | 5.898 | -4.315 (-1.40%) | 0.72495 | 0.72374 [0.70922, 0.73898] | 1.01659 [0.99516, 1.02877] |
| endpoint_single_32m_compat | Rust | 219.623 / 217.329 / 224.345 | 396.63 | 16.314 | -87.642 (-28.52%) | 1.00000 | 1.00000 [1.00000, 1.00000] | 1.40316 [1.36794, 1.41413] |
| endpoint_single_64m | A | 403.473 / 397.820 / 405.571 | 382.23 | 6.087 | +0.000 (+0.00%) | 0.96831 | 0.96742 [0.95785, 0.98722] | 1.00000 [1.00000, 1.00000] |
| endpoint_single_64m | B | 387.426 / 384.231 / 388.488 | 398.06 | 6.107 | -16.048 (-3.98%) | 1.00842 | 1.01335 [1.00112, 1.02450] | 1.04223 [1.03484, 1.04855] |
| endpoint_single_64m | Rust | 390.689 / 388.032 / 394.318 | 394.73 | 16.437 | -12.784 (-3.17%) | 1.00000 | 1.00000 [1.00000, 1.00000] | 1.03368 [1.00849, 1.04296] |
| endpoint_single_64m_compat | A | 535.997 / 533.552 / 542.283 | 287.72 | 5.894 | +0.000 (+0.00%) | 0.72237 | 0.71966 [0.71521, 0.72920] | 1.00000 [1.00000, 1.00000] |
| endpoint_single_64m_compat | B | 527.492 / 523.276 / 532.571 | 292.36 | 5.898 | -8.506 (-1.59%) | 0.73402 | 0.73523 [0.71992, 0.74526] | 1.01877 [1.00431, 1.02470] |
| endpoint_single_64m_compat | Rust | 387.190 / 382.017 / 394.853 | 398.30 | 16.519 | -148.807 (-27.76%) | 1.00000 | 1.00000 [1.00000, 1.00000] | 1.38955 [1.37056, 1.39693] |

| Workload | stdout SHA-256 |
|---|---|
| endpoint_64m | `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48` |
| endpoint_64m_compat | `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48` |
| endpoint_single_32m | `c363c976489e19b660185ecec30c5697a703d7528a23d702e5d0a1f2e3f14e8b` |
| endpoint_single_32m_compat | `c363c976489e19b660185ecec30c5697a703d7528a23d702e5d0a1f2e3f14e8b` |
| endpoint_single_64m | `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48` |
| endpoint_single_64m_compat | `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48` |

Single-path 64 MiB finished ahead of Rust in nine of nine rounds.
The median time difference was 3.264 ms. Single-path 32 MiB finished
ahead in four of nine rounds. Multipath 64 MiB finished behind Rust in
all nine rounds. The immediate driver improved on A in all three medians.

## Separate allocation and reference count runs

The instrumented release binary ran once per mode and workload, with
PION_PROF_MODES set to 2 or 4. All profile outputs matched the timing
runs. RC counts sum increments and decrements. The engine fields are
immutable, and the three packet functions have zero attributed RC operations.

| Workload | Metric | A | B | Change |
|---|---|---:|---:|---:|
| endpoint_64m | Managed bytes | 94,826,352 | 69,358,992 | -25,467,360 (-26.86%) |
| endpoint_64m | Allocations | 1,594,372 | 1,089,615 | -504,757 (-31.66%) |
| endpoint_64m | RC inc + dec | 20,306,223 | 18,687,306 | -1,618,917 (-7.97%) |
| endpoint_64m | mask_ok RC | 558,124 | 0 | -558,124 (-100.00%) |
| endpoint_64m | open_fast RC | 279,054 | 0 | -279,054 (-100.00%) |
| endpoint_64m | seal_in_place RC | 279,070 | 0 | -279,070 (-100.00%) |
| endpoint_single_64m | Managed bytes | 100,679,224 | 75,568,392 | -25,110,832 (-24.94%) |
| endpoint_single_64m | Allocations | 1,630,895 | 1,132,686 | -498,209 (-30.55%) |
| endpoint_single_64m | RC inc + dec | 18,720,842 | 17,108,049 | -1,612,793 (-8.61%) |
| endpoint_single_64m | mask_ok RC | 551,678 | 0 | -551,678 (-100.00%) |
| endpoint_single_64m | open_fast RC | 275,838 | 0 | -275,838 (-100.00%) |
| endpoint_single_64m | seal_in_place RC | 275,840 | 0 | -275,840 (-100.00%) |

# iroh_endpoint 0.3.5 measurements

## What changed

The benchmark transfers the output array with `drain_outputs()`, gives each UDP
packet to `ingest_udp_owned` and calls `flush` once per nonempty UDP batch.
The previous driver calls `poll_output` and `handle_udp_owned` once per packet.
The new receive path remembers the last live client CID. Server events reuse the
connection for consecutive data, writable and transmit events on the same handle.
Existing immediate UDP entry points retain their dispatch code.

## Method

The two component comparisons ran on one Linux x86_64 Intel Xeon 2.20 GHz
VM. The final comparison ran on another VM with the same CPU model. Both
had 12 logical CPUs. Each timing run pinned every release binary to CPU 0. Pion uses compiler `aaef0a1c` and
`quic` 0.3.11. A is `9b9d840c` (0.3.4). B_compat uses the new library with
the unchanged A driver. B_batch uses both new APIs. The Rust reference uses
rustc 1.100.0, locked `noq-proto` 1.7.0, fat LTO and one codegen unit.
Pion uses an in-memory relay and Disco. Rust models migration by changing
the client address seen by the server. Both transfer the named stream size
in each direction and send 20,000 datagrams of 1,000 bytes after migration.
Only the Pion multipath workload maintains a validated relay backup. Compare
single-path results for equivalent path management.

The timing tables use `scripts/bench_compare.py` with one warmup per build. All stdout
digests matched within each workload. Time ratios divide each row by the first
build for that workload. Paired ratios divide samples from the same round before
taking the median, minimum and linearly interpolated p95. Lower time ratios
are better. MB is decimal. Transfer rates include both streams and datagrams.
Demux reports ns per packet over 20 million packets and mesh reports ns per
round over 2,000 rounds. RSS is the largest measured process peak.

## Final comparison

Nine measured rounds alternate table order and reverse table order. The temporary
runner changes only the measured order from cyclic rotation to forward/reverse.
The two demux workloads and mesh compare the old and new Pion binaries.
Batching decreased median transfer time by 24.47–24.88% against A. The
unchanged driver also ran 0.32–1.06% faster by median. Rust remained faster
on all three transfers. On the 64 MiB workloads, batching cut RC operations
by 35.30% and 34.15%. Multipath backing allocations fell by 62,400 while
their cumulative size grew by 0.454 MB (0.10%).

| Transfer | B_compat vs A | B_batch vs A | B_batch vs Rust | B_batch / Rust time | Paired median [min, p95] |
|---|---:|---:|---:|---:|---:|
| `endpoint_64m` | -0.52% | -24.88% | +69.55 ms (+17.76%) | 1.1776 | 1.1776 [1.1631, 1.2005] |
| `endpoint_single_64m` | -0.32% | -24.47% | +19.33 ms (+4.88%) | 1.0488 | 1.0533 [1.0267, 1.0665] |
| `endpoint_single_32m` | -1.06% | -24.52% | +17.06 ms (+7.75%) | 1.0775 | 1.0779 [1.0479, 1.0842] |

| Workload | Build | Median / min / p95 ms | Δ ms (%) | Median ratio | Paired median [min, p95] | MB/s or ns/op | Peak RSS MB |
|---|---|---:|---:|---:|---:|---:|---:|
| `demux` | A | 219.22 / 217.59 / 221.68 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 10.961 | 6.029 |
| `demux` | B_batch | 216.61 / 215.40 / 221.00 | -2.61 (-1.19%) | 0.9881 | 0.9899 [0.9843, 1.0003] | 10.831 | 6.029 |
| `demux_slab` | A | 231.62 / 231.29 / 232.06 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 11.581 | 8.126 |
| `demux_slab` | B_batch | 211.25 / 211.12 / 211.53 | -20.37 (-8.80%) | 0.9120 | 0.9128 [0.9101, 0.9145] | 10.562 | 8.126 |
| `endpoint_64m` | A | 613.89 / 610.54 / 617.05 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 251.216 | 6.480 |
| `endpoint_64m` | B_compat | 610.69 / 606.78 / 620.64 | -3.20 (-0.52%) | 0.9948 | 0.9924 [0.9888, 1.0107] | 252.532 | 6.500 |
| `endpoint_64m` | B_batch | 461.18 / 455.28 / 470.14 | -152.71 (-24.88%) | 0.7512 | 0.7490 [0.7445, 0.7673] | 334.402 | 6.050 |
| `endpoint_64m` | Rust | 391.62 / 388.73 / 393.97 | -222.26 (-36.21%) | 0.6379 | 0.6371 [0.6315, 0.6419] | 393.791 | 16.179 |
| `endpoint_single_32m` | A | 314.10 / 310.45 / 315.42 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 277.331 | 6.038 |
| `endpoint_single_32m` | B_compat | 310.76 / 308.40 / 313.99 | -3.34 (-1.06%) | 0.9894 | 0.9913 [0.9821, 1.0009] | 280.311 | 6.038 |
| `endpoint_single_32m` | B_batch | 237.09 / 235.21 / 238.85 | -77.01 (-24.52%) | 0.7548 | 0.7567 [0.7488, 0.7637] | 367.407 | 5.976 |
| `endpoint_single_32m` | Rust | 220.03 / 217.19 / 224.70 | -94.07 (-29.95%) | 0.7005 | 0.7011 [0.6915, 0.7192] | 395.896 | 16.114 |
| `endpoint_single_64m` | A | 549.99 / 544.42 / 554.64 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 280.400 | 6.038 |
| `endpoint_single_64m` | B_compat | 548.22 / 542.46 / 552.59 | -1.77 (-0.32%) | 0.9968 | 0.9937 [0.9863, 1.0069] | 281.304 | 6.038 |
| `endpoint_single_64m` | B_batch | 415.41 / 412.16 / 421.69 | -134.58 (-24.47%) | 0.7553 | 0.7569 [0.7459, 0.7655] | 371.242 | 5.976 |
| `endpoint_single_64m` | Rust | 396.08 / 390.45 / 405.85 | -153.91 (-27.98%) | 0.7202 | 0.7158 [0.7101, 0.7387] | 389.355 | 16.470 |
| `mesh` | A | 368.99 / 363.58 / 370.43 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 184493.738 | 5.374 |
| `mesh` | B_batch | 367.58 / 363.74 / 369.65 | -1.41 (-0.38%) | 0.9962 | 0.9942 [0.9844, 1.0078] | 183790.498 | 5.374 |

- `demux` · `805c399d373c82b0b0c6a8b6b099d024df60be8518e40d15e7ef777687cada23`
- `demux_slab` · `805c399d373c82b0b0c6a8b6b099d024df60be8518e40d15e7ef777687cada23`
- `endpoint_64m` · `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48`
- `endpoint_single_32m` · `c363c976489e19b660185ecec30c5697a703d7528a23d702e5d0a1f2e3f14e8b`
- `endpoint_single_64m` · `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48`
- `mesh` · `a7f03f53ed04a7041c12b1f27fefd441cb9ec2e86a18b7881662b31e51963b61`

### Allocation and reference counts

Separate whole-process builds use `--profile=alloc` with `PION_PROF_MODES=2`
and `--profile=rc` with `PION_PROF_MODES=4`. Both unset `PION_RT_LIB`.
Backing and managed MB count cumulative bytes divided by 1,000,000.
RC operations sum increments, decrements and destructions. Changes use A
as the reference. Each stream is 64 MiB.

| Workload | Build | Backing MB | Backing allocations | Managed objects | Managed MB | RC operations |
|---|---|---:|---:|---:|---:|---:|
| multipath | A | 458.763127 | 363,988 | 2,478,077 | 148.112600 | 35,387,679 |
| multipath | B_compat | 458.763127 (+0.000000, +0.0000%) | 363,988 (+0, +0.0000%) | 2,478,075 (-2, -0.0001%) | 148.112648 (+0.000048, +0.0000%) | 34,212,589 (-1,175,090, -3.3206%) |
| multipath | B_batch | 459.216895 (+0.453768, +0.0989%) | 301,588 (-62,400, -17.1434%) | 1,964,650 (-513,427, -20.7188%) | 120.717536 (-27.395064, -18.4961%) | 22,896,439 (-12,491,240, -35.2983%) |
| single | A | 458.502583 | 354,149 | 2,494,505 | 151.319816 | 32,191,347 |
| single | B_compat | 458.502583 (+0.000000, +0.0000%) | 354,149 (+0, +0.0000%) | 2,494,503 (-2, -0.0001%) | 151.319864 (+0.000048, +0.0000%) | 31,019,483 (-1,171,864, -3.6403%) |
| single | B_batch | 458.203329 (-0.299254, -0.0653%) | 295,492 (-58,657, -16.5628%) | 2,000,666 (-493,839, -19.7971%) | 126.525400 (-24.794416, -16.3854%) | 21,197,975 (-10,993,372, -34.1501%) |

### Unchanged controls

Disassembly of A and B_batch agrees for the functions below after removing
instruction addresses, replacing branch targets with symbols and offsets,
normalizing RIP-relative displacements and removing trailing alignment padding.
Entry addresses changed. These data do not establish the cause of any timing
difference. The control rows above include all measured samples.

| Function | A entry | B_batch entry | Instructions | Normalized SHA-256 |
|---|---:|---:|---:|---|
| `classify` | 0xccd89 | 0xccb99 | 92 | `4fa2973c0ac55a4bdc67ab3ff5c398add546e6e9c71401962769ceb55beb2526` |
| `classify_batch` | 0xcceb0 | 0xcccc0 | 366 | `f0ce5ff69446a4a82cb8114d19a1cfded636f195a42bdb2b33ad1e26beb16f7e` |
| `bench_demux` | 0xe6320 | 0xe63d0 | 231 | `fcd913d16485f38b6a67bb41df1f951e6c2190ad3ef0dfc365ed80bd06e59a2a` |
| `bench_demux_slab` | 0xe6690 | 0xe6740 | 639 | `26999f4c0170986a18ef17d1fa76d711a198777f7361e327717b6d3f85f02ec0` |
| `bench_mesh` | 0xe9090 | 0xe91c0 | 1394 | `bdc19ad169eb79b759e8b8c1f8b83264f89ec44e09b19c6b74fb16b7f67f2a59` |

## Component measurements

Each comparison uses five measured rounds with cyclic rotation. T1 changes
the queue and drains outputs in bulk. T2 batches UDP input while polling outputs
one at a time. T3 tests the server event cache and client CID cache with
immediate owned receive, without T1 or T2. D combines T1 and T2. The two B
rows include all three changes. In the shipped code the client cache is confined
to the new batch path so immediate UDP callers keep their original lookup.

T1 cut median time by 1.26% and 1.27% on the multipath and single-path workloads.
T2 provided the largest standalone gain. T3 alone raised the medians by 0.47%
and 0.89%. Adding the caches to D reduced both medians, so a second comparison
separates their contributions on the batch path.

| Workload | Build | Median / min / p95 ms | Δ ms (%) | Median ratio | Paired median [min, p95] | MB/s or ns/op | Peak RSS MB |
|---|---|---:|---:|---:|---:|---:|---:|
| `endpoint_64m` | A | 610.95 / 606.52 / 621.34 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 252.422 | 6.480 |
| `endpoint_64m` | T1 | 603.23 / 597.55 / 606.64 | -7.72 (-1.26%) | 0.9874 | 0.9823 [0.9600, 0.9981] | 255.653 | 6.517 |
| `endpoint_64m` | T2 | 457.96 / 454.25 / 464.24 | -152.99 (-25.04%) | 0.7496 | 0.7439 [0.7308, 0.7643] | 336.748 | 6.046 |
| `endpoint_64m` | T3 | 613.85 / 608.82 / 618.85 | +2.90 (+0.47%) | 1.0047 | 1.0019 [0.9913, 1.0104] | 251.229 | 6.476 |
| `endpoint_64m` | B_compat | 609.60 / 602.66 / 610.64 | -1.36 (-0.22%) | 0.9978 | 0.9925 [0.9813, 0.9969] | 252.984 | 6.476 |
| `endpoint_64m` | B_batch | 454.10 / 453.08 / 459.66 | -156.85 (-25.67%) | 0.7433 | 0.7434 [0.7279, 0.7523] | 339.612 | 6.050 |
| `endpoint_64m` | D | 458.41 / 453.75 / 464.92 | -152.54 (-24.97%) | 0.7503 | 0.7460 [0.7290, 0.7651] | 336.417 | 6.083 |
| `endpoint_single_64m` | A | 546.95 / 543.78 / 552.40 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 281.959 | 6.033 |
| `endpoint_single_64m` | T1 | 539.99 / 534.52 / 543.11 | -6.96 (-1.27%) | 0.9873 | 0.9873 [0.9808, 0.9911] | 285.592 | 6.038 |
| `endpoint_single_64m` | T2 | 479.47 / 476.91 / 482.16 | -67.48 (-12.34%) | 0.8766 | 0.8752 [0.8662, 0.8851] | 321.642 | 6.029 |
| `endpoint_single_64m` | T3 | 551.81 / 547.26 / 552.53 | +4.86 (+0.89%) | 1.0089 | 1.0073 [0.9983, 1.0135] | 279.477 | 6.038 |
| `endpoint_single_64m` | B_compat | 543.99 / 541.21 / 555.62 | -2.96 (-0.54%) | 0.9946 | 0.9953 [0.9827, 1.0166] | 283.494 | 6.038 |
| `endpoint_single_64m` | B_batch | 413.34 / 411.49 / 417.86 | -133.61 (-24.43%) | 0.7557 | 0.7567 [0.7437, 0.7660] | 373.100 | 5.976 |
| `endpoint_single_64m` | D | 414.21 / 413.49 / 417.32 | -132.74 (-24.27%) | 0.7573 | 0.7600 [0.7528, 0.7618] | 372.320 | 5.976 |

- `endpoint_64m` · `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48`
- `endpoint_single_64m` · `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48`

### Caches on the batch path

D is the reference here. Server and Client each add just the named cache.
The server cache alone raised the single-path median. Both caches together
reduced the medians by 4.21 ms (0.92%) and 2.74 ms (0.66%) against D.
The paired p95 values slightly exceed 1. These small changes vary by round.

| Workload | Build | Median / min / p95 ms | Δ ms (%) | Median ratio | Paired median [min, p95] | MB/s or ns/op | Peak RSS MB |
|---|---|---:|---:|---:|---:|---:|---:|
| `endpoint_64m` | D | 458.30 / 453.00 / 463.26 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 336.498 | 6.050 |
| `endpoint_64m` | Server | 457.42 / 455.19 / 459.14 | -0.88 (-0.19%) | 0.9981 | 0.9981 [0.9899, 1.0037] | 337.145 | 6.050 |
| `endpoint_64m` | Client | 456.00 / 455.09 / 458.44 | -2.30 (-0.50%) | 0.9950 | 0.9939 [0.9865, 1.0049] | 338.197 | 6.050 |
| `endpoint_64m` | B_batch | 454.09 / 451.91 / 457.31 | -4.21 (-0.92%) | 0.9908 | 0.9882 [0.9836, 1.0014] | 339.616 | 6.050 |
| `endpoint_single_64m` | D | 413.37 / 409.47 / 416.84 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 373.075 | 5.976 |
| `endpoint_single_64m` | Server | 414.79 / 409.96 / 417.71 | +1.42 (+0.34%) | 1.0034 | 0.9969 [0.9924, 1.0168] | 371.797 | 5.976 |
| `endpoint_single_64m` | Client | 412.05 / 411.67 / 416.19 | -1.32 (-0.32%) | 0.9968 | 1.0017 [0.9871, 1.0057] | 374.272 | 5.976 |
| `endpoint_single_64m` | B_batch | 410.63 / 407.31 / 411.24 | -2.74 (-0.66%) | 0.9934 | 0.9922 [0.9766, 1.0011] | 375.561 | 5.972 |

- `endpoint_64m` · `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48`
- `endpoint_single_64m` · `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48`
