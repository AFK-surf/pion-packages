# Pion Packages Cross-Language Benchmarks

<!-- docs:begin:root_benchmarks -->
按工作负载查找同机基准、比较条件和原始证据。各批次分别报告，不同机器、工具链、输入和版本的数据不合算，也不据此推导版本间收益。新结果写入各域的数据源。[采样与输出校验方法](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L21-L32)

## 包级基准

- JSON 读写共用幂表后，基准程序的 Wasm 经 Brotli 11 压缩从 38,616 降至 28,562 字节（-26.0%）。[用时、内存与复现方法](packages/json/bench/README.md)
- ML-DSA-65 对 @noble/post-quantum@0.7.1（256 次操作，stdout 逐字节一致）：keygen 11.53×、sign 10.41×、verify 11.83×。[完整指标](packages/mldsa65/BENCHMARKS.md) · [数据](docs/data/mldsa65_bench.json)
- ThreeP 纯 Pion CPU 基准（无硬件 GPU 对照）：`scene` 25.65 ms、`wgsl` 29.02 ms、`render` 143.56 ms。[完整指标](packages/threep/BENCHMARKS.md) · [数据](docs/data/threep_bench.json)
- Chisel 纯 Pion 自测基准（macOS 27.3 arm64, Apple M5 Pro，Pion `49b75114` release，预热 1 轮、采样 5 轮，未调用许可冲突外部二进制，stdout SHA-256 逐轮一致）：`flange_glb` 12.24 ms、`bracket_audit` 36.82 ms、`grid20_csg` 32.69 ms、`quad_preview_256` 13.36 ms。[完整指标](packages/chisel/BENCHMARKS.md) · [数据](docs/data/chisel_bench.json)
- 归档容器流式读取对照：CPIO 对比 GNU cpio（[完整指标](packages/cpio/BENCHMARKS.md)）、RAR4/RAR5 对比 libarchive `bsdtar`（[完整指标](packages/rar/BENCHMARKS.md)）。
- 邮件解析和协议路径的历史结果覆盖签验、MIME 树、握手、数据报和吞吐。各包页给出比较口径、历史数据和当前样本缺口。
  [`email`](packages/email/BENCHMARKS.md) · [`iroh_endpoint`](packages/iroh_endpoint/BENCHMARKS.md) · [`mime`](packages/mime/BENCHMARKS.md) · [`quic`](packages/quic/BENCHMARKS.md) · [`tls13`](packages/tls13/BENCHMARKS.md) · [`wireguard`](packages/wireguard/BENCHMARKS.md)
- Folio 的页面渲染、稳态内核、Wasm 体积与内存由报告索引汇总。渲染按页呈现领先、落后和区间跨过持平线的结果，附像素校验与原始样本。
  [Folio 报告索引](packages/folio/bench/reports/README.md)
- Folio Text 覆盖文本提取、选区和输出一致性，按各自语料和参考实现查看。
  [Folio Text 门禁](packages/folio_text/bench/GATE.md) · [数据索引](docs/data/text/index.json)

## SQLite 索引统计与唯一索引

在 Linux x86_64 / AMD Ryzen 7 PRO 8845HS 上预填同一数据库文件，每组预热 1 轮并交替采样 7 轮。计时包含进程启动、执行 SQL、校验输出与回滚。

| 操作 | 行数 | 实现 | CPU 中位数（ms） | Wall 最小值（ms） | Wall p95（ms） | ns/行 | 峰值 RSS（MB） | CPU 相对基线 |
| --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| ANALYZE | 3,000 | Pion before | 253.647 | 242.448 | 274.248 | 84651 | 6.89 | 1.00× |
| ANALYZE | 3,000 | Pion after | 4.735 | 4.228 | 5.309 | 1618 | 4.92 | 53.57× |
| ANALYZE | 3,000 | C SQLite 3.55.0 | 3.785 | 3.773 | 4.799 | 1320 | 3.77 | 67.01× |
| ANALYZE | 10,000 | Pion before | 3075.655 | 2710.254 | 3375.003 | 307794 | 11.53 | 1.00× |
| ANALYZE | 10,000 | Pion after | 6.386 | 5.928 | 10.544 | 662 | 5.11 | 481.62× |
| ANALYZE | 10,000 | C SQLite 3.55.0 | 4.730 | 4.339 | 12.040 | 485 | 4.03 | 650.24× |
| CREATE UNIQUE INDEX | 3,000 | Pion before | 269.255 | 246.435 | 331.714 | 89866 | 7.04 | 1.00× |
| CREATE UNIQUE INDEX | 3,000 | Pion after | 12.601 | 11.572 | 14.343 | 4493 | 6.26 | 21.37× |
| CREATE UNIQUE INDEX | 3,000 | C SQLite 3.55.0 | 5.445 | 4.843 | 6.350 | 1938 | 4.02 | 49.45× |
| CREATE UNIQUE INDEX | 10,000 | Pion before | 3017.804 | 2740.460 | 4341.185 | 302037 | 11.94 | 1.00× |
| CREATE UNIQUE INDEX | 10,000 | Pion after | 36.763 | 31.882 | 53.753 | 3801 | 9.41 | 82.09× |
| CREATE UNIQUE INDEX | 10,000 | C SQLite 3.55.0 | 8.163 | 7.422 | 22.389 | 889 | 4.57 | 369.69× |

[复现方法](packages/sqlite/bench/README.md) · [原始样本与 SHA-256](docs/data/sqlite_index_bench.json)

### TURN

Linux x86-64, AMD Ryzen 7 7745HX，固定 Pion 工具链 `ad7ef8e3`，对照 go1.24.4, Pion TURN v4.1.4。每项热身 1 次，交替测量 9 轮，每轮校验完整 stdout。
[复现命令](packages/turn/bench/README.md) · [原始样本与 SHA-256](docs/data/turn_bench.json)

| 负载 | 实现 | 中位数 (ms) | Min (ms) | P95 (ms) | MB/s | ns/包 | 峰值 RSS (MB) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| ChannelData | Pion | 7.580 | 7.264 | 8.494 | 3430.29 | 75.80 | 1.74 |
| ChannelData | Go (pion/turn) | 21.803 | 18.730 | 24.581 | 1192.49 | 218.03 | 19.94 |
| Send/Data | Pion | 199.576 | 165.630 | 279.945 | 300.64 | 997.88 | 1.79 |
| Send/Data | Go (pion/turn) | 230.602 | 188.570 | 497.880 | 260.19 | 1153.01 | 43.98 |
| Allocate | Pion | 323.132 | 222.714 | 346.541 | 33.42 | 3231.32 | 1.79 |
| Allocate | Go (pion/turn) | 407.982 | 334.384 | 534.322 | 26.47 | 4079.82 | 26.91 |

### TIFF 解码

AMD Ryzen 7 7745HX, Linux x86_64，Pion `062d379d` release 对 golang.org/x/image/tiff v0.48.0, go1.27.4。每轮解码 20 次，预热 1 轮，交替采样 5 轮，各输入的输出逐字节一致。[完整指标](packages/tiff/README.md) · [数据](docs/data/tiff_bench.json)

| 输入 | Pion (ms) | Go (ms) | 倍率 | 判读 |
| --- | ---: | ---: | ---: | --- |
| `rgb8_raw` | 33.718 | 55.454 | 1.64× | 快 |
| `rgb8_packbits` | 42.387 | 90.769 | 2.14× | 快 |
| `rgb8_lzw_predictor` | 174.370 | 254.943 | 1.46× | 快 |
| `rgb8_deflate_predictor` | 107.300 | 219.151 | 2.04× | 快 |
| `gray16_lzw` | 163.545 | 541.406 | 3.31× | 快 |

### DjVu 解码

AMD Ryzen 7 7745HX, Debian 13, Linux 6.12.122+deb13-amd64 x86_64，三种配置绑定相同的 1 个逻辑核。Pion 基线提交 `0c308b56`，优化版解码器源码树 `25012c25`。两版使用 Pion `3ce68b25` release，与 ddjvu (Debian djvulibre-bin 3.5.28-2.2) 在同轮交替对拍。参考程序以命令行黑盒运行。每次运行都是一个进程，解码一次并向标准输出写 PPM RGB24。预热 1 轮，交替采样 11 轮，各输入的输出逐字节一致。7 项中 Pion 快 1 项，慢 6 项，持平 0 项。[完整指标](packages/djvu/README.md) · [数据](docs/data/djvu_bench.json)

| 输入 | Pion (ms) | 参考 (ms) | 倍率 | Pion / 参考峰值 RSS (MiB) | 判读 |
| --- | ---: | ---: | ---: | ---: | --- |
| `bilevel_text_2480x3508` | 71.983 | 46.572 | 0.65× | 64.85 / 40.29 | 慢 |
| `photo_color_1600x1200` | 76.483 | 54.627 | 0.71× | 36.52 / 24.61 | 慢 |
| `compound_fg44_1654x2339` | 70.114 | 48.741 | 0.70× | 34.13 / 30.65 | 慢 |
| `compound_fgbz_1240x1754` | 28.258 | 25.347 | 0.90× | 19.78 / 19.59 | 慢 |
| `photo_gray_1024x1024` | 43.504 | 21.432 | 0.49× | 10.21 / 14.29 | 慢 |
| `all_pages_5` | 299.477 | 176.163 | 0.59× | 64.85 / 40.22 | 慢 |
| `shared_djbz_10p` | 2.649 | 19.704 | 7.44× | 1.96 / 7.27 | 快 |

### GIF89a 索引帧编码

AMD Ryzen 7 7745HX, Linux 6.12.122 x86_64, CPU 0 affinity，Pion `062d379d` release、Go 1.24.4 `image/gif`，GCC 14.2.0。预热 1 轮，交替采样 5 轮。两端输出的 GIF 逐字节一致。计时含进程启动与输入读取，RSS 含基准预载的输入帧。
[复现脚本](packages/gif/bench/bench_compare.py) · [采样与 SHA-256](docs/data/gif_encode_bench.json)

| 输入 | Pion / Go 中位数 (ms) | Pion / Go 吞吐 (MB/s) | Pion / Go 峰值 RSS (MiB) | 倍率 |
| --- | ---: | ---: | ---: | ---: |
| 64×64 × 1 帧，重复 800 次 | 28.618 / 27.631 | 114.50 / 118.59 | 1.73 / 8.26 | 0.97× |
| 1920×1080 × 1 帧，重复 4 次 | 105.773 / 82.607 | 78.42 / 100.41 | 5.68 / 5.73 | 0.78× |
| 640×360 × 24 帧，重复 2 次 | 108.564 / 96.825 | 101.87 / 114.22 | 12.24 / 11.95 | 0.89× |

### GIF LZW 编码热路径

Pinshot 640×360, 30 input frames, high motion，Pion `ad7ef8e3` release。对照 `0.3.1` 与 `0.3.2` 的同一编码入口，九轮配对墙钟取每轮比值的中位数。[测量数据](docs/data/gif_lzw_fast_path.json)

| 指标 | 基线 | 新版 | 变化 |
| --- | ---: | ---: | ---: |
| Apple M5 Pro 墙钟中位数（ms） | 64.811 | 62.240 | -4.4%（配对） |
| AMD Ryzen 7 7745HX Callgrind 指令数 | 1,920,306,168 | 1,832,664,312 | -4.56% |

### GIF 逐帧解码

AMD Ryzen 7 7745HX, Linux 6.12.122 x86_64, 单核绑定，Pion `062d379d` release、Go 1.24.4 `image/gif`，GCC 14.2.0。预热 1 轮，交替采样 9 轮。960×540 动画依次合成每一帧。三路实现全部合成帧的 SHA-256 一致，计时轮次比较末帧。逐帧接口通过 mmap 读取输入，峰值 RSS 含已映射的文件页，匿名内存不含。
[复现脚本](packages/gif/bench/bench_compare.py) · [采样与 SHA-256](docs/data/gif_play_bench.json)

| 输入 | 逐帧 / `decode` / Go 中位数 (ms) | 逐帧 / `decode` / Go 峰值 RSS (MiB) | 逐帧匿名内存 (MiB) | 对 Go 配对倍率 [95% 区间] |
| --- | ---: | ---: | ---: | ---: |
| 局部更新 × 30 帧（0.6 MB） | 29.0 / 63.1 / 29.3 | 8.9 / 62.0 / 12.0 | 6.8 | 1.0284 [0.9761, 1.0834] |
| 局部更新 × 300 帧（5.0 MB） | 175.8 / 558.6 / 199.9 | 13.0 / 601.0 / 43.8 | 6.9 | 0.9497 [0.7509, 1.2012] |
| 整帧重绘 × 30 帧（5.5 MB） | 156.6 / 187.3 / 151.9 | 11.6 / 66.6 / 28.1 | 4.8 | 1.0822 [0.8622, 1.3582] |
| 整帧重绘 × 300 帧（55.2 MB） | 1456.5 / 1846.6 / 1363.6 | 59.0 / 648.8 / 216.2 | 4.9 | 0.9436 [0.8974, 0.9922] |

### PNG 按行编码

AMD Ryzen 7 7745HX, Linux x86_64，png 0.1.4（`c4a94afd`），Pion `062d379d` release。生成并编码 4096×4096 RGBA，`PngRowWriter` 每批 64 行，`encode_rgba` 一次整图。预热 1 轮，交替采样 11 轮。两个文件字节不同，计时前各自解码并与源像素逐字节比对。[完整指标](packages/png/README.md) · [数据](docs/data/png_rows_bench.json)

| 指标 | `PngRowWriter` | `encode_rgba` | 判读 |
| --- | ---: | ---: | --- |
| 中位数 (ms) | 321.693 | 281.469 | 0.87×，慢 |
| 文件 (B) | 296,047 | 273,926 | +8.1% |
| 峰值 RSS (MiB) | 4.52 | 131.39 | -96.6% |

### SHA-1

AMD Ryzen 7 7745HX, Linux x86_64，crypto 0.8.8（`c4a94afd`）对 0.8.7 内核（`a107ff51`）和 Go crypto/sha1, go1.26.0，Pion `062d379d` release。流式哈希 16 MiB，预热 1 轮，交替采样 11 轮，输出逐字节一致。Wasm32 用 Node v24.22.1，未经 `wasm-opt`。时间含进程启动，Node 启动会压低 Wasm32 倍率。倍率为对照中位数 ÷ 0.8.8 中位数。[数据](docs/data/crypto_sha1_bench.json)

| 目标 | 对照 | 0.8.8 (ms) | 对照 (ms) | 倍率 | 判读 |
| --- | --- | ---: | ---: | ---: | --- |
| native | 0.8.7 | 25.291 | 45.693 | 1.81× | 快 |
| native | Go | 25.291 | 9.075 | 0.36× | 慢 |
| wasm32 | 0.8.7 | 58.430 | 225.238 | 3.85× | 快 |

[PR #515](https://github.com/AFK-surf/pion-packages/pull/515) 另记录了各消息长度的新旧内核对比：7 轮交替，单核，每轮摘要一致，未记录 CPU 型号和 stdout SHA-256，仓内基准不含这些负载。同一记录中 16 MiB 流式哈希对 go1.24.4 为 24.2 对 11.8 ms（0.49×）。

| 负载 | Native 旧 → 新 (ms) | 倍率 | Wasm32 旧 → 新 (ms) | 倍率 |
| --- | ---: | ---: | ---: | ---: |
| 64 KiB updates, 128 MiB | 344 → 179 | 1.92× | 1522 → 203 | 7.50× |
| one-shot 4 KiB × 20,000 | 214 → 113 | 1.89× | 954 → 134 | 7.12× |
| one-shot 64 B × 500,000 | 208 → 129 | 1.61× | 926 → 183 | 5.06× |
| one-shot 20 B × 1,000,000 | 270 → 170 | 1.59× | 1251 → 263 | 4.76× |
| HMAC-SHA1 20 B × 300,000 | 130 → 89 | 1.46× | 542 → 151 | 3.59× |

### DTLS 1.2

AMD Ryzen 7 7745HX, Debian 13，Pion `062d379d` release 对 OpenSSL 3.5.10 和 webrtc-rs 0.17.4。客户端与服务端同进程、单核，握手为 P-256 证书双向认证加 X25519，记录为 1,163 字节明文封装后解开。预热 1 轮，交替采样 15 轮，输出逐字节一致，计时含进程启动。倍率为参考中位数 ÷ Pion 中位数。[完整指标与置信区间](packages/dtls/README.md) · [数据](docs/data/dtls_bench.json)

| 负载 | 对照 | Pion (ms) | 对照 (ms) | Pion / 对照 | 倍率 | 判读 |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| 400 次握手 | OpenSSL | 474.9 | 172.8 | 1187 µs / 432 µs | 0.36× | 慢 |
| 400 次握手 | webrtc-rs | 474.9 | 325.1 | 1187 µs / 813 µs | 0.68× | 慢 |
| 250,000 条记录 | OpenSSL | 138.5 | 237.0 | 2100 MB/s / 1227 MB/s | 1.71× | 快 |
| 250,000 条记录 | webrtc-rs | 138.5 | 791.2 | 2100 MB/s / 368 MB/s | 5.71× | 快 |

### Zstandard 解码与压缩热循环

同一编译器 Pion `ad7ef8e3` release 构建本版与 zstd 0.3.0，对照 libzstd 1.5.7（Rust `zstd` 0.13.3）。1 MiB 语料，预热 1 轮，交替采样 9 轮，stdout 逐字节一致。倍率为逐轮配对比值的中位数与自助法 95% 区间，含进程启动。[复现脚本](packages/zstd/bench/run_bench.sh) · [原始采样、RSS 与 SHA-256](docs/data/zstd_bench.json)

- x86-64：AMD Ryzen 7 7745HX, Linux x86_64, 单核绑定
- arm64：Apple M5 Pro, macOS 27.3；前四项采样时机器另有负载，绝对速度偏低，两项解压的区间较宽

| 主机 | 负载 | 本版 (MB/s) | 相对旧版 | 相对 libzstd | 峰值 RSS 旧 → 新 (MiB) | 对 libzstd |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| x86-64 | 解压网页 | 2325 | 1.10× [1.09, 1.10] | 0.79× [0.78, 0.80] | 3.79 → 3.75 | 慢 |
| x86-64 | 解压二进制日志 | 1286 | 1.26× [1.25, 1.27] | 0.76× [0.76, 0.77] | 4.03 → 3.91 | 慢 |
| x86-64 | L3 压缩网页 | 921 | 1.36× [1.34, 1.38] | 0.75× [0.75, 0.77] | 5.10 → 5.16 | 慢 |
| x86-64 | L3 压缩二进制日志 | 326 | 1.40× [1.39, 1.45] | 0.64× [0.63, 0.65] | 5.50 → 5.62 | 慢 |
| x86-64 | L1 压缩网页 | 1031 | 1.18× [1.17, 1.33] | 0.66× [0.65, 0.66] | 4.74 → 5.29 | 慢 |
| x86-64 | L1 压缩二进制日志 | 401 | 1.19× [1.18, 1.25] | 0.58× [0.57, 0.58] | 5.21 → 5.55 | 慢 |
| x86-64 | L9 压缩网页 | 95 | 1.11× [1.08, 1.18] | 0.55× [0.54, 0.57] | 16.66 → 16.30 | 慢 |
| x86-64 | L9 压缩二进制日志 | 65 | 1.07× [1.06, 1.09] | 0.52× [0.51, 0.53] | 17.20 → 16.75 | 慢 |
| x86-64 | 流式解压网页 | 1758 | 1.08× [1.07, 1.08] | 0.67× [0.67, 0.69] | 6.97 → 6.92 | 慢 |
| x86-64 | 流式解压二进制日志 | 1084 | 1.22× [1.21, 1.23] | 0.69× [0.68, 0.69] | 7.11 → 7.01 | 慢 |
| x86-64 | 流式 L3 压缩网页 | 662 | 1.27× [1.19, 1.29] | 0.63× [0.60, 0.65] | 6.91 → 6.91 | 慢 |
| x86-64 | 流式 L3 压缩二进制日志 | 291 | 1.35× [1.34, 1.37] | 0.59× [0.57, 0.62] | 7.96 → 7.86 | 慢 |
| arm64 | 解压网页 | 1475 | 1.25× [1.12, 1.74] | 0.97× [0.91, 1.03] | 4.14 → 4.11 | 慢 |
| arm64 | 解压二进制日志 | 790 | 1.48× [1.26, 1.84] | 0.89× [0.81, 1.02] | 4.36 → 4.28 | 慢 |
| arm64 | L3 压缩网页 | 976 | 1.22× [1.20, 1.24] | 0.77× [0.75, 0.78] | 5.52 → 5.66 | 慢 |
| arm64 | L3 压缩二进制日志 | 431 | 1.56× [1.51, 1.62] | 0.76× [0.74, 0.78] | 6.06 → 6.17 | 慢 |
| arm64 | L1 压缩网页 | 1122 | 1.05× [1.03, 1.10] | 0.67× [0.65, 0.68] | 5.22 → 5.78 | 慢 |
| arm64 | L1 压缩二进制日志 | 538 | 1.11× [1.10, 1.12] | 0.65× [0.64, 0.65] | 5.70 → 6.08 | 慢 |
| arm64 | L9 压缩网页 | 131 | 1.06× [1.05, 1.07] | 0.56× [0.56, 0.57] | 17.12 → 16.73 | 慢 |
| arm64 | L9 压缩二进制日志 | 88 | 1.05× [1.03, 1.08] | 0.57× [0.57, 0.58] | 17.64 → 17.64 | 慢 |
| arm64 | 流式解压网页 | 2037 | 1.13× [1.09, 1.15] | 0.69× [0.69, 0.71] | 7.47 → 7.30 | 慢 |
| arm64 | 流式解压二进制日志 | 1259 | 1.33× [1.32, 1.35] | 0.74× [0.73, 0.75] | 7.48 → 7.41 | 慢 |
| arm64 | 流式 L3 压缩网页 | 1069 | 1.19× [1.17, 1.20] | 0.72× [0.71, 0.74] | 7.34 → 7.47 | 慢 |
| arm64 | 流式 L3 压缩二进制日志 | 510 | 1.53× [1.51, 1.54] | 0.75× [0.75, 0.75] | 8.44 → 8.38 | 慢 |

### SCTP 与 WebRTC 数据通道

Linux x86_64, AMD Ryzen 7 7745HX，sctp 0.1.0，Pion `ad7ef8e3` release 对 sctp-proto 0.11.0（webrtc-rs/sctp 的 Sans-IO 分支）。同进程两端互传并逐条比对内容，预热 1 轮，交替采样 11 轮，输出逐字节一致。倍率为 sctp-proto 中位数 ÷ Pion 中位数，附 95% 置信区间。[完整指标](packages/sctp/README.md#benchmark) · [数据](docs/data/sctp_bench.json)

| 负载 | Pion (ms) | sctp-proto (ms) | 倍率 | 95% 区间 | 判读 |
| --- | ---: | ---: | ---: | ---: | --- |
| `crc` | 625.5 | 491.9 | 0.79× | 0.77–0.86 | 慢 |
| `bulk` | 918.1 | 1389.1 | 1.51× | 1.26–1.58 | 快 |
| `small` | 815.6 | 3124.7 | 3.83× | 3.66–4.34 | 快 |
| `lossy` | 247.0 | 362.0 | 1.47× | 1.39–1.58 | 快 |

### prop

Linux x86_64 (8 vCPU paravirtual VM)，`prop` `0.1.2`，Pion `a20749c6` release 对 Node.js v24.22.1。工作负载：`100k tape draws + 256-step ddmin shrink + 501-state BFS`（100,501 ops）。预热 1 轮，交替采样 5 轮，stdout（56 B）逐字节一致。共享宿主采集（采样前 1 分钟负载 7.86），计时含进程启动，Node.js 基线含 BigInt 运算与运行时启动开销。[复现脚本](packages/prop/bench/run_bench.sh) · [原始样本与 SHA-256](docs/data/prop_bench.json)

| 实现 | 中位数 (ms) | Min (ms) | P95 (ms) | ns/op | 峰值 RSS (MiB) | 倍率 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `node_ref` | 167.916 | 139.036 | 201.063 | 1670.79 | 57.94 | 1.00× |
| `pion_native` | 17.916 | 17.125 | 24.760 | 178.27 | 3.40 | 9.37× |

## 独立复测

Intel Xeon 2.20 GHz, 12 vCPU, Linux 6.6 x86_64（1-minute load 0.5–2.0, no other workload）。包源码 `e8df8d0`，Pion 编译器 `558855c`，Rust 1.100.0, Go 1.27.3, GCC 13.3.0。预热 1 轮，交替采样 9 轮。倍率为参考中位数 ÷ Pion 中位数，保留两位小数。[复测口径与原文](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L33-L78)

| 包 | 工作负载 | 参考实现 | Pion (ms) | 参考 (ms) | 倍率 | 判读与限制 |
| --- | --- | --- | ---: | ---: | ---: | --- |
| [`json5`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L39) | W1 带注释 JSON5 配置解析成值树（300 × 95.6 KB） | Rust `json5 =1.3.8` + `serde_json` | 343.26 | 500.42 | 1.46× | 快。等量 |
| [`json5`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L40) | W2 解析后序列化为标准 JSON（200 × 95.6 KB） | Rust `json5 =1.3.8` + `serde_json` | 320.92 | 398.59 | 1.24× | 快。等量 |
| [`json5`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L41) | W3 Pointer 查询 + Patch（100,000 ops） | Rust `json-patch =4.2.0` | 273.22 | 315.28 | 1.15× | 快。等量 |
| [`sql`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L42) | W1 PostgreSQL 语句解析（10 条 × 2,000） | Rust `sqlparser =0.53.0`（glibc 分配器） | 296.85 | 1044.89 | 3.52× | 校验范围有限。等量；校验只比语句种类 |
| [`sql`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L43) | W2 大脚本分词（10 × 969.6 KB） | Rust `sqlparser =0.53.0`（glibc 分配器） | 275.46 | 819.91 | 2.98× | 快。等量 |
| [`sql`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L44) | W3 解析 → `to_sql()` → 重解析（10,000 ops） | Rust `sqlparser =0.53.0`（glibc 分配器） | 331.65 | 1111.95 | 3.35× | 快。等量 |
| [`fts`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L45) | 10,000 文档建索引 + 30 查询（单次 31–71 ms，偏短） | SQLite 3.45.1 FTS5（C，系统库） | 30.91 | 71.40 | 2.31× | 快。等量；内存索引对数据库引擎的索引 |
| [`fts`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L46) | 10,000 文档建索引 + 600 查询 | SQLite 3.45.1 FTS5（C，系统库） | 99.42 | 606.75 | 6.10× | 快。等量；内存索引对数据库引擎的索引 |
| [`fts`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L47) | 10,000 文档建索引 + 3,000 查询 | SQLite 3.45.1 FTS5（C，系统库） | 388.29 | 2848.95 | 7.34× | 快。等量；内存索引对数据库引擎的索引 |
| [`fts`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L48) | 100,000 文档建索引 + 600 查询 | SQLite 3.45.1 FTS5（C，系统库） | 918.03 | 6072.41 | 6.61× | 快。等量；内存索引对数据库引擎的索引；Pion 峰值 RSS 54 MiB 对 35 MiB |
| [`markdown`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L49) | 25 MB Mixed GFM → HTML | Rust `pulldown-cmark 0.13` | 505.61 | 468.16 | 0.93× | 慢。等量；49.7 MB HTML 逐字节一致 |
| [`texmath`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L50) | 61 条共同公式 × 1,000 → MathML | Rust `math-core =0.9.0` | 545.50 | 303.46 | 0.56× | 校验范围有限。等量；规范化后一致 |
| [`texmath`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L51) | 500 条公式 × 100 → MathML | Node.js 上的 KaTeX 0.19.1（JavaScript，非原生实现） | 583.33 | 3173.15 | 5.44× | 快。输出逐字节一致；不是原生对照 |
| [`wgsl`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L52) | 3 份着色器 → MSL + GLSL（2,800 次编译） | Rust `naga =24.0.0` | 878.70 | 1007.90 | 1.15× | 工作负载有差异。**不等量**：naga 多一层 IR 与 uniformity 校验 |
| [`unicode_segment`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L53) | 多语种语料，字素 + 词 + `unicode_words` + 句（× 400） | Rust `unicode-segmentation =1.12.0` | 516.60 | 977.26 | 1.89× | 快。等量；逐边界哈希一致 |
| [`unicode_segment`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L54) | 技术文档语料，同上四遍（× 400） | Rust `unicode-segmentation =1.12.0` | 378.09 | 1486.86 | 3.93× | 快。等量 |
| [`html`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L55) | HTML5 文档解析成树并遍历（20 轮，6 倍语料） | Rust `scraper =0.22.0`（`html5ever`） | 394.39 | 395.72 | 1.00× | 持平。等量；Go `x/net/html` 为 236.24 ms |
| [`html`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L56) | CSS 选择器查询（250 次） | Rust `scraper =0.22.0`（`html5ever`） | 110.03 | 135.41 | 1.23× | 快。等量 |
| [`html`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L57) | XSS 清洗（20 轮，6 倍语料） | Rust `ammonia =4.0.0` | 736.64 | 1045.57 | 1.42× | 快。等量；清洗结果逐字节一致 |
| [`css`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L58) | `design_system` 2.09 MB 解析成规则树（× 10） | 基于 Rust `cssparser =0.35.0` 的同形状树（`audit/rust`） | 266.93 | 395.18 | 1.48× | 校验范围有限。对手的树是审计代码里写的；本次未比两棵树 |
| [`css`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L59) | `nesting_heavy` 1.74 MB 解析成规则树（× 10） | 基于 Rust `cssparser =0.35.0` 的同形状树（`audit/rust`） | 535.49 | 716.38 | 1.34× | 校验范围有限。对手的树是审计代码里写的；本次未比两棵树（五份语料 1.34x–2.05x） |
| [`gif`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L60) | 静态 512×512 GIF → RGBA（× 180） | Go `image/gif` | 754.09 | 549.66 | 0.73× | 慢。等量；像素一致 |
| [`gif`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L61) | 256×256 × 24 帧动画解码 + 合成（× 90） | Go `image/gif` | 582.01 | 600.05 | 1.03× | 快。等量；Go 侧合成写在基准里 |
| [`webp`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L62) | VP8L 无损 512×512 → RGBA（× 30） | Go `x/image/webp` | 378.61 | 340.04 | 0.90× | 慢。等量；像素一致。`libwebp 1.3.2`（C）179.24 ms，像素一致 |
| [`webp`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L63) | VP8 有损 512×512 → RGBA（× 30） | Go `x/image/webp` | 391.54 | 359.25 | 0.92× | 慢。等量。`libwebp` 94.97 ms（像素不同，仅参考） |
| [`webp`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L64) | VP8X + ALPH 512×512 → RGBA（× 30） | Go `x/image/webp` | 452.90 | 475.36 | 1.05× | 快。等量。`libwebp` 159.71 ms（像素不同，仅参考） |
| [`webp`](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L65) | VP8L 无损编码 512×512（× 10） | C `libwebp 1.3.2` `-z 4` | 438.51 | 2438.80 | 5.56× | 工作负载有差异。**不等量**：Pion 191,658 B，`libwebp` 169,396 B；`-z 0` 为 209.91 ms / 318,536 B |

## 缺少可比结果与失败记录

- **缺少对照或样本**。Markdown 树状 AST 和纯文本吞吐缺同构对手，旧总榜也保留了缺中位数或 RSS 的记录。[旧总榜示例](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L97-L106)
- **纯数据包**。查找、覆盖和产物体积分别记录。[tzdb](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8441-L8490) · [pinyin](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8915-L9200) · [Unicode 数据表](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4955-L5028)
- **未覆盖**。Folio 纯矢量结果只适用于本批页面和模式。[语料、范围及未纳入的页面](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6951-L7003)
- **失败和超时**。历史 release 测试在 Native 和 Wasm32 各通过 176/186 个成员，8 个失败、2 个超时。[完整审计、失败归类与复现](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11358-L11512)

## 历史索引

[固定提交的完整原文](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1) · [逐段去向](docs/data/history/root/ranges.csv) · [独立复测数据](docs/data/history/root/retest.json)

每条链接定位原文行段，包含旧小节标题及其场景、计时、校验、边界和复现说明。附带包级数据链接的段落也可能含有该段独有的对照或方法，均保存在固定行段。

| 原文小节 | 固定行段 | 相关包级数据 |
| --- | --- | --- |
| Pion Packages Cross-Language Benchmarks | [L1-L6](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1-L6) |  |
| <a name="测试环境与工具链基线"></a>测试环境与工具链基线 | [L7-L20](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7-L20) |  |
| <a name="对比方法学"></a>对比方法学 | [L21-L32](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L21-L32) |  |
| <a name="独立复测2026-12-10空闲主机每项运行不短于-100-ms"></a>独立复测（2026-12-10，空闲主机，每项运行不短于 100 ms） | [L33-L78](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L33-L78) |  |
| <a name="基准总榜v020--wave-415--wave-1734--base64--effect--crypto--浏览器与多媒体沉淀波-110--fts--v011-九包性能优化清零--tier-a-优化波次-18-基座包--tier-a-优化波次-28-生态包--tier-a-优化波次-38-生态包--tier-a-优化波次-48-生态包--tier-a-优化波次-58-生态包--tier-a-优化波次-68-生态包"></a>历史基准总榜 | [L79-L478](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L79-L478) | [email](packages/email/BENCHMARKS.md) · [mime](packages/mime/BENCHMARKS.md) |
| <a name="v011-九包性能优化清零"></a>v0.1.1 九包性能优化清零 | [L479-L507](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L479-L507) |  |
| <a name="tier-a-优化波次-18-基座包"></a>Tier A 优化波次 1（8 基座包） | [L508-L546](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L508-L546) |  |
| <a name="tier-a-优化波次-28-生态包"></a>Tier A 优化波次 2（8 生态包） | [L547-L582](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L547-L582) |  |
| <a name="tier-a-优化波次-38-生态包"></a>Tier A 优化波次 3（8 生态包） | [L583-L617](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L583-L617) |  |
| <a name="tier-a-优化波次-48-生态包"></a>Tier A 优化波次 4（8 生态包） | [L618-L663](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L618-L663) |  |
| <a name="tier-a-优化波次-58-生态包"></a>Tier A 优化波次 5（8 生态包） | [L664-L698](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L664-L698) | [email](packages/email/BENCHMARKS.md) |
| <a name="tier-a-优化波次-68-生态包tier-a-收官"></a>Tier A 优化波次 6（8 生态包，Tier A 收官） | [L699-L730](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L699-L730) |  |
| <a name="各包明细"></a>各包明细 | [L731-L732](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L731-L732) |  |
| <a name="markdown"></a><a name="markdown-v051--html-渲染"></a><a name="markdown-v050--数学和序列化"></a><a name="markdown-v060--零-ast-纯文本与流式解析"></a><a name="历史基准"></a>markdown | [L733-L843](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L733-L843) |  |
| <a name="texmath"></a><a name="直接写出路径的分配削减未升版本号"></a><a name="v034-短公式直接写出-mathml"></a><a name="token-去装箱与命令-id-分发基线-6fdce06d1b"></a>texmath | [L844-L1021](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L844-L1021) |  |
| <a name="mermaid"></a>mermaid | [L1022-L1142](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1022-L1142) |  |
| <a name="time"></a>time | [L1143-L1180](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1143-L1180) |  |
| <a name="toml"></a>toml | [L1181-L1196](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1181-L1196) |  |
| <a name="yaml"></a>yaml | [L1197-L1220](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1197-L1220) |  |
| <a name="diff"></a>diff | [L1221-L1245](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1221-L1245) |  |
| <a name="cbor"></a>cbor | [L1246-L1280](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1246-L1280) |  |
| <a name="crdt"></a><a name="v031-文本编辑与远端应用"></a>crdt | [L1281-L1467](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1281-L1467) |  |
| <a name="highlight"></a>highlight | [L1468-L1496](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1468-L1496) |  |
| <a name="glob"></a>glob | [L1497-L1519](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1497-L1519) |  |
| <a name="websocket"></a>websocket | [L1520-L1541](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1520-L1541) |  |
| <a name="tar"></a>tar | [L1542-L1576](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1542-L1576) |  |
| <a name="semver"></a>semver | [L1577-L1611](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1577-L1611) |  |
| <a name="uuid"></a>uuid | [L1612-L1638](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1612-L1638) |  |
| <a name="url"></a>url | [L1639-L1668](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1639-L1668) |  |
| <a name="http1"></a>http1 | [L1669-L1708](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1669-L1708) |  |
| <a name="jwt"></a>jwt | [L1709-L1736](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1709-L1736) |  |
| <a name="xml"></a>xml | [L1737-L1785](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1737-L1785) |  |
| <a name="csv"></a>csv | [L1786-L1830](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1786-L1830) |  |
| <a name="regex"></a>regex | [L1831-L1891](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1831-L1891) |  |
| <a name="flate"></a><a name="flate-v017"></a><a name="flate-0111"></a><a name="wall-clock"></a><a name="process-cpu"></a><a name="standalone-tags-and-workspace-dependencies"></a><a name="checksum-throughput-and-footprint"></a><a name="idat-follow-up"></a><a name="compiler-pin-checks"></a>flate | [L1892-L2130](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L1892-L2130) |  |
| <a name="decimal"></a>decimal | [L2131-L2174](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2131-L2174) |  |
| <a name="template"></a>template | [L2175-L2220](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2175-L2220) |  |
| <a name="cron"></a>cron | [L2221-L2278](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2221-L2278) |  |
| <a name="msgpack"></a>msgpack | [L2279-L2336](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2279-L2336) |  |
| <a name="json5"></a>json5 | [L2337-L2397](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2337-L2397) |  |
| <a name="html"></a>html | [L2398-L2443](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2398-L2443) |  |
| <a name="cli"></a>cli | [L2444-L2505](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2444-L2505) |  |
| <a name="sql"></a>sql | [L2506-L2542](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2506-L2542) |  |
| <a name="graph"></a>graph | [L2543-L2597](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2543-L2597) |  |
| <a name="css"></a>css | [L2598-L2623](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2598-L2623) |  |
| <a name="base64"></a>base64 | [L2624-L2642](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2624-L2642) |  |
| <a name="effect"></a>effect | [L2643-L2654](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2643-L2654) |  |
| <a name="crypto"></a><a name="ed25519-in-crypto-087"></a><a name="ed25519-in-crypto-086"></a><a name="ed25519-verification-in-crypto-085"></a><a name="earlier-crypto-results"></a>crypto | [L2655-L2779](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2655-L2779) |  |
| <a name="brotli"></a><a name="主榜四项"></a><a name="独立审计七项"></a><a name="small-q5-分阶段诊断"></a><a name="独立复测"></a><a name="brotli-019-小包解码"></a><a name="主榜"></a><a name="独立基准"></a><a name="各实现明细"></a><a name="small-q5-分阶段探针"></a>brotli | [L2780-L2963](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2780-L2963) |  |
| <a name="unicode_bidi"></a>unicode_bidi | [L2964-L2976](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2964-L2976) |  |
| <a name="hyphenation"></a>hyphenation | [L2977-L3014](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L2977-L3014) |  |
| <a name="pdf"></a><a name="pdf-v030"></a><a name="pdf-v040"></a><a name="pdf-v041"></a>pdf | [L3015-L3098](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3015-L3098) |  |
| <a name="fts"></a>fts | [L3099-L3120](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3099-L3120) |  |
| <a name="zip"></a>zip | [L3121-L3150](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3121-L3150) |  |
| <a name="dns"></a>dns | [L3151-L3192](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3151-L3192) |  |
| <a name="protobuf"></a>protobuf | [L3193-L3234](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3193-L3234) |  |
| <a name="graphql"></a>graphql | [L3235-L3264](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3235-L3264) |  |
| <a name="woff2"></a>woff2 | [L3265-L3276](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3265-L3276) |  |
| <a name="mp4"></a>mp4 | [L3277-L3291](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3277-L3291) |  |
| <a name="glsl"></a>glsl | [L3292-L3303](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3292-L3303) |  |
| <a name="http2"></a><a name="1-hpack-header-stream-decode-100000-header-blocks-huffman--dynamic-table"></a><a name="2-hpack-batch-header-encode-100000-header-blocks-huffman-on--dynamic-table"></a><a name="3-mixed-http2-frame-engine-200000-frames-deframe--continuation--hpack"></a><a name="objective-analysis"></a>http2 | [L3304-L3352](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3304-L3352) |  |
| <a name="jsonschema"></a><a name="end-to-end-workloads-run_benchsh-includes-process-start-up--json-parse--compile"></a><a name="steady-state-validation-slope-fixed-start-up-removed-2000-iterations"></a><a name="adversarial-head-to-head-benchmarks-auditrun_auditsh-bench"></a><a name="benchmark-takeaways"></a>jsonschema | [L3353-L3401](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3353-L3401) |  |
| <a name="mime"></a><a name="v030-immutable-media-types"></a><a name="v024-media-type-parsing-and-separate-hash-control"></a><a name="original-driver"></a><a name="zero-copy-hash-diagnostic"></a><a name="paired-headers_mt-checks"></a><a name="allocation-and-cpu-profiles"></a><a name="v023-media-type-parsing-and-accessors"></a><a name="media-type-parser-trials-on-pion-d599b924-022-unchanged"></a><a name="v022-media-type"></a><a name="v021"></a><a name="historical-v010-red-team-adversarial-performance-probes-sh-packagesmimeauditrun_auditsh-perf"></a>mime | [L3402-L3680](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3402-L3680) | [mime](packages/mime/BENCHMARKS.md) |
| <a name="asn1"></a><a name="1-real-pem-cert-chain-full-parse-100-multi-algo-x509-v3-certs--100--10000-certs-11010800-b"></a><a name="2-pure-der-x509-v3-parse--3-san-hostname-verify-50000-certs-38604000-b"></a><a name="3-generic-asn1-der-tlv-encode--decode-roundtrip-100000-structures-7635000-b"></a><a name="4-adversarial-shape-x509-benchmarks-auditrun_auditsh-bench"></a><a name="honest-performance-notes"></a>asn1 | [L3681-L3744](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3681-L3744) |  |
| <a name="sdp"></a>sdp | [L3745-L3756](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3745-L3756) |  |
| <a name="stun"></a>stun | [L3757-L3767](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3757-L3767) |  |
| <a name="rtp"></a>rtp | [L3768-L3780](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3768-L3780) |  |
| <a name="webm"></a>webm | [L3781-L3793](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3781-L3793) |  |
| <a name="csp"></a>csp | [L3794-L3804](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3794-L3804) |  |
| <a name="cel"></a>cel | [L3805-L3816](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3805-L3816) |  |
| <a name="wasm"></a>wasm | [L3817-L3828](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3817-L3828) |  |
| <a name="ical"></a>ical | [L3829-L3840](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3829-L3840) |  |
| <a name="ssh"></a>ssh | [L3841-L3855](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3841-L3855) |  |
| <a name="http_client"></a><a name="v010池化-http11-keep-alive-与-http2-多路复用调度对-rust-hyper"></a><a name="h1-keep-alive-pooled-round-trips-10000-sequential-requests-one-connection"></a><a name="h1-keep-alive-pooled-round-trips-100000"></a><a name="h2-multiplexed-dispatch-10000-requests-100-concurrent-streams-one-connection"></a><a name="h2-multiplexed-dispatch-100000"></a>http_client | [L3856-L3906](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3856-L3906) |  |
| <a name="http_cache"></a>http_cache | [L3907-L3917](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3907-L3917) |  |
| <a name="git"></a>git | [L3918-L3930](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3918-L3930) |  |
| <a name="jq"></a>jq | [L3931-L3974](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3931-L3974) |  |
| <a name="qrcode"></a>qrcode | [L3975-L3986](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3975-L3986) |  |
| <a name="mqtt"></a>mqtt | [L3987-L3999](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L3987-L3999) |  |
| <a name="bson"></a><a name="w1-bson-decode-50000-composite-documents-12012500-b"></a><a name="w2-bson-encode-50000-composite-documents-12012500-b"></a><a name="w3-bson--extended-json-v2-canonical--relaxed-roundtrip-20000-docs-4805000-b"></a>bson | [L4000-L4033](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4000-L4033) |  |
| <a name="resp"></a><a name="w1-200000-mixed-resp3-responses-streaming-decode-137b-chunks"></a><a name="w2-500000-pipelined-commands-encode--decode-roundtrip-setgethsetmget"></a><a name="w3-2000000-cluster-key_slot-hash_tag--500000-movedask-redirect-parse"></a>resp | [L4034-L4069](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4034-L4069) |  |
| <a name="hcl"></a><a name="w1-large-terraform-infra-config-1111-top-level--2111-total-blocks-parse--ast-walk-15x"></a><a name="w2-batch-parse--evalcontext-full-expressions--for--templates--built-ins-1000x"></a><a name="w3-batch-canonical-formatting-format_hcl-vs-hclwriteformat-3000x"></a><a name="objective-performance--tradeoff-notes"></a>hcl | [L4070-L4110](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4070-L4110) |  |
| <a name="email"></a><a name="email-018-with-crypto-087"></a><a name="email-016-with-crypto-086"></a><a name="email-015-with-crypto-086"></a><a name="email-015-with-crypto-085"></a><a name="v015-w1-mime-tree"></a><a name="v014"></a><a name="dkim-cost-breakdown"></a>email | [L4111-L4263](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4111-L4263) | [email](packages/email/BENCHMARKS.md) |
| <a name="jsonpath"></a>jsonpath | [L4264-L4277](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4264-L4277) |  |
| <a name="svg"></a>svg | [L4278-L4293](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4278-L4293) |  |
| <a name="promql"></a>promql | [L4294-L4307](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4294-L4307) |  |
| <a name="lua"></a>lua | [L4308-L4322](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4308-L4322) |  |
| <a name="openapi"></a>openapi | [L4323-L4337](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4323-L4337) |  |
| <a name="avro"></a>avro | [L4338-L4351](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4338-L4351) |  |
| <a name="kdl"></a>kdl | [L4352-L4367](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4352-L4367) |  |
| <a name="xpath"></a>xpath | [L4368-L4383](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4368-L4383) |  |
| <a name="json"></a>json | [L4384-L4397](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4384-L4397) |  |
| <a name="sse"></a>sse | [L4398-L4411](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4398-L4411) |  |
| <a name="proxy"></a>proxy | [L4412-L4425](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4412-L4425) |  |
| <a name="gif"></a>gif | [L4426-L4440](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4426-L4440) |  |
| <a name="webvtt"></a>webvtt | [L4441-L4456](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4441-L4456) |  |
| <a name="webp"></a>webp | [L4457-L4474](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4457-L4474) |  |
| <a name="wgsl"></a>wgsl | [L4475-L4496](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4475-L4496) |  |
| <a name="exif"></a>exif | [L4497-L4520](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4497-L4520) |  |
| <a name="icc"></a><a name="scenario-a解析--transformto_srgb--饱和探针每-profile-20000-次"></a><a name="scenario-b19201080-rgba8-display-p3--srgb20-帧41472000-px165888000-b"></a>icc | [L4521-L4559](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4521-L4559) |  |
| <a name="encoding"></a><a name="v011-性能优化复测linux-x86_64"></a>encoding | [L4560-L4607](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4560-L4607) |  |
| <a name="css_color"></a><a name="v011-性能优化复测linux-x86_64-1"></a><a name="scenario-acss-color-4-解析--srgb-转换2042-条--100204200-次6250700-b"></a><a name="scenario-b4-段色彩空间管线-srgb--oklch--display-p3--lab--srgb2042-色--200408400-次"></a>css_color | [L4608-L4654](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4608-L4654) |  |
| <a name="cookie"></a><a name="v011-性能优化复测linux-x86_64-2"></a><a name="scenario-arfc-6265bis-set-cookie-解析200-条--2000400000-次26000000-b"></a><a name="scenario-bmozilla-psl-可注册域--公共后缀查找106-域--2000212000-次2786000-b"></a>cookie | [L4655-L4693](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4655-L4693) |  |
| <a name="opentype"></a><a name="v011-性能优化复测linux-x86_64-3"></a><a name="scenario-aarialttf3381-字形200-次154647200-b"></a><a name="scenario-bsynthetic_512ttf512-字形-2-轴可变字体200-次4559200-b"></a>opentype | [L4694-L4730](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4694-L4730) |  |
| <a name="hls"></a><a name="主语料benchgen_corpuspy70-个播放列表--50-次3500-次解析21627600-b"></a><a name="现实语料auditdiffaltbenchpy60-个播放列表--5-次300-次解析42287085-b"></a>hls | [L4731-L4758](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4731-L4758) |  |
| <a name="dash"></a><a name="主语料benchgen_datapy60-个-mpd--200-次12000-次解析23996400-b"></a><a name="现实语料auditdiffaltbenchpy12-个-mpd1078211-b"></a>dash | [L4759-L4786](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4759-L4786) |  |
| <a name="lepton"></a><a name="baseline-512512-rgb-jpeg-sof0-50288-b-往返-10502880-b"></a><a name="progressive-512512-luma-jpeg-sof2-44142-b-往返-10441420-b"></a><a name="baseline-512512-rgb-jpeg-sof0-50288-b-解码-10502880-b"></a>lepton | [L4787-L4819](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4787-L4819) |  |
| <a name="bzip2"></a><a name="1-l6-压缩768-kib--3--2359296-b"></a><a name="2-l6-解压768-kib--10--7864320-b"></a>bzip2 | [L4820-L4843](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4820-L4843) |  |
| <a name="preflate"></a><a name="zlib-l1186902-b-deflate-3--2892498-b-明文"></a><a name="zlib-l6151737-b-deflate-3--2892498-b-明文"></a><a name="zlib-l9136769-b-deflate-3--2892498-b-明文"></a>preflate | [L4844-L4876](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4844-L4876) |  |
| <a name="idna"></a><a name="v011-性能优化复测linux-x86_64-4"></a><a name="语料-1多语种-idn100-idn--punycode--nfd--全角649000-b"></a><a name="语料-2真实浏览器流量70-ascii--30-idn-与-punycode722000-b"></a>idna | [L4877-L4915](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4877-L4915) |  |
| <a name="structured_fields"></a><a name="v011-性能优化复测linux-x86_64-5"></a><a name="语料-1真实浏览器请求头24-种--5000--120000-次解析--序列化7105000-b"></a><a name="语料-2复杂嵌套-rfc-965116-种--4000--64000-次解析--序列化7156000-b"></a>structured_fields | [L4916-L4954](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4916-L4954) |  |
| <a name="unicode-1600-normalization-and-properties"></a><a name="unicode_props-012-on-pion-28ddda31"></a><a name="unicode_norm-v011--unicode_props-v011-before-and-after"></a><a name="v010"></a>Unicode 16.0.0 normalization and properties | [L4955-L5028](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L4955-L5028) |  |
| <a name="unicode_segment"></a><a name="unicode_segment-v012--unicode_width-v011查找表换成多级-trie前后对比macos-arm64"></a><a name="v011-性能优化复测linux-x86_64-6"></a><a name="语料-1多语种-web--社交34080-b--40-轮--4-遍--5452800-b"></a><a name="语料-2技术文档与密集标点--数字--缩写30800-b--40-轮--4-遍--4928000-b"></a>unicode_segment | [L5029-L5116](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5029-L5116) |  |
| <a name="unicode_linebreak"></a><a name="v012-回归修复当前版本"></a><a name="v011-性能优化复测linux-x86_64-7"></a><a name="语料-1多语种-web--新闻排版41916-b--200-轮--8383200-b"></a><a name="语料-2技术文档--数字--密集标点43600-b--200-轮--8720000-b"></a>unicode_linebreak | [L5117-L5161](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5117-L5161) |  |
| <a name="zstd"></a><a name="v030高压缩级-1019-与-32-mib-窗"></a><a name="v021以-c-libzstd-为主基线空闲机复测"></a><a name="zstd-v021-decompress-web-htmlcssjsjson-1-mib-x-200-official-zstd--3"></a><a name="zstd-v021-streaming-decompress-web-htmlcssjsjson-64-kib-inout-pieces-1-mib-x-200"></a><a name="zstd-v021-compress-l3-web-htmlcssjsjson-1-mib-x-50"></a><a name="zstd-v021-streaming-compress-l3-web-htmlcssjsjson-64-kib-writes-1-mib-x-50"></a><a name="zstd-v021-compress-fastest-web-htmlcssjsjson-pion-l1--libzstd-l1--ruzstd-fastest-1-mib-x-50"></a><a name="zstd-v021-decompress-structured-binary-log-1-mib-x-200-official-zstd--3"></a><a name="zstd-v021-streaming-decompress-structured-binary-log-64-kib-inout-pieces-1-mib-x-200"></a><a name="zstd-v021-compress-l3-structured-binary-log-1-mib-x-50"></a><a name="zstd-v021-streaming-compress-l3-structured-binary-log-64-kib-writes-1-mib-x-50"></a><a name="zstd-v021-compress-fastest-structured-binary-log-pion-l1--libzstd-l1--ruzstd-fastest-1-mib-x-50"></a><a name="v020-流式编解码与性能"></a><a name="v013-独立帧压缩与解压"></a><a name="压缩体积mb与占原文比例"></a><a name="v011-性能优化复测linux-x86_64-8"></a><a name="1-web-html--css--js--json-解压1-mib--10--10485760-b官方-zstd--3"></a><a name="2-web-html--css--js--json-l3-压缩1-mib--5--5242880-b"></a><a name="3-结构化二进制日志解压1-mib--10--10485760-b官方-zstd--3"></a><a name="4-结构化二进制日志-l3-压缩1-mib--5--5242880-b"></a><a name="压缩率1-mib-语料"></a>zstd | [L5162-L5464](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5162-L5464) |  |
| <a name="bigint-v010"></a><a name="1-pidigits-n--2500-4142-b-stdout"></a><a name="2-multi-limb-multiply--knuth-div_rem-2000-rounds-512384-bit-159-b-stdout"></a>bigint (v0.1.0) | [L5465-L5493](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5465-L5493) |  |
| <a name="netstack-v010"></a><a name="netstack"></a>netstack v0.1.0 | [L5494-L5505](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5494-L5505) |  |
| <a name="network-protocol-packages-netaddr-noise-wireguard-010"></a>Network protocol packages netaddr, noise, wireguard 0.1.0 | [L5506-L5524](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5506-L5524) | [wireguard](packages/wireguard/BENCHMARKS.md) |
| <a name="tls13-v065-running-transcript-hash"></a>tls13 (v0.6.5): running transcript hash | [L5525-L5565](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5525-L5565) | [tls13](packages/tls13/BENCHMARKS.md) |
| <a name="tls13-v064-block-copies-for-handshake-encoding-and-the-transcript"></a>tls13 (v0.6.4): block copies for handshake encoding and the transcript | [L5566-L5608](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5566-L5608) | [tls13](packages/tls13/BENCHMARKS.md) |
| <a name="tls13-v063-ml-kem-768-and-chacha20-poly1305-on-crypto_accel-015"></a>tls13 (v0.6.3): ML-KEM-768 and ChaCha20-Poly1305 on crypto_accel 0.1.5 | [L5609-L5641](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5609-L5641) | [tls13](packages/tls13/BENCHMARKS.md) |
| <a name="tls13-v060-client-and-server-against-rustls"></a>tls13 (v0.6.0): client and server against rustls | [L5642-L5662](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5642-L5662) | [tls13](packages/tls13/BENCHMARKS.md) |
| <a name="tls13-v010"></a><a name="1-2000-full-handshakes--4-byte-ping-32-b-stdout"></a><a name="2-1-handshake--64-mib-client--server-application-records-16-kib-writes-30-b-stdout"></a>tls13 (v0.1.0) | [L5663-L5686](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5663-L5686) | [tls13](packages/tls13/BENCHMARKS.md) |
| <a name="aead-and-record-data-plane-update"></a>AEAD and record data-plane update | [L5687-L5721](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5687-L5721) |  |
| <a name="post-quantum-packages-sha3-mlkem768-010"></a>Post-quantum packages sha3, mlkem768 0.1.0 | [L5722-L5737](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5722-L5737) |  |
| <a name="crypto_accel-0115--aes-gcm-tail-and-tag"></a>crypto_accel 0.1.15 — AES-GCM tail and tag | [L5738-L5750](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5738-L5750) |  |
| <a name="c-seal-and-open"></a>C seal and open | [L5751-L5799](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5751-L5799) |  |
| <a name="single-file-build"></a>Single-file build | [L5800-L5810](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5800-L5810) |  |
| <a name="pion-and-endpoint"></a>Pion and endpoint | [L5811-L5839](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5811-L5839) |  |
| <a name="crypto_accel-0114-sha-256-on-avx2-and-bmi2"></a>crypto_accel 0.1.14: SHA-256 on AVX2 and BMI2 | [L5840-L5850](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5840-L5850) |  |
| <a name="native-streaming-loop"></a>Native streaming loop | [L5851-L5883](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5851-L5883) |  |
| <a name="pion-streaming-and-updater"></a>Pion streaming and updater | [L5884-L5917](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5884-L5917) |  |
| <a name="crypto_accel-0113-curve25519-tables-and-group-operations-on-radix-264"></a>crypto_accel 0.1.13: Curve25519 tables and group operations on radix 2^64 | [L5918-L5970](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5918-L5970) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="crypto_accel-0112-ed25519-on-radix-264"></a>crypto_accel 0.1.12: Ed25519 on radix 2^64 | [L5971-L6019](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L5971-L6019) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="crypto_accel-0111-ghash-in-the-polyval-domain-x25519-on-radix-264"></a>crypto_accel 0.1.11: GHASH in the POLYVAL domain, X25519 on radix 2^64 | [L6020-L6075](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6020-L6075) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="crypto_accel-018-sha-256-on-x86-64-without-sha-extensions"></a>crypto_accel 0.1.8: SHA-256 on x86-64 without SHA extensions | [L6076-L6123](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6076-L6123) |  |
| <a name="crypto_accel-015-chacha20-poly1305-ml-kem-768-ed25519-verifying-keys-and-rsa-2048-key-generation"></a>crypto_accel 0.1.5: ChaCha20-Poly1305, ML-KEM-768, Ed25519 verifying keys and RSA-2048 key generation | [L6124-L6164](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6124-L6164) |  |
| <a name="crypto_accel"></a>crypto_accel | [L6165-L6201](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6165-L6201) |  |
| <a name="crypto_accel-014-streaming-sha-256-and-ed25519-key-pair"></a>crypto_accel 0.1.4: streaming SHA-256 and Ed25519 key pair | [L6202-L6207](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6202-L6207) |  |
| <a name="streaming-sha-256-16384-byte-updates"></a>Streaming SHA-256, 16,384-byte updates | [L6208-L6216](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6208-L6216) |  |
| <a name="streaming-sha-256-4096-byte-updates"></a>Streaming SHA-256, 4,096-byte updates | [L6217-L6225](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6217-L6225) |  |
| <a name="streaming-sha-256-1350-byte-updates"></a>Streaming SHA-256, 1,350-byte updates | [L6226-L6234](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6226-L6234) |  |
| <a name="streaming-sha-256-64-byte-updates"></a>Streaming SHA-256, 64-byte updates | [L6235-L6243](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6235-L6243) |  |
| <a name="ed25519-signing"></a>Ed25519 signing | [L6244-L6255](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6244-L6255) |  |
| <a name="disco-010"></a>disco 0.1.0 | [L6256-L6281](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6256-L6281) |  |
| <a name="mdns-010"></a>mdns 0.1.0 | [L6282-L6295](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6282-L6295) |  |
| <a name="mainline_dht-012"></a>mainline_dht 0.1.2 | [L6296-L6319](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6296-L6319) |  |
| <a name="mainline_dht-011"></a>mainline_dht 0.1.1 | [L6320-L6342](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6320-L6342) |  |
| <a name="mainline_dht-010"></a>mainline_dht 0.1.0 | [L6343-L6361](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6343-L6361) |  |
| <a name="masque-v020"></a>MASQUE v0.2.0 | [L6362-L6365](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6362-L6365) |  |
| <a name="masque-wire-roundtrips-v020"></a>masque wire roundtrips (v0.2.0) | [L6366-L6378](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6366-L6378) |  |
| <a name="masque-v010"></a>MASQUE v0.1.0 | [L6379-L6382](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6379-L6382) |  |
| <a name="masque-wire-roundtrips"></a>masque wire roundtrips | [L6383-L6395](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6383-L6395) |  |
| <a name="ml-dsa-87-010"></a>ML-DSA-87 0.1.0 | [L6396-L6424](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6396-L6424) |  |
| <a name="quic-v010"></a>QUIC v0.1.0 | [L6425-L6428](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6425-L6428) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="quic-varint-encode--decode"></a>quic varint encode + decode | [L6429-L6441](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6429-L6441) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="quic-packet-protection"></a>quic packet protection | [L6442-L6463](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6442-L6463) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="quic-v038--tls13-v066"></a>QUIC v0.3.8 / tls13 v0.6.6 | [L6464-L6501](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6464-L6501) | [quic](packages/quic/BENCHMARKS.md) · [tls13](packages/tls13/BENCHMARKS.md) |
| <a name="quic-v036"></a>QUIC v0.3.6 | [L6502-L6556](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6502-L6556) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="quic-v035--crypto_accel-v0110"></a>QUIC v0.3.5 / crypto_accel v0.1.10 | [L6557-L6620](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6557-L6620) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="quic-v034--iroh_endpoint-v032"></a>QUIC v0.3.4 / iroh_endpoint v0.3.2 | [L6621-L6667](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6621-L6667) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) · [quic](packages/quic/BENCHMARKS.md) |
| <a name="quic-v033"></a>QUIC v0.3.3 | [L6668-L6744](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6668-L6744) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) · [quic](packages/quic/BENCHMARKS.md) · [tls13](packages/tls13/BENCHMARKS.md) |
| <a name="quic-v032"></a>QUIC v0.3.2 | [L6745-L6777](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6745-L6777) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="quic-v030"></a>QUIC v0.3.0 | [L6778-L6830](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6778-L6830) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="quic-v011"></a>QUIC v0.1.1 | [L6831-L6841](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6831-L6841) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="quic-varint-encode--decode-4000000-values"></a>QUIC varint encode + decode (4,000,000 values) | [L6842-L6857](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6842-L6857) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="quic-packet-protection-200000-packets-1191-bytes-each"></a>QUIC packet protection (200,000 packets, 1,191 bytes each) | [L6858-L6876](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6858-L6876) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="huffman-v010"></a>Huffman v0.1.0 | [L6877-L6880](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6877-L6880) |  |
| <a name="hpack-header-stream-decode-100k-blocks"></a>HPACK Header Stream Decode (100k blocks) | [L6881-L6892](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6881-L6892) |  |
| <a name="hpack-batch-header-encode-100k-blocks"></a>HPACK Batch Header Encode (100k blocks) | [L6893-L6904](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6893-L6904) |  |
| <a name="http3-v010"></a>HTTP/3 v0.1.0 | [L6905-L6908](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6905-L6908) |  |
| <a name="http3-qpack-frame-capsule--datagram-roundtrips"></a>http3 QPACK, Frame, Capsule &amp; Datagram roundtrips | [L6909-L6921](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6909-L6921) |  |
| <a name="ml-kem-shared-core-and-1024"></a>ML-KEM shared core and 1024 | [L6922-L6927](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6922-L6927) |  |
| <a name="ml-kem-768-keygen-and-decaps"></a>ML-KEM-768 KeyGen and Decaps | [L6928-L6939](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6928-L6939) |  |
| <a name="ml-kem-1024-keygen-and-decaps"></a>ML-KEM-1024 KeyGen and Decaps | [L6940-L6950](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6940-L6950) |  |
| <a name="folio-w1-pure-vector-pages-vs-hayro-090"></a>Folio W1 (pure-vector pages) vs hayro 0.9.0 | [L6951-L7003](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L6951-L7003) | [folio](packages/folio/bench/reports/README.md) |
| <a name="hpke-v010"></a>HPKE v0.1.0 | [L7004-L7014](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7004-L7014) |  |
| <a name="png-v010"></a>PNG v0.1.0 | [L7015-L7029](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7015-L7029) |  |
| <a name="thumbhash-v010"></a>ThumbHash v0.1.0 | [L7030-L7037](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7030-L7037) |  |
| <a name="tui--terminal-core-unicode_width-vt100-cellbuf-v010"></a>TUI / Terminal Core (unicode_width, vt100, cellbuf v0.1.0) | [L7038-L7047](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7038-L7047) |  |
| <a name="eco-c2-rtree--frac_index--rough--lww-v010"></a>ECO-C2: rtree / frac_index / rough / lww v0.1.0 | [L7048-L7057](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7048-L7057) |  |
| <a name="geodata-v010"></a>geodata v0.1.0 | [L7058-L7068](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7058-L7068) |  |
| <a name="geodata-v020"></a>geodata v0.2.0 | [L7069-L7099](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7069-L7099) |  |
| <a name="wasm_vm-v010"></a>wasm_vm v0.1.0 | [L7100-L7119](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7100-L7119) |  |
| <a name="argon2--totp--psl-v010--crypto-aes-cbc-v070linux-x86_64同机头对头基准"></a>argon2 / totp / psl v0.1.0 + crypto AES-CBC v0.7.0（Linux x86_64，同机头对头基准） | [L7120-L7133](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7120-L7133) |  |
| <a name="eco-c1-dmath--ordered_collections--utf16--path-v010"></a>ECO-C1: dmath + ordered_collections + utf16 + path (v0.1.0) | [L7134-L7147](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7134-L7147) |  |
| <a name="flate-v016--updater-v036"></a>flate v0.1.6 + updater v0.3.6 | [L7148-L7189](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7148-L7189) |  |
| <a name="updater-v035-sa-is-without-type-bits-and-a-caller-side-compressor"></a>Updater v0.3.5 (SA-IS without type bits and a caller-side compressor) | [L7190-L7243](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7190-L7243) |  |
| <a name="updater-v034-verified-delta-encoding"></a>Updater v0.3.4 (verified delta encoding) | [L7244-L7270](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7244-L7270) |  |
| <a name="updater-v031-delta-encoding-and-replay"></a>Updater v0.3.1 (delta encoding and replay) | [L7271-L7312](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7271-L7312) |  |
| <a name="updater-v030-sa-is--bsdiff-delta-encoder"></a>Updater v0.3.0 (SA-IS + bsdiff delta encoder) | [L7313-L7361](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7313-L7361) |  |
| <a name="updater-v020-stdjson-migration"></a>Updater v0.2.0 (std/json migration) | [L7362-L7373](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7362-L7373) |  |
| <a name="updater-v010"></a>Updater v0.1.0 | [L7374-L7384](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7374-L7384) |  |
| <a name="jpeg-v010-encoder"></a>JPEG v0.1.0 encoder | [L7385-L7397](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7385-L7397) |  |
| <a name="strs--slices--maps-v010-go-strings--slices--maps-rust-std"></a>strs / slices / maps v0.1.0 (Go strings / slices / maps, Rust std) | [L7398-L7416](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7398-L7416) |  |
| <a name="prompt-v010-line-editor-vs-golangorgxterm"></a>prompt v0.1.0 (line editor vs golang.org/x/term) | [L7417-L7427](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7417-L7427) |  |
| <a name="ansi--table--progress-v010-chalk--comfy-table--indicatif"></a>ansi / table / progress v0.1.0 (chalk / comfy-table / indicatif) | [L7428-L7443](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7428-L7443) |  |
| <a name="simd-byte-search-rollout-regex-v023-markdown-v042-json-v013-csv-v013-html-v013"></a>SIMD Byte-Search Rollout (regex v0.2.3, markdown v0.4.2, json v0.1.3, csv v0.1.3, html v0.1.3) | [L7444-L7466](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7444-L7466) |  |
| <a name="websocket-v030--http1-v020-热路径优化linux-x86_64-同机前后--rust-头对头"></a>websocket v0.3.0 / http1 v0.2.0 热路径优化（Linux x86_64 同机，前后 + Rust 头对头） | [L7467-L7535](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7467-L7535) |  |
| <a name="adb_proto"></a>adb_proto | [L7536-L7551](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7536-L7551) |  |
| <a name="iroh_relay--portmapper-v010-rust-iroh-relay-130--portmapper-0193--igd-next-0171"></a>iroh_relay / portmapper v0.1.0 (Rust iroh-relay 1.3.0 / portmapper 0.19.3 + igd-next 0.17.1) | [L7552-L7562](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7552-L7562) |  |
| <a name="iroh_endpoint-v031"></a>iroh_endpoint v0.3.1 | [L7563-L7610](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7563-L7610) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) |
| <a name="iroh_endpoint-v030"></a>iroh_endpoint v0.3.0 | [L7611-L7632](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7611-L7632) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) |
| <a name="iroh_endpoint-v021"></a>iroh_endpoint v0.2.1 | [L7633-L7665](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7633-L7665) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) |
| <a name="iroh_endpoint-v010"></a>iroh_endpoint v0.1.0 | [L7666-L7681](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7666-L7681) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) |
| <a name="quic-v0313"></a>QUIC v0.3.13 | [L7682-L7708](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7682-L7708) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="quic-v0312"></a>QUIC v0.3.12 | [L7709-L7716](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7709-L7716) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="quic-v0311"></a>QUIC v0.3.11 | [L7717-L7724](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7717-L7724) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="quic-v0310"></a>QUIC v0.3.10 | [L7725-L7802](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7725-L7802) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="initial-results-and-single-path-checks"></a>Initial results and single-path checks | [L7803-L7877](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7803-L7877) |  |
| <a name="quic-v039"></a>QUIC v0.3.9 | [L7878-L7929](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7878-L7929) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="crypto-v084"></a>crypto v0.8.4 | [L7930-L7975](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7930-L7975) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) |
| <a name="iroh_endpoint-v036"></a>iroh_endpoint v0.3.6 | [L7976-L8003](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L7976-L8003) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) |
| <a name="iroh_endpoint-v035"></a>iroh_endpoint v0.3.5 | [L8004-L8012](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8004-L8012) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) |
| <a name="method"></a>Method | [L8013-L8034](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8013-L8034) |  |
| <a name="final-comparison"></a>Final comparison | [L8035-L8079](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8035-L8079) |  |
| <a name="allocation-and-reference-counts"></a>Allocation and reference counts | [L8080-L8096](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8080-L8096) |  |
| <a name="unchanged-controls"></a>Unchanged controls | [L8097-L8114](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8097-L8114) |  |
| <a name="iroh_endpoint-v034"></a>iroh_endpoint v0.3.4 | [L8115-L8209](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8115-L8209) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) |
| <a name="iroh_endpoint-v033"></a>iroh_endpoint v0.3.3 | [L8210-L8290](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8210-L8290) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) |
| <a name="folio-image-decoders-ccitt--jbig2--jpeg2000-v011"></a>Folio image decoders: ccitt / jbig2 / jpeg2000 v0.1.1 | [L8291-L8389](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8291-L8389) |  |
| <a name="folio-image-decoders-ccitt--jbig2--jpeg2000-v010"></a>Folio image decoders: ccitt / jbig2 / jpeg2000 v0.1.0 | [L8390-L8440](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8390-L8440) |  |
| <a name="tzdb-v011-vs-jiff-tzdb-100"></a>tzdb v0.1.1 vs jiff-tzdb 1.0.0 | [L8441-L8490](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8441-L8490) |  |
| <a name="string-similarity-and-roaring-bitmap"></a>String similarity and Roaring bitmap | [L8491-L8492](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8491-L8492) |  |
| <a name="string-similarity"></a>String similarity | [L8493-L8527](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8493-L8527) |  |
| <a name="roaring-bitmap"></a><a name="roaring-013-on-pion-eddb5a0e"></a><a name="roaring-012-on-pion-d599b924"></a><a name="roaring-011-on-pion-28ddda31"></a><a name="previous-run-on-pion-1c9c44f7"></a>Roaring bitmap | [L8528-L8824](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8528-L8824) |  |
| <a name="ordered_collections-v030-lrucache-vs-rust-lru"></a>ordered_collections v0.3.0: LruCache vs Rust lru | [L8825-L8914](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8825-L8914) |  |
| <a name="pinyin-v010"></a>pinyin v0.1.0 | [L8915-L8920](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8915-L8920) |  |
| <a name="pinyin-primary-1760000-input-scalars"></a>pinyin primary (1760000 input scalars) | [L8921-L8931](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8921-L8931) |  |
| <a name="pinyin-all-1760000-input-scalars"></a>pinyin all (1760000 input scalars) | [L8932-L8952](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8932-L8952) |  |
| <a name="pinyin-v020"></a>pinyin v0.2.0 | [L8953-L8956](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8953-L8956) |  |
| <a name="体积"></a>体积 | [L8957-L8970](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8957-L8970) |  |
| <a name="查找微基准"></a><a name="pinyin-primary-1760000-input-scalars-1"></a><a name="pinyin-all-1760000-input-scalars-1"></a>查找微基准 | [L8971-L9002](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L8971-L9002) |  |
| <a name="pinyin-v021"></a>pinyin v0.2.1 | [L9003-L9025](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9003-L9025) |  |
| <a name="体积与校验"></a>体积与校验 | [L9026-L9058](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9026-L9058) |  |
| <a name="pinyin-021-on-pion-d599b924"></a>pinyin 0.2.1 on Pion d599b924 | [L9059-L9085](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9059-L9085) |  |
| <a name="pinyin-v023"></a>pinyin v0.2.3 | [L9086-L9105](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9086-L9105) |  |
| <a name="lookup-allocation-and-hashing-on-eddb5a0e"></a>Lookup, allocation and hashing on eddb5a0e | [L9106-L9127](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9106-L9127) |  |
| <a name="reachability-and-size"></a>Reachability and size | [L9128-L9140](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9128-L9140) |  |
| <a name="pinyin-v022"></a>pinyin v0.2.2 | [L9141-L9158](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9141-L9158) |  |
| <a name="historical-lookup-and-hashing-probes-for-021"></a>Historical lookup and hashing probes for 0.2.1 | [L9159-L9183](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9159-L9183) |  |
| <a name="size-and-reachability"></a>Size and reachability | [L9184-L9200](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9184-L9200) |  |
| <a name="fts-v020-默认路径"></a>fts v0.2.0 默认路径 | [L9201-L9206](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9201-L9206) |  |
| <a name="fts-default-150000-docs--30-queries"></a>FTS default: 150,000 docs + 30 queries | [L9207-L9217](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9207-L9217) |  |
| <a name="fts-default-150000-docs--600-queries"></a>FTS default: 150,000 docs + 600 queries | [L9218-L9228](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9218-L9228) |  |
| <a name="y_protocols-sync--awareness"></a>y_protocols (Sync &amp; Awareness) | [L9229-L9239](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9229-L9239) |  |
| <a name="html_to_markdown"></a>html_to_markdown | [L9240-L9273](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9240-L9273) |  |
| <a name="font_subset"></a>font_subset | [L9274-L9333](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9274-L9333) |  |
| <a name="folio-rendering-018-and-sparse-strip-017"></a>Folio rendering 0.1.8 and sparse strip 0.1.7 | [L9334-L9357](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9334-L9357) | [folio](packages/folio/bench/reports/README.md) |
| <a name="folio-and-sparse_strip-follow-up-at-51e017e5"></a>Folio and sparse_strip follow-up at 51e017e5 | [L9358-L9365](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9358-L9365) | [folio](packages/folio/bench/reports/README.md) |
| <a name="folio-019--direct-rectangle-fills"></a>Folio 0.1.9 — direct rectangle fills | [L9366-L9384](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9366-L9384) | [folio](packages/folio/bench/reports/README.md) |
| <a name="folio-rendering-017-and-sparse-strip-016"></a>Folio rendering 0.1.7 and sparse strip 0.1.6 | [L9385-L9412](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9385-L9412) | [folio](packages/folio/bench/reports/README.md) |
| <a name="folio-rendering-016-and-sparse-strip-015"></a>Folio rendering 0.1.6 and sparse strip 0.1.5 | [L9413-L9420](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9413-L9420) | [folio](packages/folio/bench/reports/README.md) |
| <a name="results-and-limits"></a>Results and limits | [L9421-L9429](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9421-L9429) |  |
| <a name="measurements"></a>Measurements | [L9430-L9473](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9430-L9473) |  |
| <a name="independent-checks-near-parity"></a>Independent checks near parity | [L9474-L9493](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9474-L9493) |  |
| <a name="sparse-strip"></a>Sparse strip | [L9494-L9517](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9494-L9517) |  |
| <a name="row-41-attribution"></a>Row 41 attribution | [L9518-L9529](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9518-L9529) |  |
| <a name="folio-rendering-015-and-sparse-strip-014"></a>Folio rendering 0.1.5 and sparse strip 0.1.4 | [L9530-L9636](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9530-L9636) | [folio](packages/folio/bench/reports/README.md) |
| <a name="folio-rendering-014"></a>Folio rendering 0.1.4 | [L9637-L9669](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9637-L9669) | [folio](packages/folio/bench/reports/README.md) |
| <a name="folio-rendering-and-sparse-strip-013"></a>Folio rendering and sparse strip 0.1.3 | [L9670-L9706](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9670-L9706) | [folio](packages/folio/bench/reports/README.md) |
| <a name="folio-rendering-and-sparse-strip-012"></a>Folio rendering and sparse strip 0.1.2 | [L9707-L9714](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9707-L9714) | [folio](packages/folio/bench/reports/README.md) |
| <a name="sparse-strip-controls"></a>Sparse strip controls | [L9715-L9744](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9715-L9744) |  |
| <a name="folio-and-hayro-090"></a>Folio and Hayro 0.9.0 | [L9745-L9770](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9745-L9770) | [folio](packages/folio/bench/reports/README.md) |
| <a name="folio-rendering-and-sparse-strip-011"></a>Folio rendering and sparse strip 0.1.1 | [L9771-L9776](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9771-L9776) | [folio](packages/folio/bench/reports/README.md) |
| <a name="sparse-strip-on-repeated-frames"></a>Sparse strip on repeated frames | [L9777-L9799](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9777-L9799) |  |
| <a name="folio-against-hayro-090"></a>Folio against Hayro 0.9.0 | [L9800-L9814](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9800-L9814) | [folio](packages/folio/bench/reports/README.md) |
| <a name="folio-send-benchmarks"></a>Folio Send Benchmarks | [L9815-L9823](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9815-L9823) | [folio](packages/folio/bench/reports/README.md) |
| <a name="sparse-strip-1"></a>Sparse Strip | [L9824-L9855](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9824-L9855) |  |
| <a name="pdf-rendering-and-text"></a>PDF rendering and text | [L9856-L9906](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9856-L9906) | [folio](packages/folio/bench/reports/README.md) · [folio_text](packages/folio_text/bench/GATE.md) |
| <a name="embedded-cmaps-and-standard-fonts"></a>Embedded CMaps and standard fonts | [L9907-L9923](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9907-L9923) |  |
| <a name="docx"></a>docx | [L9924-L9934](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9924-L9934) |  |
| <a name="ogg"></a>ogg | [L9935-L9953](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9935-L9953) |  |
| <a name="bmp-ico-and-image_resize"></a>BMP, ICO and image_resize | [L9954-L10019](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L9954-L10019) |  |
| <a name="png-013-and-flate-018"></a>PNG 0.1.3 and flate 0.1.8 | [L10020-L10143](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10020-L10143) |  |
| <a name="texmath_outline"></a>texmath_outline | [L10144-L10152](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10144-L10152) |  |
| <a name="katex_fonts"></a>katex_fonts | [L10153-L10183](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10153-L10183) |  |
| <a name="quic-v0314"></a>QUIC v0.3.14 | [L10184-L10244](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10184-L10244) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="iroh_endpoint-v037"></a>iroh_endpoint v0.3.7 | [L10245-L10315](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10245-L10315) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) |
| <a name="ordered_collections-v040-fifo-and-deque-vs-rust"></a>ordered_collections v0.4.0 FIFO and deque vs Rust | [L10316-L10339](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10316-L10339) |  |
| <a name="ordered_collections-043--fifo-deque-and-eviction"></a>ordered_collections 0.4.3 — FIFO, deque and eviction | [L10340-L10390](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10340-L10390) |  |
| <a name="ml-kem-768-and-endpoint-benchmarks-crypto_accel-0116-quic-0315-iroh_endpoint-038"></a>ML-KEM-768 and endpoint benchmarks (crypto_accel 0.1.16, quic 0.3.15, iroh_endpoint 0.3.8) | [L10391-L10433](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10391-L10433) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) · [quic](packages/quic/BENCHMARKS.md) |
| <a name="flate-019-and-ico-012"></a>flate 0.1.9 and ico 0.1.2 | [L10434-L10520](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10434-L10520) |  |
| <a name="compiler-comparison-on-roaring-and-lru-2026-12-16"></a>Compiler comparison on Roaring and LRU (2026-12-16) | [L10521-L10522](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10521-L10522) |  |
| <a name="pion_rev-regression-checks-on-9b3682a0"></a><a name="unicode_props-012-on-pion-d599b924"></a>PION_REV regression checks on 9b3682a0 | [L10523-L10572](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10523-L10572) |  |
| <a name="pion_rev-regression-checks-on-6812481b"></a>PION_REV regression checks on 6812481b | [L10573-L10596](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10573-L10596) |  |
| <a name="earlier-compiler-comparison-1c9c44f7-to-ecd99e6d"></a>Earlier compiler comparison (1c9c44f7 to ecd99e6d) | [L10597-L10623](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10597-L10623) |  |
| <a name="roaring-011"></a>Roaring 0.1.1 | [L10624-L10629](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10624-L10629) |  |
| <a name="lrucache-in-ordered_collections-041"></a><a name="fixed-lowbias32-controls"></a>LruCache in ordered_collections 0.4.1 | [L10630-L10671](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10630-L10671) |  |
| <a name="lrucache-in-ordered_collections-040"></a><a name="hot-hit-probes-on-pion-d599b924-040-unchanged"></a><a name="lrucache-in-ordered_collections-040-on-pion-28ddda31"></a>LruCache in ordered_collections 0.4.0 | [L10672-L10748](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10672-L10748) |  |
| <a name="effective-cost-and-peak-memory"></a>Effective cost and peak memory | [L10749-L10765](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10749-L10765) |  |
| <a name="regression-checks"></a>Regression checks | [L10766-L10781](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10766-L10781) |  |
| <a name="flate-0110"></a>flate 0.1.10 | [L10782-L10789](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10782-L10789) |  |
| <a name="method-1"></a>Method | [L10790-L10811](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10790-L10811) |  |
| <a name="wall-clock-medians"></a>Wall-clock medians | [L10812-L10917](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10812-L10917) |  |
| <a name="level-1-gzip-output-bytes"></a>Level 1 gzip output bytes | [L10918-L10934](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10918-L10934) |  |
| <a name="compiler-comparison-on-28-native-workloads-2026-12-16"></a>Compiler comparison on 28 native workloads (2026-12-16) | [L10935-L10938](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10935-L10938) |  |
| <a name="method-and-workloads"></a>Method and workloads | [L10939-L10949](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10939-L10949) | [folio](packages/folio/bench/reports/README.md) |
| <a name="paired-ratios"></a>Paired ratios | [L10950-L10984](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10950-L10984) | [mime](packages/mime/BENCHMARKS.md) |
| <a name="process-and-render-measurements"></a>Process and render measurements | [L10985-L11019](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L10985-L11019) | [mime](packages/mime/BENCHMARKS.md) |
| <a name="dynamic-instructions-and-release-sizes"></a>Dynamic instructions and release sizes | [L11020-L11054](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11020-L11054) | [mime](packages/mime/BENCHMARKS.md) |
| <a name="pinyin-extension-reachability"></a>Pinyin extension reachability | [L11055-L11065](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11055-L11065) |  |
| <a name="where-ordered-collections-spend-time"></a>Where ordered collections spend time | [L11066-L11073](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11066-L11073) |  |
| <a name="mime-ownership-and-parsing-controls"></a>MIME ownership and parsing controls | [L11074-L11104](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11074-L11104) | [mime](packages/mime/BENCHMARKS.md) |
| <a name="coverage-checks-on-the-pinned-compiler"></a>Coverage checks on the pinned compiler | [L11105-L11113](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11105-L11113) |  |
| <a name="charset_sniffv010linux-x86_64"></a>charset_sniff（v0.1.0，Linux x86_64） | [L11114-L11125](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11114-L11125) |  |
| <a name="ecma_regex-v010-vs-c-quickjs-libregexp--o2"></a>ecma_regex v0.1.0 vs C QuickJS libregexp (-O2) | [L11126-L11135](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11126-L11135) |  |
| <a name="pion-7174faf9-compiler-comparison"></a>Pion 7174faf9 compiler comparison | [L11136-L11143](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11136-L11143) | [folio](packages/folio/bench/reports/README.md) |
| <a name="measurement"></a>Measurement | [L11144-L11153](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11144-L11153) |  |
| <a name="paired-speed-ratios"></a>Paired speed ratios | [L11154-L11208](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11154-L11208) | [email](packages/email/BENCHMARKS.md) |
| <a name="process-metrics"></a>Process metrics | [L11209-L11239](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11209-L11239) | [email](packages/email/BENCHMARKS.md) |
| <a name="code-size-and-reachability"></a>Code size and reachability | [L11240-L11253](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11240-L11253) |  |
| <a name="mime-030-on-pion-7174faf9--2026-12-16"></a>MIME 0.3.0 on Pion 7174faf9 — 2026-12-16 | [L11254-L11257](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11254-L11257) | [mime](packages/mime/BENCHMARKS.md) |
| <a name="work-and-inputs"></a>Work and inputs | [L11258-L11264](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11258-L11264) |  |
| <a name="measurement-1"></a>Measurement | [L11265-L11305](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11265-L11305) |  |
| <a name="seven-unresolved-compiler-guards-revisited--2026-12-16"></a>Seven unresolved compiler guards revisited — 2026-12-16 | [L11306-L11357](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11306-L11357) | [email](packages/email/BENCHMARKS.md) |
| <a name="workspace-release-test-audit-at-d8d50f82-with-pion-7174faf9"></a>Workspace release test audit at d8d50f82 with Pion 7174faf9 | [L11358-L11367](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11358-L11367) | [quic](packages/quic/BENCHMARKS.md) |
| <a name="failure-classification"></a>Failure classification | [L11368-L11508](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11368-L11508) | [iroh_endpoint](packages/iroh_endpoint/BENCHMARKS.md) · [quic](packages/quic/BENCHMARKS.md) · [tls13](packages/tls13/BENCHMARKS.md) |
| <a name="ordered-collections-after-the-test-change"></a>Ordered collections after the test change | [L11509-L11512](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11509-L11512) |  |
| <a name="mime-031-and-folio-process-costs--2026-12-16"></a>MIME 0.3.1 and Folio process costs — 2026-12-16 | [L11513-L11516](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11513-L11516) | [mime](packages/mime/BENCHMARKS.md) |
| <a name="mime-1"></a>MIME | [L11517-L11526](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11517-L11526) | [mime](packages/mime/BENCHMARKS.md) |
| <a name="folio"></a>Folio | [L11527-L11532](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11527-L11532) | [folio](packages/folio/bench/reports/README.md) |
| <a name="js-v010-vs-c-quickjs-ng--o2"></a>js v0.1.0 vs C QuickJS-ng (-O2) | [L11533-L11547](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11533-L11547) |  |
| <a name="cjk_typeset-010-vs-python-reference-port--2026-12-17"></a>cjk_typeset 0.1.0 vs Python reference port — 2026-12-17 | [L11548-L11559](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11548-L11559) |  |
| <a name="dstate_sync-v010-vs-nodejs-benchrefmjs"></a>dstate_sync v0.1.0 vs Node.js (bench/ref.mjs) | [L11560-L11568](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11560-L11568) |  |
| <a name="dstate_sync-v020-vs-v010-and-nodejs"></a>dstate_sync v0.2.0 vs v0.1.0 and Node.js | [L11569-L11585](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11569-L11585) |  |
| <a name="rgbe-010-vs-threejs-r187-hdrloader"></a>rgbe 0.1.0 vs three.js r187 HDRLoader | [L11586-L11600](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11586-L11600) |  |
| <a name="mp3"></a>mp3 | [L11601-L11614](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11601-L11614) |  |
| <a name="gltf"></a>gltf | [L11615-L11630](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11615-L11630) |  |
| <a name="obj"></a>obj | [L11631-L11646](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11631-L11646) |  |
| <a name="stl"></a>stl | [L11647-L11667](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11647-L11667) |  |
| <a name="seep_s3-010-vs-nodejs-reference"></a>seep_s3 0.1.0 vs Node.js reference | [L11668-L11678](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11668-L11678) |  |
| <a name="seep_webdav-010-vs-nodejs-reference"></a>seep_webdav 0.1.0 vs Node.js reference | [L11679-L11689](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11679-L11689) |  |
| <a name="seep"></a>seep | [L11690-L11705](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11690-L11705) |  |
| <a name="seep-sync-waves"></a>Seep sync waves | [L11706-L11729](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11706-L11729) |  |
| <a name="par"></a>par | [L11730-L11754](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11730-L11754) |  |
| <a name="opencc-v010"></a>OpenCC v0.1.0 | [L11755-L11771](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11755-L11771) |  |
| <a name="image_probe"></a>image_probe | [L11772-L11786](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11772-L11786) |  |
| <a name="image_probe-encoded-images"></a>image_probe, encoded images | [L11787-L11810](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11787-L11810) |  |
| <a name="tailscale-derp-sendpacket-framing"></a>Tailscale DERP SendPacket framing | [L11811-L11825](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11811-L11825) |  |
| <a name="audio_dsp"></a>audio_dsp | [L11826-L11847](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11826-L11847) |  |
| <a name="h264"></a>h264 | [L11848-L11869](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11848-L11869) |  |
| <a name="ecma_string-v010-and-strs-v012"></a>ecma_string v0.1.0 and strs v0.1.2 | [L11870-L11894](https://github.com/AFK-surf/pion-packages/blob/0e40f34d99e9774099fbc039245088ba772cdb44/BENCHMARKS.md?plain=1#L11870-L11894) |  |
<!-- docs:end:root_benchmarks -->
