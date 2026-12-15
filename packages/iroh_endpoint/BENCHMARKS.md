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
