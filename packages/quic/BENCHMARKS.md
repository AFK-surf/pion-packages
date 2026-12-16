# QUIC v0.3.14

A is `22414992` and B combines quic 0.3.14 with iroh_endpoint 0.3.7.
Both used Pion `4dead7c2` in release mode on one 12-vCPU Linux x86-64
Xeon. The driver used `scripts/bench_compare.py` with one warmup and
nine rounds, alternating A/B and B/A before the reference in each round.
All stdout SHA-256 hashes matched. The tables give hash prefixes.
Rust uses noq-proto 1.7.0, fat LTO and one codegen unit.
Bulk sends 64 MiB with a UDP payload limit of 1200 or 1452 bytes.
Datagram echoes 50,000 messages of 1000 bytes. Handshake counts full
connections including close. Go 1.24.6 with quic-go v0.54.1 supplies
the varint reference (four million encode/decode pairs) and Go AES
supplies the packet reference (200,000 seal/open pairs, 1191 bytes
counted once per pair). Other workloads use Rust.

Times are median / minimum / p95 in ms. Δ compares B with A.
Ref/B divides median times. Rates are MB/s except for handshakes
and varints (ns/op). Peak RSS is in MB.

| Workload | A ms | B ms | Δ ms (%) | Ref ms | Ref/B | Rate A/B/Ref | RSS A/B/Ref | SHA-256 |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| bulk_1200 | 176.436 / 170.269 / 181.090 | 174.653 / 168.391 / 178.001 | -1.783 (-1.01%) | 174.335 / 172.170 / 179.606 | 0.99818× | 380.36 / 384.24 / 384.94 | 17.40 / 17.42 / 18.24 | `4948d6ade60d` |
| bulk_1452 | 162.678 / 161.208 / 164.442 | 160.690 / 157.368 / 166.854 | -1.988 (-1.22%) | 156.113 / 153.512 / 158.667 | 0.97151× | 412.53 / 417.63 / 429.87 | 15.34 / 15.34 / 17.90 | `4948d6ade60d` |
| datagram | 204.533 / 202.460 / 208.925 | 202.126 / 200.551 / 204.602 | -2.407 (-1.18%) | 241.407 / 240.033 / 242.878 | 1.19434× | 488.92 / 494.74 / 414.24 | 3.28 / 3.28 / 4.19 | `346feefa2d03` |
| handshake_1000 | 521.975 / 519.812 / 527.139 | 518.760 / 516.408 / 521.949 | -3.214 (-0.62%) | 632.934 / 629.806 / 635.973 | 1.22009× | 521974.60 / 518760.50 / 632934.17 | 2.88 / 2.88 / 4.33 | `70a320c5bdaf` |
| handshake_200 | 106.896 / 105.921 / 109.866 | 106.059 / 105.514 / 108.900 | -0.837 (-0.78%) | 129.699 / 128.751 / 131.079 | 1.22289× | 534480.38 / 530297.15 / 648493.19 | 2.88 / 2.88 / 4.19 | `36753db7b421` |
| packets | 454.505 / 451.506 / 457.649 | 452.691 / 450.120 / 457.091 | -1.814 (-0.40%) | 296.053 / 295.199 / 298.486 | 0.65398× | 524.09 / 526.19 / 804.59 | 2.49 / 2.49 / 8.25 | `0b1d9d2dbc9e` |
| varint | 204.310 / 203.582 / 205.069 | 200.145 / 198.908 / 202.131 | -4.165 (-2.04%) | 123.927 / 123.141 / 125.737 | 0.61918× | 51.08 / 50.04 / 30.98 | 16.91 / 16.91 / 17.56 | `1e6a535c2e93` |

All seven median times fell. Both bulk transfers still took longer than Rust.
Go remained ahead on packet protection and varints. The varint loop
does not exercise the changed connection code.

The paired ratios below use the median, minimum and p95 of nine
individual ratios. Wins count rounds in which B finished before A.

| Workload | Wins | Paired A/B | Paired Ref/B |
|---|---:|---:|---:|
| bulk_1200 | 7/9 | 1.00748 [0.97456, 1.03573] | 1.01266 [0.96931, 1.04922] |
| bulk_1452 | 6/9 | 1.01286 [0.96887, 1.03688] | 0.98134 [0.92450, 0.98960] |
| datagram | 7/9 | 1.01755 [0.99682, 1.03350] | 1.19336 [1.17717, 1.20310] |
| handshake_1000 | 8/9 | 1.00563 [0.99825, 1.01795] | 1.21919 [1.20715, 1.22748] |
| handshake_200 | 7/9 | 1.00805 [0.96866, 1.03145] | 1.22289 [1.16808, 1.23584] |
| packets | 8/9 | 1.00330 [0.99008, 1.01028] | 0.65402 [0.64888, 0.65799] |
| varint | 9/9 | 1.02009 [1.00759, 1.02827] | 0.61909 [0.60987, 0.62848] |

Separate release builds with profiling enabled ran each case once in
mode 2 and once in mode 4. Counts cover the entire process. RC sums
increments and decrements. All stdout hashes matched the timing runs.

| Workload | Allocations A → B (Δ) | Managed bytes A → B (Δ) | RC A → B (Δ) |
|---|---:|---:|---:|
|bulk_1200|474926 → 474926 (+0, +0.00%)|28806624 → 28806624 (+0, +0.00%)|6447477 → 5863449 (-584028, -9.06%)|
|bulk_1452|390942 → 390942 (+0, +0.00%)|23621296 → 23621296 (+0, +0.00%)|5314965 → 4833337 (-481628, -9.06%)|
|datagram|671240 → 671240 (+0, +0.00%)|32482624 → 32482624 (+0, +0.00%)|9444959 → 8454271 (-990688, -10.49%)|
|handshake_1000|2080139 → 2080139 (+0, +0.00%)|154974264 → 154974264 (+0, +0.00%)|6496190 → 6440190 (-56000, -0.86%)|
|handshake_200|416139 → 416139 (+0, +0.00%)|31006256 → 31006256 (+0, +0.00%)|1299390 → 1288190 (-11200, -0.86%)|
|packets|2400063 → 2400063 (+0, +0.00%)|126404688 → 126404688 (+0, +0.00%)|6000094 → 6000094 (+0, +0.00%)|
|varint|29 → 29 (+0, +0.00%)|1560 → 1560 (+0, +0.00%)|24 → 24 (+0, +0.00%)|

# QUIC v0.3.13

A is `bb612e91` (quic 0.3.12 and iroh_endpoint 0.3.5). B uses quic 0.3.13
and iroh_endpoint 0.3.6. All binaries ran on CPU 0 of one Linux x86-64
VM with 12 Intel Xeon 2.20 GHz vCPUs. The cgroup throttle counter stayed
at zero. Pion used `d73fd5ed` in release mode. Rust used 1.100.1, locked
noq-proto 1.7.0, fat LTO and one codegen unit.

The repository benchmark driver ran one warmup and nine measured rounds.
Only the run order changed. A and B alternated first relative to each other,
with the reference rotating through all three positions. Every implementation
and round for each workload produced identical stdout. Ratios divide elapsed
times. A ratio above one favors the denominator. Paired ratios use the median
of same-round quotients. P95 uses linear interpolation. MB and MB/s use
decimal units. RSS is the largest measured resident set.

Bulk sends 64 MiB at each UDP payload limit. Datagram echoes 50,000
messages of 1,000 bytes. Handshake opens and closes 200 or 1,000 connections.
Varint encodes and decodes four million values. Packets seals and opens
200,000 packets of 1,191 bytes. The last two use Go 1.24.6 with quic-go
v0.54.1 and Go cryptography as references. The others use Rust.
Rates are MB/s for byte workloads and ns/op for handshakes and varints.

| Workload | Build | Median / min / P95 ms | Rate | Peak RSS MB | Δ ms from A | Ref / build | Paired ref / build [min, P95] | Paired A / build [min, P95] |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| bulk_1200 | A | 168.343 / 166.534 / 170.094 | 398.64 | 17.400 | +0.000 (+0.00%) | 1.00828 | 1.00356 [0.99329, 1.03223] | 1.00000 [1.00000, 1.00000] |
| bulk_1200 | B | 167.270 / 164.315 / 174.030 | 401.20 | 17.400 | -1.073 (-0.64%) | 1.01475 | 1.01139 [0.96495, 1.04536] | 1.01314 [0.96578, 1.01835] |
| bulk_1200 | Rust | 169.737 / 167.127 / 172.935 | 395.37 | 18.158 | +1.394 (+0.83%) | 1.00000 | 1.00000 [1.00000, 1.00000] | 0.99645 [0.96770, 1.00617] |
| bulk_1452 | A | 157.321 / 153.298 / 159.417 | 426.57 | 15.344 | +0.000 (+0.00%) | 0.95923 | 0.95970 [0.94243, 0.98283] | 1.00000 [1.00000, 1.00000] |
| bulk_1452 | B | 155.211 / 153.199 / 157.372 | 432.37 | 15.344 | -2.110 (-1.34%) | 0.97227 | 0.97528 [0.94983, 0.98916] | 1.00630 [0.99157, 1.02881] |
| bulk_1452 | Rust | 150.907 / 149.117 / 152.517 | 444.70 | 17.715 | -6.414 (-4.08%) | 1.00000 | 1.00000 [1.00000, 1.00000] | 1.04199 [1.00942, 1.05866] |
| datagram | A | 205.248 / 203.901 / 209.647 | 487.22 | 3.277 | +0.000 (+0.00%) | 1.17028 | 1.17023 [1.13315, 1.17731] | 1.00000 [1.00000, 1.00000] |
| datagram | B | 205.431 / 203.061 / 209.218 | 486.78 | 3.277 | +0.184 (+0.09%) | 1.16923 | 1.16939 [1.14618, 1.17712] | 0.99422 [0.98643, 1.02319] |
| datagram | Rust | 240.196 / 238.408 / 241.580 | 416.33 | 4.325 | +34.949 (+17.03%) | 1.00000 | 1.00000 [1.00000, 1.00000] | 0.85453 [0.84889, 0.87438] |
| handshake_1000 | A | 519.830 / 517.308 / 537.301 | 519829.97 | 2.884 | +0.000 (+0.00%) | 1.21040 | 1.21408 [1.15385, 1.21639] | 1.00000 [1.00000, 1.00000] |
| handshake_1000 | B | 518.186 / 516.239 / 523.180 | 518185.52 | 2.884 | -1.644 (-0.32%) | 1.21425 | 1.21301 [1.20809, 1.22140] | 0.99926 [0.99506, 1.03841] |
| handshake_1000 | Rust | 629.205 / 628.174 / 633.695 | 629204.56 | 4.325 | +109.375 (+21.04%) | 1.00000 | 1.00000 [1.00000, 1.00000] | 0.82367 [0.82127, 0.85224] |
| handshake_200 | A | 105.768 / 105.535 / 106.457 | 528841.62 | 2.884 | +0.000 (+0.00%) | 1.21292 | 1.21160 [1.20171, 1.22664] | 1.00000 [1.00000, 1.00000] |
| handshake_200 | B | 105.954 / 105.384 / 106.306 | 529769.36 | 2.884 | +0.186 (+0.18%) | 1.21080 | 1.21083 [1.20585, 1.22607] | 1.00027 [0.99593, 1.00318] |
| handshake_200 | Rust | 128.289 / 127.602 / 129.916 | 641443.29 | 4.325 | +22.520 (+21.29%) | 1.00000 | 1.00000 [1.00000, 1.00000] | 0.82536 [0.81166, 0.83016] |
| packets | A | 457.042 / 456.403 / 458.591 | 521.18 | 2.621 | +0.000 (+0.00%) | 0.61303 | 0.61263 [0.60790, 0.61968] | 1.00000 [1.00000, 1.00000] |
| packets | B | 453.148 / 450.976 / 455.399 | 525.66 | 2.490 | -3.894 (-0.85%) | 0.61830 | 0.62025 [0.61228, 0.62493] | 1.00829 [1.00336, 1.01391] |
| packets | Go | 280.180 / 277.454 / 283.158 | 850.17 | 6.947 | -176.862 (-38.70%) | 1.00000 | 1.00000 [1.00000, 1.00000] | 1.63231 [1.60571, 1.64127] |
| varint | A | 201.957 / 201.001 / 203.816 | 50.49 | 16.908 | +0.000 (+0.00%) | 0.60530 | 0.60260 [0.59889, 0.60816] | 1.00000 [1.00000, 1.00000] |
| varint | B | 198.545 / 197.504 / 199.635 | 49.64 | 16.908 | -3.412 (-1.69%) | 0.61570 | 0.61435 [0.60719, 0.61888] | 1.01596 [1.01203, 1.02752] |
| varint | Go | 122.244 / 120.842 / 122.901 | 30.56 | 17.302 | -79.713 (-39.47%) | 1.00000 | 1.00000 [1.00000, 1.00000] | 1.65948 [1.64293, 1.66897] |

| Workload | stdout SHA-256 |
|---|---|
| bulk_1200 | `4948d6ade60def5197f4812ba0b86b60e0c7ced8b37471b93f5597492e511ea2` |
| bulk_1452 | `4948d6ade60def5197f4812ba0b86b60e0c7ced8b37471b93f5597492e511ea2` |
| datagram | `346feefa2d03b387e64a2dacc58d8dc02348b2eb0629e3560efb19bf8b93bc05` |
| handshake_1000 | `70a320c5bdafee2b4cb920e49b0769665c7c149d099e24f54f33a0fa23456d8b` |
| handshake_200 | `36753db7b421cbced07b308ce5ecdc2d57c9a4388369538e3875e349de55acc5` |
| packets | `0b1d9d2dbc9ec07acd832a85191acf4ead914a5d56e321d9f4cc9198d1179b61` |
| varint | `1e6a535c2e932bd88b4628b6b5dcd4be535b3a191a1f83f2a1f931662514127b` |

In the nine measured rounds, DATAGRAM median elapsed time rose 0.09%
and the paired B/A time change was +0.58%. A separate A/B run on the
same VM with one warmup and 21 alternating rounds measured 205.783 ms
for A and 206.247 ms for B (+0.23%, paired +0.09%). The output hash
matched the table. The throttle counter stayed at zero. Handshake time
rose 0.18% at 200 connections and fell 0.32% at 1,000.

[Endpoint measurements and RC profiles](../iroh_endpoint/BENCHMARKS.md#iroh_endpoint-v036).

# QUIC v0.3.12

A is v0.3.11 at `b484efd7`. B is v0.3.12. The two release builds use Pion
`d73fd5ed` on the same Linux x86-64 VM with 12 Intel Xeon 2.20 GHz vCPUs.
The throttle count stayed at zero. The Rust reference uses rustc 1.100.1
and the locked noq-proto 1.7.0 release build with fat LTO. It uses one path.
The Pion endpoint runs with multipath and in a separate single-path mode.

The endpoint transfers 32 or 64 MiB each way and 20,000 datagrams of 1,000
bytes. Bulk transfers 64 MiB with the indicated UDP payload limit. Datagram
echoes 50,000 messages of 1,000 bytes. Handshake opens and closes 1,000
connections, or 200 for `handshake_200`. Varint processes four million values.
Packets protects and opens 200,000 packets of 1,191 bytes each.

The repository benchmark driver ran one warmup and nine measured rounds.
A and B alternate first place relative to one another, with Rust rotating
through all three positions in endpoint tests. Every run for a workload
produced the same stdout SHA-256. Rates use decimal MB. P95 uses linear
interpolation. A time ratio above 1 means the build in the denominator
finished faster. Peak RSS is the maximum across measured rounds.


B reduced median time by 20.498 ms for multipath 64 MiB and 16.113 ms for
single-path 64 MiB. Rust time divided by B time was 0.90160 and 0.98657,
respectively. Single-path B took 5.433 ms longer than Rust. At 32 MiB
the gap was 7.147 ms. The medians for 1,000 and 200 handshakes rose by
0.07% and 0.29%. Their paired time changes were +0.25% and -0.12%.
The varint microbenchmark calls the unchanged public codec. Its timing
difference cannot be attributed to the internal packet writer.

The ring reuses records once it reaches capacity. It retains that capacity
until the packet space is released, clearing transmission references on
ACK, loss or discard. Single-path managed allocation fell by 25.846 MB,
including 17.517 MB previously allocated directly in `make_packet_raw`.
RC operations increased in `make_packet_raw` and `finish_delivery` despite
the decrease in total RC operations. Backing storage changed by less than
0.001% for both modes.

## Timings

| Workload | Build | Median / min / P95 ms | MB/s or ns/op | Peak RSS MB | Time vs A, ms (%) | A time / build time | Paired A / build [min, P95] |
|---|---|---:|---:|---:|---:|---:|---:|
| bulk_1200 | A | 187.459 / 181.200 / 194.427 | 357.99 | 17.531 | +0.000 (+0.00%) | 1.00000 | 1.00000 [1.00000, 1.00000] |
| bulk_1200 | B | 176.929 / 170.196 / 186.298 | 379.30 | 17.400 | -10.530 (-5.62%) | 1.05952 | 1.05788 [1.00119, 1.09268] |
| bulk_1452 | A | 174.094 / 167.463 / 179.218 | 385.47 | 15.577 | +0.000 (+0.00%) | 1.00000 | 1.00000 [1.00000, 1.00000] |
| bulk_1452 | B | 167.529 / 160.860 / 171.836 | 400.58 | 15.344 | -6.565 (-3.77%) | 1.03919 | 1.03796 [1.00322, 1.07310] |
| datagram | A | 210.470 / 207.454 / 215.095 | 475.13 | 3.277 | +0.000 (+0.00%) | 1.00000 | 1.00000 [1.00000, 1.00000] |
| datagram | B | 205.700 / 204.456 / 213.219 | 486.15 | 3.277 | -4.770 (-2.27%) | 1.02319 | 1.01869 [0.96323, 1.04797] |
| endpoint_64m | A | 465.192 / 462.047 / 469.852 | 331.51 | 6.177 | +0.000 (+0.00%) | 1.00000 | 1.00000 [1.00000, 1.00000] |
| endpoint_64m | B | 444.694 / 438.236 / 459.090 | 346.80 | 6.177 | -20.498 (-4.41%) | 1.04609 | 1.04355 [1.00192, 1.06185] |
| endpoint_64m | Rust | 400.935 / 398.719 / 406.877 | 384.65 | 16.302 | -64.258 (-13.81%) | 1.16027 | 1.15696 [1.14199, 1.17445] |
| endpoint_single_32m | A | 238.942 / 236.479 / 244.239 | 364.56 | 6.152 | +0.000 (+0.00%) | 1.00000 | 1.00000 [1.00000, 1.00000] |
| endpoint_single_32m | B | 232.306 / 230.326 / 234.398 | 374.98 | 6.087 | -6.636 (-2.78%) | 1.02857 | 1.03061 [1.00999, 1.05514] |
| endpoint_single_32m | Rust | 225.159 / 221.785 / 227.038 | 386.88 | 16.208 | -13.782 (-5.77%) | 1.06121 | 1.06177 [1.04962, 1.08199] |
| endpoint_single_64m | A | 420.815 / 417.255 / 422.912 | 366.47 | 6.107 | +0.000 (+0.00%) | 1.00000 | 1.00000 [1.00000, 1.00000] |
| endpoint_single_64m | B | 404.702 / 401.234 / 416.509 | 381.06 | 6.087 | -16.113 (-3.83%) | 1.03981 | 1.03816 [0.99654, 1.05244] |
| endpoint_single_64m | Rust | 399.269 / 395.458 / 407.685 | 386.25 | 16.282 | -21.546 (-5.12%) | 1.05396 | 1.05226 [1.02830, 1.05817] |
| handshake | A | 520.444 / 516.490 / 526.898 | 520443.79 ns/op | 2.884 | +0.000 (+0.00%) | 1.00000 | 1.00000 [1.00000, 1.00000] |
| handshake | B | 520.801 / 518.836 / 530.547 | 520800.69 ns/op | 2.884 | +0.357 (+0.07%) | 0.99931 | 0.99752 [0.98677, 1.00563] |
| handshake_200 | A | 106.427 / 105.989 / 107.152 | 532133.24 ns/op | 2.884 | +0.000 (+0.00%) | 1.00000 | 1.00000 [1.00000, 1.00000] |
| handshake_200 | B | 106.736 / 106.104 / 107.730 | 533680.44 ns/op | 2.884 | +0.309 (+0.29%) | 0.99710 | 1.00117 [0.98391, 1.00741] |
| packets | A | 460.892 / 458.326 / 468.879 | 516.82 | 2.490 | +0.000 (+0.00%) | 1.00000 | 1.00000 [1.00000, 1.00000] |
| packets | B | 456.346 / 455.514 / 458.276 | 521.97 | 2.490 | -4.546 (-0.99%) | 1.00996 | 1.00976 [1.00395, 1.02619] |
| varint | A | 204.425 / 203.421 / 205.250 | 51.11 ns/op | 16.908 | +0.000 (+0.00%) | 1.00000 | 1.00000 [1.00000, 1.00000] |
| varint | B | 199.628 / 199.226 / 200.300 | 49.91 ns/op | 16.908 | -4.797 (-2.35%) | 1.02403 | 1.02458 [1.01789, 1.02938] |

| Workload | Pion | Rust time / Pion time | Paired Rust / Pion [min, P95] |
|---|---|---:|---:|
| endpoint_64m | A | 0.86187 | 0.86433 [0.85014, 0.87504] |
| endpoint_64m | B | 0.90160 | 0.90148 [0.87043, 0.91710] |
| endpoint_single_32m | A | 0.94232 | 0.94182 [0.92159, 0.95053] |
| endpoint_single_32m | B | 0.96924 | 0.96853 [0.95661, 0.98290] |
| endpoint_single_64m | A | 0.94880 | 0.95033 [0.94448, 0.96642] |
| endpoint_single_64m | B | 0.98657 | 0.99094 [0.94704, 1.00782] |

| Workload | SHA-256 |
|---|---|
| bulk_1200 | `4948d6ade60def5197f4812ba0b86b60e0c7ced8b37471b93f5597492e511ea2` |
| bulk_1452 | `4948d6ade60def5197f4812ba0b86b60e0c7ced8b37471b93f5597492e511ea2` |
| datagram | `346feefa2d03b387e64a2dacc58d8dc02348b2eb0629e3560efb19bf8b93bc05` |
| endpoint_64m | `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48` |
| endpoint_single_32m | `c363c976489e19b660185ecec30c5697a703d7528a23d702e5d0a1f2e3f14e8b` |
| endpoint_single_64m | `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48` |
| handshake | `70a320c5bdafee2b4cb920e49b0769665c7c149d099e24f54f33a0fa23456d8b` |
| handshake_200 | `36753db7b421cbced07b308ce5ecdc2d57c9a4388369538e3875e349de55acc5` |
| packets | `0b1d9d2dbc9ec07acd832a85191acf4ead914a5d56e321d9f4cc9198d1179b61` |
| varint | `1e6a535c2e932bd88b4628b6b5dcd4be535b3a191a1f83f2a1f931662514127b` |

## Allocation and reference counts

Separate 64 MiB runs used allocation mode 2 and RC mode 4. Timing excludes
profiling. Counts span the whole process. Managed and backing sizes are in
bytes. RC sums increments and decrements, including atomic operations.
Destroy counts released objects. Function rows attribute managed bytes
or RC operations to the nearest Pion function on the recorded stack.
One allocation of 40 bytes and one RC operation per run have no such
frame. They are included in the process totals.

| Workload | Metric | A | B | Change |
|---|---|---:|---:|---:|
| endpoint | count | 1,964,650 | 1,594,372 | -370,278 (-18.85%) |
| endpoint | managed | 120,717,544 | 94,826,360 | -25,891,184 (-21.45%) |
| endpoint | backing_count | 301,588 | 301,564 | -24 (-0.01%) |
| endpoint | backing | 459,216,895 | 459,213,887 | -3,008 (-0.00%) |
| endpoint | alloc `QuicConnection__write_stream_slice` | 23,488,824 | 15,084,184 | -8,404,640 |
| endpoint | allocations `QuicConnection__write_stream_slice` | 353,202 | 119,730 | -233,472 |
| endpoint | alloc `QuicConnection__make_packet_raw` | 17,599,616 | 0 | -17,599,616 |
| endpoint | allocations `QuicConnection__make_packet_raw` | 137,497 | 0 | -137,497 |
| endpoint | alloc `IrohEndpoint__conn_event_inner` | 14,013,336 | 14,013,336 | +0 |
| endpoint | allocations `IrohEndpoint__conn_event_inner` | 276,291 | 276,291 | +0 |
| endpoint | alloc `QuicConnection__receive_stream_raw` | 12,140,544 | 12,140,544 | +0 |
| endpoint | allocations `QuicConnection__receive_stream_raw` | 233,472 | 233,472 | +0 |
| endpoint | alloc `IrohEndpoint__send_udp` | 7,769,104 | 7,769,104 | +0 |
| endpoint | allocations `IrohEndpoint__send_udp` | 138,734 | 138,734 | +0 |
| endpoint | alloc `QuicConnection__seal_packet_raw` | 6,822,592 | 6,822,592 | +0 |
| endpoint | allocations `QuicConnection__seal_packet_raw` | 139,535 | 139,535 | +0 |
| endpoint | alloc `PacketSpace__compact_sent` | 240 | 0 | -240 |
| endpoint | allocations `PacketSpace__compact_sent` | 3 | 0 | -3 |
| endpoint | alloc `SentRing__grow` | 0 | 87,808 | +87,808 |
| endpoint | allocations `SentRing__grow` | 0 | 684 | +684 |
| endpoint | rc | 20,931,808 | 20,306,224 | -625,584 (-2.99%) |
| endpoint | destroy | 1,964,632 | 1,594,354 | -370,278 (-18.85%) |
| endpoint | rc `QuicConnection__make_packet_raw` | 2,306,247 | 2,443,744 | +137,497 |
| endpoint | rc `QuicConnection__receive_protected` | 1,674,239 | 1,674,239 | +0 |
| endpoint | rc `Net__deliver` | 1,440,644 | 1,440,644 | +0 |
| endpoint | rc `QuicConnection__flush_path` | 993,904 | 993,904 | +0 |
| endpoint | rc `QuicEndpoint__deliver` | 919,188 | 760,444 | -158,744 |
| endpoint | rc `QuicConnection__finish_delivery` | 549,832 | 1,087,760 | +537,928 |
| endpoint | rc `QuicConnection__write_stream_slice` | 598,254 | 248,046 | -350,208 |
| endpoint | rc `PacketKeys__mask_ok` | 558,124 | 558,124 | +0 |
| endpoint | rc `PacketSpace__compact_sent` | 555,139 | 0 | -555,139 |
| endpoint | rc `IrohEndpoint__write_stream_slice` | 10,110 | 10,110 | +0 |
| endpoint | rc `SentRing__grow` | 0 | 1,332 | +1,332 |
| endpoint-single | count | 2,000,666 | 1,630,895 | -369,771 (-18.48%) |
| endpoint-single | managed | 126,525,408 | 100,679,232 | -25,846,176 (-20.43%) |
| endpoint-single | backing_count | 295,492 | 295,482 | -10 (-0.00%) |
| endpoint-single | backing | 458,203,329 | 458,202,305 | -1,024 (-0.00%) |
| endpoint-single | alloc `QuicConnection__write_stream_slice` | 23,482,896 | 15,078,160 | -8,404,736 |
| endpoint-single | allocations `QuicConnection__write_stream_slice` | 353,063 | 119,591 | -233,472 |
| endpoint-single | alloc `QuicConnection__make_packet_raw` | 17,517,184 | 0 | -17,517,184 |
| endpoint-single | allocations `QuicConnection__make_packet_raw` | 136,853 | 0 | -136,853 |
| endpoint-single | alloc `IrohEndpoint__conn_event_inner` | 13,976,312 | 13,976,312 | +0 |
| endpoint-single | allocations `IrohEndpoint__conn_event_inner` | 275,365 | 275,365 | +0 |
| endpoint-single | alloc `QuicConnection__receive_stream_raw` | 12,140,544 | 12,140,544 | +0 |
| endpoint-single | allocations `QuicConnection__receive_stream_raw` | 233,472 | 233,472 | +0 |
| endpoint-single | alloc `fe_sq` | 11,651,248 | 11,651,248 | +0 |
| endpoint-single | allocations `fe_sq` | 104,029 | 104,029 | +0 |
| endpoint-single | alloc `IrohEndpoint__send_udp` | 7,745,024 | 7,745,024 | +0 |
| endpoint-single | allocations `IrohEndpoint__send_udp` | 138,304 | 138,304 | +0 |
| endpoint-single | alloc `SentRing__grow` | 0 | 69,824 | +69,824 |
| endpoint-single | allocations `SentRing__grow` | 0 | 546 | +546 |
| endpoint-single | rc | 19,197,328 | 18,720,843 | -476,485 (-2.48%) |
| endpoint-single | destroy | 2,000,648 | 1,630,877 | -369,771 (-18.48%) |
| endpoint-single | rc `QuicConnection__make_packet_raw` | 2,240,427 | 2,377,280 | +136,853 |
| endpoint-single | rc `QuicConnection__receive_protected` | 1,655,013 | 1,655,013 | +0 |
| endpoint-single | rc `Net__deliver` | 1,414,802 | 1,414,802 | +0 |
| endpoint-single | rc `QuicConnection__flush_path` | 972,909 | 972,909 | +0 |
| endpoint-single | rc `QuicEndpoint__deliver` | 939,961 | 782,555 | -157,406 |
| endpoint-single | rc `QuicConnection__finish_delivery` | 547,400 | 1,120,868 | +573,468 |
| endpoint-single | rc `PacketSpace__compact_sent` | 623,091 | 0 | -623,091 |
| endpoint-single | rc `QuicConnection__write_stream_slice` | 596,874 | 246,666 | -350,208 |
| endpoint-single | rc `PacketKeys__mask_ok` | 551,678 | 551,678 | +0 |
| endpoint-single | rc `IrohEndpoint__write_stream_slice` | 9,342 | 9,342 | +0 |
| endpoint-single | rc `SentRing__grow` | 0 | 1,062 | +1,062 |

## Selection

The first comparison found a 1.16% paired time increase for single-path
64 MiB after T3a, despite a 2.18% reduction with multipath. The split tests
separate the lookup change from the eight-byte CID comparison. Switching
the comparison to little-endian loads added 0.72% to paired datagram time
in the split test and did not improve the full combination consistently.
B retains big-endian comparisons.

The cached optional AES key still generated a reference increment and
decrement around each AES call. A separate Linux x86-64 profile counted
551,678 operations in `mask_ok` on a single path and 558,124 with multipath
for both T3b and M. The optional key added 24 RC operations overall in each
case. B omits it.

The isolated route and varint builds increased paired datagram times by
0.56% and 0.69%. With nonce and SipHash changes in place, adding routing
reduced multipath time by 1.69% but increased bulk time by 6.87%. Adding
varint stores to that build reduced bulk time by 6.14% and datagram time
by 0.69%. The combined RNSV build reduced paired datagram time by 0.87%
and 1.71% against T2 in two runs. Bulk changed by -3.34% and +0.38%.
These interactions limit what the isolated results predict. B uses RNSV,
shares the datagram length calculation, skips a repeated length check on
the fallback path and cancels reset stream data on inactive paths too.

## Individual changes

T1 stores lazy STREAM metadata inline. T2 adds the per-path sent ring.
T3a adds single-lookup endpoint routing and little-endian eight-byte CID comparisons.
T3b adds nonce stores, SipHash block loads and varint stores. M tries a cached
optional AES key. The first table compares successive builds. Within the next two
1+5 tables the reference is T2. R is routing, E is the CID comparison, N is nonce,
S is SipHash and V is varint. A negative percentage means a shorter paired time.
The driver rotates the first implementation after each round.

### Incremental builds

| Workload | Variant | Median ms | Paired time change | Faster rounds |
|---|---|---:|---:|---:|
| bulk_1452 | A | 173.278 | +0.00% | 0/5 |
| bulk_1452 | T1 | 173.535 | +0.15% | 2/5 |
| bulk_1452 | T2 | 171.130 | -3.31% | 4/5 |
| bulk_1452 | T3a | 167.427 | -0.47% | 4/5 |
| bulk_1452 | T3b | 167.657 | -1.14% | 3/5 |
| bulk_1452 | M | 168.262 | +1.72% | 2/5 |
| datagram | A | 209.055 | +0.00% | 0/5 |
| datagram | T1 | 209.636 | -0.19% | 3/5 |
| datagram | T2 | 207.093 | -0.82% | 4/5 |
| datagram | T3a | 206.628 | -0.03% | 3/5 |
| datagram | T3b | 203.935 | -1.16% | 5/5 |
| datagram | M | 204.385 | +0.22% | 1/5 |
| endpoint_64m | A | 459.938 | +0.00% | 0/5 |
| endpoint_64m | T1 | 453.941 | -1.30% | 5/5 |
| endpoint_64m | T2 | 454.007 | -0.02% | 3/5 |
| endpoint_64m | T3a | 444.102 | -2.18% | 5/5 |
| endpoint_64m | T3b | 444.167 | +0.30% | 1/5 |
| endpoint_64m | M | 438.635 | -1.24% | 4/5 |
| endpoint_single_32m | A | 241.470 | +0.00% | 0/5 |
| endpoint_single_32m | T1 | 235.916 | -1.87% | 4/5 |
| endpoint_single_32m | T2 | 234.744 | -0.06% | 3/5 |
| endpoint_single_32m | T3a | 235.321 | +0.25% | 2/5 |
| endpoint_single_32m | T3b | 231.073 | -1.23% | 4/5 |
| endpoint_single_32m | M | 230.121 | -0.73% | 4/5 |
| endpoint_single_64m | A | 421.383 | +0.00% | 0/5 |
| endpoint_single_64m | T1 | 408.766 | -2.84% | 5/5 |
| endpoint_single_64m | T2 | 406.911 | -0.86% | 4/5 |
| endpoint_single_64m | T3a | 411.618 | +1.16% | 1/5 |
| endpoint_single_64m | T3b | 401.352 | -2.26% | 5/5 |
| endpoint_single_64m | M | 400.249 | -0.65% | 3/5 |

### Split changes

| Workload | Variant | Median ms | Paired time change | Faster rounds |
|---|---|---:|---:|---:|
| bulk_1452 | T2 | 169.567 | +0.00% | 0/5 |
| bulk_1452 | N | 168.776 | +0.61% | 2/5 |
| bulk_1452 | S | 166.021 | -1.45% | 4/5 |
| bulk_1452 | V | 164.889 | +0.30% | 2/5 |
| bulk_1452 | R | 170.414 | -0.98% | 3/5 |
| bulk_1452 | E | 165.979 | -4.07% | 4/5 |
| bulk_1452 | NSV | 167.257 | -1.80% | 4/5 |
| bulk_1452 | RNSV | 161.876 | -3.34% | 4/5 |
| bulk_1452 | T3b | 169.265 | -1.20% | 4/5 |
| datagram | T2 | 206.565 | +0.00% | 0/5 |
| datagram | N | 204.081 | -1.16% | 5/5 |
| datagram | S | 207.633 | -0.34% | 3/5 |
| datagram | V | 207.921 | +0.69% | 1/5 |
| datagram | R | 207.719 | +0.56% | 1/5 |
| datagram | E | 208.313 | +0.72% | 1/5 |
| datagram | NSV | 204.928 | -0.70% | 4/5 |
| datagram | RNSV | 204.764 | -0.87% | 5/5 |
| datagram | T3b | 205.481 | -1.59% | 4/5 |
| endpoint_64m | T2 | 453.557 | +0.00% | 0/5 |
| endpoint_64m | N | 450.466 | -0.44% | 4/5 |
| endpoint_64m | S | 450.475 | -0.68% | 4/5 |
| endpoint_64m | V | 454.281 | -0.56% | 3/5 |
| endpoint_64m | R | 445.171 | -1.77% | 5/5 |
| endpoint_64m | E | 450.384 | -0.49% | 4/5 |
| endpoint_64m | NSV | 448.288 | -0.93% | 5/5 |
| endpoint_64m | RNSV | 441.168 | -3.12% | 5/5 |
| endpoint_64m | T3b | 443.203 | -2.43% | 5/5 |
| endpoint_single_32m | T2 | 234.324 | +0.00% | 0/5 |
| endpoint_single_32m | N | 234.205 | -0.05% | 3/5 |
| endpoint_single_32m | S | 233.624 | -0.19% | 3/5 |
| endpoint_single_32m | V | 233.771 | +0.19% | 2/5 |
| endpoint_single_32m | R | 234.535 | +0.10% | 2/5 |
| endpoint_single_32m | E | 233.612 | -0.12% | 4/5 |
| endpoint_single_32m | NSV | 230.443 | -1.95% | 4/5 |
| endpoint_single_32m | RNSV | 230.117 | -1.40% | 5/5 |
| endpoint_single_32m | T3b | 230.929 | -1.66% | 5/5 |
| endpoint_single_64m | T2 | 409.284 | +0.00% | 0/5 |
| endpoint_single_64m | N | 406.441 | -0.74% | 5/5 |
| endpoint_single_64m | S | 405.284 | -0.98% | 4/5 |
| endpoint_single_64m | V | 406.609 | -0.71% | 5/5 |
| endpoint_single_64m | R | 409.202 | -0.10% | 4/5 |
| endpoint_single_64m | E | 405.749 | -0.85% | 5/5 |
| endpoint_single_64m | NSV | 400.845 | -2.06% | 5/5 |
| endpoint_single_64m | RNSV | 403.066 | -1.52% | 3/5 |
| endpoint_single_64m | T3b | 402.307 | -1.73% | 5/5 |

### Combined changes

| Workload | Variant | Median ms | Paired time change | Faster rounds |
|---|---|---:|---:|---:|
| bulk_1452 | T2 | 172.268 | +0.00% | 0/5 |
| bulk_1452 | N | 175.974 | +4.21% | 1/5 |
| bulk_1452 | NS | 171.759 | -0.90% | 3/5 |
| bulk_1452 | RNS | 181.400 | +3.77% | 0/5 |
| bulk_1452 | RNSV | 170.778 | +0.38% | 1/5 |
| datagram | T2 | 208.659 | +0.00% | 0/5 |
| datagram | N | 205.611 | -1.39% | 5/5 |
| datagram | NS | 205.923 | -1.31% | 5/5 |
| datagram | RNS | 205.880 | -1.03% | 5/5 |
| datagram | RNSV | 204.245 | -1.71% | 5/5 |
| endpoint_64m | T2 | 455.866 | +0.00% | 0/5 |
| endpoint_64m | N | 451.226 | -1.13% | 3/5 |
| endpoint_64m | NS | 453.812 | -1.06% | 3/5 |
| endpoint_64m | RNS | 446.892 | -1.85% | 4/5 |
| endpoint_64m | RNSV | 441.997 | -2.98% | 5/5 |
| endpoint_single_32m | T2 | 236.414 | +0.00% | 0/5 |
| endpoint_single_32m | N | 235.626 | -0.17% | 3/5 |
| endpoint_single_32m | NS | 233.648 | -1.17% | 4/5 |
| endpoint_single_32m | RNS | 235.937 | -0.35% | 4/5 |
| endpoint_single_32m | RNSV | 232.307 | -1.96% | 5/5 |
| endpoint_single_64m | T2 | 408.287 | +0.00% | 0/5 |
| endpoint_single_64m | N | 408.001 | -0.50% | 3/5 |
| endpoint_single_64m | NS | 407.236 | -0.62% | 3/5 |
| endpoint_single_64m | RNS | 406.349 | -1.05% | 4/5 |
| endpoint_single_64m | RNSV | 403.412 | -1.50% | 4/5 |

### First nine-round comparison and ring sizing

The first candidate (B8) allocated eight records when a packet space first
sent an in-flight packet. Its 200- and 1,000-connection handshakes took
0.93% and 0.73% longer in paired comparisons. The next five-round comparison
tested first allocations of one, two and four records. Cfast uses two and
returns a slot index from reserve, with delivery in a separate helper.
Among the modified ring builds, only C4 kept the paired time increase below 0.5% on both handshake workloads
in that comparison. The final nine-round table above uses four records.

#### First candidate, nine rounds

| Workload | Build | Median ms | Change vs A | Paired time vs A | Slower rounds |
|---|---|---:|---:|---:|---:|
| bulk_1200 | B8 | 184.992 | -7.547 ms (-3.92%) | -2.53% | 2/9 |
| bulk_1452 | B8 | 169.526 | -6.891 ms (-3.91%) | -2.27% | 0/9 |
| datagram | B8 | 207.017 | -2.498 ms (-1.19%) | -1.22% | 2/9 |
| endpoint_64m | B8 | 442.337 | -22.390 ms (-4.82%) | -5.23% | 0/9 |
| endpoint_single_32m | B8 | 233.478 | -7.583 ms (-3.15%) | -3.01% | 0/9 |
| endpoint_single_64m | B8 | 403.139 | -17.563 ms (-4.17%) | -3.81% | 0/9 |
| handshake | B8 | 522.940 | +2.917 ms (+0.56%) | +0.73% | 7/9 |
| handshake_200 | B8 | 107.273 | +1.181 ms (+1.11%) | +0.93% | 8/9 |
| packets | B8 | 455.671 | -5.345 ms (-1.16%) | -1.13% | 0/9 |
| varint | B8 | 199.923 | -4.575 ms (-2.24%) | -2.24% | 0/9 |

#### Initial ring capacity, five rounds

| Workload | Build | Median ms | Change vs A | Paired time vs A | Slower rounds |
|---|---|---:|---:|---:|---:|
| bulk_1452 | T1 | 176.496 | +0.282 ms (+0.16%) | -0.54% | 2/5 |
| bulk_1452 | T2 | 173.110 | -3.104 ms (-1.76%) | -2.29% | 1/5 |
| bulk_1452 | B8 | 169.701 | -6.514 ms (-3.70%) | -3.70% | 1/5 |
| bulk_1452 | C1 | 169.089 | -7.125 ms (-4.04%) | -5.18% | 0/5 |
| bulk_1452 | C2 | 171.002 | -5.212 ms (-2.96%) | -5.27% | 1/5 |
| bulk_1452 | C4 | 174.397 | -1.817 ms (-1.03%) | -1.03% | 2/5 |
| bulk_1452 | Cfast | 171.655 | -4.559 ms (-2.59%) | -2.59% | 2/5 |
| datagram | T1 | 209.665 | +0.853 ms (+0.41%) | +0.51% | 4/5 |
| datagram | T2 | 207.798 | -1.014 ms (-0.49%) | -0.58% | 1/5 |
| datagram | B8 | 205.717 | -3.095 ms (-1.48%) | -1.48% | 0/5 |
| datagram | C1 | 205.297 | -3.515 ms (-1.68%) | -1.68% | 0/5 |
| datagram | C2 | 205.254 | -3.558 ms (-1.70%) | -2.07% | 0/5 |
| datagram | C4 | 206.901 | -1.911 ms (-0.92%) | -1.33% | 1/5 |
| datagram | Cfast | 206.399 | -2.413 ms (-1.16%) | -1.12% | 1/5 |
| endpoint_64m | T1 | 457.870 | -6.625 ms (-1.43%) | -1.73% | 1/5 |
| endpoint_64m | T2 | 457.098 | -7.398 ms (-1.59%) | -1.80% | 0/5 |
| endpoint_64m | B8 | 441.599 | -22.897 ms (-4.93%) | -5.15% | 0/5 |
| endpoint_64m | C1 | 443.974 | -20.522 ms (-4.42%) | -4.30% | 1/5 |
| endpoint_64m | C2 | 443.267 | -21.228 ms (-4.57%) | -5.20% | 0/5 |
| endpoint_64m | C4 | 442.989 | -21.506 ms (-4.63%) | -4.79% | 0/5 |
| endpoint_64m | Cfast | 443.192 | -21.304 ms (-4.59%) | -4.64% | 0/5 |
| endpoint_single_32m | T1 | 237.043 | -3.484 ms (-1.45%) | -1.15% | 1/5 |
| endpoint_single_32m | T2 | 235.441 | -5.086 ms (-2.11%) | -2.37% | 0/5 |
| endpoint_single_32m | B8 | 232.574 | -7.953 ms (-3.31%) | -3.61% | 0/5 |
| endpoint_single_32m | C1 | 232.522 | -8.005 ms (-3.33%) | -3.33% | 0/5 |
| endpoint_single_32m | C2 | 232.385 | -8.142 ms (-3.39%) | -3.78% | 1/5 |
| endpoint_single_32m | C4 | 231.894 | -8.633 ms (-3.59%) | -3.60% | 0/5 |
| endpoint_single_32m | Cfast | 231.168 | -9.359 ms (-3.89%) | -3.89% | 0/5 |
| endpoint_single_64m | T1 | 412.408 | -9.851 ms (-2.33%) | -2.51% | 0/5 |
| endpoint_single_64m | T2 | 409.588 | -12.671 ms (-3.00%) | -3.18% | 0/5 |
| endpoint_single_64m | B8 | 404.937 | -17.322 ms (-4.10%) | -4.02% | 0/5 |
| endpoint_single_64m | C1 | 403.410 | -18.849 ms (-4.46%) | -3.86% | 0/5 |
| endpoint_single_64m | C2 | 402.541 | -19.718 ms (-4.67%) | -4.50% | 0/5 |
| endpoint_single_64m | C4 | 404.551 | -17.709 ms (-4.19%) | -4.16% | 0/5 |
| endpoint_single_64m | Cfast | 400.779 | -21.481 ms (-5.09%) | -4.85% | 0/5 |
| handshake | T1 | 518.047 | -1.375 ms (-0.26%) | +0.08% | 3/5 |
| handshake | T2 | 522.750 | +3.328 ms (+0.64%) | +0.19% | 3/5 |
| handshake | B8 | 524.845 | +5.423 ms (+1.04%) | +0.78% | 4/5 |
| handshake | C1 | 521.120 | +1.699 ms (+0.33%) | +0.14% | 3/5 |
| handshake | C2 | 522.606 | +3.184 ms (+0.61%) | +0.60% | 4/5 |
| handshake | C4 | 519.993 | +0.571 ms (+0.11%) | +0.15% | 3/5 |
| handshake | Cfast | 520.507 | +1.086 ms (+0.21%) | -0.10% | 2/5 |
| handshake_200 | T1 | 106.577 | +0.546 ms (+0.51%) | +0.55% | 3/5 |
| handshake_200 | T2 | 106.802 | +0.771 ms (+0.73%) | +0.85% | 4/5 |
| handshake_200 | B8 | 107.259 | +1.228 ms (+1.16%) | +0.94% | 5/5 |
| handshake_200 | C1 | 107.288 | +1.257 ms (+1.19%) | +1.31% | 4/5 |
| handshake_200 | C2 | 106.924 | +0.892 ms (+0.84%) | +0.58% | 5/5 |
| handshake_200 | C4 | 106.314 | +0.283 ms (+0.27%) | +0.41% | 4/5 |
| handshake_200 | Cfast | 106.691 | +0.659 ms (+0.62%) | +0.71% | 4/5 |

#### Ring control

NR uses the original sent queue with the other final changes. Relative to
NR the ring reduced paired median time by 0.36% on multipath, 0.61% on
single-path 64 MiB, 0.04% on single-path 32 MiB and 0.89% on datagrams.
The changes were +0.38% for 1,000 handshakes and -0.03% for 200.
Bulk time increased 0.59% in the five-round comparison.

| Workload | Build | Median ms | Change vs A | Paired time vs A | Slower rounds |
|---|---|---:|---:|---:|---:|
| bulk_1452 | NR | 171.320 | -6.349 ms (-3.57%) | -3.79% | 1/5 |
| bulk_1452 | B | 173.702 | -3.967 ms (-2.23%) | +0.63% | 3/5 |
| datagram | NR | 206.947 | -1.622 ms (-0.78%) | -0.99% | 0/5 |
| datagram | B | 205.099 | -3.470 ms (-1.66%) | -1.43% | 0/5 |
| endpoint_64m | NR | 441.437 | -20.117 ms (-4.36%) | -4.93% | 0/5 |
| endpoint_64m | B | 443.484 | -18.070 ms (-3.91%) | -4.85% | 0/5 |
| endpoint_single_32m | NR | 234.091 | -6.412 ms (-2.67%) | -2.88% | 0/5 |
| endpoint_single_32m | B | 231.284 | -9.219 ms (-3.83%) | -4.03% | 0/5 |
| endpoint_single_64m | NR | 405.591 | -15.680 ms (-3.72%) | -4.44% | 0/5 |
| endpoint_single_64m | B | 403.116 | -18.154 ms (-4.31%) | -4.19% | 0/5 |
| handshake | NR | 517.658 | -4.124 ms (-0.79%) | -0.71% | 1/5 |
| handshake | B | 521.945 | +0.163 ms (+0.03%) | -0.14% | 2/5 |
| handshake_200 | NR | 106.910 | +0.380 ms (+0.36%) | +0.01% | 3/5 |
| handshake_200 | B | 106.503 | -0.027 ms (-0.03%) | -0.12% | 1/5 |

A separate one-warmup, nine-round alternating check of the same two
binaries on bulk_1452 gave 170.827 ms for NR and 169.123 ms for B.
The paired median changed by -1.55%, with B faster in six of nine rounds.
The five-round slowdown did not repeat.

# QUIC v0.3.11

## What changed

The 1-RTT receiver decodes STREAM and single-range ACK and PATH_ACK frames
directly. ECN and additional ranges use the general decoder. Malformed frames
still reach the original wire-error checks. Each path updates its RTT estimator
in place. When an advancing ACK covers the live queue head and its largest
packet supplies the RTT sample, recovery can deliver the covered prefix directly
after checking ECN and key state. A batch that releases stream send credit
emits one Writable event. An empty send skips header preparation while retaining
delayed ACK, pacing and BBR bookkeeping.

## Measurement

A is v0.3.10 at `74974aae`. B is v0.3.11. Both use the Linux x86-64 release
build of Pion `aaef0a1c`. All timed runs use one Intel Xeon 2.20 GHz VM.
The Rust reference uses noq-proto 1.7.0, rustc 1.100.1 and the locked release
profile in `iroh_endpoint/bench/rust`. Rust uses a single path throughout.
The endpoint exchanges 64 or 32 MiB in each direction plus 20,000 datagrams
of 1,000 bytes. QUIC bulk sends 64 MiB, datagram echoes 50,000 messages of
1,000 bytes, handshake performs 1,000 connections, packets protects and
opens 200,000 packets of 1,191 bytes, and varint processes 4,000,000 values.

The repository benchmark driver used one warmup and nine measured rounds.
The only driver change alternates AB and BA and rotates Rust through all three
positions for endpoint runs. Every implementation and round for a workload
produced identical stdout SHA-256. Time columns give median / minimum / P95
in milliseconds. Ratios divide destination time by source time, first for
medians and then for matched rounds. Below 1 means faster. P95 uses linear
interpolation. MB uses 1,000,000 bytes.

## Timings

| Workload | From → to | From ms | To ms | Change ms (%) | Ratio | Paired median [min, P95] | MB/s or ns/op | Peak RSS MB |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| bulk_1200 | A → B | 187.650/185.215/191.760 | 179.273/175.417/182.244 | -8.378 (-4.46%) | 0.9554 | 0.9486 [0.9389, 0.9714] | 357.63 → 374.34 | 17.58 → 17.53 |
| bulk_1452 | A → B | 170.640/167.734/175.367 | 166.375/164.185/167.648 | -4.265 (-2.50%) | 0.9750 | 0.9683 [0.9410, 0.9872] | 393.28 → 403.36 | 15.67 → 15.58 |
| datagram | A → B | 212.948/211.711/213.512 | 208.670/208.218/211.030 | -4.278 (-2.01%) | 0.9799 | 0.9835 [0.9767, 0.9917] | 469.60 → 479.23 | 3.28 → 3.28 |
| endpoint_64m | A → B | 659.098/656.711/667.813 | 614.124/612.906/618.658 | -44.974 (-6.82%) | 0.9318 | 0.9322 [0.9167, 0.9401] | 233.98 → 251.12 | 6.53 → 6.50 |
| endpoint_64m | A → Rust | 659.098/656.711/667.813 | 387.825/387.211/390.264 | -271.273 (-41.16%) | 0.5884 | 0.5881 [0.5822, 0.5929] | 233.98 → 397.65 | 6.53 → 16.27 |
| endpoint_64m | Rust → B | 387.825/387.211/390.264 | 614.124/612.906/618.658 | +226.299 (+58.35%) | 1.5835 | 1.5834 [1.5723, 1.5918] | 397.65 → 251.12 | 16.27 → 6.50 |
| endpoint_single_32m | A → B | 334.942/330.892/339.258 | 313.760/310.669/317.818 | -21.182 (-6.32%) | 0.9368 | 0.9368 [0.9209, 0.9547] | 260.07 → 277.63 | 6.05 → 6.04 |
| endpoint_single_32m | A → Rust | 334.942/330.892/339.258 | 221.173/219.120/226.960 | -113.770 (-33.97%) | 0.6603 | 0.6603 [0.6465, 0.6811] | 260.07 → 393.85 | 6.05 → 16.01 |
| endpoint_single_32m | Rust → B | 221.173/219.120/226.960 | 313.760/310.669/317.818 | +92.588 (+41.86%) | 1.4186 | 1.4186 [1.3867, 1.4306] | 393.85 → 277.63 | 16.01 → 6.04 |
| endpoint_single_64m | A → B | 591.303/583.169/611.448 | 550.022/545.397/555.758 | -41.281 (-6.98%) | 0.9302 | 0.9265 [0.8890, 0.9477] | 260.81 → 280.38 | 6.05 → 6.04 |
| endpoint_single_64m | A → Rust | 591.303/583.169/611.448 | 391.468/388.271/396.098 | -199.835 (-33.80%) | 0.6620 | 0.6594 [0.6381, 0.6736] | 260.81 → 393.95 | 6.05 → 16.30 |
| endpoint_single_64m | Rust → B | 391.468/388.271/396.098 | 550.022/545.397/555.758 | +158.554 (+40.50%) | 1.4050 | 1.4088 [1.3718, 1.4216] | 393.95 → 280.38 | 16.30 → 6.04 |
| handshake | A → B | 519.319/517.982/522.579 | 518.199/515.020/526.369 | -1.120 (-0.22%) | 0.9978 | 0.9977 [0.9890, 1.0134] | 519318.9 ns/op → 518198.8 ns/op | 2.88 → 2.88 |
| packets | A → B | 521.686/519.626/524.080 | 455.207/453.451/458.542 | -66.479 (-12.74%) | 0.8726 | 0.8726 [0.8648, 0.8784] | 456.60 → 523.28 | 2.49 → 2.62 |
| varint | A → B | 207.502/207.055/208.998 | 192.987/192.435/194.219 | -14.515 (-7.00%) | 0.9300 | 0.9300 [0.9246, 0.9330] | 51.9 ns/op → 48.2 ns/op | 16.91 → 16.91 |

The 64 MiB endpoint saved 44.974 ms with multipath and 41.281 ms on a
single path. Single-path B still took 40.50% longer than Rust at 64 MiB.
Handshake times overlap. The packet and varint microbenchmarks ran faster
but neither codec changed in B. After normalizing addresses and skipping
alignment padding, x86-64 disassembly matched for both drivers, varint
read/write, packet protect/unprotect and nonce construction. These numbers
describe these binaries and do not establish a codec improvement.

## Allocation and reference counts

Separate 64 MiB runs used `--profile=alloc` with mode 2 and `--profile=rc`
with mode 4. RC operations sum increments and decrements including atomic
operations. Allocation totals cover the whole process. Managed and backing
storage are reported separately. Timing excludes profiling.

| Workload | Metric | A | B | Change |
|---|---|---:|---:|---:|
| endpoint | Managed allocations | 3,200,991 | 2,478,077 | -722,914 (-22.58%) |
| endpoint | Managed MB | 183.366 | 148.113 | -35.253 (-19.23%) |
| endpoint | Backing allocations | 414,238 | 363,988 | -50,250 (-12.13%) |
| endpoint | Backing MB | 460.376 | 458.763 | -1.613 (-0.35%) |
| endpoint | RC operations | 38,178,061 | 32,909,621 | -5,268,440 (-13.80%) |
| endpoint-single | Managed allocations | 3,079,230 | 2,494,505 | -584,725 (-18.99%) |
| endpoint-single | Managed MB | 180.482 | 151.320 | -29.162 (-16.16%) |
| endpoint-single | Backing allocations | 412,344 | 354,149 | -58,195 (-14.11%) |
| endpoint-single | Backing MB | 460.373 | 458.503 | -1.870 (-0.41%) |
| endpoint-single | RC operations | 34,791,848 | 29,696,861 | -5,094,987 (-14.64%) |

## Individual changes

One warmup and five measured rounds rotated all seven builds in the same
process order, moving the first build to the end after each round.
T1 uses fixed-width word operations for packet encoding, nonce and SipHash.
T2 decodes frames directly. T3 updates RTT and handles covered prefixes
in place, including T3W, which coalesces Writable events. T4 skips header
preparation on empty sends. ALL includes T1 through T4.

The equal-weight geometric means of the four paired median time ratios
were 1.0007 for T1, 0.9795 for T2, 0.9843 for T3 and 0.9959 for T4.
T1 reduced datagram time but increased the other three paired medians.
B includes T2, T3 and T4. T3W alone measured 0.9906 and ALL measured
0.9409. The separate runs do not isolate interactions among changes.

| Workload | From → to | From ms | To ms | Change ms (%) | Ratio | Paired median [min, P95] | MB/s or ns/op | Peak RSS MB |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| bulk_1452 | A → T1 | 170.214/168.774/175.272 | 171.803/168.887/173.180 | +1.589 (+0.93%) | 1.0093 | 1.0068 [0.9619, 1.0180] | 394.26 → 390.62 | 15.66 → 15.67 |
| bulk_1452 | A → T2 | 170.214/168.774/175.272 | 167.879/167.228/170.224 | -2.335 (-1.37%) | 0.9863 | 0.9825 [0.9561, 1.0019] | 394.26 → 399.75 | 15.66 → 15.66 |
| bulk_1452 | A → T3 | 170.214/168.774/175.272 | 169.313/168.329/170.715 | -0.901 (-0.53%) | 0.9947 | 0.9919 [0.9724, 1.0020] | 394.26 → 396.36 | 15.66 → 15.60 |
| bulk_1452 | A → T4 | 170.214/168.774/175.272 | 172.962/171.574/175.598 | +2.749 (+1.61%) | 1.0161 | 1.0112 [0.9772, 1.0255] | 394.26 → 388.00 | 15.66 → 15.67 |
| bulk_1452 | A → ALL | 170.214/168.774/175.272 | 163.915/160.644/164.776 | -6.299 (-3.70%) | 0.9630 | 0.9481 [0.9336, 0.9632] | 394.26 → 409.41 | 15.66 → 15.58 |
| bulk_1452 | A → T3W | 170.214/168.774/175.272 | 169.535/168.126/171.648 | -0.679 (-0.40%) | 0.9960 | 0.9990 [0.9575, 1.0153] | 394.26 → 395.84 | 15.66 → 15.60 |
| datagram | A → T1 | 213.764/212.118/215.744 | 209.915/208.820/212.532 | -3.850 (-1.80%) | 0.9820 | 0.9848 [0.9732, 0.9890] | 467.81 → 476.38 | 3.28 → 3.28 |
| datagram | A → T2 | 213.764/212.118/215.744 | 211.398/209.784/216.167 | -2.366 (-1.11%) | 0.9889 | 0.9921 [0.9814, 1.0045] | 467.81 → 473.04 | 3.28 → 3.28 |
| datagram | A → T3 | 213.764/212.118/215.744 | 210.064/208.022/211.637 | -3.700 (-1.73%) | 0.9827 | 0.9781 [0.9731, 0.9941] | 467.81 → 476.05 | 3.28 → 3.28 |
| datagram | A → T4 | 213.764/212.118/215.744 | 213.322/212.059/214.216 | -0.442 (-0.21%) | 0.9979 | 1.0026 [0.9844, 1.0061] | 467.81 → 468.77 | 3.28 → 3.28 |
| datagram | A → ALL | 213.764/212.118/215.744 | 206.020/205.219/207.578 | -7.744 (-3.62%) | 0.9638 | 0.9675 [0.9517, 0.9693] | 467.81 → 485.39 | 3.28 → 3.28 |
| datagram | A → T3W | 213.764/212.118/215.744 | 213.038/211.792/213.967 | -0.726 (-0.34%) | 0.9966 | 0.9961 [0.9855, 1.0063] | 467.81 → 469.40 | 3.28 → 3.28 |
| endpoint_64m | A → T1 | 655.721/652.862/669.975 | 658.551/656.722/663.130 | +2.830 (+0.43%) | 1.0043 | 1.0073 [0.9826, 1.0118] | 235.19 → 234.18 | 6.49 → 6.49 |
| endpoint_64m | A → T2 | 655.721/652.862/669.975 | 644.500/637.496/648.964 | -11.222 (-1.71%) | 0.9829 | 0.9765 [0.9539, 0.9940] | 235.19 → 239.28 | 6.49 → 6.49 |
| endpoint_64m | A → T3 | 655.721/652.862/669.975 | 647.511/645.809/655.574 | -8.210 (-1.25%) | 0.9875 | 0.9893 [0.9663, 0.9914] | 235.19 → 238.17 | 6.49 → 6.48 |
| endpoint_64m | A → T4 | 655.721/652.862/669.975 | 652.828/647.646/657.142 | -2.893 (-0.44%) | 0.9956 | 0.9877 [0.9734, 1.0016] | 235.19 → 236.23 | 6.49 → 6.49 |
| endpoint_64m | A → ALL | 655.721/652.862/669.975 | 607.256/604.198/612.127 | -48.465 (-7.39%) | 0.9261 | 0.9261 [0.9040, 0.9376] | 235.19 → 253.96 | 6.49 → 6.48 |
| endpoint_64m | A → T3W | 655.721/652.862/669.975 | 647.806/645.713/652.218 | -7.916 (-1.21%) | 0.9879 | 0.9893 [0.9662, 0.9955] | 235.19 → 238.06 | 6.49 → 6.48 |
| endpoint_single_64m | A → T1 | 590.106/586.639/598.726 | 593.767/587.910/596.361 | +3.662 (+0.62%) | 1.0062 | 1.0039 [0.9793, 1.0105] | 261.34 → 259.73 | 6.05 → 6.04 |
| endpoint_single_64m | A → T2 | 590.106/586.639/598.726 | 571.694/568.748/573.324 | -18.411 (-3.12%) | 0.9688 | 0.9673 [0.9523, 0.9758] | 261.34 → 269.76 | 6.05 → 6.05 |
| endpoint_single_64m | A → T3 | 590.106/586.639/598.726 | 578.524/573.666/582.233 | -11.582 (-1.96%) | 0.9804 | 0.9779 [0.9621, 0.9870] | 261.34 → 266.57 | 6.05 → 6.04 |
| endpoint_single_64m | A → T4 | 590.106/586.639/598.726 | 581.837/576.500/586.777 | -8.268 (-1.40%) | 0.9860 | 0.9824 [0.9786, 0.9880] | 261.34 → 265.05 | 6.05 → 6.05 |
| endpoint_single_64m | A → ALL | 590.106/586.639/598.726 | 542.770/538.430/547.529 | -47.336 (-8.02%) | 0.9198 | 0.9229 [0.8969, 0.9283] | 261.34 → 284.13 | 6.05 → 6.04 |
| endpoint_single_64m | A → T3W | 590.106/586.639/598.726 | 576.794/574.339/585.784 | -13.311 (-2.26%) | 0.9774 | 0.9782 [0.9737, 0.9824] | 261.34 → 267.37 | 6.05 → 6.04 |
