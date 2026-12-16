# Native Folio 0.1.7 and sparse_strip 0.1.6

The release source is `d5838631c67e447538b5bb6a8e6d8026dfd30c7a` (Folio 0.1.7 and sparse_strip 0.1.6). A is `cb332355`, B is `3bb26f8b`, C is the release source. The builds use Pion `eddb5a0ea176b6c93850fad48b804008354ca557`, Linux x86-64, Ryzen 7 PRO 8845HS. H is Hayro O3, V is Vello CPU 0.3.0 u8. The PDF comparison covers 11 priority pages with identical output. The separate verification compares 77 complete B and C records.

C led H on 8/11 by point estimate and 7/11 by lower bound. C led V on 7/9 by point estimate and 7/9 by lower bound among nine matching modes. The different curved stroke stays outside that count.

- 4 (B → C) 0.5597 → 0.5381 ms (-3.86%). Paired B/C 1.0369. H/C 0.7696.
- 7 (B → C) 8.9572 → 8.9104 ms (-0.52%). Paired B/C 1.0066. H/C 0.6595.
- cold (B → C) 72.4842 → 68.8075 ms (-5.07%). Paired B/C 1.0340. V/C 0.6347.
- affine (B → C) 101.7463 → 113.0299 ms (+11.09%). Paired B/C 0.9414. V/C 0.5896.
- long (B → C) 31.9136 → 24.7748 ms (-22.37%). Paired B/C 1.3462. V/C 4.4252.
- stroke (B → C) 36.6073 → 35.5381 ms (-2.92%). Paired B/C 1.0252. V/C 1.9042.
- stroke (A → C) 31.3212 → 34.0037 ms (+8.56%). Paired A/C 1.0042.
- 70 (A → C) 52.2516 → 51.2708 ms (-1.88%). Paired A/C 1.0729.
- 41 (A → C) 487.1005 → 416.0960 ms (-14.58%). Paired A/C 1.0899.
- 44 (A → C) 41.2540 → 39.1088 ms (-5.20%). Paired A/C 1.0206.

- Reverse lower bounds above one (guard, both clocks checked) — none.
- Reverse lower bounds above one (pdf, both clocks checked) — none.
- Reverse lower bounds above one (strip, both clocks checked) — affine steady, affine cpu.
- Reverse lower bounds above one (stress, both clocks checked) — none.

The first affine triplets showed a slowdown on both clocks. Two further 31-round checks gave wall B/C of 1.023 and 1.002 and process CPU B/C of 1.021 and 1.010. Neither repeated the slowdown. A small regression remains possible. Cold and affine still trail Vello. Pages 4 and 7 still trail Hayro. Only 4 showed a clear improvement against B on both the original and repeat runs.

All 77 complete Pion records matched. Each of the four native/Wasm32 debug/release configurations passed 774 tests across eight packages. Eight Wasm32 smoke programs passed. Three eight-thread programs reported `wrong=0`. The workspace passed 11,133 tests. Public declarations were unchanged. Library checks found zero World uses or mutable global annotations. Catalog and dependency checks passed. Index verification retained four known warnings.

## Measurement protocol

All final timings used the shared advisory benchmark lock, CPU 12, one discarded round and 31 measured rounds. Pairs alternate. Triplets cycle through all six orders. Each PDF invocation rendered 16 times on 4, three on 41 and six elsewhere. Wall time in ms is the per-process mean after dropping the first render. The CLI checksums the first render. Strip wall time covers a complete 400-frame process, including the final hash. CPU is user plus system ms for the complete invocation from wait4. The Python launcher inflated the RSS floor in wait4. RSS is therefore the maximum across three separate /usr/bin/time invocations per implementation and case, with matching outputs and render counts. Rate is rendered pages or frames per second from the median wall time. Deltas compare medians. Ratios are geometric means of within-round ratios. LB is a one-sided 95% Student t bound on log ratios (30 df, per comparison). Reverse LB above one signals a slowdown. No multiplicity correction was applied. Bounds crossing one do not establish equivalence.

## Attribution before changing source

Each variant ran in its own alternating 31-pair batch against A, using the same clock definitions. The following ratios are variant/A, its lower bound and the reverse lower bound. The last column counts pairs in which the variant took longer.

| Variant | Case | Clock | A median | Variant min/median/p95 | Variant/A, LB, reverse LB | Slower |
|---|---|---|---:|---:|---:|---:|
| B | stroke | steady | 21.6174 | 19.6292/21.7810/32.5239 | 1.009679/0.973047/0.954481 | 17/31 |
| B | stroke | cpu | 21.4610 | 19.4750/21.6270/32.3360 | 1.009711/0.972980/0.954354 | 17/31 |
| B | 70 | steady | 36.3900 | 34.3820/36.3614/61.9990 | 1.022882/0.998416/0.954246 | 20/31 |
| B | 70 | cpu | 252.8010 | 239.4720/255.4050/410.8830 | 1.027714/1.008465/0.954809 | 24/31 |
| B | 41 | steady | 464.4235 | 453.9610/474.0890/730.6285 | 1.057024/1.017930/0.911062 | 27/31 |
| B | 41 | cpu | 1419.4650 | 1383.2350/1461.0550/2194.2870 | 1.049083/1.020802/0.927516 | 26/31 |
| nocache | stroke | steady | 20.7236 | 68.3207/74.0897/85.1981 | 3.592030/3.519252/0.272754 | 31/31 |
| nocache | stroke | cpu | 20.5690 | 68.1560/73.8960/84.9920 | 3.609481/3.536223/0.271425 | 31/31 |
| nocache | 70 | steady | 34.8630 | 34.4116/35.6268/38.6470 | 1.029287/1.015163/0.958214 | 24/31 |
| nocache | 70 | cpu | 244.0690 | 239.7420/251.2970/264.7040 | 1.027945/1.017687/0.963106 | 25/31 |
| nocache | 41 | steady | 455.8160 | 449.8055/483.2305/646.7255 | 1.039676/1.007121/0.931721 | 24/31 |
| nocache | 41 | cpu | 1420.1160 | 1368.5730/1477.5890/1896.9950 | 1.020635/0.991815/0.952116 | 23/31 |
| nodefer | stroke | steady | 21.9935 | 19.6590/21.9883/40.2724 | 0.992136/0.945269/0.960313 | 16/31 |
| nodefer | stroke | cpu | 21.8200 | 19.5160/21.8200/38.8200 | 1.009190/0.987923/0.970013 | 15/31 |
| nodefer | 70 | steady | 33.4048 | 33.3132/34.2794/37.9246 | 1.038206/1.022939/0.949037 | 28/31 |
| nodefer | 70 | cpu | 231.8020 | 230.5720/238.1750/257.9410 | 1.033919/1.019967/0.954142 | 28/31 |
| nodefer | 41 | steady | 461.5970 | 449.5660/488.4040/740.6355 | 1.041397/1.004015/0.925779 | 23/31 |
| nodefer | 41 | cpu | 1437.2280 | 1380.2190/1470.9360/2319.0610 | 1.047403/1.019058/0.928905 | 26/31 |
| norect | stroke | steady | 39.9837 | 21.7176/38.4592/61.9220 | 0.953777/0.888418/0.976615 | 13/31 |
| norect | stroke | cpu | 37.6270 | 21.5600/36.9140/42.9790 | 0.957150/0.925693/1.010433 | 13/31 |
| norect | 70 | steady | 44.8378 | 35.4906/46.9038/66.2392 | 0.975187/0.926525/0.974275 | 13/31 |
| norect | 70 | cpu | 317.8660 | 252.5800/336.0340/432.0390 | 1.013300/0.979331/0.953791 | 16/31 |
| norect | 41 | steady | 474.3485 | 441.8570/479.8715/573.3660 | 0.996190/0.970085/0.977518 | 16/31 |
| norect | 41 | cpu | 1440.2690 | 1348.7840/1474.6070/1657.4750 | 1.004413/0.975298/0.966748 | 12/31 |
| pre362 | 70 | steady | 38.2652 | 35.0532/38.2474/52.6648 | 1.008107/0.980242/0.964539 | 18/31 |
| pre362 | 70 | cpu | 264.6700 | 242.2400/270.4760/330.4860 | 0.996950/0.976884/0.982870 | 17/31 |
| pre362 | 41 | steady | 504.4925 | 443.3240/510.4555/792.5935 | 1.042360/0.998104/0.918629 | 17/31 |
| pre362 | 41 | cpu | 1541.0020 | 1357.9410/1601.9110/2233.3430 | 1.030872/1.009235/0.949691 | 22/31 |
| oldbrotli | 70 | steady | 34.4632 | 34.2670/35.2158/39.8164 | 1.025548/1.011709/0.961931 | 26/31 |
| oldbrotli | 70 | cpu | 238.2590 | 234.5380/241.1520/268.0200 | 1.016091/1.004632/0.973065 | 25/31 |
| oldbrotli | 41 | steady | 464.7300 | 449.3250/468.2190/645.1615 | 1.040374/1.013857/0.936694 | 24/31 |
| oldbrotli | 41 | cpu | 1413.7710 | 1364.2630/1430.4750/1880.8370 | 1.036574/1.017695/0.947146 | 24/31 |

The first three ablations disabled coverage admission, restored eager cubic inverses and restored uncached rectangle coverage respectively. The two additional controls are the parent of #362 (`4d5814e5`) and B with only Brotli restored from A. Disabling all snapshots includes the old small-path cache, so the stroke cost of that ablation measures both generations of caching.

A debugger reached no rect_render on 41 or stroke and no flatten_cubic on 70. Disabling rectangle reuse still moved timings on 41. The normalized instructions of nine hot functions were identical across seven builds. CalcProgram.run moved from 0x1789c0 to 0x17a520. B with the old Brotli placed it at 0x178ca0, matching the previous report. The pre-362 control already showed a CPU slowdown on 41. These data do not isolate one feature as a cause. Layout and shared-host variation remain possible contributors. The original stroke slowdown did not reach the lower-bound threshold in the new B batch.

## Changes

- The Type 4 calculator handles arithmetic and literal operands together where stack capacity and the current body allow it. This avoids intermediate stack writes and redispatch while preserving binary32 order and boolean flags.
- An alpha-only resample checks the full plane against a one-row shift and verifies the vertical Q15 identity range. Equal rows need only one horizontal pass. Each destination row retains its RGB bytes. A differing final byte takes the general path.
- Strip generation compares complete snapshot coordinates in pairs, packs consecutive line endpoints, shares cubic basis factors in offset error evaluation, writes one final scalar endpoint and advances packed tile keys by column. Ordered insertion neighbours skip the store. Repeated tile locations skip strip transitions.
- Thin horizontal rectangles can write one coverage lane. Clip intersection reuses products of exactly repeated spans. The four-row transpose handles identical columns directly. Disjoint opaque black fills write pixel pairs. The parser and SIMD runtime are unchanged.

## Equal-output PDF comparisons

| Case | Clock | B median | C min/median/p95 | Δ ms (%) | B/C, LB, reverse LB | H or V median | Reference/C, LB | Peak RSS MiB, B/C/ref | C rate |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 4 | wall | 0.5597 | 0.5091/0.5381/0.5805 | -0.0216 (-3.86%) | 1.036854/1.022800/0.951384 | 0.4131 | 0.7696/0.7612 | 4.45/4.30/6.62 | 1858.5 |
| 4 | cpu | 11.9880 | 10.9070/11.5000/12.2850 | -0.4880 (-4.07%) | 1.033728/1.020204/0.954716 | 10.5330 | 0.9167/0.9071 | 4.45/4.30/6.62 | — |
| 7 | wall | 8.9572 | 8.3078/8.9104/11.0852 | -0.0468 (-0.52%) | 1.006565/0.973062/0.960410 | 5.9262 | 0.6595/0.6383 | 7.47/7.51/8.08 | 112.2 |
| 7 | cpu | 59.9380 | 55.5970/59.9510/73.1840 | +0.0130 (+0.02%) | 1.016191/0.983066/0.951989 | 40.9390 | 0.6871/0.6694 | 7.47/7.51/8.08 | — |
| 18 | wall | 8.4660 | 7.8492/8.6322/11.0162 | +0.1662 (+1.96%) | 0.980532/0.953767/0.992017 | 9.2802 | 1.0881/1.0610 | 14.36/14.46/19.22 | 115.8 |
| 18 | cpu | 73.4770 | 68.8180/74.8500/95.0520 | +1.3730 (+1.87%) | 0.981172/0.962677/0.999978 | 78.1570 | 1.0339/1.0141 | 14.36/14.46/19.22 | — |
| 31 | wall | 5.8232 | 5.5426/5.9098/7.1316 | +0.0866 (+1.49%) | 1.005124/0.971552/0.961672 | 6.0341 | 1.0053/0.9753 | 13.23/13.16/15.43 | 169.2 |
| 31 | cpu | 54.7810 | 52.0620/55.2700/65.6610 | +0.4890 (+0.89%) | 1.008439/0.977187/0.960900 | 54.2690 | 0.9670/0.9414 | 13.23/13.16/15.43 | — |
| 32 | wall | 4.0870 | 3.9124/4.1222/4.9922 | +0.0352 (+0.86%) | 0.980339/0.960967/0.999898 | 4.1782 | 0.9996/0.9770 | 11.38/11.18/12.55 | 242.6 |
| 32 | cpu | 40.5120 | 38.4550/40.2450/48.1750 | -0.2670 (-0.66%) | 0.990992/0.970849/0.988578 | 40.0140 | 0.9877/0.9676 | 11.38/11.18/12.55 | — |
| 33 | wall | 0.7280 | 0.6442/0.7220/0.8668 | -0.0060 (-0.82%) | 1.005152/0.958951/0.949146 | 1.0966 | 1.4850/1.4346 | 9.79/9.70/11.45 | 1385.0 |
| 33 | cpu | 20.9610 | 19.8570/21.2140/22.6380 | +0.2530 (+1.21%) | 1.011494/0.991198/0.968800 | 21.9870 | 1.0430/1.0302 | 9.79/9.70/11.45 | — |
| 39 | wall | 1.4800 | 1.3546/1.4782/1.6570 | -0.0018 (-0.12%) | 0.993832/0.969915/0.981991 | 3.0172 | 2.0074/1.9484 | 10.07/10.37/12.80 | 676.5 |
| 39 | cpu | 25.3270 | 23.9320/25.0740/27.1750 | -0.2530 (-1.00%) | 1.004828/0.990133/0.980641 | 32.6900 | 1.3052/1.2808 | 10.07/10.37/12.80 | — |
| 42 | wall | 4.0562 | 3.8000/4.0192/6.8296 | -0.0370 (-0.91%) | 1.011200/0.987098/0.965353 | 5.2950 | 1.2839/1.2443 | 11.99/11.99/13.92 | 248.8 |
| 42 | cpu | 49.0010 | 44.4890/47.7690/75.3260 | -1.2320 (-2.51%) | 1.003673/0.990790/0.983551 | 52.8460 | 1.0578/1.0419 | 11.99/11.99/13.92 | — |
| 66 | wall | 18.4292 | 14.2342/18.9048/25.7542 | +0.4756 (+2.58%) | 1.000319/0.972886/0.972265 | 19.5598 | 1.0632/1.0354 | 14.41/14.38/20.25 | 52.9 |
| 66 | cpu | 139.7280 | 107.8020/147.2090/185.6980 | +7.4810 (+5.35%) | 0.998898/0.976052/0.978208 | 145.6750 | 1.0300/1.0105 | 14.41/14.38/20.25 | — |
| 67 | wall | 20.1690 | 16.3490/20.3564/37.6626 | +0.1874 (+0.93%) | 0.962881/0.916422/0.988439 | 22.5380 | 1.0656/1.0290 | 14.46/14.45/20.26 | 49.1 |
| 67 | cpu | 151.2060 | 124.2330/157.4170/184.0930 | +6.2110 (+4.11%) | 0.975861/0.943935/0.991211 | 163.9530 | 1.0320/1.0060 | 14.46/14.45/20.26 | — |
| 68 | wall | 19.4228 | 14.5964/20.6956/25.6512 | +1.2728 (+6.55%) | 0.981229/0.943027/0.979452 | 21.5588 | 1.1167/1.0630 | 14.36/14.56/20.20 | 48.3 |
| 68 | cpu | 151.5080 | 113.5760/158.1350/174.7040 | +6.6270 (+4.37%) | 0.995535/0.968874/0.977584 | 160.4340 | 1.0585/1.0245 | 14.36/14.56/20.20 | — |

## Guards against A

| Case | Clock | A median | C min/median/p95 | Δ ms (%) | A/C, LB, reverse LB | H or V median | Reference/C, LB | Peak RSS MiB, A/C/ref | C rate |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| stroke | wall | 31.3212 | 23.3386/34.0037/40.6793 | +2.6825 (+8.56%) | 1.004167/0.960246/0.952293 | — | — | 2.89/2.82 | 11763.4 |
| stroke | cpu | 30.2050 | 23.1450/33.7810/39.2750 | +3.5760 (+11.84%) | 0.986937/0.958600/0.984144 | — | — | 2.89/2.82 | — |
| 70 | wall | 52.2516 | 32.6408/51.2708/103.1868 | -0.9808 (-1.88%) | 1.072901/1.002273/0.870695 | — | — | 31.60/31.54 | 19.5 |
| 70 | cpu | 344.8430 | 230.8060/339.8510/476.0850 | -4.9920 (-1.45%) | 1.043678/1.006859/0.924348 | — | — | 31.60/31.54 | — |
| 41 | wall | 487.1005 | 383.0575/416.0960/1354.8050 | -71.0045 (-14.58%) | 1.089858/1.003712/0.845024 | — | — | 19.21/19.14 | 2.4 |
| 41 | cpu | 1467.9760 | 1169.4700/1280.1130/1963.3710 | -187.8630 (-12.80%) | 1.145261/1.113795/0.849173 | — | — | 19.21/19.14 | — |
| 44 | wall | 41.2540 | 34.7990/39.1088/65.9330 | -2.1452 (-5.20%) | 1.020644/0.938254/0.900682 | — | — | 24.18/24.40 | 25.6 |
| 44 | cpu | 285.2730 | 253.6590/289.8880/422.4350 | +4.6150 (+1.62%) | 0.999220/0.952159/0.953646 | — | — | 24.18/24.40 | — |

## Standard 400-frame modes

| Case | Clock | B median | C min/median/p95 | Δ ms (%) | B/C, LB, reverse LB | H or V median | Reference/C, LB | Peak RSS MiB, B/C/ref | C rate |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| cold | wall | 72.4842 | 57.9871/68.8075/93.9145 | -3.6767 (-5.07%) | 1.033992/0.990702/0.926635 | 44.2622 | 0.6347/0.6077 | 2.77/2.77/3.49 | 5813.3 |
| cold | cpu | 72.2430 | 57.7960/68.5480/93.6360 | -3.6950 (-5.11%) | 1.033880/0.990609/0.926750 | 44.0400 | 0.6336/0.6067 | 2.77/2.77/3.49 | — |
| affine | wall | 101.7463 | 72.9329/113.0299/177.8647 | +11.2836 (+11.09%) | 0.941435/0.898988/1.014317 | 68.6921 | 0.5896/0.5646 | 2.88/2.76/3.51 | 3538.9 |
| affine | cpu | 101.4730 | 72.6380/112.2080/128.3460 | +10.7350 (+10.58%) | 0.945014/0.911140/1.020255 | 66.8520 | 0.5931/0.5738 | 2.88/2.76/3.51 | — |
| long | wall | 31.9136 | 16.2910/24.7748/32.0584 | -7.1389 (-22.37%) | 1.346202/1.275557/0.703849 | 99.9241 | 4.4252/4.2363 | 3.51/3.38/3.84 | 16145.5 |
| long | cpu | 31.5280 | 15.9450/24.5840/31.6100 | -6.9440 (-22.02%) | 1.331853/1.285914/0.724935 | 99.6690 | 4.4423/4.2658 | 3.51/3.38/3.84 | — |
| stroke | wall | 36.6073 | 24.6371/35.5381/44.1242 | -1.0692 (-2.92%) | 1.025163/0.993966/0.945770 | 65.5471 | 1.9042/1.8588 | 2.83/2.82/3.60 | 11255.5 |
| stroke | cpu | 36.1740 | 24.4730/35.3130/43.5810 | -0.8610 (-2.38%) | 1.021533/0.991591/0.950228 | 65.2830 | 1.9080/1.8628 | 2.83/2.82/3.60 | — |
| fill | wall | 26.2939 | 23.7283/25.9270/32.4010 | -0.3669 (-1.40%) | 1.005964/0.990348/0.978640 | 61.7005 | 2.3529/2.3034 | 2.68/2.87/3.58 | 15427.9 |
| fill | cpu | 26.0800 | 23.5150/25.7190/31.2900 | -0.3610 (-1.38%) | 1.006826/0.991202/0.977807 | 61.4220 | 2.3678/2.3182 | 2.68/2.87/3.58 | — |
| clip | wall | 38.1676 | 32.0292/35.4227/48.8626 | -2.7450 (-7.19%) | 1.053206/1.015776/0.915737 | 61.7801 | 1.7217/1.6571 | 2.87/2.87/3.54 | 11292.2 |
| clip | cpu | 37.9830 | 31.8570/35.2120/48.6490 | -2.7710 (-7.30%) | 1.054122/1.016578/0.914869 | 61.5480 | 1.7255/1.6605 | 2.87/2.87/3.54 | — |
| raster | wall | 8.1556 | 7.4959/8.3378/9.4099 | +0.1822 (+2.23%) | 1.024069/0.987743/0.941858 | 14.4600 | 1.7474/1.6985 | 2.77/2.76/3.46 | 47974.2 |
| raster | cpu | 7.9940 | 7.3120/8.1760/9.2600 | +0.1820 (+2.28%) | 1.024435/0.987355/0.940816 | 14.2850 | 1.7616/1.7114 | 2.77/2.76/3.46 | — |
| alias | wall | 17.4410 | 15.0873/17.1146/25.5769 | -0.3264 (-1.87%) | 1.018094/0.971275/0.937058 | 42.2989 | 2.4796/2.3900 | 2.80/2.70/3.58 | 23371.9 |
| alias | cpu | 17.2530 | 14.9080/16.9450/25.3590 | -0.3080 (-1.79%) | 1.018148/0.970882/0.936579 | 42.1100 | 2.4934/2.4028 | 2.80/2.70/3.58 | — |
| blend | wall | 86.9482 | 58.0669/88.4373/149.4591 | +1.4891 (+1.71%) | 1.014293/0.952018/0.925376 | 127.4074 | 1.4626/1.3760 | 3.00/3.00/3.54 | 4523.0 |
| blend | cpu | 83.4030 | 57.8730/82.7930/88.9570 | -0.6100 (-0.73%) | 1.006699/0.974864/0.961932 | 119.5000 | 1.4716/1.4427 | 3.00/3.00/3.54 | — |
| stroke-curves | wall | 34.2433 | 24.7127/32.6266/45.2600 | -1.6167 (-4.72%) | 0.995853/0.934247/0.942043 | — | — | 2.79/2.73/3.84 | 12259.9 |
| stroke-curves | cpu | 32.9580 | 24.4860/31.5880/40.8610 | -1.3700 (-4.16%) | 0.992592/0.951486/0.965741 | — | — | 2.79/2.73/3.84 | — |

## Additional 400-frame cases

The two lengths count points before the closing verb. Moving translates the standard path by frame/64 pixels in x. Competing draws three copies offset by (0,0), (1,1) and (2,2) each frame. Each path competes for the same 433,152-byte payload budget. The 4,098-point path exceeds admission, while a changing transform prevents cache hits. These separate drivers leave the ten standard modes unchanged.

| Case | Clock | B median | C min/median/p95 | Δ ms (%) | B/C, LB, reverse LB | H or V median | Reference/C, LB | Peak RSS MiB, B/C/ref | C rate |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| long4095 | wall | 28.0101 | 15.9651/20.6814/29.9895 | -7.3287 (-26.16%) | 1.308667/1.216783/0.710485 | 105.0071 | 4.8836/4.5969 | 3.35/3.41/3.90 | 19341.1 |
| long4095 | cpu | 27.6610 | 15.8100/20.4860/28.3970 | -7.1750 (-25.94%) | 1.311780/1.249734/0.726266 | 104.6170 | 4.9728/4.7137 | 3.35/3.41/3.90 | — |
| long4098 | wall | 127.9996 | 108.3638/124.0889/161.9055 | -3.9107 (-3.06%) | 1.024887/0.996894/0.949067 | 84.7537 | 0.7079/0.6806 | 3.18/3.12/3.95 | 3223.5 |
| long4098 | cpu | 127.7620 | 108.1570/123.7720/161.6040 | -3.9900 (-3.12%) | 1.021154/0.994932/0.954137 | 84.5130 | 0.7078/0.6805 | 3.18/3.12/3.95 | — |
| moving | wall | 119.0636 | 101.0271/117.4241/188.0156 | -1.6395 (-1.38%) | 1.016533/0.975562/0.944088 | 84.1927 | 0.7222/0.7031 | 3.41/3.40/4.03 | 3406.5 |
| moving | cpu | 118.8410 | 100.7920/117.1930/187.7340 | -1.6480 (-1.39%) | 1.016693/0.975690/0.943915 | 83.9970 | 0.7218/0.7028 | 3.41/3.40/4.03 | — |
| competing | wall | 228.9858 | 216.6725/223.8626/268.0971 | -5.1233 (-2.24%) | 1.019949/0.992836/0.954379 | 213.5319 | 0.9397/0.9161 | 3.60/3.59/3.89 | 1786.8 |
| competing | cpu | 228.6150 | 216.1440/223.5810/267.7900 | -5.0340 (-2.20%) | 1.019757/0.992727/0.954633 | 213.2290 | 0.9397/0.9161 | 3.60/3.59/3.89 | — |

## Replication and limits

The initial affine batch ran with a B median of 101.75 ms. Later B medians were 68.97 and 71.54 ms. The first repeat alternated B and C. The second rotated them with an intermediate diagnostic build. Only B and C enter this table. Each block includes a discarded warm-up and 31 measured rounds. These post hoc comparisons stay separate from the primary results.

| Block | Case | Clock | B median | C min/median/p95 | Δ ms (%) | B/C, LB, reverse LB |
|---|---|---|---:|---:|---:|---:|
| recheck | affine | steady | 68.9661 | 62.5398/66.6331/89.2663 | -2.3330 (-3.38%) | 1.023051/0.990479/0.946348 |
| recheck | affine | cpu | 68.7690 | 62.3400/66.4120/89.0400 | -2.3570 (-3.43%) | 1.020886/0.988716/0.948674 |
| recheck | cold | steady | 56.4641 | 51.8945/55.8352/65.1028 | -0.6289 (-1.11%) | 1.012626/0.989151/0.964639 |
| recheck | cold | cpu | 56.2720 | 51.7190/55.6150/64.9080 | -0.6570 (-1.17%) | 1.012653/0.989215/0.964649 |
| recheck | 4 | steady | 0.5901 | 0.5190/0.5716/0.6385 | -0.0185 (-3.14%) | 1.036747/1.006850/0.936740 |
| recheck | 4 | cpu | 12.5290 | 10.9530/12.1410/13.3570 | -0.3880 (-3.10%) | 1.029613/1.003899/0.946983 |
| recheck | 7 | steady | 8.4950 | 8.2182/8.4824/9.1176 | -0.0126 (-0.15%) | 1.009443/0.992794/0.974305 |
| recheck | 7 | cpu | 57.0320 | 55.2740/56.7220/61.3170 | -0.3100 (-0.54%) | 1.012139/0.998487/0.974680 |
| recheck | 18 | steady | 8.5462 | 7.7606/8.4058/10.4332 | -0.1404 (-1.64%) | 0.997776/0.973441/0.977786 |
| recheck | 18 | cpu | 73.8470 | 68.8140/74.0290/89.3740 | +0.1820 (+0.25%) | 1.001529/0.980878/0.977886 |
| recheck | 32 | steady | 4.1242 | 3.9912/4.1624/4.8278 | +0.0382 (+0.93%) | 1.001576/0.984690/0.981594 |
| recheck | 32 | cpu | 40.6270 | 38.6630/40.3850/44.6880 | -0.2420 (-0.60%) | 1.003196/0.989851/0.983555 |
| diagnose | affine | steady | 71.5410 | 61.4193/68.5840/106.5853 | -2.9570 (-4.13%) | 1.001723/0.953997/0.950717 |
| diagnose | affine | cpu | 71.2480 | 61.2390/68.3920/105.8930 | -2.8560 (-4.01%) | 1.010432/0.970406/0.950473 |
| diagnose | cold | steady | 60.1053 | 55.3381/64.3958/92.0346 | +4.2906 (+7.14%) | 1.002050/0.952115/0.948224 |
| diagnose | cold | cpu | 59.8930 | 55.1420/63.7980/89.5880 | +3.9050 (+6.52%) | 0.995010/0.950040/0.959593 |

The first affine batch gave C/B lower bounds of 1.0143 wall and 1.0203 CPU. For sensitivity only, combining all 93 pairs after observing the initial signal gives B/C of 0.9881 wall and 0.9915 CPU, with reverse lower bounds of 0.9872 and 0.9873. These pooled figures cannot replace a prespecified comparison. On row 18 the first reverse CPU bound was 0.999978, very close to one. The repeat did not show a clear slowdown. The earlier stroke signal against A remains uncertain despite the new guard passing.

For the additional paths the V/C wall ratio fell from 4.884 at 4,095 points to 0.708 at 4,098. Translating the path each frame gave 0.722. Three competitors gave 0.940. The static-path speedup depends on admission and reuse.

As a separate stdout check, scripts/bench_compare.py ran one warm-up and five rounds per standard mode. It compared B and C on every mode and included V on the nine matching modes. The 400-frame curved stroke differed from V on 5 of 65,536 pixels, with maximum channel delta 1. B and C matched exactly.

## Last-frame RGBA SHA-256

| Case | B = C | V |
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

## PDF verification

Inputs follow the [014 table](native-render-014.md). Each digest was checked against the corpus manifest or custom_expected.tsv (47). The comparison includes geometry, logical dimensions, RGBA hash and status.

| Row | px | Page | Size | B = C RGBA SHA-256 | Status |
|---|---:|---:|---|---|---|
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
