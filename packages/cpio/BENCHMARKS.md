# CPIO 流式读取

<!-- docs:begin:cpio -->
Linux x86_64 / AMD Ryzen 7 PRO 8845HS，Pion release `4c83b2b7` 对比 GNU cpio 2.15。归档输入取自仓库 `211aa93d` 的 tar、zip 和 flate 源码。计时包含进程启动与 payload 写出。
[复现脚本](bench/run_bench.py) · [原始样本与输出 SHA-256](../../docs/data/cpio_bench.json)

| 格式 | 实现 | 中位数 (ms) | Min (ms) | P95 (ms) | MB/s | 峰值 RSS (MB) | 相对 GNU |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| odc | gnu | 28.185 | 19.273 | 35.596 | 29.47 | 2.15 | 1.00× |
| odc | pion | 17.843 | 13.473 | 21.854 | 46.54 | 2.15 | 1.58× |
| newc | gnu | 21.809 | 15.088 | 26.724 | 38.13 | 2.17 | 1.00× |
| newc | pion | 16.372 | 9.546 | 22.683 | 50.79 | 2.15 | 1.33× |
| crc | gnu | 28.553 | 11.631 | 54.256 | 29.12 | 2.17 | 1.00× |
| crc | pion | 10.094 | 9.010 | 34.048 | 82.37 | 2.10 | 2.83× |
<!-- docs:end:cpio -->
