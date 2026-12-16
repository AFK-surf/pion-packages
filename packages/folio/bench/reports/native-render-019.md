# Native render 019 — profiling misses and testing two alternatives

The release code stays at Folio 0.1.8 and sparse_strip 0.1.7. Neither experiment met the threshold. There was no new win over Hayro on either image page in a concurrent comparison. None of the four true misses beat Vello. Repeated static scenes are reported separately.

C is `51e017e537765341be8f38544a018733d9cf7003` built with Pion `eddb5a0ea176b6c93850fad48b804008354ca557` in release mode. Off sets only the frame payload budget to zero. H is Hayro 0.9 O3 and V is Vello CPU 0.3.0 u8. Measurements used logical CPU 12 on a shared Linux x86-64 Ryzen 7 PRO 8845HS. Load varied. Compare paired readings within a run.

## C profile

Exclusive instruction-pointer samples used a 1 ms ITIMER_PROF interval, with PIE addresses rebased against the executable and resolved using nm. External covers addresses outside the executable's text symbols. Inlined work belongs to its caller. Flatten includes flatten.pion and StripGenerator::flatten_fill. Tile includes all tile.pion functions, including sorting. Render counts only strip_render itself. Syntax covers the folio_syntax package. Line4 and flush16 are separate SIMD kernels. The last row uses Off.

| Case | Samples | Line4 | Flatten | Tile | Render | Syntax | Flush16 | ko_eval_err | External | Other |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 4 | 542 | 5 (0.9%) | 1 (0.2%) | 7 (1.3%) | 4 (0.7%) | 76 (14.0%) | 4 (0.7%) | 0 (0.0%) | 66 (12.2%) | 379 (69.9%) |
| 7 | 639 | 66 (10.3%) | 74 (11.6%) | 58 (9.1%) | 16 (2.5%) | 75 (11.7%) | 4 (0.6%) | 69 (10.8%) | 23 (3.6%) | 254 (39.7%) |
| 32 | 753 | 2 (0.3%) | 1 (0.1%) | 0 (0.0%) | 0 (0.0%) | 7 (0.9%) | 2 (0.3%) | 0 (0.0%) | 32 (4.2%) | 709 (94.2%) |
| 42 | 776 | 6 (0.8%) | 0 (0.0%) | 12 (1.5%) | 2 (0.3%) | 6 (0.8%) | 7 (0.9%) | 0 (0.0%) | 119 (15.3%) | 624 (80.4%) |
| cold | 507 | 143 (28.2%) | 65 (12.8%) | 83 (16.4%) | 30 (5.9%) | 0 (0.0%) | 24 (4.7%) | 0 (0.0%) | 35 (6.9%) | 127 (25.0%) |
| affine | 331 | 73 (22.1%) | 68 (20.5%) | 53 (16.0%) | 15 (4.5%) | 0 (0.0%) | 15 (4.5%) | 0 (0.0%) | 36 (10.9%) | 71 (21.5%) |
| moving | 340 | 135 (39.7%) | 16 (4.7%) | 87 (25.6%) | 17 (5.0%) | 0 (0.0%) | 20 (5.9%) | 0 (0.0%) | 35 (10.3%) | 30 (8.8%) |
| long4098 Off | 338 | 137 (40.5%) | 21 (6.2%) | 96 (28.4%) | 13 (3.8%) | 0 (0.0%) | 22 (6.5%) | 0 (0.0%) | 25 (7.4%) | 24 (7.1%) |

Each profile covers one process, including initialization and hashing. Repeats were 2,000 for #4, 200 for #7 and 450 each for #32 and #42. Strip frame counts were 9,000 cold, 8,000 affine, 3,400 moving and 3,200 long4098 Off. These are profile inputs only. Each timing comparison below uses equal work across builds.

- #4 spent 66/542 samples (12.2%) in ContentParser::next_op. Its common decimal path already compacts a nine-byte window and writes into reusable number slots. #7 split time across next_op (66/639, 10.3%), ko_eval_err (69/639, 10.8%) and Tiles::make_tiles (36/639, 5.6%). The offset solver already reuses scratch for successive proposals. Neither parser nor solver changed.
- #32 spent 190/753 (25.2%) in horizontal_gray_exact_rgba, 85 (11.3%) in fill_axis_nearest_1to1 and 77 (10.2%) in decode_g4_row. #42 spent 481/776 (62.0%) in ImagePaint::fill_bilinear_skew_repeat_unmasked.
- The next compiler experiment should batch consecutive line contributions within a tile at the simd_strip_line4 call in strip.pion. Preserve the order of winding and floating-point updates, stop at tile boundaries and compare against the single-line kernel. The measured line4 share gives the scope of the experiment. It does not predict a speedup.

## Direction checks

One warm-up preceded 11 measured pairs. Two builds alternated and triples cycled through six permutations. All invocations checked complete stdout against the first result for that case. PDF records include the first render's RGBA SHA-256. Steady time averages subsequent renders. Process CPU adds user and system time from wait4. Process wall covers launch through exit. Medians and changes are in ms. Ratios are geometric means of paired numerator/denominator times with one-sided 95% lower bounds on log ratios (Student t, 10 df). Values above one favor the denominator. Each comparison stands alone.

### Row buckets and frame admission

R uses a stable row scatter, copies ordered rows and counts columns within other rows. It checks viewport bounds and final whole-key order, falling back to merge sort on failure or excessive histogram area. The existing short-path merge sort remains in use. Q applies R with the same budget switch as Off. Cold, affine and stroke used 120 frames. Moving and long4098 used 80. Stroke is a guard. Its repeated paths can hit the cache.

| Case | Ratio | Clock | Numerator | Denominator | Change | Ratio (LB95) |
|---|---|---|---:|---:|---:|---:|
| cold | C/R | Process wall | 28.2121 | 28.0009 | -0.2111 (-0.75%) | 1.0047 (0.9457) |
| cold | C/R | CPU | 27.9270 | 27.6240 | -0.3030 (-1.08%) | 1.0308 (0.9878) |
| affine | C/R | Process wall | 34.6182 | 34.4497 | -0.1685 (-0.49%) | 0.9545 (0.8611) |
| affine | C/R | CPU | 33.5230 | 33.0900 | -0.4330 (-1.29%) | 1.0119 (0.9971) |
| moving | C/R | Process wall | 38.3446 | 37.3325 | -1.0121 (-2.64%) | 1.0106 (0.9916) |
| moving | C/R | CPU | 36.8050 | 36.6570 | -0.1480 (-0.40%) | 1.0028 (0.9833) |
| stroke | C/R | Process wall | 13.7223 | 13.6158 | -0.1065 (-0.78%) | 1.0077 (0.9785) |
| stroke | C/R | CPU | 12.9720 | 12.6520 | -0.3200 (-2.47%) | 1.0187 (0.9950) |
| long4098 | Off/Q | Process wall | 36.9808 | 36.8907 | -0.0901 (-0.24%) | 0.9894 (0.9640) |
| long4098 | Off/Q | CPU | 35.7610 | 36.3100 | +0.5490 (+1.54%) | 0.9876 (0.9689) |
| cold | C/Off | Process wall | 28.2121 | 28.0913 | -0.1207 (-0.43%) | 1.0221 (0.9830) |
| cold | C/Off | CPU | 27.9270 | 27.5520 | -0.3750 (-1.34%) | 1.0280 (0.9871) |
| affine | C/Off | Process wall | 34.6182 | 34.5136 | -0.1046 (-0.30%) | 0.9989 (0.9697) |
| affine | C/Off | CPU | 33.5230 | 33.3700 | -0.1530 (-0.46%) | 1.0018 (0.9851) |
| moving | C/Off | Process wall | 38.3446 | 38.2795 | -0.0651 (-0.17%) | 0.9849 (0.9521) |
| moving | C/Off | CPU | 36.8050 | 37.6620 | +0.8570 (+2.33%) | 0.9784 (0.9519) |

The extra per-row traversal did not produce a clear gain on the long scenes. Short paths mostly use the existing merge sort. Turning off frame admission showed no consistent advantage. The default stays enabled. Folio creates a fresh RenderContext per page, so cross-frame hits cannot explain its PDF results.

### Image sampling

I changes the exact-sum gray filter's uniform span test from eight outputs in 32 bytes to four in 24 bytes. It also replaces two signed remainders in the bounded skew-repeat path with precomputed scaled reciprocals and a corrected floor. The two changes were screened together. #4 used 16 renders and the other pages used six.

| Page | Ratio | Clock | Numerator | Denominator | Change | Ratio (LB95) |
|---|---|---|---:|---:|---:|---:|
| 32 | C/I | First | 11.7820 | 10.6800 | -1.1020 (-9.35%) | 1.1274 (0.9837) |
| 32 | C/I | Steady | 7.9656 | 7.4170 | -0.5486 (-6.89%) | 1.0403 (0.9614) |
| 32 | C/I | CPU | 71.4740 | 64.6410 | -6.8330 (-9.56%) | 1.0444 (0.9597) |
| 32 | C/I | Process wall | 75.9786 | 70.6940 | -5.2846 (-6.96%) | 1.0468 (0.9473) |
| 32 | H/C | First | 19.0588 | 11.7820 | -7.2768 (-38.18%) | 1.5240 (1.3850) |
| 32 | H/C | Steady | 8.7864 | 7.9656 | -0.8208 (-9.34%) | 1.0865 (1.0338) |
| 32 | H/C | CPU | 71.8670 | 71.4740 | -0.3930 (-0.55%) | 1.0244 (0.9660) |
| 32 | H/C | Process wall | 82.2662 | 75.9786 | -6.2875 (-7.64%) | 1.0860 (1.0202) |
| 32 | H/I | First | 19.0588 | 10.6800 | -8.3788 (-43.96%) | 1.7181 (1.5621) |
| 32 | H/I | Steady | 8.7864 | 7.4170 | -1.3694 (-15.59%) | 1.1302 (1.0292) |
| 32 | H/I | CPU | 71.8670 | 64.6410 | -7.2260 (-10.05%) | 1.0699 (0.9825) |
| 32 | H/I | Process wall | 82.2662 | 70.6940 | -11.5722 (-14.07%) | 1.1369 (1.0221) |
| 42 | C/I | First | 9.8860 | 11.5550 | +1.6690 (+16.88%) | 0.9260 (0.8052) |
| 42 | C/I | Steady | 7.3646 | 7.6768 | +0.3122 (+4.24%) | 0.9434 (0.8619) |
| 42 | C/I | CPU | 73.0920 | 73.5130 | +0.4210 (+0.58%) | 0.9689 (0.9372) |
| 42 | C/I | Process wall | 85.8314 | 91.6305 | +5.7991 (+6.76%) | 0.9610 (0.9131) |
| 42 | H/C | First | 11.2315 | 9.8860 | -1.3455 (-11.98%) | 1.0213 (0.8967) |
| 42 | H/C | Steady | 9.1499 | 7.3646 | -1.7853 (-19.51%) | 1.3500 (1.2049) |
| 42 | H/C | CPU | 83.3350 | 73.0920 | -10.2430 (-12.29%) | 1.1764 (1.1113) |
| 42 | H/C | Process wall | 92.0123 | 85.8314 | -6.1808 (-6.72%) | 1.1232 (1.0364) |
| 42 | H/I | First | 11.2315 | 11.5550 | +0.3235 (+2.88%) | 0.9457 (0.8892) |
| 42 | H/I | Steady | 9.1499 | 7.6768 | -1.4731 (-16.10%) | 1.2736 (1.0754) |
| 42 | H/I | CPU | 83.3350 | 73.5130 | -9.8220 (-11.79%) | 1.1397 (1.0610) |
| 42 | H/I | Process wall | 92.0123 | 91.6305 | -0.3817 (-0.41%) | 1.0793 (0.9578) |
| 4 | C/I | First | 1.6780 | 1.7100 | +0.0320 (+1.91%) | 0.8641 (0.6554) |
| 4 | C/I | Steady | 1.0764 | 1.0921 | +0.0157 (+1.46%) | 0.9739 (0.8706) |
| 4 | C/I | CPU | 20.9740 | 20.9410 | -0.0330 (-0.16%) | 1.0129 (0.9883) |
| 4 | C/I | Process wall | 23.1413 | 22.5271 | -0.6143 (-2.65%) | 1.0057 (0.9479) |
| 7 | C/I | First | 19.3540 | 20.5100 | +1.1560 (+5.97%) | 0.9480 (0.7866) |
| 7 | C/I | Steady | 13.6122 | 15.2104 | +1.5982 (+11.74%) | 0.9020 (0.8239) |
| 7 | C/I | CPU | 85.6870 | 87.7030 | +2.0160 (+2.35%) | 0.9449 (0.8914) |
| 7 | C/I | Process wall | 95.8828 | 109.6721 | +13.7893 (+14.38%) | 0.9067 (0.8363) |

C already led H by point estimate on both clocks on #32 and #42 in this run. I gained 4.0% by paired steady ratio on #32 with the bound below one. It lost ground on #42 and #7. The #7 steady reverse LB95 was 1.013. No causal attribution is possible from the combined build on that page.

The stop rule required gains of at least 5% with LB95 above one on two targets or a new crossover on #32 or #42, followed by clean guards. Neither experiment qualified. Both were removed. No candidate entered the 31-round release comparison or the remaining PDF guard runs.

## Stress driver verification

The repository comparator checked matching stdout SHA-256 over a warm-up and five strictly interleaved rounds of 400 frames. Times include the final hash. Ratios divide V's median by Pion's. RSS uses the comparator's peak reading. These short checks establish reproducibility and are separate from the paired screens.

### True misses

| Case | Build | Min / median / p95 ms | ns/frame | Peak MB | V/Pion |
|---|---|---:|---:|---:|---:|
| cold | C | 90.851 / 95.580 / 107.118 | 238950 | 2.912 | 0.610× |
| cold | V | 56.864 / 58.321 / 61.360 | 145802 | 3.736 |  |
| affine | C | 109.592 / 114.950 / 121.125 | 287376 | 2.908 | 0.600× |
| affine | V | 66.656 / 68.915 / 104.625 | 172287 | 3.772 |  |
| moving | C | 178.758 / 183.875 / 194.070 | 459689 | 3.572 | 0.675× |
| moving | V | 115.268 / 124.047 / 127.846 | 310117 | 4.305 |  |
| long4098 Off | Off | 168.797 / 177.194 / 203.512 | 442985 | 3.240 | 0.673× |
| long4098 Off | V | 116.591 / 119.163 / 144.089 | 297908 | 4.002 |  |

### Replay, mixed scenes and guard

| Case | Build | Min / median / p95 ms | ns/frame | Peak MB | V/Pion |
|---|---|---:|---:|---:|---:|
| long4095 | C | 28.250 / 34.840 / 36.628 | 87099 | 3.613 | 3.482× |
| long4095 | V | 118.452 / 121.300 / 123.976 | 303250 | 4.063 |  |
| long4098 | C | 28.626 / 32.333 / 35.802 | 80832 | 3.584 | 3.925× |
| long4098 | V | 119.557 / 126.921 / 153.709 | 317303 | 4.014 |  |
| competing | C | 347.072 / 355.857 / 361.926 | 889643 | 3.834 | 0.923× |
| competing | V | 316.369 / 328.465 / 490.663 | 821163 | 4.047 |  |
| stroke | C | 41.909 / 42.208 / 45.091 | 105521 | 3.011 | 1.784× |
| stroke | V | 74.365 / 75.289 / 78.699 | 188222 | 3.830 |  |

Long4095 and long4098 repeatedly draw static geometry. Competing alternates three translated draws within each frame. The byte budget permits partial reuse. The controls and previous instrumented hit counts are in [018](native-render-018.md). This run did not instrument cache hits.

### Reproduction

The two stress drivers are preserved byte for byte in `packages/sparse_strip/bench/stress/`. Its own Pion manifest keeps the standard benchmark entry point separate. Run from the repository root with the pinned compiler, Cargo and Python 3. This stages the Rust driver against the existing locked Vello manifest and changes only the temporary copy for Off.

```sh
set -eu
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
cp -R packages/sparse_strip "$d/pkg"
b="$d/pkg/bench"
cp "$b/stress/stress.rs" "$b/vello/src/main.rs"
"${PIONC:-pionc}" build --release -o "$d/p" "$b/stress"
CARGO_TARGET_DIR="$d/target" cargo build --locked --release --manifest-path "$b/vello/Cargo.toml"
v="$d/target/release/sparse-strip-vello-bench"
for mode in cold affine moving long4095 long4098 competing stroke; do
  python3 scripts/bench_compare.py --title "$mode" --ops 400 --warmup 1 --rounds 5 \
    --impl "C=$d/p $mode 400" --impl "V=$v $mode 400"
done
sed -i 's/^let frame_budget .*/let frame_budget : Int = 0/' "$d/pkg/src/generator.pion"
"${PIONC:-pionc}" build --release -o "$d/off" "$b/stress"
python3 scripts/bench_compare.py --title long-Off --ops 400 --warmup 1 --rounds 5 \
  --impl "Off=$d/off long4098 400" --impl "V=$v long4098 400"
```

## Validation

A separate unpinned execution of the reproduction script verified all eight stdout comparisons. Its timings varied widely under load (long4098 Off p95 reached 904 ms), so the tables use only the pinned run.

The restored release CLI was byte-identical to C. All 77 complete records agreed across the two builds and all 77 RGBA hashes matched [018](native-render-018.md). The discarded experiments were checked only on their screen inputs.

Eight packages passed 778 tests per configuration in native and Wasm32 dev and release. Eight Wasm32 smoke programs ran successfully. Three eight-thread programs reported zero mismatches. The full workspace passed 11,148 tests. Index compatibility had four known warnings and zero failures. Catalog, path dependency and Folio dependency checks passed. The library source is unchanged. The stress entry point uses World only in the benchmark.
