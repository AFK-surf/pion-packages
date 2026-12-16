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
