# RAR4 / RAR5 容器解析与 Store 提取

<!-- docs:begin:rar -->
Darwin arm64，Pion release `f2c23c9e` 对比 `bsdtar 3.5.3 - libarchive 3.7.4 zlib/1.2.12 liblzma/5.4.3 bz2lib/1.0.8`。归档输入取自仓库 `b322ec56` 的 61 个源文件（tar/zip/flate/json/markdown），分别打包为 RAR4 与 RAR5 Store 归档。计时包含进程启动与完整 stdout 写出。
[复现脚本](bench/run_bench.py) · [原始样本与输出 SHA-256](../../docs/data/rar_bench.json)

| 负载 | 实现 | 中位数 (ms) | Min (ms) | P95 (ms) | MB/s | 峰值 RSS (MiB) | 相对 bsdtar |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `rar4_list` | `bsdtar` | 9.182 | 7.976 | 23.215 | 162.58 | 2.53 | 1.00× |
| `rar4_list` | `pion` | 7.567 | 6.980 | 13.763 | 197.28 | 1.95 | 1.21× |
| `rar5_list` | `bsdtar` | 7.979 | 7.674 | 8.228 | 187.02 | 2.39 | 1.00× |
| `rar5_list` | `pion` | 7.018 | 6.830 | 7.182 | 212.63 | 1.95 | 1.14× |
| `rar4_extract` | `bsdtar` | 8.953 | 8.890 | 9.287 | 166.75 | 2.53 | 1.00× |
| `rar4_extract` | `pion` | 9.277 | 9.140 | 9.479 | 160.92 | 2.06 | 0.96× |
| `rar5_extract` | `bsdtar` | 8.546 | 8.430 | 8.740 | 174.60 | 2.47 | 1.00× |
| `rar5_extract` | `pion` | 9.087 | 8.697 | 9.336 | 164.21 | 2.06 | 0.94× |
<!-- docs:end:rar -->
