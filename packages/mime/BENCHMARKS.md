# MIME 0.3.0 benchmark results

For 200,000 media types, direct hashing took **20.397 ms** at the median, down from **27.671 ms**. Paired Rust/Pion speed was **1.0564×** by wall time and **1.0724×** by CPU time. The original driver measured **0.9744×** and **0.9889×**. Its intervals include 1. Both drivers cleared 2× against Go.

## Method

The baseline is `35b5e9d3` and the candidate is `d156d8d7`. Both use Pion `eddb5a0e` release. The host ran Linux x86-64 on a shared Ryzen 7 PRO 8845HS with 8 cores and 16 logical CPUs. Each group ran under `flock` and `taskset -c 6` on 2026-12-16 UTC. The lock serializes participating jobs. Other processes can still compete for CPU time.

Use the corpora and reference commands in [run_bench.sh](bench/run_bench.sh) and [run_sniff_type.sh](bench/run_sniff_type.sh). For each revision build the original driver and generate a separate scratch driver with `python3 packages/mime/zero_copy_bench.py "$scratch/control"`. The original copies strings to bytes in `hash_str`. The direct control uses `code_unit_at` on UTF-8 bytes, matching Rust's borrowed access. It changes neither parser nor checksum. The mixed-header driver now obtains the parameter count through `param_count()`. Both drivers parse 1,000 headers 200 times. The ten media-type templates exercise simple parameters. Rust borrows slices from a parsed string and Go returns a parameter map. Mixed headers also include extended parameters, dispositions and encoded words.

Go 1.27.0 supplies the MIME, multipart and quoted-printable references. Go streams multipart input while Pion reads a memory buffer. Rust 1.100.0 uses locked release builds of `mime` 0.3.18, `infer` 0.16.0 for magic bytes and `infer` 0.22.0 for structured sniffing. The latter normalizes MIME aliases across 39 media/binary files and 10 documents, each repeated 4,096 times. Only supported reference modes appear below. Rows cover whole processes, including launch, input and checksum work. Short runs are sensitive to scheduling.

The repository's `scripts/bench_compare.py` rotated the starting implementation each round, with one warmup and 101 measured rounds. A timing adapter measured elapsed time with `perf_counter_ns` and child user plus system time with `wait4`. All rounds, including warmups, matched stdout SHA-256 within each group. RSS comes from a separate five-round run using the script's C helper to exclude the Python parent's inherited high-water mark.

## Paired speed ratios

Each cell gives the geometric mean of paired reference/candidate times, the two-sided 95% interval in brackets and the one-sided 95% lower bound. The log ratios use Student's t with 100 degrees of freedom. Values above 1 favor the candidate. Intervals are per comparison. Ratios of medians can differ.

| Workload | Reference / candidate | Wall [95% CI] LB95 | CPU [95% CI] LB95 |
| --- | --- | ---: | ---: |
| headers_mt | 0.2.4 / 0.3.0 | 1.3245 [1.2773, 1.3733] 1.2849 | 1.3210 [1.2932, 1.3494] 1.2977 |
| headers_mt | Rust / 0.3.0 | 0.9744 [0.9440, 1.0058] 0.9489 | 0.9889 [0.9659, 1.0125] 0.9697 |
| headers_mt | Go / 0.3.0 | 3.9135 [3.7840, 4.0475] 3.8049 | 3.3346 [3.2423, 3.4295] 3.2572 |
| headers_mt | 0.2.4 direct / 0.3.0 direct | 1.3111 [1.2669, 1.3568] 1.2740 | 1.3096 [1.2821, 1.3376] 1.2866 |
| headers_mt | Rust / 0.3.0 direct | 1.0564 [1.0255, 1.0882] 1.0304 | 1.0724 [1.0537, 1.0914] 1.0567 |
| headers_mt | Go / 0.3.0 direct | 4.2425 [4.1023, 4.3874] 4.1249 | 3.6160 [3.5186, 3.7161] 3.5343 |
| headers_full | 0.2.4 / 0.3.0 | 1.0587 [1.0144, 1.1050] 1.0215 | 1.0336 [1.0125, 1.0551] 1.0159 |
| headers_full | Go / 0.3.0 | 2.1976 [2.0970, 2.3031] 2.1131 | 1.8698 [1.8236, 1.9173] 1.8310 |
| headers_full | 0.2.4 direct / 0.3.0 direct | 1.0078 [0.9662, 1.0513] 0.9728 | 1.0566 [1.0340, 1.0798] 1.0377 |
| headers_full | Go / 0.3.0 direct | 2.1662 [2.0660, 2.2712] 2.0820 | 1.9443 [1.8996, 1.9900] 1.9068 |
| multipart | 0.2.4 / 0.3.0 | 0.9585 [0.8825, 1.0410] 0.8945 | 0.9990 [0.9822, 1.0161] 0.9849 |
| multipart | Go / 0.3.0 | 1.6803 [1.5415, 1.8316] 1.5633 | 1.8033 [1.7673, 1.8401] 1.7731 |
| multipart | 0.2.4 direct / 0.3.0 direct | 1.0238 [0.9683, 1.0825] 0.9772 | 1.0133 [0.9985, 1.0283] 1.0009 |
| multipart | Go / 0.3.0 direct | 1.7334 [1.6361, 1.8364] 1.6516 | 1.8426 [1.8085, 1.8774] 1.8140 |
| qp | 0.2.4 / 0.3.0 | 1.0025 [0.9534, 1.0541] 0.9612 | 1.0032 [0.9835, 1.0232] 0.9867 |
| qp | Go / 0.3.0 | 1.6062 [1.5263, 1.6904] 1.5390 | 1.6497 [1.6088, 1.6916] 1.6154 |
| qp | 0.2.4 direct / 0.3.0 direct | 0.9937 [0.9459, 1.0438] 0.9536 | 0.9873 [0.9617, 1.0135] 0.9658 |
| qp | Go / 0.3.0 direct | 1.6292 [1.5648, 1.6962] 1.5751 | 1.6404 [1.6036, 1.6779] 1.6096 |
| sniff | 0.2.4 / 0.3.0 | 1.0150 [0.9485, 1.0862] 0.9591 | 1.0142 [0.9951, 1.0337] 0.9982 |
| sniff | Rust / 0.3.0 | 1.5836 [1.4863, 1.6873] 1.5018 | 1.5980 [1.5671, 1.6296] 1.5721 |
| sniff | 0.2.4 direct / 0.3.0 direct | 0.9512 [0.8944, 1.0116] 0.9034 | 0.9908 [0.9768, 1.0050] 0.9791 |
| sniff | Rust / 0.3.0 direct | 1.6765 [1.5826, 1.7759] 1.5975 | 1.7242 [1.7003, 1.7485] 1.7042 |
| media-binary | 0.2.4 / 0.3.0 | 1.0074 [0.9683, 1.0480] 0.9746 | 1.0035 [0.9792, 1.0285] 0.9831 |
| media-binary | Rust / 0.3.0 | 1.1787 [1.1373, 1.2216] 1.1439 | 1.1758 [1.1498, 1.2023] 1.1540 |
| media-binary | 0.2.4 direct / 0.3.0 direct | 1.0139 [0.9793, 1.0496] 0.9849 | 1.0125 [0.9859, 1.0398] 0.9902 |
| media-binary | Rust / 0.3.0 direct | 1.2030 [1.1664, 1.2406] 1.1723 | 1.1935 [1.1685, 1.2190] 1.1725 |
| documents | 0.2.4 / 0.3.0 | 1.0514 [0.9936, 1.1125] 1.0028 | 1.0380 [1.0084, 1.0685] 1.0132 |
| documents | Rust / 0.3.0 | 45.2692 [42.8917, 47.7785] 43.2709 | 50.3311 [48.6551, 52.0648] 48.9248 |
| documents | 0.2.4 direct / 0.3.0 direct | 0.9712 [0.9116, 1.0346] 0.9211 | 0.9956 [0.9652, 1.0270] 0.9701 |
| documents | Rust / 0.3.0 direct | 43.2651 [40.7980, 45.8813] 41.1908 | 49.5462 [47.9511, 51.1944] 48.2078 |

The original mixed-header driver improved on both clocks. For direct mixed headers only the CPU interval excludes parity. None of the paired two-sided intervals for the remaining workloads establishes a regression. Some estimates favor 0.2.4, including multipart wall time with the original driver and sniff wall time with direct hashing. Small slowdowns remain possible. The structured sniffers do different amounts of classification work, so their results apply only to these files and outputs.

## Timing and memory

Throughput uses median wall time. Multipart and quoted-printable use decimal MB/s. All other rows use ns/op.

| Workload | Driver | Wall median / min / p95 ms | CPU median ms | Throughput | Peak RSS MB |
| --- | --- | ---: | ---: | ---: | ---: |
| headers_mt | 0.2.4 | 28.934 / 23.868 / 44.013 | 27.664 | 144.67 | 1.83 |
| headers_mt | 0.3.0 | 22.075 / 18.735 / 32.396 | 21.133 | 110.38 | 1.84 |
| headers_mt | 0.2.4 direct | 27.671 / 21.777 / 38.857 | 25.834 | 138.36 | 1.91 |
| headers_mt | 0.3.0 direct | 20.397 / 17.472 / 30.550 | 19.721 | 101.98 | 1.91 |
| headers_mt | Rust | 22.329 / 18.816 / 28.037 | 21.232 | 111.65 | 2.23 |
| headers_mt | Go | 90.928 / 62.831 / 118.616 | 71.972 | 454.64 | 16.33 |
| headers_full | 0.2.4 | 133.515 / 96.045 / 204.019 | 114.741 | 667.57 | 1.96 |
| headers_full | 0.3.0 | 126.070 / 80.445 / 182.245 | 109.932 | 630.35 | 1.98 |
| headers_full | 0.2.4 direct | 126.918 / 87.000 / 217.500 | 112.272 | 634.59 | 1.97 |
| headers_full | 0.3.0 direct | 122.776 / 84.272 / 219.437 | 107.801 | 613.88 | 1.97 |
| headers_full | Go | 274.286 / 174.516 / 407.609 | 205.554 | 1371.43 | 15.20 |
| multipart | 0.2.4 | 81.317 / 62.033 / 157.858 | 71.862 | 645.05 | 59.29 |
| multipart | 0.3.0 | 85.293 / 61.088 / 153.303 | 71.073 | 614.99 | 59.39 |
| multipart | 0.2.4 direct | 84.642 / 59.950 / 170.407 | 71.143 | 619.72 | 59.30 |
| multipart | 0.3.0 direct | 83.475 / 59.103 / 158.759 | 69.622 | 628.38 | 59.39 |
| multipart | Go | 151.972 / 114.392 / 238.214 | 128.430 | 345.15 | 125.64 |
| qp | 0.2.4 | 83.164 / 42.278 / 134.006 | 75.622 | 201.74 | 48.68 |
| qp | 0.3.0 | 83.281 / 35.905 / 138.639 | 75.156 | 201.45 | 48.62 |
| qp | 0.2.4 direct | 83.326 / 44.784 / 130.929 | 75.077 | 201.34 | 48.64 |
| qp | 0.3.0 direct | 83.366 / 51.086 / 124.183 | 76.097 | 201.25 | 48.71 |
| qp | Go | 137.408 / 87.595 / 182.534 | 125.676 | 122.10 | 56.73 |
| sniff | 0.2.4 | 10.720 / 7.773 / 22.722 | 9.723 | 107.20 | 1.76 |
| sniff | 0.3.0 | 10.822 / 7.879 / 19.393 | 9.747 | 108.22 | 1.76 |
| sniff | 0.2.4 direct | 9.652 / 7.469 / 15.742 | 8.707 | 96.52 | 1.78 |
| sniff | 0.3.0 direct | 9.882 / 7.473 / 19.718 | 8.787 | 98.82 | 1.74 |
| sniff | Rust | 16.750 / 12.933 / 29.011 | 15.176 | 167.50 | 2.16 |
| media-binary | 0.2.4 | 27.716 / 17.323 / 35.711 | 26.346 | 173.50 | 28.04 |
| media-binary | 0.3.0 | 27.683 / 15.420 / 38.983 | 26.610 | 173.30 | 28.04 |
| media-binary | 0.2.4 direct | 27.274 / 16.592 / 38.606 | 26.320 | 170.73 | 27.98 |
| media-binary | 0.3.0 direct | 27.405 / 16.662 / 36.127 | 25.958 | 171.56 | 28.05 |
| media-binary | Rust | 33.003 / 22.378 / 41.349 | 31.254 | 206.60 | 15.24 |
| documents | 0.2.4 | 5.888 / 3.418 / 12.755 | 5.057 | 143.75 | 2.37 |
| documents | 0.3.0 | 5.705 / 3.337 / 9.135 | 5.060 | 139.28 | 2.36 |
| documents | 0.2.4 direct | 5.740 / 3.434 / 10.350 | 5.103 | 140.12 | 2.37 |
| documents | 0.3.0 direct | 5.757 / 3.324 / 13.191 | 5.119 | 140.55 | 2.42 |
| documents | Rust | 258.569 / 189.625 / 327.187 | 239.644 | 6312.72 | 2.43 |

## Allocation and CPU samples

Separate `--profile=alloc,rc` runs include startup, line splitting and hashing. Direct-hash managed allocation fell by 22.235 MB (82.02%) and 379,928 allocations (86.15%). The original driver's 280,000 byte copies still cost 18.400 MB. Media-type RC increments increased by 80,000 (+26.67%) while direct-hash decrements fell by 300,000 (−40.48%). The original release executable shrank from 163,536 to 163,208 bytes (−0.20%).

| Workload | Driver | Managed allocations / bytes | RC increments / decrements | Leading self samples from eight CPU runs |
| --- | --- | ---: | ---: | --- |
| headers_mt | 0.2.4 | 721,030 / 45,509,144 | 300,003 / 1,021,022 | `hash_str` 35/77, `media_params` 9/77, `pion_destroy` 6/77 |
| headers_mt | 0.3.0 | 341,102 / 23,274,328 | 380,003 / 721,022 | `hash_str` 20/51, `[external]` 8/51, `bench_headers_mt` 3/51 |
| headers_mt | 0.2.4 direct | 441,030 / 27,109,144 | 300,003 / 741,022 | `hash_str` 22/70, `pion_rc_dec` 14/70, `parse_media_type` 5/70 |
| headers_mt | 0.3.0 direct | 61,102 / 4,874,328 | 380,003 / 441,022 | `hash_str` 26/40, `media_params` 7/40, `pion_str_affix` 3/40 |
| headers_full | 0.2.4 | 2,583,032 / 159,035,672 | 1,160,003 / 3,743,024 | `hash_str` 36/255, `[external]` 26/255, `pion_destroy` 23/255 |
| headers_full | 0.3.0 | 2,443,104 / 151,520,856 | 1,100,003 / 3,543,024 | `hash_str` 36/235, `pion_destroy` 26/235, `pion_alloc_uninit` 18/235 |
| headers_full | 0.2.4 direct | 2,323,032 / 141,115,672 | 1,160,003 / 3,483,024 | `hash_str` 40/235, `[external]` 18/235, `pion_destroy` 18/235 |
| headers_full | 0.3.0 direct | 2,183,104 / 133,600,856 | 1,100,003 / 3,283,024 | `hash_str` 45/228, `pion_alloc_uninit` 21/228, `decode_rfc2047` 16/228 |

CPU samples are sparse and descriptive. The compiler returns the outer Result in caller storage and boxes newly constructed aggregate payloads. The pool initializes 18 immutable groups once (5,184 managed bytes). Separate direct runs over 200,000 instances of each of `application/json`, `application/json; charset=utf-8` and `application/json; charset=UTF-8` attributed zero bytes to `registered_tail`. The mixed media-type corpus still allocated 60,000 dynamic values (4.800 MB). Unescaped terminal values can hold a reference to the full input until the media type is released.

## Stdout SHA-256

- headers_mt `b8e823b81e6f5cca03be4d98c61a840d24916cdf331841e2cf064cffbc7a7bb6`
- headers_full `549e031f7958ce5eb731bb7517877082c7bc83ba1a3de8b1eea76fe6b0f5e55c`
- multipart `792007fefaba0ec5c328a7a9142c02d667d6ddd0dc58658935440ecc48101e39`
- qp `7680fc8584f4cf31ba330eeed449ffca494efff3c06efee79d148707bd1862bd`
- sniff `58428bd96f4707549477eb91fc02e793a497fabf19415d34b2c81cabdd3d7526`
- media-binary `445a1f52a1b8a6bd98cb1741c5a114d08e4f64e75cbb6781af7794f89fb1e6a7`
- documents `71b73c3593b31d8d95a715c80dc14b76d04f400dd567ab9a313cd6e39aa9b40a`
