# ThreeP Benchmarks

<!-- docs:begin:threep -->
macOS 27.3 arm64, Apple M5 Pro，Pion `49b75114` release。纯 Pion CPU 基线（未含跨语言或硬件 GPU 对照），每项预热 1 轮、采样 5 轮，计时含进程启动，各轮 stdout SHA-256 一致。[复现脚本](bench/run_bench.sh) · [原始样本与 SHA-256](../../docs/data/threep_bench.json)

| 负载 | 工作量 | 中位数 (ms) | Min (ms) | Max (ms) | ms/op | stdout SHA-256 |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| `scene` | 256 meshes, 1000 frames matrix update + traversal | 25.651 | 24.742 | 28.787 | 0.0257 | `08e9762d4c596817` |
| `wgsl` | 512 Physical PBR WGSL calls (192 distinct variants) | 29.025 | 26.968 | 29.411 | 0.0567 | `a9eceeb2042e0a55` |
| `render` | 128 meshes, 500 frames via recording GpuBackend | 143.561 | 129.214 | 163.410 | 0.2871 | `054c7b90e03062d0` |
<!-- docs:end:threep -->
