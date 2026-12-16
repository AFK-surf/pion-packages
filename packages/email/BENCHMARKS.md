# Email 0.1.8 with crypto 0.8.7

With a reused keypair, Pion built, signed and verified 2,000 emails in **323.743 ms wall / 301.603 ms CPU** at the median. Go took 368.370 / 348.483 ms. Paired Go/Pion ratios were **1.1555× wall** (95% CI 1.0751–1.2418, one-sided LB95 1.0883) and **1.1496× CPU** (1.1153–1.1851, LB95 1.1210). The seed API still trailed Go at 0.9677× / 0.9655×. Independent signing and verification also trailed Go. The end-to-end advantage comes from lower DKIM overhead around the cryptographic operations.

Against email 0.1.7 and crypto 0.8.6, median W3 fell 80.089 ms (19.83%) wall and 57.482 ms (16.01%) CPU. The field changes account for the demonstrated time gain. The email changes alone saved 1.04 MB managed and 2.88 MB backing allocations, with inconclusive timing. W1 reached 1.2431× / 1.1953× against Rust and W2 reached 6.2850× / 6.4342× against Go.

## Measurement

Linux x86-64, Ryzen 7 PRO 8845HS, compiler `7174faf9` release, Go 1.24.4 with GOMAXPROCS=1, Rust 1.100.0 release. The run started 2026-12-16 16:40:32 UTC with load 25.56 / 25.95 / 23.13 and ended 16:42:56 with load 32.85 / 27.81 / 24.17. CPU 6 shares a core with CPU 14. The cooperative benchmark lock and affinity leave both exposed to other host work, including concurrent tests. Compare within this run only.

We used `scripts/bench_compare.py` run_once, its Linux wait4 RSS helper and the change in child user + system time. Both clocks include process startup and wrapper overhead. Each workload rotated the first driver each round. All 651 stdout hashes matched their respective workload across 31 rounds, including one discarded warmup. No other exclusions. Each pair uses 30 log time ratios, reporting the exponentiated mean, two-sided Student t 95% CI and one-sided 95% lower bound (29 df). Ratios are left/right, so values above one favor the right. Changes are right minus left medians relative to left. Times below are min/median/nearest-rank p95. RSS is the maximum across measured runs.

- Base is `d8d50f82`, new is `8806e991`, and cryptoOnly uses the base with just the new field source. W3 uses the unchanged drivers. Both reuse a keypair except baseSeed and newSeed, which derive the signing key per message. Each seed result pairs with the same Go observation as the reused-key comparison.
- Pion uses EmailBuilder, a fixed timestamp, a supplied verification key and strict point checks. Go writes the message bytes directly, signs with go-msgauth 0.7.0, looks up the key via a TXT callback and recomputes the canonical body hash for the checksum. The checksum covers raw messages, verified domains, signed header counts and body hashes. Signed headers can differ. The build control hashes just the raw messages.
- Independent controls use seed bytes 1 through 32, one keypair and SHA-256(seed) as a fixed 32-byte message. Each process makes one initial signature, then signs or verifies 2,000 times and hashes all 64 signature bytes per iteration. Verification reuses the same valid signature. Fixed input avoids construction costs and differs from the varying W3 digests.
- W1 parses 250 MIME messages 20 times against Rust mail-parser 0.9.4. W2 parses 100,000 address lists and dates against Go net/mail. W2 CPU rose 2.426 ms (2.01%) from base, with an interval spanning one.

| Work | Driver | Wall ms | CPU ms | ns/op wall | Peak MiB |
|---|---|---:|---:|---:|---:|
| W3 | new | 276.273/323.743/506.767 | 274.713/301.603/411.881 | 161871.3 | 1.95 |
| W3 | Go | 317.717/368.370/702.667 | 316.578/348.483/477.980 | 184184.9 | 10.91 |
| W3 | baseSeed | 416.898/456.938/704.596 | 402.672/436.851/562.889 | 228469.1 | 1.92 |
| W3 | newSeed | 349.130/395.842/590.510 | 337.457/359.283/454.038 | 197920.9 | 1.95 |
| W3 | cryptoOnly | 269.390/329.119/455.469 | 268.756/296.180/379.370 | 164559.3 | 1.95 |
| W3 | base | 316.935/403.831/621.032 | 315.782/359.085/493.860 | 201915.6 | 1.94 |
| W1 | new | 28.191/39.821/57.621 | 27.721/37.222/44.535 | 7964.3 | 2.66 |
| W1 | Rust | 36.130/50.395/71.250 | 35.657/44.541/50.933 | 10079.0 | 2.76 |
| W1 | base | 33.250/41.305/80.146 | 32.308/38.098/41.586 | 8261.0 | 2.69 |
| W2 | new | 103.090/130.388/267.262 | 101.379/123.397/172.814 | 1303.9 | 2.20 |
| W2 | Go | 722.416/847.467/1261.457 | 719.152/786.828/985.698 | 8474.7 | 11.90 |
| W2 | base | 114.165/130.989/232.339 | 112.768/120.971/145.513 | 1309.9 | 2.19 |
| sign | new | 68.715/79.677/144.649 | 67.093/76.758/110.173 | 39838.7 | 1.80 |
| sign | Go | 51.070/62.469/87.082 | 50.121/58.615/75.798 | 31234.5 | 3.69 |
| sign | base | 74.604/89.170/126.483 | 73.557/86.627/109.501 | 44585.2 | 1.80 |
| verify | new | 156.581/179.485/288.211 | 148.467/168.562/216.203 | 89742.4 | 1.80 |
| verify | Go | 109.432/133.784/187.199 | 108.415/124.892/154.996 | 66892.0 | 2.05 |
| verify | base | 198.171/220.994/300.761 | 195.096/210.323/259.613 | 110497.1 | 1.80 |
| build | new | 6.944/9.949/14.356 | 6.327/8.084/10.086 | 4974.7 | 1.75 |
| build | Go | 9.187/12.297/24.410 | 8.496/10.409/17.021 | 6148.5 | 4.30 |
| build | base | 6.826/9.491/19.018 | 6.358/8.024/11.182 | 4745.3 | 1.80 |

| Work | Left / right | Δ wall ms | Wall ratio, CI and LB | Δ CPU ms | CPU ratio, CI and LB |
|---|---|---:|---|---:|---|
| W3 | base/new | -80.089 (-19.83%) | 1.2168 [1.1392, 1.2997] ≥ 1.1520 | -57.482 (-16.01%) | 1.1922 [1.1749, 1.2097] ≥ 1.1778 |
| W3 | Go/new | -44.627 (-12.11%) | 1.1555 [1.0751, 1.2418] ≥ 1.0883 | -46.880 (-13.45%) | 1.1496 [1.1153, 1.1851] ≥ 1.1210 |
| W3 | baseSeed/newSeed | -61.096 (-13.37%) | 1.1883 [1.1338, 1.2455] ≥ 1.1428 | -77.568 (-17.76%) | 1.2022 [1.1737, 1.2313] ≥ 1.1785 |
| W3 | Go/newSeed | +27.472 (+7.46%) | 0.9677 [0.8981, 1.0427] ≥ 0.9095 | +10.800 (+3.10%) | 0.9655 [0.9392, 0.9926] ≥ 0.9436 |
| W3 | base/cryptoOnly | -74.713 (-18.50%) | 1.2283 [1.1424, 1.3207] ≥ 1.1565 | -62.905 (-17.52%) | 1.2161 [1.1933, 1.2392] ≥ 1.1972 |
| W3 | cryptoOnly/new | -5.376 (-1.63%) | 0.9906 [0.9280, 1.0575] ≥ 0.9383 | +5.423 (+1.83%) | 0.9804 [0.9578, 1.0034] ≥ 0.9616 |
| W3 | Go/base | +35.462 (+9.63%) | 0.9496 [0.8732, 1.0327] ≥ 0.8857 | +10.602 (+3.04%) | 0.9643 [0.9318, 0.9980] ≥ 0.9372 |
| W1 | base/new | -1.484 (-3.59%) | 1.0728 [1.0041, 1.1463] ≥ 1.0154 | -0.876 (-2.30%) | 1.0227 [1.0010, 1.0449] ≥ 1.0046 |
| W1 | Rust/new | -10.574 (-20.98%) | 1.2431 [1.1602, 1.3321] ≥ 1.1738 | -7.319 (-16.43%) | 1.1953 [1.1633, 1.2282] ≥ 1.1687 |
| W2 | base/new | -0.601 (-0.46%) | 1.0059 [0.9168, 1.1037] ≥ 0.9313 | +2.426 (+2.01%) | 0.9831 [0.9376, 1.0309] ≥ 0.9451 |
| W2 | Go/new | -717.079 (-84.61%) | 6.2850 [5.8702, 6.7291] ≥ 5.9385 | -663.431 (-84.32%) | 6.4342 [6.1862, 6.6922] ≥ 6.2275 |
| sign | base/new | -9.493 (-10.65%) | 1.0883 [1.0282, 1.1519] ≥ 1.0381 | -9.869 (-11.39%) | 1.1117 [1.0791, 1.1453] ≥ 1.0845 |
| sign | Go/new | +17.208 (+27.55%) | 0.7457 [0.6916, 0.8041] ≥ 0.7004 | +18.143 (+30.95%) | 0.7686 [0.7378, 0.8007] ≥ 0.7430 |
| verify | base/new | -41.509 (-18.78%) | 1.2161 [1.1550, 1.2803] ≥ 1.1651 | -41.761 (-19.86%) | 1.2548 [1.2143, 1.2966] ≥ 1.2211 |
| verify | Go/new | +45.701 (+34.16%) | 0.7138 [0.6801, 0.7491] ≥ 0.6857 | +43.670 (+34.97%) | 0.7408 [0.7255, 0.7564] ≥ 0.7281 |
| build | base/new | +0.459 (+4.83%) | 1.0037 [0.9108, 1.1061] ≥ 0.9259 | +0.059 (+0.74%) | 0.9982 [0.9505, 1.0484] ≥ 0.9584 |
| build | Go/new | -2.348 (-19.09%) | 1.2633 [1.1392, 1.4009] ≥ 1.1593 | -2.325 (-22.34%) | 1.2969 [1.2353, 1.3617] ≥ 1.2455 |

### Stdout SHA-256

- W3 `22223d47651049b1e97bcb09f9a11326f3dc32ac91d74fb790a04d19fabe7eda`
- W1 `38ce7a358e162dc3d24eac354cec116c69bb18e9285ee0bf01e87773ce8a59d4`
- W2 `1d0df93f8a814b8bdecfc1a80825b48d26caeb67c3cbcdbbc9c5835608d786a6`
- sign `5ed62f7e1a610c0395e63659d0c81078fe98442ab1afeaedf2f200ab3f02ac35`
- verify `5ed62f7e1a610c0395e63659d0c81078fe98442ab1afeaedf2f200ab3f02ac35`
- build `e301bfe39b675a15260c8db6040320424e4c7648a1b88e4a07f0cc5fd284c215`

## In-process stage breakdown

Separate instrumented release builds recorded monotonic elapsed time inside the original W3 loops. Each cell is the median in ms over ten runs after one warmup, with the same W3 output checked each time. These runs used the lock and CPU 6 under different host load. They include timer overhead and scheduling interruptions. Independent medians need not sum, and these times are separate from the formal pairs.

| Driver | Build | DKIM excluding Ed25519 | Sign | Verify | DKIM including Ed25519 |
|---|---:|---:|---:|---:|---:|
| base | 12.816 | 68.487 | 142.466 | 330.556 | 542.751 |
| new | 11.109 | 56.809 | 127.407 | 243.209 | 426.665 |
| go | 8.539 | 215.216 | 98.976 | 169.831 | 488.652 |

Build ends when raw bytes are ready. DKIM spans signing through verification, excluding the benchmark checksum. We subtract the two timed Ed25519 calls per run to isolate parsing, canonicalization, hashes, header handling, key lookup and other library overhead. Go uses a signing goroutine. Its measured signing interval covers the signer call, with coordination included in the residual. The additional Go checksum digest falls outside this table and inside the formal measurement.

## Allocation, code generation and checks

Separate alloc/RC profiles measured 34.892 → 30.925 MB managed (−3.967 MB, −11.37%), 406,143 → 342,154 allocations (−15.76%) and 31.160 → 28.280 MB backing (−9.24%). The crypto-only build used 31.965 MB managed and 31.160 MB backing. DKIM writes substrings directly, reserves header space and parses tag views before materializing owned fields. Signature parsing dropped from 2.768 to 1.856 MB. Field serialization fell from 2.000 to 0.160 MB by using reduced limbs for zero and parity. Native SSA shows five → three null result-buffer calls to fe51_mul, all remaining calls in point decoding (0.832 → 0.576 MB attributed to the multiply).

CPU profiles collected only 103 base and 72 new samples. Multiply plus square accounted for 59.22% → 51.39% of self samples and selection for 3.88% → 4.17%. These shares are descriptive. Shifting operands by 8 and 5 maps the radix-51 boundary onto bit 64. The native multiply body has 171 mov instructions versus 283 before, and 5 wide masks versus 30. Doubling stores completed coordinates directly. Selection swaps and negates scalar limbs after the full eight-entry scan. Table bounds checks remain on public offsets. A trial expanding verification addition increased total managed allocation to 70.80 MB through caller boxing and was discarded.

Native and Wasm32 CT SSA checks passed. Lean extraction was byte-identical for crypto (40 functions), email (11), mime (12) and extracted dependencies. Crypto 360/360 and email 22/22 passed in all four target/build combinations, including 210 Ed25519 Wycheproof vectors. The slow test passed and eight threads reported zero mismatches over four rounds. Workspace dev passed 11,299 native and 11,295 Wasm32 tests.

SHA-256-only binaries stayed at 29.056 KB native and 13.320 KB Wasm32 (0% change). Both lack the complete 30,720-byte signing and 7,680-byte verification tables present in the crypto smoke binaries. The latter moved from 541.192 to 540.752 KB native (−0.440 KB, −0.081%) and 305.114 to 305.224 KB Wasm32 (+0.110 KB, +0.036%). Sizes use decimal KB and MB.

---

# Email 0.1.6 with crypto 0.8.6

With one Ed25519 keypair per 2,000 emails, W3 took **384.202 ms wall and 344.426 ms CPU** at the median. Go took 395.662 and 346.452 ms. Paired Go/Pion ratios were **1.035× wall** and **1.020× CPU**. Both intervals cross 1 and both one-sided lower bounds fall below 1. This run does not establish parity or a lead. The per-message seed API reached **0.760× wall** and **0.831× CPU** against the same Go run.

Relative to 0.1.5, reuse reduced median wall time by 137.225 ms (26.32%) and CPU by 75.757 ms (18.03%). The seed path changed by +28.236 ms (+5.42%) wall and −1.483 ms (−0.35%) CPU. Both seed comparisons with 0.1.5 are inconclusive. W1 median wall rose 0.161 ms (0.55%) and W2 fell 0.452 ms (0.50%). Neither guard showed a statistically significant change on either clock.

## Work and measurement

Linux x86-64, Ryzen 7 PRO 8845HS, Pion `eddb5a0e` release, Go 1.24.4, Rust 1.100.0 release. The run started at 14:45:34 UTC and ended at 14:47:24 UTC on 2026-12-16. Load averages went from 29.66 / 19.50 / 16.00 to 26.89 / 21.94 / 17.30. CPU 6 shares core 6 with CPU 14. The shared host was heavily loaded. A cooperative flock and `taskset -c 6` do not isolate either sibling from other work. Compare within this run only.

One warmup per implementation and workload preceded 31 measured rounds rotating the starting implementation each round. We used `scripts/bench_compare.py` run_once with the Linux wait4 helper, elapsed wall time and the change in RUSAGE_CHILDREN user plus system time, including startup and wrapper cost. No samples were removed. Ratios are geometric means of paired left/right times. We exponentiate two-sided 95% Student t intervals and one-sided 95% lower bounds on mean log ratios (30 df). Median changes are right minus left, relative to left.

- `base` is 0.1.5 at `15a6c804`. `new` is `ab620bbe`. W3 also includes `reuse`, a diagnostic build with only the keypair API and driver change, and `seed`, the same final binary as new with `w3_dkim_seed`. Base and seed derive a verification key once and a signing key for each message. Reuse and new use a single keypair throughout, as does Go (`gob`).
- W3 builds, signs and verifies 2,000 messages with relaxed/relaxed DKIM. Pion uses EmailBuilder, a fixed timestamp, a supplied public key and strict point checks. Go builds raw bytes directly, uses go-msgauth 0.7.0 with a TXT callback and recomputes the body digest for the checksum. Both hash raw messages, verified domains, signed header counts and body digests. Signed headers can differ across languages.
- W1 parses 250 MIME messages 20 times and hashes subjects, text, HTML and attachments. Rust mail-parser 0.9.4 can borrow slices while Pion owns decoded fields. W2 parses 100,000 address lists and dates, hashing flattened addresses and timestamps against Go net/mail. These short Pion processes serve as regression guards.

## Paired comparisons

| Work | Clock | Left / right | Median Δ ms (%) | Ratio [95% CI] LB95 |
|---|---|---|---:|---:|
| W3 | wall | base / new | -137.225 (-26.32%) | 1.308 [1.218, 1.405] 1.233 |
| W3 | wall | gob / new | -11.460 (-2.90%) | 1.035 [0.944, 1.136] 0.959 |
| W3 | wall | base / seed | +28.236 (+5.42%) | 0.960 [0.848, 1.087] 0.866 |
| W3 | wall | reuse / new | -43.504 (-10.17%) | 1.107 [1.008, 1.216] 1.024 |
| W3 | wall | seed / new | -165.461 (-30.10%) | 1.362 [1.244, 1.493] 1.263 |
| W3 | wall | gob / seed | +154.001 (+38.92%) | 0.760 [0.697, 0.829] 0.707 |
| W3 | cpu | base / new | -75.757 (-18.03%) | 1.227 [1.190, 1.266] 1.196 |
| W3 | cpu | gob / new | -2.026 (-0.58%) | 1.020 [0.986, 1.055] 0.992 |
| W3 | cpu | base / seed | -1.483 (-0.35%) | 1.000 [0.966, 1.035] 0.972 |
| W3 | cpu | reuse / new | -2.928 (-0.84%) | 1.014 [0.985, 1.044] 0.990 |
| W3 | cpu | seed / new | -74.274 (-17.74%) | 1.227 [1.205, 1.250] 1.209 |
| W3 | cpu | gob / seed | +72.248 (+20.85%) | 0.831 [0.811, 0.851] 0.815 |
| W1 | wall | base / new | +0.161 (+0.55%) | 1.000 [0.968, 1.033] 0.973 |
| W1 | wall | email-bench-rust / new | -4.359 (-12.96%) | 1.127 [1.089, 1.167] 1.095 |
| W1 | cpu | base / new | +0.035 (+0.12%) | 1.000 [0.968, 1.033] 0.973 |
| W1 | cpu | email-bench-rust / new | -4.412 (-13.27%) | 1.129 [1.090, 1.169] 1.097 |
| W2 | wall | base / new | -0.452 (-0.50%) | 1.033 [0.963, 1.108] 0.974 |
| W2 | wall | gob / new | -421.378 (-82.44%) | 6.107 [5.696, 6.548] 5.763 |
| W2 | cpu | base / new | -0.518 (-0.58%) | 1.010 [0.957, 1.067] 0.966 |
| W2 | cpu | gob / new | -421.234 (-82.52%) | 5.919 [5.629, 6.225] 5.677 |

## Distributions

| Work | Clock | Build | Median ms | Min ms | p95 ms | Median ns/op | Peak RSS MiB |
|---|---|---|---:|---:|---:|---:|---:|
| W3 | wall | base | 521.427 | 317.458 | 891.029 | 260714 | 1.95 |
| W3 | wall | reuse | 427.706 | 282.642 | 797.744 | 213853 | 1.91 |
| W3 | wall | new | 384.202 | 258.103 | 688.077 | 192101 | 1.95 |
| W3 | wall | seed | 549.663 | 325.970 | 1171.968 | 274831 | 1.95 |
| W3 | wall | gob | 395.662 | 288.206 | 807.603 | 197831 | 12.07 |
| W3 | cpu | base | 420.183 | 316.857 | 450.380 | 210091 | 1.95 |
| W3 | cpu | reuse | 347.354 | 282.074 | 364.181 | 173677 | 1.91 |
| W3 | cpu | new | 344.426 | 257.466 | 360.428 | 172213 | 1.95 |
| W3 | cpu | seed | 418.700 | 325.379 | 450.053 | 209350 | 1.95 |
| W3 | cpu | gob | 346.452 | 287.545 | 393.880 | 173226 | 12.07 |
| W1 | wall | base | 29.120 | 26.338 | 32.837 | 5824 | 2.69 |
| W1 | wall | new | 29.281 | 24.292 | 34.362 | 5856 | 2.70 |
| W1 | wall | email-bench-rust | 33.640 | 27.468 | 36.665 | 6728 | 2.76 |
| W1 | cpu | base | 28.789 | 25.791 | 32.384 | 5758 | 2.69 |
| W1 | cpu | new | 28.824 | 23.846 | 33.862 | 5765 | 2.70 |
| W1 | cpu | email-bench-rust | 33.236 | 27.102 | 36.160 | 6647 | 2.76 |
| W2 | wall | base | 90.237 | 76.469 | 162.120 | 902 | 2.19 |
| W2 | wall | new | 89.785 | 75.887 | 139.834 | 898 | 2.20 |
| W2 | wall | gob | 511.163 | 444.101 | 1155.465 | 5112 | 12.07 |
| W2 | cpu | base | 89.720 | 76.049 | 126.416 | 897 | 2.19 |
| W2 | cpu | new | 89.202 | 75.517 | 124.225 | 892 | 2.20 |
| W2 | cpu | gob | 510.436 | 443.425 | 825.260 | 5104 | 12.07 |

## Output checks

Every warmup and measured process matched its workload's stdout byte for byte. SHA-256 digests follow.

- W3 `22223d47651049b1e97bcb09f9a11326f3dc32ac91d74fb790a04d19fabe7eda`
- W1 `38ce7a358e162dc3d24eac354cec116c69bb18e9285ee0bf01e87773ce8a59d4`
- W2 `1d0df93f8a814b8bdecfc1a80825b48d26caeb67c3cbcdbbc9c5835608d786a6`

Both W3 modes print `mode=w3_dkim`, 2,000 verifications and checksum `183983576`. A separate untimed Pion driver printed each signed message before verification. The 2,000 signed messages plus the usual summary matched byte for byte across base, new and seed (SHA-256 `f544c025cc9d2afb5725b2c68f947e90aac177454db33a12f6891f31cd0753eb`).

## Cost breakdown

Twenty separate CPU profiles of new yielded 1,405 samples. Estimated milliseconds scale inclusive sample shares by the clean 344.426 ms CPU median. They are approximate, since profiling changes execution costs.

| W3 component | Samples | Share | Estimated ms |
|---|---:|---:|---:|
| Strict Ed25519 verification | 858 | 61.07% | 210.33 |
| Ed25519KeyPair::try_sign | 364 | 25.91% | 89.23 |
| DKIM SHA-256 | 36 | 2.56% | 8.83 |
| Remaining email, driver, setup and runtime | 147 | 10.46% | 36.04 |

The remainder is an upper estimate for non-cryptographic email work. Field multiplication and squaring accounted for 802 self samples (57.08%, about 196.60 ms) within Ed25519. Further gains there require separate crypto or code generation work. This profile does not establish a compiler limit.

Against reuse, trimming tag views before materialization, taking builder bytes directly and writing the DKIM prefix into the output reduced managed allocation from 43,366,688 to 34,886,688 bytes (−8,480,000, −19.55%) and allocation count from 458,071 to 406,071 (−52,000, −11.35%) in separate alloc/RC profiles. The CPU time ratio for those changes alone was 1.014 [0.985, 1.044]. Most of the demonstrated CPU benefit comes from key reuse.

---

# DKIM with crypto 0.8.6

W3 took **277.196 ms per 2,000 messages**, down 256.658 ms (48.08%) from 0.8.5. Go took 202.836 ms. The paired throughput ratio reached **0.718× Go** on wall time and **0.717×** on CPU time. The 1.00× target remains open. The earlier 0.470× result was measured separately. For this run the baseline median ratio was 0.380×.

## Protocol

Linux x86-64, AMD Ryzen 7 PRO 8845HS, Pion `eddb5a0e` release, packages `412c56c2` versus `0245fa90`, Go 1.24.4, go-msgauth 0.7.0. One warmup per implementation, then 31 rounds rotating the starting implementation on CPU 6 under flock. The shared host had a one-minute load average of 14.31 at 14:18:37 UTC and 15.72 at 14:20:11 UTC on 2026-12-16. CPU 6 shares a physical core with CPU 14. Affinity and locking do not exclude unrelated work.

The driver uses `scripts/bench_compare.py` run_once with the Linux wait4 helper and records process-tree user plus system time via RUSAGE_CHILDREN around each invocation. Times include process startup and the measurement wrapper. Ratios above one favor the new build. The paired estimates exponentiate mean log time ratios, with two-sided 95% Student t intervals and one-sided 95% lower bounds (30 df). The separate median ratios use Go time divided by Pion time. No observations were discarded.

- W3 uses the unchanged email drivers. Pion builds each email with EmailBuilder and derives a key from the seed on each call. Go assembles the message directly and reuses a derived key. Both sign and verify, then checksum message bytes, domain, header count and body digest. The checksum does not compare the DKIM header bytes.
- Signing reuses one key from a zero seed. For 6,000 operations the first two bytes of a 32-byte zero message encode the index in little endian. Both sides hash all signatures with SHA-256.
- Verification repeats one valid signature over 32 zero bytes 3,000 times and hashes it on every successful check. Pion applies strict point and torsion checks. Go uses its standard library acceptance policy. The one-time key setup and creation of the verification input are included.

## Paired results

| Work | Clock | Old / new / Go median ms | New time change in ms (%) | Go/old → Go/new medians | Old/new GM [95% CI] LB95 | Go/new GM [95% CI] LB95 |
|---|---|---:|---:|---:|---:|---:|
| w3_dkim | wall | 533.854 / 277.196 / 202.836 | -256.658 (-48.08%) | 0.380 → 0.732 | 1.893 [1.844, 1.943] 1.852 | 0.718 [0.698, 0.737] 0.702 |
| w3_dkim | cpu | 531.717 / 276.694 / 202.307 | -255.023 (-47.96%) | 0.380 → 0.731 | 1.894 [1.845, 1.944] 1.853 | 0.717 [0.698, 0.736] 0.701 |
| sign | wall | 552.694 / 223.929 / 137.376 | -328.765 (-59.48%) | 0.249 → 0.613 | 2.446 [2.353, 2.542] 2.368 | 0.640 [0.611, 0.671] 0.616 |
| sign | cpu | 541.577 / 222.606 / 136.649 | -318.971 (-58.90%) | 0.252 → 0.614 | 2.441 [2.357, 2.529] 2.371 | 0.635 [0.613, 0.658] 0.617 |
| verify | wall | 495.070 / 308.990 / 176.501 | -186.081 (-37.59%) | 0.357 → 0.571 | 1.602 [1.539, 1.668] 1.549 | 0.581 [0.557, 0.605] 0.561 |
| verify | cpu | 489.521 / 301.961 / 175.678 | -187.560 (-38.32%) | 0.359 → 0.582 | 1.606 [1.550, 1.663] 1.560 | 0.577 [0.557, 0.599] 0.561 |

## Distribution

P95 uses the nearest rank. RSS is the maximum observed across measured rounds. Throughput is reported as median time per operation.

| Work | Clock | Build | Median ms | Min ms | P95 ms | ns/op | Peak MiB |
|---|---|---|---:|---:|---:|---:|---:|
| w3_dkim | wall | old | 533.854 | 504.490 | 620.633 | 266927 | 1.91 |
| w3_dkim | wall | new | 277.196 | 261.465 | 371.301 | 138598 | 1.95 |
| w3_dkim | wall | go | 202.836 | 177.450 | 244.527 | 101418 | 12.49 |
| w3_dkim | cpu | old | 531.717 | 503.853 | 618.105 | 265859 | 1.91 |
| w3_dkim | cpu | new | 276.694 | 260.944 | 370.727 | 138347 | 1.95 |
| w3_dkim | cpu | go | 202.307 | 177.018 | 244.006 | 101153 | 12.49 |
| sign | wall | old | 552.694 | 431.412 | 636.604 | 92116 | 1.80 |
| sign | wall | new | 223.929 | 183.305 | 254.590 | 37321 | 1.80 |
| sign | wall | go | 137.376 | 114.207 | 175.875 | 22896 | 3.78 |
| sign | cpu | old | 541.577 | 430.818 | 616.746 | 90263 | 1.80 |
| sign | cpu | new | 222.606 | 182.837 | 246.123 | 37101 | 1.80 |
| sign | cpu | go | 136.649 | 113.845 | 158.774 | 22775 | 3.78 |
| verify | wall | old | 495.070 | 394.209 | 569.420 | 165023 | 1.80 |
| verify | wall | new | 308.990 | 238.854 | 357.313 | 102997 | 1.80 |
| verify | wall | go | 176.501 | 147.895 | 207.358 | 58834 | 3.66 |
| verify | cpu | old | 489.521 | 393.659 | 565.341 | 163174 | 1.80 |
| verify | cpu | new | 301.961 | 238.213 | 356.420 | 100654 | 1.80 |
| verify | cpu | go | 175.678 | 147.306 | 206.321 | 58559 | 3.66 |

## Stdout SHA-256

All three implementations and every round including warmup matched within each workload.

- `w3_dkim` — `22223d47651049b1e97bcb09f9a11326f3dc32ac91d74fb790a04d19fabe7eda`
- `sign` — `4c27deb0e08b6af61ec377b82d1b2abc94144024f6d3ec26f83078d66ec9e5d8`
- `verify` — `35b04b344234ca48c8b107012c181c66ae7d3ffdd96a885532af46ce29d88743`

## Remaining cost

Eight independent W3 CPU profiles collected 736 samples. Inclusive shares were 47.42% for strict verification and 40.49% for signing including 17.66% for key derivation. Header canonicalization recorded two inclusive samples (0.27%) and body canonicalization one (0.14%). These estimates overlap with callees.

Self time concentrated in Fe51 multiplication (36.41%) and squaring (16.58%). Destruction, allocation and reference decrements together accounted for 3.26%. Scalar reduction took 2.85% and SHA-512 compression 0.95%. A flat point accumulator, scalar loop variables and a contiguous public-key cache reduced managed allocation from 577,520,696 bytes with nested points to 46,262,688 bytes per W3 run (−91.99%). The per-step point operations have no heap-returning field calls in Native SSA. Key setup, encoding, message construction and other work outside those loops still allocate. Field multiplication and squaring account for 52.99% of samples together. Reusing a derived signing key would address a separate cost in the email driver. Profiling runs are excluded from timing tables.

The crypto release Wasm smoke binary grew from 253,665 to 305,669 bytes (+52,004 bytes, 20.50%). A SHA-256-only import retained neither new table on Native or Wasm32. Both complete byte sequences were present in the Ed25519 smoke builds.

## W3 on Pion 7174faf9

The [compiler comparison](../../BENCHMARKS.md#pion-7174faf9-compiler-comparison) kept email 0.1.6 and the reusable-keypair driver fixed. Across 31 paired rounds on CPU 6, median wall time rose from 242.581 to 244.470 ms (+1.889 ms, +0.78%) and CPU from 242.264 to 244.181 ms (+1.917 ms, +0.79%). The old/new ratios were 1.0036× wall (95% CI 0.9536–1.0562, LB95 0.9619) and 1.0008× CPU (0.9528–1.0513, LB95 0.9608). Neither clock showed a clear compiler effect.

Go 1.24.4 with GOMAXPROCS=1 took 231.885 ms wall and 231.494 ms CPU. Go/new was 0.9106× wall (0.8590–0.9652, LB95 0.8675) and 0.9030× CPU (0.8533–0.9556, LB95 0.8615). Go was faster against both compilers in this run. The earlier 1.035× wall estimate came from a separate run with an interval spanning 1. All three implementations produced stdout SHA-256 `22223d47651049b1e97bcb09f9a11326f3dc32ac91d74fb790a04d19fabe7eda`.
