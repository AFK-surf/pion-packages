# Folio 0.1.5 and sparse_strip 0.1.4 on Pion d599b924

Row 42 switches to integer wrapping for skewed bilinear repeat.
Row 44 shares source coordinates across four rows for quarter turns.
The experiments below also cover the rejected changes to tile generation,
path flattening, scratch retention and snapshot reuse.

A is `7e066d49120ead1e785179d7d8a1135616d743d2`. B includes the library
changes below. Both use release builds with Pion
`d599b924aeb6c75eee18e6fee846bf67ff2ab54a`. H is Hayro O3 and V is
Vello CPU 0.3.0. The host is a shared Linux x86-64 Ryzen 7 PRO 8845HS.
Each batch holds the same benchmark lock and runs on logical CPU 12.

All 77 Pion output lines match A byte for byte. By median, A wins 49/54 (90.7%) exact rows and B wins 50/54 (92.6%). By the lower bound, wins change from 43/54 (79.6%) for A to 40/54 (74.1%) for B. B has a lower median on 17/23 (73.9%) different-output rows, excluded from wins.

| Row | Scene | px | Page | N | A | B | Δ | A/B | LB95 | B/A-LB95 | H | H/B | LB95 | Pixels |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 2 | `vector_paths` | 1024 | 0 | 7 | 0.5343 | 0.4878/0.6960/0.9667 | +30.3% | 0.7826 | 0.6198 | 1.0121 | 0.9962 | 1.3001 | 1.1371 | diff |
| 4 | `path_rendering_16` | 256 | 0 | 105 | 1.0675 | 0.6312/1.0290/1.3628 | -3.6% | 1.0005 | 0.9691 | 0.9682 | 0.8301 | 0.8014 | 0.7741 | exact |
| 7 | `integration_coat_of_arms` | 256 | 0 | 105 | 13.1665 | 10.8050/12.9162/23.7405 | -1.9% | 0.9606 | 0.9308 | 1.0088 | 8.5333 | 0.6466 | 0.6222 | exact |
| 39 | `pdfjs_alphatrans` | 1024 | 0 | 7 | 2.5350 | 1.7763/2.2957/2.7132 | -9.4% | 1.0996 | 0.9555 | 0.7902 | 4.2110 | 1.9079 | 1.6692 | exact |
| 41 | `pattern_shading_type6_2` | 1024 | 0 | 7 | 633.0765 | 633.9987/688.6242/990.3973 | +8.8% | 1.0302 | 0.8430 | 0.7944 | 1914.2663 | 2.5828 | 2.2021 | diff |
| 42 | `pattern_tiling_nested` | 1024 | 0 | 105 | 7.4185 | 3.9065/5.9350/6.8231 | -20.0% | 1.2405 | 1.2072 | 0.7845 | 7.3643 | 1.2403 | 1.2026 | exact |
| 44 | `corpus_0004641` | 1024 | 43 | 7 | 35.8780 | 31.6807/32.7585/48.2722 | -8.7% | 1.0070 | 0.8829 | 0.8706 | 41.9756 | 1.1691 | 1.0401 | diff |
| 67 | `image_jbig2_2` | 1024 | 3 | 7 | 16.9342 | 15.9767/16.4495/19.9143 | -2.9% | 1.0140 | 0.9279 | 0.9024 | 17.1978 | 1.0217 | 0.9949 | exact |
| 68 | `image_jbig2_2` | 1024 | 4 | 7 | 17.8370 | 14.0405/15.8283/20.7563 | -11.3% | 1.0143 | 0.9633 | 0.9362 | 15.7104 | 1.0381 | 0.9325 | exact |
| 70 | `pdfjs_freeculture` | 1024 | 0 | 7 | 37.2600 | 37.1365/37.5680/45.0390 | +0.8% | 0.9520 | 0.8901 | 0.9821 | 16.3140 | 0.4390 | 0.3935 | diff |
| 74 | `encrypted_rc4_rev2` | 1024 | 0 | 7 | 0.5643 | 0.4642/0.6843/1.1141 | +21.3% | 0.8686 | 0.7135 | 0.9456 | 2.3598 | 3.7969 | 2.9210 | exact |

Row 42 beats Hayro over 105 triplets (H/B 1.2403, LB95 1.2026).
On row 44 the 105 direct pairs drop from 59.4165 to 51.2533 ms
(−13.7%, B/A 0.8659, LB95 0.8431). On row 2 a fresh 420-pair
holdout gives B/A 0.9946, LB95 0.9668. Including the preceding 21
and 105 pairs gives 1.0104, LB95 0.9862.

**Wall-time caveat.** Rows 41 and 68 have direct B/A lower bounds
above one. Row 7 has a pooled signal (1.0150, LB95 1.0040) but its
315 independent pairs give 1.0064 with LB95 0.9965. On row 41,
the following wall times use the mean of renders 2–5 in each process.

| Row 41 batch | Pairs | A ms | B ms | B/A | LB95 |
|---|---:|---:|---:|---:|---:|
| Triplets | 7 | 633.0765 | 688.6242 | 0.9707 | 0.7944 |
| Direct screen | 21 | 478.9468 | 502.0785 | 1.0545 | 1.0163 |
| Extra 1 | 35 | 708.4110 | 719.3690 | 1.0204 | 0.9825 |
| Extra 2 | 35 | 666.2885 | 662.0225 | 1.0034 | 0.9807 |
| Extra 3 | 35 | 507.6513 | 536.7095 | 1.0484 | 1.0207 |
| Three extra blocks | 105 | 631.9808 | 628.9783 | 1.0239 | 1.0066 |
| All direct | 126 | 606.0335 | 609.5104 | 1.0289 | 1.0132 |

The extra blocks have a slightly lower combined B median (−0.5%)
despite a higher paired geometric mean. The A median varies by
200.76 ms across blocks on this shared machine. This variation
alone cannot establish the cause.

A second way to summarize the same three blocks takes the median of
all five renders per launch, including the first. The A/B block
medians are 703.808/721.222, 670.630/667.432 and 494.173/541.714 ms.
The corresponding B/A geometric means are 1.0078, 0.9949 and 1.0598.
The A median dropped 29.8% from the first to the third block.

Separate locked checks used one render per process, one warmup
pair and alternating launch order. CPU is child user plus system
time from getrusage, including startup, opening, rendering and
hashing. The complete output was checked on each invocation.

| Row | Pairs | A CPU ms | B CPU ms | CPU B/A | LB95 | A wall ms | B wall ms | Wall B/A | LB95 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 41 | 21 | 730.033 | 726.216 | 0.9907 | 0.9629 | 771.648 | 750.044 | 0.9759 | 0.9258 |
| 68 | 105 | 53.104 | 53.281 | 1.0159 | 0.9966 | 54.956 | 56.707 | 1.0244 | 0.9994 |

Neither CPU check confirms the steady-render slowdown. For each
page the top ten sampled executable functions by combined count
have identical disassembly after removing addresses and RIP-relative
displacements while preserving branch labels. Row 41 spends 1637/3648
and 994/2165 samples in `CalcProgram::run`. Row 68 spends 666 and
883 samples in the JBIG2 generic row decoder. Neither profile has
samples in the changed quarter-turn or repeating bilinear routines.
Sampling cannot rule out infrequent calls. Row 68's 126 direct
wall pairs still give 1.0347, LB95 1.0081. These whole-process checks
do not establish equivalence of steady render times.

The line4 pilot medians are 3.318 ns for a checked call and
29.646 ns for the full call including computation. The subsequent
50-block rotating probe estimates 2.893 ns for call and checks
above loop overhead, plus 26.165 ns for preparation and computation.

Single times are medians in ms. Triples give min/median/p95 in ms.
Δ compares medians. Ratios use paired geometric means. Each LB95 is
the one-sided 95% Student t lower bound on log ratios transformed back
to a ratio, using [aa_stats.py](../aa_stats.py). B/A above one describes
a slowdown. Intervals are per comparison, without adjustment for multiple
tests or adaptive sampling. Shared load can move medians and paired
estimates in different directions.

## Where the time goes

A separate SIGPROF sampler recorded instruction pointers with a requested
997 µs ITIMER_PROF interval for at least four seconds per case. It subtracts
the executable load address and assigns each PC to the preceding text
symbol in sorted nm output. External covers PCs outside that range.
Counts include startup, allocation, hashing and output. Other includes
runtime, CLI, benchmark and non-Folio dependencies. Only explicitly
identified sparse_strip and folio_* symbols enter the library column.
In particular, subtracting line4 from 100% overstates library time.

| Case | Ticks | Line4 | Flush16 | Sparse+Folio | External | Other |
|---|---|---|---|---|---|---|
| Acold | 958 | 233 (24.3%) | 49 (5.1%) | 540 (56.4%) | 75 (7.8%) | 61 (6.4%) |
| Aaffine | 1025 | 245 (23.9%) | 42 (4.1%) | 566 (55.2%) | 68 (6.6%) | 104 (10.1%) |
| Along | 1090 | 449 (41.2%) | 45 (4.1%) | 475 (43.6%) | 107 (9.8%) | 14 (1.3%) |
| A4 | 1007 | 6 (0.6%) | 2 (0.2%) | 744 (73.9%) | 78 (7.7%) | 177 (17.6%) |
| A7 | 976 | 99 (10.1%) | 7 (0.7%) | 800 (82.0%) | 24 (2.5%) | 46 (4.7%) |
| A42 | 845 | 9 (1.1%) | 4 (0.5%) | 698 (82.6%) | 59 (7.0%) | 75 (8.9%) |
| A44 | 2687 | 1 (0.0%) | 76 (2.8%) | 930 (34.6%) | 156 (5.8%) | 1524 (56.7%) |
| A70 | 2286 | 1 (0.0%) | 2 (0.1%) | 902 (39.5%) | 29 (1.3%) | 1352 (59.1%) |
| A41 | 3648 | 0 (0.0%) | 0 (0.0%) | 3578 (98.1%) | 3 (0.1%) | 67 (1.8%) |
| A68 | 1102 | 0 (0.0%) | 0 (0.0%) | 354 (32.1%) | 18 (1.6%) | 730 (66.2%) |
| Bcold | 875 | 224 (25.6%) | 43 (4.9%) | 451 (51.5%) | 66 (7.5%) | 91 (10.4%) |
| Baffine | 665 | 164 (24.7%) | 27 (4.1%) | 374 (56.2%) | 39 (5.9%) | 61 (9.2%) |
| Blong | 772 | 335 (43.4%) | 51 (6.6%) | 318 (41.2%) | 59 (7.6%) | 9 (1.2%) |
| B4 | 906 | 7 (0.8%) | 4 (0.4%) | 686 (75.7%) | 37 (4.1%) | 172 (19.0%) |
| B7 | 1146 | 158 (13.8%) | 14 (1.2%) | 901 (78.6%) | 24 (2.1%) | 49 (4.3%) |
| B42 | 1007 | 18 (1.8%) | 3 (0.3%) | 820 (81.4%) | 70 (7.0%) | 96 (9.5%) |
| B44 | 2393 | 0 (0.0%) | 80 (3.3%) | 566 (23.7%) | 132 (5.5%) | 1615 (67.5%) |
| B70 | 2458 | 1 (0.0%) | 0 (0.0%) | 1030 (41.9%) | 32 (1.3%) | 1395 (56.8%) |
| B41 | 2165 | 0 (0.0%) | 0 (0.0%) | 2115 (97.7%) | 1 (0.0%) | 49 (2.3%) |
| B68 | 1444 | 1 (0.1%) | 0 (0.0%) | 443 (30.7%) | 13 (0.9%) | 987 (68.4%) |

The sparse processes render 1,200 frames each. Folio repeats row 4
1,000 times and rows 7 and 42 100 times per process. Rows 44 and 70 use 40 repeats, row 41 uses 12 and row 68 uses 100. Profiles measure
sample share, so a smaller share alone cannot establish a speedup.

- Cold and affine spend 99/958 and 98/1025 baseline ticks generating
  tiles, plus 69 and 111 flattening cubics. On long, line4, tile
  generation and radix sort use 449, 145 and 118 of 1,090 ticks.
  We tested adjacent tile emission and skipped coverage for certain
  exact boundary contacts. We also reduced cubic writes, reused
  equal-length snapshot arrays and retained bounded scratch buffers.
  The rotation below shows why a shorter synthetic long run alone
  did not justify keeping that group. All four changes were removed.
- Row 4 spends 167/1007 ticks parsing and 44 plus 42 in alpha and strip
  intersection. Keep both input arrays and the destination live through
  the final clip pointer access. The parser remains unchanged.
  Row 7 spends 113/976 ticks evaluating offset error and 99 in line4.
  Reusing one residual buffer did not establish a benefit on row 7.
  The final version leaves offset fitting unchanged.
- Row 42 uses exact integer wrapping in the existing small-coordinate
  branch. A negative remainder adds the dimension once. Large-coordinate
  handling, filtering weights and blend order stay unchanged.

### Row 44 regression investigation

The previous candidate R took 62.1872 ms against 60.4950 ms for A
in 105 separate pairs (+2.8%, B/A 1.0292, LB95 1.0065). Omitting one
pair split by a pause still gave LB95 1.0038. A and R both spend most
of their sparse strip samples in `ImagePaint::fill_sampled_span`,
566/2687 (21.1%) and 514/2162 (23.8%) of all samples respectively.
The same offset immediately after a source pixel load accounted for
357 and 326 samples. These profiles include JPEG 2000 decoding.

A separate 15-round rotation removed the offset buffer change (K),
then also flattening changes (F), then also generator changes (G).
The estimates overlap. They do not identify one causal change.
Times below are steady render medians in ms and comparisons use
paired log ratios against A and R in this rotation only.

| Build | Median | Build/A | LB95 | Build/R | LB95 |
|---|---|---|---|---|---|
| A | 75.9805 | 1.0000 | 1.0000 | 1.0387 | 0.9471 |
| R | 74.9215 | 0.9628 | 0.8779 | 1.0000 | 1.0000 |
| K | 73.9465 | 0.9193 | 0.8474 | 0.9548 | 0.8735 |
| F | 72.7415 | 0.9281 | 0.8742 | 0.9640 | 0.8675 |
| G | 70.6215 | 0.9484 | 0.8882 | 0.9850 | 0.8858 |

The observed 1024×792 nearest-neighbor source has a quarter turn.
Its inverse transform has zero diagonal coefficients. Each unmasked,
untinted, full-opacity pad span can therefore clamp its four source
columns once and calculate a single source row per destination column.
The loop advances y by repeated double addition and clamps in float.
A group of four opaque pixels can skip destination reads. Translucent
pixels still use the same source-over arithmetic. Tests compare both
directions, fractional scaling, padding and arbitrary alpha to the
per-pixel cursor. In D (after the image fix) the two span functions
together accounted for 174/1920 ticks (9.1%). An independent 105-pair
comparison of D and A gave 102.1898 to 84.5775 ms (−17.2%).
The final B is measured separately below. Row 44 differs from Hayro
and never counts as a cross-engine win.

### Row 70 and the final cut

D slowed row 70 by 4.9% in a separate 105-pair comparison (37.1633 to
38.9948 ms, D/A 1.0293, LB95 1.0152). This page spends most of its time
decoding and converting images. In the A/D samples, JPEG `rgb_row`
accounts for 474/2286 and 523/2476 ticks, `convert_icc_rgb` for 230/2286
and 324/2476. Neither `black_mask_row` nor `make_tiles` appears.
`strip_render` accounts for zero and one tick respectively. The two
leading functions have matching instruction sequences after removing
branch targets and RIP-relative offsets. The ICC function moves in the
binary. The measurements cannot separate code layout from load variation.

The following rotation compares each variant to A. Each cell gives
its geometric time ratio and LB95. Each variant starts from D and
restores one part of A. N restores black mask stores, T restores tile
and strip code, L restores flattening, G restores generator code and
S restores scratch release. I keeps only the image and clip changes.
PDF rows use five renders and discard the first. Sparse modes use
400-frame processes, with the same digest requirement for every build.

| Mode | Rounds | D | N | T | L | G | S | I |
|---|---|---|---|---|---|---|---|---|
| v39 | 8 | 1.0381/0.9560 | 1.0271/0.9524 | 0.9855/0.9240 | 0.9641/0.9230 | 1.0154/0.9398 | 1.0190/0.9265 | 0.9679/0.9230 |
| v42 | 8 | 0.8371/0.8007 | 0.8020/0.7897 | 0.8032/0.7827 | 0.7986/0.7789 | 0.7975/0.7813 | 0.8199/0.7946 | 0.8510/0.7894 |
| v44 | 8 | 0.9452/0.8566 | 0.8995/0.8433 | 0.9181/0.8648 | 0.8913/0.8309 | 0.9165/0.8539 | 0.9330/0.8696 | 0.8919/0.8422 |
| v67 | 8 | 0.9347/0.8055 | 0.9900/0.8982 | 0.9040/0.7974 | 0.9133/0.7932 | 0.9326/0.8462 | 0.9225/0.8118 | 0.9585/0.9081 |
| v70 | 24 | 1.0182/0.9844 | 1.0144/0.9824 | 1.0224/0.9958 | 0.9947/0.9477 | 0.9714/0.9258 | 1.0242/0.9808 | 1.0281/0.9908 |
| affine | 16 | 0.9842/0.9465 | 1.0013/0.9701 | 0.9681/0.9327 | 0.9949/0.9538 | 1.0258/0.9662 | 1.0393/0.9450 | 1.0231/0.9525 |
| cold | 16 | 0.9836/0.9088 | 1.0388/0.9564 | 0.9615/0.8793 | 0.9674/0.9103 | 1.0420/0.9687 | 1.0024/0.9285 | 1.0236/0.9615 |
| fill | 16 | 0.8769/0.8282 | 0.8930/0.8564 | 0.8778/0.8006 | 0.9329/0.8613 | 0.9467/0.8636 | 0.8703/0.7930 | 0.9242/0.8731 |
| long | 16 | 0.9385/0.9045 | 0.9391/0.9113 | 0.9717/0.9436 | 0.9201/0.8963 | 0.9254/0.9044 | 0.9229/0.8990 | 0.9958/0.9670 |
| stroke-curves | 16 | 0.9900/0.9385 | 1.0290/0.9358 | 0.9775/0.8958 | 0.9504/0.9093 | 0.9355/0.8399 | 0.9303/0.8466 | 0.9617/0.8826 |
| stroke | 16 | 0.9764/0.9223 | 0.9566/0.8974 | 0.9318/0.8268 | 0.9776/0.8845 | 0.9598/0.8613 | 1.0339/0.9687 | 1.0277/0.9699 |


Removing generator changes avoids new pointer comparisons and mutable
snapshot reuse. G had the lowest row 70 ratio in the rotation. These
short runs do not isolate a causal branch. A separate 105 pairs each
on rows 70, 39 and 67 gave G/A 0.9930, 0.9908 and 0.9963 with lower
bounds 0.9748, 0.9683 and 0.9863. A second check on G gave 0.9997
with LB95 0.9886 on row 70 across 315 pairs. Row 7 slowed down in
both 105 and 210 pairs (combined G/A 1.0173, LB95 1.0097). The final
cut removes the tile, strip, flatten and scratch changes together.

I keeps only the sampler and clip changes. J also keeps the black
mask stores. These independent pilot batches use 105 pairs per row.

| Variant | Row | N | A | Variant | Variant/A | LB95 |
|---|---|---|---|---|---|---|
| I | 7 | 105 | 8.5262 | 8.4893 | 1.0105 | 0.9954 |
| I | 70 | 105 | 34.6855 | 35.5745 | 1.0095 | 0.9949 |
| I | 39 | 105 | 1.4343 | 1.4410 | 1.0105 | 0.9893 |
| I | 67 | 105 | 14.4015 | 14.4015 | 0.9992 | 0.9929 |
| J | 7 | 105 | 7.9912 | 8.0023 | 0.9984 | 0.9892 |
| J | 70 | 105 | 39.7037 | 40.4252 | 1.0229 | 0.9913 |
| J | 39 | 105 | 1.6107 | 1.6160 | 1.0263 | 1.0025 |
| J | 67 | 105 | 17.4447 | 17.6775 | 1.0159 | 0.9959 |

J flagged row 39 in the pilot. The final B rebuild matched I byte for byte. Its tables below use
fresh runs and exclude pilot samples.

## Cost of a line4 call

A separate C probe uses the pinned runtime source at `-O2 -ffp-contract=off`.
The same six-argument ABI carries three Pion arrays, an offset and two
tile coordinates. Each block rotates five variants, two million iterations
each, alternating two non-horizontal lines in hot storage. Disassembly
shows distinct direct calls. The empty stub is noinline/noipa. Checked
retains all three real slice guards. Setup runs the runtime prefix
through slope computation with a compiler barrier to keep its outputs live.
Full runs the real SSE2 implementation. The loop keeps the alternating
index live. Values are ns/iteration across 50 blocks. Increment is a
paired arithmetic difference with one-sided t bounds in ns.

| Variant | Median | Mean | Subtract | Increment | Lower95 | Upper95 |
|---|---|---|---|---|---|---|
| loop | 0.4101 | 0.4047 | loop | 0.0000 | 0.0000 | 0.0000 |
| call | 1.3114 | 1.3613 | loop | 0.9566 | 0.8878 | 1.0254 |
| checked | 3.2831 | 3.2978 | call | 1.9365 | 1.8015 | 2.0714 |
| setup | 6.3799 | 6.4325 | checked | 3.1347 | 2.8792 | 3.3903 |
| full | 28.2257 | 29.4624 | setup | 23.0299 | 22.1093 | 23.9505 |
| checked | 3.2831 | 3.2978 | loop | 2.8931 | 2.7141 | 3.0721 |
| full | 28.2257 | 29.4624 | checked | 26.1646 | 25.1320 | 27.1973 |

The net 29.06 ns divides into 0.96 ns for argument passing and call/return,
1.94 ns for validation, 3.13 ns for scalar preparation and 23.03 ns for
the remaining core. Preparation and computation together cost 26.16 ns.
The checked boundary accounts for 10.0% of net time
on this probe. These are incremental estimates with compiler scheduling
and register allocation effects. They exclude Pion caller traversal and
cannot be extrapolated as fixed costs for every line in a page.

<details>
<summary>Reproduce the isolated probe with the pinned runtime</summary>

Compile with the runtime include path, link libpionrt.a, libm and pthread,
then pin to the same CPU. Output fields are block, variant, ns and checksum.

```c
#include "pion_simd_strip.c"
#include <stdio.h>
#include <time.h>
#define ARGS void*l,void*a,void*p,int i,float x,float y
__attribute__((noinline,noipa)) int empty(ARGS){return 0;}
__attribute__((noinline,noipa)) int checked(ARGS){
float*u=pion_strip_f32_slice(l,0,16),*v=pion_strip_f32_slice(a,0,4),*w=pion_strip_f32_slice(p,i,4);
asm volatile(""::"r"(u),"r"(v),"r"(w));return 0;}
__attribute__((noinline,noipa)) int32_t setup(
    void *loc, void *acc, void *lines, int32_t line_off,
    float tile_left_x, float tile_top_y) {
    float *loc16 = pion_strip_f32_slice(loc, 0, 16);
    float *acc4 = pion_strip_f32_slice(acc, 0, 4);
    const float *pline = pion_strip_f32_slice(lines, line_off, 4);

    float p0_x = pline[0] - tile_left_x;
    float p0_y = pline[1] - tile_top_y;
    float p1_x = pline[2] - tile_left_x;
    float p1_y = pline[3] - tile_top_y;
    if (p0_y == p1_y) return 0;

    float dyy = p0_y - p1_y;
    uint32_t dyy_bits = 0;
    memcpy(&dyy_bits, &dyy, 4);
    int dyy_nan = (dyy != dyy);
    float sign = dyy_nan ? dyy : ((dyy_bits & 0x80000000u) ? -1.0f : 1.0f);
    int32_t dir = dyy_nan ? 0 : ((dyy_bits & 0x80000000u) ? -1 : 1);

    float top_x = p1_x, top_y = p1_y, bot_x = p0_x, bot_y = p0_y;
    if (p0_y < p1_y) {
        top_x = p0_x; top_y = p0_y;
        bot_x = p1_x; bot_y = p1_y;
    }
    float y_slope = (bot_y - top_y) / (bot_x - top_x);
    float x_slope = 1.0f / y_slope;
    float line_px_base_yx = top_y * (-x_slope) + top_x;


asm volatile(""::"r"(loc16),"r"(acc4),"x"(top_x),"x"(top_y),"x"(bot_y),"x"(y_slope),"x"(x_slope),"x"(line_px_base_yx),"x"(sign),"r"(dir));
return dir;
}
double ns(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
int main(){
float u[16]={0},v[4]={0},w[8]={0.2,0.1,3.6,3.8,1.4,3.2,2.7,-0.2};
PionArray l={16,16,0,4,(void*)u},a={4,4,0,4,(void*)v},p={8,8,0,4,(void*)w};
#define N 2000000
#define RUN(id,expr) {int sum=0;double t=ns();for(int j=0;j<N;j++){int i=(j&1)*4;sum+=expr;}printf("%d %s %.6f %d\n",k,id,(ns()-t)/N,sum);}
for(int k=0;k<50;k++){
for(int h=0;h<5;h++)switch((k+h)%5){case 0:RUN("loop",({asm volatile(""::"r"(i):"memory");0;}))
break;case 1:RUN("call",empty(&l,&a,&p,i,0,0))
break;case 2:RUN("checked",checked(&l,&a,&p,i,0,0))
break;case 3:RUN("setup",setup(&l,&a,&p,i,0,0))
break;case 4:RUN("full",pion_simd_strip_line4(&l,&a,&p,i,0,0))
}}}
```

</details>

## Sparse strip

Run the two release benchmarks and the Rust release reference through
`scripts/bench_compare.py` with two warmups and rotating order. Each
process renders 400 frames at 256×256 and hashes the final RGBA buffer.
Every measured stdout digest must agree across the participating programs
and rounds. Peak RSS is decimal MB in A/B/V order. B ns/op uses 64 paths
per frame, 128 for blend, one for long and one rasterization for raster.

| Mode | N | A | B | Δ | A/B | LB95 | V | V/B | LB95 | B-ns/op | RSS-MB |
|---|---|---|---|---|---|---|---|---|---|---|---|
| cold | 84 | 70.2506/97.2369/119.9586 | 75.4581/98.7605/116.8788 | +1.6% | 0.9896 | 0.9737 | 37.8058/55.3935/64.1750 | 0.5582 | 0.5470 | 3858 | 3.00/2.99/3.76 |
| affine | 84 | 81.4266/126.5005/154.3871 | 75.5428/124.1508/151.3207 | -1.9% | 1.0272 | 1.0074 | 50.7627/68.7649/81.0755 | 0.5610 | 0.5498 | 4850 | 3.13/3.13/3.78 |
| long | 84 | 113.8684/181.7840/202.0373 | 125.3959/181.1146/196.5118 | -0.4% | 0.9851 | 0.9653 | 81.3044/121.7601/140.6725 | 0.6686 | 0.6558 | 452786 | 3.52/3.51/4.10 |
| fill | 63 | 17.5022/26.5753/34.0039 | 17.0573/27.1189/34.4005 | +2.0% | 0.9988 | 0.9688 | 40.3056/61.3984/72.9792 | 2.3018 | 2.2105 | 1059 | 2.97/3.00/3.80 |
| stroke | 63 | 27.4375/36.0758/42.8009 | 27.0357/36.9881/42.5653 | +2.5% | 0.9802 | 0.9537 | 48.3194/67.4147/76.8226 | 1.8430 | 1.8001 | 1445 | 3.12/3.13/3.85 |
| clip | 35 | 39.7702/52.9136/58.4912 | 39.8975/53.5809/62.9427 | +1.3% | 0.9962 | 0.9530 | 69.7500/85.8727/97.2750 | 1.6289 | 1.5815 | 2093 | 3.12/3.12/3.78 |
| raster | 35 | 10.3397/15.0805/17.9522 | 11.2141/14.8148/16.7879 | -1.8% | 1.0312 | 0.9795 | 17.7658/25.1997/29.2142 | 1.7156 | 1.6421 | 37037 | 3.00/2.97/3.80 |
| stroke-curves | 63 | 21.8157/33.9299/39.4238 | 21.2283/32.9137/39.8853 | -3.0% | 1.0120 | 0.9857 | diff | — | — | 1286 | 3.00/3.00 |
| alias | 35 | 18.0890/27.9005/30.3163 | 20.5251/28.8852/30.9971 | +3.5% | 0.9677 | 0.9291 | 46.7882/64.4659/71.1324 | 2.2891 | 2.2127 | 1128 | 3.00/2.99/3.73 |
| blend | 35 | 49.6936/77.5956/86.1064 | 49.6283/74.6544/86.2752 | -3.8% | 1.0227 | 0.9836 | 78.2994/112.4400/121.8359 | 1.5085 | 1.4607 | 1458 | 3.18/3.24/3.84 |

### Regression controls

An earlier candidate slowed stroke-curves by 2.26% in an independent
check (B/A LB95 1.0104). The final version removes the speculative row
mask branch and restores the original generator.
The final build also removes the paired black pixel stores.
The samples below cannot assign the entire regression to a single branch.

| Case | Build | N | generate_path | matches | black_mask_row | row_masks |
|---|---|---|---|---|---|---|
| stroke-curves | A | 768 | 15/768 (2.0%) | 24/768 (3.1%) | 136/768 (17.7%) | 44/768 (5.7%) |
| stroke-curves | Old | 777 | 25/777 (3.2%) | 23/777 (3.0%) | 113/777 (14.5%) | 46/777 (5.9%) |
| stroke-curves | B | 831 | 14/831 (1.7%) | 23/831 (2.8%) | 134/831 (16.1%) | 42/831 (5.1%) |
| fill | A | 718 | 20/718 (2.8%) | 37/718 (5.2%) | 221/718 (30.8%) | 0/718 (0.0%) |
| fill | Old | 783 | 19/783 (2.4%) | 35/783 (4.5%) | 194/783 (24.8%) | 0/783 (0.0%) |
| fill | B | 799 | 22/799 (2.8%) | 39/799 (4.9%) | 205/799 (25.7%) | 0/799 (0.0%) |
| stroke | A | 812 | 22/812 (2.7%) | 32/812 (3.9%) | 23/812 (2.8%) | 86/812 (10.6%) |
| stroke | Old | 837 | 17/837 (2.0%) | 30/837 (3.6%) | 32/837 (3.8%) | 92/837 (11.0%) |
| stroke | B | 842 | 16/842 (1.9%) | 35/842 (4.2%) | 31/842 (3.7%) | 77/842 (9.1%) |

Separate A/B checks alternate order. Pooled combines all primary and
direct pairs. The direct comparison
uses 105 pairs on cold, affine, long, stroke-curves, fill and stroke,
and 63 pairs on the other four modes.

| Mode | N | A | B | B/A | LB95 | Pooled-B/A | LB95 |
|---|---|---|---|---|---|---|---|
| cold | 105 | 93.7614 | 92.4207 | 0.9666 | 0.9520 | 0.9859 | 0.9748 |
| affine | 105 | 110.0977 | 108.3894 | 0.9923 | 0.9681 | 0.9839 | 0.9681 |
| long | 105 | 227.3429 | 223.6867 | 1.0247 | 0.9901 | 1.0204 | 0.9993 |
| fill | 105 | 24.3003 | 24.4952 | 0.9861 | 0.9588 | 0.9917 | 0.9713 |
| stroke | 105 | 31.9613 | 31.2256 | 0.9775 | 0.9516 | 0.9933 | 0.9739 |
| clip | 63 | 71.1102 | 69.7959 | 0.9793 | 0.9399 | 0.9880 | 0.9583 |
| raster | 63 | 21.6972 | 21.9470 | 1.0019 | 0.9686 | 0.9903 | 0.9629 |
| stroke-curves | 105 | 28.7387 | 29.2054 | 1.0140 | 0.9859 | 1.0042 | 0.9843 |
| alias | 63 | 39.7412 | 39.1316 | 1.0037 | 0.9680 | 1.0142 | 0.9870 |
| blend | 63 | 104.5117 | 106.0341 | 0.9876 | 0.9423 | 0.9841 | 0.9523 |

<details>
<summary>Final-buffer and stdout SHA-256</summary>

| Mode | RGBA SHA-256 | stdout SHA-256 |
|---|---|---|
| cold | `2d3c6d30033d99ed51807ee6d46e2f08430f2fe2fba304109a9c5c98101b08a4` | `65edbd3c40dcee5ef36f32ee632cec63204bb020dc74854e8686c5623c754075` |
| affine | `eba87781d2d2562f803a9ebd790cb18b6664294fb501a2e98a1f94d7b9407ea8` | `f7d67d3db637e2a4c79d82e938d71c0db8c8e0383d211922d8057364eebc1529` |
| long | `e81a88f4f9321770dc942b12736f12b1d12f4f4dccc7ed3dee2afa2e15c89aa6` | `19ddbf52854dcd3bfa493b83a5f653cc37ebc41e8a81532e288df0918bf0d009` |
| fill | `eb8e7ddc978970225a006b33ba6937eb77c443757b014eed78c129aa801d10a4` | `7778fa9fa3785fa90dbb19685442e06f12ff7bdcabdf00a1ecc4e850cb548c3c` |
| stroke | `cb19d676069df4d7dcff8c9d733ec2c9cda356dd92e79a391e53a5a73bd8919c` | `86bbfa6ee36d01e03346876c7c09e751d0bee8407a27cf596d04f81370aa4edb` |
| clip | `0e3a79ddda5ec528ceb76f55a1655c2df051e31e59cabe1fd75340ab981b1873` | `0e8e822a104944457470ede4f62427a65a7f870f4535d1ae1039c38c6d130910` |
| raster | `0e3a79ddda5ec528ceb76f55a1655c2df051e31e59cabe1fd75340ab981b1873` | `0e8e822a104944457470ede4f62427a65a7f870f4535d1ae1039c38c6d130910` |
| stroke-curves | `f341197667a583526bc1695ad44ffe255ca0dd72c8b1b81e0371fc169045f801` | `dcb965469a1ee447fe5c93bb3112512d3ba27a795aa82b0d9dbd5fdec2e88669` |
| alias | `9216cb32e0d3c3ecede2c997bfcfb0495a17ddf7213034b50927dbfe629cb730` | `e5a2ba036ea592316d9325c806b4de762995ec650f68042ba754780e90bfd46d` |
| blend | `caca85a8d364c3abc6cffcfcd534566d8c2f3aa7e0680b630b84c0183a2c6fcf` | `2178d597144fa5a11af28df335266f04b0fe28c2d4e00087a9dad4686a06f28b` |

The Vello stroke-curves output differs by one level at five pixels
(SHA-256 `3a2e040a637dd043813821ec9458f600c8c5e83913c67111d45b7c33ad087de6`).
It is excluded from cross-engine ranking. In a separate diagnostic,
63 rotating triplets using the same timer verified each engine against
its own digest. The following times describe **different outputs**.

| Mode | N | A | B | A/B | LB95 | V | V/B | LB95 | RSS-MB |
|---|---|---|---|---|---|---|---|---|---|
| stroke-curves (diff) | 63 | 19.6385/34.1916/39.6521 | 20.0590/32.6247/41.1422 | 1.0171 | 0.9785 | 91.7728/137.1110/150.2470 | 4.1317 | 4.0178 | 2.99/2.99/4.11 |

A separate 120-frame cold
diagnostic also differs between engines. A and B both produce
`218cf146a9a46c69d5b4fea14e274d5ab6d13cc4d0542493253ce0fb6fc37caf`
and V produces `b9b6171572045c191d48cfe4cc56b6fa355f00141267370db0f1c3cc6ebc3f26`.
The 400-frame agreement applies to that final frame only.

</details>

## Folio render intervals

Each batch starts with a warmup, then alternates ABH/HBA on the same
verified PDF and page with `--timing --repeat 5`. Each observation averages
the last four render intervals, excluding opening, first render, copy
and hashing. The complete stdout line must equal the per-engine
[reference](native-render-012.tsv) on every invocation, including input
digest, page, dimensions, logical size bits, RGBA SHA-256 and status.
Rows marked diff are diagnostic only and excluded from wins.

| Row | Scene | px | Page | N | A | B | Δ | A/B | LB95 | B/A-LB95 | H | H/B | LB95 | Pixels |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `vector_paths` | 256 | 0 | 7 | 0.2110 | 0.1460/0.1673/0.1826 | -20.7% | 1.2420 | 1.0450 | 0.6774 | 0.2523 | 1.5654 | 1.3976 | exact |
| 2 | `vector_paths` | 1024 | 0 | 7 | 0.5343 | 0.4878/0.6960/0.9667 | +30.3% | 0.7826 | 0.6198 | 1.0121 | 0.9962 | 1.3001 | 1.1371 | diff |
| 3 | `vector_paths` | 4096 | 0 | 7 | 5.0637 | 4.7670/5.2050/5.4677 | +2.8% | 0.9706 | 0.8836 | 0.9379 | 8.8703 | 1.7498 | 1.6338 | diff |
| 4 | `path_rendering_16` | 256 | 0 | 105 | 1.0675 | 0.6312/1.0290/1.3628 | -3.6% | 1.0005 | 0.9691 | 0.9682 | 0.8301 | 0.8014 | 0.7741 | exact |
| 5 | `path_rendering_16` | 1024 | 0 | 7 | 1.0947 | 0.8878/1.0150/1.5767 | -7.3% | 1.1083 | 0.8697 | 0.7080 | 2.5645 | 2.5352 | 2.2244 | exact |
| 6 | `path_rendering_16` | 4096 | 0 | 7 | 8.3558 | 7.3700/8.0255/9.1450 | -4.0% | 1.0003 | 0.9644 | 0.9638 | 26.6515 | 3.2130 | 2.9844 | exact |
| 7 | `integration_coat_of_arms` | 256 | 0 | 105 | 13.1665 | 10.8050/12.9162/23.7405 | -1.9% | 0.9606 | 0.9308 | 1.0088 | 8.5333 | 0.6466 | 0.6222 | exact |
| 8 | `integration_coat_of_arms` | 1024 | 0 | 7 | 16.4630 | 16.3460/16.6898/17.6740 | +1.4% | 0.9434 | 0.8843 | 0.9937 | 12.3133 | 0.7411 | 0.6926 | diff |
| 9 | `integration_coat_of_arms` | 4096 | 0 | 7 | 50.1048 | 45.9597/53.3740/56.0380 | +6.5% | 0.9365 | 0.8599 | 0.9804 | 50.0836 | 0.9465 | 0.8979 | diff |
| 10 | `page_rotation_90` | 256 | 0 | 7 | 0.0838 | 0.0825/0.0845/0.0934 | +0.9% | 1.0046 | 0.9601 | 0.9513 | 0.1265 | 1.5573 | 1.4246 | exact |
| 11 | `page_rotation_90` | 1024 | 0 | 7 | 0.3455 | 0.3360/0.3445/0.4775 | -0.3% | 1.0167 | 0.8420 | 0.8146 | 1.4051 | 3.9248 | 3.1974 | diff |
| 12 | `page_rotation_90` | 4096 | 0 | 7 | 1.8257 | 1.7172/1.9647/2.0997 | +7.6% | 0.9767 | 0.8946 | 0.9377 | 8.3634 | 4.3482 | 4.0668 | exact |
| 13 | `cropbox_rotate_2page` | 256 | 1 | 7 | 0.0255 | 0.0145/0.0185/0.0263 | -27.5% | 1.2574 | 0.9249 | 0.5849 | 0.0447 | 2.2514 | 1.8929 | exact |
| 14 | `cropbox_rotate_2page` | 1024 | 1 | 7 | 0.1138 | 0.1032/0.1115/0.1366 | -2.0% | 1.0170 | 0.9992 | 0.9661 | 1.2067 | 10.6771 | 10.0074 | exact |
| 15 | `cropbox_rotate_2page` | 4096 | 1 | 7 | 0.1865 | 0.1815/0.1990/0.7153 | +6.7% | 0.8899 | 0.7168 | 0.9052 | 1.7594 | 6.6317 | 4.2123 | exact |
| 16 | `text_standard14` | 1024 | 0 | 7 | 2.8180 | 2.6725/2.9055/4.0591 | +3.1% | 0.9079 | 0.8112 | 0.9842 | 4.3284 | 1.3897 | 1.2527 | exact |
| 17 | `font_type1_10` | 1024 | 0 | 7 | 6.5765 | 5.5042/5.9292/7.8194 | -9.8% | 1.0769 | 0.9416 | 0.8119 | 6.8742 | 1.0882 | 0.9931 | exact |
| 18 | `fonts_type1_latex` | 1024 | 0 | 7 | 8.1840 | 7.7912/8.4430/11.7456 | +3.2% | 0.9791 | 0.9436 | 0.9842 | 8.9532 | 1.0191 | 0.8929 | exact |
| 19 | `font_truetype_7` | 1024 | 1 | 7 | 5.4560 | 5.2890/5.3922/7.9407 | -1.2% | 0.9884 | 0.9115 | 0.9331 | 7.0906 | 1.2129 | 0.9682 | exact |
| 20 | `font_type1_cff_5` | 1024 | 0 | 7 | 2.6470 | 2.5833/2.6520/2.7684 | +0.2% | 0.9935 | 0.9631 | 0.9758 | 4.3688 | 1.6423 | 1.5386 | exact |
| 21 | `pdfjs_cid_cff` | 1024 | 0 | 7 | 0.9852 | 0.5750/0.6410/1.1162 | -34.9% | 1.1222 | 0.8284 | 0.6578 | 3.1983 | 3.9656 | 3.3749 | exact |
| 22 | `font_type3_filled_glyphs` | 1024 | 0 | 7 | 17.8000 | 16.0800/18.8555/19.0103 | +5.9% | 0.9503 | 0.8923 | 0.9881 | 18.3904 | 1.0172 | 0.9355 | diff |
| 23 | `pdfjs_simpletype3font` | 1024 | 0 | 7 | 0.3495 | 0.1925/0.2235/0.4812 | -36.1% | 1.3487 | 0.8059 | 0.4430 | 3.7420 | 14.8222 | 11.4332 | exact |
| 24 | `font_vertical` | 1024 | 0 | 7 | 3.7465 | 3.2963/3.9108/4.0212 | +4.4% | 0.9521 | 0.8299 | 0.9156 | 3.6459 | 1.0425 | 0.9082 | diff |
| 25 | `font_cid_2` | 1024 | 0 | 7 | 0.9862 | 0.5637/0.7500/1.8752 | -24.0% | 1.1998 | 0.9254 | 0.6429 | 3.9401 | 4.9668 | 3.5776 | exact |
| 26 | `pdfjs_arabiccidtruetype` | 1024 | 0 | 7 | 3.6975 | 3.0152/4.0152/8.2623 | +8.6% | 0.8436 | 0.6676 | 0.9382 | 8.1495 | 1.7473 | 1.2658 | exact |
| 27 | `image_rgb8_jpg` | 1024 | 0 | 7 | 2.5800 | 2.4540/2.5105/3.4776 | -2.7% | 1.0301 | 0.8265 | 0.7788 | 7.1909 | 2.6954 | 2.2421 | exact |
| 28 | `image_cmyk_icc_jpg` | 1024 | 0 | 7 | 6.0883 | 4.6865/4.9527/7.0421 | -18.7% | 1.1649 | 1.0187 | 0.7507 | 51.6633 | 9.0829 | 7.3673 | diff |
| 29 | `pdfjs_cmykjpeg` | 1024 | 0 | 7 | 4.4657 | 2.5642/3.5520/8.2738 | -20.5% | 1.3066 | 0.6349 | 0.3719 | 6.3505 | 1.3800 | 0.9433 | diff |
| 30 | `stream_jpx_5` | 1024 | 0 | 7 | 56.7978 | 43.5250/49.8640/57.8797 | -12.2% | 1.1039 | 0.8856 | 0.7268 | 51.4959 | 1.0912 | 0.8290 | diff |
| 31 | `stream_jpx_1` | 1024 | 2 | 7 | 10.8293 | 5.9045/11.4800/20.3113 | +6.0% | 0.9624 | 0.7811 | 0.8433 | 9.1235 | 0.8000 | 0.6587 | exact |
| 32 | `image_ccit_3` | 1024 | 0 | 7 | 4.1145 | 4.0868/4.5183/6.6091 | +9.8% | 0.8499 | 0.7237 | 1.0019 | 5.5142 | 1.0019 | 0.9293 | exact |
| 33 | `pdfjs_ccitt_EndOfBlock_false` | 1024 | 0 | 7 | 0.7232 | 0.7240/0.7915/2.0660 | +9.4% | 0.7106 | 0.5252 | 1.0402 | 0.9941 | 0.9370 | 0.7008 | exact |
| 34 | `image_jbig2_crash` | 1024 | 0 | 7 | 6.8590 | 5.7725/6.6280/9.5491 | -3.4% | 1.0239 | 0.9664 | 0.9218 | 9.8519 | 1.4011 | 1.2364 | exact |
| 35 | `image_jbig2_2` | 1024 | 0 | 7 | 16.2350 | 15.7770/18.2198/21.1666 | +12.2% | 1.0707 | 0.8613 | 0.7513 | 19.7657 | 1.1036 | 0.9504 | exact |
| 36 | `mask_luminosity` | 1024 | 0 | 7 | 2.9712 | 2.2098/2.5600/2.8689 | -13.8% | 1.1441 | 1.0005 | 0.7643 | 10.7522 | 4.1580 | 3.6121 | exact |
| 37 | `resvg_masking_mask_with_image` | 1024 | 0 | 7 | 3.1265 | 2.1608/2.5562/2.9408 | -18.2% | 1.2268 | 1.0682 | 0.7097 | 10.1612 | 4.3300 | 3.5989 | exact |
| 38 | `image_rgba8_icc` | 1024 | 0 | 7 | 4.7065 | 3.0365/3.5978/5.3195 | -23.6% | 1.2455 | 1.0270 | 0.6620 | 7.5464 | 1.9569 | 1.6329 | exact |
| 39 | `pdfjs_alphatrans` | 1024 | 0 | 7 | 2.5350 | 1.7763/2.2957/2.7132 | -9.4% | 1.0996 | 0.9555 | 0.7902 | 4.2110 | 1.9079 | 1.6692 | exact |
| 40 | `pattern_shading_type2_many` | 1024 | 0 | 7 | 9.7915 | 9.3350/11.9080/12.5609 | +21.6% | 0.9106 | 0.7921 | 0.9553 | 12.5736 | 1.0954 | 1.0332 | exact |
| 41 | `pattern_shading_type6_2` | 1024 | 0 | 7 | 633.0765 | 633.9987/688.6242/990.3973 | +8.8% | 1.0302 | 0.8430 | 0.7944 | 1914.2663 | 2.5828 | 2.2021 | diff |
| 42 | `pattern_tiling_nested` | 1024 | 0 | 105 | 7.4185 | 3.9065/5.9350/6.8231 | -20.0% | 1.2405 | 1.2072 | 0.7845 | 7.3643 | 1.2403 | 1.2026 | exact |
| 43 | `pdfjs_freeculture` | 1024 | 1 | 7 | 3.6947 | 3.3995/3.7182/4.0408 | +0.6% | 0.9827 | 0.9399 | 0.9733 | 4.2851 | 1.1554 | 1.0924 | exact |
| 44 | `corpus_0004641` | 1024 | 43 | 7 | 35.8780 | 31.6807/32.7585/48.2722 | -8.7% | 1.0070 | 0.8829 | 0.8706 | 41.9756 | 1.1691 | 1.0401 | diff |
| 45 | `encrypted_aes_256` | 1024 | 0 | 7 | 0.5232 | 0.4870/0.5968/0.6927 | +14.0% | 0.9058 | 0.8187 | 0.9978 | 2.0343 | 3.6300 | 3.3929 | exact |
| 46 | `xref_invalid_offsets` | 1024 | 0 | 7 | 0.8033 | 0.7805/0.9855/1.0744 | +22.7% | 0.9193 | 0.8486 | 1.0041 | 1.2948 | 1.5002 | 1.3891 | exact |
| 47 | `image_ccit_4` | 1024 | 0 | 7 | 5.2345 | 4.9405/5.3700/6.8402 | +2.6% | 0.9414 | 0.8281 | 0.9343 | 7.0458 | 1.3599 | 1.2238 | exact |
| 48 | `path_as_rect` | 1024 | 0 | 7 | 0.2547 | 0.1860/0.2293/0.4397 | -10.0% | 1.0593 | 0.8042 | 0.7166 | 1.7311 | 6.5227 | 5.3753 | exact |
| 49 | `path_re_current_point` | 1024 | 0 | 7 | 0.5170 | 0.3415/0.4845/1.1743 | -6.3% | 1.0018 | 0.6968 | 0.6943 | 2.4565 | 4.9269 | 3.5454 | diff |
| 50 | `path_rendering_2` | 1024 | 0 | 7 | 0.4225 | 0.3215/0.4288/0.6284 | +1.5% | 0.9189 | 0.7837 | 0.9282 | 0.7595 | 1.9400 | 1.4631 | exact |
| 51 | `path_rendering_4` | 1024 | 0 | 7 | 1.1615 | 1.0112/1.1470/1.2609 | -1.2% | 1.0608 | 0.9088 | 0.8077 | 2.5742 | 2.2210 | 2.0626 | diff |
| 52 | `path_rendering_6` | 1024 | 0 | 7 | 0.8005 | 0.6410/0.7945/0.8171 | -0.7% | 1.0870 | 0.9836 | 0.8325 | 1.0524 | 1.4017 | 1.3071 | diff |
| 53 | `path_rendering_9` | 1024 | 0 | 7 | 0.2198 | 0.1980/0.2230/0.2935 | +1.5% | 1.0352 | 0.8508 | 0.7940 | 1.4334 | 6.1312 | 5.6763 | exact |
| 54 | `path_rendering_11` | 1024 | 0 | 7 | 0.2645 | 0.1970/0.2850/0.3140 | +7.8% | 0.9235 | 0.8671 | 1.0166 | 1.2276 | 4.5287 | 4.1313 | diff |
| 55 | `path_rendering_12` | 1024 | 0 | 7 | 0.0772 | 0.0635/0.0755/0.0878 | -2.3% | 1.0319 | 0.9460 | 0.8884 | 0.1173 | 1.6885 | 1.4509 | diff |
| 56 | `path_rendering_13` | 1024 | 0 | 7 | 0.3728 | 0.3465/0.3640/0.3963 | -2.3% | 1.0042 | 0.9182 | 0.9105 | 1.6028 | 3.7203 | 2.6669 | exact |
| 57 | `path_rendering_14` | 1024 | 0 | 7 | 10.9422 | 10.7393/11.3682/17.4961 | +3.9% | 0.9972 | 0.8393 | 0.8440 | 9.1564 | 0.8383 | 0.6751 | diff |
| 58 | `path_rendering_15` | 1024 | 0 | 7 | 1.9465 | 1.5493/2.1822/3.0086 | +12.1% | 0.9995 | 0.8406 | 0.8414 | 3.3601 | 1.6109 | 1.2934 | diff |
| 59 | `clip_path_evenodd` | 1024 | 0 | 7 | 0.7030 | 0.6008/0.6428/0.7961 | -8.6% | 1.0726 | 0.9957 | 0.8654 | 2.3668 | 3.4874 | 3.2846 | diff |
| 60 | `clip_path_nested` | 1024 | 0 | 7 | 0.6492 | 0.6160/0.6562/0.8320 | +1.1% | 0.9561 | 0.8842 | 0.9673 | 1.9200 | 2.8536 | 2.6835 | diff |
| 61 | `resvg_masking_clipPath_nested_clip_path` | 1024 | 0 | 7 | 1.1007 | 0.8792/1.0877/1.1216 | -1.2% | 1.0082 | 0.9768 | 0.9610 | 3.7285 | 3.4554 | 3.3799 | diff |
| 62 | `xobject_1` | 1024 | 0 | 7 | 0.7652 | 0.4662/0.6845/1.0542 | -10.6% | 1.0175 | 0.8190 | 0.7910 | 1.0908 | 1.7398 | 1.3854 | exact |
| 63 | `font_type1_10` | 1024 | 1 | 7 | 7.1322 | 5.1967/8.2720/11.1181 | +16.0% | 0.8721 | 0.7603 | 0.9996 | 8.9840 | 1.1367 | 0.9953 | exact |
| 64 | `font_type1_cff_5` | 1024 | 1 | 7 | 0.8898 | 0.6470/1.1007/1.3678 | +23.7% | 0.9993 | 0.8113 | 0.8124 | 3.5662 | 3.4029 | 3.0470 | exact |
| 65 | `image_jbig2_2` | 1024 | 1 | 7 | 14.4285 | 13.7097/14.1065/15.4100 | -2.2% | 0.9996 | 0.9433 | 0.9440 | 14.7249 | 1.0994 | 1.0213 | exact |
| 66 | `image_jbig2_2` | 1024 | 2 | 7 | 15.1140 | 15.0328/15.3100/27.0515 | +1.3% | 0.9270 | 0.8698 | 1.0121 | 15.9011 | 0.9675 | 0.8842 | exact |
| 67 | `image_jbig2_2` | 1024 | 3 | 7 | 16.9342 | 15.9767/16.4495/19.9143 | -2.9% | 1.0140 | 0.9279 | 0.9024 | 17.1978 | 1.0217 | 0.9949 | exact |
| 68 | `image_jbig2_2` | 1024 | 4 | 7 | 17.8370 | 14.0405/15.8283/20.7563 | -11.3% | 1.0143 | 0.9633 | 0.9362 | 15.7104 | 1.0381 | 0.9325 | exact |
| 69 | `pdfjs_jbig2_symbol_offset` | 1024 | 0 | 7 | 0.4113 | 0.2592/0.4375/0.5094 | +6.4% | 1.0544 | 0.9636 | 0.8667 | 2.6282 | 7.2795 | 5.8045 | exact |
| 70 | `pdfjs_freeculture` | 1024 | 0 | 7 | 37.2600 | 37.1365/37.5680/45.0390 | +0.8% | 0.9520 | 0.8901 | 0.9821 | 16.3140 | 0.4390 | 0.3935 | diff |
| 71 | `pdfjs_freeculture` | 1024 | 2 | 7 | 2.0627 | 1.5582/2.1282/3.6245 | +3.2% | 0.9457 | 0.7236 | 0.8091 | 3.9798 | 1.7525 | 1.3423 | exact |
| 72 | `pdfjs_freeculture` | 1024 | 3 | 7 | 2.8457 | 1.8645/2.8220/5.0372 | -0.8% | 0.9760 | 0.7012 | 0.7362 | 3.8204 | 1.3833 | 0.9953 | exact |
| 73 | `pdfjs_freeculture` | 1024 | 4 | 7 | 1.6473 | 1.3270/1.5072/2.0145 | -8.5% | 1.0882 | 0.9506 | 0.8027 | 3.4296 | 2.2028 | 1.8511 | exact |
| 74 | `encrypted_rc4_rev2` | 1024 | 0 | 7 | 0.5643 | 0.4642/0.6843/1.1141 | +21.3% | 0.8686 | 0.7135 | 0.9456 | 2.3598 | 3.7969 | 2.9210 | exact |
| 75 | `object_stream_wrong_index` | 1024 | 0 | 7 | 0.6777 | 0.5323/0.6677/0.7134 | -1.5% | 1.0134 | 0.8736 | 0.8507 | 3.3404 | 5.1057 | 4.4361 | exact |
| 76 | `pdfjs_helloworld-bad` | 1024 | 0 | 7 | 0.5635 | 0.5005/0.5413/0.6409 | -3.9% | 1.0101 | 0.9383 | 0.9195 | 2.9549 | 5.3475 | 4.9148 | exact |
| 77 | `cropbox_rotate_2page` | 1024 | 0 | 7 | 0.2868 | 0.2275/0.2925/0.3677 | +2.0% | 0.9393 | 0.7881 | 0.8932 | 1.9194 | 6.3754 | 5.8617 | exact |

### Direct checks

Independent A/B batches alternate AB/BA after one warmup. Pooled adds
the A/B measurements from the triplets to all direct pairs on the row.
The evidence archive includes `native-render-015.tsv.gz` with the sum of four render
intervals in ns per engine. The H field is empty for direct pairs.

All 77 rows have independent paired checks. Rows 4, 7, 39, 42, 44,
67, 70 and 74 start with 105 pairs, the rest with 21. If any initial
direct, triplet or pooled B/A LB95 exceeds one, additional measurement
covers 210 or 105 pairs respectively. All measured pairs remain
in the aggregate. Flagged batches are broken down below.
Row 41 splits its 105 extra pairs into three locked blocks of 35, each with a warmup.

| Row | N | A | B | Δ | B/A | LB95 | Pooled-B/A | LB95 |
|---|---|---|---|---|---|---|---|---|
| 1 | 21 | 0.1600 | 0.1640 | +2.5% | 1.0073 | 0.9695 | 0.9525 | 0.9010 |
| 2 | 546 | 1.0837 | 1.0901 | +0.6% | 1.0104 | 0.9862 | 1.0134 | 0.9892 |
| 3 | 21 | 3.6865 | 3.7995 | +3.1% | 1.0006 | 0.8860 | 1.0079 | 0.9196 |
| 4 | 105 | 1.0653 | 1.0535 | -1.1% | 1.0112 | 0.9810 | 1.0053 | 0.9836 |
| 5 | 21 | 1.0765 | 1.2828 | +19.2% | 1.0383 | 0.9538 | 1.0025 | 0.9231 |
| 6 | 21 | 26.0388 | 19.6468 | -24.5% | 0.8558 | 0.7288 | 0.8897 | 0.7887 |
| 7 | 315 | 12.3265 | 12.3788 | +0.4% | 1.0064 | 0.9965 | 1.0150 | 1.0040 |
| 8 | 21 | 19.4760 | 18.8242 | -3.3% | 1.0458 | 0.9797 | 1.0493 | 0.9982 |
| 9 | 21 | 71.7313 | 71.6030 | -0.2% | 0.9746 | 0.9287 | 0.9971 | 0.9564 |
| 10 | 21 | 0.1598 | 0.1638 | +2.5% | 0.9649 | 0.8634 | 0.9724 | 0.8955 |
| 11 | 21 | 0.5925 | 0.6312 | +6.5% | 1.1214 | 0.9923 | 1.0853 | 0.9821 |
| 12 | 21 | 2.9910 | 3.1080 | +3.9% | 1.0593 | 0.9877 | 1.0503 | 0.9943 |
| 13 | 21 | 0.0280 | 0.0315 | +12.5% | 1.0125 | 0.8490 | 0.9531 | 0.8218 |
| 14 | 21 | 0.1765 | 0.1725 | -2.3% | 1.1793 | 0.9862 | 1.1269 | 0.9854 |
| 15 | 21 | 0.2958 | 0.2780 | -6.0% | 0.9394 | 0.7700 | 0.9824 | 0.8413 |
| 16 | 21 | 4.7518 | 4.7320 | -0.4% | 0.9825 | 0.9387 | 1.0109 | 0.9675 |
| 17 | 21 | 11.3317 | 10.8260 | -4.5% | 0.9551 | 0.9011 | 0.9484 | 0.9010 |
| 18 | 21 | 14.9298 | 14.6885 | -1.6% | 0.9652 | 0.9011 | 0.9789 | 0.9295 |
| 19 | 21 | 7.4620 | 6.8545 | -8.1% | 0.9474 | 0.8837 | 0.9631 | 0.9118 |
| 20 | 21 | 2.9817 | 2.9705 | -0.4% | 0.9053 | 0.8424 | 0.9296 | 0.8795 |
| 21 | 21 | 0.7785 | 0.7542 | -3.1% | 0.9820 | 0.9017 | 0.9584 | 0.8761 |
| 22 | 21 | 14.9780 | 14.8308 | -1.0% | 1.0118 | 0.9723 | 1.0218 | 0.9891 |
| 23 | 21 | 0.2268 | 0.2260 | -0.3% | 1.0587 | 0.9469 | 0.9685 | 0.8389 |
| 24 | 21 | 3.9678 | 3.7708 | -5.0% | 0.9420 | 0.8209 | 0.9680 | 0.8704 |
| 25 | 21 | 0.6577 | 0.6492 | -1.3% | 0.9726 | 0.8524 | 0.9357 | 0.8357 |
| 26 | 21 | 2.2130 | 1.8373 | -17.0% | 0.9155 | 0.8148 | 0.9766 | 0.8792 |
| 27 | 21 | 1.8555 | 1.8285 | -1.5% | 0.9928 | 0.9063 | 0.9873 | 0.9103 |
| 28 | 21 | 4.7985 | 4.7580 | -0.8% | 1.0262 | 0.8895 | 0.9814 | 0.8777 |
| 29 | 21 | 2.4710 | 2.4707 | -0.0% | 0.9495 | 0.8839 | 0.8997 | 0.7658 |
| 30 | 21 | 26.0577 | 25.4608 | -2.3% | 0.9868 | 0.9468 | 0.9659 | 0.9132 |
| 31 | 21 | 8.3875 | 8.3867 | -0.0% | 1.0211 | 0.9449 | 1.0256 | 0.9547 |
| 32 | 126 | 5.8259 | 5.8849 | +1.0% | 0.9979 | 0.9676 | 1.0065 | 0.9765 |
| 33 | 126 | 1.4183 | 1.4152 | -0.2% | 1.0025 | 0.9725 | 1.0205 | 0.9872 |
| 34 | 21 | 9.9365 | 10.0883 | +1.5% | 1.0071 | 0.9702 | 0.9994 | 0.9696 |
| 35 | 21 | 18.2990 | 17.8062 | -2.7% | 1.0024 | 0.9489 | 0.9849 | 0.9263 |
| 36 | 21 | 2.4455 | 2.6982 | +10.3% | 1.0520 | 0.9654 | 1.0044 | 0.9328 |
| 37 | 21 | 2.4592 | 2.4548 | -0.2% | 0.9739 | 0.9026 | 0.9315 | 0.8705 |
| 38 | 21 | 4.4478 | 4.0820 | -8.2% | 0.9981 | 0.9083 | 0.9452 | 0.8675 |
| 39 | 105 | 2.5642 | 2.5805 | +0.6% | 0.9755 | 0.9417 | 0.9713 | 0.9389 |
| 40 | 21 | 12.5635 | 12.4755 | -0.7% | 0.9694 | 0.8935 | 1.0001 | 0.9335 |
| 41 | 126 | 606.0335 | 609.5104 | +0.6% | 1.0289 | 1.0132 | 1.0258 | 1.0086 |
| 42 | 105 | 7.8327 | 6.1360 | -21.7% | 0.7993 | 0.7807 | 0.8027 | 0.7885 |
| 43 | 21 | 3.7390 | 3.7077 | -0.8% | 0.9761 | 0.9478 | 0.9864 | 0.9627 |
| 44 | 105 | 59.4165 | 51.2533 | -13.7% | 0.8659 | 0.8431 | 0.8734 | 0.8506 |
| 45 | 21 | 0.5395 | 0.5400 | +0.1% | 1.0017 | 0.9668 | 1.0263 | 0.9899 |
| 46 | 126 | 1.1481 | 1.0938 | -4.7% | 0.9556 | 0.9215 | 0.9621 | 0.9293 |
| 47 | 21 | 5.0420 | 5.0747 | +0.6% | 0.9980 | 0.9773 | 1.0137 | 0.9818 |
| 48 | 21 | 0.1693 | 0.1650 | -2.5% | 0.9912 | 0.9608 | 0.9792 | 0.9205 |
| 49 | 21 | 0.2582 | 0.2627 | +1.7% | 0.9986 | 0.9651 | 0.9985 | 0.9225 |
| 50 | 21 | 0.3063 | 0.3115 | +1.7% | 1.0075 | 0.9896 | 1.0271 | 0.9897 |
| 51 | 21 | 1.1153 | 1.1238 | +0.8% | 1.0096 | 0.9684 | 0.9925 | 0.9485 |
| 52 | 21 | 0.7380 | 0.7255 | -1.7% | 0.9675 | 0.9259 | 0.9554 | 0.9188 |
| 53 | 21 | 0.2315 | 0.2260 | -2.4% | 1.0078 | 0.9735 | 0.9972 | 0.9502 |
| 54 | 126 | 0.2701 | 0.2659 | -1.6% | 0.9780 | 0.9250 | 0.9832 | 0.9326 |
| 55 | 21 | 0.0825 | 0.0785 | -4.8% | 0.9480 | 0.8895 | 0.9532 | 0.9065 |
| 56 | 21 | 0.3643 | 0.3695 | +1.4% | 0.9487 | 0.8894 | 0.9602 | 0.9121 |
| 57 | 21 | 7.9070 | 8.1775 | +3.4% | 1.0112 | 0.9471 | 1.0091 | 0.9504 |
| 58 | 21 | 2.1315 | 1.9852 | -6.9% | 0.9865 | 0.9498 | 0.9899 | 0.9460 |
| 59 | 21 | 0.8780 | 0.8648 | -1.5% | 0.9957 | 0.9349 | 0.9794 | 0.9319 |
| 60 | 21 | 1.1963 | 1.2350 | +3.2% | 1.0599 | 0.9021 | 1.0564 | 0.9372 |
| 61 | 21 | 0.9470 | 0.9080 | -4.1% | 0.9359 | 0.8317 | 0.9496 | 0.8700 |
| 62 | 21 | 0.5907 | 0.6260 | +6.0% | 0.9793 | 0.8794 | 0.9801 | 0.8949 |
| 63 | 21 | 6.8857 | 6.8020 | -1.2% | 0.9861 | 0.9476 | 1.0240 | 0.9779 |
| 64 | 126 | 1.1843 | 1.1914 | +0.6% | 1.0145 | 0.9731 | 1.0137 | 0.9736 |
| 65 | 21 | 18.2028 | 17.7405 | -2.5% | 0.9893 | 0.9449 | 0.9920 | 0.9571 |
| 66 | 126 | 19.8584 | 19.8049 | -0.3% | 1.0148 | 0.9896 | 1.0181 | 0.9939 |
| 67 | 105 | 22.9833 | 23.1025 | +0.5% | 1.0177 | 0.9860 | 1.0157 | 0.9857 |
| 68 | 126 | 21.2860 | 21.7796 | +2.3% | 1.0347 | 1.0081 | 1.0321 | 1.0068 |
| 69 | 21 | 0.2537 | 0.2313 | -8.9% | 0.9063 | 0.7708 | 0.9166 | 0.8123 |
| 70 | 105 | 47.9450 | 48.3130 | +0.8% | 1.0089 | 0.9828 | 1.0115 | 0.9866 |
| 71 | 21 | 1.3002 | 1.3153 | +1.2% | 1.0228 | 0.9417 | 1.0313 | 0.9498 |
| 72 | 21 | 2.0085 | 1.8097 | -9.9% | 0.9359 | 0.8591 | 0.9573 | 0.8716 |
| 73 | 21 | 1.9018 | 2.0053 | +5.4% | 1.0544 | 0.9948 | 1.0188 | 0.9645 |
| 74 | 105 | 0.9525 | 0.9605 | +0.8% | 0.9916 | 0.9583 | 1.0008 | 0.9675 |
| 75 | 21 | 0.6360 | 0.6220 | -2.2% | 0.9932 | 0.9088 | 0.9916 | 0.9225 |
| 76 | 21 | 0.6538 | 0.6835 | +4.6% | 0.9915 | 0.8910 | 0.9911 | 0.9148 |
| 77 | 21 | 0.3285 | 0.3217 | -2.1% | 0.9592 | 0.8703 | 0.9845 | 0.9074 |

The following breakdown preserves each batch on rows flagged by a
B/A lower bound above one in screening or direct measurement.

| Row | Batch | N | A | B | Δ | B/A | LB95 |
|---|---|---|---|---|---|---|---|
| 2 | all1 | 7 | 0.5343 | 0.6960 | +30.3% | 1.2779 | 1.0121 |
| 2 | direct-extra-2 | 105 | 0.9698 | 0.9978 | +2.9% | 1.0724 | 1.0157 |
| 2 | direct-holdout-2 | 420 | 1.1139 | 1.1161 | +0.2% | 0.9946 | 0.9668 |
| 2 | direct-set1 | 21 | 0.5740 | 0.5723 | -0.3% | 1.0290 | 0.9623 |
| 7 | top | 105 | 13.1665 | 12.9162 | -1.9% | 1.0410 | 1.0088 |
| 7 | direct-extra-7 | 210 | 12.2016 | 12.3098 | +0.9% | 1.0083 | 0.9955 |
| 7 | direct-top | 105 | 12.4017 | 12.4078 | +0.0% | 1.0026 | 0.9873 |
| 32 | all21 | 7 | 4.1145 | 4.5183 | +9.8% | 1.1766 | 1.0019 |
| 32 | direct-extra-32 | 105 | 5.6647 | 5.8727 | +3.7% | 0.9953 | 0.9652 |
| 32 | direct-set21 | 21 | 6.5975 | 6.5682 | -0.4% | 1.0107 | 0.9066 |
| 33 | all21 | 7 | 0.7232 | 0.7915 | +9.4% | 1.4073 | 1.0402 |
| 33 | direct-extra-33 | 105 | 1.4083 | 1.4145 | +0.4% | 1.0142 | 0.9906 |
| 33 | direct-set21 | 21 | 1.5037 | 1.4172 | -5.8% | 0.9460 | 0.8177 |
| 41 | all41 | 7 | 633.0765 | 688.6242 | +8.8% | 0.9707 | 0.7944 |
| 41 | direct-extra-41-1 | 35 | 708.4110 | 719.3690 | +1.5% | 1.0204 | 0.9825 |
| 41 | direct-extra-41-2 | 35 | 666.2885 | 662.0225 | -0.6% | 1.0034 | 0.9807 |
| 41 | direct-extra-41-3 | 35 | 507.6513 | 536.7095 | +5.7% | 1.0484 | 1.0207 |
| 41 | direct-set41 | 21 | 478.9468 | 502.0785 | +4.8% | 1.0545 | 1.0163 |
| 46 | all41 | 7 | 0.8033 | 0.9855 | +22.7% | 1.0878 | 1.0041 |
| 46 | direct-extra-46 | 105 | 1.1767 | 1.1382 | -3.3% | 0.9493 | 0.9090 |
| 46 | direct-set41 | 21 | 0.7522 | 0.7452 | -0.9% | 0.9876 | 0.9657 |
| 54 | all41 | 7 | 0.2645 | 0.2850 | +7.8% | 1.0828 | 1.0166 |
| 54 | direct-extra-54 | 105 | 0.2797 | 0.2810 | +0.4% | 0.9804 | 0.9178 |
| 54 | direct-set41 | 21 | 0.1685 | 0.1708 | +1.3% | 0.9659 | 0.9115 |
| 64 | all61 | 7 | 0.8898 | 1.1007 | +23.7% | 1.0007 | 0.8124 |
| 64 | direct-extra-64 | 105 | 1.2235 | 1.2183 | -0.4% | 0.9939 | 0.9495 |
| 64 | direct-set61 | 21 | 0.9173 | 0.9540 | +4.0% | 1.1237 | 1.0178 |
| 66 | all61 | 7 | 15.1140 | 15.3100 | +1.3% | 1.0787 | 1.0121 |
| 66 | direct-extra-66 | 105 | 20.2015 | 20.1525 | -0.2% | 1.0114 | 0.9824 |
| 66 | direct-set61 | 21 | 18.7267 | 18.8180 | +0.5% | 1.0321 | 0.9874 |
| 68 | all61 | 7 | 17.8370 | 15.8283 | -11.3% | 0.9859 | 0.9362 |
| 68 | direct-extra-68 | 105 | 22.0407 | 22.4423 | +1.8% | 1.0351 | 1.0037 |
| 68 | direct-set61 | 21 | 18.2970 | 18.6097 | +1.7% | 1.0328 | 1.0003 |

### Whole processes

Seven rotating triplets after one warmup through `scripts/bench_compare.py`
include startup and five renders. Peak RSS is decimal MB in A/B/H order.

| Row | A | B | A/B | LB95 | H | H/B | LB95 | RSS-MB | stdout-SHA256 |
|---|---|---|---|---|---|---|---|---|---|
| 4 | 10.8955/14.1679/19.1478 | 10.6798/13.4983/16.9584 | 1.0778 | 0.9257 | 10.4876/13.7578/15.1075 | 0.9676 | 0.8253 | 4.60/4.56/6.77 | `8d1cbd1ae658bedf0bc470ac08690376f3234ba35b8c325b0af057e0a77a3a00` |
| 7 | 69.3189/74.2921/79.2597 | 70.0155/73.6922/78.4499 | 1.0057 | 0.9546 | 42.0808/53.2583/56.1646 | 0.6952 | 0.6372 | 7.82/7.77/8.47 | `4c60053e0bf8e2544ceae84328de2bc8af501cb62fd21449b9b68bda29e792eb` |
| 42 | 67.0913/70.8551/79.0150 | 61.0810/67.1799/71.7892 | 1.0685 | 1.0018 | 59.3645/62.4746/68.7592 | 0.9533 | 0.8916 | 12.60/12.60/14.49 | `58d45acec121defa850ffa134d8221af6e248a4c99bcfe0c15872a147feed63a` |

## Compatibility and tests

The index co-releases the seven Folio family packages with sparse_strip.
Only sparse_strip changes library code. All 585 public declaration lines
match A. The eight source trees contain zero World and zero mutable-global
annotations. Index compatibility reports four existing exceptions and
zero failures. The catalog, dependency, fixture and formatting checks pass.

All 766 tests pass in each native and wasm32 dev and release run. Both
targets and build modes give one smoke digest per package. Native thread
checks use the existing programs for sparse_strip, folio and folio_render
and eight-worker wrappers around the other five smoke workloads.
Workspace check passes and the workspace test run passes 11,117/11,117.

| Package | pub lines | Smoke stdout SHA-256 | 8 threads, rounds |
|---|---|---|---|
| `sparse_strip` | 316 | `811af8d8fa95d5c1593d1558f284306be977ba0bb4339d54daf40013431d26aa` | 32 wrong=0 |
| `folio` | 13 | `d57e8c5305daa027c33c9bd3404f82c3f70af9cd98f76b0a82eceaa455791d44` | 16 wrong=0 |
| `folio_font` | 106 | `87c322e551558e38e49f2fb1e1e6039328cc4d992a2e1c2ce1f6f583db7b3f73` | 8 wrong=0 |
| `folio_interpret` | 91 | `c29a59d9f724b6d1fd357cd3573b21beb93ec80d88689781351219781d662fe9` | 8 wrong=0 |
| `folio_render` | 26 | `a229f81d51419c072f472f955cad37a367d39ddb8235408ec3bfd14f36c349bf` | 16 wrong=0 |
| `folio_std14` | 2 | `dab2e4ee1cc90716875a833623b3a9673f0afb5884c5fce73974090d8c933a37` | 8 wrong=0 |
| `folio_text` | 27 | `d3a1861ff25a8ccd0b5ccb9bc5b9bc5c2003f596b6ef051c7b82e376f8f8400b` | 8 wrong=0 |
| `folio_cmaps` | 4 | `aebfbf4ab5f14341b3fe667902081ed0c1fbf93f5a2103fb9c6b647ca93d2842` | 8 wrong=0 |

<details>
<summary>All sampled functions, A/B ticks per case</summary>

Package hashes are removed from symbol names. A dash means zero ticks on
both builds. Counts include all sampled PCs.

| Symbol | cold | affine | long | 4 | 7 | 42 | 44 | 70 | 41 | 68 |
|---|---|---|---|---|---|---|---|---|---|---|
| Total | 958/875 | 1025/665 | 1090/772 | 1007/906 | 976/1146 | 845/1007 | 2687/2393 | 2286/2458 | 3648/2165 | 1102/1444 |
| `folio_render.CalcProgram__run` | — | — | — | — | — | — | — | — | 1637/994 | — |
| `pion_simd_strip_line4` | 233/224 | 245/164 | 449/335 | 6/7 | 99/158 | 9/18 | 1/0 | 1/1 | — | 0/1 |
| `jbig2.read_generic_t0_row` | — | — | — | — | — | — | — | — | — | 666/883 |
| `sparse_strip.ImagePaint__fill_bilinear_skew_repeat_unmasked` | — | — | — | — | — | 575/681 | — | — | — | — |
| `external` | 75/66 | 68/39 | 107/59 | 78/37 | 24/24 | 59/70 | 156/132 | 29/32 | 3/1 | 18/13 |
| `jpeg.rgb_row` | — | — | — | — | — | — | — | 474/495 | — | — |
| `jpeg2000.inverse_h_rows` | — | — | — | — | — | — | 433/482 | — | — | — |
| `sparse_strip.Tiles__make_tiles` | 99/87 | 98/62 | 145/106 | 3/2 | 79/81 | 1/1 | — | — | — | — |
| `folio_render.horizontal_rgb_row` | — | — | — | — | — | — | 210/219 | 148/147 | — | — |
| `jpeg2000.fused_rows` | — | — | — | — | — | — | 337/350 | — | — | — |
| `sparse_strip.ImagePaint__fill_sampled_span` | — | — | — | — | — | 8/4 | 566/15 | 0/3 | 1/0 | 0/2 |
| `folio_render.sample_mesh_triangle` | — | — | — | — | — | — | — | — | 351/215 | — |
| `folio_render.convert_icc_rgb` | — | — | — | — | — | — | — | 230/332 | — | — |
| `folio_render.pow_log2_parts` | — | — | — | — | — | — | — | — | 343/193 | — |
| `folio_syntax.ContentParser__next_op` | — | — | — | 167/133 | 79/116 | 1/0 | — | 1/0 | — | — |
| `folio_render.pow_exp2_parts` | — | — | — | — | — | — | — | — | 305/168 | — |
| `pion_simd_strip_flush16` | 49/43 | 42/27 | 45/51 | 2/4 | 7/14 | 4/3 | 76/80 | 2/0 | — | — |
| `folio_render.vertical_row` | — | — | — | — | — | — | 73/93 | 138/138 | — | — |
| `sparse_strip.Flattener__flatten_cubic` | 69/56 | 111/66 | — | — | 47/49 | — | — | — | — | — |
| `jpeg2000.lift_v_97_wavefront` | — | — | — | — | — | — | 173/204 | — | — | — |
| `pion_rc_inc` | 4/10 | 7/8 | 4/0 | 25/20 | 4/2 | 21/24 | 37/39 | 42/47 | 5/4 | 30/43 |
| `sparse_strip.strip_render` | 65/51 | 51/37 | 57/46 | 4/2 | 31/20 | 4/4 | — | — | — | 1/0 |
| `jpeg.upsample_twice` | — | — | — | — | — | — | — | 189/180 | — | — |
| `folio_render.vertical_col8_swar` | — | — | — | — | — | — | 39/35 | 127/141 | — | — |
| `jpeg.jpeg_idct` | — | — | — | — | — | — | — | 157/177 | — | — |
| `folio_render.horizontal_gray_row` | — | — | — | — | — | — | — | 147/166 | — | 3/1 |
| `folio_render.horizontal_gray_exact_rgba` | — | — | — | — | — | — | — | — | — | 128/166 |
| `pion_rc_dec` | 14/23 | 23/15 | 3/2 | 45/31 | 14/9 | 5/5 | 39/28 | 2/0 | 13/12 | 0/2 |
| `sparse_strip.black_mask_row` | 39/53 | 58/35 | 44/30 | — | — | 1/0 | — | — | — | — |
| `sparse_strip.ko_eval_err` | — | — | — | — | 113/143 | — | — | — | — | — |
| `folio_render.calc_binary` | — | — | — | — | — | — | — | — | 174/81 | — |
| `sparse_strip.Tiles__radix_sort_tiles` | — | — | 118/74 | 3/3 | 16/20 | 2/1 | — | — | — | 0/1 |
| `cli.sha_block` | — | — | — | — | 1/1 | 25/35 | 31/37 | 27/36 | 9/5 | 9/17 |
| `jpeg.blend_rows` | — | — | — | — | — | — | — | 121/112 | — | — |
| `jpeg2000.MQ__bit` | — | — | — | — | — | — | 99/126 | — | — | — |
| `cli.hex32` | — | — | — | 46/66 | 7/10 | 10/16 | 18/8 | 7/9 | — | 10/17 |
| `jpeg.JReader__baseline_block` | — | — | — | — | — | — | — | 106/111 | — | — |
| `folio_render.VectorSpace__encode_into` | — | — | — | — | — | — | — | — | 125/80 | — |
| `folio_render.CalRgbSpace__convert_bytes` | — | — | — | — | — | — | — | — | 129/70 | — |
| `folio_render.vertical_1bit_byte_swar` | — | — | — | — | — | — | — | — | — | 87/108 |
| `pion_alloc_uninit` | 13/14 | 16/14 | 2/3 | 12/13 | 3/7 | 3/5 | 18/10 | 1/3 | 29/22 | 1/1 |
| `sparse_strip.Tiles__merge_sort_tiles` | 40/32 | 37/37 | — | 2/2 | 17/21 | — | — | — | — | — |
| `sparse_strip.ImagePaint__fill_transposed_nearest` | — | — | — | — | — | — | 0/175 | — | — | — |
| `sparse_strip.StripGenerator__flatten_fill` | 6/9 | 9/9 | 60/30 | 1/1 | 19/16 | — | 1/0 | — | — | — |
| `folio_render.calibrated_matrix` | — | — | — | — | — | — | — | — | 94/54 | — |
| `folio_render.pdf_pow` | — | — | — | — | — | — | — | — | 97/45 | — |
| `folio_render.PdfFunction__eval_into` | — | — | — | — | — | — | — | — | 84/46 | — |
| `sparse_strip.Fine__row_masks` | — | — | — | 40/38 | 12/16 | 9/14 | — | — | — | — |
| `sparse_strip.write_row_extents` | 23/14 | 16/7 | 22/17 | — | 11/11 | 2/0 | — | — | — | — |
| `sparse_strip.output_lines` | 21/12 | 40/30 | — | — | 5/5 | — | — | — | — | — |
| `pion_rc_dec_mask` | 9/16 | 10/6 | 1/1 | 16/16 | 0/3 | 0/2 | 10/5 | — | 11/4 | 1/0 |
| `folio_render.vertical_1bit_row` | — | — | — | — | — | — | — | — | — | 54/57 |
| `sparse_strip.fill_axis_nearest_1to1` | — | — | — | — | — | — | — | 21/26 | 2/0 | 21/38 |
| `jpeg.jpeg_idct_1x1` | — | — | — | — | — | — | — | 62/43 | — | — |
| `sparse_strip.Bucketer__row_append_cmd` | 16/22 | 19/10 | 4/2 | 5/10 | 5/3 | 2/1 | — | 0/1 | — | — |
| `folio_render.VectorSpace__convert_packed` | — | — | — | — | — | — | — | — | 57/43 | — |
| `sparse_strip.intersect_with` | — | — | — | 42/49 | 3/3 | 1/0 | — | 0/1 | — | — |
| `sparse_strip.ImagePaint__fill_axis_nearest` | — | — | — | — | — | — | — | 20/17 | 0/1 | 23/28 |
| `jpeg2000.cleanup_pass` | — | — | — | — | — | — | 41/47 | — | — | — |
| `folio_interpret.Ctx__interpret` | — | — | — | 30/27 | 15/14 | — | — | — | — | — |
| `jpeg2000.decode_block_into` | — | — | — | — | — | — | 44/42 | — | — | — |
| `jpeg2000.significance_pass` | — | — | — | — | — | — | 43/43 | — | — | — |
| `sparse_strip.intersect_alpha` | — | — | — | 44/39 | — | 0/1 | — | — | — | — |
| `jpeg2000.weave` | — | — | — | — | — | — | 46/37 | — | — | — |
| `folio_render.premultiply_samples` | — | — | — | — | — | — | — | 45/38 | — | — |
| `pion_rc_immortalize` | 4/8 | 14/4 | 1/1 | 9/11 | 3/4 | 2/2 | 5/5 | — | 0/1 | 1/0 |
| `sparse_strip.rect_render` | — | — | — | 40/35 | — | — | — | — | — | — |
| `folio_render.sample_byte` | — | — | — | — | — | — | — | — | 47/28 | — |
| `jpeg.decode_mcu_component` | — | — | — | — | — | — | — | 32/38 | — | — |
| `sparse_strip.ImagePaint__fill_sampled_bilinear` | — | — | — | — | — | 29/39 | — | — | — | — |
| `sparse_strip.KBezPath__push_raw` | 9/6 | — | — | 2/2 | 26/21 | — | — | — | — | — |
| `sparse_strip.visit_strip_fill_segments__mono_0L42_0P25_sparse_ustrip_N8_Bucketer` | 8/13 | 13/12 | 0/2 | 3/4 | 5/2 | 0/1 | — | 1/0 | — | — |
| `folio_render.CalcProgram__evaluate` | — | — | — | — | — | — | — | — | 40/24 | — |
| `sparse_strip.StripGenerator__generate_path` | 12/12 | 17/11 | 0/1 | 0/1 | 5/3 | — | — | — | — | — |
| `sparse_strip.Flattener__curve_to` | 13/4 | 9/9 | — | — | 7/19 | — | — | — | — | — |
| `sparse_strip.fine_rasterize` | 4/1 | 2/0 | 5/0 | 5/4 | 1/2 | 13/8 | 4/4 | 4/1 | — | 2/1 |
| `jpeg.decode_baseline_block` | — | — | — | — | — | — | — | 28/31 | — | — |
| `pion_arr_new` | 7/15 | 7/4 | — | 9/7 | 3/2 | 1/0 | 0/1 | — | — | — |
| `pion_rc_inc_mask` | — | 2/0 | — | 0/1 | 1/0 | — | 29/18 | — | 0/1 | — |
| `sparse_strip.rect_coverage` | — | — | — | 20/30 | 0/1 | 0/1 | — | — | — | — |
| `jpeg2000.decode_and_reconstruct` | — | — | — | — | — | — | 19/29 | — | — | — |
| `folio_render.ShadingTexture__set` | — | — | — | — | — | — | — | — | 28/20 | — |
| `folio_interpret.PathScratch__fast_bounding_box` | — | — | — | 11/11 | 15/9 | 0/1 | — | — | — | — |
| `sparse_strip.Bucketer__row_push_cmd` | 8/10 | 6/3 | 2/0 | 2/2 | 3/1 | 2/3 | — | 1/0 | — | 0/1 |
| `sparse_strip.Recorder__push_draw` | 6/4 | 3/4 | 1/0 | 9/8 | 5/3 | — | 0/1 | — | — | — |
| `folio_interpret.PathScratch__buf_ok` | — | — | — | 18/16 | 5/5 | — | — | — | — | — |
| `pion_simd_over_solid_mask_rgba8` | — | — | — | 14/6 | 4/9 | 5/4 | — | — | — | — |
| `sparse_strip.ko_apply` | — | — | — | — | 20/22 | — | — | — | — | — |
| `sparse_strip.kurbo_solve_itp` | — | — | — | — | 24/17 | — | — | — | — | — |
| `sparse_strip.nearest_dist_sq` | 3/5 | 8/2 | — | — | 9/13 | — | — | — | — | — |
| `folio_interpret.Ctx__fill_path_impl` | — | — | — | 19/15 | 3/3 | — | — | — | — | — |
| `jpeg.JHuff__long_code` | — | — | — | — | — | — | — | 19/21 | — | — |
| `folio_syntax.ContentParser__op_f64` | — | — | — | 4/16 | 5/14 | — | — | — | — | — |
| `sparse_strip.rect_pack_col4` | — | — | — | 15/20 | 1/0 | — | — | — | — | — |
| `sparse_strip.strip_seed_loc` | 13/10 | 5/2 | 0/1 | — | 2/0 | — | 1/0 | 1/0 | — | — |
| `folio_render.cal_srgb` | — | — | — | — | — | — | — | — | 20/14 | — |
| `sparse_strip.FramePath__matches` | 17/9 | 6/1 | — | — | — | — | — | — | — | — |
| `sparse_strip.KBezPath__buf_ok` | 14/5 | 1/2 | — | 1/0 | 3/5 | — | — | — | — | — |
| `sparse_strip.Bucketer__ensure_row_layers` | 5/4 | 9/3 | — | 3/2 | 1/0 | 2/0 | — | 0/1 | — | 1/0 |
| `sparse_strip.StripGenerator__fill_rect_device` | — | — | — | 16/15 | — | — | — | — | — | — |
| `sparse_strip.ko_offset_rec` | — | — | — | — | 20/11 | — | — | — | — | — |
| `folio_render.resize_raster_samples_into` | — | — | — | — | — | — | 16/15 | — | — | — |
| `flate.adler32_update_slice` | — | — | — | — | — | — | — | 15/16 | — | — |
| `folio_interpret.PathScratch__verbs_array` | — | — | — | 11/10 | 3/6 | — | — | — | — | — |
| `jpeg2000.refinement_pass` | — | — | — | — | — | — | 16/12 | — | — | — |
| `sparse_strip.Bucketer__bucket_commands` | 5/1 | 5/2 | — | 5/4 | 1/1 | — | — | — | — | 0/1 |
| `sparse_strip.premul_rgba8` | — | — | — | 8/13 | 2/2 | — | — | — | — | — |
| `sparse_strip.bilinear_blend_packed` | — | — | — | — | — | 9/16 | — | — | — | — |
| `jpeg2000.decode_sign` | — | — | — | — | — | — | 15/10 | — | — | — |
| `pion_simd_add_scaled_sum_f32` | — | — | — | — | — | — | 12/13 | — | — | — |
| `sparse_strip.Fine__run_cmd_words` | — | — | — | 2/5 | 1/3 | 2/4 | 2/2 | — | 1/0 | 0/2 |
| `sparse_strip.kurbo_offset_cubic_xy` | — | — | — | — | 12/12 | — | — | — | — | — |
| `sparse_strip.estimate_num_quads` | 2/4 | 3/2 | — | — | 6/6 | — | — | — | — | — |
| `sparse_strip.first_strip_at_or_after_in` | — | — | — | 13/9 | 0/1 | — | — | — | — | — |
| `sparse_strip.RowIter__next_in` | — | — | — | 12/9 | 1/0 | — | — | 1/0 | — | — |
| `folio_interpret.PathScratch__line_to` | — | — | — | 10/9 | 1/3 | — | — | — | — | — |
| `sparse_strip.bilinear_blend_4` | — | — | — | — | — | 14/8 | — | — | — | — |
| `jpeg2000.lift_v_row` | — | — | — | — | — | — | 12/10 | — | — | — |
| `folio_interpret.PathScratch__curve_to` | — | — | — | — | 9/12 | — | — | — | — | — |
| `icc.eval_moxcms_scalar_pixel` | — | — | — | — | — | — | — | 11/10 | — | — |
| `jpeg.jpeg_scan` | — | — | — | — | — | — | — | 9/12 | — | — |
| `sparse_strip.StripVisitor_Bucketer_alpha_fill` | 4/2 | 5/2 | — | 2/1 | 2/0 | 0/1 | — | — | — | 0/1 |
| `sparse_strip.Fine__paint_fill` | — | — | — | 8/5 | 3/3 | 0/1 | — | — | — | — |
| `jpeg2000.zero_u32_prefix` | — | — | — | — | — | — | 6/14 | — | — | — |
| `folio_render.shading_rgba_packed` | — | — | — | — | — | — | — | — | 10/10 | — |
| `jbig2.compose_aligned_words` | — | — | — | — | — | — | — | — | — | 9/11 |
| `folio_render.hermite_bank_into` | — | — | — | — | — | — | 2/1 | 1/0 | — | 10/5 |
| `jpeg.JReader__fill` | — | — | — | — | — | — | — | 10/9 | — | — |
| `sparse_strip.LongBuf__push` | 2/2 | 1/1 | — | 4/6 | 2/0 | — | — | — | — | — |
| `sparse_strip.StripGenerator__fill_rect_transformed` | — | — | — | 8/10 | — | — | — | — | — | — |
| `flate.inflate_fill_rle1` | — | — | — | — | — | — | — | 11/7 | — | — |
| `jpeg.jpeg_idct_4x4` | — | — | — | — | — | — | — | 9/9 | — | — |
| `sparse_strip.source_over_masked` | — | — | — | — | — | — | — | 3/4 | — | 2/9 |
| `folio_interpret.PathScratch__to_path_with_rect` | — | — | — | 2/6 | 2/7 | — | — | — | — | — |
| `folio_render.VectorSpace__rgba8_packed` | — | — | — | — | — | — | — | — | 6/11 | — |
| `sparse_strip.RenderContext__fill_path` | 3/1 | 6/4 | 0/1 | — | 0/1 | — | — | — | — | — |
| `pion_pkg_0L20_sparse_ustrip_ubench_fn_draw` | 2/2 | 7/3 | 2/0 | — | — | — | — | — | — | — |
| `sparse_strip.RenderContext__record_fill` | 1/1 | 4/1 | 1/0 | 4/2 | 0/2 | — | — | — | — | — |
| `folio_interpret.axis_seg_code` | — | — | — | 10/6 | — | — | — | — | — | — |
| `folio_render.0_0P42_folio_uinterpret_x3a_x3aDevice_N8_Renderer_M5_event` | — | — | — | 7/5 | 3/1 | — | — | — | — | — |
| `sparse_strip.ks_extend_reversed` | — | — | — | 1/0 | 8/7 | — | — | — | — | — |
| `sparse_strip.ko_cusp_sign` | — | — | — | — | 9/7 | — | — | — | — | — |
| `sparse_strip.KBezPath__control_box` | — | — | — | — | 6/10 | — | — | — | — | — |
| `folio_render.to_bez_into` | — | — | — | — | 4/12 | — | — | — | — | — |
| `sparse_strip.ks_do_join` | — | — | — | — | 5/10 | — | — | — | — | — |
| `folio_render.round_to_int` | — | — | — | — | — | — | 2/1 | — | — | 5/7 |
| `icc.f32_clamp01` | — | — | — | — | — | — | — | 7/8 | — | — |
| `sparse_strip.KBezPath__copy` | 4/2 | 5/3 | — | — | — | — | — | — | — | — |
| `pion_sha256_hex` | 1/1 | 6/4 | 0/2 | — | — | — | — | — | — | — |
| `sparse_strip.libm_atan` | — | — | — | — | 6/8 | — | — | — | — | — |
| `sparse_strip.ByteBuf__reserve` | — | — | — | 7/5 | — | — | — | 1/0 | — | — |
| `folio_syntax.ContentParser__op_f32` | — | — | — | 7/6 | — | — | — | — | — | — |
| `sparse_strip.ko_setup_xy` | — | — | — | — | 8/5 | — | — | — | — | — |
| `sparse_strip.ks_do_cubic_xy` | — | — | — | — | 7/6 | — | — | — | — | — |
| `sparse_strip.RenderContext__fill_rect_coords` | — | — | — | 7/4 | — | — | — | — | — | 1/0 |
| `folio_render.Renderer__paint_rgba8` | — | — | — | 5/4 | 1/2 | — | — | — | — | — |
| `folio_interpret.hypot` | — | — | — | 3/3 | 3/3 | — | — | — | — | — |
| `sparse_strip.Bucketer__reset` | 3/0 | 2/0 | 5/0 | — | — | — | — | — | — | 0/1 |
| `sparse_strip.Bucketer__alloc_cmd_chunk` | 3/0 | — | 2/3 | 1/1 | 0/1 | — | — | — | — | — |
| `sparse_strip.ks_stroke_undashed` | — | — | — | 1/1 | 4/4 | 0/1 | — | — | — | — |
| `folio_render.comp_u8` | — | — | — | 1/6 | 1/2 | 0/1 | — | — | — | — |
| `jpeg2000.spread_significance` | — | — | — | — | — | — | 8/3 | — | — | — |
| `sparse_strip.StripGenerator__generate_filled_path` | 3/1 | 3/2 | — | 1/0 | — | — | — | — | — | — |
| `pion_arr_set` | 2/1 | 3/1 | — | — | — | — | 0/1 | 0/1 | — | 0/1 |
| `sparse_strip.rect_write_edge_tile` | — | — | — | 5/5 | — | — | — | — | — | — |
| `sparse_strip.RowIter__begin_row_in` | — | — | — | 4/4 | 0/1 | — | — | 1/0 | — | — |
| `sparse_strip.lm_k_cos` | — | — | — | — | 2/8 | — | — | — | — | — |
| `sparse_strip.Fine__fill_span` | — | — | — | — | 1/3 | 0/2 | 1/1 | 1/0 | — | 0/1 |
| `sparse_strip.Flattener__begin` | 3/2 | 0/1 | — | 1/0 | 0/1 | — | 1/0 | — | — | — |
| `sparse_strip.CulledWindings__reset` | 2/1 | 1/2 | 1/0 | — | 1/0 | 0/1 | — | — | — | — |
| `sparse_strip.RenderContext__render_to_rgba8_with_prefix` | 1/1 | 2/2 | 2/1 | — | — | — | — | — | — | — |
| `folio_syntax.ContentParser__dispatch_op1_z0` | — | — | — | 5/0 | 2/2 | — | — | — | — | — |
| `folio_interpret.f32_to_u8` | — | — | — | 4/3 | 0/2 | — | — | — | — | — |
| `folio_interpret.PathScratch__move_to` | — | — | — | 4/0 | 3/2 | — | — | — | — | — |
| `folio_interpret.PathScratch__close_path` | — | — | — | 3/6 | — | — | — | — | — | — |
| `sparse_strip.kc_tangents_xy_into` | — | — | — | — | 7/2 | — | — | — | — | — |
| `sparse_strip.Flattener__cb_line` | 0/1 | — | — | — | 4/4 | — | — | — | — | — |
| `folio_interpret.Ctx__restore_state` | — | — | — | 0/2 | 2/5 | — | — | — | — | — |
| `sparse_strip.kc_eval_1d` | — | — | — | — | 2/4 | — | — | — | 1/2 | — |
| `sparse_strip.ImagePaint__fill_axis_bilinear_general` | — | — | — | — | — | 4/5 | — | — | — | — |
| `jpeg.JpegOutput__write_rows` | — | — | — | — | — | — | — | 4/5 | — | — |
| `folio_render.normalize_hermite_into` | — | — | — | — | — | — | 0/1 | — | — | 3/5 |
| `sparse_strip.strip_make` | 2/1 | 0/1 | 1/0 | 3/0 | — | — | — | — | — | — |
| `pion_str_eq` | — | 7/1 | — | — | — | — | — | — | — | — |
| `folio_render.Renderer__dispatch` | — | — | — | 4/3 | 0/1 | — | — | — | — | — |
| `folio_render.vector_f32_to_u8` | — | — | — | — | — | — | — | — | 3/5 | — |
| `jbig2.Bitmap__compose` | — | — | — | — | — | — | — | — | — | 2/6 |
| `sparse_strip.libm_hypot` | — | — | — | — | 0/7 | 0/1 | — | — | — | — |
| `sparse_strip.Tiles__reset` | 4/1 | 0/2 | — | — | — | — | — | — | — | — |
| `sparse_strip.KBezPath__reserve` | 3/3 | — | — | — | 0/1 | — | — | — | — | — |
| `sparse_strip.Tiles__sort_tiles` | 1/2 | 1/1 | 1/0 | — | 0/1 | — | — | — | — | — |
| `folio_interpret.PathScratch__is_axis_rect` | — | — | — | 5/2 | — | — | — | — | — | — |
| `sparse_strip.rect_floor_u16` | — | — | — | 4/2 | — | 1/0 | — | — | — | — |
| `folio_render.Renderer__fill_geometry` | — | — | — | 1/3 | 3/0 | — | — | — | — | — |
| `sparse_strip.write_masked_pixel` | — | — | — | — | — | 3/4 | — | — | — | — |
| `jpeg2000.build_component` | — | — | — | — | — | — | 3/4 | — | — | — |
| `pion_pkg_0L20_sparse_ustrip_ubench_fn_main` | 2/1 | 1/1 | 1/0 | — | — | — | — | — | — | — |
| `sparse_strip.strip_zero_acc` | — | 2/1 | 1/0 | — | 2/0 | — | — | — | — | — |
| `folio_interpret.Ctx__set_draw_composite` | — | — | — | 4/2 | — | — | — | — | — | — |
| `folio_interpret.PathScratch__ends_with_close` | — | — | — | 4/1 | 0/1 | — | — | — | — | — |
| `folio_interpret.paint_with_alpha` | — | — | — | 3/3 | — | — | — | — | — | — |
| `sparse_strip.strip_sentinel` | — | — | — | 3/3 | — | — | — | — | — | — |
| `folio_render.Renderer__resolve_paint` | — | — | — | 2/2 | 1/1 | — | — | — | — | — |
| `pion_bytes_blit` | — | — | — | 1/0 | 1/0 | 2/1 | — | — | — | 1/0 |
| `sparse_strip.ko_refine_least_squares` | — | — | — | — | 3/3 | — | — | — | — | — |
| `folio_interpret.Ctx__save_state_ok` | — | — | — | 0/1 | 2/3 | — | — | — | — | — |
| `sparse_strip.ko_endpoint_cusp` | — | — | — | — | 1/5 | — | — | — | — | — |
| `jpeg2000.packet_segments` | — | — | — | — | — | — | 5/1 | — | — | — |
| `jpeg2000.band_planes_and_step` | — | — | — | — | — | — | 3/3 | — | — | — |
| `jpeg2000.read_tiles` | — | — | — | — | — | — | 1/5 | — | — | — |
| `sparse_strip.Tiles__ensure_scratch` | 1/1 | 0/1 | 0/1 | — | 0/1 | — | — | — | — | — |
| `sparse_strip.FloatBuf__reserve` | 1/0 | 0/1 | 1/0 | — | 1/1 | — | — | — | — | — |
| `sparse_strip.Bucketer__push_fill` | — | 3/1 | — | — | — | 0/1 | — | — | — | — |
| `sparse_strip.f32_as_usize` | — | 1/1 | — | — | 2/1 | — | — | — | — | — |
| `sparse_strip.rect_ceil_u16` | — | — | — | 3/2 | — | — | — | — | — | — |
| `sparse_strip.Recorder__active_nodes` | 0/2 | — | 0/1 | 2/0 | — | — | — | — | — | — |
| `folio_syntax.bytes_eq_str` | — | — | — | 1/1 | — | — | 1/0 | 1/0 | — | 0/1 |
| `folio_render.to_affine` | — | — | — | 1/3 | 0/1 | — | — | — | — | — |
| `sparse_strip.libm_atan2` | — | — | — | — | 4/1 | — | — | — | — | — |
| `pion_clo_ca6f8adb_0` | — | — | — | — | 3/2 | — | — | — | — | — |
| `sparse_strip.kc_detect_cusp_xy` | — | — | — | — | 3/2 | — | — | — | — | — |
| `sparse_strip.kc_regularize_cusp_xy` | — | — | — | — | 2/3 | — | — | — | — | — |
| `jpeg.write_row_samples` | — | — | — | — | — | — | — | 2/3 | — | — |
| `sparse_strip.image_axis_index` | — | — | — | — | — | — | — | 2/1 | — | 0/2 |
| `folio_render.resample_rows_into` | — | — | — | — | — | — | — | 2/3 | — | — |
| `sparse_strip.KBezPath__curve_to_xy` | 1/0 | — | — | — | 2/1 | — | — | — | — | — |
| `sparse_strip.Flattener__finish` | 0/1 | 1/1 | — | — | 1/0 | — | — | — | — | — |
| `folio_interpret.PathScratch__is_kurbo_empty` | — | — | — | 2/0 | 1/1 | — | — | — | — | — |
| `sparse_strip.rgba8_unspread` | — | — | — | — | — | 1/3 | — | — | — | — |
| `pion_arr_push_owned` | — | — | — | — | — | — | 3/1 | — | — | — |
| `jpeg2000.decode_segment` | — | — | — | — | — | — | 2/2 | — | — | — |
| `jpeg2000.decode_at_resolution` | — | — | — | — | — | — | 2/2 | — | — | — |
| `folio_render.vertical_columns` | — | — | — | — | — | — | 1/0 | 1/2 | — | — |
| `icc.Transform__transform_rgb_pixel` | — | — | — | — | — | — | — | 2/2 | — | — |
| `flate.inflate_huffman_fast` | — | — | — | — | — | — | — | 1/3 | — | — |
| `folio_render.ShadingPatch__vertex_at` | — | — | — | — | — | — | — | — | 4/0 | — |
| `folio_render.sample_mesh` | — | — | — | — | — | — | — | — | 2/2 | — |
| `folio_render.invert_1bit_bitmap_inplace` | — | — | — | — | — | — | — | — | — | 4/0 |
| `jpeg2000.TagTree__new` | — | — | — | — | — | — | 0/4 | — | — | — |
| `sparse_strip.vello_default_stroke` | 1/1 | 1/0 | — | — | — | — | — | — | — | — |
| `folio_interpret.StrokeProps__copy` | — | — | — | 1/0 | 1/1 | — | — | — | — | — |
| `folio_render.Renderer__set_stroke_properties` | — | — | — | 1/0 | 2/0 | — | — | — | — | — |
| `folio_interpret.Ctx__new_with_driver` | — | — | — | 1/1 | — | 1/0 | — | — | — | — |
| `sparse_strip.RenderContext__set_paint_rgba8` | — | — | — | 1/2 | — | — | — | — | — | — |
| `sparse_strip.stroke_tolerance` | — | — | — | 1/0 | 1/0 | 0/1 | — | — | — | — |
| `sparse_strip.strip_row` | — | — | — | 1/2 | — | — | — | — | — | — |
| `folio_render.render_page_with_fonts` | — | — | — | 1/1 | — | 0/1 | — | — | — | — |
| `sparse_strip.ko_find_subdivision_point` | — | — | — | — | 2/1 | — | — | — | — | — |
| `sparse_strip.RectU16__is_empty` | 0/1 | — | — | 0/1 | 1/0 | — | — | — | — | — |
| `sparse_strip.CulledWindings__add_partial` | — | — | — | — | — | 1/2 | — | — | — | — |
| `jpeg2000.zero_u8_prefix` | — | — | — | — | — | — | 3/0 | — | — | — |
| `folio_render.horizontal_row` | — | — | — | — | — | — | 1/0 | — | — | 0/2 |
| `sparse_strip.Fine__layer_fill` | — | — | — | — | — | — | 1/0 | 1/1 | — | — |
| `jpeg2000.read_tile_packets` | — | — | — | — | — | — | 1/2 | — | — | — |
| `folio_render.ShadingPatch__coons_point` | — | — | — | — | — | — | — | — | 3/0 | — |
| `folio_render.transform_mesh_point` | — | — | — | — | — | — | — | — | 2/1 | — |
| `sparse_strip.libm_floor` | — | — | — | — | — | — | — | — | 2/1 | — |
| `folio_syntax.read_object` | — | — | — | 0/1 | 0/1 | — | 0/1 | — | — | — |
| `sparse_strip.kurbo_stroke_with` | — | — | — | — | 0/3 | — | — | — | — | — |
| `sparse_strip.libm_cos` | — | — | — | — | 0/3 | — | — | — | — | — |
| `jpeg2000.Reader__bit` | — | — | — | — | — | — | 0/3 | — | — | — |
| `folio_render.clamped_ceil` | — | — | — | — | — | — | 0/1 | 0/2 | — | — |
| `flate.inflate_copy_dist8` | — | — | — | — | — | — | — | 0/3 | — | — |
| `jpeg.upsample_plane` | — | — | — | — | — | — | — | 0/3 | — | — |
| `pion_bytes_new` | 1/0 | — | — | — | — | — | 0/1 | — | — | — |
| `pion_arr_truncate` | 1/0 | 1/0 | — | — | — | — | — | — | — | — |
| `sparse_strip.StripVisitor_Bucketer_fill` | — | 2/0 | — | — | — | — | — | — | — | — |
| `sparse_strip.KStroke__with_join` | — | — | 1/1 | — | — | — | — | — | — | — |
| `sparse_strip.Tiles__new` | — | — | — | 2/0 | — | — | — | — | — | — |
| `folio_interpret.Ctx__step_other` | — | — | — | 2/0 | — | — | — | — | — | — |
| `folio_interpret.Ctx__stroke_path_impl` | — | — | — | 1/0 | 0/1 | — | — | — | — | — |
| `sparse_strip.RenderContext__stroke_path` | — | — | — | 1/0 | 1/0 | — | — | — | — | — |
| `sparse_strip.byte_range_in_bounds` | — | — | — | 1/1 | — | — | — | — | — | — |
| `sparse_strip.RenderContext__fill_rect` | — | — | — | 1/1 | — | — | — | — | — | — |
| `sparse_strip.KRect__contains_rect` | — | — | — | 1/0 | — | 1/0 | — | — | — | — |
| `folio_syntax.Dict__find_entry` | — | — | — | 1/0 | — | — | 1/0 | — | — | — |
| `sparse_strip.libm_fma` | — | — | — | — | 2/0 | — | — | — | — | — |
| `sparse_strip.lm_k_sin` | — | — | — | — | 2/0 | — | — | — | — | — |
| `sparse_strip.libm_sin` | — | — | — | — | 2/0 | — | — | — | — | — |
| `sparse_strip.libm_log2` | — | — | — | — | 1/1 | — | — | — | — | — |
| `sparse_strip.lm_rem_pio2` | — | — | — | — | 1/1 | — | — | — | — | — |
| `pion_arr_push` | — | — | — | — | 1/0 | 1/0 | — | — | — | — |
| `folio_syntax.Dict__get_array` | — | — | — | — | 1/0 | — | — | — | — | 1/0 |
| `sparse_strip.libm_signum` | — | — | — | — | 1/1 | — | — | — | — | — |
| `sparse_strip.bilinear_lerp_row` | — | — | — | — | — | 2/0 | — | — | — | — |
| `sparse_strip.Fine__sampled_fill` | — | — | — | — | — | 1/0 | — | — | — | 1/0 |
| `sparse_strip.floor_f32` | — | — | — | — | — | 1/0 | — | — | 0/1 | — |
| `folio.render_worker_page` | — | — | — | 0/1 | — | 1/0 | — | — | — | — |
| `pion_simd_over_rgba8` | — | — | — | — | — | — | 1/0 | — | — | 0/1 |
| `jpeg2000.reset_contexts` | — | — | — | — | — | — | 1/1 | — | — | — |
| `jpeg2000.MQ__refill` | — | — | — | — | — | — | 1/1 | — | — | — |
| `jpeg2000.MQ__read_byte` | — | — | — | — | — | — | 1/1 | — | — | — |
| `jpeg2000.band_rect` | — | — | — | — | — | — | 1/1 | — | — | — |
| `jpeg2000.TagTree__read` | — | — | — | — | — | — | 1/1 | — | — | — |
| `jpeg2000.append_progression` | — | — | — | — | — | — | 1/1 | — | — | — |
| `sparse_strip.fine_pack_row` | — | — | — | — | 0/1 | — | 1/0 | — | — | — |
| `jpeg.JpegFrame__ready_rows` | — | — | — | — | — | — | — | 2/0 | — | — |
| `sparse_strip.KRect__union_pt` | — | — | — | — | — | — | — | — | 2/0 | — |
| `sparse_strip.KRect__abs` | — | — | — | — | — | — | — | — | 2/0 | — |
| `sparse_strip.KVec2__scale` | — | — | — | — | — | — | — | — | 1/1 | — |
| `folio_syntax.Page__base_dimensions` | — | — | — | 0/1 | — | — | — | — | 1/0 | — |
| `folio_render.ShadingPatch__triangulate` | — | — | — | — | — | — | — | — | 1/1 | — |
| `folio_render.Renderer__draw_image` | — | — | — | — | — | — | — | 0/1 | — | 1/0 |
| `sparse_strip.StripGenerator__generate_stroked_path` | — | — | — | 0/1 | 0/1 | — | — | — | — | — |
| `folio_interpret.stroke_props_copy_from` | — | — | — | 0/1 | 0/1 | — | — | — | — | — |
| `sparse_strip.KAffine__transform_rect_bbox` | — | — | — | — | 0/2 | — | — | — | — | — |
| `jpeg2000.tile_components` | — | — | — | — | — | — | 0/2 | — | — | — |
| `folio_render.ShadingPatch__coons_boundaries` | — | — | — | — | — | — | — | — | 0/2 | — |
| `jbig2.read_generic_mq` | — | — | — | — | — | — | — | — | — | 0/2 |
| `folio_render.clamped_floor` | — | — | — | — | — | — | — | — | — | 0/2 |
| `pion_arr_clear` | 1/0 | — | — | — | — | — | — | — | — | — |
| `sparse_strip.ClipContext__reset` | — | — | 1/0 | — | — | — | — | — | — | — |
| `folio_syntax.PdfArray__f32s` | — | — | — | 1/0 | — | — | — | — | — | — |
| `folio_interpret.Ctx__cur_bbox` | — | — | — | 1/0 | — | — | — | — | — | — |
| `folio_interpret.PathScratch__clear` | — | — | — | 1/0 | — | — | — | — | — | — |
| `folio_syntax.ContentParser__push_num_raw` | — | — | — | 1/0 | — | — | — | — | — | — |
| `folio_syntax.Rect__intersect` | — | — | — | 1/0 | — | — | — | — | — | — |
| `sparse_strip.Flattener__new` | — | — | — | 1/0 | — | — | — | — | — | — |
| `folio_interpret.Ctx__run_page` | — | — | — | 1/0 | — | — | — | — | — | — |
| `folio_interpret.GState__copy` | — | — | — | 1/0 | — | — | — | — | — | — |
| `folio_interpret.PathScratch__reserve` | — | — | — | 1/0 | — | — | — | — | — | — |
| `sparse_strip.visit_strip_fill_segments__mono_0L46_0P25_sparse_ustrip_N11_BboxVisitor` | — | — | — | 1/0 | — | — | — | — | — | — |
| `folio_interpret.TextState__copy` | — | — | — | — | 1/0 | — | — | — | — | — |
| `pion_arr_copy` | — | — | — | — | 1/0 | — | — | — | — | — |
| `sparse_strip.KRect__inflate` | — | — | — | — | 1/0 | — | — | — | — | — |
| `sparse_strip.KBezPath__extend_from` | — | — | — | — | 1/0 | — | — | — | — | — |
| `folio_render.Renderer__pop_clip_bbox` | — | — | — | — | 1/0 | — | — | — | — | — |
| `folio_interpret.PaintState__copy_from` | — | — | — | — | 1/0 | — | — | — | — | — |
| `folio_syntax.read_number_inner` | — | — | — | — | 1/0 | — | — | — | — | — |
| `folio_interpret.no_source` | — | — | — | — | 1/0 | — | — | — | — | — |
| `sparse_strip.ks_finish` | — | — | — | — | 1/0 | — | — | — | — | — |
| `folio_render.shading_matrix` | — | — | — | — | — | 1/0 | — | — | — | — |
| `sparse_strip.emit_culled_background` | — | — | — | — | — | 1/0 | — | — | — | — |
| `sparse_strip.alpha_span_in_bounds` | — | — | — | — | — | 1/0 | — | — | — | — |
| `sparse_strip.ImagePaint__exact_advance` | — | — | — | — | — | 1/0 | — | — | — | — |
| `folio_syntax.skip_int` | — | — | — | — | — | — | 1/0 | — | — | — |
| `jpeg2000.read_root_node` | — | — | — | — | — | — | 1/0 | — | — | — |
| `jpeg2000.inverse_v_rows` | — | — | — | — | — | — | 1/0 | — | — | — |
| `folio_render.OutlineCache__new` | — | — | — | — | — | — | 1/0 | — | — | — |
| `sparse_strip.Bucketer__release_after_render` | — | — | — | — | — | — | 1/0 | — | — | — |
| `jpeg2000.Reader__bits` | — | — | — | — | — | — | 1/0 | — | — | — |
| `folio_syntax.Dict__get_int_raw` | — | — | — | — | — | — | 1/0 | — | — | — |
| `sparse_strip.RenderContext__push_opacity_layer` | — | — | — | — | — | — | 1/0 | — | — | — |
| `folio_syntax.ContentParser__dispatch_other_2_3` | — | — | — | — | — | — | 1/0 | — | — | — |
| `sparse_strip.Bucketer__row_pop_buf` | — | — | — | — | — | — | — | 1/0 | — | — |
| `pion_str_concat_mix` | — | — | — | — | — | — | — | 1/0 | — | — |
| `flate.inflate_read_dynamic_trees` | — | — | — | — | — | — | — | 1/0 | — | — |
| `folio_render.bind_image_icc_cache` | — | — | — | — | — | — | — | 1/0 | — | — |
| `folio_render.image_layout` | — | — | — | — | — | — | — | 1/0 | — | — |
| `sparse_strip.KPoint__is_finite` | — | — | — | — | — | — | — | — | 1/0 | — |
| `sparse_strip.KRect__from_points` | — | — | — | — | — | — | — | — | 1/0 | — |
| `sparse_strip.KRect__expand` | — | — | — | — | — | — | — | — | 1/0 | — |
| `folio_render.build_1bit_pack8_table` | — | — | — | — | — | — | — | — | — | 1/0 |
| `folio_render.resize_packed_color_samples_into` | — | — | — | — | — | — | — | — | — | 1/0 |
| `folio_syntax.png_unfilter` | — | — | — | — | — | — | — | — | — | 1/0 |
| `folio_render.image_pixel_transform` | — | — | — | — | — | — | — | — | — | 1/0 |
| `folio_syntax.filter_from_name` | — | — | — | — | — | — | — | — | — | 1/0 |
| `folio_syntax.XRef__get_with` | — | — | — | — | — | — | — | — | — | 1/0 |
| `sparse_strip.KStroke__new` | — | — | 0/1 | — | — | — | — | — | — | — |
| `folio_render.Renderer__push_clip_path_bbox` | — | — | — | 0/1 | — | — | — | — | — | — |
| `cli.main` | — | — | — | 0/1 | — | — | — | — | — | — |
| `sparse_strip.LongBuf__extend_from` | — | — | — | 0/1 | — | — | — | — | — | — |
| `folio_interpret.Path__bounding_box` | — | — | — | 0/1 | — | — | — | — | — | — |
| `folio_syntax.ContentParser__is_array_at` | — | — | — | 0/1 | — | — | — | — | — | — |
| `folio_syntax.Document__page` | — | — | — | 0/1 | — | — | — | — | — | — |
| `sparse_strip.ClipContext__finish_push` | — | — | — | 0/1 | — | — | — | — | — | — |
| `sparse_strip.RowIter__reset` | — | — | — | 0/1 | — | — | — | — | — | — |
| `folio_interpret.Affine__mul_raw` | — | — | — | — | 0/1 | — | — | — | — | — |
| `sparse_strip.StripGenerator__new` | — | — | — | — | 0/1 | — | — | — | — | — |
| `folio_render.Renderer__stroke_bez` | — | — | — | — | 0/1 | — | — | — | — | — |
| `sparse_strip.ks_last_end` | — | — | — | — | 0/1 | — | — | — | — | — |
| `sparse_strip.KBezPath__move_to_xy` | — | — | — | — | 0/1 | — | — | — | — | — |
| `folio_render.Renderer__begin_stroke` | — | — | — | — | 0/1 | — | — | — | — | — |
| `sparse_strip.RenderContext__push_clip_path` | — | — | — | — | 0/1 | — | — | — | — | — |
| `sparse_strip.libm_trunc` | — | — | — | — | 0/1 | — | — | — | — | — |
| `sparse_strip.emit_captive_strip` | — | — | — | — | — | 0/1 | — | — | — | — |
| `sparse_strip.KBezPath__bounding_box` | — | — | — | — | — | 0/1 | — | — | — | — |
| `folio_render.ColorScratch__new` | — | — | — | — | — | 0/1 | — | — | — | — |
| `folio_syntax.decode_with` | — | — | — | — | — | 0/1 | — | — | — | — |
| `pion_clock_monotonic_us` | — | — | — | — | — | 0/1 | — | — | — | — |
| `folio_syntax.Page__initial_transform` | — | — | — | — | — | 0/1 | — | — | — | — |
| `pion_bytes_slice` | — | — | — | — | — | 0/1 | — | — | — | — |
| `folio_interpret.tiling_pattern_rejected` | — | — | — | — | — | 0/1 | — | — | — | — |
| `sparse_strip.push_row_extent` | — | — | — | — | — | 0/1 | — | — | — | — |
| `jpeg2000.join_headers` | — | — | — | — | — | — | 0/1 | — | — | — |
| `pion_vmap_set_vm_Int64_Int64` | — | — | — | — | — | — | 0/1 | — | — | — |
| `jpeg2000.Block__segment_at` | — | — | — | — | — | — | 0/1 | — | — | — |
| `jpeg2000.make_precinct_band` | — | — | — | — | — | — | 0/1 | — | — | — |
| `folio_syntax.Reader__forward_byte` | — | — | — | — | — | — | 0/1 | — | — | — |
| `pion_simd_floor_sum_update_f32` | — | — | — | — | — | — | 0/1 | — | — | — |
| `folio_syntax.Reader__forward_regular` | — | — | — | — | — | — | — | 0/1 | — | — |
| `folio_syntax.read_int_raw` | — | — | — | — | — | — | — | 0/1 | — | — |
| `folio_render.prepare_color_plane` | — | — | — | — | — | — | — | 0/1 | — | — |
| `pion_vmap_new_vm_Int64_Int64` | — | — | — | — | — | — | — | 0/1 | — | — |
| `sparse_strip.StripStorage__extend` | — | — | — | — | — | — | — | 0/1 | — | — |
| `sparse_strip.libm_ceil` | — | — | — | — | — | — | — | — | 0/1 | — |
| `sparse_strip.KPoint__diff` | — | — | — | — | — | — | — | — | 0/1 | — |
| `jbig2.scan_segments` | — | — | — | — | — | — | — | — | — | 0/1 |
| `pion_simd_fill_rgba8` | — | — | — | — | — | — | — | — | — | 0/1 |
| `jbig2.generic_offsets` | — | — | — | — | — | — | — | — | — | 0/1 |
| `folio_render.decode_image_stream` | — | — | — | — | — | — | — | — | — | 0/1 |

</details>
