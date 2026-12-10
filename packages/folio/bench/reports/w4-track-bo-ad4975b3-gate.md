# Folio Wave 4 Track BO gate

Measured `AFK-surf/pion-packages@ad4975b38424453ea518933b7f8a5928d0d2c4d9` including [#197](https://github.com/AFK-surf/pion-packages/pull/197), [#202](https://github.com/AFK-surf/pion-packages/pull/202), [#205](https://github.com/AFK-surf/pion-packages/pull/205), and [#203](https://github.com/AFK-surf/pion-packages/pull/203). The Pion pin is `5b57c979bbd0374030ba2ed26d90630dcdf38d3a`. Corpus snapshots match [Track BI](./w4-pion-rev-5b57c979-gate.md) at Hayro `3f3825c3e50bb41ed6ec6c3f4b6007978bd13def`.

## Official Wasm worker

Built independently on Linux x86_64 and macOS arm64 with `sh packages/folio/worker/build.sh`, Binaryen version 125, `-Oz --skip-pass=memory-packing`. The optimized output SHA-256 is `0cdbb8ebecc102795a4beaaff984e0a137c331ff0e9a5f5ac968583f12bd5ef0` on both. The locked Rust CI worker SHA-256 is `2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80`.

| Metric | Track BO | Track BI | Locked Rust | BO vs BI | BO / Rust |
|---|---|---|---|---|---|
| Raw official worker (B) | 2,070,421 | 2,056,506 | 3,101,793 | +13,915 B (+0.68%) | 66.75% |
| GNU gzip 1.13 -9nc (B) | 1,053,269 | 1,048,116 | 1,489,246 | +5,153 B (+0.49%) | 70.72% |
| Brotli 1.2.1 -11 (B) | 913,555 | 911,080 | 1,243,890 | +2,475 B (+0.27%) | 73.44% |
| Code section (B) | 1,045,878 | 1,032,045 | 1,916,695 | +13,833 B (+1.34%) | 54.57% |
| Data section (B) | 1,019,697 | 1,019,610 | 1,178,033 | +87 B (+0.01%) | 86.56% |
| Defined functions | 1,536 | 1,528 | 4,084 | +8 (+0.52%) | 37.61% |
| Active segments | 103 | 103 | 1,451 | +0 (+0.00%) | 7.10% |

The optimized worker passes `test_abi.mjs`. Disassembly detects zero FMA instructions in Linux x86_64 and macOS arm64 `folio-cli` and zero relaxed fused multiply-add/subtract instructions in Wasm. The raw Pion worker before Binaryen is 2,530,650 B and byte-identical across both hosts (SHA-256 `6adc51deeabe80d19ff99a333c45ae882247d41898f4342d1e913940e0c3a19b`). Checked export signatures are `prepare(i32) -> i32`, `abi_version() -> i32`, `invoke() -> i32`, and `output_ptr() -> i32`, plus the exported `memory`. The structure receipt also records the runtime exports.

The following assertion applies to the official `build.sh` output. The function length includes its three-byte Code-section length field. Repository CI uses `PION_NO_WASM_OPT=1`, so this check used the optimized artifact from both independent builds.

```sh
jq -e '.functions == 1536 and .invoke.body_bytes_including_size_leb == 17878
       and .exports.invoke == [[],["i32"]] and .exports.prepare == [["i32"],["i32"]]
       and .exports.abi_version == [[],["i32"]] and .exports.output_ptr == [[],["i32"]]
       and .exports.memory == "memory" and .imports == 0 and .fma == 0' structure.json
```

## Correctness

The 201 manifest entries use the Wasm golden at all three Folio targets (198 rendered entries and three expected decryption errors).

| Comparison | Differences |
|---|---|
| Manifest Linux Native / macOS Native / Wasm vs golden | 0 / 201 each |
| Custom Folio Linux vs macOS Native | 0 / 638 |
| Custom Folio Wasm vs either Native (supported or expected errors) | 0 / 628 |
| Custom Folio Wasm vs locked Rust Wasm (supported or expected errors) | 0 / 628 |
| Custom Folio vs Rust Linux Native, supported | 114 / 616 |
| Custom Folio vs Rust macOS Native, supported | 115 / 616 |

The remaining ten Custom cells are five expected partial documents at two resolutions. The Folio Native CLIs return best-effort output. The Folio ABI v1 worker reports the expected `error:other` status; it has no partial frame. Rendering those same ten inputs succeeds in the Rust worker.

## Native -O3

Linux primary result ran on one pinned x86_64 vCPU in an isolated VM (load1 0.47–0.95). The Rust sum over 46 cells was 2,893.78 ms vs 6,716.17 ms in Track BI (0.43× per-cell absolute geomean). This VM and Track BI's Linux host are different x86_64 CPU environments. This run does not establish whether Folio on main became faster or slower than Track BI on Linux.

Each engine rendered five times per process. One warmup round preceded five measured rounds. Order alternated AB/BA. The point estimate is the geometric mean of five paired ratios of the within-round median of iterations 1–4. An overall slice contributes one geometric mean per round, with a two-sided 95% Student t interval on the log ratios. The interval reflects variation between rounds. It does not capture sensitivity to the iteration window. In the isolated Linux data, 93/940 Rust render samples exceeded twice their own process’s fastest measured iteration, versus 0/940 Folio samples. Exact 34 uses the fixed Track BI slice. Both architectures reproduced 34 byte-identical cells.

Absolute milliseconds use the mean of five round medians for Linux and both CCIT4 +1 entries, and the median of five round medians for the Mac 46. Recomputing Track BI §6 from the four archives reproduced all 188 published absolute values at their displayed precision.

The larger ratio divided by the smaller exceeds 1.20 in 14/46 Linux cells when compared with Track BI. In `corpus_0004641` Rust takes roughly 60 ms at warm iteration 1 and roughly 30 ms for iterations 2–4 in this VM.

| Target | Slice | Folio / Rust (95% CI) | Faster | Folio / Rust (ms) | Cold0 |
|---|---|---|---|---|---|
| Linux x86_64 (isolated) | All 46 | 0.8280× [0.8122, 0.8442] | 33/46 | 1,462.94 / 2,893.78 | 0.6874× |
| Linux x86_64 (isolated) | Track BI Exact 34 | 0.7659× [0.7473, 0.7849] | 27/34 | 366.33 / 514.27 | 0.6814× |
| Linux x86_64 (isolated) | CCIT4 +1 | 2.7061× [2.6284, 2.7860] | 0/1 | 18.333 / 6.773 | 0.7826× |

### M5 Max under load

Both runs were collected on a busy shared host. In the second run, process CPU/wall ratios ranged from 0.66–0.87 for Folio and 0.55–0.89 for Rust. Relative to Track BI the per-cell absolute runtime geomeans were 2.13× and 2.31×. All 46 per-round ratios trended downward (0.9997, 0.9935, 0.9718, 0.9703, 0.9635). 42/46 cell intervals extend beyond ±10% of their estimate. The reported intervals describe these samples under load. M5 Max parity remains unconfirmed.

### Appendix — shared Ryzen and M5 Max readings

The shared Ryzen ran on one pinned logical CPU (load1 23.07–46.88). Rust absolute render time was 0.28× the Track BI per-cell geomean. These diagnostic samples are unsuitable for a Track BI performance comparison.

| Target | Slice | Folio / Rust (95% CI) | Faster | Folio / Rust (ms) | Cold0 |
|---|---|---|---|---|---|
| Linux x86_64 (shared Ryzen) | All 46 | 0.8201× [0.8054, 0.8351] | 29/46 | 1,145.12 / 2,749.70 | 0.7142× |
| Linux x86_64 (shared Ryzen) | Track BI Exact 34 | 0.7973× [0.7818, 0.8131] | 23/34 | 227.95 / 294.88 | 0.7184× |
| Linux x86_64 (shared Ryzen) | CCIT4 +1 | 1.2751× [1.1191, 1.4528] | 0/1 | 11.008 / 8.754 | 0.8004× |
| Apple M5 Max (load1 13.52–38.40) | All 46 | 0.9797× [0.9602, 0.9995] | 18/46 | 1,232.59 / 2,167.26 | 0.9114× |
| Apple M5 Max (load1 13.52–38.40) | Track BI Exact 34 | 0.9532× [0.9264, 0.9807] | 14/34 | 159.84 / 143.65 | 0.9209× |
| Apple M5 Max (load1 13.52–38.40) | CCIT4 +1 | 0.9929× [0.5880, 1.6764] | 1/1 | 9.951 / 10.395 | 1.0237× |
| Apple M5 Max (load1 86.62–119.87) | All 46 | 1.0401× [0.9142, 1.1834] | 20/46 | 1,844.56 / 3,812.96 | 0.8829× |
| Apple M5 Max (load1 86.62–119.87) | Track BI Exact 34 | 1.0490× [0.9162, 1.2011] | 15/34 | 210.57 / 174.44 | 0.8858× |
| Apple M5 Max (load1 86.62–119.87) | CCIT4 +1 | 1.0031× [0.7967, 1.2631] | 0/1 | 8.099 / 7.933 | 0.8880× |

<details>
<summary>Per-cell native results</summary>


| Target | Cell | Exact output | Folio / Rust (ms) | Folio / Rust (95% CI) | Cold0 |
|---|---|---|---|---|---|
| Linux x86_64 (isolated) | vector_paths p0@256 | yes | 0.235 / 0.481 | 0.4955× [0.3989, 0.6154] | 0.6359× |
| Linux x86_64 (isolated) | path_rendering_16 p0@256 | yes | 0.885 / 0.785 | 1.1272× [1.0909, 1.1647] | 1.1329× |
| Linux x86_64 (isolated) | integration_coat_of_arms p0@256 | yes | 14.261 / 8.044 | 1.7731× [1.7434, 1.8032] | 1.8989× |
| Linux x86_64 (isolated) | page_rotation_90 p0@256 | yes | 0.126 / 0.326 | 0.3862× [0.3602, 0.4141] | 0.6501× |
| Linux x86_64 (isolated) | cropbox_rotate_2page p1@256 | yes | 0.024 / 0.103 | 0.2293× [0.1923, 0.2735] | 0.4885× |
| Linux x86_64 (isolated) | vector_paths p0@1024 | no | 5.156 / 0.596 | 8.5935× [7.2779, 10.1470] | 0.5658× |
| Linux x86_64 (isolated) | path_rendering_16 p0@1024 | yes | 6.522 / 10.310 | 0.6327× [0.6112, 0.6551] | 0.6154× |
| Linux x86_64 (isolated) | integration_coat_of_arms p0@1024 | no | 27.520 / 20.855 | 1.3198× [1.2951, 1.3449] | 1.3933× |
| Linux x86_64 (isolated) | page_rotation_90 p0@1024 | no | 3.855 / 7.510 | 0.5133× [0.4713, 0.5591] | 0.5664× |
| Linux x86_64 (isolated) | cropbox_rotate_2page p1@1024 | yes | 2.527 / 4.506 | 0.5573× [0.4910, 0.6325] | 0.5270× |
| Linux x86_64 (isolated) | vector_paths p0@4096 | no | 40.339 / 24.020 | 1.6773× [1.5561, 1.8080] | 0.4252× |
| Linux x86_64 (isolated) | path_rendering_16 p0@4096 | yes | 73.895 / 181.076 | 0.4079× [0.3783, 0.4398] | 0.4701× |
| Linux x86_64 (isolated) | integration_coat_of_arms p0@4096 | no | 129.428 / 221.980 | 0.5842× [0.5445, 0.6267] | 0.6405× |
| Linux x86_64 (isolated) | page_rotation_90 p0@4096 | yes | 21.667 / 39.885 | 0.5404× [0.4802, 0.6082] | 0.4900× |
| Linux x86_64 (isolated) | cropbox_rotate_2page p1@4096 | yes | 4.938 / 9.509 | 0.5177× [0.4341, 0.6174] | 0.4593× |
| Linux x86_64 (isolated) | text_standard14 p0@1024 | yes | 8.547 / 11.139 | 0.7668× [0.7491, 0.7850] | 0.7460× |
| Linux x86_64 (isolated) | font_type1_10 p0@1024 | yes | 12.194 / 14.932 | 0.8173× [0.7750, 0.8620] | 0.6554× |
| Linux x86_64 (isolated) | fonts_type1_latex p0@1024 | yes | 14.774 / 16.938 | 0.8726× [0.8422, 0.9041] | 0.8006× |
| Linux x86_64 (isolated) | font_truetype_7 p1@1024 | yes | 10.140 / 12.896 | 0.7867× [0.7626, 0.8115] | 0.8835× |
| Linux x86_64 (isolated) | font_type1_cff_5 p0@1024 | yes | 7.947 / 11.360 | 0.6992× [0.6085, 0.8035] | 0.6992× |
| Linux x86_64 (isolated) | pdfjs_cid_cff p0@1024 | yes | 4.956 / 8.886 | 0.5571× [0.5137, 0.6041] | 0.4127× |
| Linux x86_64 (isolated) | font_type3_filled_glyphs p0@1024 | no | 19.342 / 17.152 | 1.1273× [1.0865, 1.1695] | 1.1568× |
| Linux x86_64 (isolated) | pdfjs_simpletype3font p0@1024 | yes | 4.340 / 8.750 | 0.4957× [0.4031, 0.6095] | 0.4803× |
| Linux x86_64 (isolated) | font_vertical p0@1024 | no | 7.694 / 8.391 | 0.9187× [0.8451, 0.9987] | 0.8301× |
| Linux x86_64 (isolated) | font_cid_2 p0@1024 | yes | 4.600 / 6.757 | 0.6805× [0.5698, 0.8126] | 0.5222× |
| Linux x86_64 (isolated) | pdfjs_arabiccidtruetype p0@1024 | yes | 6.222 / 8.983 | 0.6925× [0.6290, 0.7625] | 0.6716× |
| Linux x86_64 (isolated) | image_rgb8_jpg p0@1024 | yes | 7.767 / 13.220 | 0.5840× [0.4914, 0.6940] | 0.5851× |
| Linux x86_64 (isolated) | image_cmyk_icc_jpg p0@1024 | no | 9.385 / 29.984 | 0.3132× [0.3081, 0.3183] | 0.5635× |
| Linux x86_64 (isolated) | pdfjs_cmykjpeg p0@1024 | no | 6.451 / 8.879 | 0.7272× [0.6439, 0.8214] | 0.4794× |
| Linux x86_64 (isolated) | stream_jpx_5 p0@1024 | no | 62.363 / 39.045 | 1.5975× [1.5686, 1.6269] | 1.4351× |
| Linux x86_64 (isolated) | stream_jpx_1 p2@1024 | yes | 11.959 / 12.821 | 0.9331× [0.9066, 0.9603] | 0.9752× |
| Linux x86_64 (isolated) | image_ccit_3 p0@1024 | yes | 13.647 / 4.670 | 2.9211× [2.8213, 3.0244] | 0.7242× |
| Linux x86_64 (isolated) | pdfjs_ccitt_EndOfBlock_false p0@1024 | yes | 4.998 / 0.901 | 5.5242× [4.9251, 6.1962] | 0.5671× |
| Linux x86_64 (isolated) | image_jbig2_crash p0@1024 | yes | 20.442 / 10.290 | 1.9848× [1.8697, 2.1069] | 0.8313× |
| Linux x86_64 (isolated) | image_jbig2_2 p0@1024 | yes | 34.045 / 17.830 | 1.9090× [1.8567, 1.9627] | 0.9690× |
| Linux x86_64 (isolated) | mask_luminosity p0@1024 | yes | 2.064 / 15.147 | 0.1364× [0.1303, 0.1427] | 0.6207× |
| Linux x86_64 (isolated) | resvg_masking_mask_with_image p0@1024 | yes | 13.778 / 9.503 | 1.4525× [1.3237, 1.5939] | 0.6416× |
| Linux x86_64 (isolated) | image_rgba8_icc p0@1024 | yes | 10.745 / 13.274 | 0.8096× [0.7864, 0.8334] | 0.8053× |
| Linux x86_64 (isolated) | pdfjs_alphatrans p0@1024 | yes | 5.832 / 8.393 | 0.6952× [0.6708, 0.7204] | 0.7141× |
| Linux x86_64 (isolated) | pattern_shading_type2_many p0@1024 | yes | 13.912 / 14.251 | 0.9762× [0.9642, 0.9884] | 0.9462× |
| Linux x86_64 (isolated) | pattern_shading_type6_2 p0@1024 | no | 730.000 / 1971.301 | 0.3703× [0.3583, 0.3826] | 0.3723× |
| Linux x86_64 (isolated) | pattern_tiling_nested p0@1024 | yes | 12.111 / 14.183 | 0.8551× [0.8061, 0.9072] | 0.8128× |
| Linux x86_64 (isolated) | pdfjs_freeculture p1@1024 | yes | 10.125 / 13.279 | 0.7623× [0.7190, 0.8082] | 0.7390× |
| Linux x86_64 (isolated) | corpus_0004641 p43@1024 | no | 55.079 / 29.793 | 1.8487× [1.8382, 1.8593] | 0.8873× |
| Linux x86_64 (isolated) | encrypted_aes_256 p0@1024 | yes | 4.540 / 8.495 | 0.5314× [0.4547, 0.6209] | 0.5722× |
| Linux x86_64 (isolated) | xref_invalid_offsets p0@1024 | yes | 1.563 / 2.348 | 0.6650× [0.6258, 0.7066] | 0.6149× |
| Linux x86_64 (isolated) | image_ccit_4 p0@1024 | yes | 18.333 / 6.773 | 2.7061× [2.6284, 2.7860] | 0.7826× |
| Linux x86_64 (shared Ryzen) | vector_paths p0@256 | yes | 0.269 / 0.284 | 0.9394× [0.8165, 1.0807] | 0.7947× |
| Linux x86_64 (shared Ryzen) | path_rendering_16 p0@256 | yes | 0.943 / 0.579 | 1.5995× [1.1314, 2.2612] | 1.3350× |
| Linux x86_64 (shared Ryzen) | integration_coat_of_arms p0@256 | yes | 14.263 / 7.713 | 1.8425× [1.6674, 2.0361] | 1.9292× |
| Linux x86_64 (shared Ryzen) | page_rotation_90 p0@256 | yes | 0.159 / 0.182 | 0.8644× [0.6890, 1.0844] | 0.7663× |
| Linux x86_64 (shared Ryzen) | cropbox_rotate_2page p1@256 | yes | 0.025 / 0.070 | 0.3385× [0.2315, 0.4950] | 0.5685× |
| Linux x86_64 (shared Ryzen) | vector_paths p0@1024 | no | 2.229 / 0.957 | 2.4005× [1.9093, 3.0181] | 0.5142× |
| Linux x86_64 (shared Ryzen) | path_rendering_16 p0@1024 | yes | 3.289 / 4.553 | 0.7227× [0.6759, 0.7727] | 0.7677× |
| Linux x86_64 (shared Ryzen) | integration_coat_of_arms p0@1024 | no | 24.294 / 15.649 | 1.5609× [1.3754, 1.7714] | 1.7046× |
| Linux x86_64 (shared Ryzen) | page_rotation_90 p0@1024 | no | 1.859 / 3.232 | 0.5818× [0.5028, 0.6733] | 0.5130× |
| Linux x86_64 (shared Ryzen) | cropbox_rotate_2page p1@1024 | yes | 1.033 / 2.006 | 0.5207× [0.4701, 0.5768] | 0.4691× |
| Linux x86_64 (shared Ryzen) | vector_paths p0@4096 | no | 15.777 / 15.585 | 1.0164× [0.8932, 1.1565] | 0.3500× |
| Linux x86_64 (shared Ryzen) | path_rendering_16 p0@4096 | yes | 27.544 / 78.727 | 0.3484× [0.3185, 0.3811] | 0.3985× |
| Linux x86_64 (shared Ryzen) | integration_coat_of_arms p0@4096 | no | 81.865 / 109.985 | 0.7424× [0.6814, 0.8089] | 0.7230× |
| Linux x86_64 (shared Ryzen) | page_rotation_90 p0@4096 | yes | 8.088 / 21.429 | 0.3750× [0.3362, 0.4184] | 0.3614× |
| Linux x86_64 (shared Ryzen) | cropbox_rotate_2page p1@4096 | yes | 1.800 / 3.899 | 0.4621× [0.4427, 0.4823] | 0.4234× |
| Linux x86_64 (shared Ryzen) | text_standard14 p0@1024 | yes | 5.550 / 6.166 | 0.9025× [0.8510, 0.9572] | 0.8868× |
| Linux x86_64 (shared Ryzen) | font_type1_10 p0@1024 | yes | 10.708 / 9.683 | 1.1113× [1.0435, 1.1836] | 0.7337× |
| Linux x86_64 (shared Ryzen) | fonts_type1_latex p0@1024 | yes | 14.309 / 12.373 | 1.1630× [1.0446, 1.2949] | 1.0222× |
| Linux x86_64 (shared Ryzen) | font_truetype_7 p1@1024 | yes | 8.110 / 8.930 | 0.9070× [0.8251, 0.9971] | 0.9115× |
| Linux x86_64 (shared Ryzen) | font_type1_cff_5 p0@1024 | yes | 4.767 / 5.397 | 0.8900× [0.8218, 0.9639] | 0.8399× |
| Linux x86_64 (shared Ryzen) | pdfjs_cid_cff p0@1024 | yes | 2.007 / 3.743 | 0.5390× [0.4817, 0.6031] | 0.5065× |
| Linux x86_64 (shared Ryzen) | font_type3_filled_glyphs p0@1024 | no | 15.224 / 14.563 | 1.0301× [0.8537, 1.2431] | 1.0171× |
| Linux x86_64 (shared Ryzen) | pdfjs_simpletype3font p0@1024 | yes | 1.488 / 3.222 | 0.4674× [0.4272, 0.5114] | 0.4121× |
| Linux x86_64 (shared Ryzen) | font_vertical p0@1024 | no | 4.794 / 4.297 | 1.1253× [1.0116, 1.2518] | 0.9429× |
| Linux x86_64 (shared Ryzen) | font_cid_2 p0@1024 | yes | 1.786 / 3.038 | 0.6019× [0.4979, 0.7276] | 0.5040× |
| Linux x86_64 (shared Ryzen) | pdfjs_arabiccidtruetype p0@1024 | yes | 3.826 / 4.812 | 0.8055× [0.7045, 0.9210] | 0.8101× |
| Linux x86_64 (shared Ryzen) | image_rgb8_jpg p0@1024 | yes | 3.591 / 5.408 | 0.6648× [0.6074, 0.7275] | 0.5883× |
| Linux x86_64 (shared Ryzen) | image_cmyk_icc_jpg p0@1024 | no | 5.644 / 21.627 | 0.2610× [0.2428, 0.2807] | 0.4667× |
| Linux x86_64 (shared Ryzen) | pdfjs_cmykjpeg p0@1024 | no | 3.454 / 3.868 | 0.9054× [0.7672, 1.0685] | 0.4592× |
| Linux x86_64 (shared Ryzen) | stream_jpx_5 p0@1024 | no | 50.526 / 27.557 | 1.8334× [1.7334, 1.9391] | 1.7439× |
| Linux x86_64 (shared Ryzen) | stream_jpx_1 p2@1024 | yes | 10.716 / 8.589 | 1.2490× [1.0706, 1.4571] | 1.0470× |
| Linux x86_64 (shared Ryzen) | image_ccit_3 p0@1024 | yes | 8.735 / 6.758 | 1.3023× [1.1077, 1.5310] | 0.7310× |
| Linux x86_64 (shared Ryzen) | pdfjs_ccitt_EndOfBlock_false p0@1024 | yes | 2.353 / 1.383 | 1.7185× [1.4886, 1.9840] | 0.6159× |
| Linux x86_64 (shared Ryzen) | image_jbig2_crash p0@1024 | yes | 13.268 / 13.527 | 1.0050× [0.8224, 1.2283] | 0.8341× |
| Linux x86_64 (shared Ryzen) | image_jbig2_2 p0@1024 | yes | 28.320 / 21.225 | 1.3345× [1.2486, 1.4264] | 1.0217× |
| Linux x86_64 (shared Ryzen) | mask_luminosity p0@1024 | yes | 3.118 / 9.526 | 0.3253× [0.2892, 0.3659] | 0.5338× |
| Linux x86_64 (shared Ryzen) | resvg_masking_mask_with_image p0@1024 | yes | 5.764 / 7.336 | 0.7811× [0.7096, 0.8598] | 0.4575× |
| Linux x86_64 (shared Ryzen) | image_rgba8_icc p0@1024 | yes | 6.384 / 6.893 | 0.9231× [0.8351, 1.0204] | 1.1604× |
| Linux x86_64 (shared Ryzen) | pdfjs_alphatrans p0@1024 | yes | 3.876 / 4.564 | 0.8467× [0.7994, 0.8967] | 0.7823× |
| Linux x86_64 (shared Ryzen) | pattern_shading_type2_many p0@1024 | yes | 13.974 / 13.483 | 1.0307× [0.8853, 1.2001] | 0.8922× |
| Linux x86_64 (shared Ryzen) | pattern_shading_type6_2 p0@1024 | no | 655.561 / 2180.043 | 0.3000× [0.2498, 0.3602] | 0.3196× |
| Linux x86_64 (shared Ryzen) | pattern_tiling_nested p0@1024 | yes | 7.737 / 7.044 | 1.1018× [0.9676, 1.2546] | 1.0544× |
| Linux x86_64 (shared Ryzen) | pdfjs_freeculture p1@1024 | yes | 6.960 / 7.128 | 0.9750× [0.9206, 1.0327] | 0.9151× |
| Linux x86_64 (shared Ryzen) | corpus_0004641 p43@1024 | no | 55.951 / 57.452 | 0.9751× [0.8803, 1.0801] | 1.1121× |
| Linux x86_64 (shared Ryzen) | encrypted_aes_256 p0@1024 | yes | 2.031 / 3.511 | 0.5795× [0.4972, 0.6754] | 0.5197× |
| Linux x86_64 (shared Ryzen) | xref_invalid_offsets p0@1024 | yes | 1.153 / 1.703 | 0.6722× [0.5880, 0.7684] | 0.6552× |
| Linux x86_64 (shared Ryzen) | image_ccit_4 p0@1024 | yes | 11.008 / 8.754 | 1.2751× [1.1191, 1.4528] | 0.8004× |
| Apple M5 Max (load1 13.52–38.40) | vector_paths p0@256 | yes | 0.186 / 0.168 | 1.1486× [1.0018, 1.3169] | 0.9194× |
| Apple M5 Max (load1 13.52–38.40) | path_rendering_16 p0@256 | yes | 0.765 / 0.464 | 1.6034× [1.4728, 1.7456] | 1.5215× |
| Apple M5 Max (load1 13.52–38.40) | integration_coat_of_arms p0@256 | yes | 11.538 / 6.493 | 1.7516× [1.4499, 2.1161] | 1.8419× |
| Apple M5 Max (load1 13.52–38.40) | page_rotation_90 p0@256 | yes | 0.115 / 0.099 | 1.1828× [1.0157, 1.3775] | 0.8814× |
| Apple M5 Max (load1 13.52–38.40) | cropbox_rotate_2page p1@256 | yes | 0.024 / 0.037 | 0.7144× [0.5111, 0.9984] | 0.8350× |
| Apple M5 Max (load1 13.52–38.40) | vector_paths p0@1024 | no | 0.644 / 0.842 | 0.7825× [0.7275, 0.8417] | 0.4162× |
| Apple M5 Max (load1 13.52–38.40) | path_rendering_16 p0@1024 | yes | 1.177 / 1.301 | 1.0679× [0.7796, 1.4629] | 1.1004× |
| Apple M5 Max (load1 13.52–38.40) | integration_coat_of_arms p0@1024 | no | 18.323 / 10.999 | 1.5163× [1.1739, 1.9587] | 1.6966× |
| Apple M5 Max (load1 13.52–38.40) | page_rotation_90 p0@1024 | no | 0.438 / 0.616 | 0.7272× [0.5914, 0.8941] | 0.5877× |
| Apple M5 Max (load1 13.52–38.40) | cropbox_rotate_2page p1@1024 | yes | 0.135 / 0.219 | 0.5729× [0.4738, 0.6927] | 0.4675× |
| Apple M5 Max (load1 13.52–38.40) | vector_paths p0@4096 | no | 6.593 / 4.341 | 1.3373× [0.9004, 1.9863] | 0.5080× |
| Apple M5 Max (load1 13.52–38.40) | path_rendering_16 p0@4096 | yes | 15.431 / 9.985 | 1.4813× [0.8312, 2.6399] | 0.5653× |
| Apple M5 Max (load1 13.52–38.40) | integration_coat_of_arms p0@4096 | no | 59.817 / 37.442 | 1.8602× [1.3174, 2.6267] | 1.1711× |
| Apple M5 Max (load1 13.52–38.40) | page_rotation_90 p0@4096 | yes | 1.276 / 2.122 | 0.5696× [0.4155, 0.7808] | 0.6350× |
| Apple M5 Max (load1 13.52–38.40) | cropbox_rotate_2page p1@4096 | yes | 0.226 / 0.571 | 0.3779× [0.2973, 0.4802] | 0.4612× |
| Apple M5 Max (load1 13.52–38.40) | text_standard14 p0@1024 | yes | 3.655 / 2.925 | 1.2619× [1.1073, 1.4380] | 0.9442× |
| Apple M5 Max (load1 13.52–38.40) | font_type1_10 p0@1024 | yes | 8.917 / 5.589 | 1.8712× [1.3663, 2.5628] | 1.4249× |
| Apple M5 Max (load1 13.52–38.40) | fonts_type1_latex p0@1024 | yes | 10.998 / 10.644 | 1.0206× [0.9718, 1.0718] | 1.0941× |
| Apple M5 Max (load1 13.52–38.40) | font_truetype_7 p1@1024 | yes | 6.128 / 5.906 | 0.8240× [0.4955, 1.3704] | 1.0264× |
| Apple M5 Max (load1 13.52–38.40) | font_type1_cff_5 p0@1024 | yes | 3.143 / 2.435 | 1.3767× [1.1415, 1.6603] | 1.5153× |
| Apple M5 Max (load1 13.52–38.40) | pdfjs_cid_cff p0@1024 | yes | 0.627 / 0.965 | 0.5778× [0.3272, 1.0204] | 0.6835× |
| Apple M5 Max (load1 13.52–38.40) | font_type3_filled_glyphs p0@1024 | no | 17.441 / 14.868 | 1.2820× [0.9575, 1.7164] | 1.1809× |
| Apple M5 Max (load1 13.52–38.40) | pdfjs_simpletype3font p0@1024 | yes | 0.192 / 0.588 | 0.3349× [0.2844, 0.3945] | 0.5261× |
| Apple M5 Max (load1 13.52–38.40) | font_vertical p0@1024 | no | 3.564 / 2.457 | 1.4375× [1.0441, 1.9790] | 1.0108× |
| Apple M5 Max (load1 13.52–38.40) | font_cid_2 p0@1024 | yes | 0.546 / 1.094 | 0.4009× [0.2450, 0.6559] | 0.6340× |
| Apple M5 Max (load1 13.52–38.40) | pdfjs_arabiccidtruetype p0@1024 | yes | 2.466 / 2.488 | 1.0335× [0.8485, 1.2588] | 0.9979× |
| Apple M5 Max (load1 13.52–38.40) | image_rgb8_jpg p0@1024 | yes | 1.692 / 1.999 | 0.9167× [0.7686, 1.0934] | 0.8718× |
| Apple M5 Max (load1 13.52–38.40) | image_cmyk_icc_jpg p0@1024 | no | 3.385 / 15.265 | 0.2335× [0.1704, 0.3199] | 0.6666× |
| Apple M5 Max (load1 13.52–38.40) | pdfjs_cmykjpeg p0@1024 | no | 2.058 / 1.461 | 1.5756× [1.2691, 1.9562] | 0.7740× |
| Apple M5 Max (load1 13.52–38.40) | stream_jpx_5 p0@1024 | no | 55.380 / 35.950 | 1.7271× [1.1855, 2.5161] | 1.7121× |
| Apple M5 Max (load1 13.52–38.40) | stream_jpx_1 p2@1024 | yes | 9.100 / 5.413 | 1.7597× [1.5206, 2.0363] | 1.5779× |
| Apple M5 Max (load1 13.52–38.40) | image_ccit_3 p0@1024 | yes | 6.194 / 6.118 | 1.0884× [0.9924, 1.1937] | 1.1994× |
| Apple M5 Max (load1 13.52–38.40) | pdfjs_ccitt_EndOfBlock_false p0@1024 | yes | 0.932 / 1.248 | 0.7310× [0.4037, 1.3236] | 0.7416× |
| Apple M5 Max (load1 13.52–38.40) | image_jbig2_crash p0@1024 | yes | 13.341 / 14.670 | 0.9453× [0.7812, 1.1439] | 1.1841× |
| Apple M5 Max (load1 13.52–38.40) | image_jbig2_2 p0@1024 | yes | 26.369 / 29.676 | 1.0185× [0.7631, 1.3594] | 1.0652× |
| Apple M5 Max (load1 13.52–38.40) | mask_luminosity p0@1024 | yes | 2.317 / 4.617 | 0.5017× [0.4024, 0.6255] | 0.6704× |
| Apple M5 Max (load1 13.52–38.40) | resvg_masking_mask_with_image p0@1024 | yes | 2.070 / 3.836 | 0.4921× [0.3429, 0.7062] | 0.4567× |
| Apple M5 Max (load1 13.52–38.40) | image_rgba8_icc p0@1024 | yes | 3.478 / 2.201 | 1.3993× [1.0348, 1.8921] | 1.4033× |
| Apple M5 Max (load1 13.52–38.40) | pdfjs_alphatrans p0@1024 | yes | 2.185 / 1.521 | 1.4375× [1.1911, 1.7350] | 1.0137× |
| Apple M5 Max (load1 13.52–38.40) | pattern_shading_type2_many p0@1024 | yes | 12.040 / 9.274 | 1.3657× [1.1188, 1.6671] | 1.3557× |
| Apple M5 Max (load1 13.52–38.40) | pattern_shading_type6_2 p0@1024 | no | 847.229 / 1858.794 | 0.5427× [0.4139, 0.7115] | 0.6836× |
| Apple M5 Max (load1 13.52–38.40) | pattern_tiling_nested p0@1024 | yes | 4.998 / 3.383 | 1.3973× [1.2526, 1.5587] | 1.1348× |
| Apple M5 Max (load1 13.52–38.40) | pdfjs_freeculture p1@1024 | yes | 5.902 / 3.920 | 1.5104× [1.2874, 1.7720] | 1.1786× |
| Apple M5 Max (load1 13.52–38.40) | corpus_0004641 p43@1024 | no | 57.876 / 40.567 | 1.4550× [1.1802, 1.7936] | 1.2992× |
| Apple M5 Max (load1 13.52–38.40) | encrypted_aes_256 p0@1024 | yes | 0.761 / 0.816 | 0.8907× [0.7457, 1.0639] | 0.7099× |
| Apple M5 Max (load1 13.52–38.40) | xref_invalid_offsets p0@1024 | yes | 0.914 / 0.867 | 1.0671× [0.7560, 1.5060] | 0.8329× |
| Apple M5 Max (load1 13.52–38.40) | image_ccit_4 p0@1024 | yes | 9.951 / 10.395 | 0.9929× [0.5880, 1.6764] | 1.0237× |
| Apple M5 Max (load1 86.62–119.87) | vector_paths p0@256 | yes | 0.182 / 0.159 | 0.9822× [0.6091, 1.5838] | 0.9290× |
| Apple M5 Max (load1 86.62–119.87) | path_rendering_16 p0@256 | yes | 0.708 / 0.447 | 1.6741× [1.4381, 1.9488] | 1.3629× |
| Apple M5 Max (load1 86.62–119.87) | integration_coat_of_arms p0@256 | yes | 20.023 / 6.916 | 2.6674× [1.7263, 4.1215] | 1.4418× |
| Apple M5 Max (load1 86.62–119.87) | page_rotation_90 p0@256 | yes | 0.107 / 0.088 | 1.0107× [0.6382, 1.6008] | 0.8200× |
| Apple M5 Max (load1 86.62–119.87) | cropbox_rotate_2page p1@256 | yes | 0.025 / 0.031 | 0.7841× [0.6587, 0.9333] | 0.7179× |
| Apple M5 Max (load1 86.62–119.87) | vector_paths p0@1024 | no | 0.630 / 1.175 | 0.5187× [0.3584, 0.7509] | 0.7168× |
| Apple M5 Max (load1 86.62–119.87) | path_rendering_16 p0@1024 | yes | 1.264 / 1.217 | 1.5555× [0.2708, 8.9356] | 0.8999× |
| Apple M5 Max (load1 86.62–119.87) | integration_coat_of_arms p0@1024 | no | 22.314 / 16.821 | 1.5410× [1.1676, 2.0339] | 1.3870× |
| Apple M5 Max (load1 86.62–119.87) | page_rotation_90 p0@1024 | no | 0.533 / 0.702 | 0.6614× [0.4330, 1.0105] | 0.5357× |
| Apple M5 Max (load1 86.62–119.87) | cropbox_rotate_2page p1@1024 | yes | 0.143 / 0.235 | 0.6415× [0.4757, 0.8653] | 0.6678× |
| Apple M5 Max (load1 86.62–119.87) | vector_paths p0@4096 | no | 5.712 / 13.017 | 0.7966× [0.2588, 2.4526] | 0.4831× |
| Apple M5 Max (load1 86.62–119.87) | path_rendering_16 p0@4096 | yes | 30.415 / 28.006 | 1.2064× [0.2455, 5.9287] | 0.4324× |
| Apple M5 Max (load1 86.62–119.87) | integration_coat_of_arms p0@4096 | no | 235.344 / 74.563 | 2.4934× [1.3750, 4.5213] | 1.2787× |
| Apple M5 Max (load1 86.62–119.87) | page_rotation_90 p0@4096 | yes | 1.574 / 2.234 | 0.5036× [0.1977, 1.2831] | 0.5831× |
| Apple M5 Max (load1 86.62–119.87) | cropbox_rotate_2page p1@4096 | yes | 0.305 / 0.612 | 0.6756× [0.2184, 2.0899] | 0.2986× |
| Apple M5 Max (load1 86.62–119.87) | text_standard14 p0@1024 | yes | 3.328 / 2.543 | 2.3438× [0.8839, 6.2151] | 1.2152× |
| Apple M5 Max (load1 86.62–119.87) | font_type1_10 p0@1024 | yes | 11.008 / 13.854 | 1.1909× [0.8077, 1.7560] | 1.1234× |
| Apple M5 Max (load1 86.62–119.87) | fonts_type1_latex p0@1024 | yes | 12.137 / 13.861 | 1.2933× [0.8247, 2.0283] | 0.7536× |
| Apple M5 Max (load1 86.62–119.87) | font_truetype_7 p1@1024 | yes | 6.829 / 5.447 | 1.2644× [0.9861, 1.6213] | 0.9328× |
| Apple M5 Max (load1 86.62–119.87) | font_type1_cff_5 p0@1024 | yes | 3.063 / 2.720 | 0.9098× [0.5826, 1.4209] | 0.9493× |
| Apple M5 Max (load1 86.62–119.87) | pdfjs_cid_cff p0@1024 | yes | 0.653 / 0.910 | 0.6796× [0.4354, 1.0608] | 0.7925× |
| Apple M5 Max (load1 86.62–119.87) | font_type3_filled_glyphs p0@1024 | no | 17.254 / 26.576 | 1.0656× [0.7478, 1.5184] | 1.0810× |
| Apple M5 Max (load1 86.62–119.87) | pdfjs_simpletype3font p0@1024 | yes | 0.192 / 0.566 | 0.3306× [0.2668, 0.4096] | 0.9228× |
| Apple M5 Max (load1 86.62–119.87) | font_vertical p0@1024 | no | 3.062 / 2.365 | 1.8777× [1.1173, 3.1555] | 1.1064× |
| Apple M5 Max (load1 86.62–119.87) | font_cid_2 p0@1024 | yes | 0.427 / 1.029 | 0.4131× [0.2667, 0.6399] | 0.5370× |
| Apple M5 Max (load1 86.62–119.87) | pdfjs_arabiccidtruetype p0@1024 | yes | 2.342 / 1.865 | 2.3565× [0.3435, 16.1680] | 1.2098× |
| Apple M5 Max (load1 86.62–119.87) | image_rgb8_jpg p0@1024 | yes | 1.686 / 1.966 | 0.7348× [0.3881, 1.3910] | 0.7206× |
| Apple M5 Max (load1 86.62–119.87) | image_cmyk_icc_jpg p0@1024 | no | 4.615 / 14.679 | 0.2250× [0.1256, 0.4030] | 0.4177× |
| Apple M5 Max (load1 86.62–119.87) | pdfjs_cmykjpeg p0@1024 | no | 1.746 / 1.138 | 2.5267× [0.6092, 10.4793] | 0.6944× |
| Apple M5 Max (load1 86.62–119.87) | stream_jpx_5 p0@1024 | no | 131.844 / 77.061 | 1.5456× [0.9667, 2.4714] | 3.0034× |
| Apple M5 Max (load1 86.62–119.87) | stream_jpx_1 p2@1024 | yes | 15.985 / 5.252 | 1.5589× [0.6970, 3.4863] | 1.6105× |
| Apple M5 Max (load1 86.62–119.87) | image_ccit_3 p0@1024 | yes | 6.747 / 5.638 | 1.5825× [0.5661, 4.4237] | 1.2177× |
| Apple M5 Max (load1 86.62–119.87) | pdfjs_ccitt_EndOfBlock_false p0@1024 | yes | 0.905 / 1.230 | 0.8662× [0.6214, 1.2075] | 0.5563× |
| Apple M5 Max (load1 86.62–119.87) | image_jbig2_crash p0@1024 | yes | 13.248 / 11.182 | 0.8786× [0.4219, 1.8296] | 1.1227× |
| Apple M5 Max (load1 86.62–119.87) | image_jbig2_2 p0@1024 | yes | 35.493 / 33.781 | 1.0434× [0.8599, 1.2659] | 0.9136× |
| Apple M5 Max (load1 86.62–119.87) | mask_luminosity p0@1024 | yes | 1.982 / 3.924 | 0.1569× [0.0313, 0.7865] | 0.4498× |
| Apple M5 Max (load1 86.62–119.87) | resvg_masking_mask_with_image p0@1024 | yes | 4.575 / 5.227 | 0.5203× [0.3476, 0.7788] | 0.5618× |
| Apple M5 Max (load1 86.62–119.87) | image_rgba8_icc p0@1024 | yes | 3.221 / 2.720 | 1.6703× [0.7423, 3.7581] | 1.2019× |
| Apple M5 Max (load1 86.62–119.87) | pdfjs_alphatrans p0@1024 | yes | 2.203 / 1.428 | 3.9559× [0.7604, 20.5795] | 1.3677× |
| Apple M5 Max (load1 86.62–119.87) | pattern_shading_type2_many p0@1024 | yes | 15.079 / 11.231 | 1.7343× [1.1674, 2.5765] | 1.2329× |
| Apple M5 Max (load1 86.62–119.87) | pattern_shading_type6_2 p0@1024 | no | 1090.660 / 3370.987 | 0.4741× [0.3024, 0.7432] | 0.5514× |
| Apple M5 Max (load1 86.62–119.87) | pattern_tiling_nested p0@1024 | yes | 8.835 / 3.352 | 2.0190× [1.5134, 2.6935] | 1.4178× |
| Apple M5 Max (load1 86.62–119.87) | pdfjs_freeculture p1@1024 | yes | 4.553 / 3.400 | 1.6256× [0.7329, 3.6058] | 1.2383× |
| Apple M5 Max (load1 86.62–119.87) | corpus_0004641 p43@1024 | no | 120.273 / 39.434 | 1.3740× [0.7129, 2.6482] | 1.0651× |
| Apple M5 Max (load1 86.62–119.87) | encrypted_aes_256 p0@1024 | yes | 0.525 / 0.720 | 0.7124× [0.5970, 0.8501] | 0.9429× |
| Apple M5 Max (load1 86.62–119.87) | xref_invalid_offsets p0@1024 | yes | 0.806 / 0.648 | 1.2482× [1.1176, 1.3941] | 1.1249× |
| Apple M5 Max (load1 86.62–119.87) | image_ccit_4 p0@1024 | yes | 8.099 / 7.933 | 1.0031× [0.7967, 1.2631] | 0.8880× |

</details>

## Wasm W1 18-cell latency

Node v24.22.1 (V8 13.6.233.17-node.58) on one pinned x86_64 vCPU in the isolated Linux VM. One warmup round precedes five measured AB/BA rounds. Both short runs use eight renders in one instance. Their zero-based 2–7 window follows the Track BI iteration convention. Default V8 can still tier up during this interval.

The default-tier long run repeats 60 renders in one instance per engine and input. Its 2–7 window had a geomean of 0.4823×. The late render window uses the per-round median of iterations 40–59 from those same instances. Its 40–49 and 50–59 halves were 0.4303× and 0.4240×. Round pairs are on the log scale with a two-sided 95% Student t interval (4 degrees of freedom).

| Window | Cell geomean | Faster | 2-sided CI below 1 | 1-sided UB95 below 1 | CI outside ±10% | load1 |
|---|---|---|---|---|---|---|
| Default 2–7 | 0.4571× | 17/18 | 16/18 | 17/18 | 9/18 | 0.42–1.07 |
| --no-liftoff 2–7 | 0.3280× | 18/18 | 18/18 | 18/18 | 1/18 | 1.02–1.18 |
| Default 40–59 | 0.4290× | 18/18 | 17/18 | 18/18 | 1/18 | 1.01–1.41 |

| Cell | Default 2–7, ms and ratio (95% CI) | --no-liftoff 2–7, ms and ratio (95% CI) | Default 40–59, ms and ratio (95% CI) |
|---|---|---|---|
| cropbox_rotate_2page p0@256 | 0.335 / 0.559 ms, 0.6160× [0.5773, 0.6572] | 0.154 / 0.247 ms, 0.6226× [0.6037, 0.6420] | 0.237 / 0.290 ms, 0.8170× [0.7962, 0.8384] |
| cropbox_rotate_2page p1@256 | 0.089 / 0.219 ms, 0.4035× [0.2682, 0.6071] | 0.044 / 0.127 ms, 0.3484× [0.3286, 0.3693] | 0.058 / 0.117 ms, 0.4950× [0.4839, 0.5064] |
| integration_coat_of_arms p0@256 | 16.275 / 18.273 ms, 0.8904× [0.8680, 0.9134] | 15.646 / 18.217 ms, 0.8574× [0.8506, 0.8642] | 13.939 / 15.931 ms, 0.8718× [0.8634, 0.8804] |
| page_rotation_90 p0@256 | 0.398 / 0.774 ms, 0.5309× [0.4865, 0.5794] | 0.202 / 0.326 ms, 0.6170× [0.5992, 0.6352] | 0.259 / 0.311 ms, 0.8864× [0.7781, 1.0097] |
| path_rendering_16 p0@256 | 8.318 / 6.745 ms, 1.2547× [1.0227, 1.5393] | 1.301 / 1.864 ms, 0.6862× [0.6444, 0.7307] | 1.293 / 1.675 ms, 0.7671× [0.7480, 0.7868] |
| vector_paths p0@256 | 0.664 / 0.861 ms, 0.7994× [0.6199, 1.0309] | 0.289 / 0.430 ms, 0.6727× [0.6584, 0.6873] | 0.336 / 0.421 ms, 0.8118× [0.7807, 0.8441] |
| cropbox_rotate_2page p0@1024 | 0.595 / 3.349 ms, 0.2046× [0.1557, 0.2688] | 0.401 / 1.883 ms, 0.2117× [0.2096, 0.2138] | 0.436 / 1.407 ms, 0.3035× [0.2867, 0.3213] |
| cropbox_rotate_2page p1@1024 | 0.277 / 1.144 ms, 0.2446× [0.2255, 0.2653] | 0.191 / 1.538 ms, 0.1259× [0.1221, 0.1299] | 0.200 / 1.058 ms, 0.1898× [0.1861, 0.1936] |
| integration_coat_of_arms p0@1024 | 24.875 / 27.911 ms, 0.8926× [0.8869, 0.8984] | 25.922 / 31.117 ms, 0.8345× [0.8306, 0.8385] | 22.453 / 26.439 ms, 0.8493× [0.8430, 0.8557] |
| page_rotation_90 p0@1024 | 2.189 / 5.262 ms, 0.4830× [0.2423, 0.9628] | 0.671 / 2.636 ms, 0.2554× [0.2457, 0.2655] | 0.663 / 1.899 ms, 0.3489× [0.3443, 0.3536] |
| path_rendering_16 p0@1024 | 4.486 / 6.137 ms, 0.7288× [0.6506, 0.8165] | 2.233 / 5.416 ms, 0.4136× [0.4096, 0.4176] | 2.231 / 4.164 ms, 0.5337× [0.5266, 0.5409] |
| vector_paths p0@1024 | 2.372 / 5.930 ms, 0.4023× [0.2610, 0.6200] | 0.890 / 3.368 ms, 0.2646× [0.2604, 0.2688] | 0.877 / 2.369 ms, 0.3714× [0.3666, 0.3762] |
| cropbox_rotate_2page p0@4096 | 0.793 / 4.114 ms, 0.1942× [0.1909, 0.1975] | 0.692 / 4.318 ms, 0.1611× [0.1579, 0.1643] | 0.698 / 2.953 ms, 0.2350× [0.2321, 0.2378] |
| cropbox_rotate_2page p1@4096 | 0.392 / 2.734 ms, 0.1825× [0.1176, 0.2832] | 0.290 / 2.883 ms, 0.1009× [0.0987, 0.1031] | 0.302 / 1.923 ms, 0.1566× [0.1543, 0.1590] |
| integration_coat_of_arms p0@4096 | 71.739 / 107.752 ms, 0.6670× [0.6528, 0.6815] | 78.843 / 131.079 ms, 0.6028× [0.5943, 0.6114] | 72.908 / 108.732 ms, 0.6749× [0.6597, 0.6904] |
| page_rotation_90 p0@4096 | 5.152 / 11.723 ms, 0.4186× [0.3726, 0.4702] | 2.025 / 13.190 ms, 0.1527× [0.1484, 0.1573] | 1.970 / 8.689 ms, 0.2245× [0.2208, 0.2281] |
| path_rendering_16 p0@4096 | 19.347 / 47.909 ms, 0.4049× [0.3995, 0.4104] | 14.331 / 59.772 ms, 0.2359× [0.2133, 0.2608] | 14.744 / 47.800 ms, 0.3069× [0.2926, 0.3219] |
| vector_paths p0@4096 | 6.235 / 24.482 ms, 0.2537× [0.2486, 0.2589] | 4.633 / 28.070 ms, 0.1660× [0.1607, 0.1715] | 4.296 / 19.972 ms, 0.2154× [0.2041, 0.2273] |

| Phase summed over 18 cells | Default short run | --no-liftoff short run |
|---|---|---|
| compile | 152.99 / 241.62 ms, 0.6343× [0.6297, 0.6390] | 152.30 / 245.12 ms, 0.6314× [0.5481, 0.7275] |
| instantiate | 28.55 / 32.77 ms, 0.8777× [0.8211, 0.9382] | 50.87 / 50.65 ms, 1.4862× [0.5217, 4.2340] |
| copy_in | 25.89 / 6.51 ms, 3.9545× [3.8258, 4.0876] | 637.61 / 103.73 ms, 7.0951× [4.7046, 10.7002] |
| open | 72.25 / 39.90 ms, 1.8143× [1.7892, 1.8398] | 2,099.31 / 1,026.05 ms, 2.0431× [2.0130, 2.0737] |
| cold0 | 1,265.95 / 2,076.76 ms, 0.6148× [0.5955, 0.6348] | 5,493.39 / 6,958.20 ms, 0.8001× [0.7743, 0.8267] |
| window_render_sum | 1,033.82 / 1,759.57 ms, 0.5897× [0.5805, 0.5991] | 918.81 / 1,862.38 ms, 0.4929× [0.4895, 0.4963] |
| copy | 2,282.57 / 2,119.30 ms, 1.1642× [0.9022, 1.5023] | 2,196.50 / 2,211.80 ms, 1.0343× [0.9728, 1.0996] |
| cpu | 6,436.20 / 8,018.03 ms, 0.8307× [0.7428, 0.9289] | 13,207.63 / 14,186.08 ms, 0.9457× [0.8945, 1.0000] |

<details>
<summary>Shared Ryzen W1 diagnostics</summary>


These busy-host readings are retained as diagnostic evidence.

| Window | Cell geomean | CI outside ±10% | load1 |
|---|---|---|---|
| Default 2–7 | 0.5272× | 16/18 | 12.71–15.28 |
| --no-liftoff 2–7 | 0.3825× | 13/18 | 9.57–14.83 |
| Default 40–59 | 0.4607× | 16/18 | 13.81–54.35 |

</details>

## Custom Wasm memory and render time

The memory comparison uses the first page-zero render (iteration 0) in each fresh instance, matching Track BI. A page is 64 KiB. The 313 inputs include five expected partial documents. For fully supported inputs, each engine rendered eight times with `--no-liftoff` on the same isolated x86_64 vCPU as W1. Each result records cold iteration 0 and render-only mean and median for iterations 2–7. Periodic load1 samples ranged from 1.00 to 1.27 during the isolated Custom run.

| px | Folio ≤ Rust | Folio / Rust total pages | Folio / Rust MiB | Cell geomean | Folio change vs BI |
|---|---|---|---|---|---|
| 256 | 311/313 | 13,591 / 18,527 | 849.44 / 1,157.94 | 0.7434× | -11 pages (-0.08%) |
| 1024 | 313/313 | 30,382 / 55,915 | 1,898.88 / 3,494.69 | 0.5945× | -18 pages (-0.06%) |

Overages: `issue_missing_jpeg_image.pdf` @256: 72 / 63 pages, `stream_jpx_3.pdf` @256: 100 / 97 pages.

Repeated-render peak (eight renders for supported inputs, one for partial inputs): @256: 13,695 / 20,570 pages, @1024: 30,620 / 56,264 pages. At 1024 px the repeated-render overages were `image_ccit_4.pdf` @1024: 156 / 154 pages, `tile_clamp_bug.pdf` @1024: 375 / 346 pages. Both documents used at most as many pages as Rust at iteration 0.

| px | Mean geomean | Median geomean | Faster | W/T/L (5%) | Steady sum (ms) | Cold0 sum (ms) |
|---|---|---|---|---|---|---|
| 256 | 0.7314× | 0.7566× | 229/308 | 215/27/66 | 2,026.28 / 2,206.71 | 128,080.38 / 147,541.25 |
| 1024 | 0.5279× | 0.5288× | 268/308 | 261/12/35 | 13,267.51 / 16,731.41 | 143,500.25 / 166,385.21 |

<details>
<summary>Shared Ryzen Custom timing diagnostics</summary>


The shared run had sampled load1 11.75–70.90.

| px | Mean geomean | Median geomean | Faster |
|---|---|---|---|
| 256 | 0.7506× | 0.7687× | 218/308 |
| 1024 | 0.5878× | 0.5801× | 253/308 |

</details>

## M5 Max User-Only profile

6,406 CPU samples across the nine Track BI cells. Categories in the retained functions: user 4,225, external 1,857, runtime_std 226, runtime_rc 73, runtime_mem 25. User-only shares exclude `sha_block` and give each cell equal weight. CPU and allocation profiles use the Track BI repeat counts and sample rate 16. RC profiles use five repeats separately.

| Rank | Function | Mean user share | Cells | Self samples | Peak cell |
|---|---|---|---|---|---|
| 1 | `ImagePaint::fill_bilinear_skew_repeat_unmasked` | 9.28% | 1/9 | 607 | pattern_tiling_nested p0@1024 |
| 2 | `composite_alpha_normal_impl` | 4.79% | 1/9 | 126 | mask_luminosity p0@1024 |
| 3 | `eval_lut4_17_batch` | 4.13% | 1/9 | 184 | image_cmyk_icc_jpg p0@1024 |
| 4 | `horizontal_gray_exact_lut` | 3.90% | 1/9 | 315 | image_ccit_3 p0@1024 |
| 5 | `fill_luminance` | 3.35% | 1/9 | 88 | mask_luminosity p0@1024 |
| 6 | `ContentParser::next_op` | 3.30% | 5/9 | 15 | path_rendering_16 p0@4096 |
| 7 | `fill_axis_nearest_unmasked_upscale` | 2.99% | 2/9 | 162 | image_rgb8_jpg p0@1024 |
| 8 | `strip_render` | 2.86% | 8/9 | 34 | integration_coat_of_arms p0@4096 |
| 9 | `Fine::blit_fill` | 2.48% | 1/9 | 75 | font_type1_10 p0@1024 |
| 10 | `decode_hex_prefix` | 2.47% | 2/9 | 111 | image_cmyk_icc_jpg p0@1024 |
| 11 | `fill_axis_nearest_same_row_upscale` | 2.44% | 2/9 | 132 | image_rgb8_jpg p0@1024 |
| 12 | `intersect_with` | 2.38% | 4/9 | 19 | path_rendering_16 p0@4096 |
| 13 | `inverse_h_rows` | 2.37% | 1/9 | 52 | corpus_0004641 p43@1024 |
| 14 | `rgb_row` | 2.30% | 1/9 | 133 | image_rgb8_jpg p0@1024 |
| 15 | `Tiles::radix_sort_tiles` | 2.24% | 3/9 | 29 | integration_coat_of_arms p0@4096 |

| Cell | CPU samples | Managed allocations / run | RC operations / run | Peak reserved (MiB) |
|---|---|---|---|---|
| pattern_tiling_nested p0@1024 | 830 | 1,774 | 8,398 | 6.47 |
| image_rgb8_jpg p0@1024 | 1023 | 486 | 9,511 | 6.70 |
| mask_luminosity p0@1024 | 855 | 787 | 16,375 | 7.34 |
| image_ccit_3 p0@1024 | 1009 | 411 | 29,028 | 7.01 |
| image_cmyk_icc_jpg p0@1024 | 664 | 538 | 9,764 | 12.15 |
| font_type1_10 p0@1024 | 498 | 11,102 | 243,696 | 7.71 |
| corpus_0004641 p43@1024 | 297 | 35,182 | 129,237 | 18.88 |
| integration_coat_of_arms p0@4096 | 612 | 9,000 | 383,896 | 65.96 |
| path_rendering_16 p0@4096 | 618 | 4,626 | 60,030 | 55.40 |

## Raw evidence

The counter, parity, per-iteration timing and profile receipts are indexed by SHA-256 in the [private corpus archive](https://github.com/AFK-surf/folio-corpus/commit/c2a92ecbf6fc3e54b08c3778dfda6cade9fcf6d7). Public in-repository fixture delta is 0 B.

| Artifact | SHA-256 | Bytes |
|---|---|---|
| `w4-bo-ad4975b3-linux-native-samples.tsv.gz` | `a3332358168e9a811e2620a396e52766055c409322537bbcc450dcff6146caaa` | 90,481 |
| `w4-bo-ad4975b3-linux-native-quiet.tsv.gz` | `5ee60f66cc71d722270a63a893a9c4a81b8160cac6e41a5c73a70649fba4bc35` | 90,770 |
| `w4-bo-ad4975b3-linux-native-cpu.json` | `b6fcd32253cebe448c253b529341273006eb175df88fb704ca34bda2aeecd557` | 79 |
| `w4-bo-ad4975b3-mac-native-samples.tsv.gz` | `7a5bee3e304fd8ad673d322b06ebd23b6a772ddc16c07fd8e53b378d2ddd0a16` | 86,820 |
| `w4-bo-ad4975b3-mac-native-lower-load.tsv.gz` | `f983299416713546d54e7541a87ab3282eaf2e895008622a947284ce1fb2a3aa` | 85,951 |
| `w4-bo-ad4975b3-linux-custom-native.jsonl.gz` | `9fecb91f83c029b1b4d74bfa211cb12b8e880595ba63148653787a332848c2ca` | 55,505 |
| `w4-bo-ad4975b3-mac-custom-native.jsonl.gz` | `0a4dc94e4fae55506bd153ff8a3a1f4b356d4207cbab16be001bcd7f86d9df7f` | 55,540 |
| `w4-bo-ad4975b3-custom-wasm.jsonl.gz` | `d47b32c8d2ecc226c1d19651f4f002921020dbf9d78f113622fcba671b0ac703` | 215,865 |
| `w4-bo-ad4975b3-w1-default.tsv.gz` | `ac5d8ac3eba581ef5dd8aeb9b130b1ae1b42b66265d9d699e75c995b54b982da` | 45,762 |
| `w4-bo-ad4975b3-w1-no-liftoff.tsv.gz` | `19ef42d2d104d556d25bcbe699b4f70713c950b4fa1d70228d34bf4f3f1caa54` | 45,719 |
| `w4-bo-ad4975b3-w1-default-60.tsv.gz` | `bc2813888b611a6c998142e3a6234fbdd6b94d1345ff8cffd774eee9bcf2ef2f` | 263,749 |
| `w4-bo-ad4975b3-linux-manifest-native.tsv` | `18124106915600f608914249fdf9cd91f5c4d2e5915c64b35adc6f1d40e62b57` | 37,024 |
| `w4-bo-ad4975b3-mac-manifest-native.tsv` | `18124106915600f608914249fdf9cd91f5c4d2e5915c64b35adc6f1d40e62b57` | 37,024 |
| `w4-bo-ad4975b3-manifest-wasm.tsv` | `18124106915600f608914249fdf9cd91f5c4d2e5915c64b35adc6f1d40e62b57` | 37,024 |
| `w4-bo-ad4975b3-manifest-rust-wasm.tsv` | `18124106915600f608914249fdf9cd91f5c4d2e5915c64b35adc6f1d40e62b57` | 37,024 |
| `w4-bo-ad4975b3-quiet-w1-default.tsv.gz` | `304631428fd470715b0b3f7da46cd826a095bb2bebd5bae6179424a687c54350` | 45,884 |
| `w4-bo-ad4975b3-quiet-w1-no-liftoff.tsv.gz` | `b70249bc0c3ac5be76b33745c0113938280ff4ee0c0f3a10a3ac57126b929d58` | 45,584 |
| `w4-bo-ad4975b3-quiet-w1-default-60.tsv.gz` | `2b2e8bcace4ebf35d3f6c79a123ad537b98ddc5a3d9337d1a047cde3f734cc78` | 259,731 |
| `w4-bo-ad4975b3-quiet-custom-wasm.jsonl.gz` | `988cb3402eb7edbb645131d645e3d84280da31302006eecb4c67c45a09d23399` | 210,386 |
| `w4-bo-ad4975b3-worker-structure.json` | `e4fb89451d9918522a4a30b0ddb5240e20545e4d399aa457d8e6e36e9cf36546` | 968 |
| `w4-bo-ad4975b3-build-receipt.json` | `e41bfa724da2d9cd27487e19004e06f64e5c90120c49d1b7709a1bb2d6f5bbd8` | 2,452 |
| `w4-bo-ad4975b3-manifest-run-receipts.json` | `08ab90ab50e4a04a487d3a046296bbecbc32f55dbf7a12a6a172ce7c35f7eda1` | 2,192 |
| `w4-bo-ad4975b3-native-run-receipts.json` | `830435fa3e6495d55757b6199ab6b0342cba2176009e43b8ff4e1de9995b0525` | 3,020 |
| `w4-bo-ad4975b3-native-track-bi-calibration.json` | `a64ae15cc7eee9f7cebf3139766a21a4846460ba05f6d54b8d954825e3a84f6d` | 398 |
| `w4-bo-ad4975b3-quiet-wasm-environment.json` | `5677b088469f83b3c1d05828d9d8d9e21dd42c7c4e1a6012a0eac3863415930a` | 2,744 |
| `w4-bo-ad4975b3-replay.tar.gz` | `9095cc8cc560e27e7e538489c21c14f08377b5c2b93581c9e09c1b874169efbe` | 13,240 |
| `w4-bo-ad4975b3-mac-profile-nine.json.gz` | `655fa9b9593ded3d1291b71db7f4d453301ef46f8bdad761907e6f44711451a6` | 129,533 |
