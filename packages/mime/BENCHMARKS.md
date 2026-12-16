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

## MIME 0.3.0 on Pion 7174faf9 — 2026-12-16

On the ten-template corpus, direct hashing took **7.72% less median CPU time** than Rust (24.324 vs 26.359 ms). The paired wall ratio of 1.0419× was inconclusive. With the repository's original hash driver, Pion trailed Rust on both clocks. On the custom corpus, even direct hashing took **26.28% more median wall time and 26.13% more median CPU time** than Rust. Pion was faster than Go in all three comparisons. These measurements do not establish a general advantage over Rust.

### Work and inputs

All three implementations read the same ASCII lines, parse each media type and hash its essence and optional charset in order. Each process handles 1,000 lines × 200 passes. The checksum does not compare every parsed parameter. Go builds a parameter map, Rust uses `mime::Mime` and Pion uses `MediaType`. The direct Pion driver generated by `zero_copy_bench.py` reads string code units. The original driver calls `to_bytes()`. Rust and Go hash bytes in both series.

- **Direct and original** each use 101 measured rounds of `headers_mt` from `bench/gen_corpus.py` (30,300 bytes). Seven of ten templates reuse pooled values. The versioned vendor JSON, multipart boundary and two-parameter plain text templates do not.
- **Dynamic** uses 31 measured rounds and direct hashing. Generate one LF-terminated line for each decimal i from 0 through 999, without leading zeroes. Even i gives `application/vnd.acme.v{i}+json; charset=utf-8; version=2` and odd i gives `application/x-custom-payload; boundary=b{i}`, replacing `{i}` with the number (50,390 bytes total). Neither family matches any of the 18 registered media groups. The corpus also changes length and parameter mix, so the difference between corpora cannot isolate the cost of pooling.

### Measurement

Shared Linux x86-64 Ryzen 7 PRO 8845HS, sources at `d8d50f82`, stage-2 Pion `7174faf9` release, Rust 1.100.0 with locked `mime` 0.3.18 release, Go 1.24.4 with `GOMAXPROCS=1` and `mime.ParseMediaType` (built from the standalone standard-library driver file). Each series held `flock /tmp/pion-packages-bench.lock` and used `taskset -c 6`. The cooperative lock allows unrelated load. Short processes on this shared host have particularly noisy wall times.

A timing hook for `scripts/bench_compare.py` measured monotonic fork-to-wait4 wall time, child user plus system CPU and peak RSS, including process startup and output. One warmup per program was excluded. The starting program rotated each round. All stdout SHA-256 values matched within each series including warmup. No samples were trimmed.

Δ is the Pion median minus the reference median, relative to the reference. Ratios are geometric means of within-round reference time divided by Pion time. Student t intervals on paired log ratios give two-sided 95% CIs and one-sided 95% bounds (LB95 and UB95), using rounds minus one degrees of freedom. Faster requires LB95 above 1, slower requires UB95 below 1. These are within-run estimates.

| Case | Reference | Clock | Median Δ ms (%) | Paired ratio [95% CI] | LB95 | UB95 | Verdict |
|---|---|---|---:|---|---:|---:|---|
| direct | rust | wall | -1.532 (-2.67%) | 1.0419 [0.9646, 1.1253] | 0.9768 | 1.1113 | unresolved |
| direct | rust | cpu | -2.035 (-7.72%) | 1.0779 [1.0638, 1.0923] | 1.0661 | 1.0899 | faster |
| direct | go | wall | -153.168 (-73.25%) | 3.5728 [3.2574, 3.9188] | 3.3069 | 3.8601 | faster |
| direct | go | cpu | -80.446 (-76.78%) | 4.2927 [4.2141, 4.3728] | 4.2269 | 4.3597 | faster |
| original | rust | wall | +4.129 (+7.66%) | 0.8962 [0.8227, 0.9763] | 0.8343 | 0.9628 | slower |
| original | rust | cpu | +1.415 (+5.32%) | 0.9463 [0.9314, 0.9615] | 0.9338 | 0.9590 | slower |
| original | go | wall | -124.597 (-68.23%) | 3.2445 [3.0006, 3.5082] | 3.0391 | 3.4638 | faster |
| original | go | cpu | -77.667 (-73.48%) | 3.7731 [3.7022, 3.8454] | 3.7137 | 3.8335 | faster |
| dynamic | rust | wall | +26.012 (+26.28%) | 0.7953 [0.6808, 0.9291] | 0.6989 | 0.9050 | slower |
| dynamic | rust | cpu | +11.570 (+26.13%) | 0.7875 [0.7794, 0.7957] | 0.7808 | 0.7944 | slower |
| dynamic | go | wall | -204.149 (-62.02%) | 2.6437 [2.3073, 3.0291] | 2.3609 | 2.9602 | faster |
| dynamic | go | cpu | -109.766 (-66.28%) | 2.9512 [2.9036, 2.9996] | 2.9116 | 2.9913 | faster |

| Case | Build | Wall median / min / p95 (ms) | CPU median / min / p95 (ms) | Wall ns/op | Peak RSS (MiB) |
|---|---|---:|---:|---:|---:|
| direct | direct | 55.939 / 24.800 / 107.699 | 24.324 / 21.183 / 25.076 | 279.69 | 1.87 |
| direct | rust | 57.471 / 25.693 / 97.039 | 26.359 / 21.112 / 28.081 | 287.36 | 2.22 |
| direct | go | 209.107 / 75.869 / 291.321 | 104.770 / 72.686 / 111.015 | 1045.54 | 10.49 |
| original | original | 58.027 / 27.652 / 113.614 | 28.026 / 22.741 / 30.197 | 290.14 | 1.87 |
| original | rust | 53.898 / 23.362 / 91.170 | 26.611 / 22.041 / 28.380 | 269.49 | 2.22 |
| original | go | 182.624 / 104.385 / 315.536 | 105.693 / 85.152 / 113.552 | 913.12 | 9.20 |
| dynamic | direct | 125.003 / 59.597 / 229.649 | 55.842 / 50.065 / 57.978 | 625.01 | 1.87 |
| dynamic | rust | 98.990 / 43.997 / 168.939 | 44.272 / 40.219 / 45.444 | 494.95 | 2.21 |
| dynamic | go | 329.152 / 199.163 / 440.823 | 165.608 / 149.311 / 173.805 | 1645.76 | 10.16 |

| Case | UTC | Load averages, start → end | Stdout SHA-256 |
|---|---|---|---|
| direct | 16:05:05–16:05:40 | 50.32/35.86/27.80 → 51.16/37.72/28.72 | `b8e823b81e6f5cca03be4d98c61a840d24916cdf331841e2cf064cffbc7a7bb6` |
| original | 16:05:40–16:06:13 | 51.16/37.72/28.72 → 51.67/39.35/29.60 | `b8e823b81e6f5cca03be4d98c61a840d24916cdf331841e2cf064cffbc7a7bb6` |
| dynamic | 16:06:14–16:06:32 | 51.67/39.35/29.60 → 53.66/40.34/30.08 | `afa00ba6d01d28b2b9a99fe8d017fbb9d07ac90c7d8f7651fc04f5c0b6f2435a` |

## MIME 0.3.1 general-path ablation on Pion 7174faf9 — 2026-12-16

**Dynamic parsing improved, but still trails Rust.** At 200,000 parses, CPU medians fell from 57.690 to 54.200 ms (−3.490 ms, −6.05%). Rust took 46.743 ms, leaving a 7.457 ms gap (+15.95% relative to Rust). The paired baseline/candidate CPU ratio was 1.0621×. The wall median fell 3.946 ms (6.42%), but the wall interval includes parity. Against Rust the ten-template direct driver leads on both clocks. The original ten-template driver remains statistically tied. None of the four guard comparisons against 0.3.0 shows a significant slowdown. Their intervals allow small regressions.

### What changed

The scanner classifies each byte once and accumulates uppercase and star flags. A star in a parameter name still selects the RFC parser. A signed offset identifies which terminal parameter can borrow the immutable header, so the second value no longer needs an eager copy. The end follows from the header length and opening quote. Trailing whitespace uses an owned value. Escapes, duplicates and longer lists retain the existing fallback. Reading a borrowed value repeatedly can repeat the slice and holding a parsed pair can keep the header alive longer. The public API, 18 registered groups and accepted suffixes are unchanged.

The isolated controls below use paired CPU times on the dynamic input. Each row adds only the stated change to its comparator. The flag encoding allows the name scan to accumulate star and uppercase information in one operation.

| Change | Comparator | Rounds | Comparator / variant [95% CI] LB95 | Decision |
|---|---|---:|---:|---|
| Defer terminal second value | 0.3.0 | 31 | 1.0108 [1.0013, 1.0205] 1.0029 | Keep |
| Single token lookup | 0.3.0 | 31 | 0.9945 [0.9627, 1.0274] 0.9680 | Inconclusive alone |
| Guard audio prefix and initial whitespace call | 0.3.0 | 31 | 1.0001 [0.9869, 1.0135] 0.9891 | Drop |
| Defer lowercase essence using an extra end field | 0.3.0 | 31 | 0.9423 [0.9278, 0.9570] 0.9302 | Drop |
| Accumulate essence flags | Deferred second + single lookup | 41 | 1.0060 [0.9982, 1.0139] 0.9995 | Shared flag encoding |
| Accumulate parameter name flags | Previous row's variant | 41 | 1.0404 [1.0279, 1.0530] 1.0299 | Keep |
| Unroll essence scan by two | Combined candidate | 41 | 0.9971 [0.9845, 1.0099] 0.9866 | Drop |
| Skip type scan after checking a literal application prefix | Combined candidate | 41 | 1.0157 [1.0036, 1.0279] 1.0056 | Drop because both dynamic families share this prefix |
| Defer terminal second value | Flag scans only | 41 | 1.0316 [1.0121, 1.0515] 1.0153 | Confirmed |

### Cost of the dynamic path

Each scratch driver precomputes the same arrays of strings and optional charset values once for 1,000 lines. Hash runs 200 passes over those outputs. Scan adds the real dispatch and token loops, key lookup, parameter access and unboxed value construction using cached strings in place of allocating slices. Unexpected fallback aborts the probe. Materialize restores production slicing. Box restores the aggregate Result return. All stages reproduce the entire checksum. The first baseline decomposition preceded the optimizations. This table uses a second 31-round run interleaving both revisions and both untouched drivers. A discarded scratch run substituted the wrong first value and failed the warmup digest. The corrected probe passed all rounds.

Entries are differences of successive process medians in ms. Managed bytes and allocations are differences of full-rate allocation profiles. The first row includes startup and cache preparation. The last two rows are independent controls with no precomputed arrays.

| Stage | 0.3.0 wall / CPU | 0.3.1 wall / CPU | 0.3.0 bytes / allocations | 0.3.1 bytes / allocations |
|---|---:|---:|---:|---:|
| Direct hash | 26.533 / 26.281 | 26.631 / 26.310 | 259,208 / 3,605 | 259,208 / 3,605 |
| Scan and lookup | 23.259 / 23.105 | 22.936 / 22.938 | 0 / 0 | 0 / 0 |
| Materialize | 6.050 / 5.979 | 3.233 / 3.305 | 16,800,000 / 300,000 | 12,800,000 / 200,000 |
| Box and release | 1.856 / 2.083 | 3.765 / 3.631 | 16,000,000 / 200,000 | 16,000,000 / 200,000 |
| Production direct total | 54.323 / 54.025 | 51.300 / 51.020 | 32,895,016 / 501,102 | 28,895,016 / 401,102 |
| Extra cost of original hash over direct | 3.127 / 3.121 | 3.025 / 3.072 | 21,600,000 / 300,000 | 21,600,000 / 300,000 |

These are measured marginal costs. Cache accesses, RC and code generation interact. For instance the boxed probe takes 57.448 / 56.184 ms CPU for 0.3.0 / 0.3.1, exceeding the production controls by 3.423 / 5.164 ms. Avoid adding those probe deltas to predict a production speedup. CPU sampling (`--profile=cpu`) saw hash_str in 8/23 and 7/14 samples respectively, too sparse for precise attribution. The timings above use uninstrumented release binaries.

With `--profile=alloc,rc` at sample rate 1, production lost 100,000 allocations (19.96%) and 4,000,000 managed bytes (12.16%). RC increments rose from 500,003 to 600,003, decrements stayed at 1,001,022 and destroys fell from 501,020 to 401,020. The single boundary value is never read on these lines, so first() makes zero lazy slices. The two-parameter charset uses a shared string. The second parameter accounts for the removed 4 MB. The remaining 200,000 essence slices consume 12.8 MB. SSA still emits `pion_alloc_uninit(w 56, w 4100, l 55)` for the success payload in media_params, 80 managed bytes per result including overhead. The deferred essence experiment enlarged the payload and every consumer still requested the string. Rust mime 0.3.18 owns a dynamic source and returns a borrowed essence from it. Pion returns a String. Slicing and boxing together cost about 6.94 ms CPU in the candidate probe. That is comparable to the observed Rust gap, but the probe does not isolate equivalent Rust costs or prove the entire difference comes from ownership.

### Reproduction and checks

Compare `5839904e` and `b97b5921` on Linux x86-64, Ryzen 7 PRO 8845HS with Pion `7174faf9` release, locked Rust 1.100.0 release (mime 0.3.18, infer 0.16.0) and Go 1.27.0. Use the preceding dynamic recipe unchanged (50,390 B), the repository corpus generator, original driver and zero_copy_bench.py. The extra control repeats LF-terminated `model/mesh{i}; x-seed=q{i}; y-unit="u{i}"` for decimal i = 0…999, with 200 passes. Its candidate executable was byte-identical to the final build. Tests also read both unknown parameters. The four other guards use the original driver.

Each group ran under `flock /tmp/pion-packages-bench.lock` and `taskset -c 6`. scripts/bench_compare.py rotated the starting implementation with one excluded warmup. Its wait4 helper was extended to measure CLOCK_MONOTONIC from fork through wait and child user + system time. Peak RSS comes from the same helper. Every measured and warmup stdout matched within each reported group. Log ratios use paired Student t with rounds − 1 degrees of freedom, per-comparison two-sided 95% intervals and one-sided 95% lower bounds. Values above one favor the candidate. High host load particularly affected wall results.

All 50 mime and 22 email tests passed on Native and Wasm32 in dev and release. The shared MediaType smoke ran eight threads × 1,000 iterations with zero errors. Lean extraction produced 12 functions and a zero-byte diff. Format, check, Wasm smoke build, catalog, path dependencies and index compatibility passed with four existing unrelated baseline entries and no email warning.

### Paired speed ratios

| Input | Reference / candidate | Wall [95% CI] LB95 | CPU [95% CI] LB95 |
|---|---|---:|---:|
| Dynamic direct | 0.3.0 | 1.0773 [0.9762, 1.1889] 0.9923 | 1.0621 [1.0534, 1.0709] 1.0548 |
| Dynamic direct | Rust | 0.8705 [0.7827, 0.9682] 0.7966 | 0.8670 [0.8605, 0.8735] 0.8615 |
| Dynamic direct | Go | 2.0524 [1.8757, 2.2456] 1.9039 | 2.0973 [2.0712, 2.1237] 2.0755 |
| Unregistered direct | 0.3.0 | 1.0944 [0.9742, 1.2293] 0.9935 | 1.0465 [1.0292, 1.0642] 1.0321 |
| Unregistered direct | Rust | 0.8578 [0.7701, 0.9554] 0.7843 | 0.8084 [0.7929, 0.8241] 0.7955 |
| Unregistered direct | Go | 2.6090 [2.3775, 2.8631] 2.4151 | 2.5036 [2.4626, 2.5453] 2.4694 |
| Ten direct | 0.3.0 | 1.0565 [1.0080, 1.1074] 1.0157 | 1.0156 [1.0082, 1.0230] 1.0094 |
| Ten direct | Rust | 1.1431 [1.0826, 1.2070] 1.0922 | 1.1252 [1.1128, 1.1378] 1.1148 |
| Ten direct | Go | 3.1187 [2.9478, 3.2996] 2.9750 | 3.0916 [3.0592, 3.1242] 3.0645 |
| Ten original | 0.3.0 | 1.0242 [0.9782, 1.0722] 0.9856 | 1.0201 [1.0117, 1.0285] 1.0131 |
| Ten original | Rust | 1.0308 [0.9760, 1.0888] 0.9847 | 0.9969 [0.9899, 1.0040] 0.9910 |
| Ten original | Go | 2.6838 [2.5731, 2.7992] 2.5909 | 2.6775 [2.6477, 2.7076] 2.6525 |
| headers_full | 0.3.0 | 0.9836 [0.9467, 1.0220] 0.9528 | 0.9924 [0.9596, 1.0264] 0.9651 |
| headers_full | Go | 1.3835 [1.3310, 1.4381] 1.3397 | 1.3852 [1.3348, 1.4376] 1.3432 |
| multipart | 0.3.0 | 1.0255 [0.9281, 1.1333] 0.9439 | 0.9982 [0.9763, 1.0205] 0.9800 |
| multipart | Go | 1.8021 [1.6573, 1.9596] 1.6809 | 1.8615 [1.8073, 1.9173] 1.8164 |
| qp | 0.3.0 | 1.0254 [1.0010, 1.0503] 1.0051 | 1.0143 [0.9907, 1.0385] 0.9946 |
| qp | Go | 1.6496 [1.6034, 1.6973] 1.6111 | 1.6385 [1.6011, 1.6767] 1.6073 |
| sniff | 0.3.0 | 0.9934 [0.9587, 1.0293] 0.9645 | 0.9955 [0.9609, 1.0313] 0.9667 |
| sniff | Rust | 1.5811 [1.4951, 1.6720] 1.5093 | 1.5582 [1.5248, 1.5924] 1.5304 |

### Whole-process measurements

| Input | Build | Wall median / min / p95 (ms) | CPU median (ms) | MB/s | Peak RSS (MB) |
|---|---|---:|---:|---:|---:|
| Dynamic direct | 0.3.0 | 61.428 / 54.428 / 112.673 | 57.690 | 164.06 | 1.92 |
| Dynamic direct | 0.3.1 | 57.482 / 52.424 / 91.992 | 54.200 | 175.32 | 1.92 |
| Dynamic direct | Rust | 49.957 / 44.930 / 92.000 | 46.743 | 201.73 | 2.27 |
| Dynamic direct | Go | 121.597 / 110.519 / 190.381 | 113.954 | 82.88 | 13.31 |
| Unregistered direct | 0.3.0 | 49.193 / 43.973 / 85.453 | 47.018 | 169.42 | 1.91 |
| Unregistered direct | candidate | 48.657 / 40.869 / 63.686 | 45.432 | 171.28 | 1.92 |
| Unregistered direct | Rust | 39.323 / 34.222 / 77.773 | 36.398 | 211.94 | 2.25 |
| Unregistered direct | Go | 121.729 / 107.133 / 190.871 | 112.710 | 68.46 | 9.99 |
| Ten direct | 0.3.0 | 26.125 / 22.798 / 53.703 | 24.700 | 231.96 | 1.92 |
| Ten direct | 0.3.1 | 25.724 / 20.283 / 45.438 | 24.469 | 235.58 | 1.92 |
| Ten direct | Rust | 29.584 / 23.503 / 50.091 | 27.537 | 204.84 | 2.26 |
| Ten direct | Go | 83.555 / 65.959 / 129.360 | 75.468 | 72.53 | 11.51 |
| Ten original | 0.3.0 | 29.159 / 25.961 / 45.251 | 27.915 | 207.82 | 1.92 |
| Ten original | 0.3.1 | 28.974 / 24.715 / 48.407 | 27.452 | 209.15 | 1.92 |
| Ten original | Rust | 28.957 / 26.323 / 50.428 | 27.212 | 209.28 | 2.27 |
| Ten original | Go | 79.042 / 67.762 / 117.821 | 73.144 | 76.67 | 13.20 |
| headers_full | 0.3.0 | 102.076 / 77.239 / 113.770 | 101.721 | 116.58 | 2.05 |
| headers_full | 0.3.1 | 102.476 / 79.452 / 121.796 | 99.811 | 116.12 | 2.05 |
| headers_full | Go | 141.223 / 100.359 / 166.367 | 138.337 | 84.26 | 13.34 |
| multipart | 0.3.0 | 67.966 / 56.091 / 113.782 | 65.011 | 771.77 | 59.45 |
| multipart | 0.3.1 | 66.766 / 56.846 / 106.953 | 64.591 | 785.64 | 59.37 |
| multipart | Go | 127.581 / 108.067 / 151.987 | 123.434 | 411.14 | 126.38 |
| qp | 0.3.0 | 74.489 / 69.510 / 80.147 | 73.325 | 225.23 | 48.71 |
| qp | 0.3.1 | 72.724 / 62.857 / 79.161 | 71.823 | 230.70 | 48.71 |
| qp | Go | 119.230 / 99.414 / 132.757 | 117.996 | 140.71 | 58.18 |
| sniff | 0.3.0 | 10.386 / 8.603 / 11.154 | 10.063 | 459.26 | 1.78 |
| sniff | 0.3.1 | 10.518 / 7.730 / 11.214 | 10.144 | 453.52 | 1.79 |
| sniff | Rust | 15.763 / 13.355 / 19.337 | 15.423 | 302.60 | 2.23 |

### Run checks

| Input | Rounds | Load averages before → after (1/5/15 min) | Stdout SHA-256 |
|---|---:|---|---|
| Dynamic direct | 51 | 44.24/41.94/37.00 → 41.12/41.39/36.90 | `afa00ba6d01d28b2b9a99fe8d017fbb9d07ac90c7d8f7651fc04f5c0b6f2435a` |
| Unregistered direct | 31 | 42.04/41.52/36.41 → 41.08/41.32/36.40 | `7376a2da02952a5388d72a2ca243b43f735b428fca87f8ede2fedad98cd85afa` |
| Ten direct | 101 | 39.83/41.11/36.84 → 39.16/40.94/36.88 | `b8e823b81e6f5cca03be4d98c61a840d24916cdf331841e2cf064cffbc7a7bb6` |
| Ten original | 101 | 39.16/40.94/36.88 → 38.53/40.69/36.88 | `b8e823b81e6f5cca03be4d98c61a840d24916cdf331841e2cf064cffbc7a7bb6` |
| headers_full | 31 | 38.53/40.69/36.88 → 35.12/39.83/36.66 | `549e031f7958ce5eb731bb7517877082c7bc83ba1a3de8b1eea76fe6b0f5e55c` |
| multipart | 31 | 35.12/39.83/36.66 → 34.54/39.54/36.60 | `792007fefaba0ec5c328a7a9142c02d667d6ddd0dc58658935440ecc48101e39` |
| qp | 31 | 34.54/39.54/36.60 → 33.22/39.19/36.50 | `7680fc8584f4cf31ba330eeed449ffca494efff3c06efee79d148707bd1862bd` |
| sniff | 31 | 33.22/39.19/36.50 → 32.56/38.95/36.44 | `58428bd96f4707549477eb91fc02e793a497fabf19415d34b2c81cabdd3d7526` |
| Isolated changes | 31 | 48.69/42.28/36.19 → 43.13/41.44/36.04 | `afa00ba6d01d28b2b9a99fe8d017fbb9d07ac90c7d8f7651fc04f5c0b6f2435a` |
| Flag combinations | 41 | 43.16/41.52/36.16 → 43.69/41.78/36.39 | `afa00ba6d01d28b2b9a99fe8d017fbb9d07ac90c7d8f7651fc04f5c0b6f2435a` |
| Terminal offset check | 41 | 42.48/41.59/36.38 → 42.04/41.52/36.41 | `afa00ba6d01d28b2b9a99fe8d017fbb9d07ac90c7d8f7651fc04f5c0b6f2435a` |
| Combined probes | 31 | 29.70/37.87/36.13 → 26.57/36.62/35.76 | `afa00ba6d01d28b2b9a99fe8d017fbb9d07ac90c7d8f7651fc04f5c0b6f2435a` |
