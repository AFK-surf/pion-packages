# ML-DSA-65 Benchmarks

<!-- docs:begin:mldsa65 -->
Linux x86_64, AMD Ryzen 7 PRO 8845HS，Pion `1a85c58f` release 对 Node.js v24.22.1 + @noble/post-quantum@0.7.1。每项 256 次操作，预热 1 轮，交替采样 5 轮，stdout SHA-256 逐字节一致。倍率为 Noble 中位数 ÷ Pion 中位数。[原始样本与 SHA-256](../../docs/data/mldsa65_bench.json)

| 负载 | Pion 中位数 (ms) | Noble 中位数 (ms) | 倍率 | Pion / Noble 峰值 RSS (MiB) | stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | --- |
| `keygen` | 136.51 | 1574.00 | 11.53× | 1.67 / 72.43 | `fc2da91cf97534a2` |
| `sign` | 376.30 | 3917.46 | 10.41× | 1.80 / 72.66 | `667dcea1644b8c01` |
| `verify` | 136.58 | 1615.45 | 11.83× | 1.73 / 72.89 | `b4bd4b8d059e1ba0` |
<!-- docs:end:mldsa65 -->
