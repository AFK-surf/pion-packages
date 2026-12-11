# Folio Wave 4 Track BS: quiet M5 Max Native -O3 gate

Measured `AFK-surf/pion-packages@37576d44f5ff02dc02a08cd4cecbcdd7f2328875`, which includes [#212](https://github.com/AFK-surf/pion-packages/pull/212), [#218](https://github.com/AFK-surf/pion-packages/pull/218) and [#219](https://github.com/AFK-surf/pion-packages/pull/219) after [Track BO](./w4-track-bo-ad4975b3-gate.md). The Pion pin is unchanged at `5b57c979bbd0374030ba2ed26d90630dcdf38d3a`. The Rust reference is the locked `monoid@428e35b8d211` oracle (`packages/folio/bench/rust-oracle`, Rust 1.95.0, `--locked`, profile `oracle-speed`). This report covers only the macOS arm64 Native `-O3` matrix and the nine-cell profile. Track BO's Wasm, Linux and Custom results are not re-measured.

## Method

Track BO's replay scripts ran unchanged (`native.py`, `aggregate.py`, `profile.py` from the replay archive `9095cc8c…` in the [private corpus archive](https://github.com/AFK-surf/folio-corpus)). Pion was bootstrapped from its checked-in seed. `folio-cli` was built with `pionc build --release`. Each engine rendered five times per process: one warmup round, then five measured rounds, alternating AB/BA. Per-cell estimate: geometric mean of five paired ratios of the within-round median of iterations 1–4. Slice estimate: per-round geometric means across cells, with a two-sided 95% Student t interval on the five log ratios. UB95 is the one-sided 95% upper bound. Absolute milliseconds are the median of five round medians, as in Track BO's Mac tables. The harness checked each side's output for stability across all six rounds, and checked every Folio output line of the 46 matrix cells against the frozen `goldens/wasm32-simd128.tsv`. All 46 cells passed both checks. The golden check covers only the 46 matrix cells: the harness explicitly skips it for the extra `image_ccit_4` cell, which is not in the manifest. In both runs that cell's Folio and Rust outputs were identical (RGBA SHA-256 `22eb3678…`) and stable across rounds. Track BI's Exact 34 cells all produced byte-identical output again.

| Item | Value |
|---|---|
| Host | Apple M5 Max, 18 logical CPUs, 64 GiB, macOS 27.0.1, unpinned |
| `folio-cli` SHA-256 | `58d3859122486a779433ef351e1c0fb1d32f5824a45365713ff803f24839b6c9` (0 FMA instructions) |
| Rust `oracle-speed` SHA-256 | `7c861ac7c79f1ca2eb3c708440948893ef11c580016478f59cce6c7f400b3778` |
| Primary run load1 / process CPU÷wall | 4.15–5.10 / Folio 0.982–0.984, Rust 0.976–0.983 |
| Replicate run load1 / process CPU÷wall | 4.50–6.21 / Folio 0.947–0.982, Rust 0.951–0.976 |

Track BO's lower-load Mac run recorded load1 13.52–38.40 and CPU÷wall 0.66–0.87 (Folio) and 0.55–0.89 (Rust). Before each run the harness waited until load1 was below 5.0, and it would have aborted above 6.0. In both runs the CPU÷wall ratio was at least 0.946, so neither engine waited long for a CPU. The replicate ran immediately after the primary. Other tasks on the host started during its last two rounds: load1 reached 6.21 at the end, and Rust's summed time rose 10.4%, mostly in `pattern_shading_type6_2` (+64.7 of +71.8 ms). The primary run is the gate result. The replicate shows run-to-run spread.

## Native -O3 result

| Run | Slice | Folio / Rust (95% CI) | UB95 | Point ≤ 1.00× | UB95 ≤ 1.00× / 1.01× / 1.03× | Folio / Rust sum (ms) | Sum ratio | Cold0 |
|---|---|---|---|---|---|---|---|---|
| Primary | All 46 | 1.0208× [1.0092, 1.0324] | 1.0297 | 18/46 | 18 / 18 / 18 | 659.24 / 688.97 | 0.9568× | 0.8970× |
| Primary | Exact 34 | 1.0039× [0.9924, 1.0155] | 1.0128 | 14/34 | 14 / 14 / 14 | 63.99 / 56.33 | 1.1360× | 0.8842× |
| Replicate | All 46 | 1.0081× [0.9964, 1.0200] | 1.0172 | 19/46 | 17 / 17 / 17 | 682.49 / 760.78 | 0.8971× | 0.8911× |
| Replicate | Exact 34 | 0.9900× [0.9764, 1.0039] | 1.0007 | 15/34 | 13 / 13 / 13 | 67.08 / 60.01 | 1.1179× | 0.8791× |
| Track BO (load1 13.52–38.40) | All 46 | 0.9797× [0.9602, 0.9995] | 0.9949 | 18/46 | 13 / 13 / 14 | 1,232.59 / 2,167.26 | 0.5687× | 0.9114× |
| Track BO (load1 13.52–38.40) | Exact 34 | 0.9532× [0.9264, 0.9807] | 0.9743 | 14/34 | 9 / 9 / 10 | 159.84 / 143.65 | 1.1127× | 0.9209× |

CCIT4 +1 (`image_ccit_4 p0@1024`, outside the 46): primary 1.0222× [0.9916, 1.0538], replicate 1.0141× [0.9700, 1.0602].

**Verdict.** M5 Max parity on All 46 is not reached. In the primary run the whole interval is above 1 (1.0092–1.0324). In the replicate it spans 1 (0.9964–1.0200). Both point estimates are above 1: 1.0208× and 1.0081×. On Exact 34 no significant difference was detected: both two-sided 95% intervals contain 1.00× (1.0039× and 0.9900×), and the primary run's one-sided UB95 is 1.0128. The All 46 sum ratio is below 1 in both runs (0.9568× and 0.8971×). One cell, `pattern_shading_type6_2`, accounts for 498 of the 659 ms Folio total in the primary run, so the sum ratio is mostly that cell. The per-cell geometric mean is the gate metric. Only 18 of 46 cells reach UB95 ≤ 1.00×, and the count stays at 18 at a 3% tolerance. The other 28 cells have UB95 above 1.03× and point estimates of 1.025× or more. The result therefore depends on how slow the slow cells are, not on cells near the threshold.

Track BO's Mac numbers came from a loaded host. Its Rust per-cell times were longer than in this run (All 46 Rust sum 2,167.26 ms vs 688.97 ms). Comparing this run's ratios with Track BO's is therefore not a same-conditions before/after comparison of the code changes.

## Slowest cells (primary run)

| Rank | Cell | Exact | Folio / Rust (ms) | Folio / Rust (95% CI) | Replicate | Track BO | Cold0 |
|---|---|---|---|---|---|---|---|
| 1 | integration_coat_of_arms p0@256 | yes | 5.223 / 3.057 | 1.7116× [1.6998, 1.7236] | 1.5976× | 1.7516× | 1.7303× |
| 2 | integration_coat_of_arms p0@1024 | no | 7.929 / 4.778 | 1.6796× [1.5913, 1.7727] | 1.6764× | 1.5163× | 1.6788× |
| 3 | integration_coat_of_arms p0@4096 | no | 24.198 / 14.615 | 1.6697× [1.6165, 1.7247] | 1.5560× | 1.8602× | 1.2237× |
| 4 | font_type1_10 p0@1024 | yes | 3.513 / 2.083 | 1.6675× [1.5833, 1.7563] | 1.6666× | 1.8712× | 1.1000× |
| 5 | stream_jpx_1 p2@1024 | yes | 3.648 / 2.275 | 1.6406× [1.5924, 1.6902] | 1.5884× | 1.7597× | 1.4294× |
| 6 | stream_jpx_5 p0@1024 | no | 26.537 / 16.217 | 1.6352× [1.5926, 1.6790] | 1.5875× | 1.7271× | 1.6255× |
| 7 | path_rendering_16 p0@256 | yes | 0.326 / 0.206 | 1.6095× [1.5239, 1.6998] | 1.4453× | 1.6034× | 1.4318× |
| 8 | corpus_0004641 p43@1024 | no | 24.058 / 16.234 | 1.5226× [1.3489, 1.7188] | 1.4394× | 1.4550× | 1.3479× |
| 9 | pdfjs_alphatrans p0@1024 | yes | 0.892 / 0.584 | 1.4932× [1.4194, 1.5709] | 1.5176× | 1.4375× | 1.1074× |
| 10 | pdfjs_freeculture p1@1024 | yes | 2.362 / 1.618 | 1.4815× [1.3594, 1.6146] | 1.5393× | 1.5104× | 1.2569× |

Every cell in the top 10 is slower than Rust in both runs, and every interval excludes 1. In the primary run, 27 of 46 cells have a lower bound above 1. Four groups lead: `integration_coat_of_arms` at all three sizes (vector fill), Type 1 / CFF text, JPX decode (`stream_jpx_1`, `stream_jpx_5`), and `corpus_0004641`.

## #218 CMYK cells

#218 changed only `icc::eval_lut4_17_batch` (CMYK→RGB through a 4D LUT). The cells below use CMYK or ICC paths. The Track BO column was measured under load, so it gives context only. This run does not isolate the effect of #218.

| Cell | Folio / Rust (ms) | Primary | Replicate | Track BO |
|---|---|---|---|---|
| image_cmyk_icc_jpg p0@1024 | 1.327 / 6.487 | 0.2044× [0.2029, 0.2059] | 0.2020× | 0.2335× |
| pdfjs_cmykjpeg p0@1024 | 0.732 / 0.499 | 1.4660× [1.3916, 1.5444] | 1.3540× | 1.5756× |
| image_rgba8_icc p0@1024 | 1.273 / 0.992 | 1.2853× [1.2027, 1.3736] | 1.2925× | 1.3993× |

`image_cmyk_icc_jpg` remains Folio's largest win (0.204×). `pdfjs_cmykjpeg` is still 1.47× slower. In the nine-cell profile below, `eval_lut4_17_batch` still has 3.75% mean user share and 75 self samples, against 4.13% and 184 in Track BO. Both profiles keep the same per-cell repeat count, so self samples per run fell. The two profiles ran under different host conditions.

## M5 Max User-Only profile

4,093 CPU samples across the nine Track BI cells, against 6,406 in Track BO with the same repeat counts and sample rate 16. Categories: user 2,665, external 1,208, runtime_std 155, runtime_rc 53, runtime_mem 12. User-only shares exclude `sha_block` and give each cell equal weight. load1 was 6.56–6.78 during the profile. The profile shows relative shares and is not part of the timing gate.

| Rank | Function | Mean user share | Cells | Self samples | Peak cell | Track BO rank |
|---|---|---|---|---|---|---|
| 1 | `ImagePaint::fill_bilinear_skew_repeat_unmasked` | 8.87% | 1/9 | 381 | pattern_tiling_nested p0@1024 | 1 |
| 2 | `composite_alpha_normal_impl` | 4.68% | 1/9 | 75 | mask_luminosity p0@1024 | 2 |
| 3 | `fill_axis_nearest_unmasked_upscale` | 4.56% | 2/9 | 145 | image_rgb8_jpg p0@1024 | 7 |
| 4 | `eval_lut4_17_batch` | 3.75% | 1/9 | 75 | image_cmyk_icc_jpg p0@1024 | 3 |
| 5 | `horizontal_gray_exact_lut` | 3.63% | 1/9 | 212 | image_ccit_3 p0@1024 | 4 |
| 6 | `fill_luminance` | 3.12% | 1/9 | 50 | mask_luminosity p0@1024 | 5 |
| 7 | `intersect_with` | 3.09% | 3/9 | 16 | path_rendering_16 p0@4096 | >10 |
| 8 | `fill_axis_nearest_same_row_upscale` | 3.04% | 2/9 | 95 | image_rgb8_jpg p0@1024 | >10 |
| 9 | `Fine::blit_fill` | 2.63% | 1/9 | 62 | font_type1_10 p0@1024 | 9 |
| 10 | `decode_hex_prefix` | 2.50% | 1/9 | 50 | image_cmyk_icc_jpg p0@1024 | 10 |

Track BO's rank 6 `ContentParser::next_op` fell to rank 17 (1.74%, 3/9 cells), and rank 8 `strip_render` fell to rank 12 (2.43%, 8/9). The profile cells exclude `stream_jpx_*`, Type 1 / CFF cells other than `font_type1_10`, and `integration_coat_of_arms` below 4096 px, although those cells lead the slowest list above. Per-cell attribution of those cells needs its own profile pass.

| Cell | CPU samples | Managed allocations / run | RC operations / run | Peak reserved (MiB) |
|---|---|---|---|---|
| pattern_tiling_nested p0@1024 | 544 | 1,774 | 8,398 | 6.47 |
| image_rgb8_jpg p0@1024 | 645 | 486 | 9,511 | 6.70 |
| mask_luminosity p0@1024 | 538 | 787 | 16,376 | 7.34 |
| image_ccit_3 p0@1024 | 710 | 411 | 29,028 | 7.01 |
| image_cmyk_icc_jpg p0@1024 | 302 | 538 | 9,765 | 12.14 |
| font_type1_10 p0@1024 | 394 | 11,103 | 243,729 | 7.71 |
| corpus_0004641 p43@1024 | 212 | 35,182 | 129,238 | 18.87 |
| integration_coat_of_arms p0@4096 | 341 | 9,000 | 383,897 | 65.96 |
| path_rendering_16 p0@4096 | 407 | 4,626 | 60,030 | 55.40 |

## Raw evidence

Samples, receipts and the profile are indexed by SHA-256 in the [private corpus archive](https://github.com/AFK-surf/folio-corpus/commit/d4443748819c55c7d01d77bdb62b19dc2335b213) ([folio-corpus#2](https://github.com/AFK-surf/folio-corpus/pull/2)). Public in-repository fixture delta is 0 B. To reproduce the slice intervals, run `python3 bo-harness/aggregate.py native <samples>.tsv.gz mac` using the Track BO replay layout.

| Artifact | SHA-256 | Bytes |
|---|---|---|
| `w4-bs-37576d44-mac-native-receipts.json` | `10a2c4a63a839a21341989b7702d6599089b04a06543c50fbba8914c39c89750` | 4,414 |
| `w4-bs-37576d44-mac-native-replicate.tsv.gz` | `8a730ed0a13fb1c8a6c6904f959bd865696666dc9e7dd9e1e9bbb277d7efaaa5` | 83,547 |
| `w4-bs-37576d44-mac-native-samples.tsv.gz` | `b584c0b70b8a78df0ab78220e8d8566a8590696b2cb10529fa08deb56cf1f37e` | 83,278 |
| `w4-bs-37576d44-mac-profile-nine.json.gz` | `1877f97342f8f8b3987a412089b86b48def81d4ad658f7fa4cabd4e7d546bedd` | 128,532 |
