# Native Folio 0.1.8 and sparse_strip 0.1.7

The measured release source is `50830d6baec7a181b85f88dae348dbd31e72d6b8` (C). B is `372ee05c638a69b4dd8dc3c8e471f1c654de2ecf`. A is the older `cb332355` comparison for affine. All Pion binaries use `eddb5a0ea176b6c93850fad48b804008354ca557` in release mode with flate 0.1.11. H is Hayro 0.9 at opt-level 3 and V is Vello CPU 0.3.0 with the u8 pipeline. The host was a Linux x86-64 Ryzen 7 PRO 8845HS.

C led H on 6/11 by estimate and 5/11 by LB95 for the 11 priority pages. C led V on 7/9 by estimate and 7/9 by LB95 for the nine matching standard modes. The curved stroke differs and is listed separately.

- **4** 0.8101 → 0.8259 ms (+0.0159 ms, +1.96%). B/C wall 1.0018× (LB95 0.9535), CPU 1.0077× (LB95 0.9645). H/C wall 0.7367×.
- **7** 8.6850 → 8.5474 ms (-0.1376 ms, -1.58%). B/C wall 1.0075× (LB95 0.9902), CPU 1.0085× (LB95 0.9945). H/C wall 0.6477×.
- **cold** 52.4878 → 56.3935 ms (+3.9057 ms, +7.44%). B/C wall 1.0115× (LB95 0.9765), CPU 1.0115× (LB95 0.9765). V/C wall 0.6144×.
- **affine** 66.0925 → 66.8391 ms (+0.7466 ms, +1.13%). B/C wall 1.0070× (LB95 0.9750), CPU 1.0068× (LB95 0.9748). V/C wall 0.6263×.
- **affine** 118.9003 → 101.4819 ms (-17.4184 ms, -14.65%). A/C wall 1.1667× (LB95 1.1132), CPU 1.1771× (LB95 1.1408).
- **long4095** 30.8460 → 30.4468 ms (-0.3993 ms, -1.29%). B/C wall 1.0445× (LB95 0.9908), CPU 1.0539× (LB95 1.0179). V/C wall 3.9846×.
- **long4098** 177.8584 → 26.7686 ms (-151.0898 ms, -84.95%). B/C wall 6.3875× (LB95 6.0880), CPU 6.4783× (LB95 6.2926). V/C wall 4.3047×.
- **moving** 179.8227 → 173.9089 ms (-5.9138 ms, -3.29%). B/C wall 1.0489× (LB95 0.9897), CPU 1.0337× (LB95 0.9985). V/C wall 0.7139×.
- **competing** 311.5125 → 288.0862 ms (-23.4264 ms, -7.52%). B/C wall 1.0537× (LB95 0.9951), CPU 1.0114× (LB95 0.9858). V/C wall 0.9342×.

Reverse LB95 above one against earlier Pion builds occurred in 44 B/C wall 0.9219 (reverse LB95 1.0086). A bound crossing one leaves the direction unresolved.

Across cases, the equal-weight geometric means of paired B/C ratios were 1.0017 wall and 1.0037 CPU on the 11 priority pages, 1.0204 and 1.0202 on nine matching strip modes, and 1.6479 and 1.6345 on four stress cases. The large stress gain is concentrated in long4098. The primary wall medians for page 4, cold and affine increased despite small favorable paired estimates.

The initial guard 44 wall signal did not repeat in two independent 31-pair checks (B/C 1.0303 and 1.0094). The competing CPU signal against Legacy also failed to repeat (Legacy/C 0.9973 and 0.9910). Small costs remain possible. Across separate runs, affine clearly improved over A but did not consistently improve over B. Pages 4 and 7 still trail Hayro. Cold, affine, moving and competing still trail Vello.

## Measurement and checks

Every timed invocation ran under the shared benchmark lock on logical CPU 12. A discarded round (i = −1) preceded 31 measured rounds per case. Pairs alternate, triplets cycle through all six orders and five-way stress runs rotate through forward and reverse orders. Each invocation checks SHA-256 of the full stdout record against its reference, including the RGBA digest. The separately recorded V curved stroke is checked against its own digest. Input PDF SHA-256 is checked before each batch. The standard modes also ran through `scripts/bench_compare.py` with one warm-up and five rounds, including V on matching outputs only.

Strip wall time covers a 400-frame process including the final hash. PDF wall time is mean render time within a process, omitting the first render. The first render supplies the digest. There were 16 renders on page 4, three on 41 and six elsewhere. CPU is user plus system time from wait4 for the entire invocation, including startup and checksums. Compare CPU ratios within a row. Rates use the median wall time. Peak RSS is the largest of three independent output-checked runs under /usr/bin/time, avoiding the Python launcher's RSS floor.

Ratios divide the first implementation's time by the second's in each round. GM is the exponential of the mean log ratio. The two-sided 95% interval and one-sided lower bounds use Student t with 30 degrees of freedom on the log scale. Reverse LB95 applies to the reciprocal. These are per-comparison intervals without multiplicity correction. A ratio above one favors the denominator.

All 77 B and C PDF records matched exactly. Each native and Wasm32 dev and release configuration passed 778 tests in eight packages. Eight Wasm32 smoke runs passed. Three eight-thread checks reported wrong=0. The full workspace passed 11,145 tests. Public declarations were unchanged, with no World or mutable-global annotations in library code. Catalog, path and Folio dependency checks passed. Index compatibility retained four known warnings.

## Admission and geometry

The pool still holds at most 433,152 payload bytes. A path first needs 52 bytes per verb. Its actual cost includes another eight bytes per strip and one per coverage byte. A miss evicts the old payload before charging a new one. Paths too large even for the initial check consume no slot. The next frame reset removes unused tail entries. A test covers both kinds of rejection, a hit that bypasses flattening, replacement and release.

C enables byte admission. Legacy restores only the old element cutoff on C. Off disables all frame slots on C. A separate instrumented build counted hits, peak and final payload bytes. Timing binaries have no counters. The three-draw competing scene has 1,200 attempts. All others have 400.

| Scene | Build | Hits / attempts | Hit rate | Peak B | Final B | Peak RSS MiB |
|---|---|---:|---:|---:|---:|---:|
| long4095 | C | 399/400 | 99.75% | 247152 | 247152 | 3.484 |
| long4098 | C | 399/400 | 99.75% | 247332 | 247332 | 3.406 |
| moving | C | 0/400 | 0.00% | 247204 | 0 | 3.426 |
| competing | C | 399/1200 | 33.25% | 247204 | 247204 | 3.527 |
| long4095 | Off | 0/400 | 0.00% | 0 | 0 | 3.277 |
| long4098 | Off | 0/400 | 0.00% | 0 | 0 | 3.094 |
| moving | Off | 0/400 | 0.00% | 0 | 0 | 3.219 |
| competing | Off | 0/1200 | 0.00% | 0 | 0 | 3.344 |
| long4095 | Legacy | 399/400 | 99.75% | 247152 | 247152 | 3.531 |
| long4098 | Legacy | 0/400 | 0.00% | 0 | 0 | 3.027 |
| moving | Legacy | 0/400 | 0.00% | 247204 | 0 | 3.379 |
| competing | Legacy | 399/1200 | 33.25% | 247204 | 247204 | 3.695 |
| long4095 | B | 399/400 | 99.75% | 247152 | 247152 | 3.422 |
| long4098 | B | 0/400 | 0.00% | 0 | 0 | 3.102 |
| moving | B | 0/400 | 0.00% | 247204 | 0 | 3.355 |
| competing | B | 399/1200 | 33.25% | 247204 | 247204 | 3.555 |

The two paths have 4,096 and 4,099 verbs including close. Their payloads differ by 180 B. To separate geometry from policy, compare the two shapes with caching off, then switch admission on the same shape. The shape comparison is descriptive because each scene used its own batch.

With caching disabled, wall medians were 178.9428 and 172.2597 ms (-6.6830 ms, -3.73%). Legacy/C for long4098 was 6.4111×. Off/C was 6.6781×.

With caching disabled, cpu medians were 173.8060 and 167.9600 ms (-5.8460 ms, -3.36%). Legacy/C for long4098 was 6.4677×. Off/C was 6.4771×.

moving had identical admission counts under Legacy and C. Legacy/C wall GM 1.0389×, CI [0.9570, 1.1277], reverse LB95 0.8991. Legacy/C cpu GM 1.0097×, CI [0.9529, 1.0699], reverse LB95 0.9439. Off/C wall GM 0.9988×, CI [0.9407, 1.0605], reverse LB95 0.9525. Off/C cpu GM 0.9948×, CI [0.9490, 1.0428], reverse LB95 0.9667.

competing had identical admission counts under Legacy and C. Legacy/C wall GM 0.9798×, CI [0.9236, 1.0394], reverse LB95 0.9717. Legacy/C cpu GM 0.9594×, CI [0.9340, 0.9856], reverse LB95 1.0193. Off/C wall GM 1.3692×, CI [1.2842, 1.4598], reverse LB95 0.6925. Off/C cpu GM 1.3391×, CI [1.2929, 1.3870], reverse LB95 0.7253.

## Hot paths and discarded experiments

Before changing source, SIGPROF sampled release B at a requested 1 ms interval. Shared-library addresses were left unattributed. The strip samples used 4,800 frames. Pages 4 and 7 used 2,000 and 150 renders respectively. The counts below are exclusive samples, including startup and digest work. A short profile can miss small effects.

| Case | Samples | Most frequent symbols |
|---|---:|---|
| cold | 175 | `pion_simd_strip_line4` 45 (25.7%), `Flattener::flatten_cubic` 22 (12.6%), `Tiles::make_tiles` 18 (10.3%), `strip_render` 16 (9.1%), `black_mask_row` 11 (6.3%), `Tiles::merge_sort_tiles` 11 (6.3%) |
| affine | 121 | `pion_simd_strip_line4` 31 (25.6%), `Flattener::flatten_cubic` 13 (10.7%), `Tiles::make_tiles` 11 (9.1%), `Tiles::merge_sort_tiles` 9 (7.4%), `pion_simd_strip_flush16` 7 (5.8%), `strip_render` 6 (5.0%) |
| moving | 305 | `pion_simd_strip_line4` 131 (43.0%), `Tiles::make_tiles` 35 (11.5%), `Tiles::radix_sort_tiles` 24 (7.9%), `strip_render` 23 (7.5%), `StripGenerator::flatten_fill` 17 (5.6%), `pion_simd_strip_flush16` 15 (4.9%) |
| competing | 738 | `pion_simd_strip_line4` 330 (44.7%), `Tiles::make_tiles` 85 (11.5%), `Tiles::radix_sort_tiles` 77 (10.4%), `strip_render` 40 (5.4%), `main` 34 (4.6%), `pion_simd_strip_flush16` 30 (4.1%) |
| 4 | 274 | `ContentParser::next_op` 51 (18.6%), `hex32` 19 (6.9%), `rect_render` 13 (4.7%), `intersect_alpha` 12 (4.4%), `intersect_with` 11 (4.0%), `Fine::row_masks` 9 (3.3%) |
| 7 | 357 | `pion_simd_strip_line4` 52 (14.6%), `ko_eval_err` 48 (13.4%), `Tiles::make_tiles` 36 (10.1%), `ContentParser::next_op` 29 (8.1%), `kurbo_solve_itp` 12 (3.4%), `Flattener::flatten_cubic` 9 (2.5%) |

The largest cost on moving and competing paths is the pinned runtime’s four-lane coverage primitive. This release leaves its arithmetic intact. Dense tile lists use viewport-sized histograms with checked indices, saving the preliminary extrema pass. The full-key order check and merge fallback remain. New rows without culled edges start from a zeroed mask. Black spans pack two adjacent pixels per store. Cubic subdivision skips the unused initial point and relies on the caller’s verified output range.

Page 4 spends time in content parsing, clipped bands and rectangle coverage. The interpreter now compares directly against non-NaN bounding-box accumulators, retaining the original signed-zero tie rules. Page 7 also exercises cubic offsets. Refinement shares endpoints and tangent lengths across proposals, reuses the residual buffer and stops as soon as a proposal cannot improve the maximum error. Failed proposals end refinement and subdivision initializes its own samples. These changes do not close the gaps to Hayro on 4 and 7 or to Vello on cold and affine.

An 11-pair pilot combining a two-row shortcut with insertion sorting up to 32 tiles measured moving B/trial CPU at 0.9724×. Both changes were removed. Keeping local references to parser arrays and a separate trial locating both decimal delimiters in one word did not consistently improve 4 and 7. Both were dropped. Pilot builds mixed changes and ran under variable load, so their ratios cannot identify a single cause.

## Affine and repeated measurements

The earlier 11.09% affine median increase came from a different comparison. This run checks the older A directly and also disables the entire frame lookup in C (D) to test miss bookkeeping. In affine, the scale changes every frame, so matching fails at the transform check. The old payload is released once, and each changed hint delays admission. The path has four verbs throughout, well below both limits. The comparison tests the cost of the slot logic as a whole. It cannot reconstruct scheduler activity in the earlier run.

Four implementations, rotating order

| Case | Clock | Pair | First ms | Second ms | Median change | GM | 95% CI | LB95 | Reverse LB95 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| affine | wall | A/C | 97.6840 | 91.1728 | -6.5112 (-6.67%) | 1.1335 | [1.0455, 1.2288] | 1.0599 | 0.8250 |
| affine | cpu | A/C | 97.4430 | 90.6260 | -6.8170 (-7.00%) | 1.1051 | [1.0304, 1.1851] | 1.0427 | 0.8538 |
| affine | wall | B/C | 82.7696 | 91.1728 | +8.4031 (+10.15%) | 0.9762 | [0.9176, 1.0385] | 0.9272 | 0.9730 |
| affine | cpu | B/C | 82.5110 | 90.6260 | +8.1150 (+9.84%) | 0.9714 | [0.9151, 1.0310] | 0.9244 | 0.9797 |
| affine | wall | D/C | 88.6459 | 91.1728 | +2.5268 (+2.85%) | 0.9807 | [0.9300, 1.0341] | 0.9384 | 0.9757 |
| affine | cpu | D/C | 88.4350 | 90.6260 | +2.1910 (+2.48%) | 0.9808 | [0.9321, 1.0321] | 0.9401 | 0.9773 |

Separate alternating pairs

| Case | Clock | Pair | First ms | Second ms | Median change | GM | 95% CI | LB95 | Reverse LB95 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| cold | wall | B/C | 95.7652 | 92.8115 | -2.9537 (-3.08%) | 1.0257 | [0.9984, 1.0537] | 1.0030 | 0.9533 |
| cold | cpu | B/C | 91.4190 | 89.5900 | -1.8290 (-2.00%) | 1.0315 | [1.0105, 1.0529] | 1.0140 | 0.9531 |
| affine | wall | B/C | 91.2530 | 85.3146 | -5.9384 (-6.51%) | 1.0136 | [0.9734, 1.0554] | 0.9801 | 0.9540 |
| affine | cpu | B/C | 90.9820 | 85.0740 | -5.9080 (-6.49%) | 1.0277 | [1.0010, 1.0552] | 1.0055 | 0.9519 |
| 4 | wall | B/C | 0.7014 | 0.7363 | +0.0349 (+4.98%) | 1.0084 | [0.9379, 1.0841] | 0.9494 | 0.9338 |
| 4 | cpu | B/C | 14.5320 | 15.2880 | +0.7560 (+5.20%) | 1.0172 | [0.9755, 1.0608] | 0.9824 | 0.9494 |
| 7 | wall | B/C | 13.4900 | 12.8568 | -0.6332 (-4.69%) | 1.0356 | [0.9900, 1.0832] | 0.9975 | 0.9302 |
| 7 | cpu | B/C | 85.3670 | 83.3800 | -1.9870 (-2.33%) | 1.0236 | [1.0084, 1.0389] | 1.0110 | 0.9650 |

The historical #366 comparison used 3bb26f8b (P) and the source now represented by B. Its initial wall medians were 101.7463 and 113.0299 ms, with CPU medians 101.473 and 112.208 ms. B lost 19/31 wall and 21/31 CPU pairs. P/B CPU GM was 0.9278 when P ran first and 0.9637 when B ran first. Both orders were slower, and the CPU result rules out an explanation based solely on time off CPU. The following two runs had CPU GMs of 1.0209 and 1.0104 and both CPU medians fell below 72 ms. The historical logs contain no frequency or sibling-core counters, so they cannot establish the cause.

The only #366 change in the generator compared pairs of coordinates. The transform comparison precedes that loop and fails when scale changes. The new byte cutoff has the same eligibility for this short path in every frame. In the current main batch, B/C wall GM was 1.0564 when B ran first and 0.9568 when C ran first. One exploratory paired run with byte-identical binaries also had a reverse wall LB95 of 1.0044 while CPU favored C (B/C LB95 1.0039). Its maximum wall minus CPU delays were 51.5 ms for B and 133.7 ms for C. This is a reason to check both clocks and orders.

Fresh reproduction with P, B and C

| Case | Clock | Pair | First ms | Second ms | Median change | GM | 95% CI | LB95 | Reverse LB95 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| affine | wall | P/B | 122.9829 | 121.4940 | -1.4889 (-1.21%) | 1.0429 | [0.9844, 1.1049] | 0.9940 | 0.9139 |
| affine | cpu | P/B | 113.7160 | 112.2780 | -1.4380 (-1.26%) | 1.0015 | [0.9822, 1.0212] | 0.9855 | 0.9824 |
| affine | wall | P/C | 122.9829 | 119.7012 | -3.2817 (-2.67%) | 1.0569 | [1.0021, 1.1146] | 1.0112 | 0.9053 |
| affine | cpu | P/C | 113.7160 | 111.3710 | -2.3450 (-2.06%) | 1.0110 | [0.9887, 1.0338] | 0.9925 | 0.9710 |
| affine | wall | B/C | 121.4940 | 119.7012 | -1.7928 (-1.48%) | 1.0134 | [0.9586, 1.0714] | 0.9676 | 0.9422 |
| affine | cpu | B/C | 112.2780 | 111.3710 | -0.9070 (-0.81%) | 1.0095 | [0.9943, 1.0248] | 0.9969 | 0.9783 |

The primary stress batch showed a competing CPU penalty against Legacy (Legacy/C 0.9594, reverse LB95 1.0193) even though both retained exactly the same entries. Two independent alternating pair checks follow, starting in opposite orders. The second covered competing alone.

| Case | Clock | Pair | First ms | Second ms | Median change | GM | 95% CI | LB95 | Reverse LB95 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| competing | wall | Legacy/C | 429.9653 | 424.9634 | -5.0019 (-1.16%) | 1.0403 | [0.9581, 1.1294] | 0.9715 | 0.8978 |
| competing | cpu | Legacy/C | 378.3750 | 384.6390 | +6.2640 (+1.66%) | 0.9973 | [0.9755, 1.0196] | 0.9791 | 0.9845 |
| moving | wall | Legacy/C | 200.2434 | 201.1162 | +0.8728 (+0.44%) | 0.9945 | [0.9226, 1.0720] | 0.9344 | 0.9447 |
| moving | cpu | Legacy/C | 173.9950 | 175.7630 | +1.7680 (+1.02%) | 0.9895 | [0.9606, 1.0193] | 0.9654 | 0.9860 |

| Case | Clock | Pair | First ms | Second ms | Median change | GM | 95% CI | LB95 | Reverse LB95 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| competing | wall | Legacy/C | 351.4893 | 359.3396 | +7.8504 (+2.23%) | 1.0049 | [0.9519, 1.0609] | 0.9607 | 0.9513 |
| competing | cpu | Legacy/C | 346.0320 | 346.6630 | +0.6310 (+0.18%) | 0.9910 | [0.9710, 1.0115] | 0.9743 | 0.9920 |

## Guard 44

The primary batch showed a reverse wall LB95 of 1.0086 on 44. CPU did not confirm it. Whole-process wall minus CPU exceeded 50 ms for 5/31 B and 8/31 C runs, with maxima of 123.8 and 746.3 ms. The asymmetry may affect wall time. It cannot by itself establish the cause. Two independent 31-pair runs in opposite starting orders follow.

| Case | Clock | Pair | First ms | Second ms | Median change | GM | 95% CI | LB95 | Reverse LB95 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| 44 | wall | B/C | 39.7962 | 37.6334 | -2.1628 (-5.43%) | 1.0303 | [0.9945, 1.0674] | 1.0005 | 0.9425 |
| 44 | cpu | B/C | 284.4700 | 267.5150 | -16.9550 (-5.96%) | 1.0250 | [0.9962, 1.0546] | 1.0010 | 0.9528 |

| Case | Clock | Pair | First ms | Second ms | Median change | GM | 95% CI | LB95 | Reverse LB95 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| 44 | wall | B/C | 49.2674 | 48.9160 | -0.3514 (-0.71%) | 1.0094 | [0.9108, 1.1187] | 0.9267 | 0.9096 |
| 44 | cpu | B/C | 343.3800 | 327.4980 | -15.8820 (-4.63%) | 1.0154 | [0.9638, 1.0698] | 0.9724 | 0.9430 |

The competing CPU penalty did not repeat. Legacy/C CPU was 0.9973 and 0.9910 in the two new runs, so a small cost is still plausible. Moving had no hits. Its primary Off/C CPU ratio of 0.9948 suggests roughly half a percent overhead with a wide interval. Disabling slots in affine gave D/C of 0.9807 wall and 0.9808 CPU. Both intervals cross one.

The new P/B affine comparison was 1.0429 wall and 1.0015 CPU. The historical regression did not reproduce. C improved on A on both clocks. Against B the primary result and alternating repeat favored C on both clocks, while the four-way run favored B. None of the formal B/C affine runs established a slowdown. They do not establish a consistent speedup either. The repeat favored C on CPU for page 7 and both clocks for cold. Page 4 remains unresolved.

The guard 44 slowdown did not repeat. The two further B/C wall estimates were 1.0303 and 1.0094, with CPU ratios 1.0250 and 1.0154. The initial result remains in the main table.

## Same-output PDF pages

| Scene | Build | Wall min / median / p95 ms | CPU min / median / p95 ms | Pages or frames/s | RSS MiB |
|---|---|---:|---:|---:|---:|
| 4 | B | 0.5418 / 0.8101 / 1.0140 | 11.5690 / 16.7150 / 20.7130 | 1234.5 | 4.328 |
| 4 | C | 0.5610 / 0.8259 / 1.0441 | 11.8590 / 16.8700 / 21.2020 | 1210.8 | 4.398 |
| 4 | H | 0.4241 / 0.5911 / 0.7333 | 10.7050 / 14.3860 / 17.5080 | 1691.8 | 6.461 |
| 7 | B | 8.2896 / 8.6850 / 10.8944 | 55.5720 / 58.6680 / 76.7290 | 115.1 | 7.535 |
| 7 | C | 8.0954 / 8.5474 / 12.3372 | 54.0580 / 57.4210 / 82.8380 | 117.0 | 7.504 |
| 7 | H | 5.3588 / 5.5468 / 6.4752 | 37.3110 / 39.1590 / 46.3020 | 180.3 | 8.078 |
| 18 | B | 7.3370 / 8.6108 / 10.3222 | 65.2290 / 73.6630 / 83.2720 | 116.1 | 14.398 |
| 18 | C | 7.6442 / 8.5812 / 11.8554 | 68.5420 / 73.1250 / 90.6310 | 116.5 | 14.309 |
| 18 | H | 8.2917 / 9.1039 / 10.9628 | 67.6880 / 74.6560 / 85.8080 | 109.8 | 19.148 |
| 31 | B | 5.1662 / 5.5770 / 9.3420 | 49.4540 / 52.7240 / 87.4440 | 179.3 | 13.078 |
| 31 | C | 5.0358 / 5.3938 / 9.0136 | 48.6520 / 51.6950 / 86.7940 | 185.4 | 13.184 |
| 31 | H | 4.9105 / 5.6776 / 8.4831 | 46.9690 / 50.7300 / 76.5090 | 176.1 | 15.426 |
| 32 | B | 3.7614 / 3.8878 / 4.5558 | 36.1830 / 37.8470 / 40.5680 | 257.2 | 11.504 |
| 32 | C | 3.7840 / 3.8998 / 4.3940 | 36.3530 / 37.7330 / 40.8600 | 256.4 | 11.344 |
| 32 | H | 3.5492 / 3.7311 / 4.1986 | 33.4220 / 35.3320 / 40.6220 | 268.0 | 12.449 |
| 33 | B | 0.6136 / 0.6536 / 0.7430 | 18.1730 / 19.1130 / 20.2020 | 1530.0 | 9.641 |
| 33 | C | 0.6208 / 0.6732 / 0.8220 | 18.4730 / 19.1530 / 20.9720 | 1485.4 | 9.738 |
| 33 | H | 0.7477 / 0.8906 / 1.0710 | 17.9930 / 19.1320 / 20.9310 | 1122.8 | 11.445 |
| 39 | B | 1.2988 / 1.3542 / 1.5898 | 22.2960 / 23.1140 / 26.0020 | 738.4 | 10.273 |
| 39 | C | 1.2902 / 1.3768 / 1.5792 | 22.3870 / 23.2510 / 26.0440 | 726.3 | 10.211 |
| 39 | H | 1.5087 / 2.1736 / 2.6944 | 22.4810 / 26.6320 / 30.2650 | 460.1 | 12.746 |
| 42 | B | 3.5684 / 3.6266 / 3.9246 | 41.2780 / 42.2310 / 45.7340 | 275.7 | 12.121 |
| 42 | C | 3.5530 / 3.6230 / 3.6842 | 41.1780 / 42.0080 / 42.9500 | 276.0 | 12.070 |
| 42 | H | 2.4459 / 3.5717 / 3.9656 | 30.1830 / 38.5680 / 41.3140 | 280.0 | 13.781 |
| 66 | B | 13.6660 / 13.9144 / 14.3548 | 104.1210 / 105.7330 / 108.4580 | 71.9 | 14.352 |
| 66 | C | 13.7060 / 13.9496 / 14.3692 | 104.1610 / 105.7480 / 109.8530 | 71.7 | 14.391 |
| 66 | H | 14.0136 / 14.5449 / 15.1962 | 102.8220 / 106.2960 / 110.4120 | 68.8 | 20.148 |
| 67 | B | 14.1488 / 14.3176 / 14.8774 | 106.3570 / 108.0720 / 111.9720 | 69.8 | 14.531 |
| 67 | C | 14.1318 / 14.2828 / 14.8976 | 106.5470 / 107.6880 / 111.6340 | 70.0 | 14.523 |
| 67 | H | 14.4921 / 14.7870 / 15.2680 | 105.9130 / 107.5170 / 110.9230 | 67.6 | 20.203 |
| 68 | B | 13.1240 / 13.7300 / 20.9354 | 100.9510 / 104.7990 / 161.4890 | 72.8 | 14.398 |
| 68 | C | 13.0528 / 13.8562 / 20.7848 | 99.9860 / 106.5260 / 164.8830 | 72.2 | 14.531 |
| 68 | H | 14.2516 / 15.0590 / 22.8864 | 103.6670 / 109.6910 / 164.8820 | 66.4 | 20.148 |

| Case | Clock | Pair | First ms | Second ms | Median change | GM | 95% CI | LB95 | Reverse LB95 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| 4 | wall | B/C | 0.8101 | 0.8259 | +0.0159 (+1.96%) | 1.0018 | [0.9439, 1.0633] | 0.9535 | 0.9500 |
| 4 | cpu | B/C | 16.7150 | 16.8700 | +0.1550 (+0.93%) | 1.0077 | [0.9559, 1.0622] | 0.9645 | 0.9498 |
| 4 | wall | H/C | 0.5911 | 0.8259 | +0.2349 (+39.73%) | 0.7367 | [0.6988, 0.7767] | 0.7051 | 1.2991 |
| 4 | cpu | H/C | 14.3860 | 16.8700 | +2.4840 (+17.27%) | 0.8661 | [0.8252, 0.9090] | 0.8320 | 1.1092 |
| 7 | wall | B/C | 8.6850 | 8.5474 | -0.1376 (-1.58%) | 1.0075 | [0.9868, 1.0286] | 0.9902 | 0.9756 |
| 7 | cpu | B/C | 58.6680 | 57.4210 | -1.2470 (-2.13%) | 1.0085 | [0.9917, 1.0257] | 0.9945 | 0.9777 |
| 7 | wall | H/C | 5.5468 | 8.5474 | +3.0006 (+54.10%) | 0.6477 | [0.6256, 0.6706] | 0.6293 | 1.5001 |
| 7 | cpu | H/C | 39.1590 | 57.4210 | +18.2620 (+46.64%) | 0.6771 | [0.6548, 0.7003] | 0.6585 | 1.4362 |
| 18 | wall | B/C | 8.6108 | 8.5812 | -0.0296 (-0.34%) | 0.9912 | [0.9551, 1.0286] | 0.9611 | 0.9783 |
| 18 | cpu | B/C | 73.6630 | 73.1250 | -0.5380 (-0.73%) | 0.9946 | [0.9721, 1.0176] | 0.9759 | 0.9865 |
| 18 | wall | H/C | 9.1039 | 8.5812 | -0.5227 (-5.74%) | 1.0606 | [1.0236, 1.0989] | 1.0297 | 0.9155 |
| 18 | cpu | H/C | 74.6560 | 73.1250 | -1.5310 (-2.05%) | 1.0162 | [0.9901, 1.0430] | 0.9945 | 0.9630 |
| 31 | wall | B/C | 5.5770 | 5.3938 | -0.1832 (-3.28%) | 1.0194 | [0.9955, 1.0438] | 0.9995 | 0.9619 |
| 31 | cpu | B/C | 52.7240 | 51.6950 | -1.0290 (-1.95%) | 1.0112 | [0.9954, 1.0273] | 0.9981 | 0.9760 |
| 31 | wall | H/C | 5.6776 | 5.3938 | -0.2838 (-5.00%) | 0.9990 | [0.9575, 1.0424] | 0.9644 | 0.9662 |
| 31 | cpu | H/C | 50.7300 | 51.6950 | +0.9650 (+1.90%) | 0.9513 | [0.9165, 0.9873] | 0.9223 | 1.0192 |
| 32 | wall | B/C | 3.8878 | 3.8998 | +0.0120 (+0.31%) | 1.0050 | [0.9784, 1.0324] | 0.9828 | 0.9730 |
| 32 | cpu | B/C | 37.8470 | 37.7330 | -0.1140 (-0.30%) | 1.0010 | [0.9822, 1.0202] | 0.9854 | 0.9833 |
| 32 | wall | H/C | 3.7311 | 3.8998 | +0.1687 (+4.52%) | 0.9650 | [0.9427, 0.9879] | 0.9464 | 1.0163 |
| 32 | cpu | H/C | 35.3320 | 37.7330 | +2.4010 (+6.80%) | 0.9408 | [0.9212, 0.9608] | 0.9245 | 1.0446 |
| 33 | wall | B/C | 0.6536 | 0.6732 | +0.0196 (+3.00%) | 0.9748 | [0.9398, 1.0110] | 0.9456 | 0.9953 |
| 33 | cpu | B/C | 19.1130 | 19.1530 | +0.0400 (+0.21%) | 0.9944 | [0.9786, 1.0104] | 0.9813 | 0.9924 |
| 33 | wall | H/C | 0.8906 | 0.6732 | -0.2174 (-24.41%) | 1.3281 | [1.2723, 1.3864] | 1.2816 | 0.7266 |
| 33 | cpu | H/C | 19.1320 | 19.1530 | +0.0210 (+0.11%) | 0.9974 | [0.9820, 1.0131] | 0.9846 | 0.9897 |
| 39 | wall | B/C | 1.3542 | 1.3768 | +0.0226 (+1.67%) | 0.9878 | [0.9678, 1.0082] | 0.9711 | 0.9953 |
| 39 | cpu | B/C | 23.1140 | 23.2510 | +0.1370 (+0.59%) | 1.0005 | [0.9874, 1.0138] | 0.9896 | 0.9885 |
| 39 | wall | H/C | 2.1736 | 1.3768 | -0.7968 (-36.66%) | 1.5242 | [1.4465, 1.6060] | 1.4593 | 0.6282 |
| 39 | cpu | H/C | 26.6320 | 23.2510 | -3.3810 (-12.70%) | 1.1288 | [1.1000, 1.1583] | 1.1048 | 0.8671 |
| 42 | wall | B/C | 3.6266 | 3.6230 | -0.0036 (-0.10%) | 1.0095 | [0.9950, 1.0243] | 0.9974 | 0.9787 |
| 42 | cpu | B/C | 42.2310 | 42.0080 | -0.2230 (-0.53%) | 1.0120 | [0.9987, 1.0254] | 1.0009 | 0.9774 |
| 42 | wall | H/C | 3.5717 | 3.6230 | +0.0513 (+1.44%) | 0.9674 | [0.9342, 1.0019] | 0.9397 | 1.0040 |
| 42 | cpu | H/C | 38.5680 | 42.0080 | +3.4400 (+8.92%) | 0.9067 | [0.8876, 0.9263] | 0.8908 | 1.0835 |
| 66 | wall | B/C | 13.9144 | 13.9496 | +0.0352 (+0.25%) | 0.9978 | [0.9909, 1.0048] | 0.9921 | 0.9964 |
| 66 | cpu | B/C | 105.7330 | 105.7480 | +0.0150 (+0.01%) | 0.9978 | [0.9916, 1.0040] | 0.9926 | 0.9971 |
| 66 | wall | H/C | 14.5449 | 13.9496 | -0.5953 (-4.09%) | 1.0422 | [1.0337, 1.0508] | 1.0351 | 0.9529 |
| 66 | cpu | H/C | 106.2960 | 105.7480 | -0.5480 (-0.52%) | 1.0018 | [0.9944, 1.0093] | 0.9956 | 0.9920 |
| 67 | wall | B/C | 14.3176 | 14.2828 | -0.0348 (-0.24%) | 1.0048 | [0.9968, 1.0129] | 0.9982 | 0.9886 |
| 67 | cpu | B/C | 108.0720 | 107.6880 | -0.3840 (-0.36%) | 1.0035 | [0.9961, 1.0109] | 0.9973 | 0.9905 |
| 67 | wall | H/C | 14.7870 | 14.2828 | -0.5042 (-3.41%) | 1.0326 | [1.0267, 1.0385] | 1.0277 | 0.9639 |
| 67 | cpu | H/C | 107.5170 | 107.6880 | +0.1710 (+0.16%) | 0.9967 | [0.9902, 1.0032] | 0.9913 | 0.9979 |
| 68 | wall | B/C | 13.7300 | 13.8562 | +0.1262 (+0.92%) | 1.0202 | [0.9828, 1.0591] | 0.9890 | 0.9502 |
| 68 | cpu | B/C | 104.7990 | 106.5260 | +1.7270 (+1.65%) | 1.0092 | [0.9761, 1.0435] | 0.9816 | 0.9637 |
| 68 | wall | H/C | 15.0590 | 13.8562 | -1.2028 (-7.99%) | 1.0675 | [0.9845, 1.1574] | 0.9981 | 0.8759 |
| 68 | cpu | H/C | 109.6910 | 106.5260 | -3.1650 (-2.89%) | 1.0468 | [1.0239, 1.0702] | 1.0277 | 0.9379 |

## PDF guards

| Scene | Build | Wall min / median / p95 ms | CPU min / median / p95 ms | Pages or frames/s | RSS MiB |
|---|---|---:|---:|---:|---:|
| 41 | B | 421.3930 / 592.3275 / 1031.7125 | 1303.3830 / 1787.3220 / 1941.3900 | 1.7 | 19.199 |
| 41 | C | 402.9875 / 555.3110 / 672.5920 | 1242.7900 / 1684.7860 / 1923.7150 | 1.8 | 19.180 |
| 70 | B | 37.6492 / 52.2830 / 60.9510 | 273.9530 / 366.0440 / 384.9160 | 19.1 | 31.598 |
| 70 | C | 39.9134 / 52.7504 / 59.5474 | 296.3560 / 365.5310 / 380.3300 | 19.0 | 31.633 |
| 44 | B | 35.3992 / 45.7902 / 76.9752 | 252.8980 / 330.6220 / 416.3680 | 21.8 | 24.336 |
| 44 | C | 35.3070 / 54.2784 / 94.8420 | 251.9870 / 365.7880 / 417.2080 | 18.4 | 24.285 |

| Case | Clock | Pair | First ms | Second ms | Median change | GM | 95% CI | LB95 | Reverse LB95 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| 41 | wall | B/C | 592.3275 | 555.3110 | -37.0165 (-6.25%) | 1.0695 | [0.9847, 1.1616] | 0.9985 | 0.8730 |
| 41 | cpu | B/C | 1787.3220 | 1684.7860 | -102.5360 (-5.74%) | 1.0249 | [0.9880, 1.0631] | 0.9942 | 0.9465 |
| 70 | wall | B/C | 52.2830 | 52.7504 | +0.4674 (+0.89%) | 1.0165 | [0.9740, 1.0608] | 0.9811 | 0.9495 |
| 70 | cpu | B/C | 366.0440 | 365.5310 | -0.5130 (-0.14%) | 1.0047 | [0.9782, 1.0320] | 0.9826 | 0.9734 |
| 44 | wall | B/C | 45.7902 | 54.2784 | +8.4882 (+18.54%) | 0.9219 | [0.8445, 1.0063] | 0.8571 | 1.0086 |
| 44 | cpu | B/C | 330.6220 | 365.7880 | +35.1660 (+10.64%) | 0.9919 | [0.9577, 1.0274] | 0.9634 | 0.9791 |

## Standard strip modes

The curved stroke is shown for diagnostics only. A, B and C agree on all ten modes. V agrees on nine.

| Scene | Build | Wall min / median / p95 ms | CPU min / median / p95 ms | Pages or frames/s | RSS MiB |
|---|---|---:|---:|---:|---:|
| cold | B | 49.1292 / 52.4878 / 72.3499 | 48.9780 / 52.3080 / 72.0270 | 7620.8 | 2.652 |
| cold | C | 48.8966 / 56.3935 / 66.1814 | 48.7450 / 56.2220 / 66.0110 | 7093.0 | 2.801 |
| cold | V | 29.2325 / 31.6422 / 43.9542 | 29.0810 / 31.4640 / 43.7380 | 12641.4 | 3.504 |
| affine | B | 60.2046 / 66.0925 / 97.0117 | 60.0290 / 65.8820 / 96.7070 | 6052.1 | 2.793 |
| affine | C | 60.1096 / 66.8391 / 79.7507 | 59.9210 / 66.5790 / 79.4490 | 5984.5 | 2.773 |
| affine | V | 36.6443 / 41.0288 / 52.7056 | 36.4680 / 40.8560 / 52.4600 | 9749.2 | 3.555 |
| long | B | 12.2763 / 13.3369 / 15.5436 | 12.1420 / 13.1830 / 15.3830 | 29992.0 | 3.387 |
| long | C | 11.7860 / 12.6597 / 15.3234 | 11.6280 / 12.4920 / 15.1750 | 31596.2 | 3.523 |
| long | V | 70.6601 / 73.6661 / 87.8925 | 70.4620 / 73.4500 / 87.6580 | 5429.9 | 3.840 |
| stroke | B | 19.1164 / 20.2247 / 22.5737 | 18.9710 / 20.0570 / 22.3660 | 19777.8 | 2.809 |
| stroke | C | 18.7629 / 19.7357 / 21.3755 | 18.6090 / 19.5800 / 21.1850 | 20267.8 | 2.887 |
| stroke | V | 38.7334 / 40.3588 / 45.5367 | 38.5480 / 40.1630 / 45.2560 | 9911.1 | 3.625 |
| fill | B | 13.9381 / 14.2945 / 15.5523 | 13.8050 / 14.1440 / 15.3910 | 27982.9 | 2.766 |
| fill | C | 13.5595 / 14.1655 / 16.9950 | 13.4340 / 14.0200 / 16.8200 | 28237.7 | 2.762 |
| fill | V | 35.8670 / 37.0913 / 43.0203 | 35.7150 / 36.9250 / 42.8630 | 10784.2 | 3.512 |
| clip | B | 29.6310 / 30.9726 / 33.3427 | 29.4620 / 30.8230 / 33.1680 | 12914.6 | 2.832 |
| clip | C | 28.7331 / 30.0479 / 38.9764 | 28.5660 / 29.8800 / 38.7830 | 13312.1 | 2.859 |
| clip | V | 50.0266 / 51.8095 / 55.8218 | 49.8620 / 51.6290 / 55.6290 | 7720.6 | 3.535 |
| raster | B | 6.9409 / 7.2236 / 9.8200 | 6.7920 / 7.1010 / 9.6050 | 55374.3 | 2.703 |
| raster | C | 6.6037 / 6.9325 / 8.6596 | 6.5040 / 6.8050 / 8.4940 | 57698.9 | 2.762 |
| raster | V | 11.6173 / 12.2852 / 19.6629 | 11.4960 / 12.1410 / 19.4720 | 32559.5 | 3.531 |
| alias | B | 14.1043 / 15.2598 / 17.5452 | 13.9460 / 15.1040 / 17.3920 | 26212.6 | 2.754 |
| alias | C | 13.9243 / 14.9792 / 17.4317 | 13.7860 / 14.8170 / 17.2710 | 26703.8 | 2.777 |
| alias | V | 37.4473 / 38.7539 / 47.9344 | 37.2800 / 38.5540 / 47.7280 | 10321.5 | 3.555 |
| blend | B | 41.9854 / 49.2394 / 91.6297 | 41.8190 / 49.0430 / 84.8110 | 8123.6 | 2.996 |
| blend | C | 42.2568 / 45.0700 / 85.6028 | 42.0990 / 44.9000 / 79.8870 | 8875.1 | 3.008 |
| blend | V | 67.1587 / 71.7026 / 138.6751 | 66.9630 / 71.4900 / 131.5620 | 5578.6 | 3.711 |
| stroke-curves | B | 33.0346 / 41.2054 / 74.3785 | 29.8620 / 35.5160 / 41.7320 | 9707.5 | 2.738 |
| stroke-curves | C | 27.1243 / 38.8618 / 58.5591 | 26.0980 / 35.2010 / 40.6910 | 10292.9 | 2.648 |
| stroke-curves | V | 136.9001 / 148.5530 / 249.6351 | 127.7260 / 141.1990 / 148.9080 | 2692.6 | 3.766 |

| Case | Clock | Pair | First ms | Second ms | Median change | GM | 95% CI | LB95 | Reverse LB95 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| cold | wall | B/C | 52.4878 | 56.3935 | +3.9057 (+7.44%) | 1.0115 | [0.9695, 1.0552] | 0.9765 | 0.9545 |
| cold | cpu | B/C | 52.3080 | 56.2220 | +3.9140 (+7.48%) | 1.0115 | [0.9695, 1.0552] | 0.9765 | 0.9545 |
| cold | wall | V/C | 31.6422 | 56.3935 | +24.7514 (+78.22%) | 0.6144 | [0.5972, 0.6320] | 0.6001 | 1.5899 |
| cold | cpu | V/C | 31.4640 | 56.2220 | +24.7580 (+78.69%) | 0.6131 | [0.5960, 0.6306] | 0.5989 | 1.5933 |
| affine | wall | B/C | 66.0925 | 66.8391 | +0.7466 (+1.13%) | 1.0070 | [0.9687, 1.0467] | 0.9750 | 0.9616 |
| affine | cpu | B/C | 65.8820 | 66.5790 | +0.6970 (+1.06%) | 1.0068 | [0.9685, 1.0466] | 0.9748 | 0.9618 |
| affine | wall | V/C | 41.0288 | 66.8391 | +25.8103 (+62.91%) | 0.6263 | [0.6095, 0.6435] | 0.6123 | 1.5611 |
| affine | cpu | V/C | 40.8560 | 66.5790 | +25.7230 (+62.96%) | 0.6251 | [0.6083, 0.6424] | 0.6111 | 1.5638 |
| long | wall | B/C | 13.3369 | 12.6597 | -0.6772 (-5.08%) | 1.0444 | [1.0137, 1.0761] | 1.0189 | 0.9340 |
| long | cpu | B/C | 13.1830 | 12.4920 | -0.6910 (-5.24%) | 1.0453 | [1.0143, 1.0771] | 1.0195 | 0.9331 |
| long | wall | V/C | 73.6661 | 12.6597 | -61.0064 (-82.81%) | 5.6604 | [5.5083, 5.8167] | 5.5337 | 0.1727 |
| long | cpu | V/C | 73.4500 | 12.4920 | -60.9580 (-82.99%) | 5.7137 | [5.5596, 5.8721] | 5.5853 | 0.1711 |
| stroke | wall | B/C | 20.2247 | 19.7357 | -0.4890 (-2.42%) | 1.0175 | [0.9882, 1.0477] | 0.9931 | 0.9592 |
| stroke | cpu | B/C | 20.0570 | 19.5800 | -0.4770 (-2.38%) | 1.0174 | [0.9879, 1.0478] | 0.9928 | 0.9591 |
| stroke | wall | V/C | 40.3588 | 19.7357 | -20.6231 (-51.10%) | 2.0406 | [1.9857, 2.0970] | 1.9949 | 0.4791 |
| stroke | cpu | V/C | 40.1630 | 19.5800 | -20.5830 (-51.25%) | 2.0474 | [1.9926, 2.1036] | 2.0017 | 0.4776 |
| fill | wall | B/C | 14.2945 | 14.1655 | -0.1290 (-0.90%) | 0.9999 | [0.9706, 1.0300] | 0.9755 | 0.9758 |
| fill | cpu | B/C | 14.1440 | 14.0200 | -0.1240 (-0.88%) | 1.0003 | [0.9711, 1.0304] | 0.9759 | 0.9754 |
| fill | wall | V/C | 37.0913 | 14.1655 | -22.9258 (-61.81%) | 2.5892 | [2.5219, 2.6584] | 2.5331 | 0.3778 |
| fill | cpu | V/C | 36.9250 | 14.0200 | -22.9050 (-62.03%) | 2.6056 | [2.5376, 2.6753] | 2.5490 | 0.3755 |
| clip | wall | B/C | 30.9726 | 30.0479 | -0.9247 (-2.99%) | 1.0056 | [0.9683, 1.0442] | 0.9745 | 0.9638 |
| clip | cpu | B/C | 30.8230 | 29.8800 | -0.9430 (-3.06%) | 1.0057 | [0.9684, 1.0445] | 0.9746 | 0.9635 |
| clip | wall | V/C | 51.8095 | 30.0479 | -21.7616 (-42.00%) | 1.6831 | [1.6137, 1.7556] | 1.6252 | 0.5737 |
| clip | cpu | V/C | 51.6290 | 29.8800 | -21.7490 (-42.13%) | 1.6860 | [1.6163, 1.7589] | 1.6278 | 0.5726 |
| raster | wall | B/C | 7.2236 | 6.9325 | -0.2910 (-4.03%) | 1.0531 | [1.0300, 1.0767] | 1.0338 | 0.9322 |
| raster | cpu | B/C | 7.1010 | 6.8050 | -0.2960 (-4.17%) | 1.0541 | [1.0312, 1.0775] | 1.0350 | 0.9316 |
| raster | wall | V/C | 12.2852 | 6.9325 | -5.3527 (-43.57%) | 1.8040 | [1.7550, 1.8544] | 1.7632 | 0.5418 |
| raster | cpu | V/C | 12.1410 | 6.8050 | -5.3360 (-43.95%) | 1.8177 | [1.7683, 1.8685] | 1.7766 | 0.5377 |
| alias | wall | B/C | 15.2598 | 14.9792 | -0.2807 (-1.84%) | 1.0198 | [0.9728, 1.0690] | 0.9806 | 0.9429 |
| alias | cpu | B/C | 15.1040 | 14.8170 | -0.2870 (-1.90%) | 1.0205 | [0.9732, 1.0702] | 0.9810 | 0.9420 |
| alias | wall | V/C | 38.7539 | 14.9792 | -23.7747 (-61.35%) | 2.6000 | [2.4973, 2.7070] | 2.5144 | 0.3719 |
| alias | cpu | V/C | 38.5540 | 14.8170 | -23.7370 (-61.57%) | 2.6159 | [2.5121, 2.7240] | 2.5293 | 0.3696 |
| blend | wall | B/C | 49.2394 | 45.0700 | -4.1694 (-8.47%) | 1.0264 | [0.9983, 1.0552] | 1.0030 | 0.9521 |
| blend | cpu | B/C | 49.0430 | 44.9000 | -4.1430 (-8.45%) | 1.0217 | [0.9936, 1.0505] | 0.9983 | 0.9564 |
| blend | wall | V/C | 71.7026 | 45.0700 | -26.6326 (-37.14%) | 1.5845 | [1.5198, 1.6521] | 1.5305 | 0.6096 |
| blend | cpu | V/C | 71.4900 | 44.9000 | -26.5900 (-37.19%) | 1.5802 | [1.5162, 1.6468] | 1.5269 | 0.6115 |
| stroke-curves | wall | B/C | 41.2054 | 38.8618 | -2.3436 (-5.69%) | 1.1163 | [1.0039, 1.2414] | 1.0220 | 0.8201 |
| stroke-curves | cpu | B/C | 35.5160 | 35.2010 | -0.3150 (-0.89%) | 1.0409 | [1.0040, 1.0791] | 1.0102 | 0.9323 |
| stroke-curves | wall | V/C | 148.5530 | 38.8618 | -109.6912 (-73.84%) | 4.1664 | [3.8006, 4.5673] | 3.8601 | 0.2224 |
| stroke-curves | cpu | V/C | 141.1990 | 35.2010 | -105.9980 (-75.07%) | 4.0779 | [3.9414, 4.2191] | 3.9642 | 0.2384 |

## Older affine baseline

| Scene | Build | Wall min / median / p95 ms | CPU min / median / p95 ms | Pages or frames/s | RSS MiB |
|---|---|---:|---:|---:|---:|
| affine | A | 96.7967 / 118.9003 / 153.2418 | 95.7510 / 113.9550 / 138.5100 | 3364.2 | 2.836 |
| affine | C | 81.6027 / 101.4819 / 152.0741 | 81.3780 / 99.1130 / 119.5960 | 3941.6 | 2.773 |

| Case | Clock | Pair | First ms | Second ms | Median change | GM | 95% CI | LB95 | Reverse LB95 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| affine | wall | A/C | 118.9003 | 101.4819 | -17.4184 (-14.65%) | 1.1667 | [1.1027, 1.2345] | 1.1132 | 0.8178 |
| affine | cpu | A/C | 113.9550 | 99.1130 | -14.8420 (-13.02%) | 1.1771 | [1.1336, 1.2223] | 1.1408 | 0.8233 |

## Stress scenes

| Scene | Build | Wall min / median / p95 ms | CPU min / median / p95 ms | Pages or frames/s | RSS MiB |
|---|---|---:|---:|---:|---:|
| long4095 | B | 25.2569 / 30.8460 / 51.1435 | 24.4420 / 29.0020 / 41.6880 | 12967.6 | 3.422 |
| long4095 | C | 23.0081 / 30.4468 / 41.4851 | 22.1050 / 28.2810 / 33.4940 | 13137.7 | 3.484 |
| long4095 | V | 106.6027 / 123.5435 / 155.9032 | 106.0480 / 118.1010 / 141.6780 | 3237.7 | 3.824 |
| long4095 | Off | 163.6579 / 178.9428 / 236.6261 | 158.5570 / 173.8060 / 208.5290 | 2235.4 | 3.277 |
| long4095 | Legacy | 26.3442 / 29.7569 / 43.1074 | 24.6980 / 28.4810 / 36.9900 | 13442.3 | 3.531 |
| long4098 | B | 126.1690 / 177.8584 / 227.6463 | 125.9230 / 172.4180 / 186.8430 | 2249.0 | 3.102 |
| long4098 | C | 19.1720 / 26.7686 / 39.4720 | 18.9750 / 26.0360 / 30.9250 | 14942.9 | 3.406 |
| long4098 | V | 101.1112 / 118.3395 / 151.8010 | 100.8720 / 116.0750 / 124.2480 | 3380.1 | 3.844 |
| long4098 | Off | 146.0212 / 172.2597 / 272.1163 | 145.6210 / 167.9600 / 187.9220 | 2322.1 | 3.094 |
| long4098 | Legacy | 141.3049 / 174.9706 / 275.7829 | 140.9450 / 170.1060 / 179.2790 | 2286.1 | 3.027 |
| moving | B | 156.6298 / 179.8227 / 245.5328 | 153.2110 / 175.9390 / 208.0610 | 2224.4 | 3.355 |
| moving | C | 147.7650 / 173.9089 / 203.6507 | 147.3040 / 169.1010 / 193.3120 | 2300.1 | 3.426 |
| moving | V | 104.5324 / 121.7617 / 170.2000 | 103.9170 / 117.5990 / 147.7380 | 3285.1 | 4.113 |
| moving | Off | 149.8481 / 178.5647 / 200.8978 | 149.2500 / 172.3870 / 191.6400 | 2240.1 | 3.219 |
| moving | Legacy | 156.4072 / 178.0528 / 284.8859 | 155.3310 / 169.6350 / 191.3350 | 2246.5 | 3.379 |
| competing | B | 232.9007 / 311.5125 / 646.8841 | 232.6220 / 311.0860 / 395.9070 | 1284.1 | 3.555 |
| competing | C | 229.6057 / 288.0862 / 472.0583 | 229.3130 / 286.0160 / 373.5520 | 1388.5 | 3.527 |
| competing | V | 218.3472 / 270.9397 / 441.8556 | 218.0770 / 270.6250 / 325.8110 | 1476.3 | 3.926 |
| competing | Off | 323.1467 / 369.2142 / 779.6583 | 322.8110 / 368.7420 / 505.9260 | 1083.4 | 3.344 |
| competing | Legacy | 228.0569 / 261.3266 / 582.2027 | 226.5870 / 260.9880 / 362.7840 | 1530.7 | 3.695 |

| Case | Clock | Pair | First ms | Second ms | Median change | GM | 95% CI | LB95 | Reverse LB95 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| long4095 | wall | B/C | 30.8460 | 30.4468 | -0.3993 (-1.29%) | 1.0445 | [0.9802, 1.1130] | 0.9908 | 0.9082 |
| long4095 | cpu | B/C | 29.0020 | 28.2810 | -0.7210 (-2.49%) | 1.0539 | [1.0108, 1.0988] | 1.0179 | 0.9165 |
| long4095 | wall | V/C | 123.5435 | 30.4468 | -93.0968 (-75.36%) | 3.9846 | [3.7939, 4.1849] | 3.8255 | 0.2409 |
| long4095 | cpu | V/C | 118.1010 | 28.2810 | -89.8200 (-76.05%) | 4.2046 | [4.0869, 4.3257] | 4.1065 | 0.2323 |
| long4095 | wall | Off/C | 178.9428 | 30.4468 | -148.4960 (-82.99%) | 5.8153 | [5.5559, 6.0868] | 5.5989 | 0.1656 |
| long4095 | cpu | Off/C | 173.8060 | 28.2810 | -145.5250 (-83.73%) | 6.0923 | [5.9127, 6.2773] | 5.9427 | 0.1601 |
| long4095 | wall | Legacy/C | 29.7569 | 30.4468 | +0.6899 (+2.32%) | 0.9947 | [0.9259, 1.0686] | 0.9371 | 0.9472 |
| long4095 | cpu | Legacy/C | 28.4810 | 28.2810 | -0.2000 (-0.70%) | 1.0127 | [0.9634, 1.0646] | 0.9716 | 0.9473 |
| long4098 | wall | B/C | 177.8584 | 26.7686 | -151.0898 (-84.95%) | 6.3875 | [6.0289, 6.7675] | 6.0880 | 0.1492 |
| long4098 | cpu | B/C | 172.4180 | 26.0360 | -146.3820 (-84.90%) | 6.4783 | [6.2555, 6.7091] | 6.2926 | 0.1499 |
| long4098 | wall | V/C | 118.3395 | 26.7686 | -91.5709 (-77.38%) | 4.3047 | [4.0643, 4.5594] | 4.1039 | 0.2215 |
| long4098 | cpu | V/C | 116.0750 | 26.0360 | -90.0390 (-77.57%) | 4.4422 | [4.2878, 4.6022] | 4.3135 | 0.2186 |
| long4098 | wall | Off/C | 172.2597 | 26.7686 | -145.4912 (-84.46%) | 6.6781 | [6.0063, 7.4251] | 6.1148 | 0.1371 |
| long4098 | cpu | Off/C | 167.9600 | 26.0360 | -141.9240 (-84.50%) | 6.4771 | [6.1788, 6.7897] | 6.2282 | 0.1485 |
| long4098 | wall | Legacy/C | 174.9706 | 26.7686 | -148.2020 (-84.70%) | 6.4111 | [5.9692, 6.8856] | 6.0417 | 0.1470 |
| long4098 | cpu | Legacy/C | 170.1060 | 26.0360 | -144.0700 (-84.69%) | 6.4677 | [6.1356, 6.8178] | 6.1905 | 0.1480 |
| moving | wall | B/C | 179.8227 | 173.9089 | -5.9138 (-3.29%) | 1.0489 | [0.9781, 1.1249] | 0.9897 | 0.8996 |
| moving | cpu | B/C | 175.9390 | 169.1010 | -6.8380 (-3.89%) | 1.0337 | [0.9915, 1.0778] | 0.9985 | 0.9344 |
| moving | wall | V/C | 121.7617 | 173.9089 | +52.1472 (+42.83%) | 0.7139 | [0.6588, 0.7736] | 0.6678 | 1.3103 |
| moving | cpu | V/C | 117.5990 | 169.1010 | +51.5020 (+43.79%) | 0.6913 | [0.6574, 0.7271] | 0.6630 | 1.3871 |
| moving | wall | Off/C | 178.5647 | 173.9089 | -4.6559 (-2.61%) | 0.9988 | [0.9407, 1.0605] | 0.9502 | 0.9525 |
| moving | cpu | Off/C | 172.3870 | 169.1010 | -3.2860 (-1.91%) | 0.9948 | [0.9490, 1.0428] | 0.9566 | 0.9667 |
| moving | wall | Legacy/C | 178.0528 | 173.9089 | -4.1440 (-2.33%) | 1.0389 | [0.9570, 1.1277] | 0.9704 | 0.8991 |
| moving | cpu | Legacy/C | 169.6350 | 169.1010 | -0.5340 (-0.31%) | 1.0097 | [0.9529, 1.0699] | 0.9623 | 0.9439 |
| competing | wall | B/C | 311.5125 | 288.0862 | -23.4264 (-7.52%) | 1.0537 | [0.9836, 1.1288] | 0.9951 | 0.8962 |
| competing | cpu | B/C | 311.0860 | 286.0160 | -25.0700 (-8.06%) | 1.0114 | [0.9806, 1.0432] | 0.9858 | 0.9636 |
| competing | wall | V/C | 270.9397 | 288.0862 | +17.1464 (+6.33%) | 0.9342 | [0.8889, 0.9818] | 0.8964 | 1.0271 |
| competing | cpu | V/C | 270.6250 | 286.0160 | +15.3910 (+5.69%) | 0.9243 | [0.8947, 0.9549] | 0.8996 | 1.0531 |
| competing | wall | Off/C | 369.2142 | 288.0862 | -81.1281 (-21.97%) | 1.3692 | [1.2842, 1.4598] | 1.2982 | 0.6925 |
| competing | cpu | Off/C | 368.7420 | 286.0160 | -82.7260 (-22.43%) | 1.3391 | [1.2929, 1.3870] | 1.3006 | 0.7253 |
| competing | wall | Legacy/C | 261.3266 | 288.0862 | +26.7596 (+10.24%) | 0.9798 | [0.9236, 1.0394] | 0.9329 | 0.9717 |
| competing | cpu | Legacy/C | 260.9880 | 286.0160 | +25.0280 (+9.59%) | 0.9594 | [0.9340, 0.9856] | 0.9382 | 1.0193 |

Vello relative to disabled caching and the old cutoff

| Case | Clock | Pair | First ms | Second ms | Median change | GM | 95% CI | LB95 | Reverse LB95 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| long4095 | wall | V/Off | 123.5435 | 178.9428 | +55.3993 (+44.84%) | 0.6852 | [0.6635, 0.7076] | 0.6671 | 1.4209 |
| long4095 | cpu | V/Off | 118.1010 | 173.8060 | +55.7050 (+47.17%) | 0.6902 | [0.6755, 0.7052] | 0.6779 | 1.4233 |
| long4095 | wall | V/Legacy | 123.5435 | 29.7569 | -93.7867 (-75.91%) | 4.0060 | [3.7998, 4.2234] | 3.8339 | 0.2389 |
| long4095 | cpu | V/Legacy | 118.1010 | 28.4810 | -89.6200 (-75.88%) | 4.1517 | [3.9958, 4.3137] | 4.0217 | 0.2333 |
| long4098 | wall | V/Off | 118.3395 | 172.2597 | +53.9203 (+45.56%) | 0.6446 | [0.5942, 0.6993] | 0.6024 | 1.4499 |
| long4098 | cpu | V/Off | 116.0750 | 167.9600 | +51.8850 (+44.70%) | 0.6858 | [0.6684, 0.7038] | 0.6713 | 1.4272 |
| long4098 | wall | V/Legacy | 118.3395 | 174.9706 | +56.6311 (+47.85%) | 0.6714 | [0.6295, 0.7162] | 0.6364 | 1.4116 |
| long4098 | cpu | V/Legacy | 116.0750 | 170.1060 | +54.0310 (+46.55%) | 0.6868 | [0.6649, 0.7095] | 0.6685 | 1.4171 |
| moving | wall | V/Off | 121.7617 | 178.5647 | +56.8031 (+46.65%) | 0.7148 | [0.6808, 0.7505] | 0.6864 | 1.3434 |
| moving | cpu | V/Off | 117.5990 | 172.3870 | +54.7880 (+46.59%) | 0.6950 | [0.6718, 0.7189] | 0.6757 | 1.3989 |
| moving | wall | V/Legacy | 121.7617 | 178.0528 | +56.2911 (+46.23%) | 0.6872 | [0.6336, 0.7454] | 0.6423 | 1.3600 |
| moving | cpu | V/Legacy | 117.5990 | 169.6350 | +52.0360 (+44.25%) | 0.6847 | [0.6486, 0.7228] | 0.6545 | 1.3962 |
| competing | wall | V/Off | 270.9397 | 369.2142 | +98.2745 (+36.27%) | 0.6823 | [0.6573, 0.7082] | 0.6615 | 1.4210 |
| competing | cpu | V/Off | 270.6250 | 368.7420 | +98.1170 (+36.26%) | 0.6902 | [0.6719, 0.7090] | 0.6750 | 1.4169 |
| competing | wall | V/Legacy | 270.9397 | 261.3266 | -9.6131 (-3.55%) | 0.9534 | [0.9096, 0.9995] | 0.9168 | 1.0085 |
| competing | cpu | V/Legacy | 270.6250 | 260.9880 | -9.6370 (-3.56%) | 0.9634 | [0.9325, 0.9952] | 0.9377 | 1.0103 |

## Five-round stdout cross-check

The separate five-round check also produced wall timings. Seven of ten median ratios favored B in this short batch, including affine. These are shown separately because this check has no process CPU measurement. Every included stdout matched.

| Scene | B median ms | C median ms | B/C median ratio |
|---|---:|---:|---:|
| cold | 55.503 | 54.430 | 1.0197 |
| affine | 68.085 | 83.456 | 0.8158 |
| long | 51.211 | 64.020 | 0.7999 |
| stroke | 74.146 | 93.962 | 0.7891 |
| fill | 45.526 | 59.380 | 0.7667 |
| clip | 76.320 | 69.724 | 1.0946 |
| raster | 22.988 | 22.611 | 1.0167 |
| alias | 31.432 | 36.925 | 0.8512 |
| blend | 93.373 | 105.959 | 0.8812 |
| stroke-curves | 34.277 | 41.200 | 0.8320 |

## Last-frame RGBA SHA-256

| Mode | B and C | V |
|---|---|---|
| cold | `2d3c6d30033d99ed51807ee6d46e2f08430f2fe2fba304109a9c5c98101b08a4` | same |
| affine | `eba87781d2d2562f803a9ebd790cb18b6664294fb501a2e98a1f94d7b9407ea8` | same |
| long | `e81a88f4f9321770dc942b12736f12b1d12f4f4dccc7ed3dee2afa2e15c89aa6` | same |
| stroke | `cb19d676069df4d7dcff8c9d733ec2c9cda356dd92e79a391e53a5a73bd8919c` | same |
| fill | `eb8e7ddc978970225a006b33ba6937eb77c443757b014eed78c129aa801d10a4` | same |
| clip | `0e3a79ddda5ec528ceb76f55a1655c2df051e31e59cabe1fd75340ab981b1873` | same |
| raster | `0e3a79ddda5ec528ceb76f55a1655c2df051e31e59cabe1fd75340ab981b1873` | same |
| alias | `9216cb32e0d3c3ecede2c997bfcfb0495a17ddf7213034b50927dbfe629cb730` | same |
| blend | `caca85a8d364c3abc6cffcfcd534566d8c2f3aa7e0680b630b84c0183a2c6fcf` | same |
| stroke-curves | `f341197667a583526bc1695ad44ffe255ca0dd72c8b1b81e0371fc169045f801` | `3a2e040a637dd043813821ec9458f600c8c5e83913c67111d45b7c33ad087de6` |
| long4095 | `1f4858a02f4cf8f3f64dc5eca1883ac7b8c67b31796a87ac0fafacde77a01582` | same |
| long4098 | `f320dcb3dd713fbfa7cd42ea2d27aed708ee1873800cf68caa5751c1dec3d746` | same |
| moving | `081f2793fb13d7d6948ac735c8d21ba4461b4d312e48c52ca9abd5dd209744cf` | same |
| competing | `bad706c9a678e69ea4c669ef73f443f7e485779604f4831b31ba0792be04f070` | same |

## All 77 PDF records

| ID | Page | Pixels | B and C RGBA SHA-256 |
|---|---:|---:|---|
| 1 | 0 | 213 × 256 | `68275633838c71b409101711753ae5480fa493d719b85011a8b21f468eaec7bc` |
| 2 | 0 | 853 × 1024 | `4b41a925ccd22ad486ff72ce997ad1dfb872cb9efda7914dc37cbf66a5a9e5d6` |
| 3 | 0 | 2400 × 2880 | `5095ad1c73bb7ac624217310e69c8e73b0f5b978a93751d7ca43a249e8580dbb` |
| 4 | 0 | 197 × 256 | `32cda12eec22a979e86777c608c5a3ac6c537bde79e92c186049a7cc1853c7dd` |
| 5 | 0 | 791 × 1024 | `1a3a654a0c4e7ca56200dd8e0f587bcd4e91db638013e5ac4528dbeddac40a10` |
| 6 | 0 | 3165 × 4096 | `02a1d0fa24f86d0afb8a095174cf1c3e54316ea735549aed438477c9f39c3603` |
| 7 | 0 | 211 × 256 | `af65f055a920d5d04a7039a656f7f69cd757b27d87624b90cf18c94a7ee400b8` |
| 8 | 0 | 846 × 1024 | `b195b427bb1f756d78ee6df0b4150f78d807d0f0f9d03082c35947bedd9aa490` |
| 9 | 0 | 3386 × 4096 | `7ba5aa6c920ec36a3003fd587bacc1353eb6c3c2d6f3f37b77fd303f8cbdf36d` |
| 10 | 0 | 170 × 256 | `b358881fee79cc446dd6b63a0e913e823b3ca36818c4bddea5df62fd5107294c` |
| 11 | 0 | 680 × 1024 | `cf5e197622ef8e4562716375aa752fdd4265bbb010498fa5f111c77f33d65e92` |
| 12 | 0 | 1592 × 2396 | `1b9e304a994790c9d2bd02f84eae316f22bfc1264f4702f9cf3a7228cb601067` |
| 13 | 1 | 113 × 256 | `15c9df2e8383d06b80e71bcd2fa40cb798fd2dd060c3379ac81d7226a2a9802c` |
| 14 | 1 | 455 × 1024 | `ac068523cf486c4ece6df911bff2b9e9927a66ebfb81a531d1b25d421f8d600d` |
| 15 | 1 | 640 × 1440 | `178fc94ad1a380ec2ec2c82e23af671b9275abdc36e60ab712dcebdd5a7f88db` |
| 16 | 0 | 1024 × 896 | `128dd375d929769b914fae2081758c81bd3e4fb95d8dd4232a83a8e3a13aedf5` |
| 17 | 0 | 724 × 1024 | `4adf9b682914f70cd4bac0b6af22ecfc8eb607b3a87d80aa46cf1733e5db9d64` |
| 18 | 0 | 791 × 1024 | `e8045f72f6b91fae1d79217b838806064def1b75c637d8dc3fe2442563076b10` |
| 19 | 1 | 723 × 1024 | `8610e286effbaab6bde7d99017016ec8885ede312500a2dfa57e5fde274798a1` |
| 20 | 0 | 791 × 1024 | `16d4aefa6dd02fa3abaf59d0847e3c4c7bd373e69b1fcd286affd7489799eb6b` |
| 21 | 0 | 1023 × 760 | `a319696d3c912af433e048721427e51ec7ed5a568e1af37f907979f1064bf868` |
| 22 | 0 | 1024 × 314 | `7605a810cf8130a602e998f9e265c2159cd84a232e28e1c922a2ca41f4301942` |
| 23 | 0 | 791 × 1024 | `bdee79524bcd5fdb46853e6be24d1606d89370309d44ddfc3ae90e4e2bf1cd78` |
| 24 | 0 | 740 × 1024 | `79d279dc55382c65af1db7d174463253e4adfe7cc809320e2cb238297afc1947` |
| 25 | 0 | 724 × 1023 | `0e736836dc4386d4038324b5107ec4e95fc72bf73a17dc5e628a353d528c7d8d` |
| 26 | 0 | 723 × 1024 | `65fc966fefa905e5f39e493cefde499523dd4c06eb9f6bff1ca32b11b831028b` |
| 27 | 0 | 1024 × 1024 | `a437ebd7cb6ded28cf7410b10c1b2335b408ef92a96977b518db05dd147c53b3` |
| 28 | 0 | 1024 × 1024 | `03bee15cf5a89c722b24b9bc5b0ec3f7c7f33059e39390defa39bcd84addb284` |
| 29 | 0 | 791 × 1024 | `cc766fe39197e9aa9afa687f6fb1992a658a8a3670314dc671c86984cca2bd57` |
| 30 | 0 | 1024 × 1024 | `0dcf1484b75afb321ebea842f6540db362cbb96f4ee6b432ab5ed93886ec28a7` |
| 31 | 2 | 723 × 1024 | `ca026aef6f64379dc8125605b34ce465d69f30011a2e12994dff912a34bf4df0` |
| 32 | 0 | 587 × 1023 | `d247773bddc6480f14d002c266e51f2f2fdab52758abb52e9985b2246c87661a` |
| 33 | 0 | 724 × 1024 | `bcd379667496835c791138befdf0879608f19350e0203268db8d32ffd27026a6` |
| 34 | 0 | 701 × 1024 | `2b450bd116e74b02f4ceeab6d08294d2f85f2fbcc5f44890a9a5785c24eeb256` |
| 35 | 0 | 762 × 1024 | `97b6a50ce1a8c0027649dac8a2be4269c857d3f412f88b8f0ca9666c919e297b` |
| 36 | 0 | 1024 × 1024 | `49cdff8574bf4939a7da15b23d3db4ebbb75c1fd431f8ea950ba19120ea7f340` |
| 37 | 0 | 1024 × 1024 | `f06cd5c4a0e1d812c4081f3e4e622a5f7f8059edffaa92e167274953e4409c45` |
| 38 | 0 | 1024 × 1024 | `1f197859ac444d8f722e48a6b6687e527eee640d29a9193b55d56870ad3c9b38` |
| 39 | 0 | 724 × 1023 | `d5283af90eb97b74840f446a6aaf8cf088a8e3c19ea7eb02a77b97d1ed556887` |
| 40 | 0 | 321 × 1024 | `d93a628d8db96201e61e6990f1db73e496cc922b0d46f50bc07ddf35b562deb8` |
| 41 | 0 | 960 × 960 | `200be46840a2bcd822b56b24b9c2027d24913b9e01dec44f5c38e35370a202bb` |
| 42 | 0 | 1024 × 1024 | `3b42e94a65abb9778617d6a17ddd644d3bd39e0c7cd90c69e49faaab1889f7ad` |
| 43 | 1 | 1024 × 1007 | `5b4fbd33de9f2487dbdfe9c88b21e0a0cf8989f8647b2dab14f427fac0c8e66b` |
| 44 | 43 | 791 × 1024 | `6fe3ad46a5a48b52ec8f8adb36eba3a2475b806fb1cf21f8634eceb43a0a30a1` |
| 45 | 0 | 768 × 1024 | `02c1ea94a528422cf5067e405c7b64bb2e633380771f28968cb79571cb47ce18` |
| 46 | 0 | 1024 × 110 | `7df687dabe35c366a6c368e5aca7cb462615680af6af0c9dfeb77f5df47d96ef` |
| 47 | 0 | 791 × 1023 | `22eb367844b5f69bd7cc765797876b247a375c42b66c264ea13a6ea7a14bb509` |
| 48 | 0 | 800 × 800 | `003d1ac15a89939784953fd0a05741fb7f1def486583595e69e86d8281326a06` |
| 49 | 0 | 1024 × 512 | `cdbfae3c8d84cf30acd1f9a2863d2b253c516590e5f341c217e1c90807c90fc9` |
| 50 | 0 | 496 × 696 | `28eb0429db5db67aca16f1c93144df708297970502f510d540715379756faa56` |
| 51 | 0 | 1023 × 1023 | `7b89a572fd395deaf5af2c1d8d7b2b01a12fcc28b77d45f0d2212f317657099f` |
| 52 | 0 | 1023 × 750 | `7f7e9526b136ef675daf10e81fa8f17fe8cb9e3322172c8c706c5d0b5002b2d2` |
| 53 | 0 | 683 × 688 | `8468e0ea0ff8626675b2aac0605f788325da2dcc3a6ff836a14dc24a591b201e` |
| 54 | 0 | 799 × 398 | `704e3659134426bad3daae27783c83dd21b343ea1fa7eef75116dfa8908cf083` |
| 55 | 0 | 307 × 307 | `27a4143db0814b045f6daeffb47e5496b0411f4f90322bfa2337077113ed8bbe` |
| 56 | 0 | 1023 × 560 | `9695638256b071ca40a822d5d404bb36bbf097450fe9ffa47b082144c3d93a12` |
| 57 | 0 | 920 × 920 | `ffa01101ac516842b98cde51206fc056aca445ea67845f7befceba74678bbfb0` |
| 58 | 0 | 930 × 1024 | `c8ccee354aee620152e392629f615387533f981d23cf487602863e2945e58895` |
| 59 | 0 | 1024 × 1024 | `4bf2b12e5ae819c245dd96c5746a7a58c8fb9d4d46ed663df41be7707f38f3ca` |
| 60 | 0 | 1024 × 1024 | `6ea900e3a758d9642de6fd1f04fd3ecf46beeb6a26c8bf5e626874c275045fb6` |
| 61 | 0 | 1024 × 1024 | `6ea900e3a758d9642de6fd1f04fd3ecf46beeb6a26c8bf5e626874c275045fb6` |
| 62 | 0 | 724 × 1024 | `565fd0c748339287fd7b0973c63c5c30a540a78a32de35015ee036968586255a` |
| 63 | 1 | 724 × 1024 | `d3d0ceb16675dd8c5bff442e9d576e797d960122226117bbe056ff2c52c1c47c` |
| 64 | 1 | 791 × 1024 | `f011cc7b27912662a278d52bfc90be4f39d14454293ac45e8df9f3425c5d13c4` |
| 65 | 1 | 762 × 1024 | `f7ad168aa6dbeff0d9bf05fbca8aeaa90e15b384824a27b5172cba789289b5a7` |
| 66 | 2 | 762 × 1024 | `46277173f6cb781323bb99ad63f5a9ad626799efcdda75e762f4fb3503c9b155` |
| 67 | 3 | 762 × 1024 | `f3af368791f39f6646e2fddec38d42f18cede8baff22ca859ab68407ab38c256` |
| 68 | 4 | 762 × 1024 | `566a8ae24880fb1145c46d3acb68646091a1bc96b293eadd3cca61e2265cd5c9` |
| 69 | 0 | 724 × 1024 | `7da82608c4f3a8d1532a24c838234f2256fc4e3e2ae767832f3b5915e62eff09` |
| 70 | 0 | 682 × 1024 | `d7ee2b46a6e60a7a7a8bb8e13cff063c4d53e2b2104ccb5e913c3d408a2e0d9d` |
| 71 | 2 | 682 × 1023 | `0326c195a6d55deb704ac06816e9218b7b35e573424e7a6b2a9c5e0289f35c6a` |
| 72 | 3 | 682 × 1023 | `ccf475c00630fc7fa4639bf8213a0c2a2230153d43f9f742e5dd255ce89f42d9` |
| 73 | 4 | 682 × 1023 | `7c231372d70f40eb590e09d22e028827d3ade387f1d134d5e89b748e88220833` |
| 74 | 0 | 768 × 1024 | `02c1ea94a528422cf5067e405c7b64bb2e633380771f28968cb79571cb47ce18` |
| 75 | 0 | 1024 × 1024 | `2c6e6ae2509f7b2cc2022b802f523663b44245cc8ae4b15179395772f7bcaafd` |
| 76 | 0 | 1024 × 1024 | `516567b5645bd3a88ddc6f39dc3bbc01b958ded6c5d79004857036212eae9713` |
| 77 | 0 | 1024 × 512 | `f0b77f5eec4b7f3d86df52936e4853dd733fd8287aa63c364c69a14578a654e4` |
