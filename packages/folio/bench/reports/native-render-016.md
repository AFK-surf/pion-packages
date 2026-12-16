# Native Folio 0.1.6 and sparse_strip 0.1.5

All Pion release binaries use `PION_REV = eddb5a0ea176b6c93850fad48b804008354ca557` with the same local dependency chain from Folio through `folio_syntax 0.1.2` to `flate 0.1.11`. A is `cb3323559fadbb9134fa4853e7a4a8d87fe7b046`. The original B is `a4bf9728` (Z). H is the native Hayro O3 oracle. V is Vello CPU 0.3.0 with its u8 pipeline.

The measurements used Linux x86-64 on a shared Ryzen 7 PRO 8845HS with `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 12`. The lock serializes participating benchmarks, but does not exclude other work. PDF invocations used one warm-up round, then fresh processes in alternating pair order or all six triplet permutations. Row 41 uses three 12-round blocks in the original Z run, with one discarded warm-up per block. Each steady sample is the mean of renders after the first, from 16 renders for 4, three for 41 and six elsewhere. One fresh process per sample provides a digest of its first render. Times are ms. Triples of times show min, median and nearest-rank p95. Delta is the change in median relative to A. Ratios are geometric means of paired observations. LB is the one-sided 95% Student t lower bound on the log scale transformed back to a ratio. Reverse LB uses the reciprocal observations. Bounds are per row and do not adjust for multiple comparisons. A/B and H/B above one favor B. A reverse bound above one indicates evidence of a slowdown.

## Follow-up after moving the hint to misses

A is `cb332355`, Z is `a4bf9728`, and **Tip** includes the final miss-only hint change. All use Pion `eddb5a0e` and `flate 0.1.11`. On a cache hit the full key already matches the admitted path and transform. The generator copies coverage without reading, computing or updating the hint. On a miss it records the new hint, delaying replacement when the hint changed. The regression test runs A, A, B, A, A, A as successive path shapes and checks both admission and pixels against fresh contexts. The three earlier tests now enforce their checks in release mode too.

All 77 Tip page records matched A. Each sparse strip mode combination (native or Wasm32, debug or release) passed 198 tests, with a successful Wasm smoke and zero wrong results in the eight-thread smoke. The earlier workspace and other package counts below apply to Z.

The new PDF comparisons rotated all six A/Z/Tip orders on CPU 12 under the shared lock, with one discarded warm-up round and three renders per invocation on 41 or six on 39. Wall times omit the first render. CPU covers the process. Fill used two warm-ups and 31 rotating rounds of A/Z/Tip/Vello at 400 frames, checking the same output digest. Times are medians in ms. Each ratio gives the paired geometric mean, its one-sided 95% lower bound and the reciprocal lower bound. A/Tip and Z/Tip above one favor Tip.

| Case | N | A | Z | Tip | A/Tip | Z/Tip | Tip/A |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 41 steady wall | 24 | 431.8748 | 431.3222 | 438.3385 | 0.9764/0.9643/1.0115 | 0.9822/0.9705/1.0061 | 1.0242/1.0115/0.9643 |
| 41 process CPU | 24 | 1317.0920 | 1310.8170 | 1337.3875 | 0.9769/0.9675/1.0137 | 0.9770/0.9656/1.0117 | 1.0236/1.0137/0.9675 |
| 39 steady wall | 63 | 1.5188 | 1.4976 | 1.5050 | 0.9979/0.9815/0.9856 | 0.9911/0.9751/0.9927 | 1.0021/0.9856/0.9815 |
| 39 process CPU | 63 | 26.2620 | 26.0530 | 26.1390 | 0.9986/0.9870/0.9897 | 0.9946/0.9825/0.9932 | 1.0014/0.9897/0.9870 |
| fill wall | 31 | 18.0178 | 17.9725 | 17.9439 | 0.9967/0.9756/0.9821 | 0.9973/0.9786/0.9840 | 1.0033/0.9821/0.9756 |

Vello fill median was 42.8601 ms. Vello/Tip was 2.3878/2.3456 (GM/lower bound).

**Row 41 still regressed against A.** Tip/A was 1.0242 on steady wall time and 1.0236 on process CPU. Both lower bounds exceeded one, as did the Tip/Z bounds (1.0061 and 1.0117). In this rotation Z/A was 1.0059 on steady wall time and 1.0000 on CPU, so the earlier 36-triplet Z slowdown did not repeat at the same magnitude. The comparison with Hayro still involves different pixels.

On 39, neither the wall nor CPU comparison established a regression or a gain. Fill avoided the hit-time hint operations, but the 31 pairs did not establish an end-to-end speedup versus Z or A. Its previous slowdown signal did not reproduce in this rotation. The comparisons below preserve those earlier observations.

The first five functions in a fresh SIGPROF profile of A on 41 accounted for 1,330 of 1,685 ticks across five processes with three renders each. All five moved by +576 bytes from A to Z and +544 bytes from A to Tip. Their normalized instruction sequences matched across all three binaries. The comparison removes instruction addresses, normalizes branch destinations to symbol plus offset, and masks package hashes and RIP-relative displacements. This rules out a changed instruction sequence in these functions under that comparison. It cannot establish that address placement caused a timing change or rule out changes in caller work.

| Symbol | Ticks | Share | A | Z | Tip | Instructions each |
| --- | --- | --- | --- | --- | --- | --- |
| `folio_render.CalcProgram__run` | 778 | 46.17% | 0x1789c0 | 0x178c00 | 0x178be0 | 1203 |
| `folio_render.sample_mesh_triangle` | 149 | 8.84% | 0x18c0c0 | 0x18c300 | 0x18c2e0 | 797 |
| `folio_render.pow_exp2_parts` | 145 | 8.61% | 0x17df51 | 0x17e191 | 0x17e171 | 104 |
| `folio_render.pow_log2_parts` | 133 | 7.89% | 0x17dc29 | 0x17de69 | 0x17de49 | 181 |
| `folio_render.calc_binary` | 125 | 7.42% | 0x178568 | 0x1787a8 | 0x178788 | 309 |

**Earlier measurements.** In the following original tables, B denotes Z at `a4bf9728`. Only the follow-up above measures Tip. The earlier A/B/H comparisons and risks are retained separately.

## Baseline against Hayro

Here the test is A. The original short-run reversals cannot establish that either image decoder consistently wins. Separate the steady render from process CPU, which also includes copying and hashing. Row 41 differs in pixels and is retained exclusively as a timing guard.

| Row | Document, page and px | N | A | B min/med/p95 | Δ | A/B, LB, reverse LB | H | H/test, LB | Pixels |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 4 | `path_rendering_16` p0 @256 | 31 | 0.5409 | — | — | — | 0.3658 | 0.6588/0.6331 | exact |
| 7 | `integration_coat_of_arms` p0 @256 | 31 | 8.3238 | — | — | — | 5.5445 | 0.6626/0.6465 | exact |
| 18 | `fonts_type1_latex` p0 @1024 | 31 | 9.4494 | — | — | — | 10.7943 | 1.0979/1.0471 | exact |
| 31 | `stream_jpx_1` p2 @1024 | 31 | 6.6632 | — | — | — | 7.3957 | 1.0853/1.0407 | exact |
| 32 | `image_ccit_3` p0 @1024 | 31 | 4.6144 | — | — | — | 4.9284 | 1.0272/0.9921 | exact |
| 33 | `pdfjs_ccitt_EndOfBlock_false` p0 @1024 | 31 | 1.0136 | — | — | — | 1.5164 | 1.4766/1.3881 | exact |
| 41 | `pattern_shading_type6_2` p0 @1024 | 21 | 479.6115 | — | — | — | 1635.9021 | 3.3570/3.2102 | diff |
| 42 | `pattern_tiling_nested` p0 @1024 | 31 | 4.3904 | — | — | — | 5.6145 | 1.2442/1.1496 | exact |
| 66 | `image_jbig2_2` p2 @1024 | 31 | 15.1148 | — | — | — | 15.1079 | 1.0181/0.9846 | exact |
| 67 | `image_jbig2_2` p3 @1024 | 31 | 14.8656 | — | — | — | 15.1717 | 1.0040/0.9713 | exact |
| 68 | `image_jbig2_2` p4 @1024 | 31 | 14.1426 | — | — | — | 15.0522 | 1.0601/1.0429 | exact |

Process CPU in ms per invocation, including startup, hashing and copies.

| Row | A | B | A/B, LB, reverse LB | H | H/test, LB |
| --- | --- | --- | --- | --- | --- |
| 4 | 11.2560 | — | — | 8.9880 | 0.7757/0.7494 |
| 7 | 55.6480 | — | — | 38.3900 | 0.6817/0.6672 |
| 18 | 84.0490 | — | — | 86.3760 | 1.0357/0.9950 |
| 31 | 62.9950 | — | — | 65.7540 | 1.0051/0.9675 |
| 32 | 44.3230 | — | — | 45.7190 | 0.9988/0.9730 |
| 33 | 26.4270 | — | — | 27.6280 | 1.0425/1.0097 |
| 41 | 1482.8410 | — | — | 4901.3340 | 3.3441/3.2067 |
| 42 | 52.7430 | — | — | 56.2390 | 1.0396/0.9921 |
| 66 | 112.6110 | — | — | 110.0500 | 0.9769/0.9465 |
| 67 | 112.1740 | — | — | 110.4520 | 0.9720/0.9463 |
| 68 | 107.7660 | — | — | 109.7110 | 1.0195/1.0050 |

## Findings and remaining risks

- **Row 41 regressed on both timers.** In 36 triplets steady median wall time rose from 439.7652 to 447.9615 ms. Paired B/A was 1.0352 with a lower bound of 1.0123. Process CPU rose from 1,343.1330 to 1,364.9240 ms per invocation, with B/A 1.0309 and lower bound 1.0118. The 21-pair screen with two renders had B/A 0.9750, so it missed this regression. Z failed the no-regression goal. The differing Hayro output does not affect the A/B comparison.
- Row 68 had steady B/A 1.0026 (lower bound 0.9469) and process CPU B/A 0.9974 (lower bound 0.9857) in 31 triplets. Neither establishes equivalence.
- Long dropped from 218.2541 to 42.9544 ms per 400 frames (−80.32%). Paired A/B was 5.0736 with a 4.8239 lower bound. V/B was 3.2514. Peak RSS rose from 3.33 to 3.50 MiB. Cold and affine improved by factors of 1.0614 and 1.0945, but V/B was only 0.6040 and 0.5908. Seven of nine equal-output modes beat Vello by the lower bound.
- Across the ten equal-output PDF triplets, B was faster than Hayro on eight by paired geometric mean and five by the lower bound (32, 33, 42, 66 and 67). On 4 and 7, H/B remained 0.7081 and 0.6525. The 63-pair check on 4 found a process CPU benefit (A/B 1.0321, lower bound 1.0236) without a clear steady wall benefit (0.9964). On 7 and 67 that check gave A/B 0.9573 and 0.9485 on the wall clock and 0.9998 and 1.0044 for CPU. The slower wall estimates warrant attention even though the reverse bounds fell below one.
- **Fill and row 39 remain regression risks.** Fill A/B was 0.9923 initially. In a new 31-round comparison A/B was 0.9838 with a B/A lower bound of 1.0032, despite a V/B ratio of 2.3508. In Z the hit path still computes an admission hint before comparing the full key. Row 39 process CPU A/B was 0.9975 in 31 pairs and 0.9916 in 63 pairs. The latter B/A lower bound reached 1.0026. Its steady A/B was 0.9955 and 0.9875 respectively.
- On 32, the initial B/A lower bounds were 1.0075 for wall time and 1.0070 for CPU. A fresh 63-pair batch gave A/B 0.9995 and 1.0078. On 42 the repeat gave 0.9965 and 0.9954. Clip had a B/A lower bound of 1.0063 initially and 0.9777 in a new batch. The follow-ups did not reproduce the warnings on 32 or clip. The shared host showed substantial load variation. Compare implementations within each batch and keep the independent observations separate.
- A second 63-pair check started after both sibling CPUs were at least 80% idle over two seconds. On 39 the median rose from 1.469 to 1.521 ms. A/B was 0.9647 for steady wall time (B/A lower bound 1.0108) and 0.9944 for CPU (B/A lower bound 0.9882). On 7, 67 and 68 the corresponding wall ratios were 1.0019, 1.0063 and 1.0132. This start condition does not guarantee an idle host throughout the batch.

## What changed

The old coverage cache allowed 128 slots of up to 16 verbs, 64 strip keys and 2,048 alpha bytes each. A 4,097-element closed path never fit. The new cache pools those payloads, reserving eight bytes per slot for hints. It can retain 433,152 payload bytes across all slots, excluding object and array headers. A miss releases its snapshot, and reset releases the unused tail after a shorter frame. A hint change defers admission for moving geometry. A matching hint only permits a snapshot. Reuse still compares every verb, all coordinate bits, the full transform, cull bounds, fill rule, aliasing and stroke parameters. Clips and paints remain outside the snapshot. This trades potential displacement of smaller entries for reuse of expensive paths. A different slot order can still cause misses.

Cubic flattening stores the original endpoint of the integral interval instead of two inverse terms, deferring both inverse evaluations until a quadratic emits points. Reconstructing the endpoint by addition could round differently. For rectangles, the generator reuses horizontal coverage only on a bitwise match of both device-space float endpoints. It recomputes vertical coverage for each band. Tests cover edits late in a long path, budget exhaustion and reclamation, and cached vs uncached strips and alpha for changing bands.

## How to read the profiles and screens

On 4, the content parser took 400/2,566 samples, strip and alpha intersection 119 and 110, and rectangle rendering and coverage 96 and 74. The decimal and clip experiments did not establish a reliable end-to-end improvement. X reduced the geometric mean cost on 4 by 5.29% in the isolated screen. On 7, offset error took 219/1,749 samples, more than line4 at 205. Sharing factors, early rejection, tabulating bases and hoisting endpoints did not demonstrate an end-to-end gain. The dense tile scatter also failed to show a consistent win.

Row 31 spent more time in blitting, RGB resampling and PNG unfiltering than in any JPEG 2000 function. The name of the document alone does not justify an EBCOT change. Row 32 spent 25.17% in horizontal gray resampling and 10.72% in G4 row decoding. Row 33 spent 16.08% in CLI hex output. On 66–68, generic JBIG2 template 0 took 62.57–63.43%. J regressed these pages. W helped 67 and 68 in isolation, but its time relative to A on 66 was 1.0333 and its lower bounds on 4 and 70 exceeded one. No image decoder or parser changes ship here.

For cold and affine, line4 took 25.20% and 26.49%. F alone had A/F lower bounds of 1.0022 and 1.0018. M alone reached an A/M lower bound of 1.0398 on affine. Those screens do not establish a combined speedup. For long, the A profile includes 42.77% line4, 11.27% tile generation and 10.28% radix sort. A hit skips all three. The benchmark records the same path each frame, so the result does not carry over to continuously changing coordinates.

A final isolated offset experiment I retained the exact points after Newton correction for the next refinement. On 7 the I/A wall and process CPU ratios were 1.0306 and 0.9771, with lower bounds of 0.9503 and 0.9476. Neither direction was conclusive. I is excluded. The first build was Z, comprising the coverage budget and admission policy, delayed inverse evaluations and horizontal coverage reuse.

## Code comparison for the guards

The first six symbols on 32 account for 1,413 of 2,014 ticks. Disassembly of those functions in A and B agrees after normalizing instruction addresses, branch addresses to symbol plus offset, package hashes and RIP-relative displacements. The horizontal gray loop moved from `0x174d00` to `0x174f40`. The template 0 loop on 67 stayed at `0x837a0` with the same normalized instructions. Offset error on 7 moved by 224 bytes with unchanged normalized instructions. This check cannot exclude differences in layout, caller work or scheduling. The timings below remain the basis for assessing regressions.

## Gates

The comparison covers 77/77 identical CLI records between A and B. Native and Wasm32 debug and release each passed 769 tests across the eight updated packages. All eight Wasm smokes passed. The sparse strip, Folio render and Folio thread smokes completed with eight threads and zero wrong results. The workspace passed 11,125 tests in one run. Source checks found no public declaration changes, World uses or mutable global annotations in those libraries. The dependency, catalog and index checks reported no new errors. Four unrelated index compatibility warnings remain in the baseline.

## PDF comparisons for Z

| Row | Document, page and px | N | A | B min/med/p95 | Δ | A/B, LB, reverse LB | H | H/test, LB | Pixels |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | `vector_paths` p0 @1024 | 31 | 1.1004 | 0.9648/1.0984/1.8178 | -0.18% | 1.0427/0.9588/0.8818 | — | — | A/B |
| 4 | `path_rendering_16` p0 @256 | 31 | 1.0881 | 0.9702/1.0775/1.1889 | -0.97% | 1.0000/0.9843/0.9844 | 0.7635 | 0.7081/0.6902 | exact |
| 7 | `integration_coat_of_arms` p0 @256 | 31 | 13.8840 | 12.5508/13.5060/21.6404 | -2.72% | 1.0341/0.9686/0.9058 | 9.2084 | 0.6525/0.6069 | exact |
| 18 | `fonts_type1_latex` p0 @1024 | 31 | 15.5472 | 13.7486/15.1876/22.9390 | -2.31% | 1.0109/0.9608/0.9401 | 16.0690 | 1.0512/0.9903 | exact |
| 31 | `stream_jpx_1` p2 @1024 | 31 | 9.7970 | 8.3542/9.7588/17.8474 | -0.39% | 0.9766/0.9163/0.9608 | 10.4569 | 1.0153/0.9362 | exact |
| 32 | `image_ccit_3` p0 @1024 | 31 | 6.5694 | 6.2592/6.7186/8.9394 | +2.27% | 0.9618/0.9319/1.0075 | 7.5597 | 1.1255/1.0449 | exact |
| 33 | `pdfjs_ccitt_EndOfBlock_false` p0 @1024 | 31 | 1.4556 | 1.2862/1.4412/1.6170 | -0.99% | 1.0450/0.9932/0.9095 | 1.9383 | 1.3970/1.3462 | exact |
| 39 | `pdfjs_alphatrans` p0 @1024 | 31 | 2.6016 | 2.4714/2.7226/4.2278 | +4.65% | 0.9955/0.9307/0.9392 | — | — | A/B |
| 41 | `pattern_shading_type6_2` p0 @1024 | 36 | 439.7652 | 423.6480/447.9615/562.2080 | +1.86% | 0.9660/0.9446/1.0123 | 1413.3816 | 3.0995/2.9514 | diff |
| 42 | `pattern_tiling_nested` p0 @1024 | 31 | 6.3710 | 5.8844/6.6244/11.1646 | +3.98% | 0.9491/0.8891/0.9871 | 9.0646 | 1.3754/1.2733 | exact |
| 44 | `corpus_0004641` p43 @1024 | 31 | 75.9674 | 61.7272/84.5922/227.8728 | +11.35% | 1.0076/0.8926/0.8792 | — | — | A/B |
| 66 | `image_jbig2_2` p2 @1024 | 31 | 22.8512 | 21.6152/23.4538/29.0962 | +2.64% | 0.9939/0.9529/0.9646 | 24.2204 | 1.0380/1.0053 | exact |
| 67 | `image_jbig2_2` p3 @1024 | 31 | 24.6020 | 22.4290/23.8916/39.2294 | -2.89% | 0.9745/0.9309/0.9804 | 25.7366 | 1.0596/1.0085 | exact |
| 68 | `image_jbig2_2` p4 @1024 | 31 | 23.0892 | 21.2702/22.5386/51.6034 | -2.38% | 0.9974/0.9419/0.9469 | 24.3470 | 1.0520/0.9973 | exact |
| 70 | `pdfjs_freeculture` p0 @1024 | 31 | 40.5498 | 34.9728/39.3554/67.0778 | -2.95% | 1.0221/0.9869/0.9448 | — | — | A/B |

Process CPU in ms per invocation, including startup, hashing and copies.

| Row | A | B | A/B, LB, reverse LB | H | H/test, LB |
| --- | --- | --- | --- | --- | --- |
| 2 | 34.2350 | 34.3990 | 0.9990/0.9773/0.9792 | — | — |
| 4 | 21.6230 | 21.1070 | 1.0184/1.0085/0.9724 | 17.2650 | 0.8165/0.8072 |
| 7 | 85.0810 | 85.2180 | 0.9976/0.9924/0.9972 | 57.6260 | 0.6776/0.6712 |
| 18 | 120.4850 | 121.3270 | 0.9965/0.9881/0.9952 | 122.8410 | 1.0426/1.0005 |
| 31 | 85.9830 | 86.9630 | 0.9941/0.9588/0.9702 | 87.3720 | 0.9874/0.9482 |
| 32 | 60.2350 | 61.2850 | 0.9739/0.9551/1.0070 | 63.9160 | 1.0404/1.0093 |
| 33 | 32.5870 | 32.3420 | 1.0345/0.9997/0.9342 | 33.5890 | 1.0517/1.0320 |
| 39 | 40.2740 | 40.4090 | 0.9975/0.9829/0.9878 | — | — |
| 41 | 1343.1330 | 1364.9240 | 0.9700/0.9520/1.0118 | 4228.1010 | 3.0246/2.9168 |
| 42 | 71.0000 | 71.6940 | 0.9967/0.9854/0.9920 | 82.1090 | 1.1405/1.1195 |
| 44 | 416.9870 | 419.5530 | 0.9989/0.9916/0.9938 | — | — |
| 66 | 168.5640 | 168.0070 | 1.0010/0.9879/0.9859 | 170.6090 | 1.0190/1.0062 |
| 67 | 175.6100 | 175.1200 | 0.9986/0.9869/0.9896 | 179.3490 | 1.0142/1.0020 |
| 68 | 166.5840 | 166.0320 | 1.0026/0.9909/0.9857 | 171.5500 | 1.0244/1.0107 |
| 70 | 284.3100 | 279.9850 | 1.0244/0.9970/0.9501 | — | — |

## Independent 63-pair checks

The earlier bands screen found a wall-time warning on 7 (Z/A 1.0425, lower bound 1.0118), with a process CPU ratio of 1.0029 and lower bound 0.9936. On 67 the CPU ratio was 1.0301 with lower bound 1.0066. Rows 32 and 42 were added in a separate batch after the triplet run, prompted by a reverse bound above one on 32 and a lower point estimate on 42. Each follow-up alternated A and B in a new run without Hayro, using the final repeat counts. Its data are separate from both the screening and triplet samples.

| Row | Document, page and px | N | A | B min/med/p95 | Δ | A/B, LB, reverse LB | H | H/test, LB | Pixels |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | `vector_paths` p0 @1024 | 63 | 1.1334 | 0.8530/1.1084/1.6034 | -2.21% | 1.0974/1.0312/0.8562 | — | — | A/B |
| 4 | `path_rendering_16` p0 @256 | 63 | 1.3395 | 1.0177/1.2719/2.1388 | -5.05% | 0.9964/0.9389/0.9456 | — | — | A/B |
| 7 | `integration_coat_of_arms` p0 @256 | 63 | 18.6544 | 13.0104/20.0842/35.7424 | +7.66% | 0.9573/0.8962/0.9779 | — | — | A/B |
| 32 | `image_ccit_3` p0 @1024 | 63 | 4.2624 | 3.9218/4.3302/5.4834 | +1.59% | 0.9995/0.9849/0.9857 | — | — | A/B |
| 39 | `pdfjs_alphatrans` p0 @1024 | 63 | 2.6808 | 2.4358/2.7250/4.2940 | +1.65% | 0.9875/0.9414/0.9654 | — | — | A/B |
| 42 | `pattern_tiling_nested` p0 @1024 | 63 | 4.0930 | 3.8926/4.1102/4.8364 | +0.42% | 0.9965/0.9848/0.9918 | — | — | A/B |
| 67 | `image_jbig2_2` p3 @1024 | 63 | 38.4766 | 23.9396/40.6170/85.6100 | +5.56% | 0.9485/0.8760/0.9736 | — | — | A/B |
| 68 | `image_jbig2_2` p4 @1024 | 63 | 31.1426 | 21.8626/31.1880/47.8118 | +0.15% | 0.9807/0.9282/0.9651 | — | — | A/B |

Process CPU in ms per invocation, including startup, hashing and copies.

| Row | A | B | A/B, LB, reverse LB | H | H/test, LB |
| --- | --- | --- | --- | --- | --- |
| 2 | 35.0430 | 34.9410 | 1.0103/0.9956/0.9754 | — | — |
| 4 | 21.7660 | 21.1980 | 1.0321/1.0236/0.9609 | — | — |
| 7 | 86.7450 | 86.7960 | 0.9998/0.9951/0.9956 | — | — |
| 32 | 40.5240 | 40.9010 | 1.0078/0.9932/0.9779 | — | — |
| 39 | 39.6660 | 40.1270 | 0.9916/0.9858/1.0026 | — | — |
| 42 | 47.1690 | 47.6930 | 0.9954/0.9854/0.9945 | — | — |
| 67 | 181.9810 | 181.7810 | 1.0044/0.9961/0.9875 | — | — |
| 68 | 171.8140 | 172.1960 | 0.9981/0.9910/0.9947 | — | — |

### Repeat with an idle check at entry

A two-second check recorded 82% idle on CPU 4 and 92% idle on CPU 12 before the first invocation. The following 63-pair comparison uses the same command, repeats and pinning as the six-page follow-up.

| Row | Document, page and px | N | A | B min/med/p95 | Δ | A/B, LB, reverse LB | H | H/test, LB | Pixels |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | `vector_paths` p0 @1024 | 63 | 0.4810 | 0.4288/0.4764/0.6856 | -0.96% | 0.9874/0.9429/0.9672 | — | — | A/B |
| 4 | `path_rendering_16` p0 @256 | 63 | 0.5735 | 0.5202/0.5576/0.8165 | -2.78% | 1.0129/0.9865/0.9615 | — | — | A/B |
| 7 | `integration_coat_of_arms` p0 @256 | 63 | 8.3468 | 7.8654/8.3858/9.7556 | +0.47% | 1.0019/0.9915/0.9878 | — | — | A/B |
| 39 | `pdfjs_alphatrans` p0 @1024 | 63 | 1.4686 | 1.3120/1.5210/1.8820 | +3.57% | 0.9647/0.9407/1.0108 | — | — | A/B |
| 67 | `image_jbig2_2` p3 @1024 | 63 | 15.8276 | 14.4388/15.8580/20.2578 | +0.19% | 1.0063/0.9866/0.9742 | — | — | A/B |
| 68 | `image_jbig2_2` p4 @1024 | 63 | 15.8412 | 13.8352/15.7948/22.1110 | -0.29% | 1.0132/0.9842/0.9587 | — | — | A/B |

Process CPU in ms per invocation, including startup, hashing and copies.

| Row | A | B | A/B, LB, reverse LB | H | H/test, LB |
| --- | --- | --- | --- | --- | --- |
| 2 | 21.3850 | 21.2390 | 0.9875/0.9689/0.9935 | — | — |
| 4 | 11.8430 | 11.5930 | 1.0243/0.9956/0.9488 | — | — |
| 7 | 56.0030 | 55.9200 | 1.0052/0.9962/0.9859 | — | — |
| 39 | 25.2470 | 25.3760 | 0.9944/0.9771/0.9882 | — | — |
| 67 | 118.8500 | 120.5960 | 0.9950/0.9767/0.9866 | — | — |
| 68 | 122.5360 | 122.5180 | 1.0003/0.9818/0.9812 | — | — |

## Sparse strip vs Vello CPU

The repository runner `scripts/bench_compare.py` alternated implementations for two warmups and 31 measured rounds of 400 frames. Triples give min/median/p95 process ms. One operation is 1/64 frame, except for blend (1/128), raster and long (one frame). The runner verified the stdout SHA-256 on every run. The digest in the table hashes the 65-byte stdout record. For stroke-curves only, a diagnostic copy of the runner checked Vello against its distinct 015 digest on every invocation and required identical A/B output. The five single-level pixel differences reported in 015 exclude that timing from rankings. The 400-frame check covers the last buffer. It does not imply earlier frames agree. At 480 frames, a separate cold trial stopped when the baseline and Vello differed. No timing from that run enters this table. The repeated long scene measures reuse, including the initial recording and admission. It does not measure a newly constructed long path on every frame.

| Mode | A | B | Δ | A/B, LB, reverse LB | V | V/B, LB | B ns/op | MiB A/B/V | A/B stdout SHA prefix |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill | 33.0016/37.7055/42.6358 | 33.5425/36.5528/44.1074 | -3.06% | 0.9923/0.9597/0.9746 | 69.3962/75.6708/93.7365 | 2.0726/2.0230 | 1428 | 2.87/2.86/3.60 | 7778fa9fa378 |
| stroke | 39.6699/44.8030/50.8424 | 40.8153/44.3035/48.6628 | -1.11% | 1.0037/0.9777/0.9705 | 75.7184/79.4078/97.8334 | 1.8124/1.7635 | 1731 | 2.98/2.97/3.68 | 86bbfa6ee36d |
| clip | 59.4910/71.5711/80.7429 | 61.9087/70.5027/93.7254 | -1.49% | 0.9627/0.9327/1.0063 | 92.6455/107.9797/119.6390 | 1.4487/1.3994 | 2754 | 2.98/3.00/3.60 | 0e8e822a1049 |
| raster | 17.7156/19.2123/25.4016 | 17.3850/19.9328/28.8585 | +3.75% | 0.9732/0.9407/0.9932 | 31.1662/33.7365/39.6998 | 1.6793/1.6241 | 49832 | 2.85/2.85/3.62 | 0e8e822a1049 |
| alias | 32.9063/35.6318/43.8585 | 30.7908/36.3619/66.9015 | +2.05% | 0.9449/0.8911/0.9980 | 71.0023/77.0743/99.0444 | 2.0362/1.9161 | 1420 | 2.84/2.86/3.61 | e5a2ba036ea5 |
| blend | 90.1004/99.7231/179.0142 | 90.4847/98.4445/127.3224 | -1.28% | 1.0616/1.0008/0.8880 | 126.1499/140.7292/195.2247 | 1.4065/1.3267 | 1923 | 3.11/3.10/3.66 | 2178d597144f |
| cold | 106.4545/118.8091/144.8029 | 100.9807/109.4698/156.2709 | -7.86% | 1.0614/1.0164/0.9022 | 55.4447/65.8909/119.7391 | 0.6040/0.5644 | 4276 | 2.84/2.86/3.59 | 65edbd3c40dc |
| affine | 131.1720/146.9231/186.3733 | 121.0394/132.0309/188.1070 | -10.14% | 1.0945/1.0379/0.8664 | 71.1367/80.6901/103.6589 | 0.5908/0.5689 | 5157 | 2.98/2.84/3.61 | f7d67d3db637 |
| long | 177.9423/218.2541/329.4994 | 35.0488/42.9544/59.5226 | -80.32% | 5.0736/4.8239/0.1874 | 120.3158/137.1340/216.3079 | 3.2514/3.0817 | 107386 | 3.33/3.50/3.92 | 19ddbf52854d |
| stroke-curves (diff) | 19.4690/21.0540/23.2915 | 19.4827/21.2589/23.0798 | +0.97% | 0.9973/0.9722/0.9774 | 89.3684/93.5469/101.6309 | diff | 830 | 2.85/2.87/3.92 | dcb965469a1e |

| Mode | A = B last RGBA SHA-256 | V last RGBA SHA-256 |
| --- | --- | --- |
| cold | `2d3c6d30033d99ed51807ee6d46e2f08430f2fe2fba304109a9c5c98101b08a4` | same |
| affine | `eba87781d2d2562f803a9ebd790cb18b6664294fb501a2e98a1f94d7b9407ea8` | same |
| long | `e81a88f4f9321770dc942b12736f12b1d12f4f4dccc7ed3dee2afa2e15c89aa6` | same |
| fill | `eb8e7ddc978970225a006b33ba6937eb77c443757b014eed78c129aa801d10a4` | same |
| stroke | `cb19d676069df4d7dcff8c9d733ec2c9cda356dd92e79a391e53a5a73bd8919c` | same |
| clip | `0e3a79ddda5ec528ceb76f55a1655c2df051e31e59cabe1fd75340ab981b1873` | same |
| raster | `0e3a79ddda5ec528ceb76f55a1655c2df051e31e59cabe1fd75340ab981b1873` | same |
| stroke-curves | `f341197667a583526bc1695ad44ffe255ca0dd72c8b1b81e0371fc169045f801` | `3a2e040a637dd043813821ec9458f600c8c5e83913c67111d45b7c33ad087de6` (diff) |
| alias | `9216cb32e0d3c3ecede2c997bfcfb0495a17ddf7213034b50927dbfe629cb730` | same |
| blend | `caca85a8d364c3abc6cffcfcd534566d8c2f3aa7e0680b630b84c0183a2c6fcf` | same |

### Independent sparse checks

The first 31 rounds flagged clip by its reverse bound, despite its lower median. A second 31-round run used the same 400 frames on clip and the three other steady modes with A/B estimates below one. These samples do not replace the first run.

| Mode | A | B | Δ | A/B, LB, reverse LB | V | V/B, LB |
| --- | --- | --- | --- | --- | --- | --- |
| clip | 33.8506 | 33.3751 | -1.40% | 1.0097/0.9969/0.9777 | 55.0748 | 1.6429/1.6214 |
| alias | 16.5997 | 16.7095 | +0.66% | 0.9964/0.9886/0.9958 | 39.8353 | 2.3958/2.3790 |
| raster | 9.1783 | 9.1185 | -0.65% | 1.0062/0.9933/0.9811 | 14.3177 | 1.5599/1.5327 |
| fill | 16.9540 | 17.4063 | +2.67% | 0.9838/0.9710/1.0032 | 41.2034 | 2.3508/2.3183 |

## Isolated screens

Each screen alternated the given order and its reverse. Each cell shows the candidate median in ms, then the paired **candidate/A** ratio and its lower bound. Smaller ratios are better here. Runs used the mean after the first of 24 renders on 4, two on 41 and four elsewhere. Screening is exploratory. In particular, a failure to detect a slowdown does not establish equivalence.

| Build | Change tested |
|---|---|
| J | Rebuild JBIG2 reference context fields from three-byte windows |
| P | Find the second non-digit before decimal compaction |
| C | Detect binary coverage per byte for clip intersection |
| K | Share Bernstein factors for original-curve positions and tangents |
| G | Pool coverage storage and drop the slot on a miss |
| T | Count dense tile grids with a single stable scatter |
| R | Specialize single-shift MQ normalization |
| D | Publish complete runs of decimal operands |
| E | Stop offset-error sampling when a refinement cannot win |
| F | Defer inverse integrals until a quadratic emits points |
| Q | Remove the redundant range clamp in rectangle quantization |
| M | Admit snapshots according to a geometry and transform hint |
| N | Detect the decimal terminator in the second overlapping word |
| U | Precompute the eight offset sample bases |
| W | Advance two reference lanes together and use a marker bit in the output byte |
| L | Combine M and F with reclamation after shorter frames |
| X | Reuse rectangle x coverage across horizontal bands |
| O | Hoist offset endpoints and tangent lengths out of refinement |
| I | Carry corrected source points to the next offset refinement |
| Z | Combine L and X |
| Y | Put the decimal sign on the divisor |

**screen**, 9 pairs per column.

| Row | A median | C | J | K | P |
| --- | --- | --- | --- | --- | --- |
| 4 | 0.5612 | 0.5696 · 0.9969/0.9587 | 0.5688 · 0.9927/0.9623 | 0.5756 · 1.0146/0.9698 | 0.5630 · 0.9926/0.9603 |
| 7 | 8.3787 | 8.2693 · 0.9869/0.9561 | 8.3037 · 0.9941/0.9737 | 8.4050 · 1.0436/0.9657 | 8.5067 · 1.0182/0.9832 |
| 66 | 14.2847 | 14.3347 · 1.0260/0.9862 | 15.1160 · 1.0653/1.0135 | 14.3167 · 1.0363/0.9952 | 14.2387 · 0.9987/0.9563 |
| 67 | 15.1610 | 15.1423 · 0.9970/0.9755 | 15.7500 · 1.0337/1.0253 | 14.7677 · 0.9845/0.9473 | 15.1910 · 1.0139/0.9847 |
| 68 | 14.6250 | 14.3837 · 1.0001/0.9769 | 14.9043 · 1.0298/1.0078 | 14.5170 · 1.0130/0.9807 | 14.2467 · 0.9852/0.9628 |
| 2 | 0.6217 | 0.5617 · 0.9351/0.7994 | 0.5797 · 0.9518/0.8860 | 0.7770 · 1.1004/0.9131 | 0.6083 · 1.0387/0.8591 |
| 39 | 1.8257 | 1.6783 · 0.9154/0.8469 | 1.8143 · 0.9535/0.8869 | 1.8680 · 1.0172/0.9040 | 1.8363 · 0.9651/0.8877 |
| 42 | 4.4423 | 4.7127 · 1.0220/0.9264 | 4.6143 · 1.0536/0.9616 | 4.6983 · 1.0708/0.9518 | 4.2653 · 0.9768/0.9025 |
| 44 | 36.1110 | 34.8757 · 1.0257/0.9310 | 34.9613 · 0.9731/0.9378 | 34.8653 · 1.0250/0.9152 | 37.2567 · 1.0093/0.9417 |
| 70 | 36.3273 | 37.8297 · 1.0076/0.9491 | 37.4440 · 1.0140/0.9489 | 38.3943 · 1.0407/0.9565 | 37.4847 · 0.9609/0.8963 |
| 41 | 666.5220 | 687.1510 · 1.2637/1.0090 | 696.0470 · 1.0924/0.8024 | 663.5870 · 1.2057/1.0058 | 712.9710 · 1.2554/1.0312 |

**second**, 9 pairs per column.

| Row | A median | G | R | T |
| --- | --- | --- | --- | --- |
| 4 | 0.6828 | 0.6803 · 1.0026/0.8880 | 0.7068 · 1.0340/0.8652 | 0.6347 · 0.9400/0.8160 |
| 7 | 12.3420 | 12.3713 · 0.9994/0.9134 | 12.6667 · 1.0606/1.0007 | 12.2100 · 1.0515/0.9931 |
| 66 | 18.3887 | 18.2550 · 1.0036/0.9018 | 20.4467 · 1.0627/0.9312 | 19.8623 · 1.0652/0.9842 |
| 67 | 19.7777 | 21.0123 · 1.2135/1.0395 | 18.4450 · 0.9680/0.8462 | 17.8653 · 0.9746/0.9130 |
| 68 | 16.9367 | 18.1893 · 0.9195/0.7569 | 17.7587 · 0.9605/0.8142 | 20.0097 · 0.9910/0.8215 |
| 2 | 1.0567 | 1.1807 · 1.2619/1.0301 | 0.8957 · 0.8720/0.7562 | 0.8747 · 0.8941/0.7699 |
| 39 | 2.6923 | 2.3873 · 0.9456/0.8694 | 2.6077 · 1.0525/0.9375 | 2.4343 · 0.9175/0.7921 |
| 42 | 6.8697 | 6.4257 · 0.9166/0.8149 | 6.8160 · 1.0013/0.8926 | 6.7127 · 1.0540/0.9054 |
| 44 | 59.5907 | 49.3467 · 0.9086/0.8149 | 47.2670 · 0.8339/0.7510 | 47.5607 · 0.8705/0.7389 |
| 70 | 48.7523 | 49.2607 · 1.0165/0.9763 | 48.8213 · 0.9683/0.8962 | 45.0773 · 0.9400/0.8855 |
| 41 | 666.9590 | 558.2410 · 0.9126/0.7965 | 563.0870 · 0.9032/0.8093 | 539.4190 · 0.8904/0.7869 |

**hold**, 21 pairs per column.

| Row | A median | D | G |
| --- | --- | --- | --- |
| 4 | 0.6110 | 0.6200 · 1.0200/1.0010 | 0.6044 · 1.0537/0.9922 |
| 7 | 8.4990 | 8.5190 · 0.9853/0.9517 | 8.5963 · 0.9721/0.9256 |
| 2 | 0.5320 | 0.5400 · 1.0407/0.9577 | 0.5690 · 1.0417/0.9803 |
| 67 | 15.0520 | 14.9727 · 1.0124/0.9910 | 15.0083 · 1.0183/0.9850 |
| 68 | 13.8657 | 13.7550 · 0.9943/0.9842 | 13.8757 · 0.9993/0.9812 |
| 39 | 1.3727 | 1.3817 · 1.0142/0.9879 | 1.3837 · 1.0253/1.0044 |
| 42 | 3.8823 | 3.8800 · 0.9886/0.9350 | 3.8333 · 0.9601/0.9044 |
| 44 | 33.8957 | 32.9400 · 0.9788/0.9488 | 35.0503 · 1.0132/0.9788 |
| 70 | 43.4527 | 39.2607 · 0.9695/0.9252 | 40.5720 · 0.9926/0.9386 |
| 41 | 446.6760 | 451.8110 · 1.0173/0.9959 | 452.6480 · 1.0135/0.9899 |

**third**, 11 pairs per column.

| Row | A median | E | F | Q |
| --- | --- | --- | --- | --- |
| 4 | 0.5162 | 0.5253 · 1.0101/0.9793 | 0.5019 · 0.9758/0.9320 | 0.5090 · 0.9971/0.9553 |
| 7 | 7.7130 | 7.7617 · 0.9882/0.9735 | 7.7103 · 0.9960/0.9738 | 7.7923 · 1.0040/0.9869 |
| 2 | 0.4493 | 0.4800 · 1.0350/0.9534 | 0.4500 · 0.9934/0.9618 | 0.4623 · 0.9908/0.9217 |
| 39 | 1.3260 | 1.3073 · 1.0104/0.9672 | 1.3043 · 0.9813/0.9649 | 1.3203 · 0.9957/0.9650 |
| 42 | 3.6347 | 3.5960 · 1.0042/0.9730 | 3.5950 · 1.0027/0.9806 | 3.6613 · 1.0336/0.9819 |
| 44 | 30.9307 | 30.6477 · 1.0261/0.9508 | 30.4177 · 0.9895/0.9347 | 30.2710 · 0.9748/0.9362 |
| 67 | 13.9903 | 14.0233 · 0.9972/0.9738 | 13.9667 · 1.0089/0.9770 | 14.0410 · 0.9937/0.9693 |
| 68 | 12.8357 | 12.9040 · 0.9966/0.9859 | 12.9933 · 1.0076/0.9956 | 13.0690 · 1.0232/1.0079 |
| 70 | 34.2900 | 34.4053 · 0.9991/0.9774 | 33.8630 · 0.9893/0.9671 | 34.0220 · 0.9987/0.9712 |
| 41 | 660.2320 | 675.2060 · 1.0037/0.9366 | 692.1130 · 1.0789/0.9278 | 735.1570 · 1.1154/0.9447 |

**fourth**, 15 pairs per column.

| Row | A median | M | N | U |
| --- | --- | --- | --- | --- |
| 4 | 1.0440 | 1.0157 · 0.9829/0.9474 | 0.9712 · 1.0231/0.9315 | 0.9544 · 1.0224/0.9059 |
| 7 | 13.6757 | 14.3437 · 1.0475/0.9003 | 13.9380 · 0.9796/0.9056 | 16.1093 · 1.0869/0.9074 |
| 2 | 0.7557 | 0.7380 · 0.9600/0.8760 | 0.8523 · 1.0242/0.8868 | 0.8043 · 1.0909/0.9612 |
| 39 | 1.8820 | 1.8673 · 1.0221/0.9137 | 2.0360 · 0.9987/0.8892 | 1.9847 · 0.9922/0.8942 |
| 42 | 4.1820 | 4.2000 · 1.0167/0.9727 | 4.2090 · 1.0239/0.9929 | 4.2777 · 1.0498/1.0038 |
| 44 | 36.7033 | 36.8440 · 1.0112/0.9583 | 36.3347 · 1.0130/0.9676 | 35.5820 · 0.9631/0.9185 |
| 67 | 15.8437 | 15.4493 · 0.9960/0.9472 | 16.1170 · 1.0335/0.9766 | 15.9987 · 1.0053/0.9651 |
| 68 | 14.1530 | 14.0103 · 0.9929/0.9715 | 14.2557 · 0.9995/0.9795 | 13.9720 · 0.9978/0.9660 |
| 70 | 35.6033 | 35.9510 · 0.9689/0.9225 | 35.5867 · 0.9350/0.8810 | 35.5573 · 0.9486/0.8900 |
| 41 | 581.8690 | 593.2320 · 0.9946/0.8963 | 670.1790 · 1.0362/0.9390 | 674.7990 · 1.0971/0.9432 |

**paths**, 21 pairs per column.

| Row | A median | L | W |
| --- | --- | --- | --- |
| 66 | 16.9753 | 18.3443 · 1.0558/0.9919 | 17.8867 · 1.0333/0.9826 |
| 67 | 27.8450 | 26.6153 · 0.9632/0.8861 | 26.3620 · 0.9384/0.8856 |
| 68 | 26.6323 | 28.3457 · 1.0064/0.9277 | 25.0043 · 0.9056/0.8465 |
| 4 | 1.1167 | 1.1491 · 1.0521/1.0102 | 1.1253 · 1.0811/1.0069 |
| 7 | 13.9570 | 13.8373 · 1.0002/0.9326 | 13.4270 · 0.9677/0.8972 |
| 2 | 0.9967 | 1.0267 · 1.1040/1.0247 | 1.0017 · 1.0957/0.9632 |
| 39 | 2.5360 | 2.5327 · 1.0207/0.9585 | 2.6263 · 1.0239/0.9964 |
| 42 | 6.2003 | 6.2597 · 1.0289/0.9403 | 6.1250 · 1.0016/0.9406 |
| 44 | 62.3820 | 60.5273 · 1.0529/0.9279 | 57.7240 · 0.9339/0.8755 |
| 70 | 51.3643 | 53.8750 · 1.0229/0.9585 | 56.9120 · 1.0922/1.0038 |

**paths41**, 11 pairs per column.

| Row | A median | L | W |
| --- | --- | --- | --- |
| 41 | 699.4620 | 771.6910 · 1.0155/0.8080 | 812.5530 · 1.0809/0.9195 |

**fifth**, 15 pairs per column.

| Row | A median | O | X | Y |
| --- | --- | --- | --- | --- |
| 4 | 0.5666 | 0.5616 · 0.9762/0.9344 | 0.5520 · 0.9471/0.9097 | 0.5589 · 0.9652/0.9259 |
| 7 | 8.0133 | 7.9807 · 1.0143/0.9774 | 8.0500 · 1.0349/0.9880 | 8.0473 · 1.0041/0.9944 |
| 2 | 0.6520 | 0.6797 · 1.0438/0.9074 | 0.6103 · 0.9740/0.8860 | 0.6647 · 1.0512/0.9126 |
| 39 | 1.5797 | 1.6687 · 1.0509/0.9581 | 1.7107 · 1.0111/0.9426 | 1.6193 · 0.9610/0.8992 |
| 42 | 4.6900 | 4.6020 · 0.9938/0.8958 | 4.1980 · 0.9452/0.8916 | 4.1420 · 0.9490/0.8693 |
| 44 | 38.0603 | 37.9087 · 0.9617/0.9124 | 39.9483 · 0.9929/0.9450 | 40.0387 · 1.0168/0.8959 |
| 67 | 19.2733 | 17.7233 · 0.9868/0.9124 | 17.1910 · 0.9970/0.8984 | 18.9547 · 1.0241/0.9213 |
| 68 | 25.1903 | 23.7187 · 0.9374/0.8478 | 24.5440 · 0.9199/0.8563 | 24.7157 · 0.9273/0.8195 |
| 70 | 82.1690 | 83.2437 · 1.0045/0.8954 | 88.6953 · 1.0149/0.8922 | 82.4663 · 0.9756/0.8640 |

**fifth41**, 9 pairs per column.

| Row | A median | O | X | Y |
| --- | --- | --- | --- | --- |
| 41 | 788.8260 | 747.1040 · 0.9692/0.8577 | 830.6070 · 1.1305/0.9475 | 943.5580 · 1.3211/1.0152 |

**offsets**, 15 pairs per column.

| Row | A median | I |
| --- | --- | --- |
| 7 | 13.1323 | 13.0113 · 1.0306/0.9503 |
| 4 | 1.0782 | 1.0971 · 1.0023/0.9871 |
| 2 | 1.0980 | 1.0490 · 0.9533/0.9168 |
| 39 | 2.5620 | 2.5767 · 1.0068/0.9893 |
| 42 | 6.2807 | 6.3160 · 1.0345/0.9876 |
| 44 | 63.1133 | 67.4817 · 1.0449/0.9884 |
| 67 | 23.7193 | 23.6477 · 0.9971/0.9654 |
| 68 | 22.2907 | 21.6560 · 0.9521/0.8896 |
| 70 | 56.1403 | 55.8377 · 1.0068/0.9715 |

**offsets41**, 9 pairs per column.

| Row | A median | I |
| --- | --- | --- |
| 41 | 798.5300 | 778.9220 · 0.9660/0.8930 |

**bands**, 31 pairs per column.

| Row | A median | Z |
| --- | --- | --- |
| 4 | 1.0212 | 0.9963 · 0.9612/0.9291 |
| 7 | 12.4697 | 12.3963 · 1.0425/1.0118 |
| 2 | 1.0683 | 1.0120 · 0.9557/0.9121 |
| 39 | 2.4470 | 2.4033 · 1.0009/0.9543 |
| 42 | 5.8340 | 5.9127 · 1.0164/0.9888 |
| 44 | 49.4713 | 47.2937 · 0.9771/0.9231 |
| 67 | 21.0413 | 22.1330 · 1.0188/0.9850 |
| 68 | 21.7720 | 22.0177 · 0.9932/0.9586 |
| 70 | 55.1760 | 56.2153 · 1.0128/0.9847 |

**bands41**, 21 pairs per column.

| Row | A median | Z |
| --- | --- | --- |
| 41 | 733.9310 | 710.5400 · 0.9750/0.9439 |

## Sparse experiments

These exploratory A and candidate comparisons used 480 frames. The 400-frame final table above uses the 015 frame count for the Vello comparison.

| Batch | Mode | Build | N | A ms | Test ms | Δ | A/test, LB, reverse LB |
| --- | --- | --- | --- | --- | --- | --- | --- |
| trial | cold | G | 13 | 122.2957 | 119.9450 | -1.92% | 0.9224/0.7954/0.9350 |
| trial | cold | T | 13 | 122.2957 | 122.7589 | +0.38% | 0.9468/0.8362/0.9329 |
| trial | affine | G | 13 | 155.8124 | 158.0854 | +1.46% | 1.0097/0.9073/0.8899 |
| trial | affine | T | 13 | 155.8124 | 150.5934 | -3.35% | 1.0372/0.9384/0.8723 |
| trial | long | G | 13 | 228.0174 | 48.0038 | -78.95% | 5.0019/4.2039/0.1680 |
| trial | long | T | 13 | 228.0174 | 256.4707 | +12.48% | 0.8909/0.8146/1.0265 |
| refine | cold | F | 31 | 66.5341 | 66.0146 | -0.78% | 1.0143/1.0022/0.9742 |
| refine | cold | G | 31 | 66.5341 | 64.5166 | -3.03% | 1.0148/0.9936/0.9648 |
| refine | affine | F | 31 | 81.1645 | 80.6191 | -0.67% | 1.0255/1.0018/0.9525 |
| refine | affine | G | 31 | 81.1645 | 80.6684 | -0.61% | 1.0124/0.9849/0.9610 |
| refine | long | F | 31 | 122.1413 | 124.5350 | +1.96% | 0.9921/0.9578/0.9731 |
| refine | long | G | 31 | 122.1413 | 23.1571 | -81.04% | 5.1686/4.9735/0.1862 |
| admission | cold | M | 31 | 82.6629 | 79.0056 | -4.42% | 1.0508/0.9947/0.9009 |
| admission | cold | G | 31 | 82.6629 | 82.4709 | -0.23% | 1.0278/0.9712/0.9193 |
| admission | affine | M | 31 | 94.3603 | 88.1034 | -6.63% | 1.0787/1.0398/0.8936 |
| admission | affine | G | 31 | 94.3603 | 91.3364 | -3.20% | 1.0182/0.9606/0.9266 |
| admission | long | M | 31 | 172.1000 | 34.9655 | -79.68% | 4.7811/4.5962/0.2011 |
| admission | long | G | 31 | 172.1000 | 34.8072 | -79.78% | 4.8363/4.6078/0.1970 |

## SIGPROF on A

The sampler requested a 1 ms process CPU timer and captured the interrupted PC. It subtracts the PIE base and attributes samples to the preceding text symbol from `nm -n`. External PCs and runtime helpers stay in the denominator. These are whole-process shares, including the CLI, hashing and copies. Five processes per PDF used 2,500 repeats on row 4, 1,200 on 33, 300 on 32, 230 on 31 and 140 elsewhere. Each sparse profile aggregates 24 × 1,200 frames.

| Row | Ticks | folio | sparse_strip | jbig2 | jpeg2000 | ccitt | line4 | flush16 | external | other |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 4 | 2566 | 934 (36.4%) | 969 (37.8%) | 0 (0.0%) | 0 (0.0%) | 0 (0.0%) | 26 (1.0%) | 9 (0.4%) | 149 (5.8%) | 479 (18.7%) |
| 7 | 1749 | 330 (18.9%) | 1077 (61.6%) | 0 (0.0%) | 0 (0.0%) | 0 (0.0%) | 205 (11.7%) | 22 (1.3%) | 49 (2.8%) | 66 (3.8%) |
| 18 | 2573 | 1470 (57.1%) | 411 (16.0%) | 0 (0.0%) | 0 (0.0%) | 0 (0.0%) | 0 (0.0%) | 0 (0.0%) | 87 (3.4%) | 605 (23.5%) |
| 31 | 2619 | 1560 (59.6%) | 535 (20.4%) | 0 (0.0%) | 0 (0.0%) | 0 (0.0%) | 1 (0.0%) | 0 (0.0%) | 97 (3.7%) | 426 (16.3%) |
| 32 | 2014 | 945 (46.9%) | 383 (19.0%) | 0 (0.0%) | 0 (0.0%) | 405 (20.1%) | 6 (0.3%) | 5 (0.2%) | 61 (3.0%) | 209 (10.4%) |
| 33 | 2115 | 166 (7.8%) | 823 (38.9%) | 0 (0.0%) | 0 (0.0%) | 59 (2.8%) | 29 (1.4%) | 29 (1.4%) | 333 (15.7%) | 676 (32.0%) |
| 66 | 3782 | 954 (25.2%) | 187 (4.9%) | 2436 (64.4%) | 0 (0.0%) | 0 (0.0%) | 1 (0.0%) | 2 (0.1%) | 43 (1.1%) | 159 (4.2%) |
| 67 | 3265 | 800 (24.5%) | 155 (4.7%) | 2125 (65.1%) | 0 (0.0%) | 0 (0.0%) | 3 (0.1%) | 1 (0.0%) | 36 (1.1%) | 145 (4.4%) |
| 68 | 3182 | 796 (25.0%) | 157 (4.9%) | 2036 (64.0%) | 0 (0.0%) | 0 (0.0%) | 2 (0.1%) | 3 (0.1%) | 34 (1.1%) | 154 (4.8%) |
| cold | 1528 | 0 (0.0%) | 819 (53.6%) | 0 (0.0%) | 0 (0.0%) | 0 (0.0%) | 385 (25.2%) | 81 (5.3%) | 120 (7.9%) | 123 (8.0%) |
| affine | 1329 | 0 (0.0%) | 725 (54.6%) | 0 (0.0%) | 0 (0.0%) | 0 (0.0%) | 352 (26.5%) | 56 (4.2%) | 99 (7.4%) | 97 (7.3%) |
| long | 2422 | 0 (0.0%) | 1046 (43.2%) | 0 (0.0%) | 0 (0.0%) | 0 (0.0%) | 1036 (42.8%) | 96 (4.0%) | 207 (8.5%) | 37 (1.5%) |

<details><summary>4 · top 30 sampled symbols</summary>

| Rank | Symbol | Samples | Share |
| --- | --- | --- | --- |
| 1 | `folio_syntax.ContentParser__next_op` | 400 | 15.59% |
| 2 | `external` | 149 | 5.81% |
| 3 | `cli.hex32` | 133 | 5.18% |
| 4 | `sparse_strip.intersect_with` | 119 | 4.64% |
| 5 | `sparse_strip.intersect_alpha` | 110 | 4.29% |
| 6 | `sparse_strip.Fine__row_masks` | 98 | 3.82% |
| 7 | `pion_rc_dec` | 96 | 3.74% |
| 8 | `sparse_strip.rect_render` | 96 | 3.74% |
| 9 | `folio_interpret.Ctx__interpret` | 77 | 3.00% |
| 10 | `sparse_strip.rect_coverage` | 74 | 2.88% |
| 11 | `pion_rc_inc` | 58 | 2.26% |
| 12 | `pion_alloc_uninit` | 56 | 2.18% |
| 13 | `folio_interpret.Ctx__fill_path_impl` | 51 | 1.99% |
| 14 | `folio_interpret.PathScratch__fast_bounding_box` | 40 | 1.56% |
| 15 | `sparse_strip.rect_pack_col4` | 39 | 1.52% |
| 16 | `pion_rc_dec_mask` | 35 | 1.36% |
| 17 | `folio_interpret.PathScratch__buf_ok` | 34 | 1.33% |
| 18 | `sparse_strip.first_strip_at_or_after_in` | 34 | 1.33% |
| 19 | `sparse_strip.RowIter__next_in` | 32 | 1.25% |
| 20 | `sparse_strip.StripGenerator__fill_rect_device` | 30 | 1.17% |
| 21 | `pion_simd_over_solid_mask_rgba8` | 27 | 1.05% |
| 22 | `folio_interpret.PathScratch__verbs_array` | 27 | 1.05% |
| 23 | `pion_simd_strip_line4` | 26 | 1.01% |
| 24 | `pion_rc_immortalize` | 25 | 0.97% |
| 25 | `folio_syntax.ContentParser__op_f64` | 24 | 0.94% |
| 26 | `folio_interpret.f32_to_u8` | 24 | 0.94% |
| 27 | `folio_render.comp_u8` | 23 | 0.90% |
| 28 | `sparse_strip.premul_rgba8` | 22 | 0.86% |
| 29 | `folio_interpret.axis_seg_code` | 21 | 0.82% |
| 30 | `folio_render.Renderer__dispatch` | 21 | 0.82% |

</details>

<details><summary>7 · top 30 sampled symbols</summary>

| Rank | Symbol | Samples | Share |
| --- | --- | --- | --- |
| 1 | `sparse_strip.ko_eval_err` | 219 | 12.52% |
| 2 | `pion_simd_strip_line4` | 205 | 11.72% |
| 3 | `folio_syntax.ContentParser__next_op` | 168 | 9.61% |
| 4 | `sparse_strip.Tiles__make_tiles` | 140 | 8.00% |
| 5 | `sparse_strip.Flattener__flatten_cubic` | 92 | 5.26% |
| 6 | `external` | 49 | 2.80% |
| 7 | `sparse_strip.strip_render` | 41 | 2.34% |
| 8 | `sparse_strip.ko_apply` | 37 | 2.12% |
| 9 | `sparse_strip.kurbo_solve_itp` | 31 | 1.77% |
| 10 | `sparse_strip.Tiles__merge_sort_tiles` | 30 | 1.72% |
| 11 | `sparse_strip.Flattener__curve_to` | 28 | 1.60% |
| 12 | `folio_interpret.PathScratch__fast_bounding_box` | 26 | 1.49% |
| 13 | `sparse_strip.Tiles__radix_sort_tiles` | 26 | 1.49% |
| 14 | `sparse_strip.nearest_dist_sq` | 25 | 1.43% |
| 15 | `folio_interpret.Ctx__interpret` | 24 | 1.37% |
| 16 | `sparse_strip.Fine__row_masks` | 24 | 1.37% |
| 17 | `sparse_strip.ko_offset_rec` | 23 | 1.32% |
| 18 | `pion_simd_strip_flush16` | 22 | 1.26% |
| 19 | `sparse_strip.StripGenerator__flatten_fill` | 22 | 1.26% |
| 20 | `sparse_strip.KBezPath__push_raw` | 21 | 1.20% |
| 21 | `sparse_strip.kurbo_offset_cubic_xy` | 19 | 1.09% |
| 22 | `sparse_strip.ko_cusp_sign` | 19 | 1.09% |
| 23 | `sparse_strip.ko_setup_xy` | 18 | 1.03% |
| 24 | `sparse_strip.libm_atan` | 17 | 0.97% |
| 25 | `folio_interpret.PathScratch__curve_to` | 15 | 0.86% |
| 26 | `folio_syntax.ContentParser__op_f64` | 14 | 0.80% |
| 27 | `cli.hex32` | 14 | 0.80% |
| 28 | `sparse_strip.ks_do_cubic_xy` | 14 | 0.80% |
| 29 | `pion_rc_inc` | 12 | 0.69% |
| 30 | `sparse_strip.write_row_extents` | 12 | 0.69% |

</details>

<details><summary>18 · top 30 sampled symbols</summary>

| Rank | Symbol | Samples | Share |
| --- | --- | --- | --- |
| 1 | `pion_alloc_uninit` | 174 | 6.76% |
| 2 | `sparse_strip.Fine__blit_fill` | 170 | 6.61% |
| 3 | `folio_render.rasterize_glyph_to_cache` | 128 | 4.97% |
| 4 | `folio_render.gr_draw_line` | 116 | 4.51% |
| 5 | `folio_syntax.decode_hex_prefix` | 106 | 4.12% |
| 6 | `external` | 87 | 3.38% |
| 7 | `folio_font.t1_decrypt` | 80 | 3.11% |
| 8 | `pion_rc_dec` | 77 | 2.99% |
| 9 | `pion_rc_inc` | 77 | 2.99% |
| 10 | `folio_font.T1Parser__skip_until_delim` | 71 | 2.76% |
| 11 | `folio_font.ProgCsEval__evaluate_impl` | 68 | 2.64% |
| 12 | `folio_font.T1Parser__adv` | 61 | 2.37% |
| 13 | `folio_font.T1Parser__skip_ws` | 53 | 2.06% |
| 14 | `pion_rc_immortalize` | 50 | 1.94% |
| 15 | `folio_render.gr_tessellate_cubic` | 46 | 1.79% |
| 16 | `sparse_strip.kurbo_solve_quadratic` | 42 | 1.63% |
| 17 | `cli.hex32` | 38 | 1.48% |
| 18 | `folio_font.t1_range_write` | 36 | 1.40% |
| 19 | `folio_font.ProgCsEval__operator` | 35 | 1.36% |
| 20 | `pion_arr_push` | 34 | 1.32% |
| 21 | `pion_rc_inc_mask` | 30 | 1.17% |
| 22 | `sparse_strip.KBezPath__push_raw` | 30 | 1.17% |
| 23 | `cli.sha_block` | 29 | 1.13% |
| 24 | `sparse_strip.rect_render` | 25 | 0.97% |
| 25 | `folio_font.t1_parse_i64_out` | 24 | 0.93% |
| 26 | `folio_render.gr_draw_scratch` | 24 | 0.93% |
| 27 | `pion_arr_set` | 23 | 0.89% |
| 28 | `folio_font.t1_bytes_eq` | 20 | 0.78% |
| 29 | `folio_font.CffStack__push_raw` | 19 | 0.74% |
| 30 | `pion_rc_dec_mask` | 18 | 0.70% |

</details>

<details><summary>31 · top 30 sampled symbols</summary>

| Rank | Symbol | Samples | Share |
| --- | --- | --- | --- |
| 1 | `sparse_strip.Fine__blit_fill` | 245 | 9.35% |
| 2 | `folio_render.horizontal_rgb_row` | 238 | 9.09% |
| 3 | `folio_syntax.png_unfilter` | 175 | 6.68% |
| 4 | `folio_render.rasterize_glyph_to_cache` | 126 | 4.81% |
| 5 | `pion_rc_inc` | 105 | 4.01% |
| 6 | `folio_render.gr_draw_line` | 102 | 3.89% |
| 7 | `external` | 97 | 3.70% |
| 8 | `folio_render.vertical_row` | 66 | 2.52% |
| 9 | `folio_syntax.decode_hex_prefix` | 53 | 2.02% |
| 10 | `folio_font.ah_build_segments` | 45 | 1.72% |
| 11 | `cli.hex32` | 41 | 1.57% |
| 12 | `pion_rc_dec` | 39 | 1.49% |
| 13 | `folio_font.ProgGlyfPass__load_simple` | 36 | 1.37% |
| 14 | `folio_render.gr_draw_quad` | 36 | 1.37% |
| 15 | `folio_render.vertical_col8_swar` | 32 | 1.22% |
| 16 | `flate.inflate_huffman_fast` | 31 | 1.18% |
| 17 | `sparse_strip.ImagePaint__fill_axis_nearest` | 31 | 1.18% |
| 18 | `pion_alloc_uninit` | 31 | 1.18% |
| 19 | `sparse_strip.rect_render` | 31 | 1.18% |
| 20 | `folio_syntax.read_int_raw` | 30 | 1.15% |
| 21 | `flate.adler32_update_slice` | 25 | 0.95% |
| 22 | `folio_font.ah_link_segments_cjk` | 24 | 0.92% |
| 23 | `sparse_strip.fill_axis_nearest_1to1` | 24 | 0.92% |
| 24 | `folio_render.gr_draw_scratch` | 22 | 0.84% |
| 25 | `sparse_strip.visit_strip_fill_segments__mono_0L42_0P25_sparse_ustrip_u_u243a52db_N8_Bucketer` | 19 | 0.73% |
| 26 | `pion_rc_immortalize` | 19 | 0.73% |
| 27 | `cli.sha_block` | 18 | 0.69% |
| 28 | `sparse_strip.fine_rasterize` | 18 | 0.69% |
| 29 | `sparse_strip.rect_coverage` | 17 | 0.65% |
| 30 | `folio_font.AhOutline__compute_directions` | 17 | 0.65% |

</details>

<details><summary>32 · top 30 sampled symbols</summary>

| Rank | Symbol | Samples | Share |
| --- | --- | --- | --- |
| 1 | `folio_render.horizontal_gray_exact_rgba` | 507 | 25.17% |
| 2 | `sparse_strip.fill_axis_nearest_1to1` | 234 | 11.62% |
| 3 | `ccitt.decode_g4_row` | 216 | 10.72% |
| 4 | `folio_render.vertical_1bit_byte_swar` | 176 | 8.74% |
| 5 | `folio_render.vertical_1bit_row` | 151 | 7.50% |
| 6 | `ccitt.pack_spans` | 129 | 6.41% |
| 7 | `sparse_strip.ImagePaint__fill_axis_nearest` | 103 | 5.11% |
| 8 | `pion_rc_inc` | 103 | 5.11% |
| 9 | `cli.hex32` | 68 | 3.38% |
| 10 | `external` | 61 | 3.03% |
| 11 | `ccitt.g4_decode_horiz` | 43 | 2.14% |
| 12 | `folio_render.hermite_bank_into` | 38 | 1.89% |
| 13 | `folio_render.normalize_hermite_into` | 19 | 0.94% |
| 14 | `folio_render.round_to_int` | 17 | 0.84% |
| 15 | `cli.sha_block` | 14 | 0.70% |
| 16 | `pion_rc_dec` | 11 | 0.55% |
| 17 | `ccitt.g4_refill_buf` | 9 | 0.45% |
| 18 | `sparse_strip.fine_rasterize` | 9 | 0.45% |
| 19 | `folio_render.clamped_floor` | 9 | 0.45% |
| 20 | `ccitt.decode_group4_rows` | 8 | 0.40% |
| 21 | `pion_simd_strip_line4` | 6 | 0.30% |
| 22 | `pion_simd_strip_flush16` | 5 | 0.25% |
| 23 | `sparse_strip.fine_pack_row` | 4 | 0.20% |
| 24 | `sparse_strip.Bucketer__row_push_cmd` | 4 | 0.20% |
| 25 | `sparse_strip.image_axis_index` | 4 | 0.20% |
| 26 | `sparse_strip.visit_strip_fill_segments__mono_0L42_0P25_sparse_ustrip_u_u243a52db_N8_Bucketer` | 3 | 0.15% |
| 27 | `pion_rc_immortalize` | 3 | 0.15% |
| 28 | `sparse_strip.strip_render` | 3 | 0.15% |
| 29 | `folio_render.horizontal_gray_row` | 3 | 0.15% |
| 30 | `sparse_strip.Bucketer__row_append_cmd` | 3 | 0.15% |

</details>

<details><summary>33 · top 30 sampled symbols</summary>

| Rank | Symbol | Samples | Share |
| --- | --- | --- | --- |
| 1 | `cli.hex32` | 340 | 16.08% |
| 2 | `external` | 333 | 15.74% |
| 3 | `pion_rc_inc` | 189 | 8.94% |
| 4 | `sparse_strip.ImagePaint__fill_axis_nearest` | 175 | 8.27% |
| 5 | `sparse_strip.fill_axis_nearest_unmasked_upscale` | 120 | 5.67% |
| 6 | `sparse_strip.source_over_masked` | 111 | 5.25% |
| 7 | `sparse_strip.fine_rasterize` | 65 | 3.07% |
| 8 | `sparse_strip.fill_axis_nearest_same_row_upscale` | 58 | 2.74% |
| 9 | `pion_rc_dec` | 47 | 2.22% |
| 10 | `sparse_strip.Fine__run_cmd_words` | 44 | 2.08% |
| 11 | `sparse_strip.strip_render` | 31 | 1.47% |
| 12 | `sparse_strip.Bucketer__row_append_cmd` | 31 | 1.47% |
| 13 | `pion_simd_strip_line4` | 29 | 1.37% |
| 14 | `pion_simd_strip_flush16` | 29 | 1.37% |
| 15 | `cli.sha_block` | 24 | 1.13% |
| 16 | `sparse_strip.ImagePaint__fill_sampled_span` | 20 | 0.95% |
| 17 | `pion_alloc_uninit` | 18 | 0.85% |
| 18 | `folio_render.merge_packed_color_samples` | 18 | 0.85% |
| 19 | `ccitt.read_1d_line` | 17 | 0.80% |
| 20 | `sparse_strip.visit_strip_fill_segments__mono_0L42_0P25_sparse_ustrip_u_u243a52db_N8_Bucketer` | 16 | 0.76% |
| 21 | `folio_syntax.Dict__find_entry` | 16 | 0.76% |
| 22 | `sparse_strip.Tiles__radix_sort_tiles` | 15 | 0.71% |
| 23 | `sparse_strip.Bucketer__row_push_cmd` | 13 | 0.61% |
| 24 | `sparse_strip.Fine__row_masks` | 13 | 0.61% |
| 25 | `pion_simd_over_solid_mask_rgba8` | 11 | 0.52% |
| 26 | `ccitt.read_2d_line` | 11 | 0.52% |
| 27 | `pion_simd_fill_rgba8` | 11 | 0.52% |
| 28 | `pion_rc_dec_mask` | 10 | 0.47% |
| 29 | `sparse_strip.Fine__fill_span` | 9 | 0.43% |
| 30 | `sparse_strip.rect_render` | 9 | 0.43% |

</details>

<details><summary>66 · top 30 sampled symbols</summary>

| Rank | Symbol | Samples | Share |
| --- | --- | --- | --- |
| 1 | `jbig2.read_generic_t0_row` | 2388 | 63.14% |
| 2 | `folio_render.horizontal_gray_exact_rgba` | 427 | 11.29% |
| 3 | `folio_render.vertical_1bit_byte_swar` | 339 | 8.96% |
| 4 | `folio_render.vertical_1bit_row` | 117 | 3.09% |
| 5 | `pion_rc_inc` | 87 | 2.30% |
| 6 | `sparse_strip.ImagePaint__fill_axis_nearest` | 73 | 1.93% |
| 7 | `sparse_strip.fill_axis_nearest_1to1` | 72 | 1.90% |
| 8 | `external` | 43 | 1.14% |
| 9 | `cli.hex32` | 37 | 0.98% |
| 10 | `jbig2.compose_aligned_words` | 32 | 0.85% |
| 11 | `cli.sha_block` | 29 | 0.77% |
| 12 | `folio_render.hermite_bank_into` | 23 | 0.61% |
| 13 | `folio_render.round_to_int` | 14 | 0.37% |
| 14 | `jbig2.Bitmap__compose` | 14 | 0.37% |
| 15 | `folio_render.invert_1bit_bitmap_inplace` | 10 | 0.26% |
| 16 | `sparse_strip.source_over_masked` | 9 | 0.24% |
| 17 | `folio_render.normalize_hermite_into` | 8 | 0.21% |
| 18 | `sparse_strip.fine_rasterize` | 5 | 0.13% |
| 19 | `sparse_strip.Fine__run_cmd_words` | 3 | 0.08% |
| 20 | `sparse_strip.ImagePaint__fill_sampled_span` | 3 | 0.08% |
| 21 | `sparse_strip.image_axis_index` | 3 | 0.08% |
| 22 | `folio_render.clamped_ceil` | 2 | 0.05% |
| 23 | `folio_render.horizontal_gray_row` | 2 | 0.05% |
| 24 | `folio_render.stream_sample_rows_into_with` | 2 | 0.05% |
| 25 | `sparse_strip.strip_render` | 2 | 0.05% |
| 26 | `sparse_strip.visit_strip_fill_segments__mono_0L42_0P25_sparse_ustrip_u_u243a52db_N8_Bucketer` | 2 | 0.05% |
| 27 | `sparse_strip.Fine__sampled_fill` | 2 | 0.05% |
| 28 | `pion_simd_strip_flush16` | 2 | 0.05% |
| 29 | `sparse_strip.Fine__fill_span` | 2 | 0.05% |
| 30 | `sparse_strip.Bucketer__row_pop_buf` | 2 | 0.05% |

</details>

<details><summary>67 · top 30 sampled symbols</summary>

| Rank | Symbol | Samples | Share |
| --- | --- | --- | --- |
| 1 | `jbig2.read_generic_t0_row` | 2071 | 63.43% |
| 2 | `folio_render.horizontal_gray_exact_rgba` | 359 | 11.00% |
| 3 | `folio_render.vertical_1bit_byte_swar` | 275 | 8.42% |
| 4 | `folio_render.vertical_1bit_row` | 90 | 2.76% |
| 5 | `pion_rc_inc` | 86 | 2.63% |
| 6 | `sparse_strip.ImagePaint__fill_axis_nearest` | 72 | 2.21% |
| 7 | `sparse_strip.fill_axis_nearest_1to1` | 59 | 1.81% |
| 8 | `external` | 36 | 1.10% |
| 9 | `jbig2.compose_aligned_words` | 35 | 1.07% |
| 10 | `folio_render.hermite_bank_into` | 26 | 0.80% |
| 11 | `cli.hex32` | 24 | 0.74% |
| 12 | `cli.sha_block` | 20 | 0.61% |
| 13 | `jbig2.Bitmap__compose` | 18 | 0.55% |
| 14 | `folio_render.round_to_int` | 17 | 0.52% |
| 15 | `folio_render.invert_1bit_bitmap_inplace` | 8 | 0.25% |
| 16 | `folio_render.normalize_hermite_into` | 8 | 0.25% |
| 17 | `sparse_strip.source_over_masked` | 6 | 0.18% |
| 18 | `folio_render.horizontal_gray_row` | 5 | 0.15% |
| 19 | `sparse_strip.Fine__run_cmd_words` | 4 | 0.12% |
| 20 | `pion_rc_dec` | 4 | 0.12% |
| 21 | `pion_simd_strip_line4` | 3 | 0.09% |
| 22 | `sparse_strip.fine_rasterize` | 2 | 0.06% |
| 23 | `folio_render.stream_sample_rows_into_with` | 2 | 0.06% |
| 24 | `sparse_strip.Tiles__make_tiles` | 2 | 0.06% |
| 25 | `sparse_strip.image_axis_index` | 2 | 0.06% |
| 26 | `sparse_strip.fine_pack_row` | 2 | 0.06% |
| 27 | `pion_rc_inc_mask` | 2 | 0.06% |
| 28 | `pion_simd_fill_rgba8` | 2 | 0.06% |
| 29 | `pion_alloc_uninit` | 2 | 0.06% |
| 30 | `sparse_strip.Bucketer__push_layer_node` | 1 | 0.03% |

</details>

<details><summary>68 · top 30 sampled symbols</summary>

| Rank | Symbol | Samples | Share |
| --- | --- | --- | --- |
| 1 | `jbig2.read_generic_t0_row` | 1991 | 62.57% |
| 2 | `folio_render.horizontal_gray_exact_rgba` | 341 | 10.72% |
| 3 | `folio_render.vertical_1bit_byte_swar` | 282 | 8.86% |
| 4 | `folio_render.vertical_1bit_row` | 98 | 3.08% |
| 5 | `pion_rc_inc` | 80 | 2.51% |
| 6 | `sparse_strip.fill_axis_nearest_1to1` | 62 | 1.95% |
| 7 | `sparse_strip.ImagePaint__fill_axis_nearest` | 60 | 1.89% |
| 8 | `cli.hex32` | 38 | 1.19% |
| 9 | `external` | 34 | 1.07% |
| 10 | `jbig2.compose_aligned_words` | 33 | 1.04% |
| 11 | `folio_render.hermite_bank_into` | 31 | 0.97% |
| 12 | `cli.sha_block` | 24 | 0.75% |
| 13 | `folio_render.round_to_int` | 14 | 0.44% |
| 14 | `folio_render.normalize_hermite_into` | 9 | 0.28% |
| 15 | `sparse_strip.source_over_masked` | 9 | 0.28% |
| 16 | `jbig2.Bitmap__compose` | 9 | 0.28% |
| 17 | `sparse_strip.fine_rasterize` | 5 | 0.16% |
| 18 | `folio_render.invert_1bit_bitmap_inplace` | 4 | 0.13% |
| 19 | `sparse_strip.Fine__fill_span` | 3 | 0.09% |
| 20 | `sparse_strip.Fine__run_cmd_words` | 3 | 0.09% |
| 21 | `pion_simd_strip_flush16` | 3 | 0.09% |
| 22 | `pion_rc_dec` | 3 | 0.09% |
| 23 | `folio_render.horizontal_gray_row` | 3 | 0.09% |
| 24 | `sparse_strip.visit_strip_fill_segments__mono_0L42_0P25_sparse_ustrip_u_u243a52db_N8_Bucketer` | 3 | 0.09% |
| 25 | `jbig2.read_generic_mq` | 2 | 0.06% |
| 26 | `sparse_strip.Tiles__make_tiles` | 2 | 0.06% |
| 27 | `pion_simd_strip_line4` | 2 | 0.06% |
| 28 | `pion_alloc_uninit` | 2 | 0.06% |
| 29 | `sparse_strip.Bucketer__row_pop_buf` | 2 | 0.06% |
| 30 | `sparse_strip.ImagePaint__fill_sampled_span` | 2 | 0.06% |

</details>

<details><summary>cold · top 30 sampled symbols</summary>

| Rank | Symbol | Samples | Share |
| --- | --- | --- | --- |
| 1 | `pion_simd_strip_line4` | 385 | 25.20% |
| 2 | `sparse_strip.Tiles__make_tiles` | 149 | 9.75% |
| 3 | `external` | 120 | 7.85% |
| 4 | `sparse_strip.Flattener__flatten_cubic` | 115 | 7.53% |
| 5 | `sparse_strip.strip_render` | 107 | 7.00% |
| 6 | `sparse_strip.black_mask_row` | 94 | 6.15% |
| 7 | `pion_simd_strip_flush16` | 81 | 5.30% |
| 8 | `sparse_strip.Tiles__merge_sort_tiles` | 62 | 4.06% |
| 9 | `sparse_strip.output_lines` | 36 | 2.36% |
| 10 | `sparse_strip.write_row_extents` | 34 | 2.23% |
| 11 | `sparse_strip.Bucketer__row_append_cmd` | 28 | 1.83% |
| 12 | `pion_alloc_uninit` | 27 | 1.77% |
| 13 | `pion_rc_dec` | 24 | 1.57% |
| 14 | `sparse_strip.StripGenerator__generate_path` | 24 | 1.57% |
| 15 | `sparse_strip.Flattener__curve_to` | 21 | 1.37% |
| 16 | `pion_arr_new` | 20 | 1.31% |
| 17 | `pion_rc_dec_mask` | 16 | 1.05% |
| 18 | `pion_rc_inc` | 15 | 0.98% |
| 19 | `sparse_strip.FramePath__matches` | 14 | 0.92% |
| 20 | `sparse_strip.visit_strip_fill_segments__mono_0L42_0P25_sparse_ustrip_u_ude4d46ac_N8_Bucketer` | 14 | 0.92% |
| 21 | `sparse_strip.StripGenerator__flatten_fill` | 10 | 0.65% |
| 22 | `sparse_strip.nearest_dist_sq` | 10 | 0.65% |
| 23 | `sparse_strip.KBezPath__push_raw` | 9 | 0.59% |
| 24 | `sparse_strip.Flattener__cb_line` | 8 | 0.52% |
| 25 | `sparse_strip.Recorder__push_draw` | 7 | 0.46% |
| 26 | `sparse_strip.KBezPath__buf_ok` | 6 | 0.39% |
| 27 | `sparse_strip.Bucketer__bucket_commands` | 6 | 0.39% |
| 28 | `pion_pkg_0L25_sparse_ustrip_u_ude4d46ac_impl_StripVisitor_Bucketer_alpha_fill` | 5 | 0.33% |
| 29 | `pion_sha256_hex` | 5 | 0.33% |
| 30 | `sparse_strip.Bucketer__ensure_row_layers` | 4 | 0.26% |

</details>

<details><summary>affine · top 30 sampled symbols</summary>

| Rank | Symbol | Samples | Share |
| --- | --- | --- | --- |
| 1 | `pion_simd_strip_line4` | 352 | 26.49% |
| 2 | `sparse_strip.Flattener__flatten_cubic` | 153 | 11.51% |
| 3 | `sparse_strip.Tiles__make_tiles` | 101 | 7.60% |
| 4 | `external` | 99 | 7.45% |
| 5 | `sparse_strip.black_mask_row` | 80 | 6.02% |
| 6 | `sparse_strip.strip_render` | 72 | 5.42% |
| 7 | `sparse_strip.Tiles__merge_sort_tiles` | 62 | 4.67% |
| 8 | `sparse_strip.output_lines` | 56 | 4.21% |
| 9 | `pion_simd_strip_flush16` | 56 | 4.21% |
| 10 | `sparse_strip.Bucketer__row_append_cmd` | 39 | 2.93% |
| 11 | `pion_rc_dec` | 27 | 2.03% |
| 12 | `sparse_strip.write_row_extents` | 25 | 1.88% |
| 13 | `sparse_strip.StripGenerator__generate_path` | 25 | 1.88% |
| 14 | `sparse_strip.visit_strip_fill_segments__mono_0L42_0P25_sparse_ustrip_u_ude4d46ac_N8_Bucketer` | 18 | 1.35% |
| 15 | `pion_alloc_uninit` | 17 | 1.28% |
| 16 | `pion_rc_inc` | 12 | 0.90% |
| 17 | `sparse_strip.Flattener__curve_to` | 12 | 0.90% |
| 18 | `sparse_strip.estimate_num_quads` | 9 | 0.68% |
| 19 | `sparse_strip.nearest_dist_sq` | 8 | 0.60% |
| 20 | `sparse_strip.Bucketer__row_push_cmd` | 8 | 0.60% |
| 21 | `sparse_strip.StripGenerator__flatten_fill` | 8 | 0.60% |
| 22 | `pion_rc_immortalize` | 7 | 0.53% |
| 23 | `pion_arr_new` | 7 | 0.53% |
| 24 | `pion_pkg_0L20_sparse_ustrip_ubench_fn_draw` | 6 | 0.45% |
| 25 | `pion_pkg_0L25_sparse_ustrip_u_ude4d46ac_impl_StripVisitor_Bucketer_alpha_fill` | 6 | 0.45% |
| 26 | `sparse_strip.KBezPath__copy` | 5 | 0.38% |
| 27 | `sparse_strip.Bucketer__ensure_row_layers` | 5 | 0.38% |
| 28 | `pion_rc_dec_mask` | 5 | 0.38% |
| 29 | `sparse_strip.Bucketer__bucket_commands` | 4 | 0.30% |
| 30 | `sparse_strip.CulledWindings__reset` | 4 | 0.30% |

</details>

<details><summary>long · top 30 sampled symbols</summary>

| Rank | Symbol | Samples | Share |
| --- | --- | --- | --- |
| 1 | `pion_simd_strip_line4` | 1036 | 42.77% |
| 2 | `sparse_strip.Tiles__make_tiles` | 273 | 11.27% |
| 3 | `sparse_strip.Tiles__radix_sort_tiles` | 249 | 10.28% |
| 4 | `external` | 207 | 8.55% |
| 5 | `sparse_strip.StripGenerator__flatten_fill` | 170 | 7.02% |
| 6 | `sparse_strip.strip_render` | 170 | 7.02% |
| 7 | `sparse_strip.black_mask_row` | 107 | 4.42% |
| 8 | `pion_simd_strip_flush16` | 96 | 3.96% |
| 9 | `sparse_strip.write_row_extents` | 35 | 1.45% |
| 10 | `pion_sha256_hex` | 9 | 0.37% |
| 11 | `sparse_strip.Bucketer__row_append_cmd` | 8 | 0.33% |
| 12 | `pion_alloc_uninit` | 6 | 0.25% |
| 13 | `sparse_strip.Bucketer__reset` | 5 | 0.21% |
| 14 | `pion_rc_inc` | 5 | 0.21% |
| 15 | `sparse_strip.fine_rasterize` | 4 | 0.17% |
| 16 | `sparse_strip.visit_strip_fill_segments__mono_0L42_0P25_sparse_ustrip_u_ude4d46ac_N8_Bucketer` | 4 | 0.17% |
| 17 | `pion_arr_new` | 4 | 0.17% |
| 18 | `sparse_strip.Bucketer__ensure_row_layers` | 3 | 0.12% |
| 19 | `pion_rc_dec_mask` | 3 | 0.12% |
| 20 | `sparse_strip.RenderContext__render_to_rgba8_with_prefix` | 3 | 0.12% |
| 21 | `sparse_strip.Bucketer__bucket_commands` | 2 | 0.08% |
| 22 | `sparse_strip.Tiles__ensure_scratch` | 2 | 0.08% |
| 23 | `sparse_strip.RenderContext__record_fill` | 2 | 0.08% |
| 24 | `pion_rc_inc_mask` | 2 | 0.08% |
| 25 | `pion_pkg_0L25_sparse_ustrip_u_ude4d46ac_impl_StripVisitor_Bucketer_alpha_fill` | 2 | 0.08% |
| 26 | `pion_rc_dec` | 2 | 0.08% |
| 27 | `pion_arr_truncate` | 1 | 0.04% |
| 28 | `sparse_strip.vello_default_stroke` | 1 | 0.04% |
| 29 | `sparse_strip.StripGenerator__generate_filled_path` | 1 | 0.04% |
| 30 | `pion_str_eq` | 1 | 0.04% |

</details>

## Output verification

Each row uses the input and zero-based page from the 014 table. Row 47 comes from `custom_expected.tsv`, all others from `corpus/manifest.json`. The driver checked each file digest, then compared the entire A and B CLI record including page geometry, logical dimensions, status and the digest of RGBA bytes after the 17-byte prefix.

| Row | px | Page | Size | A = B RGBA SHA-256 | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | 256 | 0 | 213×256 | `68275633838c71b409101711753ae5480fa493d719b85011a8b21f468eaec7bc` | ok |
| 2 | 1024 | 0 | 853×1024 | `4b41a925ccd22ad486ff72ce997ad1dfb872cb9efda7914dc37cbf66a5a9e5d6` | ok |
| 3 | 4096 | 0 | 2400×2880 | `5095ad1c73bb7ac624217310e69c8e73b0f5b978a93751d7ca43a249e8580dbb` | ok |
| 4 | 256 | 0 | 197×256 | `32cda12eec22a979e86777c608c5a3ac6c537bde79e92c186049a7cc1853c7dd` | ok |
| 5 | 1024 | 0 | 791×1024 | `1a3a654a0c4e7ca56200dd8e0f587bcd4e91db638013e5ac4528dbeddac40a10` | ok |
| 6 | 4096 | 0 | 3165×4096 | `02a1d0fa24f86d0afb8a095174cf1c3e54316ea735549aed438477c9f39c3603` | ok |
| 7 | 256 | 0 | 211×256 | `af65f055a920d5d04a7039a656f7f69cd757b27d87624b90cf18c94a7ee400b8` | ok |
| 8 | 1024 | 0 | 846×1024 | `b195b427bb1f756d78ee6df0b4150f78d807d0f0f9d03082c35947bedd9aa490` | ok |
| 9 | 4096 | 0 | 3386×4096 | `7ba5aa6c920ec36a3003fd587bacc1353eb6c3c2d6f3f37b77fd303f8cbdf36d` | ok |
| 10 | 256 | 0 | 170×256 | `b358881fee79cc446dd6b63a0e913e823b3ca36818c4bddea5df62fd5107294c` | ok |
| 11 | 1024 | 0 | 680×1024 | `cf5e197622ef8e4562716375aa752fdd4265bbb010498fa5f111c77f33d65e92` | ok |
| 12 | 4096 | 0 | 1592×2396 | `1b9e304a994790c9d2bd02f84eae316f22bfc1264f4702f9cf3a7228cb601067` | ok |
| 13 | 256 | 1 | 113×256 | `15c9df2e8383d06b80e71bcd2fa40cb798fd2dd060c3379ac81d7226a2a9802c` | ok |
| 14 | 1024 | 1 | 455×1024 | `ac068523cf486c4ece6df911bff2b9e9927a66ebfb81a531d1b25d421f8d600d` | ok |
| 15 | 4096 | 1 | 640×1440 | `178fc94ad1a380ec2ec2c82e23af671b9275abdc36e60ab712dcebdd5a7f88db` | ok |
| 16 | 1024 | 0 | 1024×896 | `128dd375d929769b914fae2081758c81bd3e4fb95d8dd4232a83a8e3a13aedf5` | ok |
| 17 | 1024 | 0 | 724×1024 | `4adf9b682914f70cd4bac0b6af22ecfc8eb607b3a87d80aa46cf1733e5db9d64` | ok |
| 18 | 1024 | 0 | 791×1024 | `e8045f72f6b91fae1d79217b838806064def1b75c637d8dc3fe2442563076b10` | ok |
| 19 | 1024 | 1 | 723×1024 | `8610e286effbaab6bde7d99017016ec8885ede312500a2dfa57e5fde274798a1` | ok |
| 20 | 1024 | 0 | 791×1024 | `16d4aefa6dd02fa3abaf59d0847e3c4c7bd373e69b1fcd286affd7489799eb6b` | ok |
| 21 | 1024 | 0 | 1023×760 | `a319696d3c912af433e048721427e51ec7ed5a568e1af37f907979f1064bf868` | ok |
| 22 | 1024 | 0 | 1024×314 | `7605a810cf8130a602e998f9e265c2159cd84a232e28e1c922a2ca41f4301942` | ok |
| 23 | 1024 | 0 | 791×1024 | `bdee79524bcd5fdb46853e6be24d1606d89370309d44ddfc3ae90e4e2bf1cd78` | ok |
| 24 | 1024 | 0 | 740×1024 | `79d279dc55382c65af1db7d174463253e4adfe7cc809320e2cb238297afc1947` | ok |
| 25 | 1024 | 0 | 724×1023 | `0e736836dc4386d4038324b5107ec4e95fc72bf73a17dc5e628a353d528c7d8d` | ok |
| 26 | 1024 | 0 | 723×1024 | `65fc966fefa905e5f39e493cefde499523dd4c06eb9f6bff1ca32b11b831028b` | ok |
| 27 | 1024 | 0 | 1024×1024 | `a437ebd7cb6ded28cf7410b10c1b2335b408ef92a96977b518db05dd147c53b3` | ok |
| 28 | 1024 | 0 | 1024×1024 | `03bee15cf5a89c722b24b9bc5b0ec3f7c7f33059e39390defa39bcd84addb284` | ok |
| 29 | 1024 | 0 | 791×1024 | `cc766fe39197e9aa9afa687f6fb1992a658a8a3670314dc671c86984cca2bd57` | ok |
| 30 | 1024 | 0 | 1024×1024 | `0dcf1484b75afb321ebea842f6540db362cbb96f4ee6b432ab5ed93886ec28a7` | ok |
| 31 | 1024 | 2 | 723×1024 | `ca026aef6f64379dc8125605b34ce465d69f30011a2e12994dff912a34bf4df0` | ok |
| 32 | 1024 | 0 | 587×1023 | `d247773bddc6480f14d002c266e51f2f2fdab52758abb52e9985b2246c87661a` | ok |
| 33 | 1024 | 0 | 724×1024 | `bcd379667496835c791138befdf0879608f19350e0203268db8d32ffd27026a6` | ok |
| 34 | 1024 | 0 | 701×1024 | `2b450bd116e74b02f4ceeab6d08294d2f85f2fbcc5f44890a9a5785c24eeb256` | ok |
| 35 | 1024 | 0 | 762×1024 | `97b6a50ce1a8c0027649dac8a2be4269c857d3f412f88b8f0ca9666c919e297b` | ok |
| 36 | 1024 | 0 | 1024×1024 | `49cdff8574bf4939a7da15b23d3db4ebbb75c1fd431f8ea950ba19120ea7f340` | ok |
| 37 | 1024 | 0 | 1024×1024 | `f06cd5c4a0e1d812c4081f3e4e622a5f7f8059edffaa92e167274953e4409c45` | ok |
| 38 | 1024 | 0 | 1024×1024 | `1f197859ac444d8f722e48a6b6687e527eee640d29a9193b55d56870ad3c9b38` | ok |
| 39 | 1024 | 0 | 724×1023 | `d5283af90eb97b74840f446a6aaf8cf088a8e3c19ea7eb02a77b97d1ed556887` | ok |
| 40 | 1024 | 0 | 321×1024 | `d93a628d8db96201e61e6990f1db73e496cc922b0d46f50bc07ddf35b562deb8` | ok |
| 41 | 1024 | 0 | 960×960 | `200be46840a2bcd822b56b24b9c2027d24913b9e01dec44f5c38e35370a202bb` | ok |
| 42 | 1024 | 0 | 1024×1024 | `3b42e94a65abb9778617d6a17ddd644d3bd39e0c7cd90c69e49faaab1889f7ad` | ok |
| 43 | 1024 | 1 | 1024×1007 | `5b4fbd33de9f2487dbdfe9c88b21e0a0cf8989f8647b2dab14f427fac0c8e66b` | ok |
| 44 | 1024 | 43 | 791×1024 | `6fe3ad46a5a48b52ec8f8adb36eba3a2475b806fb1cf21f8634eceb43a0a30a1` | ok |
| 45 | 1024 | 0 | 768×1024 | `02c1ea94a528422cf5067e405c7b64bb2e633380771f28968cb79571cb47ce18` | ok |
| 46 | 1024 | 0 | 1024×110 | `7df687dabe35c366a6c368e5aca7cb462615680af6af0c9dfeb77f5df47d96ef` | ok |
| 47 | 1024 | 0 | 791×1023 | `22eb367844b5f69bd7cc765797876b247a375c42b66c264ea13a6ea7a14bb509` | ok |
| 48 | 1024 | 0 | 800×800 | `003d1ac15a89939784953fd0a05741fb7f1def486583595e69e86d8281326a06` | ok |
| 49 | 1024 | 0 | 1024×512 | `cdbfae3c8d84cf30acd1f9a2863d2b253c516590e5f341c217e1c90807c90fc9` | ok |
| 50 | 1024 | 0 | 496×696 | `28eb0429db5db67aca16f1c93144df708297970502f510d540715379756faa56` | ok |
| 51 | 1024 | 0 | 1023×1023 | `7b89a572fd395deaf5af2c1d8d7b2b01a12fcc28b77d45f0d2212f317657099f` | ok |
| 52 | 1024 | 0 | 1023×750 | `7f7e9526b136ef675daf10e81fa8f17fe8cb9e3322172c8c706c5d0b5002b2d2` | ok |
| 53 | 1024 | 0 | 683×688 | `8468e0ea0ff8626675b2aac0605f788325da2dcc3a6ff836a14dc24a591b201e` | ok |
| 54 | 1024 | 0 | 799×398 | `704e3659134426bad3daae27783c83dd21b343ea1fa7eef75116dfa8908cf083` | ok |
| 55 | 1024 | 0 | 307×307 | `27a4143db0814b045f6daeffb47e5496b0411f4f90322bfa2337077113ed8bbe` | ok |
| 56 | 1024 | 0 | 1023×560 | `9695638256b071ca40a822d5d404bb36bbf097450fe9ffa47b082144c3d93a12` | ok |
| 57 | 1024 | 0 | 920×920 | `ffa01101ac516842b98cde51206fc056aca445ea67845f7befceba74678bbfb0` | ok |
| 58 | 1024 | 0 | 930×1024 | `c8ccee354aee620152e392629f615387533f981d23cf487602863e2945e58895` | ok |
| 59 | 1024 | 0 | 1024×1024 | `4bf2b12e5ae819c245dd96c5746a7a58c8fb9d4d46ed663df41be7707f38f3ca` | ok |
| 60 | 1024 | 0 | 1024×1024 | `6ea900e3a758d9642de6fd1f04fd3ecf46beeb6a26c8bf5e626874c275045fb6` | ok |
| 61 | 1024 | 0 | 1024×1024 | `6ea900e3a758d9642de6fd1f04fd3ecf46beeb6a26c8bf5e626874c275045fb6` | ok |
| 62 | 1024 | 0 | 724×1024 | `565fd0c748339287fd7b0973c63c5c30a540a78a32de35015ee036968586255a` | ok |
| 63 | 1024 | 1 | 724×1024 | `d3d0ceb16675dd8c5bff442e9d576e797d960122226117bbe056ff2c52c1c47c` | ok |
| 64 | 1024 | 1 | 791×1024 | `f011cc7b27912662a278d52bfc90be4f39d14454293ac45e8df9f3425c5d13c4` | ok |
| 65 | 1024 | 1 | 762×1024 | `f7ad168aa6dbeff0d9bf05fbca8aeaa90e15b384824a27b5172cba789289b5a7` | ok |
| 66 | 1024 | 2 | 762×1024 | `46277173f6cb781323bb99ad63f5a9ad626799efcdda75e762f4fb3503c9b155` | ok |
| 67 | 1024 | 3 | 762×1024 | `f3af368791f39f6646e2fddec38d42f18cede8baff22ca859ab68407ab38c256` | ok |
| 68 | 1024 | 4 | 762×1024 | `566a8ae24880fb1145c46d3acb68646091a1bc96b293eadd3cca61e2265cd5c9` | ok |
| 69 | 1024 | 0 | 724×1024 | `7da82608c4f3a8d1532a24c838234f2256fc4e3e2ae767832f3b5915e62eff09` | ok |
| 70 | 1024 | 0 | 682×1024 | `d7ee2b46a6e60a7a7a8bb8e13cff063c4d53e2b2104ccb5e913c3d408a2e0d9d` | ok |
| 71 | 1024 | 2 | 682×1023 | `0326c195a6d55deb704ac06816e9218b7b35e573424e7a6b2a9c5e0289f35c6a` | ok |
| 72 | 1024 | 3 | 682×1023 | `ccf475c00630fc7fa4639bf8213a0c2a2230153d43f9f742e5dd255ce89f42d9` | ok |
| 73 | 1024 | 4 | 682×1023 | `7c231372d70f40eb590e09d22e028827d3ade387f1d134d5e89b748e88220833` | ok |
| 74 | 1024 | 0 | 768×1024 | `02c1ea94a528422cf5067e405c7b64bb2e633380771f28968cb79571cb47ce18` | ok |
| 75 | 1024 | 0 | 1024×1024 | `2c6e6ae2509f7b2cc2022b802f523663b44245cc8ae4b15179395772f7bcaafd` | ok |
| 76 | 1024 | 0 | 1024×1024 | `516567b5645bd3a88ddc6f39dc3bbc01b958ded6c5d79004857036212eae9713` | ok |
| 77 | 1024 | 0 | 1024×512 | `f0b77f5eec4b7f3d86df52936e4853dd733fd8287aa63c364c69a14578a654e4` | ok |
