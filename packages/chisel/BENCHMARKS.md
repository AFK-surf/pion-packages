# Chisel Benchmarks

<!-- docs:begin:chisel -->
macOS 27.3 arm64, Apple M5 Pro，Pion `49b75114` release（纯 Pion 自测基准，不调用任何许可冲突外部二进制）。每项通过 `scripts/bench_compare.py` 预热 1 轮、采样 5 轮，stdout SHA-256 逐轮逐字节一致。[原始样本与 SHA-256](../../docs/data/chisel_bench.json)

| 负载 | 中位数 (ms) | 最小值 (ms) | P95 (ms) | 峰值 RSS (MiB) | stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | --- |
| `flange_glb` | 12.24 | 11.93 | 13.01 | 3.36 | `4fe5cc4ad5491305` |
| `bracket_audit` | 36.82 | 35.34 | 37.87 | 5.88 | `d65edf57e74f404b` |
| `grid20_csg` | 32.69 | 31.71 | 33.11 | 4.72 | `94c118303db56dfb` |
| `quad_preview_256` | 13.36 | 12.95 | 13.74 | 4.27 | `9661872706576b16` |

复现命令：

```sh
PIONC=/path/to/pionc PYTHON=python3 sh packages/chisel/bench/run_bench.sh
```
<!-- docs:end:chisel -->
