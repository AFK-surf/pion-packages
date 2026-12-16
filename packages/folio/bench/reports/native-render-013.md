# Native rendering measurements for 0.1.3

[Inputs, geometry and RGBA SHA-256](native-render-012.tsv) are unchanged on all 77 rows.
The CPU was an AMD Ryzen 7 PRO 8845HS on shared Linux x86-64. All timing sessions
used the same advisory lock and logical CPU 12. Both Pion CLIs used release mode
at compiler revision `1c9c44f7`. Times are in ms. Changes compare medians.
All ratios in this report use the geometric mean of paired ratios. LB95 is its
one-sided 95% lower bound from Student's t applied to log ratios
([aa_stats.py](../aa_stats.py)). These are descriptive bounds per row, without
correction for multiple comparisons or adaptive sample sizes.

## Direct check of four previous signals

Each pair compares `d96a4c17` (A) with `bc3160e4` (B), alternating AB and BA.
One warmup preceded 21 retained pairs. Every output matched the reference Pion
line, including dimensions, status and pixel digest. Here a ratio above one
means B took longer. No row met both the 2% slowdown and LB95 > 1 criteria.
The intervals do not establish equivalence.
[Raw pairs including warmup, geometry and pixel digests](native-render-013-regression.json.gz)
record all five intervals in nanoseconds and the full stdout line for each engine.

| # | Scene | Page | px | A median | B median | Change | B/A | LB95 | UB95 |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 2 | `vector_paths` | 0 | 1024 | 1.079 | 1.147 | +6.3% | 1.024 | 0.940 | 1.115 |
| 12 | `page_rotation_90` | 0 | 4096 | 3.578 | 3.598 | +0.6% | 0.984 | 0.878 | 1.102 |
| 27 | `image_rgb8_jpg` | 0 | 1024 | 3.555 | 2.314 | -34.9% | 0.751 | 0.670 | 0.842 |
| 64 | `font_type1_cff_5` | 1 | 1024 | 1.496 | 1.497 | +0.1% | 0.967 | 0.860 | 1.087 |

## Hot paths

CPU sampling with glibc profil on the baseline identified different costs on
the two 256 px pages. The content parser accounted for 59/295 samples (20.0%)
on path_rendering_16. On integration_coat_of_arms the parser and cubic offset
error evaluation each took 43/305 (14.1%). The runtime line kernel accounted
for 54/231 cold samples (23.4%), 34/202 affine (16.8%) and 170/425 long (40.0%).
Sampling excludes addresses outside the executable and is separate from timing.

Single-row segments now use their own endpoints for tiling. Runs of straight
segments reserve once. Cubic flattening shares validated scratch spans across
quadratics, and the offset calculation shares polynomial factors. Intersection
can handle two single strips directly. The content parser, runtime SIMD kernel
and existing frame reuse policy are unchanged.

## Sparse strip

Each sample contains 400 frames including setup and output hashing.
`bench_compare.py` rotates implementation order, with two warmups per batch.
The three changing or long workloads have 21 + 42 measured rounds. Others
have 21. The benchmark verifies stdout SHA-256 on every invocation. The curved
stroke differs from native Vello, so only Pion timings are compared there.
A is `bc3160e4`, B is 0.1.3, V is Vello CPU 0.3.0. Times show min/median/p95.
RSS is the maximum in MB across batches. Ratios above one favor B.

| Mode | A ms | B ms | Change | A/B | LB95 | V ms | V/B | LB95 | B ns/op | B RSS MB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| cold | 104.297/110.960/150.542 | 103.228/111.972/139.225 | +0.9% | 1.007 | 0.983 | 56.492/62.181/88.608 | 0.560 | 0.546 | 4373.9 | 3.00 |
| affine | 128.260/143.707/253.699 | 119.430/134.576/193.806 | -6.4% | 1.104 | 1.052 | 68.552/73.540/158.152 | 0.587 | 0.562 | 5256.9 | 4.73 |
| long | 202.332/237.812/348.380 | 181.622/217.708/365.176 | -8.5% | 1.079 | 1.042 | 121.424/134.632/199.267 | 0.625 | 0.599 | 544269.2 | 3.51 |
| fill | 32.612/35.491/43.854 | 32.538/35.258/38.287 | -0.7% | 1.033 | 0.985 | 68.761/73.442/78.390 | 2.094 | 2.045 | 1377.3 | 2.99 |
| stroke | 42.561/46.639/54.572 | 42.221/46.925/55.159 | +0.6% | 0.992 | 0.924 | 76.292/84.848/105.577 | 1.791 | 1.665 | 1833.0 | 3.13 |
| clip | 60.740/68.689/117.397 | 60.452/75.171/101.291 | +9.4% | 1.014 | 0.960 | 91.914/110.765/156.067 | 1.495 | 1.404 | 2936.4 | 3.10 |
| raster | 18.198/21.817/25.857 | 17.645/19.177/24.263 | -12.1% | 1.080 | 1.027 | 31.041/35.298/41.046 | 1.803 | 1.692 | 47941.5 | 2.92 |
| stroke-curves | 38.326/43.351/56.203 | 37.187/41.458/52.100 | -4.4% | 1.034 | 0.974 | — | — | — | 1619.4 | 3.01 |
| alias | 33.463/38.572/53.716 | 33.004/38.214/48.626 | -0.9% | 1.049 | 0.983 | 70.771/81.338/91.075 | 2.119 | 2.031 | 1492.7 | 4.83 |
| blend | 84.744/95.463/120.649 | 85.813/92.709/119.507 | -2.9% | 0.995 | 0.945 | 128.108/139.311/173.859 | 1.487 | 1.416 | 1810.7 | 3.24 |

## Folio

A is `bc3160e4`, B is 0.1.3, H is the native Hayro oracle (O3).
The CLI receives `--px N --pages P --timing --repeat 5` and a verified PDF.
Each sample averages render intervals 1–4. Open, first render, host copy and
hashing are excluded. Order alternates ABH/HBA. Every batch has one warmup.
Rows 4 and 7 use 31 + 32 measured rounds. Other rows use seven, extended by
24 when the first B/A lower bound exceeds one or an exact H/B median ratio
falls below 1.15. Each run checks the entire output line against its engine's
reference. Only exact rows count toward parity. Ratios above one favor B.

By median time, A wins 52/54 (96.3%) and B wins 52/54 (96.3%) exact rows. B has H/B LB95 > 1 on 45/54 (83.3%). Among 23 differing outputs B is faster on 18/23 (78.3%), for diagnosis only.

| # | Scene | Page | px | Rounds | A median | B min/median/p95 | Change | A/B | LB95 | B/A LB95 | H median | H/B | LB95 | Pixels |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| 1 | `vector_paths` | 0 | 256 | 7 | 0.276 | 0.259/0.298/0.325 | +7.9% | 1.162 | 0.757 | 0.561 | 0.369 | 1.546 | 1.061 | exact |
| 2 | `vector_paths` | 0 | 1024 | 7 | 1.141 | 1.018/1.062/1.163 | -6.9% | 1.056 | 0.993 | 0.891 | 1.923 | 1.765 | 1.623 | diff |
| 3 | `vector_paths` | 0 | 4096 | 7 | 17.901 | 7.270/15.809/18.269 | -11.7% | 1.377 | 0.954 | 0.503 | 15.177 | 1.172 | 0.986 | diff |
| 4 | `path_rendering_16` | 0 | 256 | 63 | 1.149 | 0.713/1.131/2.037 | -1.6% | 1.090 | 1.012 | 0.852 | 0.801 | 0.704 | 0.660 | exact |
| 5 | `path_rendering_16` | 0 | 1024 | 7 | 2.026 | 1.913/1.933/2.198 | -4.6% | 1.044 | 0.964 | 0.884 | 5.303 | 2.580 | 2.376 | exact |
| 6 | `path_rendering_16` | 0 | 4096 | 7 | 37.955 | 20.446/37.110/45.622 | -2.2% | 1.065 | 0.699 | 0.616 | 112.204 | 3.421 | 2.867 | exact |
| 7 | `integration_coat_of_arms` | 0 | 256 | 63 | 14.077 | 12.330/13.649/20.006 | -3.0% | 1.040 | 1.007 | 0.931 | 8.666 | 0.630 | 0.608 | exact |
| 8 | `integration_coat_of_arms` | 0 | 1024 | 7 | 26.434 | 20.739/27.604/42.443 | +4.4% | 0.896 | 0.714 | 0.889 | 19.074 | 0.658 | 0.558 | diff |
| 9 | `integration_coat_of_arms` | 0 | 4096 | 7 | 97.959 | 86.022/101.506/133.639 | +3.6% | 0.944 | 0.845 | 0.948 | 136.530 | 1.379 | 1.090 | diff |
| 10 | `page_rotation_90` | 0 | 256 | 7 | 0.189 | 0.171/0.200/0.238 | +6.0% | 0.961 | 0.826 | 0.894 | 0.277 | 1.401 | 1.246 | exact |
| 11 | `page_rotation_90` | 0 | 1024 | 7 | 0.821 | 0.783/0.829/0.966 | +1.0% | 0.953 | 0.880 | 0.968 | 3.498 | 4.063 | 3.752 | diff |
| 12 | `page_rotation_90` | 0 | 4096 | 7 | 3.773 | 3.007/3.714/10.364 | -1.6% | 0.871 | 0.618 | 0.814 | 17.220 | 4.859 | 2.992 | exact |
| 13 | `cropbox_rotate_2page` | 1 | 256 | 7 | 0.044 | 0.035/0.048/0.221 | +6.7% | 1.153 | 0.635 | 0.478 | 0.098 | 1.514 | 0.916 | exact |
| 14 | `cropbox_rotate_2page` | 1 | 1024 | 7 | 0.288 | 0.235/0.305/0.356 | +6.1% | 0.906 | 0.751 | 0.916 | 2.424 | 8.690 | 7.526 | exact |
| 15 | `cropbox_rotate_2page` | 1 | 4096 | 7 | 0.525 | 0.400/0.547/0.786 | +4.2% | 0.943 | 0.827 | 0.930 | 4.469 | 7.924 | 7.110 | exact |
| 16 | `text_standard14` | 0 | 1024 | 7 | 5.824 | 4.638/5.002/6.611 | -14.1% | 1.090 | 0.926 | 0.779 | 8.894 | 1.874 | 1.385 | exact |
| 17 | `font_type1_10` | 0 | 1024 | 7 | 11.502 | 10.605/11.975/21.992 | +4.1% | 1.030 | 0.789 | 0.744 | 15.867 | 1.376 | 1.134 | exact |
| 18 | `fonts_type1_latex` | 0 | 1024 | 31 | 15.393 | 13.941/17.549/26.209 | +14.0% | 0.961 | 0.868 | 0.938 | 19.291 | 1.076 | 0.996 | exact |
| 19 | `font_truetype_7` | 1 | 1024 | 7 | 9.221 | 8.290/9.203/11.782 | -0.2% | 0.951 | 0.859 | 0.950 | 12.218 | 1.307 | 1.213 | exact |
| 20 | `font_type1_cff_5` | 0 | 1024 | 7 | 4.601 | 4.429/5.626/9.308 | +22.3% | 0.839 | 0.699 | 0.992 | 9.760 | 1.515 | 1.131 | exact |
| 21 | `pdfjs_cid_cff` | 0 | 1024 | 7 | 1.166 | 1.052/1.171/1.453 | +0.4% | 0.982 | 0.877 | 0.909 | 3.840 | 3.272 | 2.880 | exact |
| 22 | `font_type3_filled_glyphs` | 0 | 1024 | 7 | 24.307 | 17.107/25.798/37.676 | +6.1% | 0.904 | 0.726 | 0.889 | 20.585 | 0.836 | 0.650 | diff |
| 23 | `pdfjs_simpletype3font` | 0 | 1024 | 7 | 0.458 | 0.372/0.560/0.774 | +22.3% | 0.887 | 0.707 | 0.897 | 4.194 | 7.400 | 6.391 | exact |
| 24 | `font_vertical` | 0 | 1024 | 7 | 4.168 | 3.815/4.266/4.468 | +2.3% | 1.047 | 0.938 | 0.856 | 6.810 | 1.623 | 1.586 | diff |
| 25 | `font_cid_2` | 0 | 1024 | 7 | 0.994 | 0.763/0.863/1.080 | -13.2% | 1.255 | 0.928 | 0.589 | 4.719 | 5.351 | 4.164 | exact |
| 26 | `pdfjs_arabiccidtruetype` | 0 | 1024 | 7 | 3.341 | 2.878/3.265/3.898 | -2.3% | 1.043 | 0.875 | 0.803 | 8.900 | 2.601 | 1.999 | exact |
| 27 | `image_rgb8_jpg` | 0 | 1024 | 7 | 2.550 | 2.282/2.433/10.879 | -4.6% | 0.715 | 0.428 | 0.838 | 8.617 | 2.376 | 1.519 | exact |
| 28 | `image_cmyk_icc_jpg` | 0 | 1024 | 7 | 4.534 | 3.879/4.341/7.079 | -4.3% | 0.958 | 0.803 | 0.876 | 32.317 | 6.365 | 5.024 | diff |
| 29 | `pdfjs_cmykjpeg` | 0 | 1024 | 7 | 2.438 | 2.285/2.443/4.088 | +0.2% | 0.922 | 0.763 | 0.898 | 4.132 | 1.547 | 1.361 | diff |
| 30 | `stream_jpx_5` | 0 | 1024 | 7 | 27.693 | 27.384/27.810/32.350 | +0.4% | 0.966 | 0.916 | 0.982 | 31.743 | 1.089 | 1.043 | diff |
| 31 | `stream_jpx_1` | 2 | 1024 | 31 | 11.411 | 9.075/11.262/21.573 | -1.3% | 0.980 | 0.892 | 0.929 | 14.324 | 1.138 | 1.020 | exact |
| 32 | `image_ccit_3` | 0 | 1024 | 31 | 8.089 | 6.328/6.897/14.663 | -14.7% | 1.030 | 0.939 | 0.886 | 8.270 | 1.112 | 0.999 | exact |
| 33 | `pdfjs_ccitt_EndOfBlock_false` | 0 | 1024 | 7 | 1.453 | 1.373/1.458/1.651 | +0.3% | 1.028 | 0.896 | 0.848 | 2.006 | 1.469 | 1.198 | exact |
| 34 | `image_jbig2_crash` | 0 | 1024 | 7 | 9.751 | 9.993/10.294/10.894 | +5.6% | 0.972 | 0.936 | 0.990 | 14.399 | 1.513 | 1.300 | exact |
| 35 | `image_jbig2_2` | 0 | 1024 | 7 | 22.678 | 19.871/20.988/31.294 | -7.5% | 1.096 | 0.910 | 0.757 | 25.730 | 1.169 | 0.934 | exact |
| 36 | `mask_luminosity` | 0 | 1024 | 7 | 3.076 | 2.921/3.103/3.752 | +0.9% | 1.000 | 0.900 | 0.900 | 10.056 | 3.109 | 2.754 | exact |
| 37 | `resvg_masking_mask_with_image` | 0 | 1024 | 7 | 3.112 | 2.776/2.925/4.709 | -6.0% | 1.001 | 0.810 | 0.808 | 7.221 | 2.228 | 1.872 | exact |
| 38 | `image_rgba8_icc` | 0 | 1024 | 7 | 4.107 | 3.814/4.117/6.314 | +0.2% | 0.994 | 0.917 | 0.928 | 6.569 | 1.471 | 1.273 | exact |
| 39 | `pdfjs_alphatrans` | 0 | 1024 | 7 | 2.424 | 2.401/2.489/3.277 | +2.7% | 1.106 | 0.857 | 0.700 | 4.080 | 1.695 | 1.523 | exact |
| 40 | `pattern_shading_type2_many` | 0 | 1024 | 31 | 15.911 | 13.925/16.387/25.117 | +3.0% | 0.982 | 0.920 | 0.955 | 16.869 | 1.048 | 0.993 | exact |
| 41 | `pattern_shading_type6_2` | 0 | 1024 | 7 | 753.718 | 560.913/715.152/1024.817 | -5.1% | 1.021 | 0.886 | 0.850 | 2119.632 | 3.229 | 2.917 | diff |
| 42 | `pattern_tiling_nested` | 0 | 1024 | 31 | 8.609 | 7.262/8.555/20.646 | -0.6% | 0.953 | 0.886 | 0.976 | 9.243 | 0.927 | 0.831 | exact |
| 43 | `pdfjs_freeculture` | 1 | 1024 | 31 | 5.684 | 5.097/5.470/7.024 | -3.8% | 1.058 | 1.029 | 0.919 | 8.474 | 1.515 | 1.462 | exact |
| 44 | `corpus_0004641` | 43 | 1024 | 7 | 63.407 | 42.871/54.765/68.971 | -13.6% | 1.036 | 0.939 | 0.875 | 59.626 | 1.023 | 0.949 | diff |
| 45 | `encrypted_aes_256` | 0 | 1024 | 7 | 0.756 | 0.660/0.878/0.948 | +16.2% | 0.958 | 0.822 | 0.896 | 3.358 | 4.421 | 3.749 | exact |
| 46 | `xref_invalid_offsets` | 0 | 1024 | 31 | 1.191 | 0.855/1.175/1.256 | -1.3% | 1.029 | 0.977 | 0.923 | 1.793 | 1.606 | 1.515 | exact |
| 47 | `image_ccit_4` | 0 | 1024 | 7 | 7.576 | 6.031/7.156/12.291 | -5.5% | 0.946 | 0.805 | 0.899 | 9.292 | 1.205 | 1.025 | exact |
| 48 | `path_as_rect` | 0 | 1024 | 7 | 0.258 | 0.221/0.278/0.352 | +7.9% | 0.983 | 0.844 | 0.873 | 2.019 | 7.056 | 6.222 | exact |
| 49 | `path_re_current_point` | 0 | 1024 | 7 | 0.553 | 0.455/0.539/0.687 | -2.7% | 1.019 | 0.937 | 0.902 | 2.412 | 4.397 | 3.973 | diff |
| 50 | `path_rendering_2` | 0 | 1024 | 7 | 0.580 | 0.535/0.588/0.650 | +1.5% | 1.033 | 0.954 | 0.893 | 1.061 | 1.828 | 1.702 | exact |
| 51 | `path_rendering_4` | 0 | 1024 | 7 | 1.871 | 1.702/1.885/2.456 | +0.7% | 0.961 | 0.878 | 0.950 | 5.982 | 2.875 | 2.513 | diff |
| 52 | `path_rendering_6` | 0 | 1024 | 7 | 1.283 | 1.233/1.313/1.399 | +2.3% | 1.010 | 0.909 | 0.891 | 1.489 | 1.153 | 1.053 | diff |
| 53 | `path_rendering_9` | 0 | 1024 | 7 | 0.468 | 0.398/0.482/0.542 | +3.0% | 1.035 | 0.941 | 0.878 | 2.166 | 4.473 | 4.105 | exact |
| 54 | `path_rendering_11` | 0 | 1024 | 7 | 0.293 | 0.262/0.294/0.328 | +0.3% | 1.018 | 0.937 | 0.905 | 1.430 | 4.845 | 4.578 | diff |
| 55 | `path_rendering_12` | 0 | 1024 | 7 | 0.128 | 0.114/0.129/0.171 | +1.0% | 1.028 | 0.832 | 0.788 | 0.203 | 1.530 | 1.291 | diff |
| 56 | `path_rendering_13` | 0 | 1024 | 7 | 0.692 | 0.454/0.755/0.792 | +9.1% | 0.983 | 0.871 | 0.902 | 2.714 | 3.628 | 3.092 | exact |
| 57 | `path_rendering_14` | 0 | 1024 | 31 | 11.741 | 7.373/11.796/14.481 | +0.5% | 0.977 | 0.940 | 0.984 | 10.670 | 0.953 | 0.877 | diff |
| 58 | `path_rendering_15` | 0 | 1024 | 7 | 2.087 | 1.766/2.067/2.576 | -0.9% | 1.037 | 0.972 | 0.904 | 3.875 | 1.839 | 1.737 | diff |
| 59 | `clip_path_evenodd` | 0 | 1024 | 7 | 0.812 | 0.776/0.979/2.485 | +20.6% | 0.823 | 0.562 | 0.829 | 4.483 | 3.934 | 2.942 | diff |
| 60 | `clip_path_nested` | 0 | 1024 | 7 | 0.964 | 0.807/1.004/1.188 | +4.1% | 0.971 | 0.826 | 0.876 | 3.459 | 3.383 | 3.023 | diff |
| 61 | `resvg_masking_clipPath_nested_clip_path` | 0 | 1024 | 7 | 1.158 | 1.081/1.125/1.322 | -2.8% | 1.010 | 0.889 | 0.871 | 5.367 | 4.415 | 4.157 | diff |
| 62 | `xobject_1` | 0 | 1024 | 31 | 0.868 | 0.607/0.885/1.364 | +2.0% | 0.966 | 0.878 | 0.940 | 1.324 | 1.470 | 1.365 | exact |
| 63 | `font_type1_10` | 1 | 1024 | 7 | 8.812 | 8.174/9.365/12.148 | +6.3% | 1.015 | 0.909 | 0.882 | 10.999 | 1.139 | 1.025 | exact |
| 64 | `font_type1_cff_5` | 1 | 1024 | 7 | 1.275 | 1.204/1.250/2.275 | -2.0% | 0.877 | 0.704 | 0.916 | 4.142 | 3.370 | 3.135 | exact |
| 65 | `image_jbig2_2` | 1 | 1024 | 7 | 25.897 | 14.623/21.335/29.826 | -17.6% | 1.120 | 0.921 | 0.735 | 28.163 | 1.180 | 0.992 | exact |
| 66 | `image_jbig2_2` | 2 | 1024 | 7 | 21.020 | 19.750/21.931/23.392 | +4.3% | 1.010 | 0.954 | 0.935 | 27.527 | 1.373 | 1.147 | exact |
| 67 | `image_jbig2_2` | 3 | 1024 | 31 | 23.502 | 18.044/22.575/29.398 | -3.9% | 0.997 | 0.957 | 0.962 | 25.503 | 1.119 | 1.070 | exact |
| 68 | `image_jbig2_2` | 4 | 1024 | 31 | 21.016 | 16.226/21.264/25.685 | +1.2% | 0.984 | 0.941 | 0.972 | 23.600 | 1.106 | 1.076 | exact |
| 69 | `pdfjs_jbig2_symbol_offset` | 0 | 1024 | 7 | 0.390 | 0.308/0.358/0.389 | -8.2% | 1.061 | 0.963 | 0.857 | 2.522 | 7.544 | 6.728 | exact |
| 70 | `pdfjs_freeculture` | 0 | 1024 | 7 | 57.489 | 40.772/60.765/66.309 | +5.7% | 0.959 | 0.897 | 0.975 | 23.957 | 0.415 | 0.325 | diff |
| 71 | `pdfjs_freeculture` | 2 | 1024 | 7 | 2.457 | 2.291/2.498/2.767 | +1.6% | 0.984 | 0.934 | 0.964 | 4.714 | 1.802 | 1.628 | exact |
| 72 | `pdfjs_freeculture` | 3 | 1024 | 7 | 3.408 | 3.415/3.577/3.856 | +5.0% | 0.950 | 0.901 | 0.999 | 5.138 | 1.404 | 1.317 | exact |
| 73 | `pdfjs_freeculture` | 4 | 1024 | 7 | 2.556 | 2.545/2.618/2.757 | +2.4% | 1.123 | 0.921 | 0.730 | 4.764 | 1.910 | 1.640 | exact |
| 74 | `encrypted_rc4_rev2` | 0 | 1024 | 7 | 1.058 | 1.019/1.033/1.127 | -2.4% | 1.014 | 0.969 | 0.943 | 3.410 | 3.283 | 3.071 | exact |
| 75 | `object_stream_wrong_index` | 0 | 1024 | 7 | 0.947 | 0.920/0.950/1.016 | +0.4% | 0.997 | 0.959 | 0.965 | 3.230 | 3.346 | 2.909 | exact |
| 76 | `pdfjs_helloworld-bad` | 0 | 1024 | 7 | 0.847 | 0.802/0.850/0.914 | +0.3% | 0.977 | 0.940 | 0.985 | 3.442 | 4.007 | 3.891 | exact |
| 77 | `cropbox_rotate_2page` | 0 | 1024 | 7 | 0.556 | 0.527/0.558/0.583 | +0.4% | 0.971 | 0.930 | 0.988 | 2.703 | 4.867 | 4.724 | exact |
