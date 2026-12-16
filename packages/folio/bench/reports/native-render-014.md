# Native rendering measurements for 0.1.4

On shared Linux x86-64 (Ryzen 7 PRO 8845HS), A is `e5f54e2e`, B is Folio
0.1.4, both built with Pion `ecd99e6d` in release mode. H is Hayro O3.
All timing runs hold the same advisory lock and use logical CPU 12.
Changes compare medians. Ratios are geometric means of paired times.
LB95 is the one-sided 95% Student t lower bound on the log scale,
transformed back to a ratio.

Short decimals now use integer byte operations to assemble the mantissa. The
binary64 division and sign bit are unchanged. Common move, line and cubic
operators take a shorter dispatch path. Pion reproduces all 77 baseline output
lines. The two 256 px rows below improve against the previous build and still
trail Hayro.

| Row | A ms | B ms | Change | A/B | LB95 | H ms | H/B | LB95 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 4 `path_rendering_16` | 0.8832 | 0.8472 | -4.1% | 1.0299 | 1.0151 | 0.6433 | 0.7618 | 0.7514 |
| 7 `integration_coat_of_arms` | 12.3652 | 11.8987 | -3.8% | 1.0341 | 1.0248 | 7.7294 | 0.6579 | 0.6524 |

By median time, A wins 50/54 (92.6%) exact rows and B wins 51/54 (94.4%).
H/B LB95 exceeds one on 47/54 (87.0%). B has a lower median on 18/23 (78.3%)
rows with different pixels, which are excluded from wins. Row 42 also trails Hayro
after 94 rounds (A 8.4086, B 8.2172, H 8.0420 ms). Its median fell 2.3%
against A, with A/B LB95 0.9900.

Of 46 direct 21-pair checks, only row 53 had B/A LB95 above one.
Independent 105-pair checks on all seven flagged rows did not confirm a
slowdown. Row 47 remains sensitive to pooling. B/A LB95 is 0.9933 for 336
direct pairs and 1.0003 when the 31 screening triplets are also included.

## Method and scope

Each process runs `--px N --pages P --timing --repeat 5` on a verified PDF.
One warmup triplet precedes each batch. The order alternates ABH/HBA. A sample
averages render intervals 1–4, excluding open, the first render, copy and
hashing. Each run checks the entire stdout line against the per-engine
[reference](native-render-012.tsv), including geometry, RGBA SHA-256 and status.
Only identical cross-engine outputs count as exact. See [aa_stats.py](../aa_stats.py)
for the paired estimator. Intervals describe individual rows without correcting
for adaptive sampling or multiple comparisons. They do not establish equivalence.

Baseline glibc profil samples inside the executable attributed 43/216 (19.9%)
ticks on row 4 and 328/2907 (11.3%) on row 7 to `ContentParser::next_op`.
Row 7 spent 360/2907 (12.4%) in `sparse_strip` cubic offset error evaluation.
The corresponding parser counts on B were
30/246 (12.2%) and 393/3374 (11.6%). Offset evaluation and the SIMD line
kernel still took 395/3374 (11.7%) and 393/3374 (11.6%) on row 7. These
sampling runs are separate from the timed pairs. An experimental offset refinement change gave 1.0002× (LB95 0.9716, 63 pairs)
and was dropped. Scalar loop unrolling also failed to improve both rows.

The parser reads two overlapping eight-byte words only with at least ten
bytes left in the parser range. It removes the decimal point and folds up to
eight digits in pairs. Only a space or LF can terminate this shortcut. Other
tokens and stack growth use the existing parser. The integer fits exactly
in binary64. No coordinate is rounded to binary32 before the caller asks for it.

## Render intervals in ms

Rows 4 and 7 have 315 measured triplets. Other rows start with seven.
Exact rows add 24 if either the paired H/B or the ratio of medians is below
1.17. Outside rows 4 and 7, exact rows add 63 when the median H/B is at most 1.05 or
when medians and paired ratios disagree about the winner. All measured
batches are combined. The
[paired times](native-render-014.tsv.gz) store the sum of intervals 1–4 in ns
for each engine. Divide by four per sample and omit round zero in each batch.

| # | Scene | Page | px | Rounds | A median | B min/median/p95 | Change | A/B | LB95 | B/A LB95 | H median | H/B | LB95 | Pixels |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| 1 | `vector_paths` | 0 | 256 | 7 | 0.2580 | 0.2447/0.2542/0.2852 | -1.5% | 1.0322 | 0.9630 | 0.9038 | 0.3260 | 1.2567 | 1.1430 | exact |
| 2 | `vector_paths` | 0 | 1024 | 7 | 1.0245 | 0.7748/0.8955/1.0183 | -12.6% | 1.0438 | 0.9596 | 0.8808 | 1.6099 | 1.6818 | 1.5425 | diff |
| 3 | `vector_paths` | 0 | 4096 | 7 | 18.0443 | 13.4738/15.0593/22.7907 | -16.5% | 1.0945 | 0.9968 | 0.8322 | 15.1998 | 0.9504 | 0.8422 | diff |
| 4 | `path_rendering_16` | 0 | 256 | 315 | 0.8832 | 0.6125/0.8472/1.0958 | -4.1% | 1.0299 | 1.0151 | 0.9571 | 0.6433 | 0.7618 | 0.7514 | exact |
| 5 | `path_rendering_16` | 0 | 1024 | 7 | 1.5860 | 1.4175/1.7257/2.1058 | +8.8% | 1.0090 | 0.9444 | 0.9276 | 4.7425 | 3.1669 | 2.5951 | exact |
| 6 | `path_rendering_16` | 0 | 4096 | 7 | 31.1002 | 28.7767/31.5068/46.8660 | +1.3% | 0.8769 | 0.7510 | 0.9767 | 84.6221 | 2.4437 | 2.1361 | exact |
| 7 | `integration_coat_of_arms` | 0 | 256 | 315 | 12.3652 | 8.2615/11.8987/13.7699 | -3.8% | 1.0341 | 1.0248 | 0.9583 | 7.7294 | 0.6579 | 0.6524 | exact |
| 8 | `integration_coat_of_arms` | 0 | 1024 | 7 | 21.2845 | 20.0383/20.5763/21.4636 | -3.3% | 1.0357 | 1.0099 | 0.9414 | 16.3157 | 0.7944 | 0.7808 | diff |
| 9 | `integration_coat_of_arms` | 0 | 4096 | 7 | 112.3680 | 92.6280/101.5482/108.9857 | -9.6% | 1.1185 | 0.9877 | 0.7895 | 132.0118 | 1.3269 | 1.2624 | diff |
| 10 | `page_rotation_90` | 0 | 256 | 7 | 0.1737 | 0.1727/0.1890/0.3203 | +8.8% | 0.9208 | 0.7534 | 0.8887 | 0.2638 | 1.3067 | 1.0802 | exact |
| 11 | `page_rotation_90` | 0 | 1024 | 7 | 0.7762 | 0.7342/0.7652/0.8578 | -1.4% | 1.0212 | 0.9535 | 0.9143 | 3.4764 | 4.4563 | 4.3528 | diff |
| 12 | `page_rotation_90` | 0 | 4096 | 7 | 3.2210 | 3.1662/3.5495/4.5792 | +10.2% | 0.8931 | 0.7947 | 0.9963 | 23.4446 | 7.2880 | 5.9555 | exact |
| 13 | `cropbox_rotate_2page` | 1 | 256 | 7 | 0.0352 | 0.0243/0.0310/0.0389 | -12.1% | 1.6337 | 0.7275 | 0.2726 | 0.0584 | 2.1960 | 1.6682 | exact |
| 14 | `cropbox_rotate_2page` | 1 | 1024 | 7 | 0.2350 | 0.1842/0.2380/0.2535 | +1.3% | 1.0008 | 0.9382 | 0.9366 | 1.9361 | 8.7088 | 7.4015 | exact |
| 15 | `cropbox_rotate_2page` | 1 | 4096 | 7 | 0.5357 | 0.4873/0.5192/0.9980 | -3.1% | 0.9138 | 0.7096 | 0.8497 | 4.5425 | 8.0384 | 6.5535 | exact |
| 16 | `text_standard14` | 0 | 1024 | 7 | 4.4912 | 4.3730/4.4135/5.7203 | -1.7% | 1.0096 | 0.8676 | 0.8512 | 6.6956 | 1.5330 | 1.4067 | exact |
| 17 | `font_type1_10` | 0 | 1024 | 31 | 10.6397 | 9.6695/10.6180/13.0527 | -0.2% | 1.0081 | 0.9669 | 0.9515 | 11.8209 | 1.0931 | 1.0636 | exact |
| 18 | `fonts_type1_latex` | 0 | 1024 | 31 | 14.1098 | 13.1438/14.2360/16.2000 | +0.9% | 1.0396 | 0.9901 | 0.9161 | 15.2881 | 1.0596 | 1.0281 | exact |
| 19 | `font_truetype_7` | 1 | 1024 | 7 | 8.6480 | 8.0580/8.8978/11.8715 | +2.9% | 0.9333 | 0.8552 | 0.9817 | 11.0898 | 1.1983 | 1.0593 | exact |
| 20 | `font_type1_cff_5` | 0 | 1024 | 7 | 4.4630 | 4.2150/4.3650/4.6507 | -2.2% | 1.0130 | 0.9811 | 0.9561 | 7.0641 | 1.6130 | 1.5195 | exact |
| 21 | `pdfjs_cid_cff` | 0 | 1024 | 7 | 1.1280 | 1.0938/1.1173/1.1746 | -1.0% | 0.9949 | 0.9616 | 0.9716 | 4.4094 | 3.9021 | 3.7501 | exact |
| 22 | `font_type3_filled_glyphs` | 0 | 1024 | 7 | 16.7383 | 15.2287/17.3358/17.5676 | +3.6% | 1.0039 | 0.9683 | 0.9608 | 17.1907 | 1.0298 | 0.9776 | diff |
| 23 | `pdfjs_simpletype3font` | 0 | 1024 | 7 | 0.4155 | 0.3633/0.4027/0.5134 | -3.1% | 1.0003 | 0.9077 | 0.9071 | 4.1325 | 10.1633 | 9.5807 | exact |
| 24 | `font_vertical` | 0 | 1024 | 7 | 4.1457 | 3.9735/4.1597/5.6305 | +0.3% | 0.9277 | 0.8136 | 0.9454 | 3.7863 | 0.8594 | 0.7595 | diff |
| 25 | `font_cid_2` | 0 | 1024 | 7 | 0.9675 | 0.8185/0.8812/0.9565 | -8.9% | 1.0838 | 1.0250 | 0.8727 | 3.8760 | 4.5484 | 4.2684 | exact |
| 26 | `pdfjs_arabiccidtruetype` | 0 | 1024 | 7 | 3.0415 | 2.9497/3.0620/4.6756 | +0.7% | 0.9131 | 0.7841 | 0.9404 | 4.8829 | 1.5162 | 1.3141 | exact |
| 27 | `image_rgb8_jpg` | 0 | 1024 | 7 | 2.2262 | 2.1620/2.2687/3.5982 | +1.9% | 0.9710 | 0.8277 | 0.8778 | 7.0252 | 2.9800 | 2.5920 | exact |
| 28 | `image_cmyk_icc_jpg` | 0 | 1024 | 7 | 5.1022 | 4.0370/4.5070/5.5372 | -11.7% | 1.2796 | 0.9051 | 0.5528 | 37.6903 | 9.4513 | 7.6011 | diff |
| 29 | `pdfjs_cmykjpeg` | 0 | 1024 | 7 | 3.8542 | 2.2315/2.4548/6.7161 | -36.3% | 1.1286 | 0.8219 | 0.6453 | 7.1100 | 2.3037 | 1.6528 | diff |
| 30 | `stream_jpx_5` | 0 | 1024 | 7 | 52.8032 | 33.3555/44.3308/65.0283 | -16.0% | 1.0115 | 0.8353 | 0.8165 | 39.9428 | 0.8965 | 0.7709 | diff |
| 31 | `stream_jpx_1` | 2 | 1024 | 94 | 11.4488 | 8.8413/10.7426/22.0505 | -6.2% | 1.0005 | 0.9423 | 0.9413 | 11.8341 | 1.0495 | 0.9885 | exact |
| 32 | `image_ccit_3` | 0 | 1024 | 31 | 6.7077 | 6.1330/7.1210/12.0915 | +6.2% | 0.9683 | 0.8859 | 0.9449 | 7.6569 | 1.0570 | 0.9805 | exact |
| 33 | `pdfjs_ccitt_EndOfBlock_false` | 0 | 1024 | 7 | 1.3785 | 1.2902/1.3665/1.7369 | -0.9% | 1.1271 | 0.9132 | 0.7189 | 2.0025 | 1.5994 | 1.3125 | exact |
| 34 | `image_jbig2_crash` | 0 | 1024 | 7 | 10.3148 | 9.4810/9.9730/11.6604 | -3.3% | 1.0260 | 0.9597 | 0.9116 | 14.4422 | 1.4444 | 1.3362 | exact |
| 35 | `image_jbig2_2` | 0 | 1024 | 31 | 25.4100 | 19.9195/25.5530/46.8006 | +0.6% | 1.0260 | 0.9324 | 0.8858 | 31.2251 | 1.1435 | 1.0297 | exact |
| 36 | `mask_luminosity` | 0 | 1024 | 7 | 5.1867 | 3.2940/4.5278/8.9533 | -12.7% | 1.1542 | 0.7202 | 0.5406 | 16.7358 | 3.3288 | 2.5193 | exact |
| 37 | `resvg_masking_mask_with_image` | 0 | 1024 | 7 | 3.2670 | 2.8540/3.1778/7.6412 | -2.7% | 0.9242 | 0.6735 | 0.7886 | 11.3261 | 3.9673 | 3.4694 | exact |
| 38 | `image_rgba8_icc` | 0 | 1024 | 7 | 5.3338 | 3.9575/6.8705/12.8180 | +28.8% | 0.8227 | 0.6372 | 0.9415 | 14.2091 | 2.0061 | 1.3276 | exact |
| 39 | `pdfjs_alphatrans` | 0 | 1024 | 7 | 3.0005 | 2.5745/3.5240/5.6632 | +17.4% | 0.8904 | 0.6940 | 0.8753 | 6.9659 | 1.8191 | 1.5658 | exact |
| 40 | `pattern_shading_type2_many` | 0 | 1024 | 31 | 21.5203 | 14.0375/20.2712/43.6819 | -5.8% | 1.0140 | 0.9219 | 0.8965 | 27.7326 | 1.1727 | 1.0512 | exact |
| 41 | `pattern_shading_type6_2` | 0 | 1024 | 7 | 786.8808 | 669.5965/766.8615/1153.8279 | -2.5% | 1.0603 | 0.9350 | 0.8317 | 3596.2547 | 4.7717 | 4.3513 | diff |
| 42 | `pattern_tiling_nested` | 0 | 1024 | 94 | 8.4086 | 5.9417/8.2172/14.4910 | -2.3% | 1.0219 | 0.9900 | 0.9480 | 8.0420 | 0.9734 | 0.9383 | exact |
| 43 | `pdfjs_freeculture` | 1 | 1024 | 7 | 5.7148 | 5.4245/5.5545/7.9254 | -2.8% | 1.0344 | 0.9306 | 0.8698 | 8.4792 | 1.5717 | 1.4009 | exact |
| 44 | `corpus_0004641` | 43 | 1024 | 7 | 90.8360 | 73.3323/77.8610/119.8505 | -14.3% | 1.0650 | 0.8509 | 0.7502 | 98.0303 | 1.0331 | 0.8819 | diff |
| 45 | `encrypted_aes_256` | 0 | 1024 | 7 | 1.0733 | 0.9738/1.0960/1.1397 | +2.1% | 1.0009 | 0.9359 | 0.9342 | 5.8235 | 4.9764 | 4.3201 | exact |
| 46 | `xref_invalid_offsets` | 0 | 1024 | 7 | 1.2628 | 1.2060/1.2230/1.3492 | -3.1% | 1.0155 | 0.9729 | 0.9435 | 1.8859 | 1.5517 | 1.4318 | exact |
| 47 | `image_ccit_4` | 0 | 1024 | 31 | 9.3863 | 8.0135/9.5862/18.9602 | +2.1% | 0.9226 | 0.8633 | 1.0143 | 11.5654 | 1.1275 | 1.0536 | exact |
| 48 | `path_as_rect` | 0 | 1024 | 7 | 0.4118 | 0.3743/0.4138/0.5717 | +0.5% | 0.9321 | 0.7602 | 0.8751 | 2.3368 | 5.0853 | 4.0150 | exact |
| 49 | `path_re_current_point` | 0 | 1024 | 7 | 0.5145 | 0.4828/0.5188/0.6368 | +0.8% | 0.9682 | 0.8668 | 0.9247 | 2.4197 | 4.5430 | 4.2403 | diff |
| 50 | `path_rendering_2` | 0 | 1024 | 7 | 0.6172 | 0.5198/0.5940/0.8808 | -3.8% | 1.0014 | 0.8890 | 0.8865 | 1.2552 | 2.1246 | 1.6775 | exact |
| 51 | `path_rendering_4` | 0 | 1024 | 7 | 2.0880 | 1.9387/2.0515/2.7779 | -1.7% | 0.9544 | 0.8605 | 0.9447 | 6.8361 | 3.1129 | 2.4999 | diff |
| 52 | `path_rendering_6` | 0 | 1024 | 7 | 1.4525 | 1.3033/1.3967/1.5577 | -3.8% | 1.0261 | 0.9709 | 0.9222 | 2.0351 | 1.4626 | 1.2965 | diff |
| 53 | `path_rendering_9` | 0 | 1024 | 7 | 0.5835 | 0.4577/0.6355/0.8743 | +8.9% | 0.9202 | 0.7534 | 0.8897 | 2.5843 | 4.2984 | 3.6732 | exact |
| 54 | `path_rendering_11` | 0 | 1024 | 7 | 0.3785 | 0.3330/0.3538/0.4296 | -6.5% | 1.1053 | 0.7019 | 0.5745 | 1.9254 | 5.5365 | 4.2410 | diff |
| 55 | `path_rendering_12` | 0 | 1024 | 7 | 0.1442 | 0.1140/0.1330/0.1583 | -7.8% | 1.0323 | 0.8853 | 0.8308 | 0.2377 | 1.8979 | 1.5174 | diff |
| 56 | `path_rendering_13` | 0 | 1024 | 7 | 0.8127 | 0.7485/0.8782/0.9313 | +8.1% | 0.9812 | 0.8986 | 0.9335 | 3.4595 | 4.1632 | 3.6573 | exact |
| 57 | `path_rendering_14` | 0 | 1024 | 7 | 14.7722 | 12.1350/13.9050/23.1734 | -5.9% | 0.9172 | 0.7508 | 0.8925 | 18.5351 | 1.1111 | 0.7860 | diff |
| 58 | `path_rendering_15` | 0 | 1024 | 7 | 2.9808 | 2.6633/3.1240/3.5281 | +4.8% | 1.0413 | 0.9448 | 0.8714 | 7.2610 | 2.5614 | 2.1794 | diff |
| 59 | `clip_path_evenodd` | 0 | 1024 | 7 | 1.3640 | 1.1705/1.3793/2.4992 | +1.1% | 0.8679 | 0.6961 | 0.9241 | 6.2490 | 4.0738 | 3.2963 | diff |
| 60 | `clip_path_nested` | 0 | 1024 | 7 | 1.4583 | 1.1042/1.2837/2.2322 | -12.0% | 0.9907 | 0.8191 | 0.8345 | 5.9117 | 4.1159 | 3.3685 | diff |
| 61 | `resvg_masking_clipPath_nested_clip_path` | 0 | 1024 | 7 | 1.2985 | 1.2695/1.4150/2.7554 | +9.0% | 0.8198 | 0.6313 | 0.9392 | 4.9553 | 3.0111 | 2.2352 | diff |
| 62 | `xobject_1` | 0 | 1024 | 7 | 0.9430 | 0.8233/1.0873/3.3213 | +15.3% | 0.8053 | 0.4995 | 0.7701 | 1.8404 | 1.6627 | 1.2923 | exact |
| 63 | `font_type1_10` | 1 | 1024 | 31 | 18.9043 | 9.2892/17.1998/36.8017 | -9.0% | 0.9742 | 0.8600 | 0.9061 | 19.1975 | 1.1624 | 1.0197 | exact |
| 64 | `font_type1_cff_5` | 1 | 1024 | 7 | 1.7933 | 1.4075/2.8250/8.5713 | +57.5% | 0.8433 | 0.5143 | 0.7232 | 13.5632 | 3.6183 | 1.9409 | exact |
| 65 | `image_jbig2_2` | 1 | 1024 | 94 | 39.4960 | 20.2945/42.5449/95.3055 | +7.7% | 0.9408 | 0.8710 | 0.9841 | 51.2364 | 1.1010 | 1.0151 | exact |
| 66 | `image_jbig2_2` | 2 | 1024 | 94 | 25.3451 | 18.5265/26.2654/79.2282 | +3.6% | 0.9761 | 0.9312 | 0.9774 | 27.1365 | 0.9674 | 0.9170 | exact |
| 67 | `image_jbig2_2` | 3 | 1024 | 94 | 39.3991 | 21.5538/37.5281/73.2780 | -4.7% | 1.0300 | 0.9622 | 0.9069 | 38.9194 | 1.0441 | 0.9816 | exact |
| 68 | `image_jbig2_2` | 4 | 1024 | 94 | 28.6745 | 18.1990/30.5245/56.9959 | +6.5% | 1.0019 | 0.9386 | 0.9350 | 32.7876 | 1.0746 | 1.0199 | exact |
| 69 | `pdfjs_jbig2_symbol_offset` | 0 | 1024 | 7 | 0.4205 | 0.4080/0.4165/0.5998 | -1.0% | 0.9891 | 0.8767 | 0.8960 | 3.5688 | 8.6364 | 6.9835 | exact |
| 70 | `pdfjs_freeculture` | 0 | 1024 | 7 | 83.5785 | 72.7253/84.9370/146.1801 | +1.6% | 1.0617 | 0.7014 | 0.6223 | 37.5629 | 0.4323 | 0.3416 | diff |
| 71 | `pdfjs_freeculture` | 2 | 1024 | 7 | 2.2885 | 2.2810/3.2330/3.5297 | +41.3% | 0.8468 | 0.7254 | 1.0117 | 8.4794 | 2.4927 | 2.3065 | exact |
| 72 | `pdfjs_freeculture` | 3 | 1024 | 7 | 3.2395 | 3.2673/4.2700/5.6774 | +31.8% | 0.7494 | 0.6501 | 1.1576 | 10.5775 | 2.2330 | 2.0215 | exact |
| 73 | `pdfjs_freeculture` | 4 | 1024 | 7 | 2.5623 | 2.3900/3.2835/6.3943 | +28.1% | 0.7142 | 0.5254 | 1.0300 | 4.9676 | 1.4164 | 1.0180 | exact |
| 74 | `encrypted_rc4_rev2` | 0 | 1024 | 7 | 1.0577 | 0.9453/1.0910/1.8092 | +3.1% | 0.9572 | 0.8822 | 0.9629 | 4.4145 | 4.1226 | 3.2039 | exact |
| 75 | `object_stream_wrong_index` | 0 | 1024 | 7 | 1.0117 | 0.7725/1.0097/1.1183 | -0.2% | 1.0294 | 0.9444 | 0.8913 | 5.4688 | 6.4146 | 4.8783 | exact |
| 76 | `pdfjs_helloworld-bad` | 0 | 1024 | 7 | 1.0203 | 0.9200/1.0420/1.1768 | +2.1% | 1.0941 | 0.9289 | 0.7760 | 6.2011 | 6.4214 | 5.3558 | exact |
| 77 | `cropbox_rotate_2page` | 0 | 1024 | 7 | 0.5793 | 0.4675/0.4940/1.1142 | -14.7% | 1.2186 | 0.7379 | 0.4969 | 2.4770 | 4.7424 | 3.3690 | exact |

## Direct regression checks

When B had a higher median or paired B/A above one in the initial or combined
sample, a separate batch
used one warmup and 21 measured AB/BA pairs. Times are medians in ms.

| Row | A | B | Change | B/A | LB95 |
|---:|---:|---:|---:|---:|---:|
| 5 | 1.7397 | 1.6545 | -4.9% | 0.9591 | 0.9173 |
| 6 | 31.0405 | 31.9380 | +2.9% | 1.0053 | 0.9772 |
| 10 | 0.1668 | 0.1633 | -2.1% | 0.9634 | 0.9209 |
| 12 | 3.4945 | 3.4468 | -1.4% | 0.9790 | 0.9185 |
| 14 | 0.2135 | 0.2288 | +7.1% | 1.0556 | 0.9740 |
| 15 | 0.4820 | 0.4973 | +3.2% | 0.9596 | 0.8963 |
| 18 | 16.5885 | 17.1985 | +3.7% | 0.9777 | 0.8503 |
| 19 | 8.8432 | 8.7290 | -1.3% | 0.9732 | 0.9241 |
| 21 | 1.0628 | 1.0530 | -0.9% | 0.9582 | 0.9007 |
| 22 | 17.7405 | 18.1337 | +2.2% | 1.0306 | 0.9749 |
| 24 | 4.0480 | 4.0765 | +0.7% | 0.9942 | 0.9802 |
| 26 | 3.2822 | 3.2532 | -0.9% | 0.9660 | 0.8801 |
| 27 | 2.2003 | 2.1955 | -0.2% | 0.9713 | 0.9364 |
| 31 | 12.3008 | 11.3735 | -7.5% | 0.9773 | 0.8773 |
| 32 | 6.8085 | 7.3978 | +8.7% | 1.0202 | 0.9273 |
| 35 | 28.5405 | 30.5343 | +7.0% | 1.0929 | 0.9727 |
| 37 | 3.3310 | 4.0023 | +20.2% | 1.0496 | 0.8620 |
| 38 | 9.1940 | 12.9090 | +40.4% | 1.1356 | 0.9646 |
| 39 | 4.3883 | 3.3960 | -22.6% | 0.8342 | 0.6916 |
| 40 | 18.7620 | 18.5072 | -1.4% | 1.0452 | 0.9680 |
| 42 | 9.2500 | 8.7453 | -5.5% | 0.9459 | 0.8786 |
| 45 | 1.0938 | 1.0675 | -2.4% | 0.9953 | 0.9023 |
| 47 | 9.7695 | 9.1905 | -5.9% | 0.9794 | 0.9389 |
| 48 | 0.4482 | 0.4908 | +9.5% | 0.9621 | 0.8057 |
| 49 | 0.5673 | 0.5743 | +1.2% | 1.0282 | 0.9637 |
| 51 | 2.3607 | 2.1648 | -8.3% | 0.9766 | 0.9309 |
| 53 | 0.4923 | 0.5823 | +18.3% | 1.0937 | 1.0058 |
| 56 | 0.8782 | 0.8968 | +2.1% | 1.0040 | 0.8491 |
| 57 | 14.5787 | 15.6013 | +7.0% | 1.0594 | 0.9623 |
| 58 | 3.0305 | 2.9272 | -3.4% | 0.9669 | 0.8765 |
| 59 | 1.2605 | 1.2990 | +3.1% | 1.0205 | 0.9537 |
| 60 | 1.2982 | 1.2985 | +0.0% | 1.0108 | 0.9716 |
| 61 | 1.3140 | 1.3345 | +1.6% | 0.9371 | 0.7741 |
| 62 | 0.9673 | 0.9085 | -6.1% | 0.8609 | 0.6976 |
| 63 | 16.0560 | 14.1760 | -11.7% | 0.9034 | 0.7816 |
| 64 | 1.3762 | 1.3845 | +0.6% | 0.9477 | 0.7759 |
| 65 | 30.5900 | 26.3092 | -14.0% | 0.9560 | 0.8338 |
| 66 | 31.7808 | 31.5325 | -0.8% | 0.9392 | 0.8268 |
| 68 | 25.1253 | 25.1410 | +0.1% | 1.0194 | 0.8994 |
| 69 | 0.4270 | 0.4128 | -3.3% | 1.0455 | 0.8820 |
| 70 | 81.6300 | 82.0020 | +0.5% | 0.9847 | 0.8877 |
| 71 | 2.5040 | 2.4175 | -3.5% | 0.9639 | 0.8649 |
| 72 | 3.4040 | 3.3598 | -1.3% | 0.8888 | 0.7736 |
| 73 | 2.7302 | 2.6665 | -2.3% | 1.0064 | 0.8497 |
| 74 | 1.0790 | 1.0953 | +1.5% | 1.0283 | 0.9164 |
| 76 | 1.0065 | 0.9805 | -2.6% | 0.8926 | 0.7438 |

### Follow-up on slowdown signals

Each row with B/A LB95 above one in a screening or direct batch received
another 105 AB/BA pairs. Direct pooled combines 21 and 105 pairs. All pooled
also includes the AB part of triplets. Bounds are one-sided 95% log-t bounds.
The table retains each screening measurement.

| Row | Batch | Pairs | A ms | B ms | B/A | LB95 | UB95 |
|---:|---|---:|---:|---:|---:|---:|---:|
| 32 | initial | 7 | 6.5488 | 7.0585 | 1.1001 | 1.0204 | 1.1861 |
| 32 | near | 24 | 6.9741 | 7.1668 | 1.0139 | 0.9044 | 1.1366 |
| 32 | direct | 21 | 6.8085 | 7.3978 | 1.0202 | 0.9273 | 1.1223 |
| 32 | independent | 105 | 8.9615 | 8.3253 | 0.9591 | 0.8969 | 1.0256 |
| 32 | direct pooled | 126 | 8.4392 | 8.1788 | 0.9690 | 0.9146 | 1.0267 |
| 32 | all pooled | 157 | 7.8407 | 7.7307 | 0.9813 | 0.9340 | 1.0309 |
| 47 | initial | 7 | 8.4262 | 9.1285 | 0.9839 | 0.8952 | 1.0815 |
| 47 | near | 24 | 9.4024 | 9.9430 | 1.1150 | 1.0280 | 1.2093 |
| 47 | direct | 21 | 9.7695 | 9.1905 | 0.9794 | 0.9389 | 1.0216 |
| 47 | independent | 105 | 13.3880 | 15.8473 | 1.0872 | 0.9861 | 1.1988 |
| 47 | direct pooled | 126 | 11.4439 | 13.4121 | 1.0685 | 0.9847 | 1.1594 |
| 47 | all pooled | 157 | 10.6538 | 11.7073 | 1.0715 | 1.0024 | 1.1453 |
| 47 | additional | 210 | 10.4970 | 10.8616 | 1.0151 | 0.9717 | 1.0604 |
| 47 | direct incl. additional | 336 | 10.9138 | 11.4024 | 1.0348 | 0.9933 | 1.0780 |
| 47 | all incl. additional | 367 | 10.5040 | 11.3383 | 1.0388 | 1.0003 | 1.0789 |
| 53 | initial | 7 | 0.5835 | 0.6355 | 1.0867 | 0.8897 | 1.3273 |
| 53 | direct | 21 | 0.4923 | 0.5823 | 1.0937 | 1.0058 | 1.1892 |
| 53 | independent | 105 | 0.4885 | 0.4763 | 0.8415 | 0.7546 | 0.9383 |
| 53 | direct pooled | 126 | 0.4905 | 0.4894 | 0.8790 | 0.8012 | 0.9644 |
| 53 | all pooled | 133 | 0.4960 | 0.4910 | 0.8889 | 0.8137 | 0.9711 |
| 68 | initial | 7 | 27.4335 | 35.1942 | 1.2908 | 1.0292 | 1.6189 |
| 68 | near | 24 | 31.1300 | 33.2272 | 0.9309 | 0.8049 | 1.0767 |
| 68 | parity | 63 | 28.2918 | 28.0965 | 0.9960 | 0.9220 | 1.0760 |
| 68 | direct | 21 | 25.1253 | 25.1410 | 1.0194 | 0.8994 | 1.1556 |
| 68 | independent | 105 | 26.9498 | 27.2207 | 0.9972 | 0.9468 | 1.0502 |
| 68 | direct pooled | 126 | 26.7479 | 26.8828 | 1.0008 | 0.9545 | 1.0494 |
| 68 | all pooled | 220 | 27.4644 | 27.9620 | 0.9997 | 0.9618 | 1.0390 |
| 71 | initial | 7 | 2.2885 | 3.2330 | 1.1810 | 1.0117 | 1.3785 |
| 71 | direct | 21 | 2.5040 | 2.4175 | 0.9639 | 0.8649 | 1.0742 |
| 71 | independent | 105 | 2.4442 | 2.5460 | 1.0224 | 0.9629 | 1.0855 |
| 71 | direct pooled | 126 | 2.4505 | 2.4629 | 1.0124 | 0.9603 | 1.0672 |
| 71 | all pooled | 133 | 2.4475 | 2.4635 | 1.0206 | 0.9702 | 1.0736 |
| 72 | initial | 7 | 3.2395 | 4.2700 | 1.3343 | 1.1576 | 1.5381 |
| 72 | direct | 21 | 3.4040 | 3.3598 | 0.8888 | 0.7736 | 1.0212 |
| 72 | independent | 105 | 3.8933 | 3.6168 | 0.9518 | 0.8987 | 1.0079 |
| 72 | direct pooled | 126 | 3.6541 | 3.5217 | 0.9410 | 0.8928 | 0.9917 |
| 72 | all pooled | 133 | 3.6048 | 3.5957 | 0.9584 | 0.9105 | 1.0089 |
| 73 | initial | 7 | 2.5623 | 3.2835 | 1.4001 | 1.0300 | 1.9032 |
| 73 | direct | 21 | 2.7302 | 2.6665 | 1.0064 | 0.8497 | 1.1919 |
| 73 | independent | 105 | 2.6138 | 2.5633 | 0.9753 | 0.9088 | 1.0466 |
| 73 | direct pooled | 126 | 2.6159 | 2.5819 | 0.9804 | 0.9192 | 1.0456 |
| 73 | all pooled | 133 | 2.6138 | 2.5820 | 0.9989 | 0.9376 | 1.0643 |

### Exact rows close to parity

The extra batch uses 63 triplets. The combined measurements determine the
win counts above.

| Row | Batch | Rounds | B ms | H ms | H/B | LB95 |
|---:|---|---:|---:|---:|---:|---:|
| 31 | before | 31 | 14.2067 | 13.9078 | 1.0778 | 0.9765 |
| 31 | extra | 63 | 10.2435 | 10.5964 | 1.0359 | 0.9596 |
| 31 | all | 94 | 10.7426 | 11.8341 | 1.0495 | 0.9885 |
| 42 | before | 31 | 9.8473 | 9.7211 | 1.0241 | 0.9510 |
| 42 | extra | 63 | 8.0922 | 7.8044 | 0.9495 | 0.9110 |
| 42 | all | 94 | 8.2172 | 8.0420 | 0.9734 | 0.9383 |
| 65 | before | 31 | 34.8860 | 32.8723 | 1.0509 | 0.8791 |
| 65 | extra | 63 | 49.1535 | 55.7246 | 1.1265 | 1.0331 |
| 65 | all | 94 | 42.5449 | 51.2364 | 1.1010 | 1.0151 |
| 66 | before | 31 | 46.7900 | 46.6911 | 0.8999 | 0.7760 |
| 66 | extra | 63 | 25.2300 | 25.8370 | 1.0024 | 0.9679 |
| 66 | all | 94 | 26.2654 | 27.1365 | 0.9674 | 0.9170 |
| 67 | before | 31 | 35.4922 | 33.1854 | 1.0463 | 0.9300 |
| 67 | extra | 63 | 37.6195 | 39.2055 | 1.0430 | 0.9690 |
| 67 | all | 94 | 37.5281 | 38.9194 | 1.0441 | 0.9816 |
| 68 | before | 31 | 34.2760 | 33.4353 | 1.0364 | 0.9321 |
| 68 | extra | 63 | 28.0965 | 32.7864 | 1.0939 | 1.0307 |
| 68 | all | 94 | 30.5245 | 32.7876 | 1.0746 | 1.0199 |

### Row 47 check

The 105-pair and 126-pair intervals include one. Pooling the triplets as well
gave B/A LB95 1.0024. A separate 210-pair AB/BA batch used the same wall
timings and also recorded child CPU time for the entire invocation, including
startup and output. CPU medians were 69.1395 ms for A
and 68.7520 ms for B (B/A 0.9960, LB95 0.9906,
UB95 1.0015). This diagnostic has a different scope from render time.
All 336 direct wall-time pairs give a lower bound of 0.9933. Including the 31
screening triplets raises it to 1.0003. This marginal signal is sensitive to
which batches are included. Neither the independent direct check nor the
additional batch resolves a slowdown.

## Whole process cross-check

`scripts/bench_compare.py` rotates A, B and H for one warmup and seven measured
rounds per page with matching stdout SHA-256. Each invocation includes startup,
open, five renders and output. Times are in ms per process and ns/op divides
the median by five. Peak resident memory uses decimal MB.

| Row | Engine | Min | Median | p95 | ns/op | RSS MB | A/engine |
|---:|---|---:|---:|---:|---:|---:|---:|
| 4 | A | 12.221 | 14.660 | 27.059 | 2931999 | 4.66 | 1.000 |
| 4 | B | 11.436 | 13.791 | 28.656 | 2758155 | 4.74 | 1.063 |
| 4 | H | 11.114 | 13.009 | 24.511 | 2601809 | 6.79 | 1.127 |
| 7 | A | 78.946 | 82.627 | 98.637 | 16525487 | 7.85 | 1.000 |
| 7 | B | 75.728 | 76.843 | 111.405 | 15368505 | 7.74 | 1.075 |
| 7 | H | 51.912 | 56.950 | 64.319 | 11389979 | 8.32 | 1.451 |
