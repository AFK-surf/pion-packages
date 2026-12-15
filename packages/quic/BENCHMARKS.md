# QUIC v0.3.11

## What changed

The 1-RTT receiver decodes STREAM and single-range ACK and PATH_ACK frames
directly. ECN and additional ranges use the general decoder. Malformed frames
still reach the original wire-error checks. Each path updates its RTT estimator
in place. When an advancing ACK covers the live queue head and its largest
packet supplies the RTT sample, recovery can deliver the covered prefix directly
after checking ECN and key state. A batch that releases stream send credit
emits one Writable event. An empty send skips header preparation while retaining
delayed ACK, pacing and BBR bookkeeping.

## Measurement

A is v0.3.10 at `74974aae`. B is v0.3.11. Both use the Linux x86-64 release
build of Pion `aaef0a1c`. All timed runs use one Intel Xeon 2.20 GHz VM.
The Rust reference uses noq-proto 1.7.0, rustc 1.100.1 and the locked release
profile in `iroh_endpoint/bench/rust`. Rust uses a single path throughout.
The endpoint exchanges 64 or 32 MiB in each direction plus 20,000 datagrams
of 1,000 bytes. QUIC bulk sends 64 MiB, datagram echoes 50,000 messages of
1,000 bytes, handshake performs 1,000 connections, packets protects and
opens 200,000 packets of 1,191 bytes, and varint processes 4,000,000 values.

The repository benchmark driver used one warmup and nine measured rounds.
The only driver change alternates AB and BA and rotates Rust through all three
positions for endpoint runs. Every implementation and round for a workload
produced identical stdout SHA-256. Time columns give median / minimum / P95
in milliseconds. Ratios divide destination time by source time, first for
medians and then for matched rounds. Below 1 means faster. P95 uses linear
interpolation. MB uses 1,000,000 bytes.

## Timings

| Workload | From → to | From ms | To ms | Change ms (%) | Ratio | Paired median [min, P95] | MB/s or ns/op | Peak RSS MB |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| bulk_1200 | A → B | 187.650/185.215/191.760 | 179.273/175.417/182.244 | -8.378 (-4.46%) | 0.9554 | 0.9486 [0.9389, 0.9714] | 357.63 → 374.34 | 17.58 → 17.53 |
| bulk_1452 | A → B | 170.640/167.734/175.367 | 166.375/164.185/167.648 | -4.265 (-2.50%) | 0.9750 | 0.9683 [0.9410, 0.9872] | 393.28 → 403.36 | 15.67 → 15.58 |
| datagram | A → B | 212.948/211.711/213.512 | 208.670/208.218/211.030 | -4.278 (-2.01%) | 0.9799 | 0.9835 [0.9767, 0.9917] | 469.60 → 479.23 | 3.28 → 3.28 |
| endpoint_64m | A → B | 659.098/656.711/667.813 | 614.124/612.906/618.658 | -44.974 (-6.82%) | 0.9318 | 0.9322 [0.9167, 0.9401] | 233.98 → 251.12 | 6.53 → 6.50 |
| endpoint_64m | A → Rust | 659.098/656.711/667.813 | 387.825/387.211/390.264 | -271.273 (-41.16%) | 0.5884 | 0.5881 [0.5822, 0.5929] | 233.98 → 397.65 | 6.53 → 16.27 |
| endpoint_64m | Rust → B | 387.825/387.211/390.264 | 614.124/612.906/618.658 | +226.299 (+58.35%) | 1.5835 | 1.5834 [1.5723, 1.5918] | 397.65 → 251.12 | 16.27 → 6.50 |
| endpoint_single_32m | A → B | 334.942/330.892/339.258 | 313.760/310.669/317.818 | -21.182 (-6.32%) | 0.9368 | 0.9368 [0.9209, 0.9547] | 260.07 → 277.63 | 6.05 → 6.04 |
| endpoint_single_32m | A → Rust | 334.942/330.892/339.258 | 221.173/219.120/226.960 | -113.770 (-33.97%) | 0.6603 | 0.6603 [0.6465, 0.6811] | 260.07 → 393.85 | 6.05 → 16.01 |
| endpoint_single_32m | Rust → B | 221.173/219.120/226.960 | 313.760/310.669/317.818 | +92.588 (+41.86%) | 1.4186 | 1.4186 [1.3867, 1.4306] | 393.85 → 277.63 | 16.01 → 6.04 |
| endpoint_single_64m | A → B | 591.303/583.169/611.448 | 550.022/545.397/555.758 | -41.281 (-6.98%) | 0.9302 | 0.9265 [0.8890, 0.9477] | 260.81 → 280.38 | 6.05 → 6.04 |
| endpoint_single_64m | A → Rust | 591.303/583.169/611.448 | 391.468/388.271/396.098 | -199.835 (-33.80%) | 0.6620 | 0.6594 [0.6381, 0.6736] | 260.81 → 393.95 | 6.05 → 16.30 |
| endpoint_single_64m | Rust → B | 391.468/388.271/396.098 | 550.022/545.397/555.758 | +158.554 (+40.50%) | 1.4050 | 1.4088 [1.3718, 1.4216] | 393.95 → 280.38 | 16.30 → 6.04 |
| handshake | A → B | 519.319/517.982/522.579 | 518.199/515.020/526.369 | -1.120 (-0.22%) | 0.9978 | 0.9977 [0.9890, 1.0134] | 519318.9 ns/op → 518198.8 ns/op | 2.88 → 2.88 |
| packets | A → B | 521.686/519.626/524.080 | 455.207/453.451/458.542 | -66.479 (-12.74%) | 0.8726 | 0.8726 [0.8648, 0.8784] | 456.60 → 523.28 | 2.49 → 2.62 |
| varint | A → B | 207.502/207.055/208.998 | 192.987/192.435/194.219 | -14.515 (-7.00%) | 0.9300 | 0.9300 [0.9246, 0.9330] | 51.9 ns/op → 48.2 ns/op | 16.91 → 16.91 |

The 64 MiB endpoint saved 44.974 ms with multipath and 41.281 ms on a
single path. Single-path B still took 40.50% longer than Rust at 64 MiB.
Handshake times overlap. The packet and varint microbenchmarks ran faster
but neither codec changed in B. After normalizing addresses and skipping
alignment padding, x86-64 disassembly matched for both drivers, varint
read/write, packet protect/unprotect and nonce construction. These numbers
describe these binaries and do not establish a codec improvement.

## Allocation and reference counts

Separate 64 MiB runs used `--profile=alloc` with mode 2 and `--profile=rc`
with mode 4. RC operations sum increments and decrements including atomic
operations. Allocation totals cover the whole process. Managed and backing
storage are reported separately. Timing excludes profiling.

| Workload | Metric | A | B | Change |
|---|---|---:|---:|---:|
| endpoint | Managed allocations | 3,200,991 | 2,478,077 | -722,914 (-22.58%) |
| endpoint | Managed MB | 183.366 | 148.113 | -35.253 (-19.23%) |
| endpoint | Backing allocations | 414,238 | 363,988 | -50,250 (-12.13%) |
| endpoint | Backing MB | 460.376 | 458.763 | -1.613 (-0.35%) |
| endpoint | RC operations | 38,178,061 | 32,909,621 | -5,268,440 (-13.80%) |
| endpoint-single | Managed allocations | 3,079,230 | 2,494,505 | -584,725 (-18.99%) |
| endpoint-single | Managed MB | 180.482 | 151.320 | -29.162 (-16.16%) |
| endpoint-single | Backing allocations | 412,344 | 354,149 | -58,195 (-14.11%) |
| endpoint-single | Backing MB | 460.373 | 458.503 | -1.870 (-0.41%) |
| endpoint-single | RC operations | 34,791,848 | 29,696,861 | -5,094,987 (-14.64%) |

## Individual changes

One warmup and five measured rounds rotated all seven builds in the same
process order, moving the first build to the end after each round.
T1 uses fixed-width word operations for packet encoding, nonce and SipHash.
T2 decodes frames directly. T3 updates RTT and handles covered prefixes
in place, including T3W, which coalesces Writable events. T4 skips header
preparation on empty sends. ALL includes T1 through T4.

The equal-weight geometric means of the four paired median time ratios
were 1.0007 for T1, 0.9795 for T2, 0.9843 for T3 and 0.9959 for T4.
T1 reduced datagram time but increased the other three paired medians.
B includes T2, T3 and T4. T3W alone measured 0.9906 and ALL measured
0.9409. The separate runs do not isolate interactions among changes.

| Workload | From → to | From ms | To ms | Change ms (%) | Ratio | Paired median [min, P95] | MB/s or ns/op | Peak RSS MB |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| bulk_1452 | A → T1 | 170.214/168.774/175.272 | 171.803/168.887/173.180 | +1.589 (+0.93%) | 1.0093 | 1.0068 [0.9619, 1.0180] | 394.26 → 390.62 | 15.66 → 15.67 |
| bulk_1452 | A → T2 | 170.214/168.774/175.272 | 167.879/167.228/170.224 | -2.335 (-1.37%) | 0.9863 | 0.9825 [0.9561, 1.0019] | 394.26 → 399.75 | 15.66 → 15.66 |
| bulk_1452 | A → T3 | 170.214/168.774/175.272 | 169.313/168.329/170.715 | -0.901 (-0.53%) | 0.9947 | 0.9919 [0.9724, 1.0020] | 394.26 → 396.36 | 15.66 → 15.60 |
| bulk_1452 | A → T4 | 170.214/168.774/175.272 | 172.962/171.574/175.598 | +2.749 (+1.61%) | 1.0161 | 1.0112 [0.9772, 1.0255] | 394.26 → 388.00 | 15.66 → 15.67 |
| bulk_1452 | A → ALL | 170.214/168.774/175.272 | 163.915/160.644/164.776 | -6.299 (-3.70%) | 0.9630 | 0.9481 [0.9336, 0.9632] | 394.26 → 409.41 | 15.66 → 15.58 |
| bulk_1452 | A → T3W | 170.214/168.774/175.272 | 169.535/168.126/171.648 | -0.679 (-0.40%) | 0.9960 | 0.9990 [0.9575, 1.0153] | 394.26 → 395.84 | 15.66 → 15.60 |
| datagram | A → T1 | 213.764/212.118/215.744 | 209.915/208.820/212.532 | -3.850 (-1.80%) | 0.9820 | 0.9848 [0.9732, 0.9890] | 467.81 → 476.38 | 3.28 → 3.28 |
| datagram | A → T2 | 213.764/212.118/215.744 | 211.398/209.784/216.167 | -2.366 (-1.11%) | 0.9889 | 0.9921 [0.9814, 1.0045] | 467.81 → 473.04 | 3.28 → 3.28 |
| datagram | A → T3 | 213.764/212.118/215.744 | 210.064/208.022/211.637 | -3.700 (-1.73%) | 0.9827 | 0.9781 [0.9731, 0.9941] | 467.81 → 476.05 | 3.28 → 3.28 |
| datagram | A → T4 | 213.764/212.118/215.744 | 213.322/212.059/214.216 | -0.442 (-0.21%) | 0.9979 | 1.0026 [0.9844, 1.0061] | 467.81 → 468.77 | 3.28 → 3.28 |
| datagram | A → ALL | 213.764/212.118/215.744 | 206.020/205.219/207.578 | -7.744 (-3.62%) | 0.9638 | 0.9675 [0.9517, 0.9693] | 467.81 → 485.39 | 3.28 → 3.28 |
| datagram | A → T3W | 213.764/212.118/215.744 | 213.038/211.792/213.967 | -0.726 (-0.34%) | 0.9966 | 0.9961 [0.9855, 1.0063] | 467.81 → 469.40 | 3.28 → 3.28 |
| endpoint_64m | A → T1 | 655.721/652.862/669.975 | 658.551/656.722/663.130 | +2.830 (+0.43%) | 1.0043 | 1.0073 [0.9826, 1.0118] | 235.19 → 234.18 | 6.49 → 6.49 |
| endpoint_64m | A → T2 | 655.721/652.862/669.975 | 644.500/637.496/648.964 | -11.222 (-1.71%) | 0.9829 | 0.9765 [0.9539, 0.9940] | 235.19 → 239.28 | 6.49 → 6.49 |
| endpoint_64m | A → T3 | 655.721/652.862/669.975 | 647.511/645.809/655.574 | -8.210 (-1.25%) | 0.9875 | 0.9893 [0.9663, 0.9914] | 235.19 → 238.17 | 6.49 → 6.48 |
| endpoint_64m | A → T4 | 655.721/652.862/669.975 | 652.828/647.646/657.142 | -2.893 (-0.44%) | 0.9956 | 0.9877 [0.9734, 1.0016] | 235.19 → 236.23 | 6.49 → 6.49 |
| endpoint_64m | A → ALL | 655.721/652.862/669.975 | 607.256/604.198/612.127 | -48.465 (-7.39%) | 0.9261 | 0.9261 [0.9040, 0.9376] | 235.19 → 253.96 | 6.49 → 6.48 |
| endpoint_64m | A → T3W | 655.721/652.862/669.975 | 647.806/645.713/652.218 | -7.916 (-1.21%) | 0.9879 | 0.9893 [0.9662, 0.9955] | 235.19 → 238.06 | 6.49 → 6.48 |
| endpoint_single_64m | A → T1 | 590.106/586.639/598.726 | 593.767/587.910/596.361 | +3.662 (+0.62%) | 1.0062 | 1.0039 [0.9793, 1.0105] | 261.34 → 259.73 | 6.05 → 6.04 |
| endpoint_single_64m | A → T2 | 590.106/586.639/598.726 | 571.694/568.748/573.324 | -18.411 (-3.12%) | 0.9688 | 0.9673 [0.9523, 0.9758] | 261.34 → 269.76 | 6.05 → 6.05 |
| endpoint_single_64m | A → T3 | 590.106/586.639/598.726 | 578.524/573.666/582.233 | -11.582 (-1.96%) | 0.9804 | 0.9779 [0.9621, 0.9870] | 261.34 → 266.57 | 6.05 → 6.04 |
| endpoint_single_64m | A → T4 | 590.106/586.639/598.726 | 581.837/576.500/586.777 | -8.268 (-1.40%) | 0.9860 | 0.9824 [0.9786, 0.9880] | 261.34 → 265.05 | 6.05 → 6.05 |
| endpoint_single_64m | A → ALL | 590.106/586.639/598.726 | 542.770/538.430/547.529 | -47.336 (-8.02%) | 0.9198 | 0.9229 [0.8969, 0.9283] | 261.34 → 284.13 | 6.05 → 6.04 |
| endpoint_single_64m | A → T3W | 590.106/586.639/598.726 | 576.794/574.339/585.784 | -13.311 (-2.26%) | 0.9774 | 0.9782 [0.9737, 0.9824] | 261.34 → 267.37 | 6.05 → 6.04 |
