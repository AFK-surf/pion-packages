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
