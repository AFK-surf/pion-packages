# CPIO 流式读取

<!-- docs:begin:cpio -->
Linux x86_64 / AMD Ryzen 7 PRO 8845HS，Pion release `4c83b2b7` 对比 GNU cpio 2.15。归档输入取自仓库 `211aa93d` 的 tar、zip 和 flate 源码。计时包含进程启动与 payload 写出。
[复现脚本](bench/run_bench.py) · [原始样本与输出 SHA-256](../../docs/data/cpio_bench.json)

| 格式 | 实现 | 中位数 (ms) | Min (ms) | P95 (ms) | MB/s | 峰值 RSS (MB) | 相对 GNU |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| odc | gnu | 10.391 | 6.670 | 11.683 | 79.92 | 2.25 | 1.00× |
| odc | pion | 7.122 | 5.448 | 7.618 | 116.61 | 2.06 | 1.46× |
| newc | gnu | 21.489 | 8.861 | 23.514 | 38.69 | 2.17 | 1.00× |
| newc | pion | 12.663 | 7.795 | 23.462 | 65.66 | 2.10 | 1.70× |
| crc | gnu | 10.005 | 7.906 | 23.006 | 83.11 | 2.15 | 1.00× |
| crc | pion | 11.235 | 8.422 | 21.266 | 74.01 | 2.06 | 0.89× |
<!-- docs:end:cpio -->
