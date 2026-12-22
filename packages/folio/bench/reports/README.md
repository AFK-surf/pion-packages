# Folio render reports

Results from comparing Folio with the frozen Rust stack (hayro and vello_cpu), and how to
check them. The tables come from [`docs/data/folio`](../../../../docs/data/folio). Edit the
data, then run `python3 -B scripts/docs.py --write --scope folio_reports`.

## Methods and the Rust baseline

- [Rust worker size ledger](lto-wasm-ledger.md) breaks down the locked `pdf-worker.wasm`.
- [V8 CPU profiles](v8-cpu-profile.md) cover the Rust worker in 12 representative buckets.
- [A/A baseline](aa-baseline.md) measures repeatability and which cells can resolve 3%.
- [Cross-target pixel differences](cross-target-diffs.md) locates each native and Wasm
  difference with the [stage probe](../stage_probe/README.md). [Per-page data](diff-stages-57.tsv).

<!-- docs:begin:folio_reports -->
## Reading the tables

- W4 ratios are Folio time ÷ Rust time, so lower is better. Native release ratios are Hayro or Vello time ÷ Folio time, so higher is better.
- **Exact** pages have equal geometry and equal RGBA SHA-256. Only they count. A lead is a median at or ahead of the reference. A win also clears the one-sided 95% bound.
- Pages whose pixels differ are **diagnostic** and never count, however fast they are.
- Bold values meet their target. `?` marks an interval that crosses parity or a loaded host. `—` means the report has no such value.
- 133 values are recomputed from the 52 archives in this directory. The 299 marked † are quoted from the linked report at a fixed commit, because their samples are not in this repository.
- The [f6e58b89][w4-gate-f6e58b89] report states 5.28× for `steady_geomean` (linux-x86_64, exact) where its archive gives 5.2164×, 4.84× for `steady_geomean` (linux-x86_64, mixed) where its archive gives 4.7615×, 4.13× for `w1_default_geomean` (wasm32, exact) where its archive gives 3.4623×. The tables use the archive.

## Current native release

[Folio 0.1.9](native-render-020.md) is the latest release measurement. Source `3f84d02d`, Pion `7174faf9`. Pages use the numbering of the [shared matrix](native-render-012.tsv).

| Case | Measure | Ratio | 95% interval | Status |
| --- | ---: | ---: | ---: | ---: |
| #4 | Hayro ÷ Folio, steady | 0.8177×† | 0.7654 to 0.8736 | fail |
| #7 | Hayro ÷ Folio, steady | 0.6544×† | 0.6126 to 0.6991 | fail |
| #18 | Hayro ÷ Folio, steady | 1.034×?† | 0.9760 to 1.0954 | unresolved |
| #31 | Hayro ÷ Folio, steady | 0.9922×?† | 0.8629 to 1.1408 | unresolved |
| #32 | Hayro ÷ Folio, steady | 1.0652×?† | 0.9474 to 1.1977 | unresolved |
| #33 | Hayro ÷ Folio, steady | **2.1114×**† | 1.6266 to 2.7406 | pass |
| #39 | Hayro ÷ Folio, steady | **1.5519×**† | 1.3310 to 1.8094 | pass |
| #42 | Hayro ÷ Folio, steady | **1.3676×**† | 1.2926 to 1.4469 | pass |
| #66 | Hayro ÷ Folio, steady | 1.1041×?† | 0.9741 to 1.2515 | unresolved |
| #67 | Hayro ÷ Folio, steady | 1.031×?† | 0.8439 to 1.2596 | unresolved |
| #68 | Hayro ÷ Folio, steady | **1.1403×**† | 1.0023 to 1.2972 | pass |
| affine | Vello ÷ strip, wall | 0.6883×† | 0.5641 to 0.8399 | fail |
| cold | Vello ÷ strip, wall | 0.6657×† | 0.5990 to 0.7398 | fail |
| long4098Off | Vello ÷ strip, wall | 0.8444×?† | 0.6882 to 1.0361 | unresolved |
| moving | Vello ÷ strip, wall | 0.6895×† | 0.6214 to 0.7652 | fail |

## W4 gates: correctness, size and memory

Newest first. Sizes are the optimized worker. Memory counts custom PDFs whose Wasm peak is at or below Rust. Gates that only timed native code are left out.

| Gate | Pion | Native tests | Wasm tests | Manifest | Partial PDFs | Worker vs Rust | Memory @256 | Memory @1024 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [ad4975b3][w4-gate-ad4975b3] | `5b57c979` | — | — | **201/201**† | — | 2,070.4 KB (-33.3%)† | 311/313† | **313/313**† |
| [5b57c979][w4-gate-5b57c979] | `5b57c979` | **9,010/9,010**† | 9,008/9,009† | **201/201**† | 5† | 2,056.5 KB (-33.7%)† | 311/313† | **313/313**† |
| [38caa7f2][w4-gate-38caa7f2] | `38caa7f2` | **8,599/8,599**† | 8,597/8,598† | **201/201**† | 5† | 2,079.5 KB (-33.0%)† | 309/313† | **313/313**† |
| [cd90f684][w4-gate-cd90f684] | `cd90f684` | **8,115/8,115**† | 8,113/8,114† | **201/201**† | 5† | 2,080.3 KB (-32.9%)† | 309/313† | 312/313† |
| [ef54fc95][w4-gate-ef54fc95] | `ef54fc95` | **8,095/8,095**† | 8,093/8,094† | **201/201**† | 5† | 2,056.4 KB (-33.7%)† | — | — |
| [fbab9744][w4-gate-fbab9744] | `fbab9744` | **8,089/8,089**† | 8,087/8,088† | **201/201**† | 5† | 2,048.3 KB (-34.0%)† | 292/313† | 310/313† |
| [6057c1ee][w4-gate-6057c1ee] | `6057c1ee` | **7,976/7,976**† | — | **201/201**† | 5 | 2,037.2 KB (-34.3%)† | 291/313 | 303/313 |
| [74ca0674][w4-gate-74ca0674] | `74ca0674` | **7,971/7,971**† | — | **201/201**† | 5 | 2,022.2 KB (-34.8%)† | 291/313 | 303/313 |
| [a2532568][w4-gate-a2532568] | `a2532568` | **7,869/7,869**† | — | **201/201**† | 5 | 2,028.6 KB (-34.6%)† | 266/313 | 301/313 |
| [7a164387][w4-gate-7a164387] | `7a164387` | **7,553/7,553**† | — | **201/201**† | 5 | 1,997.8 KB (-35.6%)† | 227/313 | 299/313 |
| [5222e4f0][w4-gate-5222e4f0] | `5222e4f0` | **7,534/7,534**† | — | **201/201**† | 5 | 2,000.2 KB (-35.5%)† | 202/313 | 294/313 |
| [f6e58b89][w4-gate-f6e58b89] | `f6e58b89` | **7,518/7,518**† | — | **201/201**† | 7 | 1,978.0 KB (-36.2%)† | 5/313 | 260/313 |

## W4 gates: steady time on exact output

W1 is the Wasm worker, with V8's default tiers and with `--no-liftoff`. Native columns cover the 34 exact pages. CCITT is one further exact page.

| Gate | W1 default | W1 no-liftoff | Linux | Leads | Wins | CCITT | macOS | Leads | Wins | CCITT |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [37576d44][w4-gate-37576d44] | — | — | — | — | — | — | 1.0039×?† | 14/34† | 14/34† | 1.0222×?† |
| [ad4975b3][w4-gate-ad4975b3] | **0.4571×**† | **0.328×**† | **0.7659×**† | 27/34† | — | 2.7061×† | 0.9532×?† | 14/34?† | — | 0.9929×?† |
| [5b57c979][w4-gate-5b57c979] | **0.452×**† | **0.3589×**† | **0.7321×**† | 27/34† | — | 2.0696×† | 1.0278×† | 14/34† | — | 0.9466×?† |
| [38caa7f2][w4-gate-38caa7f2] | **0.4126×**† | **0.3441×**† | **0.8025×**† | 21/34† | — | 1.1922×† | 1.0155×† | 14/34† | — | 1.0415×† |
| [cd90f684][w4-gate-cd90f684] | **0.5857×**† | **0.379×**† | **0.914×**† | 19/34† | — | 1.6894×† | 1.1477×† | 11/34† | — | 1.5957×† |
| [ef54fc95][w4-gate-ef54fc95] | **0.6203×**† | **0.3665×**† | **0.9667×**† | 17/34† | — | 2.3112×† | 1.1729×† | 10/34† | — | 1.729×† |
| [fbab9744][w4-gate-fbab9744] | **0.6317×**† | **0.40×**† | **0.98×**† | 16/34† | — | 2.0363×† | 1.2028×?† | 11/34?† | — | 1.3991×?† |
| [6057c1ee][w4-gate-6057c1ee] | **0.6235×** | **0.5328×** | 1.0838× | 15/34 | 11/34 | 2.2742× | 1.4344× | 9/34 | 8/34 | 2.0243× |
| [74ca0674][w4-gate-74ca0674] | **0.6805×** | **0.5299×** | 1.2106× | 12/34 | 12/34 | 2.6971× | 1.7398× | 6/34 | 5/34 | 3.2526× |
| [a2532568][w4-gate-a2532568] | **0.7207×** | **0.4954×** | 1.3734× | 9/34 | 9/34 | 3.0912× | 1.918× | 5/34 | 5/34 | 3.3292× |
| [7a164387][w4-gate-7a164387] | **0.7185×** | — | 1.837× | 8/34 | 7/34 | — | 2.8529× | 4/34 | 3/34 | — |
| [5222e4f0][w4-gate-5222e4f0] | **0.8107×** | — | 2.1442× | 8/34 | 7/34 | — | 3.4514× | 4/34 | 3/34 | — |
| [f6e58b89][w4-gate-f6e58b89] | 3.4623× | — | 5.2164× | 2/34 | 2/34 | — | — | — | — | — |

## W4 gates: diagnostics

The 12 pages here differ in pixels because the Rust build uses fused multiply-add. The combined 46-page mean includes them and is not a result either.

| Gate | Linux, 12 differing | Linux, all 46 | macOS, 12 differing | macOS, all 46 |
| --- | ---: | ---: | ---: | ---: |
| [37576d44][w4-gate-37576d44] | — | — | — | 1.0208×† |
| [ad4975b3][w4-gate-ad4975b3] | — | 0.828×† | — | 0.9797×† |
| [5b57c979][w4-gate-5b57c979] | 1.0162×† | 0.7975×† | 1.1611×† | 1.061×† |
| [38caa7f2][w4-gate-38caa7f2] | 0.9497×† | 0.8386×† | 1.2204×† | 1.0654×† |
| [cd90f684][w4-gate-cd90f684] | 1.0174×† | 0.9399×† | 1.2598×† | 1.1759×† |
| [ef54fc95][w4-gate-ef54fc95] | 1.0517×† | 0.9882×† | 1.2364×† | 1.1891×† |
| [fbab9744][w4-gate-fbab9744] | 1.0913×† | 1.0079×† | 1.4068×† | 1.253×† |
| [6057c1ee][w4-gate-6057c1ee] | 1.4507× | 1.1695× | 1.6014× | 1.4762× |
| [74ca0674][w4-gate-74ca0674] | 1.3805× | 1.2528× | 1.7888× | 1.7524× |
| [a2532568][w4-gate-a2532568] | 1.5227× | 1.4109× | 1.8693× | 1.9052× |
| [7a164387][w4-gate-7a164387] | 1.7955× | 1.8261× | 2.2721× | 2.6884× |
| [5222e4f0][w4-gate-5222e4f0] | 2.1102× | 2.1353× | 2.8101× | 3.2712× |
| [f6e58b89][w4-gate-f6e58b89] | 3.6766× | 4.7615× | — | — |

## Native releases

Folio against Hayro on Linux x86-64. Page sets differ between releases, so compare counts with their totals.

| Release | Pion | Exact leads | Exact wins | Differing, faster | Strip wins vs Vello | Tests |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Folio 0.1.9][native-render-020] | `7174faf9` | — | — | — | — | **859/859**† |
| [Folio 0.1.8 experiments][native-render-019] | `eddb5a0e` | — | — | — | — | **778/778**† |
| [Folio 0.1.8][native-render-018] | `eddb5a0e` | 6/11† | 5/11† | — | 7/9† | **778/778**† |
| [Folio 0.1.7][native-render-017] | `eddb5a0e` | 8/11† | 7/11† | — | 7/9† | **774/774**† |
| [Folio 0.1.6][native-render-016] | `eddb5a0e` | 7/11† | 6/11† | — | 7/9† | **771/771**† |
| [Folio 0.1.5][native-render-015] | `d599b924` | 50/54† | 40/54† | 17† | — | **766/766**† |
| [Folio 0.1.4][native-render-014] | `ecd99e6d` | 51/54 | 47/54 | 18 | — | — |
| [Folio 0.1.3][native-render-013] | `1c9c44f7` | 52/54† | 45/54† | 18† | — | — |
| [Folio 0.1.2][native-render-012] | `1c9c44f7` | 52/54† | 49/54† | 18† | — | — |
| [Folio 0.1.1][native-render-011] | `1c9c44f7` | 46/54† | — | — | — | — |

## Render allocation

The [per-pixel allocation change][w4-render-alloc] on `4f449c86`. Managed memory is per render. Wasm pages are against Rust.

| Page | Managed memory | Wasm pages | Wasm ÷ Rust | Native ÷ Rust |
| --- | ---: | ---: | ---: | ---: |
| `corpus_0004641` | 172.82 → 4.37 MB† | 689 vs 590† | 3.28×† | 4.35×† |
| `fireworks` | 7,707.72 → 30.27 MB† | **301 vs 304**† | **0.84×**† | 1.86×† |
| `font_type1_10` | 21.61 → 16.93 MB† | **178 vs 193**† | 3.27×† | 5.67×† |
| `font_type3_filled_glyphs` | 41.31 → 6.42 MB† | **58 vs 84**† | **0.64×**† | 1.54×† |
| `image_jbig2_2` | 590.76 → 0.49 MB† | 313 vs 184† | 7.49×† | 22.44×† |
| `image_jbig2_crash` | 358.44 → 1.36 MB† | 254 vs 179† | 2.16×† | 10.79×† |
| `pattern_shading_type1_transform` | — | **160 vs 166**† | 1.59×† | 1.08×† |
| `pdfjs_cmykjpeg` | 11.27 → 4.19 MB† | **155 vs 184**† | 4.86×† | 9.57×† |
| `pdftc_900k_0907` | 2,349.27 → 28.02 MB† | 501 vs 238† | 5.08×† | 9.19×† |

## Regressions

Slowdowns and growth against an earlier Folio build, with the disposition at the time of that report. A later release may have changed it. A `not_repeated` signal did not recur, which does not prove equivalence.

| Report | Case | Metric | Platform | Actual | Limit | Disposition |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Folio 0.1.9][native-render-020] | only #72 CPU repeated | `adverse_guard_pages` | linux-x86_64 | 17† | 0 | open |
| [Folio 0.1.9][native-render-020] | #72 recheck | `candidate_over_baseline_cpu_lb95` | linux-x86_64 | 1.0061×† | 1 | open |
| [Folio 0.1.8][native-render-018] | #44 | `candidate_over_baseline_steady_lb95` | linux-x86_64 | 1.0086×† | 1 | not_repeated |
| [Folio 0.1.7][native-render-017] | affine | `candidate_over_baseline_steady_lb95` | linux-x86_64 | 1.0143×† | 1 | not_repeated |
| [Folio 0.1.6][native-render-016] | #41 | `candidate_over_baseline_cpu_lb95` | linux-x86_64 | 1.0025×† | 1 | open |
| [Folio 0.1.6][native-render-016] | #70 | `candidate_over_baseline_steady_lb95` | linux-x86_64 | 1.0032×† | 1 | open |
| [Folio 0.1.5][native-render-015] | #41 | `candidate_over_baseline_steady_lb95` | linux-x86_64 | 1.0132×† | 1 | open |
| [Folio 0.1.5][native-render-015] | #68 | `candidate_over_baseline_steady_lb95` | linux-x86_64 | 1.0081×† | 1 | open |
| [Folio 0.1.5][native-render-015] | #7 | `candidate_over_baseline_steady_lb95` | linux-x86_64 | 1.004×† | 1 | not_repeated |
| [Folio 0.1.4][native-render-014] | #47 | `candidate_over_baseline_steady_lb95` | linux-x86_64 | 1.0003×† | 1 | open |
| [Folio 0.1.4][native-render-014] | #53 | `candidate_over_baseline_steady_lb95` | linux-x86_64 | 1.0058×† | 1 | not_repeated |
| [5b57c979][w4-gate-5b57c979] | image_ccit_4@1024 | `previous_ratio` | linux-x86_64 | 2.0696×† | 1.1922 | open |
| [74ca0674][w4-gate-74ca0674] | 10 batches | `brotli_package_ratio` | linux-x86_64 | 1.0186×† | 1 | accepted |
| [74ca0674][w4-gate-74ca0674] | 90 batches | `brotli_package_ratio` | linux-x86_64 | 1.0283×† | 1 | accepted |
| [a2532568][w4-gate-a2532568] | integration_coat_of_arms@4096 | `steady_ms` | linux-x86_64 | 121.95† | 90.4 | open |
| [a2532568][w4-gate-a2532568] | path_rendering_16@4096 | `steady_ms` | linux-x86_64 | 26.55† | 14.83 | open |
| [a2532568][w4-gate-a2532568] | vector_paths@4096 | `steady_ms` | linux-x86_64 | 13.49† | 9.64 | open |
| [a2532568][w4-gate-a2532568] | path_rendering_16@4096 | `steady_ms` | macos-arm64 | 8.15† | 6.37 | open |
| [a2532568][w4-gate-a2532568] | pattern_shading_type6_2@1024 | `steady_ms` | macos-arm64 | 672.59† | 508.38 | open |
| [a2532568][w4-gate-a2532568] | vector_paths@4096 | `steady_ms` | macos-arm64 | 3.52† | 1.96 | open |
| [w4-render-alloc][w4-render-alloc] | font_type1_10 | `steady_ms` | linux-x86_64 | 55.24† | 44.03 | not_repeated |
| [w4-render-alloc][w4-render-alloc] | pdfjs_cmykjpeg | `steady_ms` | linux-x86_64 | 45.2† | 27.08 | not_repeated |
| [w4-render-alloc][w4-render-alloc] | corpus_0004641 | `wasm_pages` | wasm32 | 689† | 658 | open |

## Data and verification

- [`native-pages.csv`](../../../../docs/data/folio/native-pages.csv) has 583 page comparisons: 119 wins, 284 losses, 25 unresolved and 155 excluded for differing pixels.
- [`mirror-artifacts.csv`](../../../../docs/data/folio/mirror-artifacts.csv) lists the 93 archives of later gates, kept in the private corpus mirror, by size and SHA-256.
- [`docs/data/folio`](../../../../docs/data/folio) has one record per report with its revisions, archive digests, checks and source lines.
- `python3 -B scripts/docs.py --check` hashes every archive, recomputes the raw values and fails if a record, a page or a digest disagrees.

[native-render-020]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/native-render-020.md
[native-render-019]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/native-render-019.md
[native-render-018]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/native-render-018.md
[native-render-017]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/native-render-017.md
[native-render-016]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/native-render-016.md
[native-render-015]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/native-render-015.md
[native-render-014]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/native-render-014.md
[native-render-013]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/native-render-013.md
[native-render-012]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/native-render-012.md
[native-render-011]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/native-render-011.md
[w4-gate-37576d44]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-track-bs-37576d44-mac-gate.md
[w4-gate-ad4975b3]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-track-bo-ad4975b3-gate.md
[w4-gate-5b57c979]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-pion-rev-5b57c979-gate.md
[w4-gate-38caa7f2]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-pion-rev-38caa7f2-gate.md
[w4-gate-cd90f684]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-pion-rev-cd90f684-gate.md
[w4-gate-ef54fc95]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-pion-rev-ef54fc95-gate.md
[w4-gate-fbab9744]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-pion-rev-fbab9744-gate.md
[w4-gate-6057c1ee]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-pion-rev-6057c1ee-gate.md
[w4-gate-74ca0674]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-pion-rev-74ca0674-gate.md
[w4-gate-a2532568]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-pion-rev-a2532568-gate.md
[w4-gate-7a164387]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-pion-rev-7a164387-gate.md
[w4-gate-5222e4f0]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-pion-rev-5222e4f0-gate.md
[w4-gate-f6e58b89]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-pion-rev-f6e58b89-gate.md
[w4-render-alloc]: https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports/w4-render-alloc.md
<!-- docs:end:folio_reports -->
