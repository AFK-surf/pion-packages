# Pion Packages Cross-Language Benchmarks

本文件汇总 `AFK-surf/pion-packages` 中各包与上游参考实现（Rust `--release` / Go / C / Node.js 等）在**同机、同真实输入、严格交替执行且 stdout SHA-256 逐字节一致**前提下的客观头对头基准数据。

所有结果均如实记录领先与落后项，不做选择性展示。

## 测试环境与工具链基线

| 项目 | 版本 / 规格 |
| --- | --- |
| 测试节点 | Apple M5 Max (Darwin arm64) |
| CPU / 内存 | Apple M5 Max (18 cores), 64 GB RAM |
| 操作系统 | macOS 27.0.1 (Build 26A434, `arm64_apple`) |
| Pion (`pionc`) | `0.1.0`（v0.2.0 基线 `AFK-surf/pion@b1e4effbfafd94e4f71da4d31c87a83bde34888c`；`markdown` v0.2.1 为 `AFK-surf/pion@a62689d5`；`texmath` Wasm32 复测与 Wave 4 四个包为 `AFK-surf/pion@69a0189d`；Wave 5 与 Wave 6 八个包的数据取自各包 README，未记录 pion commit；Wave 6 发布验证（`verify.sh` 与 24 × 4 `wasm_smoke`）使用 `AFK-surf/pion@bee7628`；Wave 7 四个包的数据取自各包 README，发布验证（`verify.sh` 与 28 × 4 `wasm_smoke`）使用 `AFK-surf/pion@81b8fb0`；Wave 8 四个包的数据取自各包 README（基准与红队审计均在 `AFK-surf/pion@81b8fb0` 上产出），发布验证（`verify.sh` 与 32 × 4 `wasm_smoke`）使用 `AFK-surf/pion@81b8fb0`；`base64` 与 `effect` 的数据取自各包 README，编译器为 `AFK-surf/pion@8d110a3`，`effect` 发布验证（`verify.sh` 34 包与 `wasm_smoke` 4 模式）亦使用 `AFK-surf/pion@8d110a3`；`crypto` `v0.2.0` 的数据取自包 README（未记录 pion commit），发布验证（`verify.sh` 44 包、`ct_ssa_check.py` 与 `wasm_smoke` 4 模式）使用 `AFK-surf/pion@c375cee`（`v0.1.0` 为 `AFK-surf/pion@8d110a3`）；`fts` 的数据取自包 README，编译器为 `AFK-surf/pion@8d110a3`，发布验证（`verify.sh` 40 包与 `wasm_smoke` 4 模式）亦使用 `AFK-surf/pion@8d110a3`；Wave 9 四个包（`zip` / `dns` / `protobuf` / `graphql`）的数据取自各包 README，基准与红队审计在 `AFK-surf/pion@8d110a3` 上产出，发布验证（`verify.sh` 44 包、4 个 `audit` 套件与 44 × 4 `wasm_smoke`）使用 `AFK-surf/pion@c375cee`；Wave 10 四个包（`http2` / `jsonschema` / `mime` / `asn1`）的数据取自各包 README（未记录 pion commit），发布验证（`verify.sh` 51 包 4,706 / 4,706、4 个 `audit` 套件与 51 × 4 `wasm_smoke`，后者在逐包隔离的 `PION_CACHE_DIR` 下运行，以规避上游 `pionc` Wasm32 CAS 跨包污染缺陷）使用 `AFK-surf/pion@c375cee`；Wave 13 四个包（`bson` / `resp` / `hcl` / `email`）的数据取自各包红队修复后刷新的 README，发布验证（`verify.sh` 69 包 5,029 / 5,029、4 个 `audit` 套件与 69 × 4 `wasm_smoke` 冷共享 CAS `xargs -P 6` 并发）使用 `AFK-surf/pion@66d2b4b`；Wave 14 四个包（`jsonpath` / `svg` / `promql` / `lua`）的数据取自各包红队修复后刷新的 README，发布验证（`verify.sh` 73 包 5,110 / 5,110、4 个 `audit` 套件与 73 × 4 `wasm_smoke` 冷共享 CAS `xargs -P 6` 并发）同样使用 `AFK-surf/pion@66d2b4b`；Wave 15 四个包（`openapi` / `avro` / `kdl` / `xpath`）的数据取自各包红队修复后刷新的 README（红队审计在 `AFK-surf/pion@66d2b4b` 上产出），发布验证（`verify.sh` 77 包 5,218 / 5,218、4 个 `audit` 套件与 77 × 4 `wasm_smoke` 冷共享 CAS `xargs -P 6` 并发）同样使用 `AFK-surf/pion@66d2b4b`；Wave 17 四个包（`json` / `sse` `v0.1.0` 与 `crypto` / `markdown` `v0.3.0`）的数据取自各包红队修复后刷新的 README（红队审计在 `AFK-surf/pion@66d2b4b` 上产出），发布验证（`verify.sh` 79 包 5,290 / 5,290、4 个审计套件与 79 × 4 `wasm_smoke` 冷共享 CAS `xargs -P 6` 并发）同样使用 `AFK-surf/pion@66d2b4b`；Wave 18 两个包（`proxy` `v0.1.0` 与 `crypto` `v0.4.0`）的数据取自各包红队修复后刷新的 README（红队审计在 `AFK-surf/pion@66d2b4b` 上产出），发布验证（冷 CAS `verify.sh` 80 包 5,313 / 5,313、`crypto` 3 个与 `proxy` 1 个审计套件、80 × 4 `wasm_smoke` 冷共享 CAS `xargs -P 6` 并发）同样使用 `AFK-surf/pion@66d2b4b`；Wave 19 两个包（`gif` / `webvtt` `v0.1.0`）的数据取自各包红队修复后的基准与审计报告，发布验证（热 CAS `verify.sh` 82 包 5,381 / 5,381、2 个审计套件含基准复测、2 × 4 `wasm_smoke`）使用 2026-11-24 安装的 `pionc 0.1.0`（self-hosted，未记录 pion commit）；Wave 20 `webp` `v0.1.0` 的数据为发布时同机复测，发布验证（热 CAS `verify.sh` 83 包 5,392 / 5,392、`audit/run_audit.sh` 含基准段、1 × 4 `wasm_smoke`）使用同一 `pionc 0.1.0`；Wave 21 新增 `wgsl` `v0.1.0`（以 Rust `naga =24.0.0 --release` 为基线）的数据为发布时同机复测，发布验证（热 CAS `verify.sh` 84 包 5,412 / 5,412、`audit/run_audit.sh` 含基准段与阶段分拆、1 × 4 `wasm_smoke`）使用同一 `pionc 0.1.0`；Wave 22 新增 `exif` `v0.1.0`（以 Rust `kamadak-exif =0.6.2 --release` 为基线）的数据为发布时同机复测，发布验证（热 CAS `verify.sh` 85 包 5,422 / 5,422、`STRICT=1 audit/run_audit.sh` 含基准段与 `gen_bench_real.py` 相机尺寸对照、1 × 4 `wasm_smoke`）使用同一 `pionc 0.1.0`；Wave 23 新增 `icc` `v0.1.0`（以预缓存 Rust `qcms =0.3.0` 与 `moxcms =0.9.2 --release` 为基线）的数据为发布时同机复测，发布验证（热 CAS `verify.sh` 86 包 5,432 / 5,432、`STRICT=1 audit/run_audit.sh` 10 个核心门禁段、`bench/run_bench.sh` 完整复测、1 × 4 `wasm_smoke`）使用同一 `pionc 0.1.0`；Wave 24 新增 `encoding` `v0.1.0`（以 Rust `encoding_rs =0.8.44 --release` 为基线）的数据为发布时同机复测，发布验证（热 CAS `verify.sh` 87 包 5,468 / 5,468、`STRICT=1 audit/run_audit.sh` 9 个可单独运行的核心门禁段（含 `bench` 段即 `bench/run_bench.sh` 7 组完整复测）、1 × 4 `wasm_smoke`）使用同一 `pionc 0.1.0`；Wave 25 新增 `css_color` `v0.1.0`（以 Rust Linebender `color =0.3.3 --release` 为基线）的数据为发布时同机复测，发布验证（热 CAS `verify.sh` 88 包 5,508 / 5,508、`STRICT=1 audit/run_audit.sh` 全部 13 段（含 `bench` 段）、`bench/run_bench.sh` 完整复测、1 × 4 `wasm_smoke`）使用同一 `pionc 0.1.0`；Wave 26 新增 `cookie` `v0.1.0`（以 Rust `cookie =0.18.3` 与 `psl =2.1.261 --release` 为基线）的数据为发布时同机复测，发布验证（热 CAS `verify.sh` 89 包 5,523 / 5,523、`STRICT=1 audit/run_audit.sh` 全部 13 段（含 `bench` 段）、`bench/run_bench.sh` 完整复测、1 × 4 `wasm_smoke`）使用 `pionc 0.1.0`（`AFK-surf/pion@1e609a5`，Wave H-1）；Wave 27 新增 `opentype` `v0.1.0`（以 Rust `ttf-parser 0.25.1 --release` 为基线）的数据为发布时同机复测，发布验证（热 CAS `verify.sh` 90 包 5,556 / 5,556、`STRICT=1 audit/run_audit.sh` 全部段（含 `bench` 段）、`bench/run_bench.sh` 完整复测、1 × 4 `wasm_smoke`）使用同一 `pionc 0.1.0`；Wave 28 新增 `hls` `v0.1.0`（以 Rust `m3u8-rs 6.0.1 --release` 为基线）的数据为发布时同机复测，发布验证（热 CAS `verify.sh` 91 包 5,569 / 5,569、`STRICT=1 audit/run_audit.sh` 全部段（含 `bench` 段与 `altbench` 第二语料）、`bench/run_bench.sh` 完整复测、1 × 4 `wasm_smoke`）使用同一 `pionc 0.1.0`；Wave 29 新增 `dash` `v0.1.0`（以 Rust `dash-mpd-core =0.1.0 --release` 为基线）的数据为发布时同机复测，发布验证（热 CAS `verify.sh` 95 包 5,643 / 5,643、`STRICT=1 audit/run_audit.sh` 全部段（含 `bench` 段与 `altbench` 第二语料）、`bench/run_bench.sh` 完整复测、1 × 4 `wasm_smoke`）使用同一 `pionc 0.1.0`；Wave 30 新增 `idna` `v0.1.0`（以 Rust `idna =1.1.0 --release` LTO 为基线）的数据为发布时同机复测，发布验证（热 CAS `verify.sh` 96 包 5,674 / 5,674、`STRICT=1 audit/run_audit.sh` 全部段（含 `bench` 段与 `altbench` 第二语料）、`bench/run_bench.sh` 完整复测、1 × 4 `wasm_smoke`）使用 `AFK-surf/pion@1e609a5` 的 `pionc 0.1.0`；Wave 31 新增 `structured_fields` `v0.1.0`（以 Rust `sfv =0.16.1 --release` 为基线）的数据为发布时在 `Linux x86_64` 上同机复测（`rustc 1.100.0`、Node.js `v24.22.1`、Python 3.13.5），发布验证（热 CAS `verify.sh` 97 包 5,704 / 5,704、`STRICT=1 audit/run_audit.sh` 全部段（含 `bench` 段）、`bench/run_bench.sh` 完整复测、1 × 4 `wasm_smoke`）使用 `pionc 0.1.0`（abi `pionc-v0.19`）；Wave 32 新增 `unicode_segment` `v0.1.0`（以 Rust `unicode-segmentation =1.12.0 --release` LTO 为基线）的数据为发布时在 `Linux x86_64` 上同机复测（`rustc 1.100.0`、Node.js `v24.22.1`、Python 3.13.5），发布验证（热 CAS `verify.sh` 98 包 5,717 / 5,717、`STRICT=1 audit/run_audit.sh` 全部段（含 `bench` 段）、`bench/run_bench.sh` 完整复测、1 × 4 `wasm_smoke`）使用同一 `pionc 0.1.0`（abi `pionc-v0.19`）；Wave 33 新增 `unicode_linebreak` `v0.1.0`（以 Rust `icu_segmenter =2.4.0 --release` LTO 为基线）的数据为发布时在 `Linux x86_64` 上同机复测（`rustc 1.100.0`、Node.js `v24.22.1`、Python 3.13.5），发布验证（热 CAS `verify.sh` 99 包 5,738 / 5,738、`STRICT=1 audit/run_audit.sh` 全部段（含 `bench` 段）、`bench/run_bench.sh` 完整复测、1 × 4 `wasm_smoke`）使用同一 `pionc 0.1.0`（abi `pionc-v0.19`）；Wave 34 新增 `zstd` `v0.1.0`（以 Rust `ruzstd =0.7.3 --release` 与 C `libzstd 1.5.7`（Rust `zstd 0.13.5` / `zstd-sys 2.1.3+zstd.1.5.7`）为基线）的数据为发布时在 `Linux x86_64` 上同机复测（`rustc 1.100.0`、Node.js `v24.22.1`、Python 3.13.5、`zstd` CLI `v1.5.7`），发布验证（热 CAS `verify.sh` 100 包 5,746 / 5,746、`STRICT=1 audit/run_audit.sh` 全部段、`bench/run_bench.sh` 完整复测、1 × 4 `wasm_smoke`）使用同一 `pionc 0.1.0`（abi `pionc-v0.19`）；Tier A 优化波次 1（`rtp` / `json` / `flate` / `wasm` / `brotli` / `unicode_bidi` `v0.1.1`、`url` `v0.1.2`、`crypto` `v0.4.2`）的数据取自各包优化分支在 `Linux x86_64` 上的同机复测，发布验证（热 CAS `verify.sh` 100 包 5,748 / 5,748）使用同一 `pionc 0.1.0`（abi `pionc-v0.19`）；Tier A 优化波次 2（`promql` / `lua` / `svg` / `decimal` / `template` / `fts` / `protobuf` `v0.1.1`、`crdt` `v0.2.1`）的数据取自各包优化分支 README 的同机复测（`fts` README 未注明平台，其余为 `Linux x86_64`），发布验证（热 CAS `verify.sh` 100 包 5,749 / 5,749、4 个 Lean 4 证明包 `pionc extract-lean` 与发布前基线逐字节一致）使用同一 `pionc 0.1.0`（abi `pionc-v0.19`）；Tier A 优化波次 3（`jsonschema` / `xml` / `resp` / `effect` / `jq` / `csp` / `pdf` / `bzip2` `v0.1.1`）的数据取自各包优化分支 README 的 `Linux x86_64` 同机复测，发布验证（热 CAS `verify.sh` 100 包 5,749 / 5,749、`resp` / `effect` / `jq` / `csp` 4 个 Lean 4 证明包 `pionc extract-lean` 与发布前基线逐字节一致）使用同一 `pionc 0.1.0`（abi `pionc-v0.19`）；Tier A 优化波次 4（`base64` / `stun` / `mqtt` / `css` / `lepton` / `preflate` / `git` `v0.1.1`、`websocket` `v0.2.1`）的数据取自各包优化分支 README 的 `Linux x86_64` 同机复测，发布验证（`verify.sh` 101 包 5,767 / 5,767，因 `bigint` 依赖 `ImmArray` 使用 `AFK-surf/pion@18e1ff0`，abi `pionc-v0.22`；`base64` / `mqtt` / `websocket` / `git` 4 个 Lean 4 证明包 `pionc extract-lean` 与发布前基线逐字节一致，使用 abi `pionc-v0.19`）；Tier A 优化波次 5（`avro` / `tar` / `email` / `hcl` / `http2` / `graphql` / `jsonpath` `v0.1.1`、`texmath` `v0.2.1`）的数据取自各包优化分支 README 的 `Linux x86_64` 同机复测，发布验证（`verify.sh` 101 包 5,767 / 5,767，使用 `AFK-surf/pion@d7622b0`，abi `pionc-v0.22`；9 个变更包（含 `zip` `v0.1.1` 兼容修复）单测另以 abi `pionc-v0.19` 复跑全绿；`tar` / `email` / `hcl` / `http2` / `jsonpath` / `zip` 6 个 Lean 4 证明包 `pionc extract-lean` 与发布前基线逐字节一致，abi `pionc-v0.19` 与 `pionc-v0.22` 各验一遍）；Tier A 优化波次 6（`json5` / `icc` / `hls` / `ical` / `csv` / `graph` `v0.1.1`、`webp` / `toml` `v0.2.1`）的数据取自各包优化分支 README 的 `Linux x86_64` 同机复测，发布验证（`verify.sh` 101 包 5,767 / 5,767，使用 `AFK-surf/pion@3f7aad8`，abi `pionc-v0.22`；8 个变更包 `fmt --check` / `check` / `test` 另以 abi `pionc-v0.19` 复跑全绿，两种 abi 下 8 × 4 `wasm_smoke` 全部通过；`json5` / `ical` / `graph` 3 个 Lean 4 证明包 `pionc extract-lean` 与发布前基线逐字节一致，abi `pionc-v0.19` 与 `pionc-v0.22` 各验一遍）） |
| Rust (`rustc`) | `1.100.0 (0ef1bc386 2026-11-09)` |
| Go (`go`) | `go1.27.3 darwin/arm64` |
| Node.js (`node`) | `v24.22.2` |
| C/C++ (`clang`) | `Apple clang version 21.0.0 (clang-2100.3.34.2)` |
| Python (`python3`) | `Python 3.9.6` |

## 对比方法学

所有基准统一通过 [`scripts/bench_compare.py`](scripts/bench_compare.py) 执行：

1. **严格交替采样**：默认 `--warmup 1 --rounds 5`，每轮按循环移位顺序（如 `[A, B, C]` → `[B, C, A]` → `[C, A, B]`）执行，抵消系统负载与温控漂移。
2. **强制 SHA-256 逐字节一致门禁**：每轮捕获各实现的原始 `stdout` 并计算 SHA-256；若同一实现多次结果不一致、不同实现结果不一致或与 `--expect-sha256` 不符，框架立即非零退出并拒绝产出榜单。
3. **统一指标**：
   - 耗时：以 `time.perf_counter()` 记录墙钟时间，统计 `median`、`min`、`p95`（单位 ms）。
   - 吞吐：按 `--bytes` 计算 `MB/s`（10^6 bytes/s），按 `--ops` 计算 `ns/op`。
   - 峰值 RSS：macOS 通过 `/usr/bin/time -l` 解析 `maximum resident set size`（bytes），Linux 通过 `/usr/bin/time -v` 解析 `Maximum resident set size`（KiB）。
   - 相对倍率：以基线实现中位数为 `1.00x`，`speedup = baseline_median_ms / impl_median_ms`（`> 1.00x` 表示快于基线，`< 1.00x` 表示慢于基线）。

## 独立复测（2026-12-10，空闲主机，每项运行不短于 100 ms）

官网引用本榜的倍率前，由 `AFK-surf/pion` 仓库的 `scripts/bench-packages.sh` 对 11 个包做了一次独立复测：直接构建各包 `bench/` 下的两侧程序，只把迭代次数或语料放大到单次运行不短于 100 ms（本榜有若干项单次只跑 20–40 ms，进程启动与读文件占比过大），仍经 `scripts/bench_compare.py`（`--warmup 1 --rounds 9`，严格交替，stdout SHA-256 逐字节一致）；个别例外见表中「口径」一列（`fts` 的 30 查询负载仍只有 31–71 ms，`css` 规则树与 `webp` 编码两侧 stdout 不可直接比较）。环境：Intel Xeon 2.20 GHz 12 vCPU 云主机，除基准外无其他负载（1 分钟负载 0.5–2.0），Linux 6.6 x86_64，`AFK-surf/pion@558855c`，本仓 `e8df8d0`，Rust 1.100.0，Go 1.27.3，gcc 13.3.0。全部 38 组结果、两侧差异说明与机器可读数据见 `AFK-surf/pion` 的 [`benchmarks/README.md`](https://github.com/AFK-surf/pion/blob/main/benchmarks/README.md) 与 [`benchmarks/results/packages.linux-x86_64.json`](https://github.com/AFK-surf/pion/blob/main/benchmarks/results/packages.linux-x86_64.json)。

| Package | Workload | 参考实现 | Pion Median (ms) | 参考 Median (ms) | Speedup | 口径 |
| --- | --- | --- | ---: | ---: | --- | --- |
| `json5` | W1 带注释 JSON5 配置解析成值树（300 × 95.6 KB） | Rust `json5 =1.3.8` + `serde_json` | 343.26 | 500.42 | **1.46x** | 等量 |
| `json5` | W2 解析后序列化为标准 JSON（200 × 95.6 KB） | 同上 | 320.92 | 398.59 | **1.24x** | 等量 |
| `json5` | W3 Pointer 查询 + Patch（100,000 ops） | Rust `json-patch =4.2.0` | 273.22 | 315.28 | **1.15x** | 等量 |
| `sql` | W1 PostgreSQL 语句解析（10 条 × 2,000） | Rust `sqlparser =0.53.0`（glibc 分配器） | 296.85 | 1044.89 | **3.52x**（对手链接 `mimalloc` 时 2.53x） | 等量；校验只比语句种类 |
| `sql` | W2 大脚本分词（10 × 969.6 KB） | 同上 | 275.46 | 819.91 | **2.98x**（对手链接 `mimalloc` 时 2.40x） | 等量 |
| `sql` | W3 解析 → `to_sql()` → 重解析（10,000 ops） | 同上 | 331.65 | 1111.95 | **3.35x**（对手链接 `mimalloc` 时 2.42x） | 等量 |
| `fts` | 10,000 文档建索引 + 30 查询（单次 31–71 ms，偏短） | SQLite 3.45.1 FTS5（C，系统库） | 30.91 | 71.40 | **2.31x** | 等量；内存索引对数据库引擎的索引 |
| `fts` | 10,000 文档建索引 + 600 查询 | 同上 | 99.42 | 606.75 | **6.10x** | 同上 |
| `fts` | 10,000 文档建索引 + 3,000 查询 | 同上 | 388.29 | 2848.95 | **7.34x** | 同上 |
| `fts` | 100,000 文档建索引 + 600 查询 | 同上 | 918.03 | 6072.41 | **6.61x** | 同上；Pion 峰值 RSS 54 MiB 对 35 MiB |
| `markdown` | 25 MB Mixed GFM → HTML | Rust `pulldown-cmark 0.13` | 505.61 | 468.16 | 0.93x | 等量；49.7 MB HTML 逐字节一致 |
| `texmath` | 61 条共同公式 × 1,000 → MathML | Rust `math-core =0.9.0` | 545.50 | 303.46 | 0.56x | 等量；规范化后一致 |
| `texmath` | 500 条公式 × 100 → MathML | Node.js 上的 KaTeX 0.19.1（JavaScript，非原生实现） | 583.33 | 3173.15 | **5.44x** | 输出逐字节一致；不是原生对照 |
| `wgsl` | 3 份着色器 → MSL + GLSL（2,800 次编译） | Rust `naga =24.0.0` | 878.70 | 1007.90 | **1.15x** | **不等量**：naga 多一层 IR 与 uniformity 校验 |
| `unicode_segment` | 多语种语料，字素 + 词 + `unicode_words` + 句（× 400） | Rust `unicode-segmentation =1.12.0` | 516.60 | 977.26 | **1.89x** | 等量；逐边界哈希一致 |
| `unicode_segment` | 技术文档语料，同上四遍（× 400） | 同上 | 378.09 | 1486.86 | **3.93x** | 等量 |
| `html` | HTML5 文档解析成树并遍历（20 轮，6 倍语料） | Rust `scraper =0.22.0`（`html5ever`） | 394.39 | 395.72 | 1.00x | 等量；Go `x/net/html` 为 236.24 ms |
| `html` | CSS 选择器查询（250 次） | 同上 | 110.03 | 135.41 | **1.23x** | 等量 |
| `html` | XSS 清洗（20 轮，6 倍语料） | Rust `ammonia =4.0.0` | 736.64 | 1045.57 | **1.42x** | 等量；清洗结果逐字节一致 |
| `css` | `design_system` 2.09 MB 解析成规则树（× 10） | 基于 Rust `cssparser =0.35.0` 的同形状树（`audit/rust`） | 266.93 | 395.18 | **1.48x** | 对手的树是审计代码里写的；本次未比两棵树 |
| `css` | `nesting_heavy` 1.74 MB 解析成规则树（× 10） | 同上 | 535.49 | 716.38 | **1.34x** | 同上（五份语料 1.34x–2.05x） |
| `gif` | 静态 512×512 GIF → RGBA（× 180） | Go `image/gif` | 754.09 | 549.66 | 0.73x | 等量；像素一致 |
| `gif` | 256×256 × 24 帧动画解码 + 合成（× 90） | 同上 | 582.01 | 600.05 | **1.03x** | 等量；Go 侧合成写在基准里 |
| `webp` | VP8L 无损 512×512 → RGBA（× 30） | Go `x/image/webp` | 378.61 | 340.04 | 0.90x | 等量；像素一致。`libwebp 1.3.2`（C）179.24 ms，像素一致 |
| `webp` | VP8 有损 512×512 → RGBA（× 30） | 同上 | 391.54 | 359.25 | 0.92x | 等量。`libwebp` 94.97 ms（像素不同，仅参考） |
| `webp` | VP8X + ALPH 512×512 → RGBA（× 30） | 同上 | 452.90 | 475.36 | **1.05x** | 等量。`libwebp` 159.71 ms（像素不同，仅参考） |
| `webp` | VP8L 无损编码 512×512（× 10） | C `libwebp 1.3.2` `-z 4` | 438.51 | 2438.80 | **5.56x** | **不等量**：Pion 191,658 B，`libwebp` 169,396 B；`-z 0` 为 209.91 ms / 318,536 B |

与下方总榜不一致之处，以本节为准：

- `sql`：总榜的 7.28x–8.72x 测于 macOS，含系统分配器的差距。Linux 上对 `sqlparser` 的正常发布构建为 2.98x–3.52x，对手链接 `mimalloc` 后为 2.40x–2.53x。
- `fts`：总榜的 6.07x 测于负载较重的主机（参考实现 min / P95 相差一倍），空闲主机复现为 6.10x；拆开看，建索引约快 1.6 倍、单次查询约快 7.8 倍。对手是数据库引擎里可落盘、可增量更新的索引，本包是纯内存索引。
- `json5`：W1 / W2 / W3 由 1.67x / 1.93x / 0.71x 更正为 1.46x / 1.24x / 1.15x（原测量单次 35–200 ms，主机有负载）。
- `wgsl`：1.36x 更正为 1.15x；两侧管线不等量（见 [`wgsl`](#wgsl) 的诚实说明），不应作为倍率引用。
- `gif`：1.07x / 1.18x（Darwin arm64）在本机为 0.73x / 1.03x，静态图解码慢于 Go。
- `webp`：解码对 Go 为 0.90x / 0.92x / 1.05x；对 C `libwebp` 用时为其 2.1 倍（无损，像素一致）至 2.8–4.1 倍（有损，像素不同）。无损编码的 5.49x 对的是 `libwebp -z 4`，Pion 的输出比它大 11.6%–13.1%（`libwebp` 1.5.0 / 1.3.2），属于时间与体积的取舍，不是等量对比。
- `markdown`：转 HTML 对 `pulldown-cmark` 为 0.93x（总榜 0.84x–0.91x）；`parse_document` 的 69.82 MB/s 没有同构对手，不能当作对比结论引用。
- `texmath`：对 KaTeX 的倍率（当时总榜 4.79x，本次 5.44x）是对 Node.js 上的 JavaScript；对原生 Rust `math-core` 共同语料为 0.56x。
- `unicode_segment` 1.89x / 3.93x、`html` 1.00x / 1.23x / 1.42x 与总榜方向一致。`css` 对 `cssparser` 的规则树对比中，参考侧的树是审计代码里写的，只宜说「同一档」。

## 基准总榜（v0.2.0 + Wave 4–15 + Wave 17–34 + `base64` + `effect` + `crypto` + 浏览器与多媒体沉淀波 1–10 + `fts` + `v0.1.1` 九包性能优化清零 + Tier A 优化波次 1（8 基座包） + Tier A 优化波次 2（8 生态包） + Tier A 优化波次 3（8 生态包） + Tier A 优化波次 4（8 生态包） + Tier A 优化波次 5（8 生态包） + Tier A 优化波次 6（8 生态包））

`v0.2.0` 为最初 12 个包经红队对抗审计（`packages/<name>/audit/`）并修复后的版本；Wave 4 新增 `tar` / `semver` / `uuid` / `url` `v0.1.0`（首发即红队修复后版本），并发布 `markdown` `v0.2.1`（P49 性能优化）；Wave 5 新增 `http1` / `jwt` / `xml` / `csv` `v0.1.0`（首发即红队修复后版本）；Wave 6 新增 `regex` / `flate` / `decimal` / `template` `v0.1.0`（首发即红队修复后版本）；Wave 7 新增 `cron` / `msgpack` / `json5` / `html` `v0.1.0`（首发即红队修复后版本）；Wave 8 新增 `cli` / `sql` / `graph` / `css` `v0.1.0`（首发即红队修复后版本；`css` 由各包 `audit/scripts/perf.py` 交替采样，非 `bench_compare.py`，见明细）；随后单独发布 `base64` `v0.1.0` 与 `effect` `v0.1.0`（`effect` 以 Go 为基线，另列 Node.js），以及 `crypto` `v0.1.0`（以 Go 标准库为基线；Go 在 `darwin/arm64` 上使用 ARMv8 加密指令与汇编，本包为纯标量 Pion，见明细；后升至 `v0.2.0`，新增 X25519 / HKDF / ChaCha20-Poly1305 / P-256 / RSA，基准扩至 8 项）；随后发布 浏览器与多媒体沉淀波 1（`brotli` / `unicode_bidi` / `hyphenation` / `pdf`）与 `fts` `v0.1.0`（以 C SQLite FTS5 为基线，另列 Python `sqlite3`）。Wave 9 新增 `zip`（以 Go `archive/zip` 为基线，另列 Rust `zip`）、`dns`（以 Rust `hickory-proto` 为基线，另列 Go `miekg/dns`）、`protobuf`（以 Rust `prost` 为基线，另列 Go `protowire`；`DynamicMessage` 另与 Go `dynamicpb` 对比）与 `graphql`（以 Rust `apollo-parser` 为基线，另列 Node `graphql-js`）`v0.1.0`，首发即红队修复后版本。Wave 10 新增 `http2`（以 Rust `h2 0.4.20` 为基线，另列 Go `golang.org/x/net v0.62.0`）、`jsonschema`（以 Rust `jsonschema 0.29.1` 为基线，另列 Node `ajv 8.17.1`；另列去除固定启动开销后的稳态 `ns/op`）、`mime`（以 Go 1.27 标准库为基线，`Content-Type` 解析另以 Rust `mime 0.3.18`、魔数嗅探以 Rust `infer 0.16.0` 为基线）与 `asn1`（以 Go `crypto/x509` / `encoding/asn1` 为基线，另列 Rust `x509-parser 0.16.0` / `der 0.7.10`）`v0.1.0`，首发即红队修复后版本。Wave 11 新增 `cel`（以 Go `cel-go v0.24.1` 为基线）、`wasm`（以 Rust `wasmparser` / `wasm-encoder` / `wasmprinter 0.221.3` 为基线）、`ical`（以 Rust `rrule 0.14.0` / `icalendar 0.16.17` 为基线）与 `ssh`（以 Go `golang.org/x/crypto/ssh v0.38.0` 为基线；Go 缺失的 `|1|` 哈希主机、RFC 4253 分包与 `SSHSIG` 由等价 Go 实现补齐）`v0.1.0`，首发即红队修复后版本。Wave 12 新增 `git`（以 Rust `gix`（`gix-object 0.46` / `gix-pack 0.56` / `gix-index 0.37` / `gix-packetline 0.18`）为基线）、`jq`（以 Go `gojq v0.12.17` 为基线）、`qrcode`（以 Rust `qrcode 0.14.1` 为基线，另列 `qrcodegen 1.8.0` / `fast_qr 0.14.0`）与 `mqtt`（以 Rust `rumqttc 0.25.1` 为基线，另列 Go `paho.golang/packets v0.23.0`；`TopicTrie` 为同算法跨语言对照）`v0.1.0`，首发即红队修复后版本。Wave 13 新增 `bson`（以 Rust `bson 2.15.0` 为基线；解码另列零拷贝 `RawDocument` 遍历）、`resp`（以 Rust `redis-protocol 6.0.0` 零拷贝 `decode_bytes_mut` 为基线）、`hcl`（以 Go `hashicorp/hcl/v2 v2.23.0` 为基线）与 `email`（MIME 解析以 Rust `mail-parser 0.9.4`、地址 / 日期解析以 Go `net/mail`、DKIM 以 Go `go-msgauth v0.7.0` 为基线）`v0.1.0`，首发即红队修复后版本，数据取自各包红队修复后刷新的 README；Wave 14 新增 `jsonpath`（以 Rust `serde_json_path 0.7.2` + `json-patch 4.2.0` 为基线）、`svg`（以 Rust `svgtypes 0.15.3` / `roxmltree 0.20.0` 同算法实现为基线，另列地道 `kurbo 0.11.3` 与非等价参考 Node `svgo@3.3.2`）、`promql`（以 Go `prometheus/prometheus v0.302.1` 的 `promql/parser` 与 `promql.Engine` 为基线）与 `lua`（以 Go `gopher-lua v1.1.1` 为基线，W3 采用只开同等库子集的公平配置）`v0.1.0`，首发即红队修复后版本，数据取自各包红队修复后刷新的 README；Wave 15 新增 `openapi`（以 Go `kin-openapi v0.131.0` 为基线）、`avro`（以 Go `hamba/avro/v2 v2.28.0` 动态 `map[string]any` 为基线，另列 typed `struct`）、`kdl`（以 Rust `kdl 6.7.1` 无损 CST 解析器为基线，非同构对照）与 `xpath`（以 Rust `sxd-xpath 0.4.2` 为基线，另列 C `libxml2 -O2`）`v0.1.0`，首发即红队修复后版本，数据取自各包红队修复后刷新的 README；Wave 17 新增 `json`（以 Rust `serde_json =1.0.145` 为基线，另列 Go `encoding/json`）与 `sse`（以 Rust `eventsource-stream =0.2.3` 为基线）`v0.1.0`，并发布 `crypto` `v0.3.0`（新增 AES-256-GCM、P-256 ECDH 与 P-256 公钥校验 4 行，迭代数按红队 P2-1 加大到 Go 侧 ≥ 45 ms 实际工作量的稳态口径，原 8 行同步刷新）与 `markdown` `v0.3.0`（新增树状 AST 与纯文本提取吞吐，无上游同构实现，仅列 Pion 自身数据），数据取自各包红队修复后刷新的 README；Wave 18 新增 `proxy` `v0.1.0`（W1 / W2 以同输出的手写 Go 参考实现 `go_ref` 为基线，W3 以 Go `net/http` `ReadRequest` / `ReadResponse` 为基线，见明细）并发布 `crypto` `v0.4.0`（新增 PBKDF2-HMAC-SHA256 与 scrypt 2 行，以 Go `golang.org/x/crypto` `v0.58.0` 为基线，迭代数按 Go 侧 ≥ 50 ms 的稳态口径），数据取自各包红队修复后刷新的 README；Wave 19 新增 `gif`（以 Go `image/gif` 标准库为基线）与 `webvtt`（以同规则手写 Go 镜像 `go_ref` 为基线，按红队 F20 另列零拷贝 `go_tuned`）`v0.1.0`，首发即红队修复后版本；Wave 20 新增 `webp` `v0.1.0`（以 Go `golang.org/x/image/webp` `v0.48.0` 为基线），首发即红队修复后版本，数据为发布时同机复测；Wave 21 新增 `wgsl` `v0.1.0`（以 Rust `naga =24.0.0 --release` 为基线）、Wave 22 新增 `exif` `v0.1.0`（以 Rust `kamadak-exif =0.6.2 --release` 为基线）与 Wave 23 新增 `icc` `v0.1.0`（以预缓存 Rust `qcms =0.3.0`（`precache_output_transform()`）与 `moxcms =0.9.2 --release` 为基线）与 Wave 24 新增 `encoding` `v0.1.0`（以 Mozilla Rust `encoding_rs =0.8.44 --release` 为基线）与 Wave 25 新增 `css_color` `v0.1.0`（以 Rust Linebender `color =0.3.3 --release` 为基线）与 Wave 26 新增 `cookie` `v0.1.0`（以 Rust `cookie =0.18.3` 与 `psl =2.1.261 --release` 为基线）、Wave 27 新增 `opentype` `v0.1.0`（以 Rust `ttf-parser 0.25.1 --release` 为基线）、Wave 28 新增 `hls` `v0.1.0`（以 Rust `m3u8-rs 6.0.1 --release` 为基线）与 Wave 29 新增 `dash` `v0.1.0`（以 Rust `dash-mpd-core =0.1.0 --release` 为基线）、Wave 30 新增 `idna` `v0.1.0`（以 Rust `idna =1.1.0 --release` LTO 为基线）、Wave 31 新增 `structured_fields` `v0.1.0`（以 Rust `sfv =0.16.1 --release` 为基线，`Linux x86_64` 同机复测）、Wave 32 新增 `unicode_segment` `v0.1.0`（以 Rust `unicode-segmentation =1.12.0 --release` LTO 为基线，`Linux x86_64` 同机复测）、Wave 33 新增 `unicode_linebreak` `v0.1.0`（以 Rust `icu_segmenter =2.4.0 --release` LTO 为基线，`Linux x86_64` 同机复测）、Wave 34 新增 `zstd` `v0.1.0`（以 Rust `ruzstd =0.7.3 --release` 与 C `libzstd 1.5.7` 为基线，`Linux x86_64` 同机复测），均首发即红队修复后版本，数据为发布时同机复测。本榜数据如实摘录自各包 `packages/<name>/README.md`，绝大多数包在 Apple M5 Max (`Darwin arm64`) 上经 `scripts/bench_compare.py` 严格交替采样并通过 stdout SHA-256 逐字节一致校验，个别在明细段注明 Linux `x86_64` 节点的包（如 `crdt` 五方同机、`bzip2`、`lepton`、`preflate`）以明细段标注的同机实测为准；对抗基准由各包 `sh packages/<name>/audit/run_audit.sh` 产出。`Speedup > 1.00x` 表示 Pion 快于参考实现，`< 1.00x` 表示落后。`—` 表示来源未记录该项。

`v0.1.1` 九包性能优化清零（`css_color` / `zstd` / `unicode_linebreak` / `cookie` / `structured_fields` / `unicode_segment` / `opentype` / `idna` / `encoding`）：当时这 9 个包的行替换为 `v0.1.1` 在 `Linux x86_64` 上同机复测的数据（`zstd` 后续已更新到 `v0.1.3`，`opentype` Arial.ttf 行本轮未复测，仍为 `v0.1.0` Darwin arm64 数据），`v0.1.0` 发布时的数据保留在各包明细段，汇总见下方「`v0.1.1` 九包性能优化清零」。`unicode_linebreak` 其后发布 `v0.1.2`（修复 CJK `ID` 紧循环 `prev_is_ea` 状态残留回归），计时数据沿用 `v0.1.1`，复测见其明细段。

Tier A 优化波次 1（`rtp` / `json` / `url` / `flate` / `wasm` / `crypto` / `brotli` / `unicode_bidi`）：本榜中 `rtp` / `url` / `flate` / `wasm` / `brotli` / `unicode_bidi` 的行已替换为新版本在 `Linux x86_64` 上同机复测的数据（行首标新版本号；`flate` `bomb_1GiB.gz` 行本轮未复测，仍为 `v0.1.0` Darwin arm64 数据），`crypto` 本轮仅记录相对 Go 的比值（无绝对计时），其行仍为 Darwin arm64 历史数据；`json` 不在本榜。旧版本发布时的数据保留在各包明细段，汇总见下方「Tier A 优化波次 1（8 基座包）」。

Tier A 优化波次 2（`promql` / `lua` / `svg` / `decimal` / `crdt` / `template` / `fts` / `protobuf`）：本榜中这 8 个包的行已替换为新版本同机复测的数据（行首标新版本号；`decimal` 对抗 A1 / A4 两行本轮未复测，仍为 `v0.1.0` Darwin arm64 数据；`crdt` 新增 `tombstone_50k` 行）。旧版本发布时的数据保留在各包明细段，汇总见下方「Tier A 优化波次 2（8 生态包）」。

Tier A 优化波次 3（`jsonschema` / `xml` / `resp` / `effect` / `jq` / `csp` / `pdf` / `bzip2`）：本榜中这 8 个包的行已替换为 `v0.1.1` 在 `Linux x86_64` 上同机复测的数据（行首标 `v0.1.1`；`xml` 对抗「最慢项」行随新数据由 16 MiB 实体引用 Reader 改为 100k 兄弟元素 DOM）。旧版本发布时的数据保留在各包明细段，汇总见下方「Tier A 优化波次 3（8 生态包）」。

Tier A 优化波次 4（`base64` / `stun` / `mqtt` / `css` / `websocket` / `lepton` / `preflate` / `git`）：本榜中这 8 个包的行已替换为新版本在 `Linux x86_64` 上同机复测的数据（行首标 `v0.1.1`，`websocket` 标 `v0.2.1`；`css` 对 Node `css-tree` 一行本轮未复测，仍为 `v0.1.0` Darwin arm64 数据；`git` 行为 CPU 时间；`websocket` `tiny_1m` 参考由 Go 改为 Rust，并新增 `frag_storm` 与混合帧两行）。旧版本发布时的数据保留在各包明细段，汇总见下方「Tier A 优化波次 4（8 生态包）」。

Tier A 优化波次 5（`avro` / `tar` / `email` / `hcl` / `http2` / `texmath` / `graphql` / `jsonpath`）：本榜中这 8 个包的行已替换为新版本在 `Linux x86_64` 上同机复测的数据（行首标 `v0.1.1`，`texmath` 标 `v0.2.1`；`tar` 读 / 写两行新增 Rust `tar` 对照，对抗写行新增 Rust 对照；`http2` 新版 README 未记录峰值 RSS，RSS 列记为 `—`）。旧版本发布时的数据保留在各包明细段，汇总见下方「Tier A 优化波次 5（8 生态包）」。

Tier A 优化波次 6（`json5` / `webp` / `toml` / `icc` / `hls` / `ical` / `csv` / `graph`）：本榜中这 8 个包的行已替换为新版本在 `Linux x86_64` 上同机复测的数据（行首标 `v0.1.1`，`webp` / `toml` 标 `v0.2.1`；`json5` 新版 README 未记录峰值 RSS，RSS 列记为 `—`；`icc` 解析 + 建变换行由 README 的 ns/op × 20,000 折算总时长；`csv` 新增 `narrow.csv` `read_all` 行；`graph` 对抗行新版 README 未记录峰值 RSS）。旧版本发布时的数据保留在各包明细段，汇总见下方「Tier A 优化波次 6（8 生态包，Tier A 收官）」。

| Package | Workload | Input | Pion Median | Reference Median | Speedup (vs Ref) | Pion Peak RSS | Ref Peak RSS |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| `markdown` | CommonMark 0.31.2 `spec.txt` × 12 → HTML（v0.5.1） | 2,458,295 B | 14.656 ms | 15.994 ms (`rust_pulldown_cmark`) | 1.09x | 13.46 MiB | 14.76 MiB |
| `markdown` | Mixed GFM → HTML（v0.5.1） | 2,503,227 B | 23.374 ms | 27.216 ms (`rust_pulldown_cmark`) | 1.16x | 19.78 MiB | 25.87 MiB |
| `markdown` | Math + GFM → HTML（v0.5.1） | 16,009,895 B | 112.984 ms | 129.203 ms (`rust_pulldown_cmark`) | 1.14x | 119.12 MiB | 153.50 MiB |
| `markdown` | v0.3.0 `parse_document` 树状 AST（Mixed GFM） | 2,503,227 B | 35.851 ms (69.82 MB/s) | — | — | 33.84 MiB | — |
| `markdown` | v0.3.0 `to_plain_text` 全文（`collapse_whitespace`） | 2,503,227 B | 41.174 ms (60.80 MB/s) | — | — | 34.88 MiB | — |
| `markdown` | v0.3.0 `to_plain_text` 预览（`max_chars: 120` + 占位符） | 2,503,227 B | 34.076 ms (73.46 MB/s) | — | — | 33.86 MiB | — |
| `markdown` | v0.6.0 `to_plain_text` 预览（`max_chars: 120`，零 AST 直出 vs 建树） | 20,716 B × 200 | 15.409 ms | 64.145 ms（v0.5.1 建树再提取） | **4.16x** | 3.86 MiB | 3.84 MiB |
| `markdown` | v0.6.0 `StreamParser` 流式 150 步 × 20 vs 每步全量解析 | 20,716 B | 50.558 ms | 487.423 ms（每步 `parse_document_extended`） | **9.64x** | 2.42 MiB | 4.12 MiB |
| `markdown` | 对抗：`nested_strong_emph`（v0.1.0 6,019 ms） | 224 KB | 8.4 ms | — | **1.01x**（56 KB 交替基准） | — | — |
| `texmath` | v0.3.4 500 行 × 20 → MathML（Native，Linux x86_64） | 10,000 ops | **23.20 ms** | 707.59 ms (`node-katex`) | **30.50x**（[同目标 Rust 61 行规范化等价语料 2.70x](#texmath)） | 5.17 MiB | 80.89 MiB |
| `texmath` | v0.3.4 500 行 × 20 → MathML（Wasm32，Linux x86_64） | 10,000 ops | **137.99 ms** | 707.59 ms (`node-katex`) | **5.13x**（[同目标 Rust 61 行规范化等价语料 1.88x](#texmath)） | 66.47 MiB | 80.89 MiB |
| `mermaid` | 对抗布局 `subgraphs 300` / `dense 40` / `wide 2000` / `scc 200` | — | — | `mermaid` 12.3.0 + `dagre` | **217.2x / 110.1x / 87.3x / 82.3x** | — | — |
| `mermaid` | 稳态 Parse + canonical JSON（`--iters 50`，v0.1.0 记录） | 1.12 MB | 45.997 ms | 13,376.880 ms (`node-mermaid`) | **290.82x** | 2.72 MiB | 252.36 MiB |
| `mermaid` | v0.4.0 性能波：57 条 merman 官方 fixture（15 类图）端到端 parse + layout + SVG，稳态 20 × 语料（Linux x86_64，单核绑定） | 1.87 MB | **118.785 ms** | 1,004.426 ms (`merman-rs` 0.12.3) | **8.46x** | 5.04 MiB | 28.81 MiB |
| `mermaid` | v0.4.0 同上，冷启动 1 × 语料（含进程启动） | 93,550 B | **10.492 ms** | 58.963 ms (`merman-rs` 0.12.3) | **5.62x** | 4.93 MiB | 28.92 MiB |
| `time` | W1 RFC 3339 parse + 偏移 + format（typed `parse_rfc3339_slice`） | 200,000 timestamps | 53.546 ms | 43.817 ms (`rust_jiff`) | 0.82x | 13.70 MiB | 7.83 MiB |
| `time` | W1 同上（raw `parse_rfc3339_slice_raw`） | 200,000 timestamps | 42.316 ms | 43.817 ms (`rust_jiff`) | **1.04x** | 13.70 MiB | 7.83 MiB |
| `time` | W2 Civil 日历（typed `Date`） | 2,000,000 ops | 90.471 ms | 45.257 ms (`rust_jiff`) | 0.50x | 1.69 MiB | 1.75 MiB |
| `time` | W2 同上（packed） | 2,000,000 ops | 65.160 ms | 45.257 ms (`rust_jiff`) | 0.69x | 1.69 MiB | 1.75 MiB |
| `toml` | v0.2.1 150.5 KB 配置稳态解析 × 50（Linux x86_64） | 7,526,500 B | **74.700 ms** | 112.117 ms (`rust_toml` 1.2.2) / 596.625 ms (`go_burntsushi`) | **1.50x**（vs Go **7.99x**） | **3.09 MiB** | 5.47 / 11.78 MiB |
| `yaml` | K8s / CI / OpenAPI 多文档 parse + canonical JSON | 3,002,682 B | 58.561 ms | 74.506 ms (`rust_yaml_rust2`) | **1.27x** | 33.91 MiB | 39.33 MiB |
| `yaml` | 对抗：`wide_map`（101k 键） | — | 73.8 ms | 107.3 ms (`rust_yaml_rust2`) | **1.45x** | — | — |
| `diff` | Histogram + indent slider + unified diff（10,029 行 × 50） | 32.4 MB | 40.770 ms | 27.525 ms (`rust-imara-diff`) | 0.68x | — | — |
| `diff` | Myers + indent slider + unified diff（10,029 行 × 30） | 19.4 MB | 95.474 ms | 83.445 ms (`rust-imara-diff`) | 0.87x | — | — |
| `diff` | `helix_syntax.rs` Histogram + unified diff（2,200 行 × 200） | 32.2 MB | 26.469 ms | 23.935 ms (`rust-imara-diff`) | 0.90x | 2.31 MiB | 2.39 MiB |
| `diff` | 对抗：`hashflood`（v0.1.0 2,458.9 ms，提速 226×） | 1.44 MB | 10.870 ms | 10.629 ms (`rust-imara-diff`) | 0.98x | — | — |
| `diff` | 对抗：`edge_fallback`（v0.1.0 71.9 ms） | 200k 行 | 37.615 ms | 45.222 ms (`rust-imara-diff`) | **1.20x** | 19.11 MiB | 21.16 MiB |
| `cbor` | 确定性批量编码（WebAuthn/COSE + Telemetry） | 50,000 ops | 72.339 ms | 121.174 ms (`go_fxamacker`) | **1.68x** | 1.80 MiB | 12.20 MiB |
| `cbor` | 批量解码 + 树遍历 | 23,508,920 B | 80.204 ms | 148.137 ms (`go_fxamacker`) | **1.85x** | 9.55 MiB | 17.56 MiB |
| `crdt` | v0.2.1 `text_w1`（`text 20000×3`，Linux x86_64 五方同机） | — | 117.7 ms | 2963.8 ms (`rust_yrs`) · **95.9 ms** (`rust_y_octo`) · 571.1 ms (`node_y_octo_wasm`) · 1622.2 ms (`node_yjs`) | **25.17x** / 0.81x / **4.85x** / **13.78x** | 7.25 MiB | 5.79 / 5.30 MiB (`yrs` / `y-octo`) |
| `crdt` | v0.2.1 `append_200k`（Linux x86_64 五方同机） | 200,000 ops | **21.9 ms** | 66.7 ms (`rust_yrs`) · 91.9 ms (`rust_y_octo`) · 33933.6 ms (`node_y_octo_wasm`) · 907.0 ms (`node_yjs`) | **3.05x** / **4.20x** / **1552.45x** / **41.50x** | 4.11 MiB | 2.92 / 3.07 MiB (`yrs` / `y-octo`) |
| `crdt` | v0.2.1 `tombstone_50k`（Linux x86_64 五方同机） | 50,000 ops | **208.0 ms** | 14296.3 ms (`rust_yrs`) · 840.0 ms (`rust_y_octo`) · 4403.7 ms (`node_y_octo_wasm`) · 2935.8 ms (`node_yjs`) | **68.73x** / **4.04x** / **21.17x** / **14.11x** | 20.98 MiB | 13.88 / 11.96 MiB (`yrs` / `y-octo`) |
| `crdt` | v0.2.1 `trace_automerge`（Linux x86_64 五方同机） | 259,778 edits | **261.8 ms** | 6172.6 ms (`rust_yrs`) · 284.4 ms (`rust_y_octo`) · 1931.1 ms (`node_y_octo_wasm`) · 5666.4 ms (`node_yjs`) | **23.58x** / **1.09x** / **7.38x** / **21.65x** | 44.03 MiB | 18.53 / 18.64 MiB (`yrs` / `y-octo`) |
| `crdt` | v0.2.1 `remote_apply`（×20，Linux x86_64 五方同机） | — | 110.9 ms | **85.0 ms** (`rust_yrs`) · 127.6 ms (`rust_y_octo`) · 237.6 ms (`node_y_octo_wasm`) · 664.8 ms (`node_yjs`) | 0.77x / **1.15x** / **2.14x** / **5.99x** | 7.08 MiB | 6.16 / 7.51 MiB (`yrs` / `y-octo`) |
| `highlight` | HTML 端到端：corpus × 20 | 756 KB | 23.08 ms | — (`prismjs`) | **6.67x** | 2.52 MiB | — |
| `highlight` | HTML 端到端：1 MiB minified JS | 1 MiB | 48.33 ms | — (`prismjs`) | **15.55x** | 33.42 MiB | — |
| `glob` | 50,000 路径 × 80 条 `GlobSet` 规则 × 20（`matches_into`） | 1,000,000 calls | 116.529 ms | 243.484 ms (`rust_globset`) | **2.09x** | 7.27 MiB | 5.89 MiB |
| `glob` | 对抗：`complex_rules_5000` 编译（v0.1.0 21.9 s） | 5,000 rules | 24.8 ms | 55.0 ms (`rust_globset`) | **2.22x** | 52.5 MiB | 58.9 MiB |
| `websocket` | v0.3.0 大帧 `big_64k` 64 KiB × 16,384（Linux x86_64） | 1.07 GB | 3,484.93 MB/s · `next_into` 3,703.29 MB/s | 3,926.91 MB/s (`tungstenite`) | 0.89x · `next_into` 0.94x | 129.88 MiB | 130.12 MiB |
| `websocket` | v0.3.0 大帧 `big_1m` 1 MiB × 1,024（Linux x86_64） | 1.07 GB | 2,969.47 MB/s · `next_into` 3,366.06 MB/s | 981.73 MB/s (`tungstenite`) | **3.02x** · `next_into` **3.43x** | 131.70 MiB | 132.25 MiB |
| `websocket` | v0.3.0 大帧 `big_16m` 16 MiB × 64（Linux x86_64） | 1.07 GB | 2,268.25 MB/s · `next_into` 2,751.13 MB/s | 36.46 MB/s (`tungstenite`) | **62.22x** · `next_into` **75.46x** | 161.73 MiB | 162.25 MiB |
| `websocket` | v0.3.0 UTF-8 文本 `text_1m` 1 MiB × 1,024（Linux x86_64） | 1.07 GB | 738.66 MB/s · `next_into` 783.43 MB/s | 449.19 MB/s (`tungstenite`) | **1.64x** · `next_into` **1.74x** | 132.70 MiB | 132.25 MiB |
| `websocket` | v0.3.0 `big_1m_c4k` 1 MiB，4 KiB 读（Linux x86_64） | 536.9 MB | 2,037.27 MB/s · `next_into` 2,173.66 MB/s | 78.56 MB/s (`tungstenite`) | **25.93x** · `next_into` **27.67x** | 131.67 MiB | 132.12 MiB |
| `websocket` | v0.3.0 分片风暴 `frag_storm` 1,000 × 10,000 × 10 B（Linux x86_64） | 160.0 MB | 666.84 MB/s · `next_into` 649.32 MB/s | 250.11 MB/s (`tungstenite`) | **2.67x** · `next_into` **2.60x** | 17.38 MiB | 17.50 MiB |
| `websocket` | v0.3.0 小帧 `tiny_1m` 5M × 16 B（Linux x86_64） | 110.0 MB | 239.60 MB/s · `next_into` 381.52 MB/s | 312.74 MB/s (`tungstenite`) | 0.77x · `next_into` **1.22x** | 22.62 MiB | 23.00 MiB |
| `websocket` | v0.3.0 `drip_20k` 1 字节读（Linux x86_64） | 2.2 MB | 6.85 MB/s · `next_into` 6.46 MB/s | 0.75 MB/s (`tungstenite`) | **9.16x** · `next_into` **8.64x** | 2.00 MiB | 2.50 MiB |
| `websocket` | v0.3.0 50,000 帧混合（`bench/run_bench.sh`，Linux x86_64） | 50.88 MB | 127.6 ms (398.90 MB/s) | 121.8 ms (`tungstenite`) / 321.4 ms (`go_coder_ws`) | 0.96x (vs Rust) · **2.52x** (vs Go) | 1.88 MiB | 2.12 MiB / 11.04 MiB |
| `tar` | v0.1.1 混合 USTAR/PAX/GNU 全量读 + 全负载 FNV-1a（40,000 entries，Linux x86_64） | 122.9 MB | **147.022 ms** | 224.529 ms (`go_tar`) / 154.323 ms (`rust_tar`) | **1.53x** (vs Go) · **1.05x** (vs Rust) | 13.56 MiB | 21.88 / 7.79 MiB |
| `tar` | v0.1.1 混合 USTAR/PAX/GNU 写（40,000 entries，Linux x86_64） | 122.9 MB | 111.906 ms | 228.338 ms (`go_tar`) / **61.106 ms** (`rust_tar`) | **2.04x** (vs Go) · 0.55x (vs Rust) | 32.09 MiB | 40.19 / 18.00 MiB |
| `tar` | v0.1.1 对抗：写 64 MiB 单文件 ×10（Linux x86_64） | — | 1480.2 ms | **824.8 ms** (`go_tar`) / 1334.2 ms (`rust_tar`) | 0.56x (vs Go) · 0.90x (vs Rust) | **130.0 MiB** | 325.4 / 130.0 MiB |
| `semver` | `Version::parse` + 全排序 + `to_string` | 400,000 ops | 177.238 ms | 67.990 ms (`rust_semver`) | 0.38x | 4.55 MiB | 4.59 MiB |
| `semver` | `VersionReq::matches` 矩阵 | 5,000,000 matches | 102.161 ms | 27.603 ms (`rust_semver`) | 0.27x | 3.91 MiB | 3.31 MiB |
| `semver` | 32-comparator `VersionReq` parse + matches + `to_string` | 60,000 ops | 129.408 ms | 137.344 ms (`rust_semver`) | **1.06x** | 15.97 MiB | 16.53 MiB |
| `semver` | 脏输入拒收 | 1,000,000 ops | 79.490 ms | 107.903 ms (`rust_semver`) | **1.36x** | 8.92 MiB | 8.50 MiB |
| `uuid` | UUID 批量 parse + 128-bit 排序 + format（raw / typed `encode_hyphenated`） | 18.58 MB | 58.609 / 81.613 ms | 42.648 ms (`rust_uuid`) | 0.73x / 0.52x | 37.17 MiB | 27.20 MiB |
| `uuid` | UUID v5 + v7 生成 + format（raw / typed `encode_hyphenated`） | 200,000 pairs | 51.575 / 54.142 ms | 34.020 ms (`rust_uuid`) | 0.66x / 0.63x | 1.72 MiB | 1.81 MiB |
| `uuid` | ULID 批量 parse + 排序 + format（raw / typed `encode_bytes`） | 13.50 MB | 51.307 / 68.050 ms | 35.727 ms (`rust_ulid`) | 0.70x / 0.53x | 29.33 / 27.48 MiB | 22.38 MiB |
| `url` | v0.1.2 混合 URL 批量 parse + join + serialize（Linux x86_64） | 14,278,136 B | 161.412 ms (88.46 MB/s) | **145.522 ms** (`rust_url`) | 0.90x | — | — |
| `url` | v0.1.2 `URLSearchParams` parse + mutate + sort + serialize（Linux x86_64） | 16,996,736 B | 379.602 ms (44.78 MB/s) | **325.113 ms** (`rust_url`) | 0.86x | — | — |
| `url` | v0.1.2 对抗：`adv_join`（净库时间，Linux x86_64） | 200,000 cases | 92.1 ms | **83.5 ms** (`rust_url`) | 0.91x | — | — |
| `http1` | v0.2.0 HTTP/1.1 请求解析（200,000 条混合请求，Linux x86_64） | 68.12 MB | 329.4 ms · span 234.7 ms | 853.6 ms (`go_net_http`) / 160.8 ms (`rust_httparse`) | **2.59x**（vs Go）/ 0.49x · span 0.69x（vs Rust） | 17.88 MiB | 39.75 MiB / 18.25 MiB |
| `http1` | v0.2.0 响应 + chunked 解码（100,000 条 chunked 响应，Linux x86_64） | 40.77 MB | 277.5 ms · span 202.5 ms | 543.8 ms (`go_net_http`) / 149.8 ms (`rust_httparse`) | **1.96x**（vs Go）/ 0.54x · span 0.74x（vs Rust） | 11.50 MiB | 27.00 MiB / 11.75 MiB |
| `http1` | v0.2.0 WHATWG SSE 流式解码（400,000 个 LLM token 事件，4 KiB 分块，Linux x86_64） | 44.21 MB | 359.3 ms | 287.7 ms (`rust_sse`) / 323.9 ms (`go_sse`) | 0.80x（vs Rust）/ 0.90x（vs Go） | 44.38 MiB | 23.00 MiB / 48.25 MiB |
| `jwt` | 签发 50,000 个 JWT（25,000 HS256 + 25,000 HS512；Pion 纯软件标量 SHA-2 vs 参考实现 ARMv8 硬件 SHA-2 指令） | 50,000 ops | 150.028 ms | 58.353 ms (`rust_jsonwebtoken`) / 101.761 ms (`go_golang_jwt`) | 0.39x（vs Rust） | **1.95 MiB** | 2.28 / 18.19 MiB |
| `jwt` | 验签 50,000 个 JWT（含 `exp` / `nbf` / `iss` / `aud` 校验，同上纯软件 SHA-2） | 50,000 ops | 182.783 ms | 62.162 ms (`rust_jsonwebtoken`) / 107.808 ms (`go_golang_jwt`) | 0.34x（vs Rust） | 28.16 MiB | 15.42 / 42.44 MiB |
| `xml` | v0.1.1 DOM 解析 + 全树遍历（indexed 访问器，Linux x86_64） | 6.45 MB | 42.621 ms (151.33 MB/s) | **31.583 ms** (`rust_roxmltree`) | 0.74x | — | — |
| `xml` | v0.1.1 DOM 解析 + 全树遍历（公开 `Node` API，Linux x86_64） | 6.45 MB | 105.980 ms (60.86 MB/s) | **43.880 ms** (`rust_roxmltree`) | 0.41x | — | — |
| `xml` | v0.1.1 流式拉取解析（含 Namespaces 1.0，Linux x86_64） | 6.45 MB | 27.440 ms (235.06 MB/s) | **13.530 ms** (`rust_quick_xml`) | 0.49x | — | — |
| `xml` | v0.1.1 结构化序列化（Linux x86_64） | 3.59 MB | 38.709 ms (92.68 MB/s) | **33.202 ms** (`rust_quick_xml`) | 0.86x | — | — |
| `xml` | v0.1.1 对抗：2,000 层作用域、叶子使用最外层前缀（DOM；对抗 11 项中 Pion 领先 5 项，Linux x86_64） | — | **3.33 ms** | 2,043.08 ms (Rust) | **614.05x** | — | — |
| `xml` | v0.1.1 对抗：100k 兄弟元素（DOM，对抗 11 项中最慢项，Linux x86_64） | — | 18.35 ms | **9.00 ms** (Rust) | 0.49x | — | — |
| `csv` | v0.1.1 读：200k 行混合 CSV × 2（`from_string`，Linux x86_64） | 30,910,952 B | 95.742 ms | 105.718 ms (`go_csv`) / **71.969 ms** (`rust_csv` `StringRecord`) | **1.10x**（vs Go） | 31.31 MiB | 34.26 / 16.70 MiB |
| `csv` | v0.1.1 写：200k 结构化记录 × 2（Linux x86_64） | 29,001,498 B | 83.718 ms | 126.341 ms (`go_csv`) / **70.046 ms** (`rust_csv`) | **1.51x**（vs Go；vs Rust 0.84x） | 31.76 MiB | 39.81 / 18.39 MiB |
| `csv` | v0.1.1 `mixed_1m.csv`，`from_string` vs Rust `ByteRecord`（同口径：均不逐记录校验 UTF-8，Linux x86_64） | 77 MB | 296.6 ms | **149.1 ms** (`rust_byte`) | 1.99x slower | 149.4 MiB | 75.8 MiB |
| `csv` | v0.1.1 `mixed_1m.csv`，`from_bytes` vs Rust `StringRecord`（同口径：均严格校验 UTF-8，Linux x86_64） | 77 MB | 294.0 ms | **162.2 ms** (`rust_str`) | 1.81x slower | 149.3 MiB | — |
| `csv` | v0.1.1 `trim_comment.csv`（`Trim::All` + `#`，Linux x86_64） | 64 MB | 210.7 ms | **202.5 ms** (`rust_byte`) / 276.8 ms (`rust_str`) | 1.04x slower（vs `ByteRecord`）/ **1.31x faster**（vs `StringRecord`） | 124.1 MiB | 63.1 MiB |
| `csv` | v0.1.1 `narrow.csv` `read_all`（2M × 10 字段，Linux x86_64） | 40 MB | **523.1 ms** | 579.8 ms (`rust_byte`) / 788.9 ms (`go_csv`) | **1.11x**（vs `ByteRecord`）/ **1.51x**（vs Go） | **471.2 MiB** | 574.6 / 510.5 MiB |
| `regex` | `find_iter` 混合日志多模式搜索（20,000 行 × 10） | 26.89 MB | 43.756 ms | 18.969 ms (`rust_regex`) / 709.004 ms (`go_regexp`) | 0.43x（vs Rust）/ **16.2x**（vs Go） | 7.42 MiB | 5.61 / 16.52 MiB |
| `regex` | `captures_iter` 结构化日志捕获（20,000 行 × 6 组 × 5） | 13.45 MB | 113.792 ms | 56.727 ms (`rust_regex`) / 383.411 ms (`go_regexp`) | 0.50x（vs Rust）/ **3.4x**（vs Go） | 7.42 MiB | 6.38 / 17.66 MiB |
| `regex` | `RegexSet` 16 规则并行匹配 | 100,000 ops | 55.119 ms | 35.282 ms (`rust_regex`) / 111.581 ms (`go_regexp`) | 0.64x（vs Rust）/ **2.0x**（vs Go） | 9.31 MiB | 6.55 / 11.30 MiB |
| `regex` | ReDoS 线性时间（`a?^40 a^40` + 4,000 字节病态输入） | 250 ops | 11.109 ms | 9.788 ms (`rust_regex`) / 26.023 ms (`go_regexp`) | 0.88x（vs Rust）/ **2.3x**（vs Go） | 2.73 MiB | 3.28 / 5.50 MiB |
| `regex` | 对抗：带 Unicode `\b` 的捕获 `\b(\w+)@?(\d*)\b`（2.8 MB） | 2.8 MB | 916.5 ms | 102.0 ms (Rust) | 8.99x slower | 7.0 MiB | 6.0 MiB |
| `regex` | 对抗：尾锚定 `(?s).*1[01]{12}$`（DFA 抖动） | — | 114.6 ms | 6.7 ms (Rust) | 17.10x slower | 12.0 MiB | 4.1 MiB |
| `flate` | v0.1.1 gzip 解压 `big16`（16 MiB 混合语料；吞吐 MB/s，Linux x86_64） | 16 MiB | 158.0 MB/s | 338.9 MB/s (`miniz_oxide`) / 92.7 MB/s (Go) | 0.47x（vs `miniz`）/ **1.70x**（vs Go） | — | — |
| `flate` | v0.1.1 gzip 解压 `entropy`（4 MiB 随机，Linux x86_64） | 4 MiB | 249.0 MB/s | 1128.6 MB/s (`miniz_oxide`) / 196.9 MB/s (Go) | 0.22x / **1.26x** | — | — |
| `flate` | v0.1.1 压缩 L6 `big16`（Linux x86_64） | 16 MiB | 23.3 MB/s | 22.2 MB/s (`miniz_oxide`) / 19.8 MB/s (Go) | **1.05x** / **1.18x** | — | — |
| `flate` | v0.1.1 压缩 L9 `entropy`（Linux x86_64） | 4 MiB | 91.1 MB/s | 18.1 MB/s (`miniz_oxide`) / 13.8 MB/s (Go) | **5.03x** / **6.59x** | — | — |
| `flate` | v0.1.1 CRC-32 + Adler-32（6 种语料，Linux x86_64） | — | 251–610 MB/s | 1116–3353 MB/s (`miniz_oxide`) / 389–1213 MB/s (Go) | 0.18–0.34x / 0.50–0.85x | — | — |
| `flate` | v0.1.0 对抗：`bomb_1GiB.gz`（limit = 256 MiB，Darwin arm64，本轮未复测） | — | 0.16 s | 0.04 s (`miniz_oxide`) / 0.12 s (Go) | — | 394.1 MiB | 293.1 / 580.2 MiB |
| `decimal` | v0.1.1 混合十进制解析 + 格式化（Linux x86_64） | 6.56 MB（500,000 ops） | 48.443 ms (135.34 MB/s) | 48.291 ms (`rust_decimal`) | 1.00x | — | — |
| `decimal` | v0.1.1 账单算术流（`checked_mul` / `add` / `sub` / `div` / `round_dp(2)`，Linux x86_64） | 2,000,000 ops | 88.965 ms | **49.783 ms** (`rust_decimal`) | 0.56x | — | — |
| `decimal` | v0.1.1 排序 + 聚合 + 银行家舍入（Linux x86_64） | 500,000 ops | 74.391 ms | **56.180 ms** (`rust_decimal`) | 0.76x | — | — |
| `decimal` | v0.1.0 对抗：A1 McIlroy 快排杀手（红队修复前 2,872.7 ms；Darwin arm64，本轮未复测） | 50,000 | 15.732 ms | 11.951 ms (`rust_decimal`) | 0.76x | 6.70 MiB | 3.14 MiB |
| `decimal` | v0.1.0 对抗：A4 `checked_div`（32 / 64 / 96-bit 除数；Darwin arm64，本轮未复测） | 2,000,000 | 213.339 ms | 97.042 ms (`rust_decimal`) | 0.45x | **1.75 MiB** | 1.84 MiB |
| `template` | v0.1.1 HTML 页面 SSR（10,000 次渲染，Linux x86_64） | 23.77 MB 输出 | **614.150 ms** (38.70 MB/s) | 815.957 ms (`rust_minijinja`) | **1.33x** | — | — |
| `template` | v0.1.1 AI Agent Prompt 渲染（20,000 次，Linux x86_64） | 9.14 MB 输出 | **186.259 ms** (49.07 MB/s) | 236.070 ms (`rust_minijinja`) | **1.27x** | — | — |
| `template` | v0.1.1 编译 + 渲染端到端（2,000 次，Linux x86_64） | 938 KB 输出 | 145.638 ms | **96.024 ms** (`rust_minijinja`) | 0.66x | — | — |
| `template` | v0.1.1 对抗：`bench_attr_lookup_100k`（Linux x86_64） | — | **56.37 ms** | 110.08 ms (`rust_minijinja`) | **1.95x** | — | — |
| `template` | v0.1.1 对抗：`bench_set_concat_20k`（Linux x86_64） | — | **26.00 ms** | 27.08 ms (`rust_minijinja`) | **1.04x** | — | — |
| `cron` | W1 解析 100 条生产 cron 表达式 × 1,000 | 100,000 ops | 23.914 ms | 152.088 ms (`rust_croner`) / 50.801 ms (`go_robfig`) | **6.36x**（vs Rust）/ **2.12x**（vs Go） | 1.75 MiB | 5.66 / 12.28 MiB |
| `cron` | W2 `next_after` 步进（100 表达式 × 20 × 50） | 100,000 ops | 15.311 ms | 78.508 ms (`rust_croner`) / 141.102 ms (`go_robfig`) | **5.13x** / **9.22x** | 1.77 MiB | 5.67 / 4.55 MiB |
| `cron` | W3 稀疏 / 罕见日期步进 | 10,000 ops | 8.095 ms | 28.057 ms (`rust_croner`) / 34.111 ms (`go_robfig`) | **3.47x** / **4.21x** | 1.75 MiB | 5.48 / 4.41 MiB |
| `cron` | W4 13 号星期五（`dom_and_dow = true`） | 10,000 ops | 8.962 ms | 62.558 ms (`rust_croner`) | **6.98x** | 1.75 MiB | 5.45 MiB |
| `cron` | 对抗：A4 不可能日期 + 157 项年份列表 | 2,000 searches | 9,624.88 ns/op | 346,684.19 ns/op (Java Quartz 2.3.2) | **36.02x** | — | — |
| `cron` | 对抗：A6 长显式列表（至 2 KB） | 60,000 parses | 5,350.61 ns/op | 21,389.53 ns/op (`croner`) / 15,941.90 ns/op (`robfig`) | **2.98x**（vs 最佳上游） | — | — |
| `msgpack` | W1 嵌套 RPC / 遥测解码（80,000 条） | 13,655,320 B | 71.684 ms | 108.612 ms (`rust_rmpv`) / 118.004 ms (`go_vmihailenco`) | **1.52x**（vs Rust）/ **1.65x**（vs Go） | 7.66 MiB | 6.62 / 15.77 MiB |
| `msgpack` | W2 嵌套 RPC / 遥测编码（50,000 条） | 50,000 ops | 36.296 ms | 37.416 ms (`rust_rmpv`) / 47.108 ms (`go_vmihailenco`) | **1.03x** / **1.30x** | **1.78 MiB** | 1.98 / 11.25 MiB |
| `msgpack` | W3 大 `bin` + `str` + `array` 解码（~64 MiB） | 64,811,276 B | 29.840 ms | 25.849 ms (`rust_rmpv`) / 24.195 ms (`go_vmihailenco`) | 0.87x / 0.81x | **37.64 MiB** | 40.06 / 67.84 MiB |
| `msgpack` | 对抗：W1 解码 vs Go 类型化 struct | 80,000 | 69.9 ms | 61.9 ms (Go struct) | 0.89x（Go 1.13×） | — | — |
| `msgpack` | 对抗：W2 编码 vs Go 类型化 struct | 50,000 | 39.4 ms | 27.8 ms (Go struct) | 0.71x（Go 1.42×） | — | — |
| `msgpack` | 对抗：HashDoS 262,144 构造 uint64 键（`reject_duplicate_keys`） | — | 30 ms | 57 ms (Rust HashSet) / 55 ms (Go map) | **1.90x** / **1.83x** | — | — |
| `json5` | v0.1.1 W1 大型带注释 JSON5 配置解析（60 × 95.6 KB，Linux x86_64） | 5,738,040 B | **38.609 ms** | 64.597 ms (`rust_json5`) / 1164.048 ms (`node_json5`) | **1.67x**（vs Rust；空闲主机复测 1.46x，见上文「独立复测」）/ **30.15x**（vs Node） | — | — |
| `json5` | v0.1.1 W2 JSON5 → 标准 JSON 序列化往返（40 × 95.6 KB，Linux x86_64） | 3,825,360 B | **35.453 ms** | 68.368 ms (`rust_json5`) / 598.025 ms (`node_json5`) | **1.93x**（空闲主机复测 1.24x）/ **16.87x** | — | — |
| `json5` | v0.1.1 W3 RFC 6902 Patch + RFC 6901 Pointer（Linux x86_64） | 100,000 ops | 199.447 ms | **141.525 ms** (`rust_json_patch`) / 541.325 ms (`node_fast_json_patch`) | 0.71x（空闲主机复测 1.15x）/ **2.71x** | — | — |
| `json5` | v0.1.1 对抗：A4 `diff()` 50k 键对象（Linux x86_64；红队修复前 16,594 ms） | — | 250.5 ms | **123.3 ms** (Rust) / 427.2 ms (Node) | 0.49x | — | — |
| `json5` | v0.1.1 对抗：A6 50k 键 `Array` 对象上 50k 次 `pointer_get`（O(k) 线性扫描，Linux x86_64） | — | 29,013.7 ms | **95.0 ms** (Rust) / 387.2 ms (Node) | 0.003x（重复查找应改用 `ObjectIndex`） | — | — |
| `html` | Bench 1 HTML5 文档解析 + 文本 / 链接抽取（20 轮） | 1,377,460 B | 31.347 ms | 35.603 ms (`rust_scraper`) / 24.969 ms (`go_net_html`) | **1.14x**（vs Rust）/ 0.80x（vs Go） | **2.91 MiB** | 3.58 / 11.48 MiB |
| `html` | Bench 2 大 DOM CSS 选择器查询（250 次） | 250 queries | 18.284 ms | 16.559 ms (`rust_scraper`) | 0.91x | **3.09 MiB** | 3.56 MiB |
| `html` | Bench 3 HTML XSS 清洗（20 轮） | 2,451,400 B | 51.752 ms | 70.666 ms (`rust_ammonia`) | **1.37x** | **3.44 MiB** | 4.78 MiB |
| `html` | 对抗：全部 2,125 个 WHATWG `;` 实体 × 40 | — | 22.9 ms | 103.7 ms (`html5ever`) | **4.53x** | — | — |
| `html` | 对抗：`div.a div.b em`（30k 节点） | — | 17.1 ms | 13.9 ms (`scraper`) | 0.81x | — | — |
| `cli` | W1 复杂 CLI（30 选项 + 5 级子命令）× 50,000 次解析 | 50,000 ops | 163.891 ms | 841.633 ms (`rust_clap`) / 201.497 ms (`go_pflag`) | **5.14x**（vs Rust）/ **1.23x**（vs Go） | **2.20 MiB** | 3.25 MiB / 12.62 MiB |
| `cli` | W2 100k 参数批量（短标志聚合 + 重复 Append + `--`） | 100,000 args | 8.896 ms | 30.847 ms (`rust_clap`) / 9.707 ms (`go_pflag`) | **3.47x** / **1.09x** | **5.47 MiB** | 45.89 MiB / 10.45 MiB |
| `cli` | W3 拼写建议 + 帮助渲染 | 20,000 ops | 51.241 ms | 303.399 ms (`rust_clap`) | **5.92x** | **2.16 MiB** | 3.41 MiB |
| `cli` | 对抗：W1 冷启动（构建 + 解析 × 50k） | — | 706.580 ms | 1727.509 ms (`rust_clap`) | **2.44x** | — | — |
| `cli` | `v0.2.0` 同机对 `v0.1.0`（W1 / W2 / W3 / 冷启动中位数） | — | 174.200 / 10.747 / 53.583 / 738.034 ms | 168.594 / 10.159 / 53.443 / 704.664 ms (`cli 0.1.0`) | 墙钟 +3.3% / +5.8% / +0.3% / +4.7%；指令数 +3.7% / +3.2% / +0.2% / +6.9%（见包 README） | — | — |
| `cli` | `v0.2.1` 同机对 `v0.2.0`（W1 / W2 / W3 / 冷启动中位数） | — | 301.254 / 15.401 / 66.592 / 978.381 ms | 288.610 / 15.354 / 69.506 / 1015.631 ms (`cli 0.2.0`) | 指令数 +5.8% / +0.5% / −11.2% / −5.8%；墙钟在高负载共享机上测得，波动 ±20%（以体积换速度：最小程序 `cli` 代码 88,872 → 46,552 B，见包 README） | — | — |
| `cli` | 对抗：16k 链式 `.arg()` | — | 8.410 ms | 9.081 ms (`rust_clap`) | **1.08x** | — | — |
| `cli` | 对抗：4 KB 名称拼写建议 | — | 9.962 ms | 167.776 ms (`rust_clap`) | **16.84x** | — | — |
| `cli_lex` | 逐个切分 20,000 条命令行 × 20（选项取值、短选项簇、`--`、`=`） | 400,000 lines | 202.643 ms | 277.531 ms (`rust_lexopt` 0.3.2) | **1.37x** | 17.02 MiB | 9.75 MiB |
| `argp` | 解析 20,000 条命令行 × 20（每次迭代都现建声明再解析一行，即一个程序一次运行做的事；Go 每行新建 `FlagSet`、pico-args 每行新建 `Arguments`。声明：`--name`、`--count` Int、`--verbose`、可重复 `--tag`、位置参数；约 1/8 为用法错误） | 400,000 lines | 470.563 ms | **208.899 ms** (`rust_pico_args` 0.5.0) | 0.44x（对 Go `flag` 1,031.938 ms 为 2.19x） | 12.29 MiB | 12.00 MiB |
| `sql` | W1 复杂生产 PostgreSQL 解析（10 条 × 2,000） | 4,828,000 B（20,000 ops） | 136.493 ms | 1190.852 ms (`rust_sqlparser`) | **8.72x**（macOS，含系统分配器；Linux 空闲主机 3.52x，见上文「独立复测」） | **2.56 MiB** | 3.33 MiB |
| `sql` | W2 大 SQL 脚本分词（10 × 969.6 KB） | 9,696,000 B | 100.063 ms | 794.741 ms (`rust_sqlparser`) | **7.94x**（macOS，含系统分配器；Linux 空闲主机 2.98x） | **23.47 MiB** | 38.66 MiB |
| `sql` | W3 解析 → `to_sql()` → 重解析 + 结构化 `stmt_eq` 往返 | 2,414,000 B（10,000 ops） | 161.034 ms | 1172.362 ms (`rust_sqlparser`) | **7.28x**（macOS，含系统分配器；Linux 空闲主机 3.35x） | **2.81 MiB** | 3.61 MiB |
| `sql` | 对照：W1 / W3 对 `mimalloc` 链接的同版本 `sqlparser`（`audit/rust --features mimalloc`） | — | — | — | 约 2.6x | — | — |
| `graph` | v0.1.1 W1 Dijkstra（50,000 节点 / 250,000 边 × 3，Linux x86_64） | 750k 次松弛 | **49.432 ms** (`pion_csr`) / **64.228 ms** (`pion_digraph`) | 88.427 ms (`rust_petgraph`) | **1.79x** / **1.38x** | 13.03 / 11.28 MiB | 11.28 MiB |
| `graph` | v0.1.1 W2 Tarjan SCC + 拓扑排序（100,000 节点 / 400,000 边 × 2，Linux x86_64） | 800k 边 | 111.820 ms (`pion_digraph`) / 148.297 ms (`pion_csr`) | **68.248 ms** (`rust_petgraph`) | 0.61x / 0.46x | **33.56** / 38.49 MiB | 33.67 MiB |
| `graph` | v0.1.1 W3 Kruskal MST（50,000 节点 / 200,000 无向边，Linux x86_64） | 200k 边 | **26.644 ms** | 54.394 ms (`rust_petgraph`) | **2.04x** | 13.06 MiB | 11.96 MiB |
| `graph` | v0.1.1 W4 CFG 支配树（20,000 节点 / 60,000 边 × 5，Linux x86_64） | 300k 次边检查 | **18.251 ms** (`pion_csr`) / **26.801 ms** (`pion_digraph`) | 80.872 ms (`rust_petgraph`) | **4.43x** / **3.02x** | 11.28 / 11.28 MiB | 11.28 MiB |
| `graph` | v0.1.1 对抗：A2 Dinic 最大流（200 层 × 10，Linux x86_64） | — | **6.6 ms** | 10.8 ms (`petgraph`) | **1.64x** | — | — |
| `graph` | v0.1.1 对抗：A9 Floyd-Warshall（300 节点稠密图，Linux x86_64） | — | **19.7 ms** | 26.5 ms (`petgraph`) | **1.35x** | — | — |
| `graph` | v0.1.1 对抗：A10 传递规约（20k 链，Linux x86_64） | — | **6.6 ms** | 942.2 ms (`petgraph`) | **143.19x** | — | — |
| `graph` | v0.1.1 对抗：A10b 传递规约（100k 出星，Linux x86_64） | — | 24.3 ms | **15.0 ms** (`petgraph`) | 0.62x | — | — |
| `graph` | v0.1.1 对抗：A11 随机图支配树（50k / 200k，Linux x86_64） | — | **66.2 ms** | 119.5 ms (`petgraph`) | **1.81x** | — | — |
| `css` | v0.1.1 零分配 `count_tokens()` vs `cssparser` token walk（5 语料，Linux x86_64） | 1.34–2.09 MB × 3 | **15.3–23.7 ms** | 31.4–43.0 ms (`cssparser`) | **1.56x–2.05x** | — | — |
| `css` | v0.1.1 全量物化 `tokenize()` vs `cssparser` token walk（5 语料，Linux x86_64） | 1.34–2.09 MB × 3 | 76.4–99.6 ms | **31.4–43.0 ms** (`cssparser`) | 0.33x–0.48x | — | — |
| `css` | v0.1.1 单遍流式 `parse_stylesheet()` vs `cssparser` 自有 AST（5 语料，Linux x86_64） | 1.34–2.09 MB × 3 | **21.4–82.8 ms** | 45.2–125.9 ms (`cssparser`) | **1.14x–2.15x** | 14.0–32.6 MB | 14.0–36.5 MB |
| `css` | v0.1.1 单遍流式 `parse_stylesheet()` vs `lightningcss` 解析（5 语料，Linux x86_64） | 1.34–2.09 MB × 3 | **21.4–82.8 ms** | 188.0–548.1 ms (`lightningcss`) | **2.29x–9.14x** | **14.0–32.6 MB** | 34.5–181.0 MB |
| `css` | v0.1.1 单遍流式 `minify()` vs `lightningcss` 压缩器（5 语料；后者另做类型化属性优化；Linux x86_64） | 1.34–2.09 MB × 3 | **40.4–100.9 ms** | 176.3–610.5 ms (`lightningcss`) | **2.44x–6.39x** | **14.0 MB** | 35.5–182.7 MB |
| `css` | 单遍流式 `parse_stylesheet()` vs Node `css-tree` 解析（5 语料） | 1.34–2.09 MB × 3 | 37.8–91.2 ms | 442.8–1220.2 ms (`css-tree`) | **5.19x–19.86x** | **8.2–41.2 MB** | 164.1–448.6 MB |
| `base64` | v0.1.1 `b64_encode` Base64 编码 4 MiB × 64（中位数，Linux x86_64；min Pion / Rust / Go 2279.9 / 447.4 / 1598.7 ms） | 268,435,456 B | 2597.6 ms | 805.7 ms (Rust) / 1862.2 ms (Go) | 0.31x (vs Rust) · 0.72x (vs Go) | — | — |
| `base64` | v0.1.1 `b64_decode` Base64 严格解码 4 MiB × 64（中位数，Linux x86_64；min Pion / Rust / Go 1134.8 / 570.7 / 1056.8 ms） | 268,435,456 B | 2063.3 ms | 660.4 ms (Rust) / 1610.7 ms (Go) | 0.32x (vs Rust) · 0.78x (vs Go) | — | — |
| `base64` | v0.1.1 `url_encode` Base64URL 编码 4 MiB × 64（中位数，Linux x86_64；min Pion / Rust / Go 988.7 / 293.3 / 1380.0 ms） | 268,435,456 B | 1674.7 ms | 691.2 ms (Rust) / 1665.3 ms (Go) | 0.41x (vs Rust) · 0.99x (vs Go) | — | — |
| `base64` | v0.1.1 `url_decode` Base64URL 严格解码 4 MiB × 64（中位数，Linux x86_64；min Pion / Rust / Go 695.8 / 260.9 / 965.5 ms） | 268,435,456 B | 896.9 ms | 407.2 ms (Rust) / 1010.1 ms (Go) | 0.45x (vs Rust) · **1.13x** (vs Go) | — | — |
| `base64` | v0.1.1 `b32_encode` Base32 编码 4 MiB × 64（中位数，Linux x86_64；min Pion / Rust / Go 898.4 / 340.8 / 1533.3 ms） | 268,435,456 B | 1714.8 ms | 535.6 ms (Rust) / 1798.1 ms (Go) | 0.31x (vs Rust) · **1.05x** (vs Go) | — | — |
| `base64` | v0.1.1 `b32_decode` Base32 严格解码 4 MiB × 64（中位数，Linux x86_64；min Pion / Rust / Go 829.8 / 309.3 / 2488.5 ms） | 268,435,456 B | 972.4 ms | 319.0 ms (Rust) / 3216.1 ms (Go) | 0.33x (vs Rust) · **3.31x** (vs Go) | — | — |
| `base64` | v0.1.1 `hex_encode` Hex 编码 4 MiB × 64（中位数，Linux x86_64；min Pion / Rust / Go 941.3 / 1263.5 / 1233.7 ms） | 268,435,456 B | 2962.2 ms | 4007.5 ms (Rust) / 3164.8 ms (Go) | **1.35x** (vs Rust) · **1.07x** (vs Go) | — | — |
| `base64` | v0.1.1 `hex_decode` Hex 解码 4 MiB × 64（中位数，Linux x86_64；min Pion / Rust / Go 1023.5 / 4275.9 / 876.2 ms） | 268,435,456 B | 1522.6 ms | 5549.8 ms (Rust) / 972.6 ms (Go) | **3.64x** (vs Rust) · 0.64x (vs Go) | — | — |
| `effect` | v0.1.1 W1 有界队列乒乓（cap = 16，Linux x86_64） | 50,000 msgs | 6.038 ms | **4.771 ms** (Go) / 56.569 ms (Node) | 0.79x (vs Go) · **9.37x** (vs Node) | 2.05 MiB | **1.86** / 55.86 MiB (Go / Node) |
| `effect` | v0.1.1 W2 虚拟时钟定时器调度（Pion 为完整结构化纤程，基线为裸最小堆，见明细；Linux x86_64） | 20,000 timers | 35.448 ms | **9.520 ms** (Go) / 63.760 ms (Node) | 0.27x (vs Go) · **1.80x** (vs Node) | 9.91 MiB | **3.36** / 57.27 MiB (Go / Node) |
| `effect` | v0.1.1 W3 结构化扇出汇合（2,500 × 4，Linux x86_64） | 10,000 fibers | **9.449 ms** | 10.673 ms (Go) / 64.142 ms (Node) | **1.13x** (vs Go) · **6.79x** (vs Node) | **1.84 MiB** | 2.49 / 50.10 MiB (Go / Node) |
| `crypto` | SHA-256 流式哈希（v0.8.2，Linux x86_64） | 16 MiB | 133.407 ms (125.76 MB/s) | 55.297 ms (Go `go1.26.0`) | 0.41x | **1.75 MiB** | 3.50 MiB |
| `crypto` | SHA-512 流式哈希 | 16 MiB | 63.312 ms | 21.785 ms (Go) | 0.34x | **1.84 MiB** | 5.05 MiB |
| `crypto` | HMAC-SHA256（v0.8.2，Linux x86_64） | 50,000 × 256 B | 210.038 ms (4,200.77 ns/op) | 118.446 ms (Go `go1.26.0`) | 0.56x | **1.75 MiB** | 9.00 MiB |
| `crypto` | Ed25519 签名 + 验签 | 200 + 200 ops | 60.823 ms | 24.094 ms (Go) | 0.40x | **1.89 MiB** | 5.03 MiB |
| `crypto` | X25519 密钥交换 | 200 次 | 30.242 ms | 28.051 ms (Go) | 0.93x | **1.83 MiB** | 4.95 MiB |
| `crypto` | HKDF-SHA256（v0.8.2，Linux x86_64） | 20,000 × 64 B | 152.592 ms (7,629.59 ns/op) | 99.076 ms (Go `go1.26.0`) | 0.65x | **1.75 MiB** | 9.41 MiB |
| `crypto` | ChaCha20-Poly1305 加密 + 解密 | 4 MiB | 73.418 ms | 20.921 ms (Go) | 0.28x | **2.05 MiB** | 10.80 MiB |
| `crypto` | AES-256-GCM 加密 + 解密（v0.3.0） | 1,000 × 64 KiB | 2,033.434 ms (64.46 MB/s) | 55.673 ms (Go) | 0.03x | **2.05 MiB** | 14.75 MiB |
| `crypto` | AES-256-GCM 小包加密 + 解密（v0.3.0） | 150,000 × 256 B | 2,315.511 ms (7.72 µs/op) | 46.906 ms (Go) | 0.02x | **1.88 MiB** | 11.84 MiB |
| `crypto` | NIST P-256 ES256 签名 + 验签 | 50 + 50 ops | 121.651 ms | 14.271 ms (Go) | 0.12x | **1.97 MiB** | 5.81 MiB |
| `crypto` | NIST P-256 ECDH（v0.3.0） | 2,000 次 | 1,402.492 ms (701.25 µs/op) | 69.888 ms (Go) | 0.05x | **1.89 MiB** | 7.09 MiB |
| `crypto` | NIST P-256 公钥校验（v0.3.0，非压缩 + 压缩） | 20,000 + 20,000 | 828.830 ms (20.72 µs/op) | 81.086 ms (Go) | 0.10x | **1.81 MiB** | 11.11 MiB |
| `crypto` | PBKDF2-HMAC-SHA256（v0.8.2，500,000 次迭代，32 B，Linux x86_64） | 500,000 iters | 313.452 ms (626.90 ns/op) | 290.726 ms (Go `x/crypto`) | 0.93x | **1.88 MiB** | 3.25 MiB |
| `crypto` | scrypt `N=16384, r=8, p=1`（v0.4.0，32 B × 4） | 4 次 | 130.075 ms (32.52 ms/op) | 80.441 ms (Go `x/crypto`) | 0.62x | **33.78 MiB** | 39.81 MiB |
| `crypto` | ristretto255 CPace 形一轮（v0.8.0，Linux x86_64） | 200 次 | 91.789 ms (458.94 µs/op) | 21.300 ms (Go `gtank/ristretto255`) | 0.23x | **2.31 MiB** | 6.96 MiB |
| `brotli` | v0.1.4 Web q6 解压（Linux x86_64） | 20 MiB | 10.343 ms | 13.563 ms (Rust) / 11.478 ms (C) | 1.31× (vs Rust) · 1.11× (vs C) | 7.73 MiB | 9.57 MiB / 8.92 MiB |
| `brotli` | v0.1.4 WOFF2 q11 解压（Linux x86_64） | 10 MiB | 12.382 ms | 13.083 ms (Rust) / 11.234 ms (C) | 1.06× (vs Rust) · 0.91× (vs C) | 3.97 MiB | 6.42 MiB / 5.92 MiB |
| `brotli` | v0.1.4 Small q5 解压（Linux x86_64） | 5,120 pkts | 18.375 ms | 30.827 ms (Rust) / 11.536 ms (C) | 1.68× (vs Rust) · 0.63× (vs C) | 3.59 MiB | 2.45 MiB / 2.08 MiB |
| `unicode_bidi` | v0.1.1 Pure LTR 快路径（40k ops，Linux x86_64） | 3.95 MB | **223.448 ms** | 610.910 ms (`rust_unicode_bidi`) | **2.73x** | — | — |
| `unicode_bidi` | v0.1.1 Mixed 阿/希/英双向混排（10k ops，Linux x86_64） | 900 KB | **164.294 ms** | 244.927 ms (`rust_unicode_bidi`) | **1.49x** | — | — |
| `unicode_bidi` | v0.1.1 Deep 嵌套隔离与配对括号（5k ops，Linux x86_64） | 383 KB | **118.067 ms** | 124.999 ms (`rust_unicode_bidi`) | **1.06x** | — | — |
| `unicode_bidi` | v0.1.1 逐行 `visual_runs` + `reorder_line`（10k ops，Linux x86_64） | 900 KB | **270.247 ms** | 390.638 ms (`rust_unicode_bidi`) | **1.45x** | — | — |
| `hyphenation` | `bench100k` 批量断词（100k × 10，`opportunities_into`） | 10.28 MB（1M ops） | 144.435 ms | 487.704 ms (`rust_hyphenation`) | **3.38x** | 10.02 MiB | 9.06 MiB |
| `hyphenation` | 全量去重词典（235,915 词 × 10，`opportunities_into`） | 22.57 MB（2.36M ops） | 457.358 ms | 1,154.906 ms (`rust_hyphenation`) | **2.53x** | 18.58 MiB | 15.56 MiB |
| `hyphenation` | 词典文本建树（4,938 模式 + 1,441 例外 × 20） | 20 loads | 33.691 ms | 34.398 ms (`rust_from_text`) / 10.458 ms (`rust_bincode`) | **1.02x** (vs 文本建树) · 0.31x (vs 预编译 bincode) | 4.72 MiB | 4.48 / 2.23 MiB |
| `pdf` | v0.2.0 100 页矢量 + 文本报表（`/FlateDecode`，Linux x86_64） | 100 pages | 11.23 ms (112.3 us/page) | **9.87 ms** (`rust_pdf_writer`) | 0.88x | 3.39 MiB | **2.96 MiB** |
| `pdf` | v0.2.0 10 页 800×600 RGBA 导出（`/FlateDecode`，14.4 MB RGB，Linux x86_64） | 14.4 MB | **93.09 ms** (154.70 MB/s) | 106.73 ms (`rust_pdf_writer`) | **1.15x** | 23.57 MiB | **23.28 MiB** |
| `pdf` | v0.2.0 10 页 800×600 RGBA 导出（`/RunLengthDecode`，14.4 MB RGB，Linux x86_64） | 14.4 MB | 61.61 ms (233.74 MB/s) | **50.70 ms** (`rust_pdf_writer`) | 0.82x | 44.02 MiB | **35.19 MiB** |
| `fts` | v0.1.1 10,000 文档建索引 + 30 查询（多语言 + 代码语料，同机复测） | 620,254 B | **62.901 ms** | 115.457 ms (`sqlite_fts5_c`) / 196.164 ms (`sqlite_fts5_py`) | **1.84x** (vs C) · **3.12x** (vs Python) | 7.18 MiB | 7.16 / 17.59 MiB |
| `fts` | v0.1.1 10,000 文档建索引 + 600 查询（30 × 20，同机复测） | 600 queries | **151.629 ms** | 920.315 ms (`sqlite_fts5_c`) / 1162.060 ms (`sqlite_fts5_py`) | **6.07x** (vs C) · **7.66x** (vs Python) | 7.20 MiB | 7.17 / 17.55 MiB |
| `zip` | 全量解压 + CRC-32（200 个 JSON / 日志 / 源码文件） | 23,566,337 B | 51.997 ms | 43.306 ms (`go_zip`) / 29.660 ms (`rust_zip`) | 0.83x (vs Go) · 0.57x (vs Rust) | 6.23 MiB | 15.42 / 4.75 MiB |
| `zip` | Deflate L6 打包写出（同 200 个文件） | 23,566,337 B | 160.149 ms | 78.654 ms (`go_zip`) / 121.926 ms (`rust_zip`) | 0.49x (vs Go) · 0.76x (vs Rust) | 55.72 MiB | 65.97 / 28.53 MiB |
| `zip` | 20,000 条目 CD 扫描 + 60,000 次随机按名查找 | 3 × 20,000 ops | **43.756 ms** | 101.993 ms (`go_zip`) / 159.757 ms (`rust_zip`) | **2.33x** (vs Go) · **3.65x** (vs Rust) | **15.06 MiB** | 28.86 / 18.20 MiB |
| `dns` | 混合响应批量解码（A / AAAA / CNAME / MX / TXT / SRV / SOA / OPT） | 200,000 packets（32,627,200 B） | 268.973 ms | 245.879 ms (`rust_hickory`) / 264.416 ms (`go_miekg_dns`) | 0.91x (vs Rust) · 0.98x (vs Go) | **2.22 MiB** | 2.44 / 16.58 MiB |
| `dns` | 带压缩的批量响应编码 | 200,000 packets | 100.887 ms | 152.929 ms (`rust_hickory`) / 97.707 ms (`go_miekg_dns`) | **1.52x** (vs Rust) · 0.97x (vs Go) | **4.50 MiB** | 4.52 / 16.86 MiB |
| `dns` | 查询构造 + 编码 + 解码往返 | 500,000 ops | 109.090 ms | 162.928 ms (`rust_hickory`) / 78.874 ms (`go_miekg_dns`) | **1.49x** (vs Rust) · 0.72x (vs Go) | **1.86 MiB** | 2.23 / 16.23 MiB |
| `dns` | A1 小响应压缩编码（对抗基准） | 1M msgs | **161.74 ns/op** | 253.22 ns/op (`rust_hickory`) / 172.06 ns/op (`go_miekg_dns`) | **1.57x** (vs Rust) · **1.06x** (vs Go) | — | — |
| `dns` | A7 2,000 owner 大响应解码（对抗基准） | 2,000 owners | **177.39 µs/msg** | 189.91 µs/msg (`rust_hickory`) / 214.09 µs/msg (`go_miekg_dns`) | **1.07x** (vs Rust) · **1.21x** (vs Go) | — | — |
| `protobuf` | v0.1.1 OTel / RPC Span 批量解码（嵌套，Linux x86_64） | 100,000 spans（24,398,500 B） | **57.762 ms** (422.40 MB/s) | 66.975 ms (`rust_prost`) / 104.677 ms (`go_protobuf`) | **1.16x** (vs Rust) · **1.81x** (vs Go) | 2.85 MiB | 2.60 / 9.76 MiB |
| `protobuf` | v0.1.1 OTel / RPC Span 批量编码（嵌套，Linux x86_64） | 100,000 spans | 33.038 ms (738.49 MB/s) | 23.942 ms (`rust_prost`) / **23.737 ms** (`go_protobuf`) | 0.72x (vs Rust) · 0.72x (vs Go) | **3.45 MiB** | 3.64 / 2.63 MiB |
| `protobuf` | v0.1.1 packed `sint64` + `double` 往返（8 × 400k 值，Linux x86_64） | 19,110,272 B | 46.739 ms (408.88 MB/s) | **41.736 ms** (`rust_prost`) / 54.472 ms (`go_protobuf`) | 0.89x (vs Rust) · **1.17x** (vs Go) | 12.56 MiB | 10.55 / 20.06 MiB |
| `protobuf` | v0.1.1 `DynamicMessage` 解码（OTel spans 2,000 × 20，Linux x86_64） | 2,000 × 20 | **374.204 ms** | 1401.382 ms (Go `dynamicpb`) | **3.75x** (vs Go) | **3.43 MiB** | 22.11 MiB |
| `protobuf` | v0.1.1 `bigschema_2000`（2,000 消息 schema，20k `Leaf`，Linux x86_64） | 20k `Leaf` | **81.820 ms** | 254.778 ms (Go `dynamicpb`) | **3.11x** (vs Go) | **13.37 MiB** | 31.68 MiB |
| `graphql` | v0.1.1 大型 Schema SDL 解析（Linux x86_64） | 3 × 2,040,452 B | **79.636 ms** | 218.189 ms (`rust_apollo`) / 429.212 ms (`node_graphqljs`) | **2.74x** (vs Rust) · **5.39x** (vs Node) | **17.19 MiB** | 22.35 / 344.79 MiB |
| `graphql` | v0.1.1 复杂可执行查询解析 + 静态校验（Linux x86_64） | 20,000 queries | **323.920 ms** | 812.970 ms (`rust_apollo`) / 619.146 ms (`node_graphqljs`) | **2.51x** (vs Rust) · **1.91x** (vs Node) | 2.68 MiB | **2.43** / 76.54 MiB |
| `graphql` | v0.1.1 查询压缩 + 重解析 + 打印往返（Linux x86_64） | 10,000 queries（7.25 MB） | **281.650 ms** | 434.745 ms (`rust_apollo`) / 2,614.550 ms (`node_graphqljs`) | **1.54x** (vs Rust) · **9.28x** (vs Node) | 2.61 MiB | **2.41** / 88.84 MiB |
| `woff2` | WOFF2 解码 `Arial.woff2`（含 `glyf`/`loca` 全表逐字节一致） | 755 KB SFNT × 10 | 66.423 ms | 36.295 ms (`rust_wuff`) | 0.55x | **7.84 MiB** | 9.80 MiB |
| `woff2` | WOFF2 解码 `Monaco.woff2`（含 `glyf`/`loca` 全表逐字节一致） | 517 KB SFNT × 10 | 33.235 ms | 19.566 ms (`rust_wuff`) | 0.59x | 5.20 MiB | 4.75 MiB |
| `woff2` | WOFF1 解码 `Arial.woff`（全表逐字节一致） | 755 KB SFNT × 10 | 43.867 ms | 29.495 ms (`rust_wuff`) | 0.67x | 6.59 MiB | 5.66 MiB |
| `mp4` | 标准 MP4 解复用（H.264 720p B 帧 + AAC-LC，309 samples × 1,000） | 1,000 iters | **18.043 ms** (`18.04 µs/iter`) | 894.839 ms (`894.84 µs/iter`, `rust_symphonia`) | **49.60x** | **8.86 MiB** | 9.80 MiB |
| `mp4` | YouTube MSE fMP4 视频（`sidx`+`moof`+`mdat`，60 samples，init+seg × 1,000） | 1,000 iters | **13.992 ms** (`13.99 µs/iter`) | 373.335 ms (`373.33 µs/iter`, `rust_symphonia`) | **26.68x** | **5.30 MiB** | 7.69 MiB |
| `mp4` | 多 `trun` fMP4 视频（2 `trun`/1 `traf`，60 samples，init+seg × 1,000） | 1,000 iters | **11.052 ms** (`11.05 µs/iter`) | 392.389 ms (`392.39 µs/iter`, `rust_symphonia`) | **35.50x** | **5.30 MiB** | 7.67 MiB |
| `mp4` | YouTube MSE fMP4 音频（AAC-LC 48kHz，92 samples，init+seg × 2,000） | 2,000 iters | **14.700 ms** (`7.35 µs/iter`) | 43.697 ms (`21.85 µs/iter`, `rust_symphonia`) | **2.97x** | **2.05 MiB** | 2.66 MiB |
| `glsl` | Three.js PBR ES 1.00 Frag（parse + reflect + 410 转译，4.77 KB × 500） | 2.39 MB | **63.358 ms** (37.61 MB/s) | 1,505.716 ms (`rust_glsl 7.0.0`) | **23.77x** | **2.25 MiB** | 2.75 MiB |
| `glsl` | WebGL2 Shadertoy ES 3.00 Frag（parse + reflect + 410 转译，2.88 KB × 500） | 1.44 MB | **38.506 ms** (37.33 MB/s) | 1,502.805 ms (`rust_glsl 7.0.0`) | **39.03x** | **2.12 MiB** | 2.67 MiB |
| `glsl` | 2D Post-Process ES 1.00 Frag（parse + reflect + 410 转译，1.44 KB × 500） | 0.72 MB | **35.911 ms** (20.08 MB/s) | 910.515 ms (`rust_glsl 7.0.0`) | **25.35x** | **2.05 MiB** | 2.56 MiB |
| `http2` | v0.1.1 HPACK 头块流解码（100,000 块，Huffman + 动态表，Linux x86_64） | 3,445,400 B | **167.889 ms** (20.52 MB/s) | 219.293 ms (`rust_h2_0.4.20`) / 428.630 ms (`go_x_net_v0.62`) | **1.31x** (vs Rust) · **2.55x** (vs Go) | — | — |
| `http2` | v0.1.1 HPACK 批量编码（100,000 块，Huffman ON + 动态表，Linux x86_64） | 28,562,500 B | **118.212 ms** (241.62 MB/s) | 126.790 ms (`rust_h2_0.4.20`) / 182.881 ms (`go_x_net_v0.62`) | **1.07x** (vs Rust) · **1.55x** (vs Go) | — | — |
| `http2` | v0.1.1 混合 HTTP/2 帧引擎（200,000 帧：解帧 + CONTINUATION + HPACK，Linux x86_64） | 5,689,500 B | **137.648 ms** (41.33 MB/s) | 144.096 ms (`rust_h2_0.4.20`) / 358.146 ms (`go_x_net_v0.62`) | **1.05x** (vs Rust) · **2.60x** (vs Go) | — | — |
| `http_client` | v0.1.0 H1 keep-alive 池化往返 100,000 次（客户端 + 进程内服务端走内存，空闲 Linux x86_64） | 100,000 ops | **358.166 ms** (3,582 ns/op) | 622.903 ms (`rust_hyper` 1.13.1 + `hyper-util` 0.1.22) | **1.74x** | 4.88 MiB | **3.38 MiB** |
| `http_client` | v0.1.0 H2 100 并发流多路复用 100,000 次（同上） | 100,000 ops | **593.741 ms** (5,937 ns/op) | 1111.408 ms (`rust_hyper` / `h2 0.4.21`) | **1.87x** | **3.00 MiB** | 4.50 MiB |
| `jsonschema` | v0.1.1 W1 MCP 工具调用批量校验（含启动 + 解析 + 编译，Linux x86_64） | 50,000 ops | **48.277 ms** | 73.090 ms (`rust_jsonschema_0.29.1`) | **1.51x** | — | — |
| `jsonschema` | v0.1.1 W2 清单 / 工作流批量校验（含启动 + 解析 + 编译，Linux x86_64） | 20,000 ops | **65.148 ms** | 88.548 ms (`rust_jsonschema_0.29.1`) | **1.36x** | — | — |
| `jsonschema` | v0.1.1 W3 编译 + 校验 E2E（Linux x86_64） | 2,000 schemas | **71.239 ms** | 90.666 ms (`rust_jsonschema_0.29.1`) | **1.27x** | — | — |
| `jsonschema` | v0.1.1 W1 稳态校验斜率（去除固定开销，2,000 次，Linux x86_64） | — | 882 ns/op | **495 ns/op** (`rust_jsonschema_0.29.1`) | 0.56x | — | — |
| `jsonschema` | v0.1.1 W2 稳态校验斜率（去除固定开销，2,000 次，Linux x86_64） | — | 2840 ns/op | **1170 ns/op** (`rust_jsonschema_0.29.1`) | 0.41x | — | — |
| `mime` | 50 MiB multipart | 52,453,980 B | 79.865 ms (656.78 MB/s) | 135.413 ms (`go_stdlib`) | 1.696x | 56.52 MiB | 120.65 MiB |
| `mime` | Mixed headers | 11,900,000 B | 79.404 ms (149.87 MB/s) | 88.899 ms (`go_stdlib`) | 1.120x | 1.80 MiB | 10.88 MiB |
| `mime` | Media type | 6,060,000 B | 43.908 ms (138.02 MB/s) | 29.354 ms (`rust_mime`) | 0.669x | 3.54 MiB | 2.25 MiB |
| `mime` | Quoted-printable | 16,777,217 B | 63.969 ms (262.27 MB/s) | 100.410 ms (`go_stdlib`) | 1.570x | 47.14 MiB | 56.39 MiB |
| `mime` | Magic bytes | 4,770,000 B | 8.832 ms (540.10 MB/s) | 13.544 ms (`rust_infer`) | 1.534x | 1.73 MiB | 2.18 MiB |
| `mime` | Media / binary | 159,744 ops | 20.107 ms (125.87 ns/op) | 28.321 ms (`rust_infer`) | 1.409x | 26.75 MiB | 14.59 MiB |
| `mime` | Documents | 40,960 ops | 7.187 ms (175.46 ns/op) | 190.752 ms (`rust_infer`) | 26.542x | 2.18 MiB | 2.32 MiB |
| `asn1` | 真实 PEM 证书链完整解析（10,000 张多算法 X.509 v3） | 11,010,800 B | 68.050 ms (161.80 MB/s) | 60.654 ms (`go_x509`) | 0.89x | **3.08 MiB** | 16.55 MiB |
| `asn1` | 纯 DER X.509 v3 解析 + 3× SAN 主机名校验（50,000 张） | 38,604,000 B | 215.075 ms (179.49 MB/s) | 182.652 ms (`go_x509`) | 0.85x | **2.56 MiB** | 18.91 MiB |
| `asn1` | 通用 ASN.1 DER TLV 编码 + 解码往返（100,000 结构） | 7,635,000 B | **120.671 ms** (63.27 MB/s) | 178.035 ms (`go_asn1`) | **1.48x** | **1.94 MiB** | 16.34 MiB |
| `sdp` | Google Meet Offer 解析（11,142 B × 2,000） | 22.28 MB | **54.080 ms** (412.06 MB/s) | 105.431 ms (`rust_sdp 0.9.0`) | **1.95x** | **2.08 MiB** | 2.53 MiB |
| `sdp` | Google Meet Offer 解析 + CRLF 往返（11,142 B × 2,000） | 22.28 MB | **87.608 ms** (254.36 MB/s) | 127.865 ms (`rust_sdp 0.9.0`) | **1.46x** | **2.30 MiB** | 2.67 MiB |
| `sdp` | Google Meet SFU Answer 解析 + CRLF 往返（9,370 B × 2,000） | 18.74 MB | **85.317 ms** (219.65 MB/s) | 141.306 ms (`rust_sdp 0.9.0`) | **1.66x** | **2.31 MiB** | 2.55 MiB |
| `stun` | v0.1.1 STUN 编码 + 签名（`MI` + `FP`，100k WebRTC ICE 混合包，Linux x86_64） | 100,000 pkts | 237.839 ms (`2378.39 ns/op`) | **126.238 ms** (`rust_webrtc_stun 0.8.0`) | 0.53x | — | — |
| `stun` | v0.1.1 STUN 解码 + 校验 `FP` + 校验 `MI`（100k WebRTC ICE 混合包，Linux x86_64） | 100,000 pkts | 133.658 ms (`1336.58 ns/op`) | **113.300 ms** (`rust_webrtc_stun 0.8.0`) | 0.85x | — | — |
| `rtp` | v0.1.1 RTP 解析 + 封装（1,200 B + 3 RFC 5285 扩展 × 50,000，Linux x86_64） | 50,000 pkts | 46.576 ms (`931.53 ns/op`) | **36.008 ms** (`rust_webrtc_rtp 0.12.0`) | 0.77x | — | — |
| `rtp` | v0.1.1 RTCP 复合包解析 + 封装（SR + PLI + NACK × 50,000，Linux x86_64） | 50,000 pkts | 45.377 ms (`907.54 ns/op`) | **43.829 ms** (`rust_webrtc_rtcp 0.12.0`) | 0.97x | — | — |
| `rtp` | v0.1.1 SRTP `AES128_CM_HMAC_SHA1_80` 加密 + 解密（5,000 × 1,200 B，Linux x86_64） | 12 MB | 405.444 ms (29.60 MB/s) | **21.576 ms** (`rust_webrtc_srtp 0.14.0`，AES-NI / SHA-NI) | 0.05x | — | — |
| `rtp` | v0.1.1 SRTP `AEAD_AES_128_GCM` 加密 + 解密（5,000 × 1,200 B，Linux x86_64） | 12 MB | 425.764 ms (28.18 MB/s) | **30.802 ms** (`rust_webrtc_srtp 0.14.0`，AES-NI / PCLMULQDQ) | 0.07x | — | — |
| `webm` | VP9 + Opus 12s WebM 解复用（563 KB × 200） | 112.6 MB | **12.852 ms** (8,761.93 MB/s) | 21.545 ms (`rust_matroska 0.6.1`) | **1.68x** | 3.39 MiB | 2.86 MiB |
| `webm` | Pure Opus 60s 音频 WebM 解复用（959 KB × 200） | 191.8 MB | **17.994 ms** (10,653.33 MB/s) | 31.679 ms (`rust_matroska 0.6.1`) | **1.76x** | 4.25 MiB | 3.31 MiB |
| `webm` | AV1 + Opus 10s WebM 解复用（360 KB × 200） | 72.0 MB | **13.200 ms** (5,454.25 MB/s) | 19.635 ms (`rust_matroska 0.6.1`) | **1.49x** | 2.97 MiB | 2.59 MiB |
| `webm` | YouTube MSE Init + Clusters（562 KB × 200） | 112.4 MB | **13.249 ms** (8,490.17 MB/s) | 20.020 ms (`rust_matroska 0.6.1`) | **1.51x** | 3.39 MiB | 3.30 MiB |
| `csp` | v0.1.1 真实 CSP3 解析 + 评估（10k 策略 + 100k 检查，`rounds=11`，Linux x86_64） | 100,000 ops | **161.448 ms** (`1614.48 ns/op`) | 172.579 ms (`rust_csp`, `url 2.5.9`) | **1.07x** | — | — |
| `csp` | v0.1.1 WHATWG Fetch CORS 预检 + 响应 + Origin（200k ops，`rounds=11`，Linux x86_64） | 200,000 ops | **69.506 ms** (`347.53 ns/op`) | 86.735 ms (`rust_csp`, `url 2.5.9`) | **1.25x** | — | — |
| `cel` | 已编译 IAM / K8s 准入规则稳态求值（250k 上下文 × 4 规则） | 1,000,000 ops | 366.844 ms (`366.84 ns/op`) | **144.705 ms** (`go_cel v0.24.1`) | 0.39x | **2.95 MiB** | 17.66 MiB |
| `cel` | 宏 + 正则 `matches` + 时间戳批量求值 | 20,000 ops | **32.911 ms** (`1645.58 ns/op`) | 145.960 ms (`go_cel v0.24.1`) | **4.43x** | **3.36 MiB** | 19.20 MiB |
| `cel` | 端到端解析 + 类型检查 + 编译 + 求值（10 策略 × 200） | 2,000 ops | **22.450 ms** (`11224.79 ns/op`) | 152.088 ms (`go_cel v0.24.1`) | **6.77x** | **3.34 MiB** | 17.69 MiB |
| `wasm` | v0.1.1 二进制全解码 + 指令遍历（20 × 401,175 B，Linux x86_64） | 8,023,500 B | 91.758 ms (87.44 MB/s) | **60.182 ms** (`rust_wasmparser 0.221.3`) | 0.66x | — | — |
| `wasm` | v0.1.1 WebAssembly 规范全量校验（20 × 401,175 B，Linux x86_64） | 8,023,500 B | **54.803 ms** (146.41 MB/s) | 59.629 ms (`rust_wasmparser 0.221.3`) | **1.09x** | — | — |
| `wasm` | v0.1.1 解码 → 重编码 + WAT 反汇编（5 × 401,175 B，Linux x86_64） | 2,005,875 B | **139.996 ms** (14.33 MB/s) | 333.410 ms (`rust_wasmtools 0.221.3`) | **2.38x** | — | — |
| `wasm_vm` | v0.1.0 6-workload 沙箱套件（fuel on，Linux x86_64，`pionc ce0d4edd` #483 修复后；独立同时段复测相对 `7a164387` 提速 1.98–1.99×） | `bench.wasm` (25,064 B) | 852.966 ms | 700.557 ms (`rust_wasmi 0.45.0`) | 6 负载 geomean 0.91x / 0.85x（fuel on / off；整套 0.82x / 0.80x；`sieve_100k` 0.72x、`json_filter_1k` 0.75x 仍落后，单项见分节） | **4.86 MiB** | 9.06 MiB |
| `ical` | v0.1.1 4,000 `VEVENT` `.ics` 解析 + 序列化往返（Linux x86_64） | 1.93 MB | **85.06 ms** (22.65 MB/s) | 278.14 ms (`rust_icalendar 0.16.17`) | **3.27x** | **15.84 MiB** | 37.21 MiB |
| `ical` | v0.1.1 复杂 `RRULE` 展开（80 规则，58,000 次，Linux x86_64） | 58,000 occs | **48.32 ms** (`833.06 ns/op`) | 125.03 ms (`rust_rrule 0.14.0`) | **2.59x** | **2.57 MiB** | 5.11 MiB |
| `ical` | v0.1.1 `RRuleSet` 窗口查询批量（200 集，72,200 次，Linux x86_64） | 72,200 occs | **26.28 ms** (`131.38 µs/set`) | 65.88 ms (`rust_rrule 0.14.0`) | **2.51x** | **2.61 MiB** | 5.05 MiB |
| `ssh` | 20,000 × `authorized_keys` 解析 + SHA-256 指纹 | 20,000 keys | 88.459 ms (`4422.96 ns/op`) | **41.307 ms** (`go_x_crypto_ssh v0.38.0`) | 0.47x | **2.16 MiB** | 16.22 MiB |
| `ssh` | 5,000 × `known_hosts` `\|1\|` + 1,000 × 证书 Ed25519 CA 校验 | 6,000 ops | 214.219 ms (`35703.14 ns/op`) | **72.530 ms** (`go_x_crypto_ssh`，含等价 Go `\|1\|`) | 0.34x | **2.27 MiB** | 17.11 MiB |
| `ssh` | 1,000 × `SSHSIG` Ed25519 校验 + 50,000 × RFC 4253 分包往返 | 51,000 ops | 148.606 ms (`2913.84 ns/op`) | **54.266 ms** (`go_x_crypto_ssh`，等价 Go SSHSIG + 分包) | 0.37x | **2.09 MiB** | 14.66 MiB |
| `ssh` | `SSHSIG` RSA-2048 `rsa-sha2-256`（200 次） | 200 sigs | 93.666 ms | **22.696 ms** (`go_x_crypto_ssh`，等价 Go SSHSIG) | 0.24x | **2.33 MiB** | 10.33 MiB |
| `ssh` | `SSHSIG` ECDSA P-256 `sha512`（500 次） | 500 sigs | 977.063 ms | **40.443 ms** (`go_x_crypto_ssh`，等价 Go SSHSIG) | 0.04x | **2.38 MiB** | 11.61 MiB |
| `ssh` | `SSHSIG` Ed25519 `sha512`（500 次） | 500 sigs | 77.757 ms | **36.629 ms** (`go_x_crypto_ssh`，等价 Go SSHSIG) | 0.47x | **2.25 MiB** | 10.33 MiB |
| `http_cache` | RFC 9111 缓存策略 + Vary + 条件重验证 + 304 合并（12 场景 × 5,000） | 60,000 ops | **65.263 ms** (`1087.72 ns/op`) | 74.413 ms (`rust_http_cache_semantics 3.0.0` prebuilt) | **1.14x** | **2.05 MiB** | 2.50 MiB |
| `git` | v0.1.1 Packfile v2 全量解包 + `OFS_DELTA` 解析 + SHA-1（合成，159.9 KB × 5；CPU 时间，Linux x86_64） | 799.5 KB | 62.1 ms | **37.0 ms** (`rust_gix`) | 0.60x | 12.9 MiB | 12.9 MiB |
| `git` | v0.1.1 Packfile v2 全量解包（真实 `.git` 包，13.9 MB、4,547 对象 × 1；CPU 时间，Linux x86_64） | 13.9 MB | 947.9 ms | **459.2 ms** (`rust_gix`) | 0.48x | 28.4 MiB | **18.4 MiB** |
| `git` | v0.1.1 大 Tree（200 × 150 条目）+ 2,000 Commit 解析与重编码（× 3；CPU 时间，Linux x86_64） | 5.35 MB | 66.7 ms | **34.6 ms** (`rust_gix`) | 0.52x | 13.0 MiB | 13.0 MiB |
| `git` | v0.1.1 `.git/index` v2 + v4（各 2,000 文件）+ 10,000 `pkt-line` 解码（× 5；CPU 时间，Linux x86_64） | 4.71 MB | 34.6 ms | **8.5 ms** (`rust_gix`) | 0.25x | 13.0 MiB | 13.0 MiB |
| `jq` | v0.1.1 10k K8s / API 事件聚合（`select` + `group_by` + `map` + `sort_by`，× 5，Linux x86_64） | 10k events | **212.964 ms** | 253.895 ms (`go_gojq v0.12.17`) | **1.19x** | — | — |
| `jq` | v0.1.1 深层嵌套树提取 + `\|=` 路径改写（× 10，Linux x86_64） | — | **46.185 ms** | 140.291 ms (`go_gojq v0.12.17`) | **3.04x** | — | — |
| `jq` | v0.1.1 端到端编译 + 求值（1,000 查询：`reduce` / `def` / 插值 / `@csv` / `test`，Linux x86_64） | 1,000 queries | **113.370 ms** | 289.659 ms (`go_gojq v0.12.17`) | **2.56x** | — | — |
| `qrcode` | 批量 URL / 2FA OTP URI 编码（10,000 次，v2–v6 M/Q，自动最优掩码） | 10,000 ops | **1115.197 ms** | 5382.242 ms (`rust_qrcode 0.14.1`；`qrcodegen` 1171.980 ms，`fast_qr` **511.794 ms**) | **4.83x** | **1.89 MiB** | 2.48 MiB |
| `qrcode` | 大版本二进制编码（300 次，v10–v40 + RS 交织） | 300 ops | 772.248 ms | 2987.593 ms (`rust_qrcode 0.14.1`；`qrcodegen` 712.249 ms，`fast_qr` **216.022 ms**) | **3.87x** | **2.16 MiB** | 3.14 MiB |
| `qrcode` | 真实混合负载（OTP / Wi-Fi / vCard / URL / 数字，10,000 次，DP 分段优化） | 10,000 ops | **1098.078 ms** | 8118.516 ms (`rust_qrcode 0.14.1`) | **7.39x** | **1.92 MiB** | 2.64 MiB |
| `mqtt` | v0.1.1 200,000 × MQTT 5.0 `PUBLISH`（属性 + User Property + QoS 1）编码 + 流式解码（Linux x86_64） | 200,000 pkts | 179.052 ms (`895.26 ns/op`) | **76.733 ms** (`rust_rumqttc 0.25.1`；Go `paho` 2576.999 ms) | 0.43x | — | — |
| `mqtt` | v0.1.1 500,000 × MQTT 3.1.1 + 5.0 混合控制报文流式解码（137 B 分片，Linux x86_64） | 500,000 pkts | 70.746 ms (`141.49 ns/op`) | **35.374 ms** (`rust_rumqttc 0.25.1`) | 0.50x | — | — |
| `mqtt` | v0.1.1 500,000 × MQTT 5.0 全 15 种控制报文（含 `AUTH`）流式解码（Linux x86_64） | 500,000 pkts | **69.954 ms** (`139.91 ns/op`) | 1032.736 ms (`go_paho v0.23.0`) | **14.76x** | — | — |
| `mqtt` | v0.1.1 `TopicTrie` 路由（10,000 通配订阅 × 100,000 发布，Linux x86_64；README 未注明 `rust_trie` 哈希器，本轮无 `foldhash` 对照） | 100,000 pubs | **129.225 ms** (`1292.25 ns/op`) | 462.690 ms (`rust_trie`；Go 633.218 ms) | **3.58x** | — | — |
| `bson` | BSON 解码（50,000 复合文档，owned `BsonDocument` + 遍历） | 12.01 MB | 59.839 ms (200.75 MB/s) | 99.650 ms (`rust_ref` `Document::from_reader`；零拷贝 `rust_raw` **31.190 ms**) | **1.67x** | 2.83 MiB | 2.84 MiB |
| `bson` | BSON 编码（50,000 复合文档） | 12.01 MB | **44.761 ms** (268.37 MB/s) | 47.095 ms (`rust_bson 2.15.0`) | **1.05x** | **4.45 MiB** | 5.72 MiB |
| `bson` | BSON ↔ Extended JSON v2 Canonical + Relaxed 往返（20,000 文档） | 4.81 MB | **175.664 ms** (27.35 MB/s) | 245.903 ms (`rust_bson 2.15.0`，经 `serde_json::Value`) | **1.40x** | **4.73 MiB** | 5.98 MiB |
| `resp` | v0.1.1 200,000 混合 RESP3 响应流式解码（137 B 分片，Linux x86_64） | 5.73 MB | **118.462 ms** (48.38 MB/s) | 197.165 ms (`rust_redis_protocol 6.0.0` 零拷贝) | **1.66x** | — | — |
| `resp` | v0.1.1 500,000 管道命令编码 + 解码往返（`SET` / `GET` / `HSET` / `MGET`，Linux x86_64） | 500,000 ops | **250.361 ms** (`500.72 ns/op`) | 592.635 ms (`rust_redis_protocol 6.0.0`) | **2.37x** | — | — |
| `resp` | v0.1.1 2,000,000 Cluster `key_slot` + 500,000 `MOVED` / `ASK` 解析（Linux x86_64） | 2,000,000 ops | 94.540 ms (`47.27 ns/op`) | **83.262 ms** (`rust_redis_protocol 6.0.0`) | 0.88x | — | — |
| `hcl` | v0.1.1 大 Terraform 配置（2,111 块）解析 + AST 遍历（× 15，Linux x86_64） | 2,111 blocks | **1270.113 ms** | 2893.458 ms (`go_hcl v2.23.0`) | **2.28x** | **12.67 MiB** | 54.01 MiB |
| `hcl` | v0.1.1 批量解析 + `EvalContext` 表达式 / `for` / 模板 / 内建函数（× 1,000，Linux x86_64） | 1,000 ops | **125.589 ms** | 1030.191 ms (`go_hcl v2.23.0`) | **8.20x** | **11.09 MiB** | 14.29 MiB |
| `hcl` | v0.1.1 `format_hcl` vs `hclwrite.Format` 批量规范格式化（× 3,000，逐字节一致，Linux x86_64） | 3,000 ops | **223.281 ms** | 1562.187 ms (`go_hcl v2.23.0`) | **7.00x** | **11.09 MiB** | 35.43 MiB |
| `email` | W1 MIME tree | 6,345,580 B | 37.401 ms (169.66 MB/s) | 45.108 ms (`rust_mail_parser`) | 1.206x | 2.65 MiB | 2.77 MiB |
| `email` | W2 Addresses and dates | 12,492,000 B | 124.593 ms (100.26 MB/s) | 736.072 ms (`go_net_mail`) | 5.908x | 2.10 MiB | 12.31 MiB |
| `email` | W3 DKIM | 2,000 ops | 864.691 ms (432345.45 ns/op) | 284.342 ms (`go_msgauth`) | 0.329x | 1.86 MiB | 12.82 MiB |
| `jsonpath` | v0.1.1 W1 复杂 K8s / OpenAPI JSONPath 编译 + 查询 + 规范化路径（Linux x86_64，`--rounds 7`） | 120 ops | **170.964 ms** | 487.597 ms (`rust_serde_json_path 0.7.2`) | **2.85x** | **4.75 MiB** | 5.81 MiB |
| `jsonpath` | v0.1.1 W2 预编译 JSONPath 热路径吞吐（Linux x86_64，`--rounds 7`；README 记多轮区间 0.85x–1.19x） | 50,000 ops | 142.954 ms | **120.807 ms** (`rust_serde_json_path 0.7.2`) | 0.85x | **2.82 MiB** | 3.22 MiB |
| `jsonpath` | v0.1.1 W3 RFC 6902 `diff_patch` + `apply_patch` + RFC 7396 `merge_patch` 往返（Linux x86_64，`--rounds 7`；min **1.27x**） | 5,000 ops | 92.641 ms | **73.981 ms** (`rust_json_patch 4.2.0`) | 0.80x | **3.32 MiB** | 3.41 MiB |
| `svg` | v0.1.1 W1a 50,000 复杂路径解析 + 三次归一 + 精确解析包围盒（同算法，Linux x86_64） | 3,836,510 B | 69.850 ms (54.92 MB/s) | **62.776 ms** (`rust_svgtypes_same_algo`；`svgtypes + kurbo` 98.563 ms) | 0.90x（vs `kurbo` **1.41x**） | 9.21 MiB | **6.51 MiB** |
| `svg` | v0.1.1 W2 2,000 嵌套图标 DOM + 变换 + 形状转路径 + 精确包围盒（Linux x86_64） | 1,742,279 B | 37.020 ms (47.06 MB/s) | **19.937 ms** (`rust_roxmltree_svgtypes`) | 0.54x | 5.86 MiB | **4.49 MiB** |
| `svg` | v0.1.1 W3a 2,000 图标优化（同 pass，输出逐字节一致，Linux x86_64） | 1,742,279 B | 24.371 ms (71.49 MB/s) | **23.290 ms** (`rust_roxmltree_svgtypes`；非等价参考 `svgo@3.3.2` 2618.113 ms) | 0.96x | 6.11 MiB | **4.11 MiB** |
| `promql` | v0.1.1 W1 生产 PromQL 解析 + 规范 `String()`（Linux x86_64） | 20,000 ops | **112.205 ms** (`5610.24 ns/op`) | 516.689 ms (`go_promql v0.302.1`) | **4.60x** | — | — |
| `promql` | v0.1.1 W2 指标选择器解析 + 标签抽取（Linux x86_64） | 50,000 ops | **128.851 ms** (`2577.03 ns/op`) | 451.128 ms (`go_promql v0.302.1`) | **3.50x** | — | — |
| `promql` | v0.1.1 W3 内存时序求值（`eval_instant` + `eval_range`，5,600 点，Linux x86_64） | 200 iters | **18.639 ms** (`3328.36 ns/op`) | 113.624 ms (`go_promql` `promql.Engine` + `teststorage`) | **6.10x** | — | — |
| `lua` | v0.1.1 W1 Sieve(4000) × 20 + Fib(24) + 表排序 / 聚合（Linux x86_64） | 1 script | **159.557 ms** | 169.716 ms (`gopher_lua v1.1.1`) | **1.06x** | — | — |
| `lua` | v0.1.1 W2 闭包 + 元表 OOP + 模式 `gsub` / `gmatch` / `format`（1,500 轮，Linux x86_64） | 1,500 iters | **222.511 ms** | 300.287 ms (`gopher_lua v1.1.1`) | **1.35x** | — | — |
| `lua` | v0.1.1 W3 编译 + 新建沙箱 VM 执行（2,000 脚本，公平配置：Go `SkipOpenLibs` + `base/table/string/math`，Linux x86_64） | 2,000 scripts | **252.133 ms** | 1257.613 ms (`gopher_lua v1.1.1`；全库 `NewState` 2210.868 ms → **11.26x**) | **4.99x** | — | — |
| `openapi` | W1 大型 OpenAPI 3.0.3 规范（150 路径 / 250 操作 / 密集 `$ref`）解析 + `$ref` + 静态校验 | 10 iters | **21.078 ms** | 124.374 ms (`go_kin v0.131.0` `LoadFromData` + `Validate`) | **6.05x**（含 `Validator::from_doc` 同工作量 32.626 ms → **3.81x**） | **4.48 MiB** | 20.84 MiB |
| `openapi` | W2 RFC 6570 高频路由 + 路径参数抽取 | 50,000 ops | **19.483 ms** (`389.66 ns/op`) | 222.918 ms (`go_kin` `gorillamux`) | **11.44x** | **4.50 MiB** | 23.38 MiB |
| `openapi` | W3 请求体 + 参数校验（路由 + 校验端到端） | 10,000 reqs | **20.895 ms** (`2089.48 ns/op`) | 66.362 ms (`go_kin` `openapi3filter`) | **3.18x**（纯校验约持平） | **6.95 MiB** | 21.47 MiB |
| `avro` | v0.1.1 W1 二进制编码 + 解码往返（50,000 嵌套记录，Linux x86_64） | 2,607,112 B | **204.951 ms** | 237.204 ms (`go_hamba_any v2.28.0`；typed `struct` 102.817 ms) | **1.16x** | **66.49 MiB** | 99.27 MiB |
| `avro` | v0.1.1 W2 Schema 演进批量解码 Writer v1 → Reader v2（50,000 记录，Linux x86_64） | 2,607,112 B | **71.549 ms** (36.44 MB/s) | 87.652 ms (`go_hamba_any`；typed `struct` 25.276 ms) | **1.23x** | 49.91 MiB | **39.12 MiB** |
| `avro` | v0.1.1 W3 `.avro` OCF deflate 50 块写 + 读（50,000 记录，Linux x86_64） | 2,607,112 B | **262.842 ms** | 389.522 ms (`go_hamba_any`；typed `struct` 202.846 ms) | **1.48x** | **65.36 MiB** | 98.75 MiB |
| `kdl` | W1 大型真实 KDL v2 配置解析 | 8,056,290 B | **204.810 ms** (39.34 MB/s) | 3,999.952 ms (`rust_kdl 6.7.1` 无损 CST) | **19.53x** | **25.97 MiB** | 104.06 MiB |
| `kdl` | W2 解析 + 格式化 + 重解析往返 | 1,469,340 B | **109.090 ms** (13.47 MB/s) | 1,503.416 ms (`rust_kdl`) | **13.78x** | **2.97 MiB** | 8.17 MiB |
| `kdl` | W3 小配置高频解析 + 抽取（8,000 次） | 3,744,000 B | **137.341 ms** (`pion_accessor`；`pion_query` 125.344 ms → 12.46x) | 1,562.345 ms (`rust_kdl`) | **11.38x** | **2.05 MiB** | 2.52 MiB |
| `kdl` | W4 10 万属性宽节点解析 | 3,833,370 B | **154.170 ms** (24.86 MB/s) | 1,569.316 ms (`rust_kdl`) | **10.18x** | **29.86 MiB** | 84.44 MiB |
| `xpath` | W1 866 KB 大文档 10 条预编译复合查询（5 轮） | 866,214 B | 101.466 ms | 320.295 ms (`rust_sxd 0.4.2`) / **85.358 ms** (`c_libxml2`) | **3.16x**（vs Rust）/ 0.84x（vs C） | 13.88 MiB | **13.55 MiB** |
| `xpath` | W2 高频 XPath 编译 + 求值 | 20,000 iters | 420.083 ms (`21004.15 ns/op`) | 535.888 ms (`rust_sxd`) / **299.880 ms** (`c_libxml2`) | **1.28x**（vs Rust）/ 0.71x（vs C） | 2.73 MiB | **2.08 MiB** |
| `xpath` | W3 深层递归轴 + 聚合 | 156,950 B | 49.204 ms | 69.649 ms (`rust_sxd`) / **42.092 ms** (`c_libxml2`) | **1.42x**（vs Rust）/ 0.86x（vs C） | 5.20 MiB | **4.55 MiB** |
| `xpath` | W4 大节点集比较（8,000 × 8,000） | 182,939 B | **36.693 ms** | 276.451 ms (`rust_sxd`) / 585.176 ms (`c_libxml2`) | **7.53x**（vs Rust）/ **15.95x**（vs C） | 10.00 MiB | **7.45 MiB** |
| `xpath` | W5 > 1 MB 文档（50,000 元素，默认 `XPathLimits`） | 1,188,939 B | **168.141 ms** | 404.483 ms (`rust_sxd`) / 195.615 ms (`c_libxml2`) | **2.41x**（vs Rust）/ **1.16x**（vs C） | **27.69 MiB** | 29.89 MiB (C) |
| `proxy` | W1 代理 URL 解析 + 强制脱敏 + `NO_PROXY` 匹配 | 200,000 ops | **59.627 ms** (`298.14 ns/op`) | 71.454 ms (`go_ref`，`net/url` + `net/netip` 手写) | **1.20x** | **1.84 MiB** | 16.00 MiB |
| `proxy` | W2 SOCKS5 完整双向握手（`UserPass` + `ATYP=0x03`） | 500,000 rounds | 213.555 ms (`427.11 ns/op`) | **39.357 ms** (`go_ref`，内联字节切片) | 0.18x | **1.83 MiB** | 9.20 MiB |
| `proxy` | W3 HTTP `CONNECT` + 明文正向代理头清洗（Pion 含完整 CL/TE 走私校验） | 100,000 requests | **245.813 ms** (`2458.13 ns/op`) | 382.039 ms (`go_net_http`) | **1.55x** | **1.95 MiB** | 19.59 MiB |
| `gif` | 静态 512×512 纹理 GIF → RGBA8888（`decode_first_frame` × 60） | 60 MiB RGBA | **84.769 ms**（发布复测） | 90.543 ms (`go_image_gif`) | **1.07x**（包基准 1.10x；Linux 空闲主机 0.73x） | **4.23 MiB** | 11.92 MiB |
| `gif` | 256×256 × 24 帧动画（4 种 Disposal + 透明）全帧合成 × 30 | 180 MiB RGBA | **66.250 ms**（发布复测） | 78.357 ms (`go_image_gif`) | **1.18x**（包基准 1.15x；Linux 空闲主机 1.03x） | **17.53 MiB** | 21.38 MiB |
| `webvtt` | 解析 + `plain_text` + 2,000 次时间轴查询（20 × 8,000 cues） | 27,534,460 B | 107.692 ms（发布复测） | 110.258 ms (`go_ref`) / **96.302 ms** (`go_tuned`) | **1.02x**（vs `go_ref`；包基准 1.04x）/ 0.89x（vs `go_tuned`；包基准 0.90x） | **6.70 MiB** | 16.28 / 17.12 MiB |
| `webp` | v0.2.1 VP8L 无损 512×512 → RGBA8888 × 30（Linux x86_64） | 30 MiB RGBA | 556.76 ms（min 489.32 ms） | **514.53 ms** (`go_x_image_webp`，min 491.09 ms) | 0.92x（min 1.00x） | **5.68 MiB** | 8.84 MiB |
| `webp` | v0.2.1 VP8 有损 512×512 → RGBA8888 × 30（Linux x86_64） | 30 MiB RGBA | **449.74 ms** | 546.81 ms (`go_x_image_webp`) | **1.22x**（空闲主机复测 0.92x，见上文「独立复测」） | **4.55 MiB** | 8.60 MiB |
| `webp` | v0.2.1 VP8X + ALPH（VP8L alpha + VP8 有损）512×512 → RGBA8888 × 30（Linux x86_64） | 30 MiB RGBA | **673.04 ms** | 778.90 ms (`go_x_image_webp`) | **1.16x**（空闲主机复测 1.05x） | **5.05 MiB** | 8.87 MiB |
| `webp` | v0.2.1 VP8L 无损编码 512×512 RGBA（`exact`，进程内，× 10，Linux x86_64） | 10 MiB RGBA | **632.47 ms** | 3470.24 ms (`libwebp_z4` C `-O2 -lwebp`) | **5.49x**（输出比 `libwebp -z 4` 大 11.6%，非等量） | **8.72 MiB** | 26.99 MiB |
| `wgsl` | WGSL 解析 + 校验 + MSL 2.x / GLSL 生成（PBR + Compute Reduce + Particles，200 × 3 份，1,400 次编译；两端管线工作量不同，见 [`wgsl`](#wgsl)） | 1,014,000 B | **121.677 ms** (`86911.79 ns/op`) | 165.073 ms (`rust_naga`，`naga =24.0.0`) | **1.36x**（审计复测 1.34x；Linux 空闲主机 1.15x；两侧不等量） | **3.19 MiB** | 4.47 MiB |
| `exif` | EXIF 解析 + `format_canonical`（JPEG + BE TIFF + WebP + PNG 4 容器相机尺寸语料，72 tags / 文件，含 30 KB MakerNote 与 11 KB 缩略图，× 25,000 = 100,000 次解析） | 10,923,100,000 B | **465.537 ms** (`4655.37 ns/op`) | 618.723 ms (`rust_kamadak_exif`，`kamadak-exif =0.6.2`) | **1.33x**（审计复测 1.40x） | **3.45 MiB** | 4.09 MiB |
| `icc` | v0.1.1 解析 + `Transform::to_srgb` + 饱和探针 `(200, 70, 40)`，Display-P3 v4 `para3`（× 20,000，Linux x86_64） | 8,880,000 B | **32.687 ms** (`1634.34 ns/op`) | 109.750 ms (`rust_qcms_pre`，`qcms =0.3.0` 预缓存) / 6816.122 ms (`rust_moxcms`) | **3.36x**（vs `moxcms` **208.53x**） | — | — |
| `icc` | v0.1.1 同上，sRGB v2 `curv[1024]`（× 20,000，Linux x86_64） | 49,520,000 B | **62.814 ms** (`3140.68 ns/op`) | 150.376 ms (`rust_qcms_pre`) / 7005.849 ms (`rust_moxcms`) | **2.39x**（vs `moxcms` **111.53x**） | — | — |
| `icc` | v0.1.1 同上，AdobeRGB v2 `curv` gamma（× 20,000，Linux x86_64） | 8,640,000 B | **56.208 ms** (`2810.38 ns/op`) | 157.234 ms (`rust_qcms_pre`) / 6825.363 ms (`rust_moxcms`) | **2.80x**（vs `moxcms` **121.43x**） | — | — |
| `icc` | v0.1.1 同上，Rec.2020 v4 `para3`（709 TRC，× 20,000，Linux x86_64） | 8,800,000 B | **62.231 ms** (`3111.57 ns/op`) | 90.984 ms (`rust_qcms_pre`) / 6538.583 ms (`rust_moxcms`) | **1.46x**（vs `moxcms` **105.07x**） | — | — |
| `icc` | v0.1.1 1920×1080 RGBA8 Display-P3 → sRGB × 20 帧（41,472,000 px，Linux x86_64，纯标量 SWAR） | 165,888,000 B | 140.715 ms (`3.39 ns/px`) | 66.986 ms (`rust_qcms_pre`，SSE2) / **63.310 ms** (`rust_moxcms`，SIMD) | 0.48x（vs `moxcms` 0.45x） | 17.89 MiB | **10.66** / 18.69 MiB |
| `encoding` | v0.1.1 解码 UTF-8 ~1 MiB 真实 HTML（× 100，Linux x86_64） | 104,809,800 B | 51.695 ms (2027.47 MB/s) | **11.974 ms** (`rust_encoding_rs`) | 0.23x | — | — |
| `encoding` | v0.1.1 解码 GB18030 ~1 MiB HTML（× 100，Linux x86_64） | 104,815,200 B | 241.405 ms (434.19 MB/s) | **85.870 ms** (`rust_encoding_rs`) | 0.36x | — | — |
| `encoding` | v0.1.1 解码 Shift_JIS ~1 MiB HTML（× 100，Linux x86_64） | 104,830,200 B | 230.746 ms (454.31 MB/s) | **91.941 ms** (`rust_encoding_rs`) | 0.40x | — | — |
| `encoding` | v0.1.1 `encode_html` Big5，~1 MiB UTF-8 HTML（NCR 回退，× 20，Linux x86_64） | 20,963,640 B | **222.858 ms** (94.07 MB/s) | 503.733 ms (`rust_encoding_rs`) | **2.26x** | — | — |
| `encoding` | v0.1.1 `encode_html` gb18030，~1 MiB UTF-8 HTML（× 20，Linux x86_64） | 20,971,000 B | **166.894 ms** (125.65 MB/s) | 512.246 ms (`rust_encoding_rs`) | **3.07x** | — | — |
| `encoding` | v0.1.1 `encode_html` Shift_JIS，~1 MiB UTF-8 HTML（× 20，Linux x86_64） | 20,962,800 B | **70.912 ms** (295.62 MB/s) | 132.529 ms (`rust_encoding_rs`) | **1.87x** | — | — |
| `encoding` | v0.1.1 `encode_html` EUC-KR，~1 MiB UTF-8 HTML（× 20，Linux x86_64） | 20,965,480 B | **65.786 ms** (318.69 MB/s) | 135.709 ms (`rust_encoding_rs`) | **2.06x** | — | — |
| `css_color` | v0.1.1 CSS Color 4 解析 + sRGB 转换（2,042 条 × 100，204,200 次，Linux x86_64） | 6,250,700 B | 42.549 ms (146.91 MB/s) | **40.947 ms** (`rust_color`) | 0.96x | 2.51 MiB | 2.67 MiB |
| `css_color` | v0.1.1 4 段管线 sRGB → Oklch → Display-P3 → Lab → sRGB（2,042 色 × 200，408,400 次，Linux x86_64） | — | 111.433 ms (272.85 ns/op) | **93.553 ms** (`rust_color`) | 0.84x | 2.55 MiB | 2.86 MiB |
| `cookie` | v0.1.1 RFC 6265bis `Set-Cookie` 解析（200 条 × 2,000，400,000 次，Linux x86_64） | 26,000,000 B | 91.080 ms (285.46 MB/s) | **84.426 ms** (`rust_cookie`) | 0.93x | **1.97 MiB** | 2.34 MiB |
| `cookie` | v0.1.1 Mozilla PSL 可注册域 + 公共后缀查找（106 域 × 2,000，212,000 次，Linux x86_64） | 2,786,000 B | **25.161 ms** (118.68 ns/op) | 26.543 ms (`rust_psl`) | **1.05x** | **2.14 MiB** | 2.76 MiB |
| `opentype` | 惰性 `Face::parse` + 256 次 `cmap` / `hmtx` + 64 个 `glyf` 轮廓，Arial.ttf（× 200；v0.1.0 Darwin arm64 数据，本轮未复测） | 154,647,200 B | 17.542 ms (87.71 µs/op) | **9.860 ms** (`rust_ttf_parser`) | 0.56x | 3.44 MiB | **2.72 MiB** |
| `opentype` | v0.1.1 同上，合成 512 字形可变字体 `synthetic_512.ttf`（× 200，Linux x86_64） | 4,559,200 B | 4.466 ms (22.33 µs/op) | **2.988 ms** (`rust_ttf_parser`) | 0.67x | **10.90 MiB** | 11.29 MiB |
| `hls` | v0.1.1 主语料：70 个 Master / Media / LL-HLS 播放列表解析（× 50，3,500 次，Linux x86_64） | 21,627,600 B | **291.970 ms** (74.07 MB/s) | 752.746 ms (`rust_m3u8_rs`) | **2.58x** | 3.33 MiB | **2.94 MiB** |
| `hls` | v0.1.1 `altbench` 现实语料：60 个长 URL / 逐分片 PDT / 密钥轮换 / 显式字节范围播放列表（× 5，300 次，Linux x86_64） | 42,287,085 B | **186.790 ms** (226.39 MB/s) | 359.058 ms (`rust_m3u8_rs`) | **1.92x** | 18.07 MiB | **12.85 MiB** |
| `dash` | 主语料：60 个 MPD 清单解析（静态 `SegmentBase` / 动态 `SegmentTemplate` + `SegmentTimeline` / 多 `Period` DRM / `SegmentList`，× 200，12,000 次） | 23,996,400 B | **212.539 ms** (112.90 MB/s) | 277.300 ms (`rust_dash_mpd`) | **1.30x** | **2.94 MiB** | 8.61 MiB |
| `dash` | `altbench` 现实语料：12 个多 `Period` 插播 / Widevine + PlayReady `pssh` / 2 h `SegmentTimeline` / 带令牌 URL 清单 | 1,078,211 B | **334.877 ms** (64.39 MB/s) | 395.973 ms (`rust_dash_mpd`) | **1.18x** | **9.80 MiB** | 15.39 MiB |
| `lepton` | v0.1.1 Dropbox Lepton v1 (`0xCF 0x84`) Baseline 512×512 RGB JPEG (`SOF0`, 50,288 B) 往返 ×10（Linux x86_64） | 502,880 B | 492.906 ms (1.02 MB/s) | **90.721 ms** (`rust_lepton_jpeg`) | 0.18x | 9.15 MiB | **6.70 MiB** |
| `lepton` | v0.1.1 Dropbox Lepton v1 (`0xCF 0x84`) Progressive 512×512 Luma JPEG (`SOF2`, 44,142 B) 往返 ×10（Linux x86_64） | 441,420 B | 338.301 ms (1.30 MB/s) | **92.803 ms** (`rust_lepton_jpeg`) | 0.27x | 7.94 MiB | **6.00 MiB** |
| `lepton` | v0.1.1 Dropbox Lepton v1 (`0xCF 0x84`) Baseline 512×512 RGB JPEG (`SOF0`, 50,288 B) 解码 ×10（Linux x86_64） | 502,880 B | 134.210 ms (3.75 MB/s) | **43.144 ms** (`rust_lepton_jpeg`) | 0.32x | 6.34 MiB | **5.36 MiB** |
| `jpeg` | v0.1.0 `encode_rgba` q90 4:4:4：`2029.jpg` 388×477 RGBA × 20（共享 Linux x86_64，绑核） | 14,806,080 B | 322.817 ms (45.87 MB/s) | **96.281 ms** (`rust_jpeg_encoder` 0.7.1) | 0.30x | 3.12 MiB | 2.93 MiB |
| `jpeg` | v0.1.0 `encode_rgba` q90 4:4:4：2500×1786 照片 RGBA × 2（共享 Linux x86_64，绑核） | 35,720,000 B | 760.303 ms (46.98 MB/s) | **229.660 ms** (`rust_jpeg_encoder` 0.7.1) | 0.30x | 35.74 MiB | 20.99 MiB |
| `jpeg` | v0.1.0 `encode_rgba` q75 4:4:4：2500×1786 照片 RGBA × 2（共享 Linux x86_64，绑核） | 35,720,000 B | 895.523 ms (39.89 MB/s) | **246.433 ms** (`rust_jpeg_encoder` 0.7.1) | 0.28x | 35.74 MiB | 19.80 MiB |
| `bzip2` | v0.1.1 L6 压缩：结构化 JSON 日志语料（768 KiB × 3，Linux x86_64） | 2,359,296 B | 836.282 ms (2.82 MB/s) | **592.553 ms** (`rust_bzip2` `0.6.1`) | 0.71x | 8.14 MiB | **7.70 MiB** |
| `bzip2` | v0.1.1 L6 解压：结构化 JSON 日志语料（768 KiB × 10，Linux x86_64） | 7,864,320 B | 554.498 ms (14.18 MB/s) | **496.719 ms** (`rust_bzip2` `0.6.1`) | 0.90x | 7.68 MiB | **6.45 MiB** |
| `preflate` | v0.1.1 RFC 1951 `analyze` + `reencode` 往返（zlib L1，Linux x86_64，× 3） | 2,892,498 B 明文（186,902 B DEFLATE） | **49.839 ms** (58.04 MB/s) | 60.545 ms (`rust_preflate_rs`) | **1.21x** | — | — |
| `preflate` | v0.1.1 RFC 1951 `analyze` + `reencode` 往返（zlib L6，Linux x86_64，× 3） | 2,892,498 B 明文（151,737 B DEFLATE） | 112.930 ms (25.61 MB/s) | **103.819 ms** (`rust_preflate_rs`) | 0.92x | — | — |
| `preflate` | v0.1.1 RFC 1951 `analyze` + `reencode` 往返（zlib L9，Linux x86_64，× 3） | 2,892,498 B 明文（136,769 B DEFLATE） | 295.000 ms (9.81 MB/s) | **116.257 ms** (`rust_preflate_rs`) | 0.39x | — | — |
| `idna` | v0.1.1 多语种 IDN 语料：200 个 100% IDN / Punycode / NFD / 全角域名 × 200 次 `to_ascii` + `to_unicode`（80,000 次，Linux x86_64） | 649,000 B | **15.795 ms** (41.09 MB/s) | 16.471 ms (`rust_idna`) | **1.04x** | — | — |
| `idna` | v0.1.1 真实浏览器流量语料：70% ASCII / 30% IDN 与 Punycode × 200 次 `to_ascii` + `to_unicode`（80,000 次，Linux x86_64） | 722,000 B | **6.996 ms** (103.21 MB/s) | 7.342 ms (`rust_idna`) | **1.05x** | — | — |
| `structured_fields` | v0.1.1 真实浏览器请求头语料：24 种 × 5,000 次解析 + 序列化（120,000 次，Linux x86_64） | 7,105,000 B | **73.620 ms** (96.51 MB/s) | 76.044 ms (`rust_sfv` `0.16.1`) | **1.03x** | 2.09 MiB | 2.09 MiB |
| `structured_fields` | v0.1.1 复杂嵌套语料：16 种 × 4,000 次解析 + 序列化（64,000 次，Linux x86_64） | 7,156,000 B | 99.589 ms (71.86 MB/s) | **90.799 ms** (`rust_sfv` `0.16.1`) | 0.91x | **2.07 MiB** | 2.15 MiB |
| `unicode_segment` | v0.1.1 多语种 Web / 社交语料 34,080 B × 40 轮，每轮字素 + 词 + `unicode_words` + 句四遍（Linux x86_64） | 5,452,800 B | **25.709 ms** (212.09 MB/s) | 40.160 ms (`rust_segment` `unicode-segmentation 1.12.0`) | **1.56x** | — | — |
| `unicode_segment` | v0.1.1 技术文档与密集标点 / 数字 / 缩写语料 30,800 B × 40 轮，每轮四遍（Linux x86_64） | 4,928,000 B | **18.473 ms** (266.77 MB/s) | 60.418 ms (`rust_segment` `unicode-segmentation 1.12.0`) | **3.27x** | — | — |
| `unicode_linebreak` | v0.1.2（计时为 v0.1.1 实测）多语种 Web / 新闻排版语料 41,916 B × 200 轮 `line_breaks`（Linux x86_64） | 8,383,200 B | 53.230 ms (157.49 MB/s) | **46.286 ms** (`rust_icu_segmenter` `2.4.0`) | 0.87x | 2.30 MiB | **2.12 MiB** |
| `unicode_linebreak` | v0.1.2（计时为 v0.1.1 实测）技术文档语料（密集数字 / 货币 / 标点）43,600 B × 200 轮 `line_breaks`（Linux x86_64） | 8,720,000 B | 65.854 ms (132.41 MB/s) | **58.761 ms** (`rust_icu_segmenter` `2.4.0`) | 0.89x | 2.30 MiB | **2.14 MiB** |
| `zstd` | v0.2.1 Web HTML / CSS / JS / JSON 1 MiB × 200 解压（官方 `zstd -3` 帧，空闲 Linux x86_64） | 209,715,200 B | 245.846 ms (853.03 MB/s) | **159.280 ms** (C `libzstd 1.5.7`；`ruzstd 0.9.0` 为 529.607 ms，Pion 2.15x) | 0.65x | **4.08 MiB** | 5.95 MiB |
| `zstd` | v0.2.1 Web HTML / CSS / JS / JSON 1 MiB × 50 L3 压缩（空闲 Linux x86_64） | 52,428,800 B | 170.072 ms (308.27 MB/s) | **93.328 ms** (C `libzstd 1.5.7`) | 0.55x | 6.67 MiB | **5.36 MiB** |
| `zstd` | v0.2.1 结构化二进制日志 1 MiB × 200 解压（官方 `zstd -3` 帧，空闲 Linux x86_64） | 209,715,200 B | 503.914 ms (416.17 MB/s) | **276.761 ms** (C `libzstd 1.5.7`；`ruzstd 0.9.0` 为 1146.685 ms，Pion 2.28x) | 0.55x | **4.31 MiB** | 6.21 MiB |
| `zstd` | v0.2.1 结构化二进制日志 1 MiB × 50 L3 压缩（空闲 Linux x86_64） | 52,428,800 B | 516.725 ms (101.46 MB/s) | **244.927 ms** (C `libzstd 1.5.7`) | 0.47x | 6.99 MiB | **5.55 MiB** |

## `v0.1.1` 九包性能优化清零

本轮对 9 个包做热路径专项优化并统一升至 `v0.1.1`（`audit/**` 零改动，全部单测、4 模 `wasm_smoke` 与差分 / 互通校验不变）。数据取自各包 `packages/<name>/README.md` 最新实测（`zstd` 为本次发版集成时 `sh packages/zstd/bench/run_bench.sh` 复测），均在 `Linux x86_64` 上经 `scripts/bench_compare.py`（`--warmup 1 --rounds 5` 严格交替、stdout SHA-256 逐字节一致）产出。`v0.1.0` 列为发布时数据，其中 `encoding` / `css_color` / `cookie` / `opentype` / `idna` 的 `v0.1.0` 数据为 Darwin arm64，跨平台比值仅供参考。

| Package | Workload | `v0.1.0` Speedup | `v0.1.1` Speedup（Linux x86_64） | 参考实现 |
| --- | --- | ---: | ---: | --- |
| `css_color` | A：解析 + sRGB 转换 | 0.45x | 0.96x | `color 0.3.3` |
| `css_color` | B：4 段色彩空间管线 | 0.25x | 0.84x | `color 0.3.3` |
| `zstd` | Web 语料解压 | 0.70x | 0.67x | `ruzstd 0.7.3` |
| `zstd` | Web 语料 L3 压缩 | 0.52x | 0.34x | C `libzstd 1.5.7` |
| `zstd` | 二进制日志解压 | 0.70x | 0.78x | `ruzstd 0.7.3` |
| `zstd` | 二进制日志 L3 压缩 | 0.37x | 0.25x | C `libzstd 1.5.7` |
| `unicode_linebreak` | 多语种 Web / 新闻 | 0.16x | 0.87x | `icu_segmenter 2.4.0` |
| `unicode_linebreak` | 技术文档 | 0.14x | 0.89x | `icu_segmenter 2.4.0` |
| `cookie` | `Set-Cookie` 解析 | 0.50x | 0.93x | `cookie 0.18.3` |
| `cookie` | PSL 查找 | 0.20x | **1.05x** | `psl 2.1.261` |
| `structured_fields` | 真实浏览器请求头 | 0.37x | **1.03x** | `sfv 0.16.1` |
| `structured_fields` | 复杂嵌套 | 0.47x | 0.91x | `sfv 0.16.1` |
| `unicode_segment` | 多语种 Web / 社交 | 0.55x | **1.56x** | `unicode-segmentation 1.12.0` |
| `unicode_segment` | 技术文档 / 密集标点 | 0.55x | **3.27x** | `unicode-segmentation 1.12.0` |
| `opentype` | Arial.ttf | 0.56x | —（本轮未复测） | `ttf-parser 0.25.1` |
| `opentype` | `synthetic_512.ttf` | 0.79x | 0.67x | `ttf-parser 0.25.1` |
| `idna` | 多语种 IDN | 0.34x | **1.04x** | `idna 1.1.0` |
| `idna` | 真实浏览器流量 | 0.79x | **1.05x** | `idna 1.1.0` |
| `encoding` | 解码 UTF-8 / GB18030 / Shift_JIS | 0.30x / 0.26x / 0.38x | 0.23x / 0.36x / 0.40x | `encoding_rs 0.8.44` |
| `encoding` | `encode_html` Big5 / gb18030 / Shift_JIS / EUC-KR | 1.11x / 1.01x / 0.56x / 0.20x | **2.26x / 3.07x / 1.87x / 2.06x** | `encoding_rs 0.8.44` |

如实说明：`zstd` 的 `v0.1.0` 列取自本榜旧行（同为 `Linux x86_64`），而 `v0.1.0` 包 README 记为 0.60x / 0.33x / 0.47x / 0.22x；本次复测时本机有其他并发负载，L3 压缩比值低于旧行。剩余 `< 1.0x` 项——`opentype`（`synthetic_512` 0.67x，Arial 未复测）、`css_color` Scenario B（0.84x）、`encoding` 标量解码（0.23–0.40x，`encoding_rs` 走 x86_64 SSE2 / AVX2 SIMD）、`zstd` 解压（0.67–0.78x）与 L3 压缩（0.25–0.34x）、`unicode_linebreak`（0.87–0.89x）、`cookie` `Set-Cookie`（0.93x）、`structured_fields` 复杂嵌套（0.91x）——已通过反汇编定位，对接 `pionc` Wave L 编译器侧优化。

## Tier A 优化波次 1（8 基座包）

本波对 8 个高杠杆基座包做热路径专项优化：`rtp` / `json` / `flate` / `wasm` / `brotli` / `unicode_bidi` 升至 `v0.1.1`，`url` 升至 `v0.1.2`，`crypto` 升至 `v0.4.2`（`audit*/**` 零改动，全部单测、差分 / 互通校验与 4 模 `wasm_smoke` stdout SHA-256 不变；`unicode_bidi` 新增 1 条多行 `visual_runs` / L1 一致性回归单测，全仓 100 包 **5,748 / 5,748**）。数据取自各包 `packages/<name>/README.md` 最新实测，均在 `Linux x86_64` 上经 `scripts/bench_compare.py`（`--warmup 1 --rounds 5` 严格交替、stdout SHA-256 逐字节一致）产出。旧版本列为发布时数据（除 `crypto` 外均为 Darwin arm64，跨平台比值仅供参考）；「同机提速」列为同一 `Linux x86_64` 主机上优化前（`f66e02f5`）对优化后的倍数，不受跨平台影响。

| Package | Workload | 旧版 Speedup | 新版 Speedup（Linux x86_64） | 同机提速 | 参考实现 |
| --- | --- | ---: | ---: | ---: | --- |
| `rtp` | RTP 解析 + 封装 | 0.39x | 0.77x | **2.82x** | `webrtc-rs rtp 0.12.0` |
| `rtp` | RTCP 复合包解析 + 封装 | 0.86x | 0.97x | **2.72x** | `webrtc-rs rtcp 0.12.0` |
| `rtp` | SRTP `AES128_CM_HMAC_SHA1_80` | 0.48x | 0.05x | **2.36x** | `webrtc-srtp 0.14.0`（x86_64 AES-NI / SHA-NI） |
| `rtp` | SRTP `AEAD_AES_128_GCM` | 0.49x | 0.07x | **2.80x** | `webrtc-srtp 0.14.0`（x86_64 AES-NI / PCLMULQDQ） |
| `json` | W1 大文档解析 | 0.55x | 0.66x（轻载 **1.03x**） | min 1.56x | `serde_json 1.0.145` |
| `json` | W2 解析 + 过滤变换 + 序列化往返 | 0.56x | 0.67x（**1.06x** vs Go） | **2.17x** | `serde_json 1.0.145` |
| `json` | W3 50k 键解析 + 查找 + RFC 8785 | 0.65x | 0.87x（**1.76x** vs Go） | **1.46x** | `serde_json 1.0.145` |
| `url` | 混合 URL parse + join + serialize | **1.05x** | 0.90x | — | `url 2.5.9` |
| `url` | `URLSearchParams` | 0.97x | 0.86x | — | `url 2.5.9` |
| `url` | 对抗 `adv_idn` / `adv_pct` / `adv_join` | 0.75x / 0.57x / 0.54x | **2.14x / 1.10x** / 0.91x | — | `url 2.5.9` |
| `flate` | gzip 解压（5 种可压缩语料，vs Go） | 1.03–1.09x | **1.50–2.65x** | — | Go `compress/gzip` |
| `flate` | gzip 解压（vs `miniz_oxide`） | 0.71–0.78x | 0.47–0.67x | — | `flate2 1.1.11` / `miniz_oxide` |
| `flate` | 压缩 L6 `big16` / `json` / `entropy`（vs `miniz_oxide`） | 1.04 / 1.15 / 7.96x | **1.05 / 1.26 / 4.36x** | — | `flate2 1.1.11` / `miniz_oxide` |
| `flate` | CRC-32 + Adler-32（vs `miniz_oxide`） | 0.40–0.49x | 0.18–0.34x | — | `crc32fast` AVX2 + `pclmulqdq` |
| `wasm` | W1 全解码 | 0.25x | 0.66x（min 0.91x） | **3.3–3.5x** | `wasmparser 0.221.3` |
| `wasm` | W2 规范校验 | 0.28x | **1.09x** | **3.7–4.1x** | `wasmparser 0.221.3` |
| `wasm` | W3 重编码 + WAT | **1.24x** | **2.38x** | **1.5–2.4x** | `wasm-encoder` + `wasmprinter 0.221.3` |
| `crypto` | NIST P-256 ES256 签名 + 验签 | 0.03x | 0.15x | **5.00x** | Go stdlib |
| `crypto` | NIST P-256 ECDH | 0.03x | 0.11–0.12x | **3.67–4.35x** | Go stdlib |
| `crypto` | NIST P-256 公钥校验 | 0.09x | 0.29–0.44x | **3.22–4.88x** | Go stdlib |
| `crypto` | ChaCha20-Poly1305 | 0.44x | 0.88x | **2.00x** | Go `x/crypto` |
| `crypto` | Ed25519 签名 + 严格验签 | 0.16x | 0.28x | **1.75x** | Go stdlib |
| `crypto` | AES-256-GCM 64 KiB / 256 B 小包 | 0.12x / 0.06x | 0.17x / 0.09x | **1.42–1.63x** | Go stdlib（AES-NI + CLMUL） |
| `brotli` | Web HTML/CSS/JS/JSON | 0.73x | 0.86x | — | `brotli 7.0.0` |
| `brotli` | WOFF2 字体载荷 | 0.73x | 0.62x | — | `brotli 7.0.0` |
| `brotli` | 小包批量 | **1.61x** | **1.13x** | — | `brotli 7.0.0` |
| `unicode_bidi` | Pure LTR 快路径 | **1.08x** | **2.73x** | — | `unicode-bidi 0.3.18` |
| `unicode_bidi` | Mixed 阿/希/英 | 0.83x | **1.49x** | — | `unicode-bidi 0.3.18` |
| `unicode_bidi` | Deep 嵌套隔离 | 0.91x | **1.06x** | — | `unicode-bidi 0.3.18` |
| `unicode_bidi` | 逐行 `visual_runs` + `reorder_line` | 0.70x | **1.45x** | — | `unicode-bidi 0.3.18` |

如实说明：`crypto` 的「旧版」列为同一 `Linux x86_64` 主机上 `v0.4.1` 的比值（包 README 未记录绝对计时，主榜 `crypto` 行仍为 Darwin arm64 历史数据）。`json` 复测时主机有较重并发负载（W1 中位数 824.669 ms vs Rust 540.749 ms，轻载时 368.86 ms vs 378.61 ms = 1.03x）。`url` 在 `Linux x86_64` 上模板语料比值低于旧 Darwin 数据（0.90x / 0.86x），对抗语料 `adv_ipv6`（0.75x）、`adv_setters`（0.78x）、`adv_query_sort`（0.69x）仍落后。`rtp` SRTP 与 `crypto` AES-GCM / SHA-2 的绝对比值由参考实现在 x86_64 上使用 AES-NI / PCLMULQDQ / SHA-NI 硬件指令决定（纯 Pion QBE 输出 0 条硬件加密 / SIMD 指令，`objdump -d` 已确认）；`flate` CRC-32 与 gzip 解压对 `miniz_oxide` 的差距同样来自 `crc32fast` 的 AVX2 + `pclmulqdq` 路径（标量 CRC-32 约占 gzip 解压 35–45%）；`brotli` WOFF2（0.62x）与对 C `libbrotlidec 1.1.0 -O3`（0.43–0.62x）仍落后。上述剩余 `< 1.0x` 项已通过反汇编定位，对接 `pionc` 编译器侧优化。

## Tier A 优化波次 2（8 生态包）

本波对 8 个生态包做热路径专项优化：`promql` / `lua` / `svg` / `decimal` / `template` / `fts` / `protobuf` 升至 `v0.1.1`，`crdt` 升至 `v0.2.1`（`audit*/**` 与 `proofs/**` 零改动；`decimal` / `crdt` / `fts` / `protobuf` 四个含 Lean 4 证明的包 `pionc extract-lean` 输出与发布前基线逐字节一致；`promql` 新增 1 条正则快路径 / 回退一致性回归单测，全仓 100 包 **5,749 / 5,749**）。数据取自各包 `packages/<name>/README.md`；除 `fts`（README 未注明平台）外均为 `Linux x86_64` 同机复测，`crdt` 旧版数据同为 `Linux x86_64`（另一台主机），其余旧版为 Darwin arm64，跨平台比值仅供参考。

| Package | Workload | 旧版 Speedup | 新版 Speedup | 同机提速 | 参考实现 |
| --- | --- | ---: | ---: | ---: | --- |
| `promql` | W1 解析 + 规范 `String()` | 0.72x | **4.60x** | — | Go `prometheus v0.302.1` |
| `promql` | W2 选择器解析 + 标签抽取 | 0.40x | **3.50x** | — | Go `prometheus v0.302.1` |
| `promql` | W3 内存时序求值 | **2.64x** | **6.10x** | — | Go `promql.Engine` + `teststorage` |
| `lua` | W1 Sieve + Fib + 表排序 | 0.23x | **1.06x** | **4.55x** | `gopher-lua v1.1.1` |
| `lua` | W2 闭包 + 元表 OOP + 模式 | 0.67x | **1.35x** | **1.50x** | `gopher-lua v1.1.1` |
| `lua` | W3 编译 + 新建沙箱（公平配置 / Go 全库） | **2.36x / 3.53x** | **4.99x / 11.26x** | — | `gopher-lua v1.1.1` |
| `svg` | W1a 路径解析 + 包围盒（同算法 / vs `kurbo`） | 0.47x / 0.66x | 0.90x / **1.41x** | — | `svgtypes 0.15.3` / `kurbo` |
| `svg` | W2 图标 DOM | 0.55x | 0.54x | — | `roxmltree 0.20.0` + `svgtypes` |
| `svg` | W3a 图标优化 | 0.65x | 0.96x | — | `roxmltree` + `svgtypes` |
| `decimal` | 解析 + 格式化 | 0.81x | 1.00x | 1.26x | `rust_decimal 1.37.2` |
| `decimal` | 账单算术流 | 0.60x | 0.56x | 1.28x | `rust_decimal 1.37.2` |
| `decimal` | 排序 + 聚合 + 舍入 | 0.36x | 0.76x | **1.84x** | `rust_decimal 1.37.2` |
| `crdt` | `text_w1`（vs `yrs` / `y-octo`） | **13.58x** / 0.92x | **25.17x** / 0.81x | — | `yrs` / `y-octo` |
| `crdt` | `append_200k`（vs `yrs` / `y-octo`） | **1.11x / 1.36x** | **3.05x / 4.20x** | — | `yrs` / `y-octo` |
| `crdt` | `tombstone_50k`（vs `yrs` / `y-octo`） | 0.85x / 0.22x | **68.73x / 4.04x** | 51.2 s → 208 ms | `yrs` / `y-octo` |
| `crdt` | `trace_automerge`（vs `yrs` / `y-octo`） | **5.19x** / 0.79x | **23.58x / 1.09x** | **5.29x** | `yrs` / `y-octo` |
| `crdt` | `remote_apply`（vs `yrs` / `y-octo`） | 0.51x / 0.67x | 0.77x / **1.15x** | **2.42x** | `yrs` / `y-octo` |
| `template` | HTML 页面 SSR | 0.77x | **1.33x** | — | `minijinja 3.1.0` |
| `template` | AI Agent Prompt 渲染 | **1.39x** | **1.27x** | — | `minijinja 3.1.0` |
| `template` | 编译 + 渲染端到端 | **1.52x** | 0.66x | — | `minijinja 3.1.0` |
| `template` | `bench_attr_lookup_100k` / `bench_loop_200k` | 0.55x / 0.67x | **1.95x / 1.37x** | — | `minijinja 3.1.0` |
| `fts` | 10k 文档 + 30 查询（vs C FTS5） | 0.71x | **1.84x** | — | SQLite FTS5 |
| `fts` | 10k 文档 + 600 查询（vs C FTS5） | 0.87x | **6.07x** | — | SQLite FTS5 |
| `protobuf` | Span 批量解码（vs Rust / Go） | 0.47x / 0.37x | **1.16x / 1.81x** | ~4.0x | `prost` / Go `protowire` |
| `protobuf` | Span 批量编码（vs Rust / Go） | 0.47x / 0.43x | 0.72x / 0.72x | ~1.6x | `prost` / Go `protowire` |
| `protobuf` | packed 往返（vs Rust / Go） | 0.91x / 0.86x | 0.89x / **1.17x** | — | `prost` / Go `protowire` |
| `protobuf` | `DynamicMessage` 全部 7 项（vs Go） | 0.85–2.03x | **1.06–3.92x** | — | Go `dynamicpb` / `protojson` |

如实说明：「同机提速」只列包 README 给出同机前后对比的项，其余为跨平台新旧比值。本轮复测主机负载较重、参考实现的绝对计时普遍高于旧 Darwin 数据（如 `promql` Go W1 P95 1432 ms、`template` Rust SSR P95 1372 ms、`fts` C FTS5 中位数 115 / 920 ms），比值含主机噪声。仍落后项：`template` 编译 + 渲染端到端 0.66x（逐次 AST 分配）与链式字符串过滤器 0.81–0.95x；`svg` W2 0.54x（含完整 CSS 层叠）；`decimal` 账单算术 0.56x 与排序 0.76x（`val struct` / `Result` 装箱与软件 64×64→128 乘法）；`crdt` `text_w1` 对 `y-octo` 0.81x、`remote_apply` 对 `yrs` 0.77x；`protobuf` Span 编码 0.72x 与 packed 往返对 Rust 0.89x（标量字节拷贝，Rust / Go 下沉为 SIMD `memcpy`）。新版 README 未记录峰值 RSS 的包（`promql` / `lua` / `decimal` / `template`），总榜 RSS 列记为 `—`。

## Tier A 优化波次 3（8 生态包）

本波对 8 个生态包做热路径专项优化，全部升至 `v0.1.1`（`audit*/**` 与 `proofs/**` 零改动；`resp` / `effect` / `jq` / `csp` 四个含 Lean 4 证明的包 `pionc extract-lean` 输出与发布前基线 `01ef1b7e` 逐字节一致；全仓 100 包 **5,749 / 5,749**）。数据取自各包 `packages/<name>/README.md`，新版均为 `Linux x86_64` 同机复测；旧版除 `bzip2`（`Linux x86_64`，另一台主机）外为 Darwin arm64，跨平台比值仅供参考。

| Package | Workload | 旧版 Speedup | 新版 Speedup | 同机提速 | 参考实现 |
| --- | --- | ---: | ---: | ---: | --- |
| `jsonschema` | W1 MCP 工具调用批量 | 0.69x | **1.51x** | — | Rust `jsonschema 0.29.1` |
| `jsonschema` | W2 清单 / 工作流批量 | 0.76x | **1.36x** | — | Rust `jsonschema 0.29.1` |
| `jsonschema` | W3 编译 + 校验 E2E | **1.04x** | **1.27x** | — | Rust `jsonschema 0.29.1` |
| `jsonschema` | W1 / W2 稳态校验斜率 | 0.29x / 0.27x | 0.56x / 0.41x | — | Rust `jsonschema 0.29.1` |
| `jsonschema` | 对抗 a1–a5 | 0.51–0.89x | 0.40–**1.09x** | — | Rust `jsonschema 0.29.1` |
| `xml` | DOM indexed / 公开 `Node` API | 0.81x / 0.58x | 0.74x / 0.41x | — | `roxmltree 0.21.2` |
| `xml` | 流式拉取解析（含 Namespaces 1.0） | 0.67x | 0.49x | — | `quick-xml 0.42.0` |
| `xml` | 结构化序列化 | 0.87x | 0.86x | — | `quick-xml 0.42.0` |
| `xml` | 对抗 11 项（Pion 领先项数 / 最高倍率） | 5 项 / 129.32x | 5 项 / **614.05x** | — | `roxmltree` / `quick-xml` |
| `resp` | W1 RESP3 流式解码 | 0.94x | **1.66x** | **2.08x** | `redis-protocol 6.0.0` |
| `resp` | W2 管道编解码往返 | 0.75x | **2.37x** | **3.64x** | `redis-protocol 6.0.0` |
| `resp` | W3 Cluster `key_slot` + 重定向 | 0.67x | 0.88x | **1.62x** | `redis-protocol 6.0.0` |
| `effect` | W1 有界队列乒乓（vs Go） | 0.95x | 0.79x | — | Go goroutine / channel |
| `effect` | W2 虚拟时钟定时器（vs Go） | 0.39x | 0.27x | — | Go 最小堆 |
| `effect` | W3 结构化扇出汇合（vs Go） | 0.93x | **1.13x** | — | Go goroutine / channel |
| `jq` | W1 10k 事件聚合 | 0.57x | **1.19x** | — | Go `gojq v0.12.17` |
| `jq` | W2 深层 `\|=` 改写 | **1.61x** | **3.04x** | — | Go `gojq v0.12.17` |
| `jq` | W3 端到端编译 + 求值 | **1.24x** | **2.56x** | — | Go `gojq v0.12.17` |
| `jq` | 探针 B0–B7 | 0.92–467.46x | **1.14–610.75x** | — | Go `gojq v0.12.17` |
| `csp` | CSP3 解析 + 评估 | 0.68x | **1.07x** | — | Rust CSP3 + `url 2.5.9` |
| `csp` | CORS 预检 + 响应 + Origin | 0.63x | **1.25x** | — | Rust CORS + `url 2.5.9` |
| `pdf` | 100 页矢量 + 文本报表 | 0.64x | 0.44x | **1.14x** | `pdf-writer 0.12.1` + `flate2` |
| `pdf` | RGBA 导出 `/FlateDecode` | 0.98x | 0.81x | ~1.03x | `pdf-writer 0.12.1` + `flate2` |
| `pdf` | RGBA 导出 `/RunLengthDecode` | 0.58x | 0.75x | **1.51x** | `pdf-writer 0.12.1` |
| `bzip2` | L6 压缩 | 0.41x | 0.71x | **3.03x** | `bzip2 0.6.1`（`libbz2-rs-sys 0.2.7`） |
| `bzip2` | L6 解压 | 0.68x | 0.90x | **1.33x** | `bzip2 0.6.1`（`libbz2-rs-sys 0.2.7`） |

如实说明：「同机提速」只列包 README 给出同机前后对比的项（`resp` / `pdf` / `bzip2`），其余为跨平台新旧比值。本轮复测主机负载较重，参考实现绝对计时普遍高于旧 Darwin 数据，比值含主机噪声（如 `resp` W1 Pion / Rust P95 225 / 299 ms、`bzip2` 解压 Rust P95 1045 ms）。仍落后项：`xml` 全部 4 项主榜（indexed 0.74x、公开 `Node` API 0.41x、流式 0.49x、序列化 0.86x；64-bit 索引与拥有型 `String` 物化 vs Rust 零拷贝借用切片）及对抗 11 项中的 6 项（最慢 100k 兄弟元素 0.49x）；`effect` W1 / W2 对 Go 0.79x / 0.27x（W2 Pion 为完整结构化纤程、Go 为裸最小堆）；`jsonschema` 稳态斜率 0.56x / 0.41x 与对抗 a1 / a2 / a3 / a5；`resp` W3 0.88x（`Option[ClusterRedirect]` 装箱）；`pdf` 三项均落后 `pdf-writer`（报表主要耗时在逐页 `flate` 压缩）；`bzip2` 压缩 0.71x、解压 0.90x。新版 README 未记录峰值 RSS 的包（`jsonschema` / `xml` / `resp` / `jq` / `csp`），总榜 RSS 列记为 `—`。

## Tier A 优化波次 4（8 生态包）

本波对 8 个生态包做热路径专项优化，`base64` / `stun` / `mqtt` / `css` / `lepton` / `preflate` / `git` 升至 `v0.1.1`、`websocket` 升至 `v0.2.1`（`audit*/**` 与 `proofs/**` 零改动；`base64` / `mqtt` / `websocket` / `git` 四个含 Lean 4 证明的包 `pionc extract-lean` 输出与发布前基线 `9c518858` 逐字节一致；全仓 101 包 **5,767 / 5,767**）。数据取自各包 `packages/<name>/README.md`，新版均为 `Linux x86_64` 同机复测；旧版除 `lepton` / `preflate`（`Linux x86_64`）外为 Darwin arm64，跨平台比值仅供参考。

| Package | Workload | 旧版 Speedup | 新版 Speedup | 同机提速 | 参考实现 |
| --- | --- | ---: | ---: | ---: | --- |
| `base64` | `b64_encode`（中位数 vs Rust / Go；min vs Rust / Go） | 0.42x / 0.51x | 0.31x / 0.72x；min 0.20x / 0.70x | 0.57x（min） | Rust `base64` / `data-encoding` / `hex`；Go stdlib |
| `base64` | `b64_decode`（中位数 vs Rust / Go；min vs Rust / Go） | 0.43x / 0.48x | 0.32x / 0.78x；min 0.50x / 0.93x | **1.33x**（min） | Rust `base64` / `data-encoding` / `hex`；Go stdlib |
| `base64` | `url_encode`（中位数 vs Rust / Go；min vs Rust / Go） | 0.43x / 0.54x | 0.41x / 0.99x；min 0.30x / **1.40x** | **1.10x**（min） | Rust `base64` / `data-encoding` / `hex`；Go stdlib |
| `base64` | `url_decode`（中位数 vs Rust / Go；min vs Rust / Go） | 0.42x / 0.47x | 0.45x / **1.13x**；min 0.37x / **1.39x** | **1.56x**（min） | Rust `base64` / `data-encoding` / `hex`；Go stdlib |
| `base64` | `b32_encode`（中位数 vs Rust / Go；min vs Rust / Go） | 0.45x / 0.47x | 0.31x / **1.05x**；min 0.38x / **1.71x** | **1.07x**（min） | Rust `base64` / `data-encoding` / `hex`；Go stdlib |
| `base64` | `b32_decode`（中位数 vs Rust / Go；min vs Rust / Go） | 0.44x / **2.54x** | 0.33x / **3.31x**；min 0.37x / **3.00x** | **1.08x**（min） | Rust `base64` / `data-encoding` / `hex`；Go stdlib |
| `base64` | `hex_encode`（中位数 vs Rust / Go；min vs Rust / Go） | **1.70x** / 0.70x | **1.35x** / **1.07x**；min **1.34x** / **1.31x** | **1.93x**（min） | Rust `base64` / `data-encoding` / `hex`；Go stdlib |
| `base64` | `hex_decode`（中位数 vs Rust / Go；min vs Rust / Go） | **4.59x** / 0.59x | **3.64x** / 0.64x；min **4.18x** / 0.86x | **1.01x**（min） | Rust `base64` / `data-encoding` / `hex`；Go stdlib |
| `stun` | 编码 + 签名 | 0.60x | 0.53x | — | Rust `webrtc-rs/stun 0.8.0` |
| `stun` | 解码 + 验签 | 0.39x | 0.85x | — | Rust `webrtc-rs/stun 0.8.0` |
| `mqtt` | W1 5.0 `PUBLISH` 编解码（vs Rust / Go） | 0.30x / **2.19x** | 0.43x / **14.39x** | **3.66x** | `rumqttc 0.25.1` / Go `paho v0.23.0` |
| `mqtt` | W2 混合报文流式解码 | 0.44x | 0.50x | **3.06x** | `rumqttc 0.25.1` |
| `mqtt` | W2b 5.0 全报文解码 | **2.87x** | **14.76x** | **4.37x** | Go `paho v0.23.0` |
| `mqtt` | W3 `TopicTrie`（旧版 SipHash / foldhash） | **1.23x** / 0.64x | **3.58x**（`rust_trie`） | **5.42x** | 同算法 Rust Trie |
| `css` | `count_tokens` | **1.28x–1.63x** | **1.56x–2.05x** | — | `cssparser 0.35.0` |
| `css` | `tokenize()` | 0.47x–0.52x | 0.33x–0.48x | — | `cssparser 0.35.0` |
| `css` | `parse_stylesheet` | 0.79x–1.18x | **1.14x–2.15x** | — | `cssparser 0.35.0` |
| `css` | `minify` | **1.26x–4.55x** | **2.44x–6.39x** | — | `lightningcss 1.0.0-alpha.72` |
| `websocket` | `big_64k` | 0.15x | 0.11x | 0.83x | Rust `tungstenite 0.26.2` |
| `websocket` | `big_1m` | 0.27x | 0.30x | 0.74x（min 1.03x） | Rust `tungstenite 0.26.2` |
| `websocket` | `big_16m` | **2.58x** | **6.19x** | 0.62x（min 1.24x） | Rust `tungstenite 0.26.2` |
| `websocket` | `text_1m` | 0.44x | 0.58x | **1.21x** | Rust `tungstenite 0.26.2` |
| `websocket` | `big_1m_c4k` | **2.69x** | **3.74x** | 0.72x（min 1.03x） | Rust `tungstenite 0.26.2` |
| `websocket` | `frag_storm` | 0.39x | **1.90x** | **4.39x** | Rust `tungstenite 0.26.2` |
| `websocket` | `tiny_1m` | 0.42x | 0.66x | **1.64x** | Rust `tungstenite 0.26.2` |
| `websocket` | `drip_20k` | **6.25x** | **9.76x** | **1.62x** | Rust `tungstenite 0.26.2` |
| `websocket` | 50,000 帧混合（vs Rust / Go） | 0.58x / **1.04x**（`v0.1.0`） | 0.58x / **2.77x** | — | `tungstenite` / Go `coder/websocket v1.8.14` |
| `lepton` | Baseline 往返（Dropbox Lepton v1 `0xCF 0x84` 对齐） | 0.48x（旧 `LP`） | 0.18x | — | Rust `lepton_jpeg 0.5.8` |
| `lepton` | Progressive 往返（Dropbox Lepton v1 `0xCF 0x84` 对齐） | 0.68x（旧 `LP`） | 0.27x | — | Rust `lepton_jpeg 0.5.8` |
| `lepton` | Baseline 解码（Dropbox Lepton v1 `0xCF 0x84` 对齐） | 0.72x（旧 `LP`） | 0.32x | — | Rust `lepton_jpeg 0.5.8` |
| `preflate` | zlib L1 | 0.51x | **1.21x** | **~1.7x–2.0x** | Rust `preflate-rs 0.7.6` |
| `preflate` | zlib L6 | 0.50x | 0.92x（README 记多轮区间 0.92x–1.10x） | **~1.8x–1.9x** | Rust `preflate-rs 0.7.6` |
| `preflate` | zlib L9 | 0.24x | 0.39x（README 记多轮区间 0.39x–0.42x） | **~1.5x–1.7x** | Rust `preflate-rs 0.7.6` |
| `git` | W1 合成 Packfile | 0.45x | 0.60x | **1.34x** | Rust `gix` |
| `git` | W1 真实 Packfile（旧 6.1 MB / 新 13.9 MB） | 0.50x | 0.48x | **1.14x**（RSS 70.5 → 28.4 MiB） | Rust `gix` |
| `git` | W2 Tree + Commit | 0.54x | 0.52x | **1.60x** | Rust `gix` |
| `git` | W3 index + `pkt-line` | 0.45x | 0.25x | **1.95x** | Rust `gix` |

如实说明：「同机提速」只列包 README 给出同机前后对比的项（`base64` 取 min、`websocket` 取中位吞吐、`git` 取 CPU 时间），其余为跨平台或跨轮次新旧比值。本轮复测主机负载较重，参考实现绝对计时普遍高于旧数据，比值含主机噪声（如 `mqtt` Go W1 中位 2577 ms / min 1872 ms、`base64` 各项中位与 min 相差可达 3 倍）。未提速或回退项：`websocket` 大帧 `big_64k` 较旧版 0.83x、`big_1m` / `big_16m` / `big_1m_c4k` 中位 0.74x / 0.62x / 0.72x（min 1.03–1.24x）；`base64` `b64_encode` 64 轮主测恰逢负载尖峰 0.57x（32 轮复核 min 359.9 vs 361.4 ms，1.00x），`hex_decode` 64 轮 min 仅 1.01x（32 轮复核 1.21x）。仍落后项：`base64` Base64 / Base64URL / Base32 编解码对 Rust 中位 0.31–0.45x；`stun` 0.53x / 0.85x；`mqtt` 编解码对 Rust `rumqttc` 0.43x / 0.50x（`TopicTrie` 本轮无 `foldhash` 对照，与旧 0.64x 不可直接比较）；`css` `tokenize()` 0.33–0.48x；`websocket` `big_64k` 0.11x、`big_1m` 0.30x、`text_1m` 0.58x、`tiny_1m` 0.66x、混合帧 0.58x（vs Rust）；`preflate` L6 0.92x、L9 0.39x；`git` 四项对 `gix` 0.25–0.60x。新版 README 未记录峰值 RSS 的包（`base64` / `stun` / `mqtt` / `websocket` / `lepton` / `preflate`），总榜 RSS 列记为 `—`。

## Tier A 优化波次 5（8 生态包）

本波对 8 个生态包做热路径专项优化，`avro` / `tar` / `email` / `hcl` / `http2` / `graphql` / `jsonpath` 升至 `v0.1.1`、`texmath` 升至 `v0.2.1`（`audit*/**` 与 `proofs/**` 零改动；`tar` / `email` / `hcl` / `http2` / `jsonpath` 五个含 Lean 4 证明的包 `pionc extract-lean` 输出与发布前基线 `0dd1a1b7` 逐字节一致；全仓 101 包 **5,767 / 5,767**）。数据取自各包 `packages/<name>/README.md`，新版均为 `Linux x86_64` 同机复测；旧版为 Darwin arm64，跨平台比值仅供参考。

| Package | Workload | 旧版 Speedup | 新版 Speedup | 同机提速 | 参考实现 |
| --- | --- | ---: | ---: | ---: | --- |
| `avro` | W1 二进制编码 + 解码往返 | 0.73x | **1.16x** | — | Go `hamba/avro/v2 v2.28.0`（动态 `map[string]any`） |
| `avro` | W2 Schema 演进批量解码 | 0.71x | **1.23x** | — | Go `hamba/avro/v2 v2.28.0`（动态 `map[string]any`） |
| `avro` | W3 `.avro` OCF deflate 写 + 读 | 0.68x | **1.48x** | — | Go `hamba/avro/v2 v2.28.0`（动态 `map[string]any`） |
| `avro` | W1 / W2 / W3（vs typed `struct`） | 0.31x / 0.33x / 0.37x | 0.50x / 0.35x / 0.77x | — | Go `hamba/avro/v2 v2.28.0`（typed `struct`） |
| `tar` | 混合全量读 + FNV-1a（vs Go / Rust） | **1.25x** / 0.95x | **1.53x** / **1.05x** | — | Go `archive/tar` / Rust `tar 0.4.46` |
| `tar` | 混合写（vs Go / Rust） | 0.90x / 0.66x | **2.04x** / 0.55x | — | Go `archive/tar` / Rust `tar 0.4.46` |
| `tar` | 对抗：写 64 MiB 单文件 ×10（vs Go） | 0.44x | 0.56x | — | Go `archive/tar`（峰值 RSS 194.0 → **130.0 MiB**） |
| `tar` | 对抗：写 4,000 PAX 记录 / 头（vs Go） | 0.80x | **1.46x** | — | Go `archive/tar` |
| `tar` | 对抗：头扫描 4,000 PAX 记录 / 头（vs Go） | **1.08x** | **1.15x** | — | Go `archive/tar` |
| `email` | W1 多部分 MIME 解析 | 0.52x | 0.68x | — | Rust `mail-parser 0.9.4` |
| `email` | W2 地址列表 + 日期解析 | **1.73x** | **5.46x** | — | Go `net/mail` |
| `email` | W3 DKIM Ed25519 签名 / 验签往返 | 0.21x | 0.24x | — | Go `go-msgauth v0.7.0` |
| `hcl` | W1 大配置解析 + AST 遍历 | 0.71x | **2.28x**（min **1.44x**） | — | Go `hashicorp/hcl/v2 v2.23.0` |
| `hcl` | W2 `EvalContext` 求值 | **3.08x** | **8.20x**（min **5.64x**） | — | Go `hashicorp/hcl/v2 v2.23.0` |
| `hcl` | W3 `format_hcl` 规范格式化 | **1.37x** | **7.00x**（min **4.76x**） | — | Go `hashicorp/hcl/v2 v2.23.0` |
| `http2` | HPACK 解码（vs Rust / Go） | 0.80x / 0.93x | **1.31x** / **2.55x** | — | Rust `h2 0.4.20` / Go `x/net v0.62.0` |
| `http2` | HPACK 编码（vs Rust / Go） | 0.73x / **1.06x** | **1.07x** / **1.55x** | — | Rust `h2 0.4.20` / Go `x/net v0.62.0` |
| `http2` | 混合帧引擎（vs Rust / Go） | 0.87x / **1.03x** | **1.05x** / **2.60x** | — | Rust `h2 0.4.20` / Go `x/net v0.62.0` |
| `texmath` | 10,000 公式 → MathML，Native | **2.30x** | **4.79x** | **2.32x** | Node `KaTeX v0.19.1` |
| `texmath` | 同上，Wasm32 `--release` | 0.78x | **1.67x** | **1.78x**（峰值 RSS 298.05 → 88.84 MiB；`.wasm` 650.7 → 411.1 KB） | Node `KaTeX v0.19.1` |
| `graphql` | W1 大型 SDL 解析（vs Rust / Node） | **1.34x** / **1.93x** | **2.74x** / **5.39x** | — | `apollo-parser 0.8.4` / `graphql-js 16.10.0` |
| `graphql` | W2 查询解析 + 静态校验（vs Rust / Node） | **1.85x** / 0.80x | **2.51x** / **1.91x** | — | `apollo-parser 0.8.4` / `graphql-js 16.10.0` |
| `graphql` | W3 压缩 + 重解析 + 打印往返（vs Rust / Node） | **1.23x** / **4.64x** | **1.54x** / **9.28x** | — | `apollo-parser 0.8.4` / `graphql-js 16.10.0` |
| `jsonpath` | W1 复杂 JSONPath 编译 + 查询 | **3.93x** | **2.85x** | **1.13x** | Rust `serde_json_path 0.7.2` |
| `jsonpath` | W2 预编译热路径 | 0.56x | 0.85x（README 记多轮区间 0.85x–1.19x） | **2.32x** | Rust `serde_json_path 0.7.2` |
| `jsonpath` | W3 Patch 往返 | 0.75x | 0.80x（min **1.27x**） | **1.76x** | Rust `json-patch 4.2.0` |

如实说明：「同机提速」只列包 README 给出同机前后对比的项（`texmath` 取中位数、`jsonpath` 为对优化前基线 `a23340d5` 的中位数），其余为跨平台新旧比值。本轮复测主机负载较重，参考实现绝对计时普遍高于旧 Darwin 数据且中位数与 min 相差较大，比值含主机噪声：`hcl` 的 `go_hcl` 中位 / min 为 2893 / 1631 ms、1030 / 553 ms、1562 / 934 ms，按 min 计 `hcl` 三项为 **1.44x / 5.64x / 4.76x**（已在表中并列）；`graphql` W2 Pion 中位 / min 为 324 / 183 ms、`rust_apollo` 813 / 585 ms；`tar` 对抗写 64 MiB 三方绝对耗时均为旧数据的 9–14 倍。`hcl` 峰值 RSS 在 W2 / W3 由 3.00 / 2.56 MiB 增至 11.09 MiB（跨平台，仍低于 Go）。`graphql` 新版 README 删去了旧版 Wasm32 对 `graphql-js` 的落后说明（Wasm32 解析 1.3–1.8× 慢于 `graphql-js`），本轮未复测 Wasm32，该说明仍以 `audit/scripts/perf.py` 旧结论为准。仍落后项：`email` W1 0.68x（Rust `mail-parser` 借用零拷贝切片）、W3 0.24x（约 98.5% 耗时在 `crypto` 纯 Pion Ed25519）；`tar` 写对 Rust 0.55x、对抗写 64 MiB 对 Go 0.56x / 对 Rust 0.90x、100k 小文件写对 Rust（898.6 vs 326.7 ms）；`avro` 对 Go typed `struct` 0.35–0.77x；`jsonpath` W2 / W3 中位 0.85x / 0.80x（vs Rust）。新版 README 未记录峰值 RSS 的包（`http2`），总榜 RSS 列记为 `—`。

## Tier A 优化波次 6（8 生态包，Tier A 收官）

本波对 8 个生态包做热路径专项优化，`json5` / `icc` / `hls` / `ical` / `csv` / `graph` 升至 `v0.1.1`、`webp` / `toml` 升至 `v0.2.1`，Tier A 性能优化 6 波 48 个包至此全部收官（`audit*/**` 与 `proofs/**` 零改动；`json5` / `ical` / `graph` 三个含 Lean 4 证明的包 `pionc extract-lean` 输出与发布前基线 `1af921f8` 逐字节一致；全仓 101 包 **5,767 / 5,767**）。数据取自各包 `packages/<name>/README.md`，新版均为 `Linux x86_64` 同机复测；旧版多为 Darwin arm64（`webp` 编码旧数据为 Linux x86_64），跨平台比值仅供参考。

| Package | Workload | 旧版 Speedup | 新版 Speedup | 同机提速 | 参考实现 |
| --- | --- | ---: | ---: | ---: | --- |
| `json5` | W1 大型带注释 JSON5 解析（vs Rust / Node） | 0.98x / **7.28x** | **1.67x** / **30.15x** | **2.06x** | Rust `json5 =1.3.8` / Node `json5@2.2.3` |
| `json5` | W2 JSON5 → JSON 序列化往返（vs Rust / Node） | 0.84x / **5.08x** | **1.93x** / **16.87x** | **2.90x** | Rust `json5 =1.3.8 + serde_json` / Node `json5@2.2.3` |
| `json5` | W3 Patch + Pointer（vs Rust / Node） | **1.31x** / **2.50x** | 0.71x / **2.71x** | — | Rust `json-patch =4.2.0` / Node `fast-json-patch@3.1.1` |
| `webp` | VP8L 无损解码（vs Go） | **1.18x** | 0.92x（min 1.00x） | **1.06x**（`Ir` −20.0%） | Go `x/image/webp` |
| `webp` | VP8 有损解码（vs Go） | 0.97x | **1.22x** | **1.34x**（`Ir` −24.0%） | Go `x/image/webp` |
| `webp` | VP8X + ALPH 解码（vs Go） | **1.07x** | **1.16x** | **1.11x**（`Ir` −20.7%） | Go `x/image/webp` |
| `webp` | VP8L 无损编码（vs `libwebp -z 4`） | **2.17x** | **5.49x** | **1.99x**（`Ir` −65.4%） | C `libwebp 1.5.0` |
| `toml` | 150.5 KB 配置解析 × 50（vs Rust / Go） | 0.93x / **2.59x** | **1.50x** / **7.99x** | — | Rust `toml 1.2.2` / Go `BurntSushi/toml` |
| `icc` | 解析 + 建变换（4 种 profile，vs 预缓存 `qcms`） | 0.66x–**1.72x** | **1.46x–3.36x** | — | Rust `qcms 0.3.0`（预缓存） |
| `icc` | 1080p RGBA8 Display-P3 → sRGB × 20（vs `qcms`） | 0.84x（标量） | 0.48x（SSE2 `qcms`） | **2.66x**（294.7 MP/s） | Rust `qcms 0.3.0` / `moxcms 0.9.2` |
| `hls` | 主语料 3,500 次解析 | **1.35x** | **2.58x** | — | Rust `m3u8-rs 6.0.1` |
| `hls` | `altbench` 现实语料 300 次解析 | 0.84x | **1.92x** | — | Rust `m3u8-rs 6.0.1` |
| `ical` | W1 `.ics` 解析 + 序列化往返 | **1.57x** | **3.27x** | — | Rust `icalendar 0.16.17` |
| `ical` | W2 复杂 `RRULE` 展开 | **1.68x** | **2.59x** | — | Rust `rrule 0.14.0` |
| `ical` | W3 `RRuleSet` 窗口查询 | 0.93x | **2.51x** | — | Rust `rrule 0.14.0` |
| `csv` | 读 200k 行混合 CSV（vs Go / Rust `StringRecord`） | 0.95x / 0.75x | **1.10x** / 0.75x | — | Go `encoding/csv` / Rust `csv =1.4.0` |
| `csv` | 写 200k 结构化记录（vs Go / Rust） | **1.26x** / 1.00x | **1.51x** / 0.84x | — | Go `encoding/csv` / Rust `csv =1.4.0` |
| `csv` | `narrow.csv` `read_all` 2M × 10（vs Rust `ByteRecord` / Go） | 0.65x / 0.94x | **1.11x** / **1.51x** | — | Rust `csv =1.4.0` / Go `encoding/csv`（峰值 RSS 668.5 → **471.2 MiB**） |
| `graph` | W1 Dijkstra（CSR / DiGraph） | **1.34x** / 0.91x | **1.79x** / **1.38x** | — | Rust `petgraph` |
| `graph` | W2 Tarjan SCC + 拓扑排序（DiGraph） | 0.60x | 0.61x | **1.38x**（154.6 → 111.8 ms） | Rust `petgraph` |
| `graph` | W3 Kruskal MST | **1.27x** | **2.04x** | — | Rust `petgraph` |
| `graph` | W4 CFG 支配树（CSR / DiGraph） | **1.92x** / **1.68x** | **4.43x** / **3.02x** | — | Rust `petgraph` |
| `graph` | 对抗：A10 传递规约（20k 链） / A10b（100k 出星） | **91.46x** / 0.36x | **143.19x** / 0.62x | — | Rust `petgraph` |

如实说明：「同机提速」只列包 README 给出同机前后对比的项（`json5` 为对优化前 `packages/json5` 基线的三方交替轮转中位数、`webp` 为对 `01ef1b7e` 的中位数与 Callgrind 指令数、`icc` 为对标量旧实现的帧吞吐、`graph` W2 为同机前后中位数），其余为跨平台新旧比值。本轮复测主机为共享负载，参考实现绝对计时普遍高于旧 Darwin 数据、部分项中位数与 min 相差较大，比值含主机噪声（如 `hls` 的 `rust_m3u8_rs` 中位 / min 为 752.7 / 541.9 ms、`ical` W2 的 `rust_rrule` 为 125.0 / 69.5 ms）。仍落后的项：`json5` W3 Patch + Pointer 0.71×、A2 17 位浮点解析 0.76×、A3 / A4 / A5 0.39–0.63×，A6 在 `Array` 对象上重复 `pointer_get` 为 O(k) 线性扫描（29.0 s，应改用 `ObjectIndex`）；`webp` VP8L 无损解码中位 0.92× Go（min 489.3 vs 491.1 ms 持平，审计 bench 记 1.20–1.26×），编码产物比 `libwebp -z 4` 大约 11.6%；`icc` 1080p 帧变换为纯标量 SWAR，对 x86_64 SSE2 `qcms` / SIMD `moxcms` 为 0.48× / 0.45×；`csv` 除 `trim_comment` 与 `narrow` 外各读语料仍为 Rust `ByteRecord` 的 1.8–2.2 倍耗时；`graph` W2 SCC + 拓扑 0.61×（CSR 0.46×）与建图 0.33–0.42×（`DiGraph::add_edge` 逐次装箱开销），A10b 出星传递规约 0.62×。

## 各包明细

### markdown

参考实现：Rust [`pulldown-cmark`](https://github.com/pulldown-cmark/pulldown-cmark)（`cargo build --release`，`opt-level = 3`，`lto = "thin"`，基准用 `0.13.6`）。`v0.2.1`（P49 性能优化）由 `AFK-surf/pion@a62689d5` 构建，`warmup=1`、`rounds=5`。详见 [`packages/markdown/README.md`](packages/markdown/README.md)。

#### Markdown v0.5.1 · HTML 渲染

Linux x86-64，AMD Ryzen 7 PRO 8845HS。Pion `1c9c44f7d3a92360c327e982129c0a49d164cedf` release，基线为 `pion-packages@2ae076c`。Rust 1.100.1 release，`pulldown-cmark =0.13.6`，thin LTO。用 `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 3` 运行 `scripts/bench_compare.py`，预热 1 轮，三方交替 31 轮，计入读文件和输出 HTML。采样前后一分钟负载为 9.35 和 9.47，机器上有其他任务。倍率为 Rust 中位数除以对应实现中位数。

| 输入 | 实现 | 中位数 (ms) | 最小值 (ms) | P95 (ms) | MB/s | 峰值 RSS (MiB) | 相对 Rust |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| CommonMark 0.31.2 `spec.txt` × 12 | Rust | 15.994 | 15.064 | 18.599 | 153.71 | 14.76 | 1.00× |
| CommonMark 0.31.2 `spec.txt` × 12 | Pion 0.5.0 | 15.296 | 14.192 | 16.747 | 160.72 | 13.40 | 1.05× |
| CommonMark 0.31.2 `spec.txt` × 12 | Pion 0.5.1 | 14.656 | 13.547 | 16.589 | 167.73 | 13.46 | 1.09× |
| Mixed GFM | Rust | 27.216 | 23.457 | 32.057 | 91.98 | 25.87 | 1.00× |
| Mixed GFM | Pion 0.5.0 | 24.174 | 21.534 | 26.928 | 103.55 | 24.21 | 1.13× |
| Mixed GFM | Pion 0.5.1 | 23.374 | 19.248 | 24.523 | 107.10 | 19.78 | 1.16× |
| Math + GFM | Rust | 129.203 | 124.638 | 179.516 | 123.91 | 153.50 | 1.00× |
| Math + GFM | Pion 0.5.0 | 270.106 | 255.273 | 423.016 | 59.27 | 236.50 | 0.48× |
| Math + GFM | Pion 0.5.1 | 112.984 | 105.952 | 178.105 | 141.70 | 119.12 | 1.14× |

三方各轮的标准输出逐字节一致。CommonMark 语料取官方 `spec.txt` 从 `# Introduction` 起的正文，保留末尾换行，用一个 LF 连接 12 份。另两组使用 `packages/markdown/bench/run_bench.sh` 的 `gfm` 和 `math` 生成器。

- CommonMark 0.31.2 `spec.txt` × 12，输入 2,458,295 B，输出 2,690,436 B，SHA-256 `a72cc1c4e54ce0990a10f277818f85a5e87db112e86b0bc84844b3c0ec54620a`。
- Mixed GFM，输入 2,503,227 B，输出 4,976,832 B，SHA-256 `eb0ade9169dfd54fc25a08adb046413fa61bfb44182c6fd0a7310bb8aaf7eba3`。
- Math + GFM，输入 16,009,895 B，输出 33,492,192 B，SHA-256 `bebdf574a6c475a8323569b13e163b0eb289148ca935e4fc1b444fbac224ed20`。

数学输入在关闭脚注、两种 frontmatter 和自动链接时，由 `to_html_pulldown_extended` 直接输出 HTML，省去完整事件数组及复制。按文档复用美元符号索引，按源位置向前查找闭合符。单独运行 `--profile=alloc,rc`，数学语料的托管分配从 3,455,291 次降至 68,765 次，分配量从 212.30 MB 降至 56.18 MB。三组中位耗时分别降低 4.2%、3.3%、58.2%，CommonMark 峰值 RSS 增加 0.06 MiB，另两组分别减少 4.43 和 117.38 MiB。

#### Markdown v0.5.0 · 数学和序列化

Linux x86-64、AMD Ryzen 7 PRO 8845HS。Pion `974cc451558060e28affaa6d83adeececbb50a2f` release 与 Rust `1.100.0` release（`pulldown-cmark =0.13.6`，thin LTO）处理同一份 `16,009,895 B` 混合 GFM 与 TeX 语料。`sh packages/markdown/bench/run_bench.sh math` 使用 `scripts/bench_compare.py`，预热 1 轮、严格交替 5 轮，校验未经归一化的 stdout。共享主机上 Pion HTML 的尾延迟波动较大。

| 工作负载 | 实现 | 中位数 (ms) | 最小值 (ms) | P95 (ms) | 吞吐 (MB/s) | 峰值 RSS (MiB) | 相对 Rust |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 解析数学并渲染 HTML | Rust | 271.798 | 248.249 | 310.306 | 58.90 | 150.06 | 1.00× |
| 解析数学并渲染 HTML | Pion | 410.095 | 381.895 | 715.228 | 39.04 | 226.22 | 0.66× |
| 解析数学并序列化 Markdown | Pion | 577.399 | 454.603 | 682.486 | 27.73 | 197.45 | — |

- HTML 输出 `33,492,192 B`，两边逐字节一致。SHA-256 `bebdf574a6c475a8323569b13e163b0eb289148ca935e4fc1b444fbac224ed20`。
- Markdown 输出 `15,980,447 B`，各轮逐字节一致。SHA-256 `c67a9a09940d19bd7f595c8f0a78d12551582182c59cc637d06cd132ec270729`。
- 独立的 `markdown/to_markdown_doc` 微基准先解析 `52,430 B` 文档，再对同一个 AST 计时。5 个样本的中位数为 `0.461 ms`，最小值 `0.414 ms`，P95 `0.517 ms`，按源文档大小折算 `113.68 MB/s`。

#### Markdown v0.6.0 · 零 AST 纯文本与流式解析

Linux x86-64、Intel Xeon Platinum 8581C（轻负载主机，采样前后 1 分钟负载 3.41 / 3.88，进程绑定 CPU 3）。Pion `AFK-surf/pion@1c9c44f7`（CI 固定版本）release。
`sh packages/markdown/bench/run_stream_bench.sh`（`ROUNDS=21`）用 `scripts/bench_compare.py` 预热 1 轮、严格交替 21 轮，同一二进制两种模式，校验完整 stdout。
语料是生成的 `20,716 B` 技术文档（18 节，每节标题、中英混排含链接与行内代码的段落、Rust 代码块、对齐表格，共 72 个顶层块）。
基线就是 v0.5.1 的做法：`to_plain_text` 原本即 `parse_document(...).plain_text(...)`（保留不变），流式场景原本每步调用 `parse_document_extended`。

| 工作负载 | 实现 | 中位数 (ms) | 最小值 (ms) | P95 (ms) | 单次 | 吞吐 (MB/s) | 峰值 RSS (MiB) | 相对基线 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `to_plain_text` `max_chars: 120` + 占位符，200 次 | 建树再提取 | 64.145 | 58.312 | 72.818 | 320.7 µs | 64.59 | 3.84 | 1.00× |
| 同上 | 零 AST 直出 | 15.409 | 14.190 | 19.560 | 77.0 µs | 268.88 | 3.86 | **4.16×** |
| `to_plain_text` 全文，200 次 | 建树再提取 | 92.271 | 79.353 | 106.260 | 461.4 µs | 44.90 | 3.75 | 1.00× |
| 同上 | 零 AST 直出 | 83.805 | 67.488 | 97.712 | 419.0 µs | 49.44 | 4.07 | **1.10×** |
| 流式 150 步（约 138 B/步）× 20 | 每步 `parse_document_extended` | 487.423 | 430.464 | 637.154 | 24.4 ms / 流 | — | 4.12 | 1.00× |
| 同上 | `StreamParser` | 50.558 | 42.783 | 60.215 | 2.5 ms / 流 | — | 2.42 | **9.64×** |

- 预览少 48.736 ms（76.0%），全文少 8.467 ms（9.2%），流式少 436.866 ms（89.6%）。全文提取仍要解析每段行内内容，省下的只是建树和遍历，所以收益小。
- 同一进程内 ABBA 交替 9 轮（`stream_stats`）：一次 150 步的流总耗时 19.474 ms → 1.973 ms（9.9×）；最后 20 步每步 221.75 µs → 12.30 µs（18.0×）；前一步返回的 5,421 个块中，5,220 个在下一步作为同一对象复用（96.3%）。
- 本分支较早的构建（未含每次返回独立 `blocks` 数组）在负载 15–24 的共享 AMD Ryzen 7 PRO 8845HS 上测两次：预览 3.58× / 3.65×，全文 1.48× / 1.31×，流式 13.50× / 12.20×（绝对耗时受负载影响大，不作为主数据）。
- SHA-256：预览 `d124b781142d7ab2070866559be9a5e859048dced44521ac571b8eed531298ad`、全文 `22971049b493b4a158c916fb44683b1313afad3e79bab3c269e30d8a4ba84a66`、流式最终文档序列化 `5bfe20d5cac1da004c44255c77a7c240d62ad9c612050abdb482c7c6c8261dd9`。
- 弱项：全文纯文本只快 9%。流式的尾部是最后一个顶层块加新追加的文本，只有一个持续增长的块（一张长列表、一个长代码块）时每步仍重解析整个块；尾部出现新的链接引用定义、脚注标签集合变化、frontmatter 未闭合时整篇重解析。

#### 历史基准

**1. CommonMark 0.31.2 `spec.txt` × 12（`2,458,295 B` 输入 → `2,690,436 B` HTML）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `rust_pulldown_cmark` | 16.869 | 15.778 | 18.345 | 145.73 | 13.03 MiB | 1.00x (baseline) |
| `pion_markdown`（`to_html_pulldown`） | 20.201 | 18.211 | 21.171 | 121.69 | 12.30 MiB | 0.84x |
| `pion_events`（`parse` + `render_html_pulldown`） | 23.980 | 22.771 | 25.473 | 102.52 | 19.31 MiB | 0.70x |

SHA-256：`a72cc1c4e54ce0990a10f277818f85a5e87db112e86b0bc84844b3c0ec54620a`

**2. Mixed GFM corpus（`2,503,227 B` 输入 → `4,976,832 B` HTML）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `rust_pulldown_cmark` | 19.904 | 19.675 | 20.742 | 125.76 | 24.36 MiB | 1.00x (baseline) |
| `pion_markdown`（`to_html_pulldown`） | 23.326 | 22.677 | 23.943 | 107.31 | 18.44 MiB | 0.85x |
| `pion_events`（`parse` + `render_html_pulldown`） | 29.139 | 28.466 | 29.598 | 85.91 | 35.86 MiB | 0.68x |

SHA-256：`eb0ade9169dfd54fc25a08adb046413fa61bfb44182c6fd0a7310bb8aaf7eba3`

v0.2.0 对照：CommonMark 23.001 ms（0.79x，15.73 MiB）、Mixed GFM 29.847 ms（0.78x，20.05 MiB）。

**3. 三类 O(N²) DoS 消除（`audit/run_audit.sh`）**

| 病态输入 | v0.1.0 | v0.2.0 | v0.2.1（P49） | 与 `pulldown-cmark` 交替基准（P49） |
| --- | ---: | ---: | ---: | --- |
| `nested_strong_emph`（224 KB） | 6,019 ms | 11.3 ms | 8.4 ms | **1.01x**（56 KB） |
| `smart_quotes_nested`（64 KB） | 1,039 ms | 6.8 ms | 5.7 ms | 1.1x |
| `unclosed_comments`（64 KB） | 280 ms | 3.9 ms | 3.5 ms | **1.04x**（128 KB） |

50k 层 `>` 与 32k 层列表 0 SIGSEGV；85,152 例三路差分 `direct != events` 分歧为 0。

落后项：端到端吞吐为 Rust 的 84%–85%（in-process 计算 CommonMark 9.16 ms vs 5.82 ms，Mixed GFM 12.11 ms vs 9.01 ms），峰值 RSS 低于 Rust 6%–24%。包 README 将剩余约 3.1–3.3 ms 计算差距归因于 QBE 标量字节扫描（无 NEON SIMD `memchr`）与 LUT 边界检查消除不跨函数参数传播。

**4. `v0.3.0` 树状 AST 与纯文本提取（Mixed GFM corpus `2,503,227 B`，`warmup=1`、`rounds=5`）**

| Operation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: |
| `to_html_pulldown`（回归复测，同轮 Rust 21.543 ms → 0.91x） | 23.704 | 21.792 | 24.299 | 105.60 | 18.44 MiB |
| `parse_document`（完整树状 `Document` AST） | 35.851 | 34.484 | 36.133 | 69.82 | 33.84 MiB |
| `to_plain_text`（全文，`collapse_whitespace: true`） | 41.174 | 39.394 | 43.375 | 60.80 | 34.88 MiB |
| `to_plain_text`（`max_chars: 120` 预览 + 占位符） | 34.076 | 30.610 | 36.293 | 73.46 | 33.86 MiB |

`pulldown-cmark` 只有事件流、没有树状 AST 与纯文本预览，这一组无同构上游实现，只列 Pion 自身数据。725 / 725 单测；`audit_v030`（0 P0 + 3 P1 + 6 P2 + 1 既有缺陷全部修复）`QUICK=1` **exit 0**；`wasm_smoke` 4 模式 stdout 均为 `639 B`、SHA-256 `dbb0840afd40e42a7fe5c059665a57695ae70099f6f96955722ced80b7a4ec02`。

### texmath

#### v0.3.4 短公式直接写出 MathML

Linux x86_64，Ryzen 7 PRO 8845HS，`pion@4dead7c2`、Rust 1.100.0 / math-core 0.9.0、Node.js 24.22.1 / KaTeX 0.19.1。对照版为 `07ae3ea0` 的 0.3.3。两版均为 release，用同一个编译器。每组用 `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 4`，预热一轮，再逐轮轮换起始顺序。计时包含进程启动、首次输出和 Wasm32 的 Node 宿主。见[复现步骤](packages/texmath/README.md#rust-mathml-comparison)。

**61 行共同语料 × 1,000，7 轮**。52 个不同公式，54 行属于同一分式与根式模板。Pion 和 Rust math-core 的规范化输出逐字节相同，Native 为 2.70×，Wasm32 为 1.88×。规范化后 41,788 B，SHA-256 为 `738416d1c78cae136376f23dccb1bce56e7b064fc58b91f99d93c82c7030992f`。

| 实现 | 中位数 ms | 最小值 ms | P95 ms | ns/op | 峰值 RSS MiB | 同目标 Rust / 本行 | 相对 0.3.3 耗时 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Rust math-core Native | 207.564 | 166.323 | 262.308 | 3402.68 | 2.45 | 1.00× | — |
| Rust math-core Wasm32 | 397.643 | 287.449 | 436.008 | 6518.74 | 67.18 | 1.00× | — |
| Pion 0.3.3 Native | 287.106 | 223.867 | 361.530 | 4706.66 | 2.27 | 0.72× | — |
| Pion 0.3.3 Wasm32 | 661.422 | 541.671 | 744.172 | 10842.98 | 65.47 | 0.60× | — |
| Pion 0.3.4 Native | 76.814 | 48.779 | 81.413 | 1259.25 | 2.30 | 2.70× | -73.25% |
| Pion 0.3.4 Wasm32 | 211.223 | 159.625 | 233.311 | 3462.67 | 63.19 | 1.88× | -68.07% |

**500 行全量 × 20，25 轮**。两版 Pion 与 KaTeX 原始输出逐字节相同，314,336 B，SHA-256 为 `7c3c83901ff427fecac643e702c47cb71e546e8ef1641c429a7b11a57db2e9fa`。Rust 两端输出一致，292,569 B，SHA-256 为 `7744dc45c79202f6f334a698c08be3ffb505f85a07a1920600617f7c33ca110f`。Rust 在间距、重音和矩阵属性上有差异，全量倍率（Native 2.06×、Wasm32 1.29×）仅作**吞吐诊断（throughput diagnostic）**，不计入等价胜负。

| 实现 | 中位数 ms | 最小值 ms | P95 ms | ns/op | 峰值 RSS MiB | 同目标 Rust / 本行 | 相对 0.3.3 耗时 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Rust math-core Native | 47.831 | 36.077 | 58.524 | 4783.13 | 2.55 | 1.00× | — |
| Rust math-core Wasm32 | 177.780 | 142.334 | 216.215 | 17778.02 | 68.22 | 1.00× | — |
| Pion 0.3.3 Native | 73.298 | 52.935 | 90.541 | 7329.77 | 3.43 | 0.65× | — |
| Pion 0.3.3 Wasm32 | 233.120 | 177.469 | 288.732 | 23312.04 | 66.00 | 0.76× | — |
| Pion 0.3.4 Native | 23.196 | 18.247 | 32.143 | 2319.59 | 5.17 | 2.06× | -68.35% |
| Pion 0.3.4 Wasm32 | 137.991 | 107.827 | 200.223 | 13799.13 | 66.47 | 1.29× | -40.81% |
| Node KaTeX | 707.588 | 503.039 | 962.443 | 70758.77 | 80.89 | — | — |

`to_mathml` 对短公式按字节范围预读参数和上下标，直接写入共用的 MathML 外层和表格格式。宏、复杂分组和不支持的输入回到完整解析器。12 条混合公式 × 100 的 `alloc,rc` 剖析中，托管分配 6,591,200 → 3,976,800 B（−39.67%），分配次数 105,900 → 59,700（−43.63%），RC 事件 679,600 → 360,800（−46.91%）。回退可能丢弃已写入的缓冲区，后备分配 1,504,800 → 1,704,400 B（+13.26%）。Wasm32 基准驱动 169.884 → 179.170 KB（+5.47%）。

`texmath_outline` 的 Native 和 Wasm32 release 基准程序在两个版本间分别逐字节相同。10 条公式 × 1,000 的 SVG 端到端对照跑了 25 轮，Native 中位数 178.397 → 179.350 ms（+0.53%），Wasm32 406.275 → 460.725 ms（+13.40%）。追加 51 轮交替采样，Native 147.702 → 145.017 ms（−1.82%），Wasm32 368.157 → 363.487 ms（−1.27%）。两次差值方向相反，程序字节相同，未观察到可归因于代码的性能变化。

参考实现：[`KaTeX`](https://github.com/KaTeX/KaTeX) `v0.19.1`（Node.js `v24.22.2`，`katex.renderToString(..., { output: "mathml" })`）。详见 [`packages/texmath/README.md`](packages/texmath/README.md)。

**KaTeX 兼容性复测（Linux x86_64，`pion@ef54fc95`，10,000 ops）**

| 实现 | 中位数 (ms) | 最小值 (ms) | P95 (ms) | ns/op | 峰值 RSS | 相对 KaTeX |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| KaTeX v0.19.1 | 449.135 | 399.168 | 452.656 | 44913.47 | 78.09 MiB | 1.00x |
| Pion Native | 88.149 | 87.272 | 100.061 | 8814.86 | 3.38 MiB | 5.10x |
| Pion Wasm32 | 252.000 | 208.071 | 256.369 | 25199.95 | 65.95 MiB | 1.78x |

三种实现五轮 stdout 均为 314,336 B，SHA-256 为 `7c3c83901ff427fecac643e702c47cb71e546e8ef1641c429a7b11a57db2e9fa`。

**Rust MathML 对标与 KaTeX 全量复测（基线 `15872cb2`）**

Linux x86_64 / AMD Ryzen 7 PRO 8845HS，`pion@ef54fc95`，Rust `rustc 1.100.1`，Node.js `24.22.1`。每组同机交替轮转，`--warmup 1 --rounds 5`。Wasm32 的计时与 RSS 包含 Node.js 宿主。相对参考吞吐为参考中位数除以该行中位数。

**KaTeX v0.19.1，原始 500 条公式 × 20（10,000 ops）**

| 实现 | 中位数 (ms) | 最小值 (ms) | P95 (ms) | ns/op | 峰值 RSS (MiB) | 相对参考吞吐 | 相对优化前耗时 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Node.js KaTeX v0.19.1 | 486.015 | 444.346 | 531.269 | 48601.55 | 80.39 | 1.00× | — |
| Pion Native，优化前 | 81.193 | 80.286 | 84.819 | 8119.32 | 3.33 | 5.99× | — |
| Pion Wasm32，优化前 | 252.039 | 241.321 | 262.944 | 25203.91 | 67.59 | 1.93× | — |
| Pion Native，优化后 | 72.810 | 72.249 | 73.753 | 7280.98 | 3.34 | 6.68× | -10.33% |
| Pion Wasm32，优化后 | 223.554 | 211.009 | 272.801 | 22355.42 | 68.32 | 2.17× | -11.30% |

原始 stdout 共 314,336 B，所有实现及各轮 SHA-256 均为 `7c3c83901ff427fecac643e702c47cb71e546e8ef1641c429a7b11a57db2e9fa`。

**Rust Native [math-core 0.9.0](https://docs.rs/math-core/0.9.0/math_core/) `--release`，61 条共同语料 × 1,000（61,000 ops）**

共同语料按规范化 MathML 一致筛选。61 行中有 52 条不同公式，54 行属于同一分式与平方根模板的变体。

| 实现 | 中位数 (ms) | 最小值 (ms) | P95 (ms) | ns/op | 峰值 RSS (MiB) | 相对参考吞吐 | 相对优化前耗时 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Rust math-core 0.9.0 | 167.849 | 163.304 | 178.416 | 2751.62 | 2.37 | 1.00× | — |
| Pion Native，优化前 | 403.836 | 375.119 | 418.335 | 6620.26 | 2.32 | 0.42× | — |
| Pion Wasm32，优化前 | 933.357 | 830.728 | 958.920 | 15300.93 | 65.75 | 0.18× | — |
| Pion Native，优化后 | 349.273 | 328.791 | 393.882 | 5725.78 | 2.28 | 0.48× | -13.51% |
| Pion Wasm32，优化后 | 786.554 | 721.874 | 843.702 | 12894.32 | 64.36 | 0.21× | -15.73% |

规范化 stdout 共 41,788 B，所有实现及各轮 SHA-256 均为 `738416d1c78cae136376f23dccb1bce56e7b064fc58b91f99d93c82c7030992f`。规范化在计时结束后进行，保留 MathML 树、属性、显示模式和 LaTeX 注解。原始输出在各个实现自己的全部轮次中也须字节稳定。选集、规范化方法和复现命令见 [texmath README](packages/texmath/README.md#rust-mathml-comparison)。

优化后 Pion Native 用时是 Rust Native 的 **2.08×**。Pion Wasm32 在 Node.js 中运行，用时是 Rust Native 的 **4.69×**，两者运行在不同目标上。KaTeX 全量的 Wasm32 P95 上升 3.75%，峰值 RSS 上升约 0.73 MiB（1.08%），其中位数下降 11.30%。Rust 子集的 Wasm32 P95 和 RSS 均下降。

**剖析与体积**

- 预读复用宏展开的成功结果，普通原子复用已解析结果，跳过空白成功时只返回 `None`。固定 8,192 次，每次 12 条公式的 `cpu,alloc,rc` 剖析中，托管分配字节 1,389,101,056 → 1,013,186,560（-27.06%），分配次数 30,130,176 → 20,692,992（-31.32%），RC 事件 133,136,384 → 108,380,160（-18.59%）。后备分配 125,173,760 B，两个版本相同。
- 洁净 `pionc bench --compare` 的 Native 中位数 71.26 → 57.73 µs（-18.99%），Wasm32 中位数 317.96 → 226.04 µs（-28.91%），单位为每批 12 条公式。
- 在同一源码路径构建，`--release` Wasm32 基准驱动从 169.958 → 166.149 KB（−2.24%），`wasm_smoke` 从 220.935 → 217.135 KB（−1.72%）。

#### Token 去装箱与命令 ID 分发（基线 `6fdce06d1b`）

Linux x86_64 / AMD Ryzen 7 PRO 8845HS，`pion@ef54fc95`，Rust `rustc 1.100.1`，Node.js `24.22.1`。同机依次使用 `--warmup 1 --rounds 5` 严格交替轮转。两种 Wasm32 均由 Node.js 执行，Rust 使用 WASI，Pion 使用自带宿主接口。Wasm32 的计时与 RSS 包括 Node.js 进程。相对吞吐为参考实现中位数除以该行中位数。

**KaTeX v0.19.1，原始 500 行 × 20（10,000 ops）**

| 实现 | 中位数 (ms) | 最小值 (ms) | P95 (ms) | ns/op | 峰值 RSS (MiB) | 相对参考吞吐 | 相对主干耗时 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Node.js KaTeX v0.19.1 | 357.595 | 334.476 | 433.983 | 35759.52 | 79.80 | 1.00× | — |
| Pion Native · 主干 | 75.565 | 71.995 | 114.386 | 7556.48 | 3.33 | 4.73× | — |
| Pion Wasm32 · 主干 | 196.932 | 172.834 | 231.555 | 19693.19 | 65.29 | 1.82× | — |
| Pion Native · Token 去装箱 | 72.686 | 59.594 | 97.959 | 7268.65 | 3.32 | 4.92× | -3.81% |
| Pion Wasm32 · Token 去装箱 | 150.929 | 144.526 | 195.474 | 15092.87 | 66.04 | 2.37× | -23.36% |
| Pion Native · 再加命令 ID | 54.270 | 53.491 | 81.009 | 5426.97 | 3.36 | 6.59× | -28.18% |
| Pion Wasm32 · 再加命令 ID | 158.627 | 142.406 | 185.717 | 15862.69 | 64.81 | 2.25× | -19.45% |
| Pion Native · 最终版 | 66.871 | 48.977 | 79.548 | 6687.15 | 3.36 | 5.35× | -11.50% |
| Pion Wasm32 · 最终版 | 140.977 | 137.177 | 160.789 | 14097.68 | 65.43 | 2.54× | -28.41% |

全部实现的原始 stdout 共 314,336 B，所有轮次 SHA-256 均为 `7c3c83901ff427fecac643e702c47cb71e546e8ef1641c429a7b11a57db2e9fa`。

Native 最终版相对命令 ID 阶段的中位数上升 23.22%，最小值从 53.491 降至 48.977 ms。同一窗口内单独测量全量 Native 时，最终版的中位数为 50.572 ms。

**Rust math-core 0.9.0，61 行共同语料 × 1,000（61,000 ops）**

61 行里有 52 条不同公式，54 行沿用同一分式与平方根模板。此表在各自目标内对照 Rust Native 或 Rust Wasm32，其中两种 Wasm32 共用 Node.js 宿主环境。

| 实现 | 中位数 (ms) | 最小值 (ms) | P95 (ms) | ns/op | 峰值 RSS (MiB) | 相对参考吞吐 | 相对主干耗时 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Rust math-core 0.9.0 Native | 159.180 | 154.979 | 172.761 | 2609.51 | 2.36 | 1.00× | — |
| Rust math-core 0.9.0 Wasm32 (Node.js) | 251.373 | 229.497 | 261.766 | 4120.87 | 64.49 | 1.00× | — |
| Pion Native · 主干 | 352.289 | 331.331 | 555.920 | 5775.23 | 2.38 | 0.45× | — |
| Pion Wasm32 · 主干 | 684.548 | 649.789 | 939.601 | 11222.10 | 64.08 | 0.37× | — |
| Pion Native · Token 去装箱 | 299.799 | 274.150 | 334.676 | 4914.74 | 2.37 | 0.53× | -14.90% |
| Pion Wasm32 · Token 去装箱 | 513.072 | 500.004 | 635.556 | 8411.02 | 64.25 | 0.49× | -25.05% |
| Pion Native · 再加命令 ID | 255.715 | 234.558 | 259.419 | 4192.05 | 2.32 | 0.62× | -27.41% |
| Pion Wasm32 · 再加命令 ID | 472.935 | 460.549 | 495.235 | 7753.03 | 65.01 | 0.53× | -30.91% |
| Pion Native · 最终版 | 240.312 | 217.074 | 249.734 | 3939.55 | 2.37 | 0.66× | -31.79% |
| Pion Wasm32 · 最终版 | 467.231 | 435.723 | 479.529 | 7659.52 | 64.68 | 0.54× | -31.75% |

所有实现的规范化 stdout 共 41,788 B，完整 SHA-256 为 `738416d1c78cae136376f23dccb1bce56e7b064fc58b91f99d93c82c7030992f`。Rust Native 与 Rust Wasm32 的未规范化 stdout 也逐字节一致，SHA-256 为 `d0fccc2c1700e4ad1a7e9d9c94d4d0c02f50bd3bbafc353652170f655e1811dc`。

最终版比主干缩短 **31.79% Native** 和 **31.75% Wasm32** 的中位耗时。其用时仍为同目标 Rust 的 **1.51× Native / 1.86× Wasm32**。本轮 Rust Wasm32 在 Node.js 中的用时是 Rust Native 的 **1.58×**。该比值包含编译目标和宿主环境的共同影响。最终 Pion Wasm32 相对 Rust Native 是 **2.94×**。共同语料的 Pion Native P95 为 555.920 → 249.734 ms（-55.08%）。各阶段最小值和 P95 反映这组样本的波动。

上表采用同一窗口内完整的首轮。追加复测的预检中位数已升至 500.38 ms，KaTeX 端到端波动明显，且任务在全量 Pion 独立参照结束前触及计时截止。该次共同语料的同目标比值为 1.36× Native / 1.94× Wasm32。

**500 行全量 Native 吞吐参照（各自严格校验原始输出，10,000 ops）**

同一份完整输入分别测量。此表仅比较按各自 MathML 输出计量的吞吐，原始字节数和哈希各自稳定，原始 Rust 输出 292,569 B，SHA-256 为 `7744dc45c79202f6f334a698c08be3ffb505f85a07a1920600617f7c33ca110f`。两个 Pion 版本输出 314,336 B，共用上述 KaTeX SHA-256。运算量和计时协议相同。

| 实现 | 中位数 (ms) | 最小值 (ms) | P95 (ms) | ns/op | 峰值 RSS (MiB) | 相对参考吞吐 | 相对主干耗时 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Rust math-core 0.9.0 Native | 33.185 | 32.707 | 34.013 | 3318.46 | 2.55 | 1.00× | — |
| Pion Native · 主干 | 73.020 | 71.373 | 73.455 | 7302.01 | 3.29 | 0.45× | — |
| Pion Native · 最终版 | 50.572 | 49.431 | 51.752 | 5057.20 | 3.36 | 0.66× | -30.74% |

**剖析与 Wasm32 体积**

- Native Callgrind 同一共同语料 3,050 次渲染。指令数从 288,477,472 降至 210,024,615（命令 ID 阶段），最终为 199,561,618（比主干减少 30.82%）。`pion_str_eq` 每条公式约 617 → 283 → 154 次。分类仍比较完整命令拼写，以便在桶内区分碰撞。
- 固定 8,192 批，每批 12 条公式的 `pionc bench --profile=cpu,alloc,rc`，托管分配字节 1,013,186,560 → 711,589,888（-29.77%），次数 20,692,992 → 13,090,816（-36.74%），RC 事件 108,380,160 → 67,780,608（-37.46%）。后备分配保持 125,173,760 B。带插桩的剖析进程峰值 RSS 为 11.13 → 31.33 MiB，发布构建的 RSS 见上表。
- 按单处分配字节数，最终版前四项为 `lexer_next_raw` (104.14 MB)、`parser_parse_group` (57.34 MB)、`parser_parse_atom` (43.91 MB)、`parser_parse_expression` (43.91 MB)。Token 的值结构和解析层的返回值仍有分配。
- 同机 `pionc bench --compare` 的默认迭代设置下，12 公式批次中位数为 Native 65.886 → 40.886 µs（-37.95%），Wasm32 201.015 → 459.004 µs（+128.34%）。固定迭代数后连做三组对照均更快，幅度波动较大，两组长语料表列出了交替轮转的端到端结果。

| 12 公式批次 | Native 中位数 (µs) | Native 耗时变化 | Wasm32 中位数 (µs) | Wasm32 耗时变化 |
| --- | ---: | ---: | ---: | ---: |
| 固定 1,000 次 · 第 1 组 | 91.765 → 66.969 | -27.02% | 193.123 → 141.697 | -26.63% |
| 固定 1,000 次 · 第 2 组 | 102.318 → 45.303 | -55.72% | 140.040 → 135.444 | -3.28% |
| 固定 1,000 次 · 第 3 组 | 61.196 → 58.565 | -4.30% | 161.438 → 111.785 | -30.76% |

| Wasm32 release 产物 | 主干 (KB) | Token 去装箱 (KB) | 再加命令 ID (KB) | 最终版 (KB) | 相对主干 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Pion 基准驱动 | 166.177 | 163.992 | 174.015 | 173.233 | +4.25% |
| Pion `wasm_smoke` | 217.163 | 214.971 | 224.982 | 224.201 | +3.24% |

Rust Wasm32 基准驱动为 364.269 KB。两个驱动各自链接其渲染器和输入输出所需的运行时组件。复现命令见 [texmath README](packages/texmath/README.md#rust-mathml-comparison)。

**v0.2.0：`bench/corpus.txt` × 20 → MathML（SHA-256 一致）**

| Target | `pion-texmath` Median | Peak RSS | `node-katex` Median | `node-katex` Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: |
| Native (`--release`) | 122.69 ms | 3.44 MiB | 282.46 ms | 68.86 MiB | **2.30x** |
| Wasm32（`AFK-surf/pion@69a0189d` 复测） | 343.3 ms | 274.8 MiB | — | — | 0.78x |

落后项：Wasm32 仍为 KaTeX 的 0.78x。在 `AFK-surf/pion@69a0189d` 上复测中位数 343.3 ms、峰值 RSS 274.8 MiB，较此前 `pionc 0.1.0` Wasm 运行时的 654.94 ms / 837.92 MiB / 0.43x 峰值 RSS 降 67%；管道 stdout 完整 314,336 B 零截断，SHA-256 一致。

红队：185/185 单测、168/168 红队、60/60 布局 0 误差、KaTeX 截图语料 108/127（0 合法拒收）、31 项 DoS 0 SIGSEGV / 0 OOM。v0.1.0 历史数据（500 条公式 × 20，101.844 ms vs 227.652 ms，2.24x）见包 README。

### mermaid

参考实现：官方 Node.js [`mermaid`](https://github.com/mermaid-js/mermaid) 12.3.0（配 `linkedom`）与 [`@dagrejs/dagre`](https://github.com/dagrejs/dagre)。详见 [`packages/mermaid/README.md`](packages/mermaid/README.md)。

**v0.5.0 的 21 类图端到端对拍**

在 Linux x86_64 AMD Ryzen 7 PRO 8845HS 上固定单核，每轮交替运行。Pion 使用任务指定的
`974cc451558060e28affaa6d83adeececbb50a2f`，Git 基线为包含原版 Mermaid v0.4.3 的
`06c15528`。交付分支的主干基线 `8aac124f` 将 CI 的编译器更新到 `aaef0a1c`。下列
数字都用前一个编译器实测。Merman 0.12.3 固定为 `e215ec6e6b1f`，复测中其 Rust
驱动使用 release profile 和 `-C lto=no`，通过 `MERMAN_BIN` 传给基准。

```sh
BASE_REF=06c15528 CORE=5 sh packages/mermaid/bench/run_merman_bench.sh
```

65 条 Merman fixture 包括两条恢复的嵌套命名空间和六个新图族，合计 99.2 KB。逐条对拍
AST 的节点、边、命名空间与分组计数，全部匹配。SVG 校验解析 XML、检查所有坐标有限并记录
两个渲染器的 SVG SHA-256。Pion 65 条均通过颜色与活动内容检查。Merman 的
`journey_medium` 输出空画笔，`quadrant_medium` 输出含 `NaN` 的 HSL 画笔，
这两个参考诊断保留在快照报告。计时阶段的两个实现产出相同的结果回执，65 条 SHA-256
为 `d5ac5c7d5321ff46…`，57 条旧语料为 `1133826ebf7a07c8…`。

| 语料 | 实现 | 中位数 (ms) | 最快 (ms) | p95 (ms) | 吞吐 (MB/s) | 峰值 RSS (MB) |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 65 条 × 20 | Merman | 5283.124 | 5062.929 | 5540.713 | 0.38 | 31.59 |
| 65 条 × 20 | Pion v0.5.0 | 482.652 | 396.848 | 650.935 | 4.11 | 5.21 |
| 65 条 × 1 含启动 | Merman | 238.474 | 220.257 | 316.718 | 0.42 | 31.40 |
| 65 条 × 1 含启动 | Pion v0.5.0 | 27.843 | 19.157 | 61.287 | 3.56 | 5.28 |
| 57 条旧语料 × 20 | Merman | 2249.051 | 2134.165 | 2865.469 | 0.83 | 30.40 |
| 57 条旧语料 × 20 | Pion v0.4.3 | 259.024 | 223.213 | 312.359 | 7.22 | 5.07 |
| 57 条旧语料 × 20 | Pion v0.5.0 | 290.815 | 236.084 | 336.751 | 6.43 | 5.19 |

旧语料的两轮共享机墙钟测量方向不同。初轮 479.563 → 359.403 ms（−25.1%），最终轮
259.025 → 290.815 ms（+12.3%）。旧图族再按类型对旧版与新版做同核交替测量，以进程 CPU
时间消除等待调度的开销。15 类中位数之和为 11.165 → 11.172 ms（+0.06%）。
默认主题的画笔与字体直接复用已知有效值，自定义主题仍执行完整白名单校验。
Block 的逐族初测单独偏高，九轮加长交替复测为 11.71 → 11.66 µs（−0.46%）。

| 旧图族 | 用例 | v0.4.3 CPU (µs/组) | v0.5.0 CPU (µs/组) | 变化 |
| --- | ---: | ---: | ---: | ---: |
| flowchart | 30 | 8355.77 | 8422.53 | +0.80% |
| class | 4 | 653.48 | 628.40 | -3.84% |
| state | 2 | 69.43 | 67.58 | -2.67% |
| sequence | 7 | 1176.66 | 1151.33 | -2.15% |
| er | 2 | 398.50 | 386.82 | -2.93% |
| pie | 1 | 22.15 | 22.38 | +1.05% |
| mindmap | 2 | 69.31 | 68.70 | -0.88% |
| journey | 1 | 32.30 | 33.08 | +2.42% |
| timeline | 1 | 24.74 | 24.01 | -2.95% |
| gantt | 1 | 52.55 | 52.84 | +0.56% |
| gitgraph | 1 | 27.11 | 27.42 | +1.16% |
| sankey | 1 | 19.44 | 19.00 | -2.27% |
| quadrant | 1 | 27.29 | 27.16 | -0.48% |
| block | 1 | 13.41 | 14.46 | +7.83% |
| xychart | 2 | 223.01 | 226.53 | +1.58% |

新增与恢复用例的单图端到端耗时来自进程内 5 批中位数，再取 3 次运行中最小的中位数。

| 用例 | Merman (µs/图) | Pion (µs/图) | Pion 吞吐 (图/秒) | Merman / Pion |
| --- | ---: | ---: | ---: | ---: |
| `class_nested_namespaces` | 3479.51 | 78.33 | 12,766 | 44.42× |
| `class_nested_namespaces_large` | 21629.28 | 759.67 | 1,316 | 28.47× |
| `packet_medium` | 15.80 | 13.67 | 73,174 | 1.16× |
| `kanban_medium` | 104.40 | 10.17 | 98,367 | 10.27× |
| `radar_medium` | 57.71 | 12.17 | 82,196 | 4.74× |
| `treemap_medium` | 92.78 | 12.00 | 83,333 | 7.73× |
| `requirement_medium` | 450.76 | 19.67 | 50,849 | 22.92× |
| `c4_medium` | 228.34 | 40.17 | 24,897 | 5.69× |

Packet 最小用例的初轮实测为 Merman 14.2 µs、Pion 16.1 µs，接近两边的计时波动，最终轮为 15.8 与 13.7 µs。

兼容性复测还覆盖官方 Node Mermaid 12.3.0 的 canonical JSON 与 Dagre 3.1.3 的三组布局。
两组的冷启动和稳态 SHA-256 均一致。布局共 750 节点、1,088 条边，两端均通过分层和
有限坐标校验，重叠数为零。

**v0.2.0 对抗头对头（`audit/run_audit.sh`，完整 cluster / 标签 / 平行边布局，SHA-256 一致）**

| Workload | Pion 倍率 |
| --- | ---: |
| `subgraphs 300` | **217.2x** |
| `dense 40` | **110.1x** |
| `wide 2000` | **87.3x** |
| `scc 200` | **82.3x** |

几何质量：与 `dagre` 3.1.3 同框对比 **0/17** 张图存在几何缺陷（v0.1.0 为 14/17 劣于 dagre）；12 组 DoS 0 SIGSEGV；红队 56/63（5 大已实现图类全绿）。

**原 `bench/` 负载（v0.1.0 记录）**

> 稳态（`--iters 50/20`）在单进程内重复计算以摊薄进程启动；冷启动（`--iters 1`）含一次进程启动。包 README 只记录 SHA-256 前 16 位十六进制。

| Workload | Implementation | Median (ms) | Peak RSS | Speedup |
| --- | --- | ---: | ---: | ---: |
| 稳态 Parse + canonical JSON（`--iters 50`，1,120,750 B） | `node-mermaid` | 13,376.880 | 252.36 MiB | 1.00x (baseline) |
| | `pion-mermaid` | 45.997 | 2.72 MiB | **290.82x** |
| 稳态 Layered graph layout（`--iters 20`，442,380 B） | `node-dagre` | 8,041.165 | 318.91 MiB | 1.00x (baseline) |
| | `pion-sugiyama` | 27.840 | 2.88 MiB | **288.84x** |
| 冷启动 Parse + canonical JSON（`--iters 1`） | `node-mermaid` | 381.285 | 108.47 MiB | 1.00x (baseline) |
| | `pion-mermaid` | 8.518 | 2.64 MiB | **44.76x** |
| 冷启动 Layered graph layout（`--iters 1`） | `node-dagre` | 572.356 | 234.11 MiB | 1.00x (baseline) |
| | `pion-sugiyama` | 9.809 | 2.88 MiB | **58.35x** |

SHA-256：稳态 parse `2f819d7bc0dd394d…`，layout `477f544c81534122…`；冷启动 parse `12ff4e02e48548c4…`，layout `a61c633038f51153…`

说明：`node --cpu-prof` 显示该 parse 基准中 `node-mermaid` 约 78–84% 的时间花在 `assignWithDepth`（mermaid 对每个顶点 / 类 / 状态的配置深拷贝），jison 解析本身仅约 2–3%；290x 反映的是「Pion vs 官方 `mermaid` 发行版」端到端，而非纯解析器对比。`dagre` 默认 `ranker: "network-simplex"`（约占其 55% 耗时），Pion 用 longest-path + source tightening。

**v0.4.0 对 Rust `merman` 头对头（`BASE_REF=2c34ac4 CORE=5 sh packages/mermaid/bench/run_merman_bench.sh`，Linux x86_64 AMD Ryzen 7 PRO 8845HS 无其他负载、单核 `taskset` 绑定）**

参考实现：[`merman`](https://github.com/Latias94/merman) 0.12.3（`e215ec6e6b1f`，`--release`，thin LTO）。语料为 merman 自带 `benches/fixtures` 中两库都能渲染且图类一致的 57 条（15 类图，含 front matter 与 stress）；不计 `class_nested_namespaces{,_large}`（嵌套 `namespace`，本包解析报错，属功能缺口）、`frontmatter_indented`（缩进 front matter，merman strict 拒绝、本包接受）与故意非法的 `error_basic`。两边 SVG 不是同一文档（merman 复刻 mermaid DOM / CSS / 字体度量与 front matter 配置，工作量更大）；每个进程只做渲染本身，每条的图类取自首轮渲染，stdout 为每条 `<case>\t<kind>\tok`，SHA-256 `1133826ebf7a07c8…` 三方逐轮一致。

| Workload | Implementation | Median (ms) | Peak RSS | Speedup |
| --- | --- | ---: | ---: | ---: |
| 稳态 20 × 语料 | `merman-rs` | 1,004.426 | 28.81 MiB | 1.00x (baseline) |
| | Pion 优化前（v0.4.0，`2c34ac4`） | 175.016 | 5.23 MiB | 5.74x |
| | Pion 优化后 | 118.785 | 5.04 MiB | **8.46x** |
| 冷启动 1 × 语料 | `merman-rs` | 58.963 | 28.92 MiB | 1.00x (baseline) |
| | Pion 优化前 | 13.051 | 5.20 MiB | 4.52x |
| | Pion 优化后 | 10.492 | 4.93 MiB | **5.62x** |

分阶段（进程内，57 条求和，µs）：parse merman 4695.1 / 优化前 2423.9 / 优化后 1809.2（2.60x）；layout 25663.0 / 2527.8 / 1933.7（13.27x）；render 14298.4 / 2126.7 / 1019.2（14.03x）；端到端 48260.5 / 7581.3 / 5039.1（9.58x，优化 −33.5%）。57 条逐条、逐阶段均不慢于 merman，最接近的是小图表：`quadrant` 1.58x、`journey` 1.67x、`gantt` 1.82x；最紧的阶段是 `gantt_medium` parse（两边均 8.6 µs，持平：dayjs 严格日期解析的读-格式化-比对与多轮 `after` 调度，属逐语句字符串/分配开销而非算法差异）。优化前有 6 个阶段落后 merman。逐条表见包 README。

### time

参考实现：Rust [`jiff`](https://github.com/BurntSushi/jiff) `0.2.46`（`--release` + LTO）与 Go 标准库 `time`（`go1.27.3`）。由 `sh packages/time/audit/run_audit.sh` 测得，typed 与 raw/packed API 并列。详见 [`packages/time/README.md`](packages/time/README.md)。

**W1：RFC 3339 批量解析 + 偏移换算（+09:00）+ 格式化（200,000 timestamps）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_raw`（`parse_rfc3339_slice_raw` + `format_rfc3339_raw_bytes`） | 42.316 | 38.830 | 43.380 | 148.29 | 211.58 | 13.70 MiB | **1.04x** |
| `pion_typed_slice`（`Timestamp::parse_rfc3339_slice` + `write_rfc3339_with_offset`） | 53.546 | 50.739 | 55.898 | 117.19 | 267.73 | 13.70 MiB | 0.82x |
| `pion_typed_split`（`split("\n")` + `Timestamp::parse_rfc3339`） | 53.789 | 53.093 | 69.044 | 116.66 | 268.94 | 22.88 MiB | 0.81x |
| `rust_jiff` | 43.817 | 41.957 | 53.435 | 143.21 | 219.09 | 7.83 MiB | 1.00x (baseline) |
| `go_time` | 52.451 | 50.471 | 53.906 | 119.64 | 262.25 | 24.72 MiB | 0.84x |

SHA-256：`1172c1540ed9d0bc5f41ddce8a7b6253977063fa640aedc9e5eb82000585685f`

**W2：Civil 日历与 epoch 密集计算（2,000,000 ops）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_packed`（`epoch_days_to_packed_date` / `packed_date_*`） | 65.160 | 64.206 | 69.283 | 32.58 | 1.69 MiB | 0.69x |
| `pion_typed`（`Date::from_epoch_days` / `iso_week_date` / `add_days`） | 90.471 | 87.129 | 92.142 | 45.24 | 1.69 MiB | 0.50x |
| `rust_jiff`（calendar `Span`） | 45.257 | 41.739 | 46.963 | 22.63 | 1.75 MiB | 1.00x (baseline) |
| `rust_jiff_sd`（`SignedDuration` days） | 42.219 | 39.172 | 44.832 | 21.11 | 1.75 MiB | 1.07x |
| `go_time` | 77.737 | 72.275 | 79.909 | 38.87 | 4.34 MiB | 0.58x |

SHA-256：`65a54274c38cb0392b001c91e26123de1ddcff28bddec4044e2e9beb72fc5024`

**W3–W5：其余惯用负载**

| Workload | `pion` Median (ms) | `rust_jiff` Median (ms) | `go_time` Median (ms) | `pion` vs `rust_jiff` |
| --- | ---: | ---: | ---: | ---: |
| W3：ISO 8601 `SignedDuration`（200k） | 56.097 | 37.605 | N/A | 0.67x |
| W4：HTTP-date IMF-fixdate（200k） | 63.576 | 43.511 | 71.347 | 0.68x |
| W5：`SignedDuration` + `Timestamp` checked ops（5M） | 577.868 | 74.558 | 70.838 | 0.13x |

落后项：只有 raw API 在 W1 略快于 `jiff`（1.04x）；typed API 为 0.81–0.82x（W1）与 0.50x（W2），W3–W5 为 0.13–0.68x，其中 W5 checked 运算落后最多。W1 峰值 RSS 约为 `jiff` 的 1.7–2.9×。

### toml

参考实现：Rust [`toml`](https://crates.io/crates/toml) `1.2.2`（`--release`，LTO）与 Go [`BurntSushi/toml`](https://github.com/BurntSushi/toml)。合规性来自官方 [`toml-lang/toml-test`](https://github.com/toml-lang/toml-test)（TOML 1.0.0：205/205 valid、474/474 invalid、205/205 encoder）。详见 [`packages/toml/README.md`](packages/toml/README.md)。

**稳态解析：150.5 KB 真实 TOML v1.0.0 workspace / service 配置语料 × 50（`7,526,500 B` 输入，stdout `203 B`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `rust_toml`（1.2.2） | 93.422 | 91.795 | 98.200 | 80.56 | 1868440.00 | 6.92 MiB | 1.00x (baseline) |
| `go_burntsushi` | 262.027 | 257.532 | 369.302 | 28.72 | 5240550.00 | 15.62 MiB | 0.36x |
| `pion` | 100.995 | 86.022 | 113.517 | 74.52 | 2019898.34 | 3.50 MiB | 0.93x |

SHA-256：包 README 只记录了前 16 位十六进制 `96cf0bf395d107be…`，此处如实照录。

落后项：基线换成 `toml 1.2.2` 后，Pion 为其 0.93x（v0.1.0 对 `toml 0.8` 为 1.49x，两者不可直接比较）；峰值 RSS 最低（3.50 MiB）。红队修复：HashDoS（6 万碰撞键 2.6–6.3 s → 33.8 ms）、宽表 `toml::get`（3 万键 1,982 ms → 21–25 ms；v0.2.2 起 `get` 为消除跨表共享缓存改回顺序扫描，3 万键逐键查找约 2 s，逐键查大表改用 `toml::TableIndex`：建索引约 1.4 ms，每次约 27 ns）、Ryu 浮点格式化 0/60,000 错误。

### yaml

参考实现：Rust [`yaml-rust2`](https://github.com/Ethiraric/yaml-rust2) `0.10.4`（`--release`）与 Go [`gopkg.in/yaml.v3`](https://github.com/go-yaml/yaml) `v3.0.1`。合规性来自官方 [`yaml/yaml-test-suite`](https://github.com/yaml/yaml-test-suite)。详见 [`packages/yaml/README.md`](packages/yaml/README.md)。

**多文档 parse + 规范化有序键 JSON：3.00 MB 真实语料（`3,002,682 B`，2,037 篇 K8s Deployment / GitHub Actions / OpenAPI 3.1，stdout `2,234,058 B`；开启 O(1) 重复键检查与严格 UTF-8 校验）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `rust_yaml_rust2` | 74.506 | 72.146 | 77.285 | 40.30 | 39.33 MiB | 1.00x (baseline) |
| `go_yaml_v3` | 117.757 | 115.343 | 118.489 | 25.50 | 20.67 MiB | 0.63x |
| `pion_yaml` | 58.561 | 57.310 | 61.059 | 51.27 | 33.91 MiB | **1.27x** |

SHA-256：`d57e15ae46b8deb701bd42730f7d034287f48e4e7736d1e71249e80df449b633`（Pion 为 `yaml.v3` 的 2.01x）

**v0.2.0 对抗基准（`audit/run_audit.sh`，SHA-256 一致）**

| Workload | `pion_yaml` | `rust_yaml_rust2` | Speedup |
| --- | ---: | ---: | ---: |
| `wide_map`（单 map，101k 键） | 73.8 ms | 107.3 ms | **1.45x** |
| emit 往返：`block_scalars` | 34.4 ms | 37.2 ms | **1.08x** |
| `dq_escapes` | 76.4 ms | 53.2 ms | 0.70x |

落后项：`dq_escapes` 为 `yaml-rust2` 的 0.70x（同输入为 Go 的 44 倍快）；主基准峰值 RSS 高于 Go（33.91 vs 20.67 MiB）。DoS：合并键放大探针 17.8 s → 0.11 s。

### diff

参考实现：Rust [`imara-diff`](https://github.com/pascalkuthe/imara-diff) `v0.2.0`（`--release`）。详见 [`packages/diff/README.md`](packages/diff/README.md)。

**v0.2.0 标准负载（`bench/run_bench.sh`，SHA-256 一致）**

| Workload | `pion` Median | `rust-imara-diff` Median | Pion Throughput | Speedup |
| --- | ---: | ---: | ---: | ---: |
| Histogram + indent slider + unified diff（10,029 行 × 50，32.4 MB） | 40.770 ms | 27.525 ms | 794 MB/s | 0.68x |
| Myers + indent slider + unified diff（10,029 行 × 30，19.4 MB） | 95.474 ms | 83.445 ms | 204 MB/s | 0.87x |
| `helix_syntax.rs` Histogram + unified diff（2,200 行 × 200，32.2 MB） | 26.469 ms | 23.935 ms | 1215 MB/s | 0.90x |

`helix_syntax.rs` 峰值 RSS：2.31 MiB vs 2.39 MiB。

**v0.2.0 对抗负载（`audit/run_audit.sh`，SHA-256 一致）**

| Workload | v0.1.0 Pion | v0.2.0 Pion | `rust-imara-diff` | Speedup |
| --- | ---: | ---: | ---: | ---: |
| `hashflood`（8 万碰撞行，1.44 MB） | 2,458.9 ms | 10.870 ms（提速 226×） | 10.629 ms | 0.98x |
| `edge_fallback`（20 万行，首行改动 + `}` 段加 1 行） | 71.9 ms | 37.615 ms（19.11 MiB） | 45.222 ms（21.16 MiB） | **1.20x** |
| `million`（100 万行改 1 行） | — | 44.373 ms | 237.054 ms | **5.34x** |
| `multi`（复用 `BeforeInterner`） | — | 50.924 ms | 42.594 ms | 0.84x |

落后项：三项标准负载均落后（0.68x / 0.87x / 0.90x），复用 interner 的 `multi` 为 0.84x。包 README 归因于 QBE 标量带边界检查的访问，对比 Rust 的 NEON SIMD `memchr` / `memcmp`、64 位 `foldhash` 与无检查指针。

### cbor

参考实现：Go [`fxamacker/cbor/v2`](https://github.com/fxamacker/cbor) `v2.9.0`（基线）与 Rust [`ciborium`](https://github.com/enarx/ciborium) `0.2`（`--release`）。详见 [`packages/cbor/README.md`](packages/cbor/README.md)。

**1. 确定性批量编码（50,000 条 WebAuthn/COSE + Telemetry，stdout `58 B`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `go_fxamacker` | 121.174 | 119.342 | 125.585 | 2423.48 | 12.20 MiB | 1.00x (baseline) |
| `rust_ciborium` | 76.984 | 76.011 | 79.241 | 1539.68 | 2.06 MiB | 1.57x |
| `pion` | 72.339 | 70.518 | 73.202 | 1446.78 | 1.80 MiB | **1.68x** |

SHA-256：`b14fb8d50078493f9c8c4349e6dd969f3289721f95fe1cc96f1cda48a7b61e0b`

**2. 批量解码 + 树遍历（80,000 条，`23,508,920 B` 输入，stdout `67 B`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `go_fxamacker` | 148.137 | 145.610 | 153.352 | 158.70 | 1851.72 | 17.56 MiB | 1.00x (baseline) |
| `rust_ciborium` | 123.136 | 122.112 | 131.406 | 190.92 | 1539.20 | 6.72 MiB | 1.20x |
| `pion` | 80.204 | 77.939 | 89.195 | 293.11 | 1002.55 | 9.55 MiB | **1.85x** |

SHA-256：`3e1929251b4f124f4f35012b86df7c3b1ad83579b233cee32aacc5fb05a48ece`

**公平性说明：Go 惯用 typed struct**

上表比较的是动态值树（`CborValue` vs Go `map[string]any` / `map[any]any` vs Rust `ciborium::Value`）。Go 改用预缓存字段排序的惯用 typed struct（`audit/go/cmd/bench_{encode,decode}_struct`，同负载 SHA-256 一致）后：

| Workload | Pion（`CborValue`） | Go（typed struct） | Go（`map`） |
| --- | ---: | ---: | ---: |
| 确定性编码（50k，ns/op） | 1436 ns/op（1.80 MiB，**0.64x** vs Go struct） | 926 ns/op（11.94 MiB，1.00x） | 2372 ns/op（12.70 MiB，0.39x） |
| 解码 + 遍历（80k，MB/s） | 254.6 MB/s（9.58 MiB，**0.93x** vs Go struct） | 274.0 MB/s（11.66 MiB，1.00x） | 155.1 MB/s（18.38 MiB，0.57x） |

落后项：对照 Go 惯用 typed struct 时，Pion 编码为 0.64x、解码为 0.93x；解码峰值 RSS 高于 `ciborium`（9.55 vs 6.72 MiB）。

### crdt

参考实现：
- Node.js 官方 [`yjs`](https://github.com/yjs/yjs) `13.6.33`
- Rust [`yrs`](https://github.com/y-crdt/y-crdt) `0.28.2`（`--release`，`lto=thin`，`OffsetKind::Utf16`）
- Rust [`y-octo`](https://github.com/y-crdt/y-octo) `0.4.0`（`y-crdt/y-octo@58c9ffc`，`--release`，`lto=thin`）
- Node.js `y-octo-wasm`（`y-crdt/y-octo@58c9ffc`，`wasm32-unknown-unknown --release`，`DocSession { gc: true, undo: "disabled" }`）

详见 [`packages/crdt/README.md`](packages/crdt/README.md)。

#### v0.3.1 文本编辑与远端应用

Linux x86_64，Ryzen 7 PRO 8845HS，Pion `1c9c44f7d3`、Rust 1.100.1 stable、Node 24.22.1。所有本地二进制均用 release 构建。使用同一份 `packages/crdt/audit/run_audit.sh` 的 bench 段，按负载拆开，加入 `cf08fcbb` 的 0.3.0 可执行文件一同轮转。Undo 使用 `packages/crdt/bench/run_bench.sh` 的第三个负载，也加入旧版。所有计时均用 `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 6` 串行运行 `scripts/bench_compare.py`，每组预热 1 轮，每轮交替起始实现，逐次核对完整 stdout SHA-256。主机有其他任务，固定核心仍会有调度抖动。

下表为五方及旧版的中位耗时（ms）。变化按 0.3.1 / 0.3.0 − 1 计算。末列只比较外部实现。历史表使用不同编译器与负载环境，不能用其绝对耗时推算本次改动的收益。

| 负载 | 轮数 | 0.3.0 | 0.3.1 | 耗时变化 | yrs | y-octo | y-octo-wasm | Yjs | 最快对照 / 0.3.1 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| text_w1 | 5 | 62.794 | 64.408 | +2.57% | 3330.474 | 109.631 | 650.803 | 2385.658 | 1.70× |
| remote_apply | 5 | 148.202 | 125.531 | -15.30% | 140.726 | 195.634 | 447.787 | 1381.319 | 1.12× |
| append_50k | 5 | 7.944 | 8.484 | +6.79% | 26.763 | 25.737 | 3290.502 | 497.085 | 3.03× |
| append_100k | 5 | 8.777 | 13.704 | +56.13% | 31.177 | 35.995 | 9807.279 | 537.017 | 2.28× |
| append_200k | 5 | 12.966 | 14.855 | +14.57% | 56.969 | 58.950 | 34700.937 | 683.584 | 3.83× |
| tombstone_50k | 5 | 44.034 | 46.201 | +4.92% | 3316.316 | 630.698 | 3356.229 | 2293.137 | 13.65× |
| trace_automerge | 5 | 87.653 | 83.951 | -4.22% | 3914.508 | 226.315 | 1565.228 | 4804.311 | 2.70× |
| undo | 21 | 124.780 | 128.374 | +2.88% | — | — | — | 1082.716 | 8.43× |

**同机配对复测**。为降低长时间运行外部实现时机器负载变化的影响，单独交替运行两个 Pion 版本。文本、远端、墓碑与轨迹各 31 轮，三个 append 和 Undo 各 101 轮。完整输出与上表一致。按轮配对重采样 10,000 次（种子 313），取中位数之比变化的 2.5% 和 97.5% 分位数，区间仅描述本机波动。

| 负载 | 0.3.0 ms | 0.3.1 ms | 耗时变化 | 变化 95% 区间 | RSS MB 前 → 后 | RSS 变化 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| text_w1 | 86.564 | 84.509 | -2.37% | -7.37% ~ +3.31% | 9.11 → 8.82 | -3.19% |
| remote_apply | 136.783 | 121.014 | -11.53% | -21.97% ~ -2.02% | 8.31 → 8.31 | +0.00% |
| append_50k | 10.694 | 10.901 | +1.94% | -5.53% ~ +10.12% | 3.96 → 4.01 | +1.24% |
| append_100k | 12.171 | 12.236 | +0.53% | -3.35% ~ +4.46% | 4.21 → 4.06 | -3.79% |
| append_200k | 21.623 | 21.784 | +0.75% | -1.44% ~ +2.36% | 5.85 → 5.86 | +0.14% |
| tombstone_50k | 79.996 | 78.193 | -2.25% | -8.43% ~ +0.92% | 28.13 → 28.07 | -0.22% |
| trace_automerge | 131.619 | 125.118 | -4.94% | -7.76% ~ +0.05% | 50.23 → 49.08 | -2.28% |
| undo | 157.298 | 158.474 | +0.75% | -3.25% ~ +4.11% | 1.93 → 3.81 | +97.66% |

七项五方对比均领先，最接近的是远端应用（1.12× yrs）。原版在本机的文本编辑已领先 y-octo。三项追加在五方轮转中慢 6.79% 至 56.13%，单独配对后慢 0.53% 至 1.94%，三个区间均跨零。追加路径不执行这次修改的删除或远端应用逻辑。远端应用的配对中位耗时下降 11.53%。文本编辑在五方轮转中慢 2.57%，配对中快 2.37%，变化区间跨零。Undo 在配对中慢 0.75%，101 轮中有两轮新版 RSS 超过 3.8 MB，两版单轮峰值的中位数分别为 1.85 MB 和 1.85 MB。

**五方明细**。峰值 RSS 取实测轮次的最大值，1 MB = 1,000,000 字节。每次操作按混合编辑 60,000 次、追加对应字符数、墓碑 85,000 次编辑、真实轨迹 259,778 次编辑、远端 20 次完整应用、撤销及重做 32,768 次折算。计时包含进程启动、输入输出和 Undo 的初始编辑。

| 负载 | 实现 | min / p95 ms | ns/op | 峰值 RSS MB | RSS 相对 0.3.0 | 耗时 / 0.3.1 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| text_w1 | 0.3.0 | 35.157 / 80.901 | 1046.58 | 8.73 | +0.00% | 0.97× |
| text_w1 | 0.3.1 | 32.404 / 76.625 | 1073.47 | 8.74 | +0.05% | 1.00× |
| text_w1 | rust_yrs | 1946.900 / 7594.750 | 55507.91 | 5.93 | -32.08% | 51.71× |
| text_w1 | rust_y_octo | 70.217 / 178.791 | 1827.19 | 5.67 | -35.08% | 1.70× |
| text_w1 | node_y_octo_wasm | 591.795 / 1197.155 | 10846.71 | 84.61 | +868.90% | 10.10× |
| text_w1 | node_yjs | 1560.054 / 2806.223 | 39760.96 | 116.55 | +1234.66% | 37.04× |
| remote_apply | 0.3.0 | 115.612 / 162.255 | 7410110.00 | 8.31 | +0.00% | 1.18× |
| remote_apply | 0.3.1 | 107.717 / 155.880 | 6276560.00 | 8.20 | -1.28% | 1.00× |
| remote_apply | rust_yrs | 122.692 / 200.966 | 7036300.00 | 6.50 | -21.70% | 1.12× |
| remote_apply | rust_y_octo | 171.458 / 229.755 | 9781720.00 | 7.91 | -4.78% | 1.56× |
| remote_apply | node_y_octo_wasm | 426.081 / 502.751 | 22389340.00 | 76.26 | +818.10% | 3.57× |
| remote_apply | node_yjs | 1285.291 / 1464.226 | 69065970.00 | 129.96 | +1464.50% | 11.00× |
| append_50k | 0.3.0 | 7.763 / 8.614 | 158.88 | 2.33 | +0.00% | 0.94× |
| append_50k | 0.3.1 | 7.804 / 10.408 | 169.68 | 2.38 | +2.11% | 1.00× |
| append_50k | rust_yrs | 21.183 / 29.679 | 535.27 | 2.81 | +20.60% | 3.15× |
| append_50k | rust_y_octo | 25.052 / 28.217 | 514.74 | 2.88 | +23.77% | 3.03× |
| append_50k | node_y_octo_wasm | 2987.053 / 3423.299 | 65810.04 | 81.74 | +3413.38% | 387.85× |
| append_50k | node_yjs | 439.673 / 538.502 | 9941.70 | 83.26 | +3478.70% | 58.59× |
| append_100k | 0.3.0 | 7.742 / 13.376 | 87.77 | 4.08 | +0.00% | 0.64× |
| append_100k | 0.3.1 | 7.678 / 13.851 | 137.04 | 2.83 | -30.65% | 1.00× |
| append_100k | rust_yrs | 30.129 / 48.330 | 311.77 | 2.90 | -28.74% | 2.28× |
| append_100k | rust_y_octo | 33.488 / 41.412 | 359.94 | 3.08 | -24.32% | 2.63× |
| append_100k | node_y_octo_wasm | 7692.436 / 11519.358 | 98072.79 | 81.61 | +1902.51% | 715.65× |
| append_100k | node_yjs | 481.862 / 717.020 | 5370.17 | 92.68 | +2174.17% | 39.19× |
| append_200k | 0.3.0 | 11.537 / 19.795 | 64.83 | 3.98 | +0.00% | 0.87× |
| append_200k | 0.3.1 | 11.865 / 17.510 | 74.28 | 5.84 | +46.86% | 1.00× |
| append_200k | rust_yrs | 54.236 / 87.932 | 284.84 | 3.10 | -22.14% | 3.83× |
| append_200k | rust_y_octo | 57.830 / 91.214 | 294.75 | 3.26 | -17.92% | 3.97× |
| append_200k | node_y_octo_wasm | 27171.634 / 40395.264 | 173504.68 | 79.44 | +1897.43% | 2335.93× |
| append_200k | node_yjs | 658.294 / 1429.983 | 3417.92 | 114.25 | +2772.50% | 46.02× |
| tombstone_50k | 0.3.0 | 40.112 / 74.504 | 518.04 | 28.46 | +0.00% | 0.95× |
| tombstone_50k | 0.3.1 | 39.830 / 65.467 | 543.54 | 27.99 | -1.67% | 1.00× |
| tombstone_50k | rust_yrs | 2981.802 / 12056.154 | 39015.49 | 14.75 | -48.17% | 71.78× |
| tombstone_50k | rust_y_octo | 607.054 / 926.496 | 7419.98 | 12.49 | -56.12% | 13.65× |
| tombstone_50k | node_y_octo_wasm | 3085.980 / 3781.530 | 39485.05 | 86.17 | +202.75% | 72.64× |
| tombstone_50k | node_yjs | 2248.426 / 4725.235 | 26978.09 | 153.83 | +440.44% | 49.63× |
| trace_automerge | 0.3.0 | 86.733 / 105.058 | 337.42 | 48.98 | +0.00% | 1.04× |
| trace_automerge | 0.3.1 | 82.223 / 113.808 | 323.16 | 49.06 | +0.17% | 1.00× |
| trace_automerge | rust_yrs | 3845.641 / 4401.873 | 15068.67 | 19.42 | -60.34% | 46.63× |
| trace_automerge | rust_y_octo | 222.716 / 229.646 | 871.19 | 19.58 | -60.02% | 2.70× |
| trace_automerge | node_y_octo_wasm | 1527.767 / 1624.049 | 6025.25 | 193.74 | +295.58% | 18.64× |
| trace_automerge | node_yjs | 4522.879 / 6191.600 | 18493.91 | 172.90 | +253.03% | 57.23× |
| undo | 0.3.0 | 104.743 / 145.124 | 3807.98 | 1.93 | +0.00% | 0.97× |
| undo | 0.3.1 | 106.547 / 180.783 | 3917.65 | 1.93 | +0.00% | 1.00× |
| undo | node_yjs | 839.524 / 1325.971 | 33041.86 | 159.65 | +8175.37% | 8.43× |

| 负载 | stdout SHA-256 |
| --- | ---: |
| text_w1 | `06f26a6a9a6d67520799e4352e6e356bff61482615836dedc5ba559e3e8b143f` |
| remote_apply | `f13556fd49d149bab0459e956baa734fae10c4eb5c636d5f43cefb19218deca9` |
| append_50k | `ac3b61ee14122a58117cc6891e107956114b7fbffb9ee448eb07bdb902eb08ed` |
| append_100k | `17d38ef5a096dced5972763d31105683d30ba53e6a90e7e79b746da275fa610b` |
| append_200k | `dd403bae8f48744b4317104e00fa1e7e63dc9abd535c901b6ca18215b13e79f1` |
| tombstone_50k | `4ebe0a8e06b70de2fce15356c46d65f1710c6098db362a89d7d8c40ecc1059a6` |
| trace_automerge | `fbcf04458973cd1c8ef353c87763c50910946922a247d1517fcfe6fc2d020a05` |
| undo | `cfb4ba260a82edae435d8809533482efb74be65327825259de6f933d43165ab3` |

**v0.3.0 UndoManager 对比 `5b1b6fcf`**

Linux x86_64（AMD Ryzen 7 PRO 8845HS），固定同一核心，使用 Pion `974cc451558060e28affaa6d83adeececbb50a2f`。原有路径预热 3 轮、严格交替实测 21 轮。两侧 stdout 的 SHA-256 在每轮完全一致。RSS 使用十进制 MB。

| 工作负载 | 基线中位 ms | v0.3.0 中位 ms | 中位变化 | 基线 / v0.3.0 | v0.3.0 min / p95 ms | v0.3.0 ns/op | RSS 基线 → v0.3.0 (MB) | SHA-256 前 16 位 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `legacy_text` | 772.500 | 630.612 | -18.37% | 1.23x | 469.700 / 973.605 | 3153.06 | 16.41 → 16.38 | `0ed09d229ad8d2cc` |
| `legacy_sync` | 358.023 | 357.629 | -0.11% | 1.00x | 241.922 / 474.310 | 3576.29 | 8.91 → 8.91 | `32c9ec4460bf7bb8` |
| `text_w1` | 113.638 | 117.284 | +3.21% | 0.97x | 80.582 / 192.417 | 1954.74 | 9.16 → 9.16 | `06f26a6a9a6d6752` |
| `append_50k` | 10.027 | 10.117 | +0.90% | 0.99x | 8.815 / 11.595 | 202.34 | 2.66 → 2.65 | `ac3b61ee14122a58` |
| `append_100k` | 17.949 | 16.303 | -9.17% | 1.10x | 12.339 / 29.440 | 163.03 | 3.27 → 3.26 | `17d38ef5a096dced` |
| `append_200k` | 27.549 | 28.485 | +3.40% | 0.97x | 23.874 / 70.348 | 142.42 | 4.13 → 4.15 | `dd403bae8f48744b` |
| `tombstone_50k` | 107.072 | 107.166 | +0.09% | 1.00x | 79.469 / 233.170 | 2143.33 | 28.33 → 28.91 | `4ebe0a8e06b70de2` |
| `trace_automerge` | 220.015 | 224.372 | +1.98% | 0.98x | 181.446 / 391.702 | 863.71 | 48.15 → 48.03 | `fbcf04458973cd1c` |
| `remote_apply` | 274.348 | 284.146 | +3.57% | 0.97x | 175.671 / 486.657 | 14207295.20 | 8.55 → 8.49 | `f13556fd49d149ba` |

旧路径中位数最大增幅为 `remote_apply` 的 3.57%。`append_200k` 和 `tombstone_50k` 在共享主机上测得的 p95 分别由 50.927 ms 升至 70.348 ms、由 158.801 ms 升至 233.170 ms。旧路径基准与审计 harness 的最终可执行文件，和执行配对测试时的版本相比，`.text`、`.rodata` 均逐字节一致。

新增 `undo` 负载使用 256 份文档，每份记录 64 次文本事务，然后执行全部撤销与重做。双方均生成事务增量并校验恢复文本。预热 3 轮、严格交替实测 9 轮，共计每轮 32,768 次撤销或重做，计时包含初始编辑和记录历史。

| 实现 | 中位 ms | min / p95 ms | ns/次 | 次/秒 | 峰值 RSS (MB) | 相对 Yjs |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Pion | 290.217 | 231.995 / 539.132 | 8856.71 | 112909 | 4.23 | 6.67x |
| Yjs 13.6.33 / Node.js 24.22.1 | 1936.638 | 1597.656 / 2869.575 | 59101.50 | 16920 | 156.93 | 1.00x |

两方 stdout SHA-256 均为 `cfb4ba260a82edae435d8809533482efb74be65327825259de6f933d43165ab3`。复现入口为 `sh packages/crdt/bench/run_bench.sh`。

**事务切片对比 `1713ee05`**

同一 Linux x86_64 主机固定核心，编译器 `974cc4515580`，三轮预热、二十一轮交替。每项两侧 stdout 的 SHA-256 完全一致。RSS 使用十进制 MB。

| 工作负载 | 基线中位 ms | 修改后中位 ms | 变化 | 基线/修改后倍率 | 修改后 min / p95 ms | 修改后 ns/op | RSS 基线 → 修改后 | SHA-256 前 16 位 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `text_w1` | 75.192 | 79.626 | +5.90% | 0.94x | 66.066 / 102.465 | 1327.10 | 11.01 → 9.45 MB | `06f26a6a9a6d6752` |
| `append_50k` | 7.771 | 7.791 | +0.26% | 1.00x | 7.310 / 7.967 | 155.82 | 4.43 → 4.41 MB | `ac3b61ee14122a58` |
| `append_100k` | 12.363 | 12.460 | +0.78% | 0.99x | 12.084 / 12.904 | 124.60 | 4.33 → 3.17 MB | `17d38ef5a096dced` |
| `append_200k` | 23.625 | 23.523 | -0.43% | 1.00x | 21.246 / 35.837 | 117.62 | 5.98 → 4.14 MB | `dd403bae8f48744b` |
| `tombstone_50k` | 76.449 | 79.638 | +4.17% | 0.96x | 71.592 / 138.097 | 1592.77 | 28.74 → 28.71 MB | `4ebe0a8e06b70de2` |
| `trace_automerge` | 173.164 | 164.446 | -5.03% | 1.05x | 143.416 / 260.211 | 633.02 | 48.29 → 48.34 MB | `fbcf04458973cd1c` |
| `remote_apply` | 125.406 | 129.666 | +3.40% | 0.97x | 107.160 / 144.062 | 6483315.95 | 9.07 → 9.96 MB | `f13556fd49d149ba` |
| `text_edit` | 529.667 | 484.534 | -8.52% | 1.09x | 288.393 / 765.973 | 2422.67 | 16.96 → 16.39 MB | `0ed09d229ad8d2cc` |
| `concurrent_sync` | 270.324 | 277.038 | +2.48% | 0.98x | 211.859 / 389.266 | 2770.38 | 8.91 → 8.87 MB | `32c9ec4460bf7bb8` |

共享主机未绑核的九轮对比中，`concurrent_sync` 一轮为 +10.31%，`trace_automerge` 一轮为 +17.43%。两项在二十一轮绑核采样中分别为 +2.48% 和 −5.03%，短批次的幅度未复现。

**v0.2.0 五方同机基准（`SECTIONS="size bench" ROUNDS=5 sh packages/crdt/audit/run_audit.sh`）**

测试环境：`Linux x86_64`（Intel Xeon Platinum 8581C @ 2.30 GHz，8 vCPU，非总表头 Apple M5 Max 基线），`pionc 0.1.0`、`rustc 1.96.0`、`node v24.22.1`，`scripts/bench_compare.py --warmup 1 --rounds 5`，五方严格交替，**全部 7 组工作负载五方 stdout SHA-256 逐字节完全一致**，基线 `rust_yrs`：

| Workload | `pion` | `rust_y_octo` | `node_y_octo_wasm` | `rust_yrs` | `node_yjs` | Pion vs `yrs` / `y-octo` / `y-octo-wasm` / `yjs` | SHA-256（前 16 位） |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `text_w1`（`text 20000×3`） | 247.4 ms（7.12 MiB） | 227.3 ms（5.24 MiB） | 897.5 ms（76.70 MiB） | 3358.9 ms（5.60 MiB） | 2846.7 ms（111.35 MiB） | **13.58x** / 0.92x / **3.63x** / **11.51x** | `06f26a6a9a6d6752` |
| `append_50k` | 33.3 ms（2.48 MiB） | 43.7 ms（2.60 MiB） | 3167.1 ms（76.05 MiB） | 48.4 ms（2.52 MiB） | 407.4 ms（80.14 MiB） | **1.45x** / **1.31x** / **95.13x** / **12.24x** | `ac3b61ee14122a58` |
| `append_100k` | 78.0 ms（2.95 MiB） | 98.1 ms（2.72 MiB） | 12408.6 ms（76.06 MiB） | 91.2 ms（2.59 MiB） | 663.3 ms（88.51 MiB） | **1.17x** / **1.26x** / **159.17x** / **8.51x** | `17d38ef5a096dced` |
| `append_200k` | 139.8 ms（3.85 MiB） | 189.9 ms（2.88 MiB） | 54698.8 ms（76.16 MiB） | 154.5 ms（2.89 MiB） | 1196.5 ms（108.71 MiB） | **1.11x** / **1.36x** / **391.28x** / **8.56x** | `dd403bae8f48744b` |
| `tombstone_50k` | 7013.2 ms（20.43 MiB） | 1527.5 ms（11.84 MiB） | 5843.5 ms（82.95 MiB） | 5995.2 ms（13.95 MiB） | 3876.9 ms（148.54 MiB） | 0.85x / 0.22x / 0.83x / 0.55x | `4ebe0a8e06b70de2` |
| `trace_automerge`（259,778 次编辑） | 1857.7 ms（44.05 MiB） | 1470.6 ms（18.46 MiB） | 3528.9 ms（145.53 MiB） | 9639.7 ms（18.27 MiB） | 9269.2 ms（165.86 MiB） | **5.19x** / 0.79x / **1.90x** / **4.99x** | `fbcf04458973cd1c` |
| `remote_apply`（×20） | 314.3 ms（8.70 MiB） | 211.0 ms（7.46 MiB） | 446.4 ms（74.68 MiB） | 160.7 ms（6.04 MiB） | 968.6 ms（125.46 MiB） | 0.51x / 0.67x / **1.42x** / **3.08x** | `f13556fd49d149ba` |

- 共享 Linux VM 上个位数百分比差距（±10% 以内）处于测量噪声范围内，表中不加粗该区间内的倍率。
- 历史演进：`append_200k` 在 v0.1.0（Apple M5 Max）为 O(n²)（1944.3 ms / 66.8 MiB），v0.2.0 在 Apple M5 Max 降至 80.8 ms / 3.64 MiB（提速 24.1×），在本次 Linux x86_64 上为 139.8 ms / 3.85 MiB。
- `automerge-paper` 的 `encodeStateAsUpdate` 体积（五方）：`pion` **223,411 B**、`rust_yrs` **223,411 B**、`node_yjs` **223,414 B**、`rust_y_octo` **260,509 B**、`node_y_octo_wasm` **260,509 B**（v0.1.0 为 990,662 B）。
- 正确性：134/134 单测、16/16 红队、660 组三方 fuzz 0 失配。

落后项：
- **耗时落后项**：
  - `text_w1` 落后于 `rust_y_octo`（0.92x，247.4 vs 227.3 ms）；
  - `tombstone_50k` 落后于全部 4 个参考实现：`rust_y_octo`（0.22x）、`node_yjs`（0.55x）、`node_y_octo_wasm`（0.83x）与 `rust_yrs`（0.85x）；
  - `trace_automerge` 落后于 `rust_y_octo`（0.79x，1857.7 vs 1470.6 ms）；
  - `remote_apply` 落后于 `rust_yrs`（0.51x，314.3 vs 160.7 ms）与 `rust_y_octo`（0.67x，314.3 vs 211.0 ms）。
- **峰值 RSS 落后项**（相对 `rust_yrs` / `rust_y_octo`）：
  - `text_w1`：7.12 vs 5.60 / 5.24 MiB；
  - `append_100k`：2.95 vs 2.59 / 2.72 MiB；
  - `append_200k`：3.85 vs 2.89 / 2.88 MiB；
  - `tombstone_50k`：20.43 vs 13.95 / 11.84 MiB；
  - `trace_automerge`：44.05 vs 18.27 / 18.46 MiB；
  - `remote_apply`：8.70 vs 6.04 / 7.46 MiB。

驱动语义与 `y-octo-wasm` `append` O(N²) 根因说明：
- `rust_yrs` 按每次编辑一次 `transact_mut()` 驱动（`OffsetKind::Utf16`），未测单事务批量回放。
- `node_y_octo_wasm` 主表按与其他四方一致的逐次编辑驱动：在 `y-crdt/y-octo@58c9ffc` 中，`DocSession` 每次 `textInsert` 后都会经 `commit_store`（`y-octo/src/doc/transaction/mod.rs`）提交并按 `before_state` 编码 V1 增量；相邻同 client 单字符追加在 store 中合并为单个长字符串 item 后，每次增量编码都经 `DocStore::write_structs_since`（`y-octo/src/doc/store.rs`）→ `WireStruct::from_node` → `WireStruct::split_at` → `WireContent::split_in_place`（`y-octo/src/doc/codec/wire_struct.rs`）→ `utf16_split_in_place` / `Utf16Slices::boundary`（`y-octo/src/doc/common/algorithm.rs`）从头线性扫描并在偏移 `i` 处切分该长字符串，导致 `append_50k`（3167.1 ms）→ `append_100k`（12408.6 ms）→ `append_200k`（54698.8 ms）呈 O(N²) 增长（属 `y-octo` 核心实现，原生 `Doc` 挂载订阅者时同样触发）。
- 同机额外测得单事务批量对照（`YOCTO_WASM_BATCH=1`，将单次文档构造包在 `s.transact(...)` 内，SHA-256 一致）：`trace_automerge` 降至 **1512.6 ms**（161.59 MiB，较非批量提速 2.33×；按全文口径 Pion vs 批量 wasm 为 0.92x，同组对拍 `pion` 1650.9 ms，处于 ±10% 噪声范围内）；`text_w1` 为 **1053.8 ms**（76.25 MiB，慢于非批量 897.5 ms，同组对拍 `pion` 410.5 ms）；`append_50k` 退化至 **32014.9 ms**（同组对拍 `pion` 32.8 ms），根因是单事务内未合并的同 client 连续单字符 item 累积在链表中，每次插入触发 `MarkerList::walk`（`y-octo/src/doc/types/list/search_marker.rs`）回退与 `find_pos_from`（`y-octo/src/doc/types/list/mod.rs`）线性重扫（原生 `Doc::transact_mut` 单事务同样触发，故省略 `append_200k` 批量）。
- v0.1.0 仅对照 `yjs` 的历史数据（3.50x / 4.92x）见包 README。

### highlight

参考实现：Node.js [`prismjs`](https://github.com/PrismJS/prism)（Node.js `v24.22.1`/`v24.22.2`），分类准确率另对照 `shiki`。详见 [`packages/highlight/README.md`](packages/highlight/README.md)。

**v0.3.0 原 9 语种头对头 Token 流基准（`Linux x86_64`，`sh packages/highlight/bench/run_bench.sh`，`--warmup 1 --rounds 5`，严格交替，SHA-256 `1fec95f5f26869f0...` 一致）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `node-prismjs` | 724.529 | 719.102 | 758.632 | 11.48 | 98.93 MiB | 1.00x (baseline) |
| `pion-highlight` (v0.3.0) | 99.759 | 96.093 | 114.540 | 83.36 | 2.42 MiB | **7.26x** |

**v0.3.0 新增 11 语种独立吞吐基准（`Linux x86_64`，`sh packages/highlight/bench/run_bench.sh --extra`，`corpus_extra.txt` × 2000 = `3,812,000 B`，单实现，SHA-256 `398783fd0c304c32...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: |
| `pion-highlight-w2` (v0.3.0) | 63.684 | 53.694 | 68.386 | 59.86 | 2.07 MiB |

**v0.2.0 HTML 端到端（`audit/run_audit.sh` §5a / §5b，`highlight_html` vs `prismjs` HTML，SHA-256 一致）**

| Workload | `pion-highlight` Median | Throughput | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: |
| §5a corpus × 20（756 KB） | 23.08 ms | 32.76 MB/s | 2.52 MiB | **6.67x** |
| §5b 1 MiB minified JS | 48.33 ms | 21.69 MB/s | 33.42 MiB | **15.55x** |

- 35 门语言（保持原 24 种枚举顺序与 ID `0..23` 不变，新增 `Graphql`/`Latex`/`Typst`/`Lua`/`Zig`/`Elixir`/`Dart`/`Scala`/`R`/`Mermaid`/`Ini`）；288/288 单测（含全 35 语种 `invariants_test.pion` 增量等价与对抗测试、全 35 语种 `redteam_coverage_test.pion` UTF-8 恶意输入边界矩阵）、8 线程并发冒烟 `wrong=0`、4 模式 `wasm_smoke` SHA-256 一致、`.pionsig` 0 个 `@pion-mut-global`。
- `packages/highlight/audit`（v0.2.0 红队套件）：35/35 红队用例通过；19 项 1 MiB 病态扫描全部线性，9–75 ms（`prismjs` 有 4 项超时）；原 9/24 语种 tricky cases 逐字节分类准确率 98.9–100%（对照 `shiki` / `prismjs`）。

v0.1.0 历史数据（9 语言 token 流 + 无损重建，8,316,000 B：112.973 ms vs 1,354.656 ms，11.99x）见包 README。本组仅对照 JavaScript 参考实现。

### glob

参考实现：Rust [`globset`](https://github.com/BurntSushi/ripgrep/tree/master/crates/globset) `0.4`（`--release`）。详见 [`packages/glob/README.md`](packages/glob/README.md)。

**v0.2.0：50,000 条 monorepo 路径 × 80 条 `GlobSet` 规则 × 20 iters（1,000,000 次 `matches_into`，SHA-256 一致）**

| Implementation | Median (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: |
| `rust_globset` | 243.484 | 117.42 | 243.48 | 5.89 MiB | 1.00x (baseline) |
| `pion` | 116.529 | 245.35 | 116.53 | 7.27 MiB | **2.09x** |

**v0.2.0 对抗基准（`audit/run_audit.sh`，SHA-256 一致）**

| Workload | v0.1.0 Pion | v0.2.0 Pion | `rust_globset` | Speedup |
| --- | ---: | ---: | ---: | ---: |
| `complex_rules_5000` 编译 | 21.9 s / 1285 MiB | 24.8 ms / 52.5 MiB | 55.0 ms / 58.9 MiB | **2.22x** |
| `complex_rules_5000` 匹配 | — | 3,510.9 ms / 113.3 MiB | 6.5 GiB OOM | — |
| `dfa_cap_blowup_x200` 匹配 | 4,504.1 ms | 8.6 ms / 4.8 MiB | 9.3 ms / 6.2 MiB | **1.08x** |
| `all_rules_hit_3000x` | 1,901.7 ms | 44.9 ms | 72.3 ms | **1.61x** |
| `long_prefix_20000` 匹配 | — | 75.5 ms / 100.0 MiB | 159.2 ms / 144.7 MiB | **2.11x** |

正确性：188/188 单测、29/29 红队、124/124 上游向量。落后项：主基准峰值 RSS 高于 `globset`（7.27 vs 5.89 MiB）。

### websocket

参考实现：Rust [`tungstenite`](https://github.com/snapview/tungstenite-rs) `0.26.2`（`--release`，LTO）与 Go [`coder/websocket`](https://github.com/coder/websocket) `v1.8.14`（含 `mask_arm64.s` NEON 汇编，`text_1m` 加 `utf8.Valid`）。详见 [`packages/websocket/README.md`](packages/websocket/README.md)。

**v0.2.0 流式对抗基准（`audit/run_audit.sh bench`，`--warmup 1 --rounds 5`，SHA-256 一致）**

| Workload（处理字节） | Pion (MB/s) | Rust `tungstenite` (MB/s) | Go `coder/websocket` (MB/s) | Pion vs Rust | Pion vs Go |
| --- | ---: | ---: | ---: | ---: | ---: |
| `big_64k` 64 KiB × 16,384（1.07 GB） | 1,631.20 | 10,718.96 | 4,285.67 | 0.15x | 0.38x |
| `big_1m` 1 MiB × 1,024（1.07 GB） | 1,633.69 | 5,956.56 | 7,427.15 | 0.27x | 0.22x |
| `big_16m` 16 MiB × 64（1.07 GB） | 1,554.29 | 601.66 | 7,642.51 | **2.58x** | 0.20x |
| `text_1m` UTF-8 1 MiB × 1,024（1.07 GB） | 868.21 | 1,971.18 | 1,753.87 | 0.44x | 0.50x |
| `big_1m_c4k` 1 MiB，4 KiB 读（537 MB） | 1,553.56 | 576.97 | 5,556.40 | **2.69x** | 0.28x |
| `frag_storm` 1,000 × 10,000 × 10 B（160 MB） | 321.70 | 825.31 | 54.14 | 0.39x | **5.94x** |
| `tiny_1m` 5M × 16 B 帧（110 MB） | 382.60（57.5 ns/op） | 914.78（24.1 ns/op） | 45.46（484.0 ns/op） | 0.42x | **8.42x** |
| `drip_20k` 1 字节读，10 万帧（2.2 MB） | 16.87 | 2.70 | 25.62 | **6.25x** | 0.66x |

- 去掉 `coalesce()` 双拷贝、改为跨 chunk 直接解掩码 + 16 字节展开后，大帧吞吐提升 2.9–5.1 倍（`big_64k` 317 → 1,631 MB/s，5.15×；`big_1m` 513 → 1,634 MB/s；`big_16m` 530 → 1,554 MB/s；`text_1m` 279 → 868 MB/s）。
- 落后项：64 KiB–16 MiB 大帧上 Pion 约 1.6 GB/s，明显落后 Go 的 NEON 汇编与 Rust 的字宽 XOR（`big_64k` 仅为 Rust 的 0.15x）；包 README 归因于 `pionc 0.1.0` 逐字节带边界检查的 `Bytes` 索引、无 64 位字或 NEON 向量化。小帧与分片风暴上 Pion 落后 Rust（0.39–0.42x），但快于 Go 6–8 倍。
- 正确性：186/186 单测；红队 22/23，唯一未过项是已知未实现的 RFC 7692 `permessage-deflate`。
- v0.1.0 的 50,000 帧混合小帧基准（`bench/run_bench.sh`：131.212 ms，Rust 的 0.58x、Go 的 1.04x）为修复前数据，v0.2.0 未复测。

### tar

参考实现：Go 1.27.3 标准库 [`archive/tar`](https://pkg.go.dev/archive/tar)（基线）与 Rust [`tar`](https://crates.io/crates/tar) `0.4.46`（`--release`，LTO）。`AFK-surf/pion@69a0189d`，`--warmup 1 --rounds 5`，三种读基准都对**全部负载字节**计算 FNV-1a。详见 [`packages/tar/README.md`](packages/tar/README.md)。

**1. 混合 USTAR/PAX/GNU 全量读（20 × 2,000 = 40,000 entries，122.9 MB）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `go_tar`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 123.035 | 119.883 | 129.687 | 998.99 | 3075.87 | 13.47 MiB | **1.25x** |
| `go_tar` | 153.760 | 151.349 | 162.253 | 799.37 | 3844.00 | 24.47 MiB | 1.00x (baseline) |
| `rust_tar` | 117.378 | 116.372 | 117.699 | 1047.14 | 2934.44 | 7.75 MiB | 1.31x |

SHA-256：`5939564e36969c01c2515f273647be551478b5e83f0c0a5cb833e96990af56d6`

**2. 混合 USTAR/PAX/GNU 写（40,000 entries，122.9 MB）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `go_tar`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 81.573 | 74.858 | 87.505 | 1506.76 | 2039.32 | 30.94 MiB | 0.90x |
| `go_tar` | 73.339 | 70.686 | 80.267 | 1675.92 | 1833.48 | 41.94 MiB | 1.00x (baseline) |
| `rust_tar` | 53.750 | 52.196 | 54.971 | 2286.71 | 1343.75 | 18.84 MiB | 1.36x |

SHA-256：`bc3a15c6b5370100c6a5c1e1b2cafd3c8a8808e3576da5d9c404939546a63888`

**3. 对抗压力负载（`audit/run_audit.sh --quick`，中位数 / 峰值 RSS）**

| Workload | `pion` | `go_tar` | `rust_tar` | `pion` vs `go_tar` |
| --- | ---: | ---: | ---: | ---: |
| Header scan，64 MiB 单文件 ×100 | 21.1 ms / 129.8 MiB | 17.6 ms / 69.8 MiB | 113.6 ms / 65.9 MiB | 0.83x |
| Header scan，每头 4,000 条 PAX 记录 ×1 | 99.9 ms / 46.7 MiB | 107.8 ms / 54.7 MiB | 129.2 ms / 24.5 MiB | **1.08x** |
| 写 64 MiB 单文件 ×10 | 163.9 ms / 194.0 MiB | 71.5 ms / 327.1 MiB | 97.3 ms / 131.0 MiB | 0.44x |
| 写每头 4,000 条 PAX 记录 ×1 | 375.4 ms / 232.3 MiB | 300.3 ms / 242.9 MiB | — | 0.80x |

红队：35/35 单测（含 34 个 Go `archive/tar/testdata` 归档与红队向量）；差分 154/154 归档（44 Go testdata + 110 对抗语料）读结果与 Go 一致，303/303 写入规格与 Go 逐字节一致。审计发现的 P0（4 GiB 写堆溢出、sparse 放大炸弹）、P1（PAX O(n²)、整包 `String` 拷贝等）已修复，修复后默认 `Limits`、`Int64` 溢出安全运算、2 GiB 写入上限与流式 `read_chunk` 见包 README。落后项：写基准为 Go 的 0.90x、Rust 的 0.66x；64 MiB 单文件写仅 Go 的 0.44x（`finish()` 仍有两次 `Bytes::concat`），64 MiB header scan 峰值 RSS 约为 Go 的 1.9 倍。

### semver

参考实现：Rust [`dtolnay/semver`](https://github.com/dtolnay/semver) `=1.0.28`（`--release`，`opt-level = 3`，`lto = "thin"`，版本锁定）。`AFK-surf/pion@69a0189`，`--warmup 1 --rounds 5`。详见 [`packages/semver/README.md`](packages/semver/README.md)。

| Workload | `pion` Median | `rust_semver` Median | ns/op（Pion / Rust） | Peak RSS（Pion / Rust） | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1. `Version::parse` + 全排序 + `to_string`（400,000 ops） | 177.238 ms | 67.990 ms | 443.10 / 169.98 | 4.55 / 4.59 MiB | 0.38x |
| 2. `VersionReq::parse` + `matches` 矩阵（5,000,000 matches） | 102.161 ms | 27.603 ms | 20.43 / 5.52 | 3.91 / 3.31 MiB | 0.27x |
| 3. 32-comparator `VersionReq` parse + matches + `to_string`（60,000 ops） | 129.408 ms | 137.344 ms | 2156.80 / 2289.06 | 15.97 / 16.53 MiB | **1.06x** |
| 4. 脏输入拒收（1,000,000 ops） | 79.490 ms | 107.903 ms | 79.49 / 107.90 | 8.92 / 8.50 MiB | **1.36x** |

SHA-256：Bench 1 `02415012c4d54846f0f03929fdd05e9c9dd375c43dd34f59cd469811933bb31a`；Bench 2 `b1a5400ab4ce74ab82882bf3f8c09dbdcff5513c351a819ea026a841f78e5605`；Bench 3 `c8a02307acbf6a5d9df9148e2ee3c78a6af80feabbe8b5596a837f4d8f3391f3`；Bench 4 `dc0303b9ce5fa81eefe28b9669a72398c8824bb936bc5c93269b4ce3081f4764`。Bench 1 中 Rust 用稳定 driftsort、Pion 用三数取中快排 + 插入排序，输出逐字节一致但计时包含排序算法差异。

红队：35/35 单测；审计 23/23 通过；166,458/166,458 差分用例与上游逐字节一致（0 mismatch）；`small` + `max` + `u64::MAX` 穷举 `matches` 矩阵（2.96 亿次以上）逐字节一致。审计发现的 P0（`u64` 高半值域被拒）、P1（`VersionReq` / `Version` 缓存失效、上游断言被弱化）已修复。落后项：Bench 1 为 0.38x、Bench 2 为 0.27x，包 README 归因于 `pionc 0.1.0`（QBE）对 RC 管理的 `val struct` 字段读取的代码生成上限。

**0.2.0（`Version` / `Comparator` 改为普通不可变 `struct`）同机对照**：上表为改前在另一台机器上的历史测量，保留不动。下表是改前（0.1.1）/ 改后（0.2.0）在同一台安静的 Linux x86_64 VM（AMD EPYC 9B45，运行期间 load ≈ 1）上的四项，`AFK-surf/pion@34b39eb`，Rust 1.100.1 默认 `--release`（无 LTO），参数为 `version versions.txt 40`、`req reqs.txt versions.txt 500 25`、`req32 req32.txt 1.5.5 4`、`dirty dirty.txt 10`，`--warmup 1 --rounds 7` 严格交替，四项 stdout 改前改后逐字节一致。完整报告见 [#215](https://github.com/AFK-surf/pion-packages/pull/215)。

| Workload | 0.1.1 Median | 0.2.0 Median | `rust_semver` Median | 0.2.0 / 0.1.1 提速 | Peak RSS（0.1.1 / 0.2.0 / Rust） | Speedup（0.2.0 对 Rust） |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1. 解析 + 全排序 + 输出（800,000 ops） | 324.0 ms | 241.7 ms | 129.8 ms | 1.34x | 4.52 / 4.88 / 4.84 MiB | 0.54x |
| 2. `matches` 矩阵（25,000,000 matches） | 678.8 ms | 307.7 ms | 130.6 ms | 2.21x | 3.75 / 3.75 / 3.38 MiB | 0.42x |
| 3. 32-comparator 解析 + 匹配 + 输出 | 193.2 ms | 169.4 ms | 205.7 ms | 1.14x | 16.12 / 16.12 / 16.12 MiB | **1.21x** |
| 4. 脏输入拒收 | 124.8 ms | 125.5 ms | 152.7 ms | 0.99x（持平） | 9.00 / 9.00 / 8.25 MiB | **1.22x** |

落后项仍是 Bench 1（0.54x）与 Bench 2（0.42x）：剩余差距是每次按值读取数组元素与传参的 RC 增减，以及 `Comparator` 的 `Option[UInt64]` 字段为堆上的盒子，属编译器项。

### uuid

参考实现：Rust [`uuid`](https://crates.io/crates/uuid) `1.29.3` 与 [`ulid`](https://crates.io/crates/ulid) `1.2.1`（`--release`）。`AFK-surf/pion@69a0189d`，`--warmup 1 --rounds 5`。同时报告地道 typed API 与 raw 批量 API。详见 [`packages/uuid/README.md`](packages/uuid/README.md)。

| Workload | Implementation | Median (ms) | ns/op | Peak RSS | Speedup |
| --- | --- | ---: | ---: | ---: | ---: |
| 1. UUID 批量 parse + 128-bit 排序 + format（500,000，18.58 MB） | `pion_raw` | 58.609 | 117.22 | 37.17 MiB | 0.73x |
| | `pion_typed_buf` | 81.613 | 163.23 | 37.17 MiB | 0.52x |
| | `pion_typed_str` | 95.766 | 191.53 | 37.17 MiB | 0.45x |
| | `rust_uuid` | 42.648 | 85.30 | 27.20 MiB | 1.00x (baseline) |
| 2. UUID v5（SHA-1）+ v7 生成 + format（200,000 pairs） | `pion_raw` | 51.575 | 257.88 | 1.72 MiB | 0.66x |
| | `pion_typed_buf` | 54.142 | 270.71 | 1.72 MiB | 0.63x |
| | `pion_typed_str` | 66.239 | 331.19 | 1.73 MiB | 0.51x |
| | `rust_uuid` | 34.020 | 170.10 | 1.81 MiB | 1.00x (baseline) |
| 3. ULID 批量 parse + 排序 + format（500,000，13.50 MB） | `pion_raw` | 51.307 | 102.61 | 29.33 MiB | 0.70x |
| | `pion_typed_buf` | 68.050 | 136.10 | 27.48 MiB | 0.53x |
| | `pion_typed_str` | 76.993 | 153.99 | 27.48 MiB | 0.46x |
| | `rust_ulid` | 35.727 | 71.45 | 22.38 MiB | 1.00x (baseline) |

SHA-256：Bench 1 `bd498b7cbd566a04855c18a2e04f7023b0eecd792506b74294c63ef0cfb86ba6`；Bench 2 `8fdf059e12772e0821eb03434f84da85c291fe48b992f8b125d99411f4e65eaf`；Bench 3 `2e742fca70b81a55e4a9533ada0a80b682b55aafbeee7f62b0b61e3c6b8a4c3a`。

**对抗排序分布（1,000,000 个 128-bit 键，修复后）**：`random` `Uuid::sort` 91.2 ms（0.52x）/ `sort_u128_pairs_raw` 51.3 ms（0.92x）；`dup33` 74.5 ms（0.63x）/ 60.0 ms（0.78x）；`deep33` 105.2 ms（0.51x）/ 87.1 ms（0.62x）；`lastbyte` 52.9 ms（0.77x）/ 41.2 ms（0.99x）；`signed` 83.3 ms（0.56x）/ 65.2 ms（0.72x）；`equal` 44.0 ms（0.69x）/ 34.0 ms（0.89x）。重复与公共前缀分布较修复前提速 1.8–2.6 倍。

**Wasm32（Node `v24.22.2`，基线为 Native Rust）**：UUID 批量 500k `wasm_pion_raw` 132.768 ms（0.32x）；UUID v5+v7 200k 100.029 ms（0.33x）；ULID 批量 500k 110.696 ms（0.36x）。

红队：20/20 单测；审计 8,594 例差分无 P0；P1（批量解析空行缺陷、基准公平性、重复数据排序 4–4.5 倍慢）与 P2（`version()` 变体无关、v1/v6 时间戳、42-bit `V7Context42`、严格 ULID 解析等）已修复或补齐。落后项：全部主基准落后 Rust（raw 0.66–0.73x，typed 0.45–0.63x），Wasm32 为 Native Rust 的 0.27–0.36x。

### url

参考实现：Rust [`servo/rust-url`](https://github.com/servo/rust-url) `url =2.5.9`（`--release`）。`--warmup 1 --rounds 5`。详见 [`packages/url/README.md`](packages/url/README.md)。

| Workload | Implementation | Median (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 1. 混合 URL 批量 parse + join + serialize（200,000 ops，14,278,136 B） | `pion` | 114.091 | 125.15 | 570.45 | 21.25 MiB | **1.05x** |
| | `rust_url` | 120.056 | 118.93 | 600.28 | 10.59 MiB | 1.00x (baseline) |
| 2. `URLSearchParams` parse + mutate + sort + serialize（200,000 ops，16,996,736 B） | `pion` | 244.434 | 69.54 | 1222.17 | 23.33 MiB | 0.97x |
| | `rust_url` | 237.788 | 71.48 | 1188.94 | 11.75 MiB | 1.00x (baseline) |

SHA-256：Workload 1 `fca6fb3c1d9083d88088188f61cf4c5826e7590a91413844c11058010c4ae9fa`；Workload 2 `6d553a71ae368c6396941bb3e9f9675f928965d8ecc500d7ea840461612832d0`。

**对抗 / 非模板语料（`audit/run_audit.sh` §6，净库时间，SHA-256 一致）**

| Workload | Cases | Net Pion (ms) | Net Rust (ms) | Speedup |
| --- | ---: | ---: | ---: | ---: |
| `adv_ipv4` | 200,000 | 59.3 | 79.9 | **1.35x** |
| `adv_setters`（每 URL 7 个 setter） | 40,000 | 107.6 | 104.5 | 0.97x |
| `adv_ipv6` | 200,000 | 88.3 | 78.2 | 0.89x |
| `adv_big_url`（325 KB URL） | 200 | 78.3 | 65.6 | 0.84x |
| `adv_idn`（Unicode 16.0 UTS #46） | 100,000 | 89.0 | 66.4 | 0.75x |
| `adv_query_sort` | 7,500 | 133.3 | 82.9 | 0.62x |
| `adv_pct` | 100,000 | 218.8 | 125.6 | 0.57x |
| `adv_join` | 200,000 | 103.7 | 55.5 | 0.54x |

**DoS 线性扩展（§5，`4n` 输入中位数）**：`n×@` 授权泛洪 78 KB 7.8 ms（Rust 4.8 ms）；`u:` + `n×@` 7.7 ms（4.5 ms）；Punycode 编码上限 117 KB 8.6 ms（5.7 ms）；Punycode 解码上限 58 KB 7.1 ms（5.1 ms）；`1000 × set_hash` 104 KB 27.8 ms（5.5 ms，5.1x）；`1000 × set_query` 110 KB 25.2 ms（7.9 ms，3.2x）。全部线性扩展。

红队：43/43 单测；WPT `urltestdata.json` 869/869、`setters_tests.json` 274/274；`IdnaTestV2.txt` 6,346/6,348（99.97%，`rust-url 2.5.9` / `idna 1.1.0` 为 6,339/6,348 = 99.86%）；审计套件 31/31，15,876 个 URL 0 非幂等往返。审计发现的 P0（`.%2e` 点段、非特殊 scheme `join`、IDNA 映射子集、UTS #46 校验缺失）与 P1（`@` / Punycode 二次复杂度、setter 全量重解析）已修复。落后项：`URLSearchParams` 0.97x，对抗语料中 `adv_join` / `adv_pct` / `adv_query_sort` 为 0.54–0.62x，峰值 RSS 约为 Rust 的 2 倍；`set_hash` / `set_query` 在超长 URL 上仍比 Rust 慢 3–5 倍。

### http1

参考实现：Rust [`httparse`](https://github.com/seanmonstar/httparse) `1.10.1`（`--release`，基线）与 Go `net/http`（`go1.27.3`）。`--warmup 1 --rounds 5`，`sh packages/http1/bench/run_bench.sh`。详见 [`packages/http1/README.md`](packages/http1/README.md)。

**1. HTTP/1.1 请求解析（200,000 条混合请求，67.92 MB）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_httparse`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | **232.180** | 229.165 | 239.914 | **292.54** | 1160.90 | 34.20 MiB | 0.37x |
| `rust_httparse` | 86.743 | 84.775 | 96.716 | 783.02 | 433.72 | 18.05 MiB | 1.00x (baseline) |
| `go_net_http` | 342.642 | 325.165 | 353.424 | 198.23 | 1713.21 | 47.80 MiB | 0.25x |

SHA-256：`ee568111200158fe227d7ab72523087716ac740d973a453d0bf9816024e0dd1f`

**2. HTTP/1.1 响应 + chunked 流式解码（100,000 条 chunked 响应，40.77 MB）**

Pion 走完整的流式 `ChunkedDecoder` 状态机（与 Go `net/http` 的 `ReadResponse` + `Body.Read` 可比），`rust_httparse` 则对连续切片调用无状态的 `parse_chunk_size`。

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_httparse`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | **174.160** | 165.298 | 178.951 | **234.08** | 1741.60 | 21.27 MiB | 0.53x |
| `rust_httparse` | 92.271 | 90.461 | 92.712 | 441.82 | 922.71 | 11.58 MiB | 1.00x (baseline) |
| `go_net_http` | 219.393 | 217.825 | 228.853 | 185.82 | 2193.93 | 40.91 MiB | 0.42x |

SHA-256：`013527f1383bbe4530655961b0a38850948e52cc635f27671c7c4d65c00da36c`

**3. WHATWG SSE 流式解码（400,000 个 LLM token 事件，44.21 MB，4 KiB 分块）**

公平性说明：`rust_sse` / `go_sse` 是 `bench/` 中手写移植的同一行扫描算法（不含 `retry:` 解析与 WHATWG `U+FFFD` UTF-8 替换），不是第三方 SSE 库；本表对比的是 Pion 完整 WHATWG 合规 `SseDecoder` 与最小化 Rust / Go 实现。

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_sse`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | **250.726** | 245.615 | 485.978 | **176.34** | 626.82 | 44.52 MiB | 0.65x |
| `rust_sse` | 161.732 | 159.276 | 169.487 | 273.36 | 404.33 | 22.95 MiB | 1.00x (baseline) |
| `go_sse` | 175.662 | 174.674 | 223.049 | 251.69 | 439.16 | 57.92 MiB | 0.92x |

SHA-256：`cfa251a98ea173c40138cf1f424b54fd6b0df67cddf2b41dc9eff50cde928cb0`

红队：49/49 单测；审计 33/33 + 200,000 例变异 fuzz（0 分歧）。领先项：请求解析与响应 + chunked 流式解码分别为 Go `net/http` 的 **1.48×** 与 **1.26×**，峰值 RSS 更低（34.20 vs 47.80 MiB、21.27 vs 40.91 MiB；Go `ReadRequest` 另会构建 `url.URL` 并把头部规范化进 `map[string][]string`）。落后项：对 Rust `httparse` 为 0.37x / 0.53x（`httparse` 使用 SIMD/SWAR（`aarch64` NEON），向调用方栈数组写借用的零拷贝 `&[u8]` 区间，不分配 `String`，也不做分帧 / `Host` / 走私校验；Pion 返回 `Send` 安全的 owned `String` 字段并内联执行完整 RFC 9112 分帧与 `Host` 校验）；SSE 为最小化 Rust 解码器的 0.65×、Go 解码器的 0.70×（176.34 MB/s）。

### jwt

参考实现：Rust [`jsonwebtoken`](https://github.com/Keats/jsonwebtoken) `12.0.0`（`--release`，基线）与 Go [`golang-jwt/jwt/v5`](https://github.com/golang-jwt/jwt) `v5.3.1`。`--warmup 1 --rounds 5`，`sh packages/jwt/bench/run_bench.sh`。详见 [`packages/jwt/README.md`](packages/jwt/README.md)。

**1. 签发 / 编码 50,000 个 JWT（25,000 HS256 + 25,000 HS512）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (ops/s) | ns/op | Peak RSS | Speedup (vs `rust_jsonwebtoken`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 150.028 | 147.757 | 152.324 | 333,271 | 3000.56 | 1.95 MiB | **0.39x** |
| `rust_jsonwebtoken` (`12.0.0`, `--release`) | 58.353 | 56.970 | 59.274 | 856,854 | 1167.06 | 2.28 MiB | 1.00x (baseline) |
| `go_golang_jwt` (`v5.3.1`) | 101.761 | 100.608 | 106.362 | 491,347 | 2035.22 | 18.19 MiB | 0.57x |

SHA-256（3 种实现生成的 50,000 个 token 逐位一致）：`9636875f1e3f086e5919fe68afc497b2546c33c7e537888aaa1b3168a01fbf6d`

**2. 验签 / 解码 50,000 个 JWT（25,000 HS256 + 25,000 HS512 + `exp` / `nbf` / `iss` / `aud` 校验）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (ops/s) | ns/op | Peak RSS | Speedup (vs `rust_jsonwebtoken`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 182.783 | 180.810 | 194.363 | 273,548 | 3655.67 | 28.16 MiB | **0.34x** |
| `rust_jsonwebtoken` (`12.0.0`, `--release`) | 62.162 | 60.077 | 70.407 | 804,350 | 1243.25 | 15.42 MiB | 1.00x (baseline) |
| `go_golang_jwt` (`v5.3.1`) | 107.808 | 107.122 | 115.416 | 463,787 | 2156.16 | 42.44 MiB | 0.58x |

SHA-256：`8e46e6e648d8b3f24d2ad00ff40c08f537f02000766e0b6df96929f62d23d5c5`

**硬件差异说明**：在 `Darwin arm64` 上，Rust `sha2`（`jsonwebtoken 12.0.0`）与 Go 标准库 `crypto/sha256` / `sha512` 都通过 ARMv8 Cryptography Extensions（`SHA256H` / `SHA512H` 硬件指令）加速 SHA-2，而 `packages/jwt` 是 100% 纯 Pion 标量软件 SHA-2（零 C FFI，可移植到 `wasm32`）。在此前提下 Pion 达到 **333k 次签发/s** 与 **274k 次验签/s**，签发峰值 RSS **1.95 MiB** 为三者最低。

红队：19/19 单测；270,128 个 SHA-2 / HMAC / Base64URL 差分向量与 RustCrypto 0 差异，三方 JWT 差分与互操作套件、wasm32 逐字节一致、递归深度崩溃探针（0 SIGSEGV / 0 `RangeError`）。落后项：签发 0.39x、验签 0.34x（vs Rust），验签峰值 RSS 28.16 MiB 高于 Rust 的 15.42 MiB。

### xml

参考实现：Rust [`roxmltree`](https://github.com/RazrFalcon/roxmltree) `0.21.2` 与 [`quick-xml`](https://github.com/tafia/quick-xml) `0.42.0`（`--release`，thin LTO，`codegen-units = 1`）。`--warmup 1 --rounds 5`。语料为确定性生成的 645 KB 真实混合 XML（含命名空间的 SVG、Maven / Plist 元数据、带实体 / CDATA / 注释 / PI 的 Atom / RSS），Bench 1 / 2 为 10 轮稳态共 **6.45 MB** 输入，Bench 3 为 5 轮 × 3,000 条结构化记录共 **3.59 MB** 输出。详见 [`packages/xml/README.md`](packages/xml/README.md)。

**1. DOM 解析 + 全树遍历（6.45 MB）**

同时报告两种遍历口径：零分配 indexed 访问器（`Document::node_kind_at`、`attrs_range_at`、`attr_value_len_raw`、`text_len_at`，由 `packages/xml/bench/run_bench.sh` 测量，`sha256:70c1e12cbd0a7d36...`）与公开 `Node` API（`descendants()`、`attributes()`、`text()`，会分配 owned `Array` 与 `String`，由 `packages/xml/audit/perf/run_bench.sh` 测量，`sha256:a32405fd1eeb4911...`）。

| Mode & Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_roxmltree 0.21.2`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` (indexed accessors) | 36.190 | 32.133 | 39.675 | 178.23 | 7.02 MiB | 0.81x |
| `rust_roxmltree` (Bench 1) | 29.203 | 26.365 | 32.190 | 220.87 | 4.98 MiB | 1.00x (baseline) |
| `pion` (**public `Node` API**) | 45.700 | 44.895 | 46.569 | 141.14 | 7.44 MiB | **0.58x** |
| `rust_roxmltree` (audit) | 26.553 | 24.651 | 27.078 | 242.91 | 5.02 MiB | 1.00x (baseline) |

**2. 流式拉取解析（6.45 MB，stdout `155 B`，`sha256:520e5cb9a1c90edb...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_quick_xml 0.42.0`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` (with Namespaces 1.0) | 39.901 | 36.755 | 42.520 | 161.65 | 3.16 MiB | 0.67x |
| `rust_quick_xml` (`check_end_names`) | 26.698 | 23.925 | 27.632 | 241.59 | 2.56 MiB | 1.00x (baseline) |

**3. 结构化 XML 序列化（3.59 MB，stdout `211 B`，`sha256:e5290d6c8b4ff356...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_quick_xml 0.42.0`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` (strict atomic + NS checks) | 39.435 | 35.746 | 53.078 | 90.98 | 3.12 MiB | 0.87x |
| `rust_quick_xml` | 34.481 | 31.013 | 41.056 | 104.05 | 2.75 MiB | 1.00x (baseline) |

**4. 对抗与病态负载（`packages/xml/audit/run_audit.sh`，与 Rust `roxmltree 0.21.2` / `quick-xml 0.42.0` SHA-256 一致）**

| Workload | `pion` Median | `pion` RSS | Rust Median | Rust RSS | `pion` vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: |
| Alternating Text/CDATA × 20,000 (DOM) | 10.65 ms | 2.77 MiB | 10.28 ms | 3.42 MiB | **0.96x** |
| 1,000 prefixes, 200k elements cycling prefixes (DOM) | 31.66 ms | 37.08 MiB | 162.31 ms | 17.47 MiB | **5.13x (pion wins)** |
| 2,000-deep scopes, leaf uses outermost prefix (DOM) | 12.99 ms | 3.64 MiB | 1,679.98 ms | 8.56 MiB | **129.32x (pion wins)** |
| 200 elements × 1,000 attributes (DOM) | 23.58 ms | 21.45 MiB | 161.26 ms | 17.86 MiB | **6.84x (pion wins)** |
| 200 elements × 1,000 attributes (Reader) | 24.83 ms | 5.86 MiB | 20.78 ms | 4.23 MiB | **0.84x** |
| 20,000 internal entities + 20,000 refs (DOM, `allow_dtd`) | 15.41 ms | 7.72 MiB | 407.33 ms | 4.19 MiB | **26.43x (pion wins)** |
| 16 MiB single text node (DOM) | 20.08 ms | 33.77 MiB | 28.46 ms | 17.95 MiB | **1.42x (pion wins)** |
| 16 MiB dense entity/char refs (DOM) | 74.63 ms | 36.00 MiB | 56.91 ms | 38.02 MiB | 0.76x |
| 16 MiB dense entity/char refs (Reader) | 73.97 ms | 35.88 MiB | 45.82 ms | 18.56 MiB | 0.62x |
| 100k sibling elements (DOM) | 16.17 ms | 19.12 MiB | 11.29 ms | 9.16 MiB | 0.70x |
| 50,000-deep nesting (DOM, limits raised) | 15.46 ms | 13.70 MiB | 11.15 ms | 6.75 MiB | 0.72x |

对抗 11 项中 Pion 领先 5 项（1.42x–129.32x），落后 6 项（0.62x–0.96x）。

红队：38/38 单测；审计 44/44；W3C XML Conformance Test Suite（`xmlts20130923`）1,458 / 1,662（87.7%，`roxmltree 0.21.2` 为 81.5%，且不存在 `roxmltree` 通过而 `xml` 失败的用例）；2,748 份差分语料在 4 种解析模式下 Native / wasm32 逐字节一致。落后项：Bench 1 indexed 0.81x、公开 `Node` API 0.58x（`NodeData` 使用 64 位 `Int` 索引而 Rust 为 32 位 `NonZeroU32`，以及整体 `val struct` 更新；公开 API 遍历时还会分配 owned `Array` / `String`）；Bench 2 0.67x（`quick-xml` 返回零拷贝借用 `&[u8]` 并用 `memchr` SIMD 扫描，其基础 `Reader` 不做 Namespaces 1.0 校验）；Bench 3 0.87x（含完整写前校验）。

### csv

参考实现：Rust [`BurntSushi/rust-csv`](https://github.com/BurntSushi/rust-csv) `csv =1.4.0`（`--release`）与 Go `encoding/csv`。`--warmup 1 --rounds 5`。详见 [`packages/csv/README.md`](packages/csv/README.md)。

**同口径对比方法**：`Reader::from_string` 信任 `String` 输入为 UTF-8（不逐记录校验），同口径 Rust 对照为 **`ByteRecord`**（`rust_byte`）；`Reader::from_bytes` 按 RFC 3629 严格校验 UTF-8，同口径 Rust 对照为 **`StringRecord`**（`rust_str`）。

**1. 对抗与大文件矩阵（`SECTIONS="bench" sh packages/csv/audit/run_audit.sh`，各实现各轮 stdout SHA-256 逐字节一致）**

| Corpus (Size) / Mode | Pion (ms / RSS) | Rust `StringRecord` | Rust `ByteRecord` | Go `encoding/csv` | Pion vs Like-for-Like Rust | Stdout SHA-256 (prefix) |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| `mixed_200k.csv` (15 MB, default `from_string`) | 54.2 / 31.3 MiB | 39.1 | 35.0 / 16.6 MiB | 47.1 | 1.55x slower (vs `ByteRecord`) | `238820ffb412645a` |
| `mixed_1m.csv` (77 MB, default `from_string`) | 236.8 / 149.2 MiB | 162.9 | 139.2 / 75.6 MiB | 203.8 | 1.70x slower (vs `ByteRecord`) | `97221bca6d1004af` |
| `mixed_1m.csv` (77 MB, `from_bytes` validated) | 303.5 / 149.2 MiB | 160.8 | 137.0 / 75.6 MiB | 200.3 | 1.89x slower (vs `StringRecord`) | `97221bca6d1004af` |
| `mixed_1m.csv` (77 MB, `Record::fields()` alloc) | **314.2** / 149.2 MiB | 344.5 | 138.9 / 75.6 MiB | 201.2 | **0.91x (Pion 1.10x faster vs `StringRecord`)** | `97221bca6d1004af` |
| `heavy_quote.csv` (52 MB, dense `""` escapes) | 181.2 / 100.8 MiB | 100.8 | 100.4 / 51.4 MiB | 173.6 | 1.81x slower (vs `ByteRecord`) | `3c55bcf725b2b4d0` |
| `wide_1000.csv` (58 MB, 1,000 cols × 20k rows) | 255.6 / 112.4 MiB | 120.1 | 119.2 / 57.3 MiB | 268.7 | 2.15x slower (vs `ByteRecord`; 1.05x faster vs Go) | `073eb90b9624881a` |
| `semicolon.csv` (55 MB, `;` delimiter) | 193.5 / 107.0 MiB | 124.4 | 105.8 / 54.5 MiB | 163.5 | 1.83x slower (vs `ByteRecord`) | `40345eda2400b10b` |
| `trim_comment.csv` (64 MB, `Trim::All` + `#`) | **168.0** / 124.0 MiB | 298.7 | 202.7 / 63.1 MiB | 119.3 | **0.83x vs `ByteRecord` (1.21x faster), 0.56x vs `StringRecord` (1.78x faster)** | `66276dcc4331b3f9` |
| `escape.csv` (22 MB, `\` escape, `double_quote=false`) | 147.1 / 44.1 MiB | 54.4 | 47.1 / 23.0 MiB | n/a | 3.12x slower (vs `ByteRecord`) | `9ae0aabfea6d2ca3` |
| `narrow.csv` (40 MB, `read_all` 2M × 10 fields) | 429.9 / 668.5 MiB | 289.9 | 280.1 / 517.7 MiB | 403.9 / 521.0 MiB | 1.53x slower, 1.29x memory (vs `ByteRecord`) | `0f6b0ef0092b8c05` |

`mixed_1m.csv`（77 MB）上 `CsvConfig::default()`（`242.2 ms`）与 `max_record_bytes = 0`（`240.1 ms`）一致（`1.01x`），不存在 16 MiB 快路径悬崖。

**2. 读：200k 行混合 CSV × 2 稳态轮（400,000 条记录，`30,910,952 B`，`sh packages/csv/bench/run_bench.sh`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `go_csv`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` (`from_string`) | 92.004 | 86.764 | 92.932 | 335.97 | 230.01 | 31.27 MiB | 0.95x |
| `rust_csv` (`StringRecord`, `=1.4.0 --release`) | **68.669** | 67.640 | 69.604 | **450.14** | **171.67** | 16.66 MiB | **1.27x** |
| `go_csv` (`encoding/csv`) | 87.099 | 85.064 | 89.837 | 354.90 | 217.75 | 37.59 MiB | 1.00x (baseline) |

SHA-256：`1ead353719fe54e5aea4d0c4818d61134d51f364cef4f4f8bd4beff1b5310c24`

**3. 写：200k 条结构化记录 × 2 稳态轮（400,000 条记录，`29,001,498 B`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `go_csv`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | **73.909** | 73.064 | 83.390 | **392.39** | **184.77** | 30.00 MiB | **1.26x** |
| `rust_csv` (`=1.4.0 --release`) | 74.053 | 72.719 | 89.356 | 391.63 | 185.13 | 16.38 MiB | 1.26x |
| `go_csv` (`encoding/csv`) | 93.478 | 91.407 | 94.448 | 310.25 | 233.69 | 40.31 MiB | 1.00x (baseline) |

SHA-256：`ddc27c6360c7b492919a2ebe9e6421cf6adf7aec87566c2a2794c81592e69db5`

红队：27/27 单测（`reader_test` 12/12、`writer_test` 6/6、`redteam_test` 9/9）；审计 18/18 对 Rust `csv =1.4.0`（`csv-core 0.1.13`）差分，另有 40,000 读 + 10,000 写差分 fuzz、6,400 次无损往返（0 有损）与 133,816 次 wasm32 / native 逐字节一致运行。领先项：写为 Go 的 **1.26x**、与 Rust 持平（73.909 vs 74.053 ms）；`trim_comment.csv` 快于 Rust `ByteRecord` 1.21x、`StringRecord` 1.78x；`Record::fields()` 分配模式快于 `StringRecord` 1.10x。落后项：读 Bench 1 为 Go 的 0.95x；同口径下 `from_string` 慢于 `ByteRecord` 1.53–2.15x（`escape.csv` 3.12x），`from_bytes` 慢于 `StringRecord` 1.89x；峰值 RSS 多数场景约为 Rust 的 1.8–2.0 倍（`narrow.csv` `read_all` 为 1.29 倍）。

### regex

参考实现：Rust [`regex`](https://github.com/rust-lang/regex) `1.11.1`（`--release`，基线）与 Go `go1.27.3` stdlib `regexp`（RE2）。`--warmup 1 --rounds 5`，`sh packages/regex/bench/run_bench.sh`。详见 [`packages/regex/README.md`](packages/regex/README.md)。

**1. 混合日志多模式搜索（`find_iter`，20,000 行日志 × 10 iters，26.89 MB）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_regex`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 43.756 | 41.373 | 92.132 | 614.61 | 7.42 MiB | 0.43x (**16.2× vs Go**) |
| `rust_regex` | 18.969 | 17.993 | 20.177 | 1417.70 | 5.61 MiB | 1.00x (baseline) |
| `go_regexp` | 709.004 | 688.301 | 760.101 | 37.93 | 16.52 MiB | 0.03x |

_SHA-256 verified identical across all implementations and rounds: `16f877f2f550dcee8b3b644bec3df2cd1c489cdcf2617060714905b6ffcb24ab`._

**2. 结构化日志捕获提取（`captures_iter`，20,000 行 × 6 组 × 5 iters，13.45 MB）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_regex`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 113.792 | 109.889 | 115.274 | 118.17 | 7.42 MiB | 0.50x (**3.4× vs Go**) |
| `rust_regex` | 56.727 | 55.498 | 57.115 | 237.04 | 6.38 MiB | 1.00x (baseline) |
| `go_regexp` | 383.411 | 379.410 | 391.140 | 35.07 | 17.66 MiB | 0.15x |

_SHA-256 verified identical across all implementations and rounds: `8c769e6c2061bea100886a29e886c793b6abcc3a50e8190cad21a812c03403da`._

**3. `RegexSet` 多规则并行匹配（20,000 行 × 16 规则 × 5 iters = 100,000 ops，13.45 MB）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_regex`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 55.119 | 54.412 | 58.088 | 243.95 | 551.19 | 9.31 MiB | 0.64x (**2.0× vs Go**) |
| `rust_regex` | 35.282 | 34.192 | 36.363 | 381.11 | 352.82 | 6.55 MiB | 1.00x (baseline) |
| `go_regexp` | 111.581 | 110.640 | 116.796 | 120.51 | 1115.81 | 11.30 MiB | 0.32x |

_SHA-256 verified identical across all implementations and rounds: `a7e10eb653fdc30d7425bdfbe7d3d939ce4c6640f75fda1b09bc3b8a3446d48d`._

**4. ReDoS 线性时间验证（`a?^40 a^40` + 4,000 字节病态输入 × 50 iters = 250 ops）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_regex`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 11.109 | 9.629 | 11.322 | 44436.00 | 2.73 MiB | 0.88x (**2.3× vs Go**) |
| `rust_regex` | 9.788 | 8.958 | 15.514 | 39153.33 | 3.28 MiB | 1.00x (baseline) |
| `go_regexp` | 26.023 | 24.664 | 27.858 | 104090.00 | 5.50 MiB | 0.38x |

_SHA-256 verified identical across all implementations and rounds: `9f98f5bc3836fb96f47a290a7ceca716b26d89b668b1d60d532d91301c7a0e8d`._

**5. 对抗与压力负载（`audit/stress/run_stress.py`，Pion `--release` vs Rust `regex =1.11.1`，stdout 逐字节一致；最后一列为耗时比 Pion / Rust，`> 1` 表示 Pion 更慢）**

| Scenario | Pion (ms) | Pion RSS | Rust (ms) | Rust RSS | Pion / Rust |
| --- | ---: | ---: | ---: | ---: | ---: |
| Compile `[a × 40,000]` (duplicate class items) | 9.5 | 5.5 MiB | 8.8 | 16.2 MiB | 1.09× |
| Compile `[` × 200,000 (rejected by `nest_limit`) | 5.9 | 3.2 MiB | 44.1 | 102.6 MiB | **0.13×** |
| `\bword\b` on 2.8 MB mixed Unicode/ASCII × 3 | 21.1 | 7.0 MiB | 21.3 | 5.4 MiB | **0.99×** |
| `\b\w+\b` on 2.8 MB mixed Unicode/ASCII | 260.7 | 18.5 MiB | 65.9 | 6.2 MiB | 3.96× |
| Non-one-pass captures `(\w+?)(o\|ox)( ?)` on 2.8 MB | 162.6 | 7.0 MiB | 24.4 | 6.0 MiB | 6.67× |
| Captures with `\b`: `\b(\w+)@?(\d*)\b` on 2.8 MB | 916.5 | 7.0 MiB | 102.0 | 6.0 MiB | 8.99× |
| `RegexSet` 16 rules (incl. `\b`) × 40k lines | 387.3 | 9.8 MiB | 107.2 | 7.3 MiB | 3.61× |
| `RegexSet` 200 rules (incl. `\b`) × 40k lines | 3703.4 | 28.5 MiB | 2009.8 | 13.8 MiB | 1.84× |
| `RegexSet` 500 rules (incl. `\b`) × 40k lines | 16987.0 | 47.9 MiB | 6809.3 | 23.4 MiB | 2.49× |
| `(?s).*1[01]{12}$` (tail-anchored DFA thrash) | 114.6 | 12.0 MiB | 6.7 | 4.1 MiB | 17.10× |

红队：23/23 单测；对 Rust `regex =1.11.1` 差分 51,805 例 0 崩溃 / 0 挂起（`sets` 3,022 / 3,022、`curated` 8,742 / 8,783、`fuzz` 19,986 / 20,000、`capfuzz` 19,892 / 20,000 完全一致），Native 与 Wasm32 debug / `--release` 100% 逐字节一致。领先项：4 项标准负载均快于 Go `regexp` **2.0×–16.2×** 且峰值 RSS 更低；`\bword\b` 与 Rust 持平（0.99×），`[` × 200,000 嵌套炸弹拒收耗时为 Rust 的 0.13×（RSS 3.2 vs 102.6 MiB）。落后项：对 Rust `find_iter` 0.43x、`captures_iter` 0.50x、`RegexSet` 0.64x（无 SIMD `memchr` / Teddy 预过滤，Pion 为标量扫描）；非 one-pass 捕获慢 6.67×、带 Unicode `\b` 的捕获慢 8.99×（无 bounded backtracker，走 PikeVM）；尾锚定 `(?s).*1[01]{12}$` 慢 17.10×（无 reverse-suffix 优化）；`RegexSet` 200 / 500 规则慢 1.84× / 2.49×。已知差异：`(a){0}` 报告 2 个捕获组（同 RE2，Rust 为 1）；约 0.24% 随机 fuzz / capfuzz 模式在深层可空捕获循环上子匹配取舍与 Rust 不同；解析器为递归下降，Wasm32 上把 `nest_limit` 调到约 400 以上可能溢出调用栈（默认 250 安全）。

### flate

参考实现：Rust [`flate2`](https://github.com/rust-lang/flate2-rs) `1.1.11`（`rust_backend` / `miniz_oxide`，`--release`）与 Go `go1.27.3` `compress/gzip` + `hash/{crc32,adler32}`。`sh packages/flate/audit/run_audit.sh bench`（`scripts/bench_compare.py`，`--warmup 1 --rounds 5`，严格交替；压缩模式会重新解压并输出长度 + CRC-32 参与 SHA-256 校验）。详见 [`packages/flate/README.md`](packages/flate/README.md)。

**1. 6 种真实 / 病态语料吞吐（MB/s；`Pion Before` 为红队修复前）**

| Corpus | Operation | Pion Before | **Pion After** | `miniz_oxide` | Go | Pion vs `miniz` | Pion vs Go |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `entropy` (4 MiB rand) | gzip decompress | 530.6 | **639.6** | 1959.9 | 1765.1 | 0.33× | 0.36× |
| `entropy` | compress L1 | 37.0 | **538.5** | 277.2 | 1592.4 | **1.94×** | 0.34× |
| `entropy` | compress L6 | 33.7 | **542.3** | 68.1 | 1470.6 | **7.96×** | 0.37× |
| `entropy` | compress L9 | 34.1 | **410.4** | 64.8 | 183.1 | **6.33×** | **2.24×** |
| `html` (4 MiB Go spec) | gzip decompress | 260.5 | **305.5** | 392.7 | 291.4 | 0.78× | **1.05×** |
| `html` | compress L1 / L6 / L9 | 83.4 / 30.2 / 17.7 | **100.8 / 44.4 / 21.3** | 216.1 / 51.4 / 37.8 | 216.0 / 139.1 / 29.0 | 0.47 / 0.86 / 0.56× | 0.47 / 0.32 / 0.74× |
| `json` (4 MiB records) | gzip decompress | 268.3 | **291.9** | 401.2 | 269.3 | 0.73× | **1.08×** |
| `json` | compress L1 / L6 / L9 | 88.9 / 35.2 / 10.3 | **98.1 / 52.8 / 17.1** | 255.2 / 45.8 / 23.6 | 240.9 / 138.8 / 24.7 | 0.38 / **1.15** / 0.72× | 0.41 / 0.38 / 0.69× |
| `source` (4 MiB Go src) | gzip decompress | 268.4 | **321.2** | 409.6 | 293.9 | 0.78× | **1.09×** |
| `source` | compress L1 / L6 / L9 | 84.5 / 26.7 / 19.0 | **103.7 / 49.8 / 25.9** | 236.0 / 55.8 / 43.4 | 222.0 / 143.6 / 40.9 | 0.44 / 0.89 / 0.60× | 0.47 / 0.35 / 0.63× |
| `text` (2.4 MiB words) | gzip decompress | 191.5 | **247.5** | 337.9 | 229.3 | 0.73× | **1.08×** |
| `text` | compress L1 / L6 / L9 | 70.5 / 20.9 / 6.4 | **93.3 / 26.7 / 9.9** | 207.6 / 29.2 / 15.5 | 180.3 / 101.6 / 17.0 | 0.45 / 0.91 / 0.64× | 0.52 / 0.26 / 0.58× |
| `big16` (16 MiB mix) | gzip decompress | 232.5 | **290.7** | 412.3 | 283.5 | 0.71× | **1.03×** |
| `big16` | compress L1 / L6 / L9 | 64.0 / 23.1 / 11.4 | **87.2 / 37.5 / 15.4** | 182.2 / 36.0 / 24.8 | 167.9 / 110.3 / 23.5 | 0.48 / **1.04** / 0.62× | 0.52 / 0.34 / 0.65× |
| All 6 corpora | CRC-32 + Adler-32 | 702–826 | **843–1007** | 1721–2450 | 1175–1510 | 0.40–0.49× | 0.63–0.72× |

**2. 压缩后体积（Bytes）**

| Corpus | Level 1 (Pion / `miniz` / Go) | Level 6 (Pion / `miniz` / Go) | Level 9 (Pion / `miniz` / Go) |
| --- | ---: | ---: | ---: |
| `entropy` (4,194,304 B) | 4,194,629 / 4,198,186 / 4,194,631 | 4,194,629 / 4,194,969 / 4,194,631 | 4,194,629 / 4,194,969 / 4,194,946 |
| `html` (4,194,304 B) | 1,377,159 / 1,624,878 / 1,386,629 | 1,137,769 / 1,118,477 / 1,164,462 | 1,115,022 / 1,115,149 / 1,110,233 |
| `json` (4,194,304 B) | 1,493,524 / 1,479,550 / 1,344,991 | 1,286,711 / 1,230,323 / 1,210,476 | 1,238,121 / 1,217,228 / 1,144,530 |
| `source` (4,194,304 B) | 1,289,950 / 1,515,528 / 1,301,005 | 1,076,127 / 1,061,930 / 1,096,465 | 1,059,646 / 1,059,129 / 1,055,047 |
| `text` (2,493,885 B) | 822,484 / 958,958 / 896,916 | 759,198 / 756,053 / 795,315 | 759,909 / 755,944 / 742,391 |
| `big16` (16,777,216 B) | 6,272,725 / 6,873,194 / 6,187,274 | 5,512,700 / 5,383,712 / 5,489,706 | 5,418,442 / 5,368,321 / 5,270,229 |

**3. DoS 与对抗病态输入（`run_audit.sh dos`）**

| Workload | Pion Before | **Pion After** | `miniz_oxide` | Go |
| --- | ---: | ---: | ---: | ---: |
| `empty_members_100k.gz` (100k empty members) | 0.49 s | **0.00 s (5.8 MiB RSS)** | 0.16 s (4.0 MiB) | 0.02 s (6.4 MiB) |
| `bomb_1GiB.gz` (limit = 1 MiB) | 0.00 s (5 MiB) | **0.00 s (6.0 MiB RSS)** | 0.00 s (5.1 MiB) | 0.00 s (8.4 MiB) |
| `bomb_1GiB.gz` (limit = 256 MiB) | 0.13 s (391 MiB) | **0.16 s (394.1 MiB RSS)** | 0.04 s (293.1 MiB) | 0.12 s (580.2 MiB) |
| `adv_ab_4M` compress L6 / L9 | — / 4.40 s | **0.22 s / 2.06 s** | 0.27 s / 1.08 s | 0.02 s / 37.35 s |
| `adv_prefix3_4M` compress L6 / L9 | — / 1.61 s | **0.20 s / 0.46 s** | 0.23 s / 0.74 s | 0.02 s / 0.18 s |

红队：20/20 单测 + 审计 11/11；81/81 RFC 边界差分向量（Pion Native / Wasm32、Go、Rust `miniz_oxide`、CPython `zlib`），100/100 压缩互操作流，24,000 例变异 fuzz 0 崩溃 / 挂起、0 Native vs Wasm32 差异、对 Go / Rust / Python 一致结果 0 分歧。领先项：gzip 解压在 5 个可压缩 / 混合语料上为 Go 的 **1.03–1.09×**；L6 压缩在 `big16` / `json` / `entropy` 上为 `miniz_oxide` 的 **1.04× / 1.15× / 7.96×**；随机数据 L9 为 Go 的 **2.24×**；100,000 个空 gzip member 0.00 s。落后项：gzip 解压为 `miniz_oxide` 的 0.71–0.78×（`entropy` 为 0.33×）；CRC-32 + Adler-32 为 `miniz_oxide` 的 0.40–0.49×、Go 的 0.63–0.72×（Rust `crc32fast` 与 Go 使用 ARMv8 硬件 `CRC32X` 指令，Pion 为标量 Slice-by-16）；可压缩数据 L1 压缩为 `miniz_oxide` 的 0.38–0.48×，L6 为 Go 的 0.26–0.38×。已知限制：所有入口均为一次性 `Bytes -> Bytes`，尚无流式 `Inflater` / `Deflater`，峰值 RSS 随 `O(input + output)` 增长（默认 256 MiB 上限下 1 GiB 炸弹 394.1 MiB RSS）；解码不可信数据时应显式设置较小的 `max_output_bytes`。

#### Flate v0.1.7

The [PDF v0.4.1 comparison](#pdf-v041) also measured the unchanged `packages/flate/bench` mixed 2 MiB corpus with both Pion versions, the same compiler, lock and CPU, two warmups and 31 alternating rounds (load 5.71 → 5.49). Level 6 processes four copies per sample and level 1 processes six. Times are median / min / P95 in ms. Throughput and RSS list 0.1.6 then 0.1.7. Both levels produced byte-identical gzip streams that decoded to the original corpus with GNU gzip.

| Workload | 0.1.6 | 0.1.7 | MB/s | Peak RSS (MiB) | Delta | 0.1.6 / 0.1.7 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `compress6` | 33.819 / 32.650 / 34.624 | 25.924 / 25.477 / 26.295 | 248.05 / 323.59 | 8.93 / 7.02 | -23.3% | **1.30×** |
| `compress1` | 28.533 / 27.992 / 29.524 | 21.492 / 20.980 / 22.284 | 441.00 / 585.47 | 6.85 / 6.84 | -24.7% | **1.33×** |

- `compress6` stdout SHA-256 `850250c463598a4e3cb0921caaf8ce9dbacace5bc02d22ecfd86408ece64a26e`, gzip SHA-256 `5772e1d82d6e3ee1f80d1a7e21dc190b07c7fa0377288c89f6e13ceec2fb1d18`.
- `compress1` stdout SHA-256 `943acce11c58562b66393947fe05cdfe42a23eb9d80f41dc8f13028a133158c1`, gzip SHA-256 `459f62a7bdd71c97a322685b073c107f4e5b41bff3a95cdf6a377ebcf2bee00e`.

#### flate 0.1.11

CRC-32 now uses `simd_crc32_ieee_bytes` after clamping the slice bounds.
Native x86-64 can use PCLMULQDQ and SSE4.1. Wasm32 uses scalar SSA.
Removing the per-thread slicing table saves 16 KiB of table storage on each
thread that used CRC. On the 64 MiB checksum workload the new build took
14.36 ms versus 26.40 ms previously and 21.13 ms for Rust.

Old is flate 0.1.10 at `ac9e8a4d` with Pion `d599b924`. New is flate
0.1.11 with Pion `eddb5a0e`. These results include all seven compiler
and runtime commits as well as the package change. The [workloads](#png-013-and-flate-018)
use the same iteration counts as [0.1.10](#flate-0110). Rust 1.100.0
uses flate2 1.1.11, crc32fast 1.5.6 (1.5.5 for the six audit streams),
adler2 2.0.1 and image 0.25.10 for ICO. PNG uses Go 1.24.4.
The IDAT diagnostic compares only the two Pion builds.

Linux x86-64, Ryzen 7 PRO 8845HS, release builds, CPU 13 under
`flock ~/.cache/shelf/.bench-cpu.lock`. Each row uses one warmup and
31 rotating interleaved rounds in `scripts/bench_compare.py`, checking
stdout SHA-256 on every invocation. Wall time includes process startup
and output collection. The wait4 helper also recorded user plus system
CPU time for each child. Ratios are paired geometric means with separate
one-sided 95% lower and upper bounds. For each log time ratio, the bounds
are exp(mean ± 1.697261 × sample SD / √31), without multiplicity correction.
Ratios above one favor the new build.

##### Wall clock

| Workload | Old ms | New ms | Δ median | Ref ms | Old/new [LB95, UB95] | Ref/new [LB95, UB95] |
|---|---:|---:|---:|---:|---:|---:|
| CRC + Adler ×32 | 26.404 | 14.360 | -45.6% | 21.129 | 1.840 [1.811, 1.869] | 1.481 [1.450, 1.512] |
| gzip mixed ×10 | 15.414 | 11.394 | -26.1% | 18.451 | 1.364 [1.309, 1.421] | 1.608 [1.544, 1.675] |
| gzip L1 ×6 | 17.098 | 14.041 | -17.9% | 19.204 | 1.252 [1.205, 1.302] | 1.435 [1.371, 1.501] |
| gzip L6 ×4 | 27.187 | 27.196 | +0.0% | 42.716 | 1.075 [1.031, 1.121] | 1.625 [1.562, 1.690] |
| gzip entropy ×8 | 18.261 | 13.695 | -25.0% | 19.500 | 1.402 [1.358, 1.447] | 1.469 [1.438, 1.499] |
| gzip html ×8 | 55.523 | 46.667 | -15.9% | 69.140 | 1.175 [1.146, 1.205] | 1.466 [1.428, 1.506] |
| gzip json ×8 | 70.395 | 63.079 | -10.4% | 87.945 | 1.125 [1.091, 1.159] | 1.442 [1.324, 1.570] |
| gzip source ×8 | 66.800 | 58.813 | -12.0% | 83.225 | 1.102 [1.042, 1.167] | 1.386 [1.309, 1.467] |
| gzip text ×8 | 67.356 | 64.301 | -4.5% | 85.489 | 1.063 [1.016, 1.113] | 1.381 [1.305, 1.461] |
| gzip big16 ×2 | 97.948 | 85.942 | -12.3% | 104.366 | 1.149 [1.096, 1.205] | 1.189 [1.129, 1.253] |
| ICO PNG ×2400 | 22.555 | 22.276 | -1.2% | 25.111 | 1.024 [0.995, 1.054] | 1.136 [1.098, 1.175] |
| IDAT ×2400 | 12.753 | 13.989 | +9.7% | — | 0.938 [0.886, 0.993] | — |
| PNG RGBA8 ×50 | 56.502 | 54.219 | -4.0% | 108.003 | 1.043 [1.012, 1.075] | 2.060 [1.987, 2.135] |
| PNG palette ×50 | 32.175 | 31.981 | -0.6% | 64.759 | 1.013 [0.989, 1.038] | 2.037 [1.962, 2.116] |
| PNG RGBA16 ×30 | 302.344 | 239.233 | -20.9% | 644.487 | 1.170 [1.085, 1.262] | 2.393 [2.176, 2.631] |
| PNG Adam7 ×30 | 150.472 | 136.388 | -9.4% | 272.575 | 1.052 [0.987, 1.122] | 1.877 [1.763, 1.998] |
| PNG gray ×50 | 42.939 | 43.103 | +0.4% | 59.015 | 1.000 [0.987, 1.013] | 1.373 [1.339, 1.407] |
| PNG encode ×10 | 85.243 | 81.913 | -3.9% | 142.562 | 1.031 [0.980, 1.085] | 1.804 [1.723, 1.888] |

##### Process CPU

| Workload | Old ms | New ms | Δ median | Ref ms | Old/new [LB95, UB95] | Ref/new [LB95, UB95] |
|---|---:|---:|---:|---:|---:|---:|
| CRC + Adler ×32 | 25.238 | 13.285 | -47.4% | 19.982 | 1.918 [1.888, 1.949] | 1.524 [1.494, 1.554] |
| gzip mixed ×10 | 13.222 | 9.226 | -30.2% | 15.978 | 1.435 [1.377, 1.494] | 1.732 [1.661, 1.806] |
| gzip L1 ×6 | 15.703 | 12.583 | -19.9% | 17.906 | 1.264 [1.216, 1.314] | 1.450 [1.406, 1.495] |
| gzip L6 ×4 | 25.737 | 25.722 | -0.1% | 41.306 | 1.058 [1.017, 1.100] | 1.652 [1.596, 1.710] |
| gzip entropy ×8 | 16.920 | 12.064 | -28.7% | 18.168 | 1.440 [1.397, 1.484] | 1.516 [1.483, 1.550] |
| gzip html ×8 | 53.146 | 44.791 | -15.7% | 66.619 | 1.190 [1.165, 1.216] | 1.489 [1.456, 1.523] |
| gzip json ×8 | 68.749 | 61.528 | -10.5% | 84.901 | 1.126 [1.102, 1.152] | 1.397 [1.364, 1.431] |
| gzip source ×8 | 64.580 | 56.505 | -12.5% | 81.192 | 1.135 [1.110, 1.161] | 1.441 [1.405, 1.477] |
| gzip text ×8 | 63.536 | 60.534 | -4.7% | 80.873 | 1.052 [1.031, 1.074] | 1.339 [1.314, 1.365] |
| gzip big16 ×2 | 91.273 | 81.378 | -10.8% | 100.183 | 1.138 [1.112, 1.165] | 1.236 [1.207, 1.266] |
| ICO PNG ×2400 | 19.885 | 19.456 | -2.2% | 22.559 | 1.040 [1.016, 1.064] | 1.175 [1.149, 1.201] |
| IDAT ×2400 | 11.077 | 11.661 | +5.3% | — | 0.939 [0.880, 1.002] | — |
| PNG RGBA8 ×50 | 55.155 | 52.829 | -4.2% | 106.842 | 1.045 [1.014, 1.078] | 2.089 [2.018, 2.163] |
| PNG palette ×50 | 30.716 | 30.334 | -1.2% | 63.195 | 1.015 [0.991, 1.041] | 2.080 [2.000, 2.164] |
| PNG RGBA16 ×30 | 255.222 | 224.918 | -11.9% | 541.937 | 1.111 [1.079, 1.144] | 2.390 [2.305, 2.478] |
| PNG Adam7 ×30 | 137.763 | 133.936 | -2.8% | 253.987 | 1.018 [0.981, 1.056] | 1.873 [1.790, 1.959] |
| PNG gray ×50 | 41.684 | 41.908 | +0.5% | 57.569 | 1.001 [0.989, 1.013] | 1.382 [1.349, 1.416] |
| PNG encode ×10 | 81.692 | 80.072 | -2.0% | 134.526 | 1.027 [0.990, 1.066] | 1.791 [1.734, 1.850] |

All 17 externally referenced rows in this **workspace combination** cleared
parity on both clocks. PNG and ICO resolved flate 0.1.11 by path here.
Their standalone tags resolve older versions. Against the old Pion build, the
gzip L6 wall median rose by 0.009 ms even though the paired ratio favored
the new build. Gray PNG rose by 0.164 ms and its paired interval spanned
one. The shared host showed substantial timing variation, particularly
on RGBA16 and Adam7.

##### Standalone tags and workspace dependencies

A separate 31-round comparison uses `PION_REV = eddb5a0e` throughout with the same CPU, harness, reference versions, clocks and confidence calculation as above. Each standalone build uses the files of its own tag, including all relative path dependencies. Workspace builds use `cb332355` throughout.

| Root | Standalone revision | Standalone dependencies | Workspace dependencies |
|---|---|---|---|
| flate 0.1.11 | `b85e7af5` | none | none |
| png 0.1.3 | `9c33462e` | flate 0.1.8 | flate 0.1.11 |
| ico 0.1.2 | `ce204602` | bmp 0.1.1, png 0.1.3, flate 0.1.9 | bmp 0.1.1, png 0.1.3, flate 0.1.11 |

Each cell reports wall median/min/p95 ms · MB/s · peak MiB. Throughput counts uncompressed bytes, RGBA bytes for PNG and input bytes for ICO. The L1 and L6 rows include verification. The checksum row counts input once. SHA-256 matched across all three binaries on every invocation.

| Workload | Reference | Standalone | Workspace | SHA-256 prefix |
|---|---|---|---|---|
| CRC + Adler ×32 | 30.25/21.22/51.42 · 2218.56 · 4.16 | 21.37/14.47/35.53 · 3140.55 · 3.72 | 21.70/14.97/31.33 · 3093.07 · 3.71 | `4b367f57c0b62d30` |
| gzip mixed ×10 | 25.95/20.44/55.06 · 808.09 · 7.63 | 17.06/14.30/47.70 · 1229.32 · 5.85 | 16.68/13.28/43.39 · 1257.44 · 5.85 | `6c4fcdae9eaa30bc` |
| gzip L1 ×6 | 23.39/19.04/29.36 · 537.92 · 6.98 | 16.17/12.35/21.21 · 778.26 · 6.84 | 15.83/12.24/20.53 · 795.07 · 6.82 | `943acce11c58562b` |
| gzip L6 ×4 | 52.49/41.31/62.03 · 159.83 · 7.00 | 32.59/25.28/40.64 · 257.41 · 7.02 | 32.16/23.54/41.56 · 260.84 · 7.02 | `850250c463598a4e` |
| gzip entropy ×8 | 21.30/18.29/27.92 · 1575.26 · 18.25 | 16.48/11.89/21.65 · 2035.53 · 13.73 | 16.77/12.26/22.48 · 2000.67 · 13.74 | `e6b18684877bbbcd` |
| gzip big16 ×2 | 93.21/81.00/112.78 · 359.99 · 40.20 | 78.43/63.66/92.78 · 427.84 · 39.08 | 77.15/63.95/93.33 · 434.92 · 39.13 | `62336fe915607e76` |
| PNG RGBA8 ×50 | 119.33/98.48/203.37 · 439.36 · 7.45 | 58.93/52.22/87.93 · 889.72 · 4.91 | 58.53/52.38/87.53 · 895.69 · 4.79 | `8666524c93553050` |
| PNG gray ×50 | 77.97/63.29/151.37 · 672.45 · 7.90 | 51.03/45.26/101.03 · 1027.48 · 4.04 | 49.55/44.92/87.64 · 1058.12 · 4.04 | `4443c1ab08587854` |
| PNG encode ×10 | 145.20/109.60/175.62 · 72.21 · 10.16 | 87.70/63.15/105.48 · 119.57 · 5.78 | 93.76/62.80/123.98 · 111.83 · 5.78 | `e1c837289c3a0ec5` |
| ICO PNG ×2400 | 24.06/18.40/29.13 · 65.64 · 2.75 | 22.99/17.29/30.52 · 68.70 · 1.82 | 20.39/16.19/27.67 · 77.45 · 1.82 | `1c36e9d46fe44582` |

| Workload | Ref/tag wall | Ref/workspace wall | CPU ms ref/tag/workspace | Ref/tag CPU | Ref/workspace CPU |
|---|---|---|---|---|---|
| CRC + Adler ×32 | 1.4096 [1.3177,1.5080] | 1.4160 [1.3440,1.4918] | 26.26/18.21/18.48 | 1.4468 [1.3842,1.5121] | 1.4388 [1.3913,1.4879] |
| gzip mixed ×10 | 1.4460 [1.3302,1.5719] | 1.4994 [1.3474,1.6685] | 20.68/12.46/12.48 | 1.6614 [1.5973,1.7281] | 1.6514 [1.5977,1.7068] |
| gzip L1 ×6 | 1.4486 [1.3769,1.5240] | 1.4839 [1.4222,1.5482] | 21.55/14.67/14.15 | 1.4890 [1.4149,1.5671] | 1.5221 [1.4581,1.5889] |
| gzip L6 ×4 | 1.5622 [1.5131,1.6129] | 1.5613 [1.4588,1.6711] | 49.62/30.73/29.84 | 1.6133 [1.5630,1.6651] | 1.6282 [1.5596,1.6999] |
| gzip entropy ×8 | 1.3379 [1.2705,1.4089] | 1.3058 [1.2466,1.3678] | 19.87/15.02/15.20 | 1.3706 [1.2987,1.4465] | 1.3362 [1.2734,1.4021] |
| gzip big16 ×2 | 1.2037 [1.1622,1.2466] | 1.2135 [1.1764,1.2517] | 91.49/77.12/75.37 | 1.1989 [1.1637,1.2352] | 1.2146 [1.1830,1.2471] |
| PNG RGBA8 ×50 | 2.0136 [1.8816,2.1548] | 2.0281 [1.9219,2.1402] | 117.80/57.67/56.47 | 1.9943 [1.9093,2.0830] | 2.0348 [1.9537,2.1192] |
| PNG gray ×50 | 1.4922 [1.4069,1.5826] | 1.5604 [1.4416,1.6891] | 75.37/47.55/46.26 | 1.4620 [1.3929,1.5344] | 1.5533 [1.4924,1.6166] |
| PNG encode ×10 | 1.7269 [1.6588,1.7978] | 1.6504 [1.5508,1.7563] | 140.59/83.89/84.02 | 1.7302 [1.6733,1.7892] | 1.6978 [1.6171,1.7825] |
| ICO PNG ×2400 | 1.0219 [0.9768,1.0691] | 1.1332 [1.0797,1.1893] | 21.50/20.64/18.47 | 1.0397 [0.9989,1.0823] | 1.1460 [1.0921,1.2026] |

Both flate drivers were byte-identical across configurations. Their measured differences reflect run variation. The workspace cleared parity on both clocks for 10/10 rows, the standalone builds for 9/10. The ICO tag interval includes parity on both clocks, so the earlier 1.110× standalone result did not repeat with a lower bound above one.

##### Checksum throughput and footprint

Times are median / minimum / P95 in ms. MB/s counts input bytes once
for the combined CRC-32 and Adler-32 pass.

| Build | Wall ms | CPU ms | Wall MB/s | CPU MB/s | Peak RSS (MB) |
|---|---:|---:|---:|---:|---:|
| old | 26.404 / 24.018 / 29.793 | 25.238 / 23.005 / 28.351 | 2541.7 | 2659.0 | 3.887 |
| new | 14.360 / 13.527 / 15.699 | 13.285 / 12.438 / 14.426 | 4673.2 | 5051.5 | 3.858 |
| rust | 21.129 / 18.920 / 24.483 | 19.982 / 17.906 / 23.136 | 3176.2 | 3358.5 | 4.383 |

The flate smoke program changed from 106,654 to 106,026 B in `.text`,
5,840 to 5,904 B in `.rodata`, 120,384 to 119,808 B in stripped ELF,
and 61,372 to 60,028 B in Wasm32. The stripped roaring benchmark
stayed at 69,784 B without CRC calls.

The shared native CRC fallback reserves an 8 KiB table per process.
The smoke ELF's `.bss` grew from 1,640 to 9,864 B. The removed 16 KiB
per-thread table was allocated at runtime.

##### IDAT follow-up

The initial 31 pairs put the upper wall bound below one. An independent
121-round run added the old package built with the new compiler (middle)
under the same lock and CPU affinity. The samples remain separate.
All outputs had SHA-256
`8f27495c31ceda3903b8a395dfef967f31d07bf9e9125967af6e2ff2e0674280`.

| Metric | Old / middle / new median ms | Old/middle [LB95, UB95] | Middle/new [LB95, UB95] | Old/new [LB95, UB95] |
|---|---:|---:|---:|---:|
| Wall | 11.988 / 12.240 / 11.829 | 0.987 [0.965, 1.010] | 1.004 [0.982, 1.026] | 0.991 [0.969, 1.013] |
| CPU | 10.764 / 10.915 / 10.552 | 0.989 [0.965, 1.013] | 1.005 [0.981, 1.029] | 0.993 [0.970, 1.017] |

The second run did not confirm the slowdown. All six intervals span one.
After normalizing addresses and package identifiers, the disassembly
matched across all three builds for both Huffman loops, dynamic tree
reading, literal/length table construction, Adler-32 and the zlib range
decoder. The shared raw inflate function grew by 13 B in the new package.

##### Compiler pin checks

For the seven other workloads both builds used the same package source.
The ratios below compare Pion `d599b924` with `eddb5a0e` under the same
lock on CPU 13. We retained the initial 384 pairs for every workload.
Where wall timing was inconclusive at the 2% threshold, the final decision
uses an independent 1,536-pair repeat on the same input. Both samples
are shown separately. Each final sample met LB95 > 1/1.02 and UB95 ≥ 1
on both clocks, without adjustment for multiple testing or retesting.

| Workload | Pairs | Wall old / new ms | Wall ratio [LB95, UB95] | CPU old / new ms | CPU ratio [LB95, UB95] |
|---|---:|---:|---:|---:|---:|
| unicode_props CJK/Hangul ×600 | 384 | 91.403 / 90.877 | 1.0119 [0.9951, 1.0289] | 82.994 / 82.850 | 1.0024 [0.9934, 1.0115] |
| roaring mixed union ×100 | 384 | 241.141 / 238.948 | 1.0038 [0.9837, 1.0244] | 220.367 / 218.988 | 0.9961 [0.9897, 1.0024] |
| LruCache hot hit | 384 | 32.652 / 32.522 | 1.0071 [0.9864, 1.0281] | 27.165 / 27.236 | 1.0070 [0.9972, 1.0170] |
| pinyin primary ×2500 | 384 | 19.634 / 19.632 | 0.9987 [0.9820, 1.0157] | 15.508 / 15.549 | 1.0013 [0.9913, 1.0114] |
| brotli web decode ×10 | 384 | 20.652 / 20.376 | 1.0000 [0.9784, 1.0220] | 16.997 / 16.951 | 1.0009 [0.9893, 1.0127] |
| brotli web decode ×10 | 1536 | 19.956 / 19.845 | 0.9933 [0.9836, 1.0030] | 16.585 / 16.595 | 1.0032 [0.9978, 1.0085] |
| markdown GFM | 384 | 33.118 / 33.193 | 1.0145 [0.9953, 1.0341] | 28.771 / 28.669 | 0.9940 [0.9841, 1.0039] |
| crdt text 20000 ×10 | 384 | 297.494 / 293.249 | 1.0145 [0.9998, 1.0294] | 295.980 / 291.894 | 1.0079 [0.9968, 1.0191] |

### decimal

参考实现：Rust [`rust_decimal`](https://github.com/paupino/rust-decimal) `=1.37.2`（`--release`，`rustc 1.100.0`）。`--warmup 1 --rounds 5`，标准负载 `sh packages/decimal/bench/run_bench.sh`，对抗负载 `sh packages/decimal/audit/run_audit.sh`。详见 [`packages/decimal/README.md`](packages/decimal/README.md)。

**1. 混合十进制解析 + 格式化（500,000 ops，6.56 MB）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_decimal`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 54.734 | 52.278 | 57.783 | 119.78 | 109.47 | 5.36 MiB | **0.81x** |
| `rust_decimal` (`1.37.2`) | 44.605 | 42.538 | 46.936 | 146.98 | 89.21 | 3.38 MiB | 1.00x (baseline) |

- Verified common stdout SHA-256: `6a0482dc3aee4ddc3a4c80783d683008c2445a1dccd3fd2ec58e8cbffef1ae48`

**2. 账单算术流（400,000 笔交易 × 5 种运算 = 2,000,000 ops）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_decimal`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 67.804 | 65.193 | 70.656 | 33.90 | **1.72 MiB** | **0.60x** |
| `rust_decimal` (`1.37.2`) | 40.552 | 40.441 | 41.076 | 20.28 | 1.81 MiB | 1.00x (baseline) |

- Verified common stdout SHA-256: `3d0da5b89dfe19db270abada6e5ea031da0006e447090b5e4e684c4f1ba92f50`

**3. 排序 + 聚合 + 银行家舍入（500,000 ops）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_decimal`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 126.927 | 120.636 | 129.210 | 253.85 | 7.91 MiB | **0.36x** |
| `rust_decimal` (`1.37.2`) | 45.269 | 43.706 | 46.540 | 90.54 | 4.12 MiB | 1.00x (baseline) |

- Verified common stdout SHA-256: `d83ad65315d2b3ccb76bcd83b313962ed82c2f7511163a437f3549806d38f7dd`

**4. 对抗负载（各项 stdout SHA-256 与 `rust_decimal =1.37.2` 逐字节一致）**

| Workload | Ops | Pion Median (ms) | Rust Median (ms) | Pion ns/op | Peak RSS (Pion / Rust) | Speedup (vs `rust_decimal`) | Verified SHA-256 |
| --- | ---: | ---: | ---: | ---: | --- | ---: | --- |
| **A1** `Decimal::sort`: McIlroy killer (50k) | 50,000 | **15.732** | 11.951 | 314.65 | 6.70 / 3.14 MiB | **0.76x** | `c8ee2657…5ae0ec8cc` |
| **A2** `Decimal::sort`: same values, random (50k) | 50,000 | 19.647 | 12.322 | 392.95 | 6.70 / 3.14 MiB | **0.63x** | `c8ee2657…5ae0ec8cc` |
| **A3** Full-width 96×96 `checked_mul` | 2,000,000 | 151.264 | 82.603 | 75.63 | **1.75** / 1.84 MiB | **0.55x** | `7f2dffc2…08d3a8e7` |
| **A4** `checked_div` (32/64/96-bit divisors) | 2,000,000 | 213.339 | 97.042 | 106.67 | **1.75** / 1.84 MiB | **0.45x** | `8967bce6…63c0a381a` |
| **A5** `from_scientific` (50k × 10) | 500,000 | 48.237 | 28.138 | 96.47 | 5.69 / 3.47 MiB | **0.58x** | `2032d34f…23b77ce16` |
| **A6** `sqrt` (100k random 96-bit) | 100,000 | 576.608 | 344.611 | 5,766.08 | **1.77** / 1.86 MiB | **0.60x** | `52e54afd…8478868df` |

红队：15/15 单测；对 `rust_decimal =1.37.2` 167,139 次运算差分，33 类运算中 27 类 100% 逐位一致（0 不一致），`judge_exact.py` 0 精度回退，审计 16/16，Native / Wasm32 × debug / `--release` stdout SHA-256 一致；Introsort 把 50k McIlroy 快排杀手从 2,872.7 ms（0.004x）降到 15.732 ms（0.76x）。领先项：Bench 2、A3、A4、A6 峰值 RSS 低于 Rust（如 Bench 2 为 1.72 vs 1.81 MiB）。落后项：全部吞吐项均慢于 Rust——解析格式化 0.81x、账单算术 0.60x、排序聚合 0.36x（`Array[Decimal]` 元素装箱，RSS 7.91 vs 4.12 MiB）、96×96 乘法 0.55x、除法 0.45x、`from_scientific` 0.58x、`sqrt` 0.60x（`Result[Decimal, DecimalError]` 装箱开销，且尚无原生 `UInt128` / `umulh`，宽乘用 32-bit 分段乘法）。另：`round` / `round_dp` / `rescale` 经内部整数标签 `round_dp_code` 实现，以绕开 `pionc 69a0189d` `--release` 跨包内联无字段枚举变体的编译器 bug。

### template

参考实现：Rust [`minijinja`](https://github.com/mitsuhiko/minijinja) `=3.1.0`（`--release`，`opt-level = 3`，`lto = "thin"`，`codegen-units = 1`，features `["builtins", "json", "preserve_order"]`，未开启 `speedups` SIMD `v_htmlescape`）。`--warmup 1 --rounds 5`，`sh packages/template/bench/run_bench.sh`。详见 [`packages/template/README.md`](packages/template/README.md)。

**1. HTML 页面 SSR（`extends` + `block` + `super()` + 20 行 `for` + HTML 自动转义 + 过滤器，10,000 次渲染，输出 23.77 MB）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_minijinja`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 156.054 | 151.756 | 163.427 | 152.32 | 15605.36 | 2.50 MiB | **0.77x** |
| `rust_minijinja` | 119.374 | 118.096 | 128.775 | 199.12 | 11937.37 | 3.08 MiB | 1.00x (baseline) |

_SHA-256 verified identical: `e4fc33828ccace7ee949020a4217baa4ddde3f1f54a4c1d0e4085d3695ee1b39`._

**2. AI Agent Prompt 渲染（条件 + 工具列表 + HTML 安全 `tojson(indent=2)` + `join` + `default`，20,000 次渲染，输出 9.14 MB）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_minijinja`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 69.348 | 67.615 | 75.506 | 131.80 | 3467.40 | 2.41 MiB | **1.39x** |
| `rust_minijinja` | 96.668 | 93.433 | 98.112 | 94.55 | 4833.41 | 2.88 MiB | 1.00x (baseline) |

_SHA-256 verified identical: `ed6753c873c8a3aeace7d3ceb6df3ce580c9d238f3e45261441a2f6907135a0a`._

**3. 编译 + 渲染端到端（3 个模板含 `extends` + `include` + `for` + HTML 转义，2,000 次迭代，输出 938 KB）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_minijinja`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 25.865 | 23.871 | 26.727 | 36.27 | 12932.44 | 2.30 MiB | **1.52x** |
| `rust_minijinja` | 39.368 | 37.992 | 40.312 | 23.83 | 19683.79 | 3.12 MiB | 1.00x (baseline) |

_SHA-256 verified identical: `1561f2114958a0d8e74a73a6d50ccf3a69514b983377865297dfef8698fa5b63`._

**4. 对抗负载（`sh packages/template/audit/run_audit.sh bench`，SHA-256 一致）**

| Workload | `pion` median | `rust_minijinja` median | Speedup (vs `rust_minijinja`) |
| --- | ---: | ---: | ---: |
| `bench_set_concat_20k` (`ns.s ~ 'x'`) | 18.87 ms | 54.55 ms | **2.89x** |
| `bench_unique_20k` (`range(20000)\|unique`) | 10.95 ms | 15.96 ms | **1.46x** (was 738.4 ms / 0.026x) |
| `bench_macro_50k` | 29.98 ms | 30.71 ms | **1.02x** |
| `bench_html_escape_50k` | 31.19 ms | 25.39 ms | **0.81x** |
| `bench_filters_50k` | 54.00 ms | 43.52 ms | **0.81x** |
| `bench_loop_200k` | 36.79 ms | 24.73 ms | **0.67x** |
| `bench_sort_20k` (reversed `\|sort`) | 13.50 ms | 9.10 ms | **0.67x** (was 1757.8 ms / 0.005x) |
| `bench_attr_lookup_100k` | 56.65 ms | 30.91 ms | **0.55x** |

红队：45/45 单测；审计 29/29；对 `minijinja =3.1.0` 差分 251 / 283 逐字节一致，283 / 283 Native vs Wasm32 逐字节一致（0 Wasm32 trap）；62 / 62 DoS 矩阵 0 SIGSEGV / SIGABRT / OOM / 超时。领先项：Prompt 渲染 **1.39x**、编译 + 渲染 **1.52x**、`bench_set_concat_20k` **2.89x**、`bench_unique_20k` **1.46x**，标准负载峰值 RSS 均更低（2.30–2.50 vs 2.88–3.12 MiB）。落后项：HTML SSR 0.77x，渲染密集循环与属性查找 0.55x–0.81x（树遍历 AST 解释器 vs MiniJinja 字节码 VM 与哈希索引查找；且 Rust 基线未开 `speedups`）。已知差异（32 / 283 例，均为 P2）：未实现 `{% for ... recursive %}` / `loop(...)`、`loop.changed(...)`、`{% break %}` / `{% continue %}`、`self.<block>()`、`{%+` / `+%}`、`|format`、`|pprint`、`debug` 全局与宏 `.name` / `.arguments`；元组渲染为列表、极大 / 极小浮点用科学计数法、`-0.0` 部分路径输出 `0.0`；`-2 ** 2`、`2 ** 3 ** 2` 按 Python / Jinja2 优先级（`-4` / `512`）。

### cron

参考实现：Rust [`croner`](https://github.com/Hexagon/croner-rust) `=2.1.0` + `chrono` `=0.4.39`（`cargo build --release`）、Go [`robfig/cron/v3`](https://github.com/robfig/cron) `v3.0.1`；对抗负载另对照 Java Quartz 2.3.2。`--warmup 1 --rounds 5`，标准负载 `sh packages/cron/bench/run_bench.sh`，对抗负载 `sh packages/cron/audit/run_audit.sh` §7。详见 [`packages/cron/README.md`](packages/cron/README.md)。

**W1: Parse 100 Production Cron Expressions × 1,000 Rounds (100,000 parse ops)**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_croner`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 23.914 | 22.227 | 27.972 | 239.14 | 1.75 MiB | 6.36x |
| `rust_croner` | 152.088 | 146.412 | 171.631 | 1520.88 | 5.66 MiB | 1.00x (baseline) |
| `go_robfig` | 50.801 | 45.282 | 52.404 | 508.01 | 12.28 MiB | 2.99x |

_SHA-256 verified identical across all implementations and rounds: `1be910972faf8b39adb7459b4b9cb4354c69f49b106a23b21b0bf58306a6d321`._

**W2: Next-After Stepping (100 Expressions × 20 Rounds × 50 Steps = 100,000 `next_after` ops)**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_croner`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 15.311 | 14.351 | 16.666 | 153.11 | 1.77 MiB | 5.13x |
| `rust_croner` | 78.508 | 73.963 | 83.178 | 785.08 | 5.67 MiB | 1.00x (baseline) |
| `go_robfig` | 141.102 | 132.285 | 142.351 | 1411.02 | 4.55 MiB | 0.56x |

_SHA-256 verified identical across all implementations and rounds: `58ad2a568af15f5aabd5ea178ade64496cd0f4f14c0cf778e71aa15a09db851f`._

**W3: Sparse / Rare Dates Stepping (`0 0 29 2 *`, `0 0 31 12 *`, `0 0 30 4 *`, `0 0 1 1 *`, `0 0 31 1,3,5,7,8,10,12 *`, 10,000 ops)**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_croner`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 8.095 | 7.655 | 13.684 | 809.45 | 1.75 MiB | 3.47x |
| `rust_croner` | 28.057 | 27.752 | 41.915 | 2805.67 | 5.48 MiB | 1.00x (baseline) |
| `go_robfig` | 34.111 | 33.779 | 41.001 | 3411.12 | 4.41 MiB | 0.82x |

_SHA-256 verified identical across all implementations and rounds: `54226233917f64c1af181715a2cdb1e62a4d03c24a0000cfaa2ff82f14367747`._

**W4: Friday the 13th (`0 0 13 * 5` with `dom_and_dow = true`, 10,000 ops, Pion vs Rust `croner`)**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_croner`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 8.962 | 7.829 | 9.591 | 896.16 | 1.75 MiB | 6.98x |
| `rust_croner` | 62.558 | 60.504 | 64.561 | 6255.83 | 5.45 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `329bd33da0317b71d7d614d94a091b1498227820e127a83d6750ab7a343fb3ee`._

**Adversarial Workloads A1–A6 (`sh packages/cron/audit/run_audit.sh` §7, `Darwin arm64`, `--warmup 1 --rounds 5`, SHA-256 verified identical)**

| Workload | Pion | Rust `croner` 2.1.0 | Go `robfig` v3.0.1 | Java `Quartz` 2.3.2 | Pion vs best upstream |
| --- | ---: | ---: | ---: | ---: | ---: |
| A1 Quartz `L`/`W`/`#`/`nL` stepping (320k ops) | 123.43 ns/op | 1,040.21 ns/op | — | 2,085.80 ns/op | **8.43x faster** |
| A2 Quartz `LW` / `L-n` stepping (200k ops) | 137.21 ns/op | — | — | 2,704.71 ns/op | **19.71x faster** |
| A3 7-field year ranges/steps/lists (66.8k ops) | 237.63 ns/op | — | — | 3,558.31 ns/op | **14.97x faster** |
| A4 Impossible date + 157-item year list (2k searches) | 9,624.88 ns/op | — | — | 346,684.19 ns/op | **36.02x faster** |
| A5 Reject 21 malformed expressions (420k ops) | 95.53 ns/op | 919.47 ns/op | 310.42 ns/op | — | **3.25x faster** |
| A6 Long explicit lists up to 2 KB (60k parses) | 5,350.61 ns/op | 21,389.53 ns/op | 15,941.90 ns/op | — | **2.98x faster** |

_9,999-item year list DoS probe (`0 0 0 31 2,4,6,9,11 ? 1,2,...,9999`, single `next_after`): **0.008 s** wall-clock (including process start), down from 10.042 s prior to year-bitmap precompilation._

红队：15/15 单测；对抗负载 A1–A6 与上游 SHA-256 一致，对最佳上游 2.98x–36.02x；9,999 项年份列表 DoS 探针（单次 `next_after`）由年份位图预编译前的 10.042 s 降至 0.008 s（含进程启动）。领先项：W1–W4 全部快于 `croner`（3.47x–6.98x），峰值 RSS 最低（1.75–1.77 MiB）。落后 / 口径说明：W2–W3 中 Go `robfig` 慢于 `croner`（0.56x / 0.82x）；W3 / W4 墙钟约 9.5–10.8 ms，进程启动占明显比例；`robfig` 不接受 `7` 表示周日、无 `dom_and_dow` AND 选项（故不参与 W4）、单次前瞻上限 `t.Year() + 5`（W3 闰日步进限定在 `2024..2088`）；`packages/cron` 只处理 UTC 民用时间 / Unix 秒，不做 IANA 时区与 DST 调整。

### msgpack

参考实现：Rust [`rmpv`](https://github.com/3Hren/msgpack-rust) `1.3.1`（`--release`，`read_value` 动态树）、Go [`vmihailenco/msgpack/v5`](https://github.com/vmihailenco/msgpack) `v5.4.1`（`any` / `map[string]any`，`SetSortMapKeys(true)`）。`--warmup 1 --rounds 5`，标准负载 `sh packages/msgpack/bench/run_bench.sh`，对抗与惯用口径对比来自 `audit/run_audit.sh`。详见 [`packages/msgpack/README.md`](packages/msgpack/README.md)。

**Workload 1: Nested RPC/Telemetry Decode (40 × 2,000 = 80,000 records)**

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `67 B` (`sha256:988b268324c5f308...`) | Input: `13655320 B` | Ops: `80000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs go_vmihailenco) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | **71.684** | 70.188 | 75.939 | **190.49** | **896.06** | 7.66 MiB | **1.65x** |
| `rust_rmpv` | 108.612 | 95.365 | 113.814 | 125.73 | 1357.65 | 6.62 MiB | 1.09x |
| `go_vmihailenco` | 118.004 | 114.465 | 122.632 | 115.72 | 1475.05 | 15.77 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `988b268324c5f308408ec8f8c6f2b855114df4704c463f0240a64a64e491c1df`._

**Workload 2: Nested RPC/Telemetry Encode (50,000 records)**

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `48 B` (`sha256:76af0c6f9e92027a...`) | Ops: `50000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs go_vmihailenco) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | **36.296** | 35.673 | 38.111 | **725.92** | **1.78 MiB** | **1.30x** |
| `rust_rmpv` | 37.416 | 35.998 | 38.195 | 748.32 | 1.98 MiB | 1.26x |
| `go_vmihailenco` | 47.108 | 46.527 | 48.053 | 942.17 | 11.25 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `76af0c6f9e92027a3c488da154c32a0c13b5bba73a8aec34daa7ed9e2d7377f2`._

**Workload 3: Large `bin` + `str` + `array` Decode (4 × ~16 MiB = ~64 MiB)**

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `57 B` (`sha256:556ed267b0263a59...`) | Input: `64811276 B`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs go_vmihailenco) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 29.840 | 28.826 | 31.210 | 2171.92 | **37.64 MiB** | 0.81x |
| `rust_rmpv` | 25.849 | 24.355 | 28.997 | 2507.25 | 40.06 MiB | 0.94x |
| `go_vmihailenco` | **24.195** | 23.763 | 26.274 | **2678.71** | 67.84 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `556ed267b0263a59107e7938427c471ffe6938cdf76b06c916625136a90d7ed1`._

**Idiomatic & Adversarial Comparison (from `audit/run_audit.sh`, SHA-256 verified)**

| Workload | Pion | Go (idiomatic struct / `any`) | Rust `rmpv::read_value` | Rust `rmpv::read_value_ref` |
| --- | ---: | ---: | ---: | ---: |
| W1 decode-rpc 80k (vs Go typed struct) | 69.9 ms | **61.9 ms** (struct, Go 1.13×) / 119.9 ms (`any`) | 96.6 ms | — |
| W1 RPC generic tree walk (80k) | 62.5 ms | 116.1 ms (`any`) | 94.6 ms | **54.5 ms** (Rust ref 1.15×) |
| W2 encode-rpc 50k (vs Go typed struct) | 39.4 ms | **27.8 ms** (struct, Go 1.42×) / 48.0 ms (`any`) | 37.6 ms | — |
| 1M `int` array ×5 | 82.9 ms | 120.9 ms (`any`) | 60.9 ms | **53.2 ms** |
| 1M `float32` array ×5 | 69.9 ms | 112.6 ms (`any`) | 59.6 ms | **48.6 ms** |
| 1M `float64` array ×5 | 81.5 ms | 117.8 ms (`any`) | 63.3 ms | **54.7 ms** |
| Depth 100 × 10k ×5 (`decode_iter` path) | 396.1 ms | **241.5 ms** (`any`) | 530.7 ms | 397.3 ms |
| 10k-key `str` map ×50 (dup reject) | **43.8 ms** | 62.2 ms (Go map) | 121.1 ms | — |
| Streaming 256 KiB / 65,536 frames (`decode_prefix_at`) | 14.9 ms (2.3 MiB RSS) | 22.5 ms | **12.8 ms** | — |
| Streaming 2 MiB / 524,288 frames (`decode_prefix_at`) | 52 ms (5.7 MiB RSS) | 103 ms | **36 ms** | — |
| HashDoS 262,144 crafted uint64 keys (`reject_duplicate_keys`) | **30 ms** (random: 34 ms) | 55 ms (Go map) | 57 ms (HashSet) | — |

红队：27/27 单测 + 11 个红队审计测试；15 个官方 `msgpack-test-suite` 套件全量移植。领先项：对动态树基线，W1 RPC 解码 1.65x（vs Go）/ 1.52x（vs Rust）、W2 RPC 编码 1.30x / 1.03x，峰值 RSS 最低；keyed SipHash-1-3 使 262,144 个构造键 HashDoS 用时 30 ms（与随机键 34 ms 相当），优于 Go / Rust；`decode_prefix_at` 去掉整缓冲 `to_string()` 缓存后 2 MiB / 524,288 帧流式解码 52 ms（5.7 MiB RSS）。落后项：W3 64 MiB 大载荷 0.81x（vs Go）/ 0.87x（vs Rust），因 Pion 对 12.5 MiB 多字节 UTF-8 做完整标量 RFC 3629 校验（Go `msgpack` 跳过校验，Rust 用 SIMD `from_utf8`）；Go 类型化 struct 仍更快（解码 1.13×、编码 1.42×），Rust 零拷贝 `read_value_ref` 在借用树（1.15×）与 1M 稠密数值数组（1.44–1.56×）上仍更快。

### json5

参考实现：Rust [`json5`](https://github.com/callum-oakley/json5-rs) `=1.3.8` + `serde_json` `=1.0.140`（`preserve_order`）+ [`json-patch`](https://github.com/idubrov/json-patch) `=4.2.0`（`--release`，LTO）、Node.js `json5@2.2.3` + `fast-json-patch@3.1.1`（Node v24.22.2）。`--warmup 1 --rounds 5`，`sh packages/json5/bench/run_bench.sh`，对抗负载来自 `packages/json5/audit`。详见 [`packages/json5/README.md`](packages/json5/README.md)。

**Workload 1: Large Commented JSON5 Config Parse (60× 95.6 KB = 5.74 MB)**

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `181 B` (`sha256:0a2adae864081868...`) | Input: `5738040 B` | Ops: `60`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_json5) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 46.070 | 43.051 | 47.728 | 124.55 | 767840.28 | 2.58 MiB | 0.98x |
| `rust_json5` | 45.344 | 43.230 | 46.249 | 126.54 | 755736.10 | 2.84 MiB | 1.00x (baseline) |
| `node_json5` | 335.266 | 311.695 | 346.727 | 17.11 | 5587772.92 | 71.67 MiB | 0.14x |

_Note: Against the earlier `pest`-based Rust `json5 =0.4.1` (271.919 ms median / 21.10 MB/s), `pion` is **5.48x faster**. Against the rewritten Rust `json5 =1.3.8`, `pion` matches within 2% (0.98x median, faster min) with lower peak RSS (2.58 MiB vs 2.84 MiB) and is **7.28x faster** than Node `json5@2.2.3`._

**Workload 2: JSON5 → Standard JSON Serialization Roundtrip (40× 95.6 KB = 3.83 MB)**

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `63 B` (`sha256:0c48002fe75458d2...`) | Input: `3825360 B` | Ops: `40`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_json5) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 47.108 | 45.472 | 51.839 | 81.20 | 1177703.12 | 2.84 MiB | 0.84x |
| `rust_json5` | 39.354 | 38.548 | 40.435 | 97.20 | 983857.28 | 3.06 MiB | 1.00x (baseline) |
| `node_json5` | 239.411 | 220.521 | 263.252 | 15.98 | 5985281.25 | 70.34 MiB | 0.16x |

_Honest trade-off: `pion` trails Rust `json5 1.3.8 + serde_json` by ~16% (0.84x) on serialize roundtrip due to its 100% iterative serializer task stack (trading stack-overflow immunity for extra heap task pushes) compared to `serde_json`'s recursive stack serializer, while outperforming Node `json5@2.2.3 + JSON.stringify` by **5.08x** with 25× lower peak RSS._

**Workload 3: RFC 6902 Patch Apply + RFC 6901 Pointer Query (100,000 ops)**

50,000 RFC 6901 `pointer_get` queries (including `~0`/`~1` escaped keys and array indices) + 50,000 atomic RFC 6902 `apply_patch` operations (7-op patches covering `test`, `replace`, `add` `/-`, `remove`, `move`, `copy`):

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `95 B` (`sha256:890c0a8943a1b7c0...`) | Ops: `100000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs rust_json_patch) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 106.641 | 103.842 | 119.429 | 1066.41 | 2.00 MiB | 1.31x |
| `rust_json_patch` | 140.022 | 134.873 | 148.554 | 1400.22 | 2.14 MiB | 1.00x (baseline) |
| `node_fast_json_patch` | 266.937 | 256.552 | 303.542 | 2669.37 | 52.78 MiB | 0.52x |

_`pion` leads Rust `json-patch =4.2.0` by **1.31x** (1,066 ns/op vs 1,400 ns/op) and Node `fast-json-patch@3.1.1` by **2.50x**, at 2.00 MiB peak RSS._

**Adversarial Benchmarks (A1–A8, `packages/json5/audit`)**

Measured on `Darwin arm64` (`--warmup 1 --rounds 5`, strictly interleaved, mandatory stdout SHA-256 verification) against Rust `json5 =1.3.8` + `serde_json =1.0.140` (`preserve_order`) + `json-patch =4.2.0` and Node `json5@2.2.3` + `fast-json-patch@3.1.1`:

| Workload | Pion (Before) | Pion (After) | Rust | Node | Pion vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: |
| **A1** Parse 5.5 MB JSON5, 240k non-ASCII keys | 0.83x | **78.1 ms** | 72.4 ms | 649.3 ms | **0.93x** (8.3x faster than Node) |
| **A2** Parse 6.9 MB, 300k 17-digit doubles | 0.49x | **59.9 ms** | 36.6 ms | 395.9 ms | **0.61x** (6.6x faster than Node) |
| **A3** RFC 6902 `test`: 50k-key object vs itself | 5,545 ms | **52.1 ms** | 28.9 ms | 116.4 ms | **0.55x** (106x speedup; 2.2x faster than Node) |
| **A4** `diff()`: 50k-key objects, 1 value changed | 16,594 ms | **48.6 ms** | 24.0 ms | 89.8 ms | **0.49x** (341x speedup; 1.85x faster than Node) |
| **A5** `diff()`: 100-level spine, 5k-int pad/level | — | **94.8 ms** | 56.3 ms | 76.4 ms | **0.59x** |
| **A6** 50k `pointer_get` on 50k-key `Array` object | 5,022 ms | 6,114 ms | 23.4 ms | 84.3 ms | O(k) linear scan (use `ObjectIndex` for O(1)) |
| **A7** 200 single-op atomic patches on 2.5 MB doc | 1,193 ms | **36.8 ms** | 28.4 ms | 59.3 ms | **0.77x** (32.4x speedup; 1.61x faster than Node) |
| **A8** 18,000-op add/move nesting 6,000 levels | 4,009 ms | **31.0 ms**\* | 25.6 ms | throws | **0.82x** (129x speedup)\* |

_\*Default `apply_patch` enforces `max_depth: 512` and safely rejects the 6,000-level nesting DoS (0 Wasm32 crash on `patchgrow` 1,890 rounds). The A8 timing above uses `apply_patch_with_options(PatchOptions::{ max_depth: 8192, max_nodes: 1_000_000 })` with SHA-256-verified identical output against Rust._

红队：242/242 单测；114/114 官方 `json5-tests`、108/108 RFC 6902 `json-patch-tests` 向量；独立红队审计 13/15（剩余 2 例为 `>2^53` 整数按 IEEE-754 `Double` 表示的已知边界）；对 Node `json5` 1,112,064 个 Unicode 标识符 0 分歧、37,995 个数值解析 0 分歧，59,999 次浮点往返 0 失败。领先项：W1 解析与 Rust `json5 =1.3.8` 持平（0.98x，min 更快、RSS 更低），W3 Patch + Pointer 1.31x（vs Rust）；A3 / A4 / A7 / A8 修复后提速 106x–341x。落后项：W2 序列化 0.84x（全迭代任务栈 vs `serde_json` 递归序列化），A1–A5 / A7 / A8 为 Rust 的 0.49x–0.93x，A6 宽对象单次 `pointer_get` 线性扫描 6,114 ms（重复查找应用 `ObjectIndex`）；`wasm32` 上递归 RC 析构限制文档深度约 1,400–1,600 层（默认 `max_depth` 128 / 512 兜底）。

### html

参考实现：Rust [`scraper`](https://github.com/rust-scraper/scraper) `=0.22.0`（`html5ever 0.29.1`）+ [`ammonia`](https://github.com/rust-ammonia/ammonia) `=4.0.0`（`cargo build --release`，`opt-level = 3`，`lto = "thin"`）、Go `golang.org/x/net` `v0.35.0`（`go 1.27.3`）。`--warmup 1 --rounds 5`，`sh packages/html/bench/run_bench.sh`，非精选 / 对抗负载来自 `audit/scripts/adv_bench.py`。详见 [`packages/html/README.md`](packages/html/README.md)。

**Bench 1: HTML5 Document Parse + Text/Link Extraction (20 rounds, 1,377,460 B)**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_scraper`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | **31.347** | 29.814 | 32.733 | **43.94** | **2.91 MiB** | **1.14x** |
| `go_net_html` | **24.969** | 22.554 | 25.792 | **55.17** | 11.48 MiB | 1.43x |
| `rust_scraper` | 35.603 | 33.965 | 38.610 | 38.69 | 3.58 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `d288e1dc3c38f7787b4573bfc647fff56c5308b8c49d25e0f7fd58a35637f211`._

**Bench 2: CSS Selector Query on Large DOM (50 rounds × 5 complex selectors = 250 queries)**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_scraper`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 18.284 | 17.862 | 19.226 | 73,135 | **3.09 MiB** | **0.91x** (up from 0.45x) |
| `rust_scraper` | **16.559** | 15.915 | 17.961 | **66,238** | 3.56 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `af4b62ca244afbee8b7a38bfc72531a5c2be6fd03f96d9da816e9124bbd224d8`._

**Bench 3: HTML XSS Sanitization Throughput (20 rounds, 2,451,400 B)**

Note: `rust_ammonia` is configured with `.add_clean_content_tags(["iframe"])` so both sanitizers enforce identical `<iframe>` subtree stripping and produce byte-for-byte identical sanitized HTML (`fnv64` verified).

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_ammonia`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | **51.752** | 51.282 | 54.927 | **47.37** | **3.44 MiB** | **1.37x** |
| `rust_ammonia` | 70.666 | 67.387 | 71.797 | 34.69 | 4.78 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `07a42875443631f00e8fa857076d34f1c34e6b9d962b017c7cbc93251871b6ff`._

**Un-Curated / Adversarial Benchmarks (`audit/scripts/adv_bench.py`)**

Bench 1–3 use a curated synthetic corpus; on un-curated real-world / adversarial corpora (`scripts/adv_bench.py`):
- **All 2,125 WHATWG `;`-entities ×40**: Pion **22.9 ms** vs Rust `html5ever` **103.7 ms** (**4.53x**, `same_output=True`).
- **`li:nth-child(2n+1)` on 20k siblings**: Pion **15.2 ms** vs Rust `scraper` **18.3 ms** (**1.20x**, `same_output=True`, down from 770 ms).
- **`li:last-child` / `li:first-of-type` / `[data-k$='7']` on 20k siblings**: Pion **13.2–14.2 ms** vs Rust **16.9–18.9 ms** (**1.19–1.43x**, `same_output=True`).
- **`section > article p > span em` (30k nodes)**: Pion **11.0 ms** vs Rust **12.1 ms** (**1.11x**, `same_output=True`).
- **`div.a div.b em` (30k nodes)**: Pion **17.1 ms** vs Rust **13.9 ms** (**0.81x**, `same_output=True`).
- **Filtered html5lib messy corpus ×40**: parse Pion **277.9 ms** vs Rust **322.2 ms** (**1.16x**) vs Go **230.1 ms**; sanitize Pion **217.8 ms** vs `ammonia` **265.0 ms** (**1.22x**).

红队：29/29 单测；红队审计 36/37（25/25 `p1_*`、8/8 `control_*`、3/4 `p2_*`，唯一差异为默认只允许 `http` / `https` / `mailto` 3 种 URL scheme，比 `ammonia` 的 25 种更严）；WHATWG 命名字符引用 2,231/2,231；html5lib tree-construction（`9329e64`，scripting-on）1,147/1,578（72.69%）；20,137 例 XSS / mXSS 往返 0 不安全输出、0 非幂等输出；CSS 选择器对 `scraper` 差分 139/141 一致（剩余 2 例为 EOF 未闭合 `[lang` 被有意拒绝）。领先项：Bench 1 解析 1.14x、Bench 3 清洗 1.37x（vs Rust），峰值 RSS 均最低；20k 兄弟节点伪类查询 1.19–1.43x，实体解码 4.53x。落后项：Bench 1 慢于 Go `x/net/html`（Go 为 Rust 的 1.43x），Bench 2 CSS 查询 0.91x（由 0.45x 优化而来），`div.a div.b em` 0.81x；`<template>` 内容未单独包 `DocumentFragment`，公开 `Node` API 无独立命名空间访问器。

### cli

参考实现：Rust [`clap`](https://github.com/clap-rs/clap) `=4.5.32`（`features = ["suggestions", "usage", "help", "error-context"]`，`cargo build --release`，`try_get_matches_from_mut(&mut cmd)` 免逐次 `Command::clone()`）、Go [`spf13/pflag`](https://github.com/spf13/pflag) `v1.0.6`（`go build`）。`--warmup 1 --rounds 5`，标准负载 `sh packages/cli/bench/run_bench.sh`，冷启动与对抗负载 `sh packages/cli/audit/run_audit.sh bench`。W1 的 Go 端为 5 级子命令分发 + 两个 `pflag.FlagSet`；W2 的 Rust 端以 `Append` + `num_args(0)` 规避 `Count` 的 `u8` 饱和；W3 因 `pflag` 无拼写建议只对比 `clap`。详见 [`packages/cli/README.md`](packages/cli/README.md)。

**W1: Complex CLI (30 Options + 5-Level Subcommand) × 50,000 Parses**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_clap`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 163.891 | 160.962 | 166.064 | 3277.82 | 2.20 MiB | 5.14x |
| `rust_clap` | 841.633 | 834.939 | 867.350 | 16832.66 | 3.25 MiB | 1.00x (baseline) |
| `go_pflag` | 201.497 | 194.599 | 202.902 | 4029.94 | 12.62 MiB | 4.18x |

_SHA-256 verified identical across all implementations and rounds: `77494c5de5dede8eafd6b0d39b6df2500dea64184b2685fb02b72be7c4ddeb36`._

**W2: 100k-Arg Batch (Short Clustering + Repeated Append + `--` Terminator)**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_clap`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 8.896 | 8.686 | 9.390 | 88.96 | 5.47 MiB | 3.47x |
| `rust_clap` | 30.847 | 30.336 | 34.007 | 308.47 | 45.89 MiB | 1.00x (baseline) |
| `go_pflag` | 9.707 | 9.161 | 10.017 | 97.07 | 10.45 MiB | 3.18x |

_SHA-256 verified identical across all implementations and rounds: `b83a9179ea608dbf1a8cfaab9274634be69bc0249e0da4a65b327edb524699c9`._

**W3: Typo Suggestion + Help Rendering (20,000 ops, Pion vs Rust `clap`)**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_clap`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 51.241 | 50.887 | 51.735 | 2562.06 | 2.16 MiB | 5.92x |
| `rust_clap` | 303.399 | 302.635 | 325.149 | 15169.94 | 3.41 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `27bb597df1373cec45fce02623cc473dd3417a75b082e219db750b1b25dd96e4`._

**0.1.0 → 0.2.0 on the same machine (Pion only)**

`bench_compare.py --warmup 2 --rounds 21` (cold start: `--warmup 1 --rounds 9`), both versions built with `pionc build --release` from `AFK-surf/pion@6d396f1`. Retired instructions come from `/usr/bin/time -l` and are stable to ±0.3% across repeats, unlike wall time on the shared host.

| Workload | 0.1.0 median (ms) | 0.2.0 median (ms) | Wall time (+ = slower) | Instructions (+ = more) |
| --- | ---: | ---: | ---: | ---: |
| W1 complex CLI × 50k | 168.594 | 174.200 | +3.3% | +3.7% |
| W2 100k-arg batch | 10.159 | 10.747 | +5.8% | +3.2% |
| W3 typo + help × 20k | 53.443 | 53.583 | +0.3% | +0.2% |
| W1 cold (build + parse per op × 50k) | 704.664 | 738.034 | +4.7% | +6.9% |

Stdout SHA-256 is identical between versions on every workload. The cost comes from (a) larger `Arg` / `ArgMatches` / `CompiledCommand` values (the stub-only Red commit, with no new logic, already cost +1.8% instructions on W1; every `Arg` builder copy now carries two more words, which is most of the cold-start cost), (b) the clap-style definition check on accessor misses (+0.3%), and (c) branch checks for the new settings in the token loop. 0.2 keeps rarely used settings in optional extension blocks, compiles commands without allocating empty ones, and runs the new per-argument checks in a separate loop only when a command uses them. Two earlier drafts were measurably worse and were reworked: calling those checks inside the validation loop cost +11.9% instructions on W1, and allocating empty extension blocks while compiling cost +27% on cold start.

**Cold-Start & Adversarial Complexity Benchmarks (`run_audit.sh bench`, `--warmup 1 --rounds 5`, SHA-256 gated)**

| Workload | Pion 0.2.0 | Rust `clap` (fair) | Speedup (vs `rust_clap`) |
| --- | ---: | ---: | ---: |
| W1 cold (build + parse × 50k) | 706.580 ms | 1727.509 ms | **2.44x** |
| ADV 16k chained `.arg()` | 8.410 ms | 9.081 ms | **1.08x** |
| ADV 16k chained `.subcommand()` | 7.522 ms | 8.998 ms | **1.20x** |
| ADV 16k `.args(list)` + parse | 10.279 ms | 10.738 ms | **1.04x** |
| ADV 3k options × 1k typos | 194.483 ms | 1212.328 ms | **6.23x** |
| ADV 1 MB unknown flag | 13.680 ms | 126.341 ms | **9.24x** |
| ADV 4 KB-name typo suggestion | 9.962 ms | 167.776 ms | **16.84x** |

`v0.2.0`：80/80 单测（含独立评审回归 + 五种 shell 实跑 26/26 + 对 clap 4.5.32 的 110 例组合差分，仅 6 例为已记录的有意差异）。红队：21/21 单测；红队审计 `pionc test -p cli_audit packages/cli/audit` 35/40，原 9 个 P0（Bash / Zsh / Fish 补全脚本命令注入与语法破坏，经 `bash -n` / `zsh -n`、source + TAB 与真实 zle TAB 实测）与 P1 / P2 均已修复；剩余 5 例中 4 例 `div_*` 为 README「Semantic Divergences」表记录的有意差异（负数默认作位置参数、单值选项重复时后者生效、全局 `Count` 跨层累加、子命令深度上限 64），1 例 `p1_get_double_not_correctly_rounded` 为审计测试本身的期望常量错误（`2.5e-8` 断言写成 `4493456761410498376` = `0x3e5bf71dfd732f48` ≈ 2.604e-8，与同行注释 `0x3e5ad7f29abcaf48` 不符；Pion 实际返回 `0x3e5ad7f29abcaf48`，与 Rust `str::parse::<f64>` 一致，其余 3 个断言均通过）。领先项：W1 7.21x、W3 6.34x、冷启动 5.07x（vs `clap`），全部对抗负载 1.04x–11.75x，峰值 RSS 均最低。落后项：W2 与 Go `pflag` 持平略慢（0.98x）。

`v0.2.1`：以体积换速度。只解析的两选项程序 `cli` 代码 88,872 → 46,552 B（macOS ARM64）/ 101,831 → 49,861 B（Linux x86-64），未启用的功能不链入（CI `packages/cli/size/check_size.py`）；对 `v0.2.0` 同机指令数 W1 +5.8%、W2 +0.5%、W3 −11.2%、冷启动 −5.8%（原因见包 README「0.2.0 → 0.2.1」）。输出与 `v0.2.0` 逐字节一致（`golden020_test.pion`），对 clap 4.5.32 的 110 例差分输出不变。

### sql

参考实现：Rust [`sqlparser`](https://github.com/apache/datafusion-sqlparser-rs) `=0.53.0`（`--release`，`opt-level = 3`，`lto = true`，`codegen-units = 1`，`PostgreSqlDialect`，macOS 系统分配器）。`--warmup 1 --rounds 5`，`sh packages/sql/bench/run_bench.sh`；stdout 含 FNV-1a 语句标签序列哈希与结构化往返等价（`stmt_eq` / `PartialEq`）并经 SHA-256 逐字节校验。详见 [`packages/sql/README.md`](packages/sql/README.md)。

**Workload 1: Complex Production SQL Parse (20,000 ops / 4.83 MB)**

10 production-grade PostgreSQL statements (CTEs, recursive CTEs, multi-table `JOIN`s, window functions with `ROWS BETWEEN`, `EXISTS` subqueries, `CASE`/`CAST`/JSON operators, `FILTER (WHERE ...)`, `INSERT ... ON CONFLICT DO UPDATE ... RETURNING`, `UPDATE ... FROM ... RETURNING`, `DELETE ... RETURNING`, `CREATE TABLE` with FK/CHECK/array types, partial `CREATE UNIQUE INDEX`, `ALTER TABLE`) × 2,000 rounds:

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `85 B` (`sha256:f6751764383fb9cc...`) | Input: `4828000 B` | Ops: `20000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_sqlparser) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 136.493 | 130.175 | 154.151 | 35.37 | 6824.66 | 2.56 MiB | **8.72x** |
| `rust_sqlparser` | 1190.852 | 1116.332 | 1416.671 | 4.05 | 59542.60 | 3.33 MiB | 1.00x (baseline) |

**Workload 2: Large SQL Script Tokenize (10× 969.6 KB = 9.70 MB)**

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `45 B` (`sha256:f2f4b19293f241b0...`) | Input: `9696000 B` | Ops: `10`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_sqlparser) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 100.063 | 95.771 | 129.482 | 96.90 | 10006300.00 | 23.47 MiB | **7.94x** |
| `rust_sqlparser` | 794.741 | 772.797 | 819.762 | 12.20 | 79474091.70 | 38.66 MiB | 1.00x (baseline) |

**Workload 3: SQL Parse → `to_sql()` → Reparse + Structural `stmt_eq` Roundtrip (10,000 ops / 2.41 MB)**

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `105 B` (`sha256:e1463eb660ccacbc...`) | Input: `2414000 B` | Ops: `10000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_sqlparser) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 161.034 | 150.443 | 190.695 | 14.99 | 16103.44 | 2.81 MiB | **7.28x** |
| `rust_sqlparser` | 1172.362 | 756.640 | 1541.544 | 2.06 | 117236.16 | 3.61 MiB | 1.00x (baseline) |

分配器口径：改用 `mimalloc` 链接同版本 `sqlparser =0.53.0`（`packages/sql/audit/rust --features mimalloc`）后，Pion 在 W1 / W3 上仍约 2.6x，11 个对抗负载全部领先（`packages/sql/audit/REPORT.md`）；上表 7–9x 含 macOS 系统分配器差异。

红队：35/35 单测；红队审计 `pionc test -p sql_redteam_audit packages/sql/audit` 36/37，原 `- -x` → `--` 注释注入（`to_sql` 往返变成 `DROP TABLE`）、`extract_tables` 漏报 9 处表读取与 O(n²)、SQLite 走私、`max_depth` 不约束左深链导致 wasm32 崩溃、运算符优先级与 `stmt_eq` 文本相等等发现均已修复；剩余 1 例 `p0_split_statements_has_no_dialect_sqlite_nested_comment` 调用不带方言的 `split_statements`（按 Generic 方言即 PostgreSQL 式嵌套注释切分），SQLite 脚本需用新增的 `split_statements_dialect(src, Dialect::SQLite)`，同一输入实测切出 2 段，与 SQLite 一致。领先项：W1–W3 全部 7.28x–8.72x，峰值 RSS 均更低。范围边界：仅 SQLite / PostgreSQL / Generic 三种方言，未实现存储过程、触发器、`MERGE`、`GRANT` / `REVOKE`、`COPY` 等；wasm32 上建议 `max_depth <= 128`。

### graph

参考实现：Rust [`petgraph`](https://github.com/petgraph/petgraph) `=0.8.3`（`cargo build --release`，`opt-level = 3`，`lto = true`，`codegen-units = 1`）。`--warmup 1 --rounds 5`，标准负载 `sh packages/graph/bench/run_bench.sh`，对抗负载 `sh packages/graph/audit/bench_adversarial.sh`。详见 [`packages/graph/README.md`](packages/graph/README.md)。

**W1: Dijkstra Single-Source Shortest Path (50,000 nodes / 250,000 edges × 3 rounds, 750k edge relaxations)**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_petgraph`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_digraph` | 69.541 | 61.842 | 93.057 | 92.72 | 14.78 MiB | 0.91x |
| `pion_csr` | 47.174 | 45.962 | 48.540 | 62.90 | 19.03 MiB | **1.34x** |
| `rust_petgraph` | 63.012 | 56.597 | 73.541 | 84.02 | 10.36 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `7d2284ef80a7958750d57f68f5b7c13e778b90566e1aa519f59de9fa21baa83e`._

**W2: Tarjan SCC + Topological Sort (100,000 nodes / 400,000 edges each, 800k edges total)**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_petgraph`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_digraph` | 79.203 | 69.790 | 80.445 | 99.00 | 50.98 MiB | 0.60x |
| `pion_csr` | 80.140 | 67.131 | 91.331 | 100.18 | 57.16 MiB | 0.59x |
| `rust_petgraph` | 47.419 | 44.977 | 58.554 | 59.27 | 34.41 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `765842299691f19a22f0cdf0c8aa82872f1736b55d15c90b19522f0eedae1b3f`._

**W3: Kruskal Minimum Spanning Tree (50,000 nodes / 200,000 undirected edges)**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_petgraph`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 20.565 | 18.085 | 24.096 | 102.83 | 20.88 MiB | **1.27x** |
| `rust_petgraph` | 26.138 | 25.721 | 28.549 | 130.69 | 12.52 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `99042b7e421ab0d812b17c519414d5c6b0d1622c526fd32fa3fd30314527198e`._

**W4: CFG Dominators (20,000 nodes / 60,000 edges × 5 rounds, 300k edge inspections)**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_petgraph`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_digraph` | 24.869 | 22.975 | 26.494 | 82.90 | 5.55 MiB | **1.68x** |
| `pion_csr` | 21.727 | 21.237 | 22.014 | 72.42 | 7.28 MiB | **1.92x** |
| `rust_petgraph` | 41.751 | 40.911 | 42.089 | 139.17 | 8.61 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `8e7d2450047cbab918a4750d47eaac42b7146df5ba268c76f74c387920aabd2f`._

**Additional Adversarial Benchmarks (`packages/graph/audit/bench_adversarial.sh`, SHA-256 verified)**

| Workload | Pion (ms) | Rust `petgraph` (ms) | Speedup | Peak RSS (Pion / Rust) |
| --- | ---: | ---: | ---: | --- |
| `A2_dinic_layers` (200 layers × 10) | 14.2 | 25.9 | **1.83x** | 6 / 5 MiB |
| `A9_floyd_dense` (300 dense) | 24.3 | 31.9 | **1.31x** | 6 / 7 MiB |
| `A10_tred_chain` (20k chain) | 13.7 | 1255.9 | **91.46x** | **7 / 912 MiB** |
| `A10b_tred_star` (100k out-star) | 58.3 | 21.0 | 0.36x | **28 / 22 MiB** (down from 1,217 MiB) |
| `A11_dominators_rand` (50k / 200k) | 52.6 | 63.0 | **1.20x** | 27 / 29 MiB |

红队：29/29 单测；红队审计 `pionc test -p graph_audit packages/graph/audit` 20/21，F1–F10（A* 非一致启发式次优、支配边界丢入口节点、Floyd-Warshall 误报溢出、传递规约 V²/64 内存与 32-bit 溢出 panic、建图开销、尺寸守卫等）均已修复；剩余 1 例 `p2_neighbor_order_matches_petgraph` 为 README 记录的有意设计（邻居按插入顺序迭代，`petgraph` 为新者在前）。10 seeds × 1,000 随机图 × 22 段对 `petgraph` + 精确 `i128` / `u128` / 暴力参考差分 0 正确性不一致，400,000 次随机增删 0 指针完整性违例。领先项：W1 CSR Dijkstra 1.34x、W3 Kruskal 1.27x、W4 支配树 1.68x–1.92x，Dinic 1.83x、Floyd-Warshall 1.31x、链上传递规约 91.46x（7 MiB vs 912 MiB）。落后项：W1 `DiGraph` Dijkstra 0.91x，W2 SCC + 拓扑 0.59x–0.60x（`add_edge` 建图开销，Tarjan 内核本身 2.4x–5.0x），100k 出星传递规约 0.36x，建图主导负载 `B0_build_dense` 0.30x / `B0_build_rand` 0.24x，峰值 RSS 多数高于 Rust。

### css

参考实现：Rust [`cssparser`](https://github.com/servo/rust-cssparser) `=0.35.0`（`tokcount` token walk 与对齐 Pion `Stylesheet` 形状的自有通用 AST）、[`lightningcss`](https://github.com/parcel-bundler/lightningcss) `=1.0.0-alpha.72`（完整类型化 AST 与生产级压缩器）、Node `css-tree@3.1.0`（`node v24.22.2`）。采样由 `packages/css/audit/scripts/perf.py --rounds 5`（每进程 3 次重复、预热后 5 轮严格交替、取中位数与峰值 RSS）完成，`sh packages/css/audit/run_audit.sh` 一键复现。详见 [`packages/css/README.md`](packages/css/README.md)。

**5-Corpus Head-to-Head Matrix (median ms, lower is better)**

| Corpus (size × 3) | Pion `count_tokens` | Pion `tokenize()` | `cssparser` tok walk | Pion `parse` | `cssparser` AST | `lightningcss` parse | Pion `minify` | `lightningcss` minify | `css-tree` parse |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `design_system` (2.09 MB) | **25.9** | 66.7 | 34.7 | **63.1** | 66.2 | 110.5 | **85.2** | 135.1 | 531.4 |
| `color_heavy` (1.81 MB) | **25.7** | 69.3 | 33.0 | 64.9 | **61.0** | 105.4 | **99.7** | 125.3 | 626.1 |
| `selector_heavy` (1.34 MB) | **21.4** | 61.8 | 31.5 | 37.8 | **29.7** | 110.2 | **84.0** | 172.0 | 750.9 |
| `nesting_heavy` (1.74 MB) | **26.1** | 89.8 | 42.5 | **91.2** | 107.2 | 449.6 | **125.2** | 569.7 | 1220.2 |
| `custom_props` (2.04 MB) | **24.6** | 70.1 | 33.6 | 85.3 | **76.4** | 202.8 | **67.8** | 237.1 | 442.8 |

**Peak RSS (MB, lower is better)**

| Corpus | Pion `parse` | `cssparser` AST | `lightningcss` parse | Pion `minify` | `lightningcss` minify | `css-tree` parse |
|---|---:|---:|---:|---:|---:|---:|
| `design_system` | 18.1 | **18.0** | 44.2 | **7.4** | 46.4 | 247.6 |
| `color_heavy` | **16.8** | 17.0 | 34.6 | **7.1** | 35.1 | 326.0 |
| `selector_heavy` | **8.2** | 9.1 | 36.2 | **5.7** | 37.7 | 280.8 |
| `nesting_heavy` | 41.2 | **34.0** | 202.6 | **6.9** | 203.4 | 448.6 |
| `custom_props` | 22.7 | **22.5** | 56.2 | **7.6** | 58.2 | 164.1 |

红队：32/32 单测；红队审计 `pionc test -p css_audit packages/css/audit` 34/34，原 P0（CSS Nesting 声明顺序丢失、`:is()` / `:not()` / `:where()` / `:has()` 内后代组合器被压缩删除）与 P1 / P2 均已修复；`tok_diff.py` 17,904 例 + 2,014 例原始字节输入 99.85% 与 `cssparser` 一致（`tokenize_bytes` 2,014 / 2,014）；`minify_diff.py` 2,114 例 0 语义破坏、0 非幂等；`dos.py` 20 / 20 线性、0 崩溃；`wasm4.py` 12 语料 × 4 模式 SHA-256 逐字节一致。领先项：`count_tokens()` 1.28x–1.63x（vs `cssparser`），`parse_stylesheet()` 1.62x–4.93x（vs `lightningcss`），`minify()` 1.26x–4.55x 且内存低 4.9x–29.5x（vs `lightningcss`，后者另做简写合并、厂商前缀与颜色空间转换等深度优化）。落后项：全量物化 `tokenize()` 0.47x–0.52x，`parse_stylesheet()` 对 `cssparser` 自有 AST 在 `color_heavy` / `selector_heavy` / `custom_props` 上 0.79x–0.94x，`nesting_heavy` 峰值 RSS 41.2 MB 高于 `cssparser` 的 34.0 MB。

### base64

参考实现：Rust [`base64`](https://github.com/marshallpierce/rust-base64) `=0.22.1`（`STANDARD` / `URL_SAFE`）、[`data-encoding`](https://github.com/ia0/data-encoding) `=2.11.1`（Base32）、[`hex`](https://github.com/KokaKiwi/rust-hex) `=0.4.3`（`--release`，LTO）；Go `go1.27.3` 标准库 `encoding/base64`（`.Strict()`）/ `encoding/base32` / `encoding/hex`。`sh packages/base64/bench/run_bench.sh 4194304 64` 构建三方实现并按模式调用 `scripts/bench_compare.py --warmup 1 --rounds 5`：每次运行生成 4 MiB xorshift32 数据并编码（或解码）64 次，吞吐按 256 MiB 原始字节计，耗时含约 20 ms 的输入生成；每个模式三方 stdout（尺寸、逐轮采样和与末次结果 FNV-1a 64）SHA-256 逐字节一致。采样时机器负载约 16–18，小差距需谨慎解读。详见 [`packages/base64/README.md`](packages/base64/README.md)。

**8-Mode Head-to-Head (median ms, MB/s)**

| Mode | Pion | Go stdlib | Rust | Pion vs Rust | Pion vs Go | Peak RSS Pion / Go / Rust (MiB) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `b64_encode` | 239.2 (1122) | 122.6 (2189) | 100.7 (2667) | 0.42x | 0.51x | 16.4 / 31.7 / 11.1 |
| `b64_decode` | 228.9 (1173) | 110.5 (2429) | 99.0 (2711) | 0.43x | 0.48x | 20.5 / 32.5 / 15.1 |
| `url_encode` | 228.6 (1175) | 122.4 (2193) | 99.3 (2703) | 0.43x | 0.54x | 16.5 / 26.8 / 11.1 |
| `url_decode` | 226.5 (1185) | 106.7 (2515) | 94.6 (2838) | 0.42x | 0.47x | 20.5 / 30.4 / 15.1 |
| `b32_encode` | 253.3 (1060) | 118.6 (2263) | 113.2 (2371) | 0.45x | 0.47x | 18.6 / 29.9 / 12.2 |
| `b32_decode` | 253.1 (1060) | 642.3 (418) | 110.9 (2421) | 0.44x | **2.54x** | 22.6 / 49.1 / 16.2 |
| `hex_encode` | 300.7 (893) | 209.7 (1280) | 511.6 (525) | **1.70x** | 0.70x | 21.8 / 66.3 / 13.8 |
| `hex_decode` | 315.7 (850) | 185.1 (1450) | 1449.4 (185) | **4.59x** | 0.59x | 25.8 / 31.4 / 20.0 |

23/23 单测（RFC 4648 §10 五种编码向量、Go 用例与错误偏移、Base64 2 / 3 符号尾部与 Base32 各尾长规范性穷举、0–64 全长度与 64 KiB / 1 MiB 往返）；`wasm_smoke` 4 模式 stdout SHA-256 均为 `b9babfa55084789669b9487724ff5d938cbc2517d10008490c09b9310df19539`。领先项：hex 编码 / 解码为 Rust `hex` 的 1.70x / 4.59x，Base32 解码为 Go 的 2.54x（Go 按组处理填充与换行）。落后项：Base64 / Base64URL 编解码与 Base32 编码为 Rust 与 Go 的 0.42x–0.54x，Base32 解码为 Rust `data-encoding` 的 0.44x，hex 为 Go 的 0.70x / 0.59x（参考实现按机器字批量处理，本包逐字节经边界检查 `Bytes` 索引查表；4,096 项双符号表与展开索引实测无收益）。峰值 RSS 每个模式都介于 Rust 与 Go 之间。

### effect

参考实现：同语义 Go（`go1.27.3`，goroutine / channel / `container/heap`）与 Node.js（`v24.22.2`，Promise / 微任务）基线，源码见 [`packages/effect/bench/`](packages/effect/bench/)。`sh packages/effect/bench/run_bench.sh` 先做 `wasm_smoke` 4 模式 SHA-256 校验，再构建 Pion `--release` 与 Go 二进制并对三个负载调用 `scripts/bench_compare.py --warmup 1 --rounds 5 --baseline go`，三方 stdout SHA-256 逐字节一致。详见 [`packages/effect/README.md`](packages/effect/README.md)。

| Workload | Pion Median / Peak RSS | Go Median / Peak RSS | Node Median / Peak RSS | Pion vs Go | Pion vs Node |
| --- | ---: | ---: | ---: | ---: | ---: |
| W1 有界队列乒乓（50k msgs，cap = 16） | 18.318 ms / 1.83 MiB | 17.479 ms / 4.59 MiB | 57.203 ms / 48.62 MiB | 0.95x | **3.12x** |
| W2 虚拟时钟定时器调度（20k fibers / timers） | 47.402 ms / 28.23 MiB | 18.574 ms / 5.95 MiB | 58.455 ms / 49.86 MiB | 0.39x | **1.23x** |
| W3 结构化扇出汇合（2,500 × 4 = 10k fibers） | 19.481 ms / 1.84 MiB | 18.090 ms / 5.42 MiB | 51.110 ms / 45.16 MiB | 0.93x | **2.62x** |

19 / 19 单测；`wasm_smoke` 4 模式 stdout SHA-256 均为 `3a81d54555c2f572d5dcf8c3cc934a5a8d02606e41cf0a42bc4e2600b671d57a`。领先项：三个负载均快于 Node（1.23x–3.12x），W1 / W3 峰值 RSS 低于 Go 与 Node。落后项：W1 / W3 为 Go 的 0.95x / 0.93x；W2 为 Go 的 0.39x，峰值 RSS 28.23 MiB 高于 Go 的 5.95 MiB——两侧结构不对等：Pion 同时创建 20,000 个完整结构化纤程（`Task` + `Fiber` + `sleep_k` 定时器 + 作用域监视），Go 与 Node 基线只往最小堆压入裸 `{at, seq, idx}` 结构体，该比值反映的是结构化纤程的固定开销而非堆本身。

### crypto

`v0.4.1`。参考实现：Go `go1.27.3` 标准库 `crypto/sha256` / `crypto/sha512` / `crypto/hmac` / `crypto/ed25519` / `crypto/ecdsa` / `crypto/aes` + `cipher.NewGCMWithNonceSize` / `crypto/ecdh` 与 `golang.org/x/crypto` `v0.58.0`（`curve25519` / `chacha20poly1305` / `hkdf` / `pbkdf2` / `scrypt`），源码见 [`packages/crypto/bench/`](packages/crypto/bench/)。数据取自包 v0.3.0 红队修复后刷新的 README（`Darwin arm64`，`AFK-surf/pion@66d2b4b`），发布验证（`verify.sh` 79 包、`audit_v030/run_audit.sh tests` / `diff` / `ct`、`audit/ct_ssa_check.py` 与 `wasm_smoke` 4 模式）同样使用 `AFK-surf/pion@66d2b4b`（`v0.2.0` 为 `AFK-surf/pion@c375cee`）。`sh packages/crypto/bench/run_bench.sh` 先做 `wasm_smoke` 4 模式 SHA-256 校验，再构建 Pion `--release` 与 Go 二进制并对 12 个负载调用 `scripts/bench_compare.py --warmup 1 --rounds 5`（严格交替），双方 stdout SHA-256 在每个负载上逐字节一致。详见 [`packages/crypto/README.md`](packages/crypto/README.md)。

| Workload | Pion Median / Peak RSS | Go Median / Peak RSS | Pion 吞吐 / 单次 | Pion vs Go |
| --- | ---: | ---: | ---: | ---: |
| SHA-256（16 MiB 流式） | 94.222 ms / 1.84 MiB | 17.716 ms / 5.02 MiB | 178.06 MB/s | 0.19x |
| SHA-512（16 MiB 流式） | 63.312 ms / 1.84 MiB | 21.785 ms / 5.05 MiB | 264.99 MB/s | 0.34x |
| HMAC-SHA256（50,000 × 256 B） | 140.606 ms / 1.80 MiB | 32.078 ms / 11.41 MiB | 2,812.11 ns/op | 0.23x |
| Ed25519（200 签名 + 200 验签） | 60.823 ms / 1.89 MiB | 24.094 ms / 5.03 MiB | 152.06 µs/op | 0.40x |
| X25519（200 次密钥交换） | 30.242 ms / 1.83 MiB | 28.051 ms / 4.95 MiB | 151.21 µs/op | 0.93x |
| HKDF-SHA256（20,000 × 64 B） | 102.889 ms / 1.83 MiB | 31.297 ms / 12.28 MiB | 5,144.44 ns/op | 0.30x |
| ChaCha20-Poly1305（4 MiB 加密 + 解密） | 73.418 ms / 2.05 MiB | 20.921 ms / 10.80 MiB | 114.26 MB/s | 0.28x |
| AES-256-GCM（1,000 × 64 KiB 加密 + 解密，v0.3.0） | 2,033.434 ms / 2.05 MiB | 55.673 ms / 14.75 MiB | 64.46 MB/s | 0.03x |
| AES-256-GCM 小包（150,000 × 256 B 加密 + 解密，v0.3.0） | 2,315.511 ms / 1.88 MiB | 46.906 ms / 11.84 MiB | 7.72 µs/op | 0.02x |
| NIST P-256 ES256（50 签名 + 50 验签） | 121.651 ms / 1.97 MiB | 14.271 ms / 5.81 MiB | 1.22 ms/op | 0.12x |
| NIST P-256 ECDH（2,000 次密钥交换，v0.3.0） | 1,402.492 ms / 1.89 MiB | 69.888 ms / 7.09 MiB | 701.25 µs/op | 0.05x |
| NIST P-256 公钥校验（20,000 非压缩 + 20,000 压缩，v0.3.0） | 828.830 ms / 1.81 MiB | 81.086 ms / 11.11 MiB | 20.72 µs/op | 0.10x |
| PBKDF2-HMAC-SHA256（500,000 次迭代，32 B，v0.4.1） | 175.074 ms / 1.81 MiB | 55.964 ms / 4.97 MiB | 350.15 ns/op | 0.32x（Go `-tags purego` 纯标量的 0.95x） |
| scrypt（`N=16384, r=8, p=1`，32 B × 4，v0.4.1） | 101.280 ms / **17.80 MiB** | 83.341 ms / 39.38 MiB | 25.32 ms/op | 0.82x |

v0.5.0 新原语（`Linux x86_64`，2 vCPU 沙箱 `l4h paravirtual vCPU`，`AFK-surf/pion@56d114a`（CI `PION_REV`）`--release` vs Go `go1.26.0` + `golang.org/x/crypto v0.58.0`；`scripts/bench_compare.py --warmup 1 --rounds 5` 严格交替，7 个负载双方 stdout SHA-256 逐字节一致；该环境无 RSS 采样，峰值 RSS 记为 N/A）：

| Workload | Pion Median | Go Median | Pion 吞吐 / 单次 | Pion vs Go |
| --- | ---: | ---: | ---: | ---: |
| BLAKE2s-256（16 MiB 流式，vs `x/crypto/blake2s`） | 385.158 ms | 53.929 ms | 43.56 MB/s | 0.14x |
| XSalsa20-Poly1305 secretbox（150,000 × 256 B 加密 + 解密，vs `nacl/secretbox`） | 2,661.524 ms | 677.150 ms | 8.87 µs/op | 0.25x |
| NaCl `crypto_box`（500 加密 + 500 解密，每次一次 X25519，vs `nacl/box`） | 509.270 ms | 208.862 ms | 509.27 µs/op | 0.41x |
| XChaCha20-Poly1305（150,000 × 256 B 加密 + 解密，vs `chacha20poly1305.NewX`） | 2,865.135 ms | 449.293 ms | 9.55 µs/op | 0.16x |
| AES-256-GCM 缓存密钥原地（150,000 × 256 B，`Aes256GcmKey::seal_in_place` / `open_in_place`） | 5,876.639 ms | 289.415 ms | 19.59 µs/op | 0.05x |
| AES-256-GCM 一次性（同负载，`aes256_gcm_seal` / `open`，同机对照） | 7,971.676 ms | 337.161 ms | 26.57 µs/op | 0.04x |
| RSASSA-PSS SHA-256 验签（2,000 × 2048 位） | 2,430.381 ms | 162.012 ms | 1.22 ms/op | 0.07x |

v0.6.9 定向基准（`Linux x86_64`，`AFK-surf/pion@89eaafa` `--release` vs Go `go1.24.4` `crypto/ecdh.P384()`；`scripts/bench_compare.py --warmup 1 --rounds 5` 严格交替，stdout SHA-256 `48843e4cb6176ad3e4eb9e3aca907b2fce0de47386851b79dc7f6456adfd5c30` 逐字节一致）：

| Workload | Pion Median / Peak RSS | Go Median / Peak RSS | Pion 吞吐 / 单次 | Pion vs Go |
| --- | ---: | ---: | ---: | ---: |
| NIST P-384 ECDH（200 次密钥交换，v0.6.9） | 3,068.959 ms / 2.00 MiB | 458.561 ms / 3.82 MiB | 15.34 ms/op | 0.15x |

v0.8.2 SHA-256 压缩核优化（`Linux x86_64`，Intel Xeon 2.20 GHz 12 vCPU，`AFK-surf/pion@74d248d3` `--release` vs Go `go1.26.0` + `golang.org/x/crypto v0.58.0`；`scripts/bench_compare.py --warmup 1 --rounds 5` 严格交替，全部 4 项 stdout SHA-256 逐字节一致，4 模 `wasm_smoke` SHA-256 维持 `5ceb5568add18dc2d9368e2d3a53517d5d154b8481e954c6088fbb67e7833550` 不变）。`sha256_compress_w` 改用 16 字滚动局部窗口 + 16 轮循环体 × 4 + 3 运算 `Ch` / 4 运算 `Maj`（`+2,964 B`；未做 64 轮全展开以避开 +15.4 KB 膨胀），并删除仅在 `U_1` 冷路径调用一次的 `sha256_compress_32b`（`−11,118 B`，`U_1` 就地复用 `inner_st` 零堆分配），`pbkdf2_hmac_sha256` 的 `U_2..U_iterations` 内联热循环保留不动（实测改调共用版会使 PBKDF2 降速至 0.73×，故 PBKDF2 内循环未受益于 v16）。以 `pionc build --release --no-main --emit-obj` 编译 `packages/crypto`，按 `size -A` 累加 `.text` + `.text.*` 为 `420,395 → 412,959 B`（净减 **7,436 B / −1.77%**；GNU `size -B` 的 `text` 列为 `443,338 → 435,902 B`，含 `.rodata` 22,943 B）：

| Workload | Pion v0.8.1 (med / min / p95) | Pion v0.8.2 (med / min / p95, Peak RSS) | Go (med / min / p95, Peak RSS) | v0.8.2 vs v0.8.1 | v0.8.2 vs Go |
| --- | ---: | ---: | ---: | ---: | ---: |
| SHA-256（16 MiB 流式） | 170.195 / 169.491 / 172.591 ms | 133.407 / 132.836 / 137.454 ms (1.75 MiB) | 55.297 / 54.912 / 56.702 ms (3.50 MiB) | **1.28x** | 0.41x |
| HMAC-SHA256（50,000 × 256 B） | 268.233 / 267.541 / 271.102 ms | 210.038 / 209.909 / 212.181 ms (1.75 MiB) | 118.446 / 118.186 / 118.778 ms (9.00 MiB) | **1.28x** | 0.56x |
| HKDF-SHA256（20,000 × 64 B） | 183.601 / 182.789 / 184.632 ms | 152.592 / 151.768 / 155.373 ms (1.75 MiB) | 99.076 / 97.755 / 99.305 ms (9.41 MiB) | **1.20x** | 0.65x |
| PBKDF2-HMAC-SHA256（500,000 次，32 B） | 325.450 / 325.119 / 326.351 ms | 313.452 / 313.281 / 313.678 ms (1.88 MiB) | 290.726 / 289.927 / 292.592 ms (3.25 MiB) | **1.04x** | 0.93x |

v0.8.0 ristretto255（`Linux x86_64`，AMD Ryzen 7 PRO 8845HS 共享负载机，`AFK-surf/pion@ce0d4ed`（CI `PION_REV`）`--release` vs Go `go1.26.0` + [`github.com/gtank/ristretto255`](https://github.com/gtank/ristretto255) `v0.2.0`（`filippo.io/edwards25519` `v1.1.0`，RFC 9380 `expand_message_xmd` 为手写等价实现）；`scripts/bench_compare.py --warmup 2 --rounds 10` 严格交替，stdout SHA-256 `91f5186b779fcb69d1f998fd87be291a8db4bcc7d8cceb80ea01ada327c38bc1` 全轮一致）。一次操作为一轮 CPace 形计算：`hash_to_ristretto255` + `scalar_reduce_64` + 常量时间 `[k]P` + `[k]B` + `encode` + `decode` + `add` + 两次 `encode`：

| Workload | Pion Median / Peak RSS | Go Median / Peak RSS | Pion 吞吐 / 单次 | Pion vs Go |
| --- | ---: | ---: | ---: | ---: |
| ristretto255 一轮（200 次，v0.8.0） | 91.789 ms / 2.31 MiB | 21.300 ms / 6.96 MiB | 458.94 µs/op | 0.23x |

落后，如实记录：`filippo.io/edwards25519` 用 5 × 51 位分肢与 128 位乘积（`bits.Mul64`）、`[k]P` 有符号 4 位窗口、`[k]B` 预计算仿射表；本包沿用与 `wasm32` 共用的 10 × 25.5 位 Ref10 域与 256 步阶梯。峰值 RSS 低 3.0x。既有原语零回退（同机同参数 `--warmup 2 --rounds 10`，`crypto` `0.7.1`（`origin/main` `2cacda63`）对比本版，stdout 一致）：Ed25519 1.03x、X25519 0.99x、P-256 ES256 1.01x、P-256 ECDH 0.97x、P-384 ECDH 1.14x、SHA-512 1.00x，均在负载机噪声内；只用旧 API 的 `wasm_smoke`（v0.7.1 源码）release `wasm32` 体积 242,737 → 242,770 B（+33 B），Native 减 688 B。

全部落后，如实记录：Go 在 x86_64 上用 AES-NI / PCLMULQDQ、AVX2 / SSSE3 汇编（ChaCha20、Poly1305、BLAKE2s、Salsa20）与汇编大数乘法，本包是 Native / `wasm32` 共用的纯标量常量时间 Pion 代码。同一负载下，缓存密钥的原地 AES-256-GCM 比一次性 API 快 **1.36×**（26.57 → 19.59 µs/op；省掉每包的 AES 密钥扩展、`H` 计算和输出缓冲分配）。BLAKE2s 吞吐低于同包 SHA-256，是后续优化候选。

v0.4.1（性能补丁，API 与输出不变，`wasm_smoke` SHA-256 同 v0.4.0）：scrypt 改用打包 `FixedArray[UInt64]` 的 `V` / `xy`、Phase 1 直接写 `V`、Phase 2 融合 `BlockMix(X ^ V[j])`，0.62x → **0.82x**、峰值 RSS 33.78 → **17.80 MiB**（余下约 18–19 ms 差距对应 QBE 把每次循环移位生成 `lsl`/`lsr`/`orr` 三条指令而非 ARM64 单条 `ror`）；PBKDF2-HMAC-SHA256 内循环改用全展开的 32 字节单块 SHA-256 压缩，0.20x → **0.32x**，对 Go `-tags purego` 纯标量 SHA-256 为 **0.95x**（320 ns/op），余下差距即 ARMv8 `SHA256H` 约 3.1× 的硬件指令优势。

v0.4.0：83 / 83 单测；`wasm_smoke` 4 模式 stdout 均为 `4605 B`、SHA-256 `3f3456531e2f127a430ddf46647ed4d68a38c93f00c57e0b730476ffc6f97108`（新增 PBKDF2 / scrypt 向量）。新增 2 行数据取自包 v0.4.0 README，迭代数按 Go 侧 ≥ 50 ms 实际工作量设定；发布验证中 `audit_v040/run_audit.sh` 的 `bench` 门禁复测 Go 固定进程开销占 6 % / 4 %，进程内放大复测 PBKDF2 0.185x、scrypt 0.587x，与仓库比值（0.208x / 0.633x）相差在 1.1 倍以内。PBKDF2 落后来自 Go 在 `darwin/arm64` 上用 ARMv8 `SHA256H` 指令（与 SHA-256 行同一差距）；scrypt 主要受 Salsa20/8 与内存带宽限制，达 Go 的 0.62x，峰值 RSS 33.78 MiB 低于 Go 的 39.81 MiB。v0.4.0 红队审计（[`packages/crypto/audit_v040/REPORT.md`](packages/crypto/audit_v040/REPORT.md)）：0 P0 + 1 P1 + 3 P2 全部修复，1,103 个 Go / Node.js 交叉核对向量 4 模逐字节一致，17 / 17 变异体被检出。

v0.3.0：76 / 76 单测；`wasm_smoke` 4 模式 stdout 均为 `4127 B`、SHA-256 `a07d31d36c6e770f35416c4473bc83bacd595fb7578f2edfa9b0eb0df3f31611`（新增 AES-128 / 256-GCM 96 位与非 96 位 nonce 及篡改拒绝、P-256 ECDH / 公钥校验与解压）。v0.3.0 红队审计（[`packages/crypto/audit_v030/REPORT.md`](packages/crypto/audit_v030/REPORT.md)）：对 Go 20,054 个向量 4 模逐字节一致、SSA 常量时间门禁通过、10 / 10 变异体被检出，0 P0 / 0 P1；P2-1 指出新增 4 行原先只跑 64–400 次迭代，Go 侧中位数主要是约 3 ms 进程启动，使比值虚高 3.3–12.4×，修复后迭代数加大到 Go 侧 ≥ 45 ms 实际工作量（启动占比 < 7%），上表 4 行即稳态比值；INFO-1 的 ECDH 标量范围检查改为固定 8 limb 掩码比较。新增 4 行如实为本包最弱项：Go 在 `darwin/arm64` 上用 ARMv8 AES + PMULL 指令（约 2.35 GB/s）与 ARM64 汇编 `crypto/ecdh`（35 µs/op），本包是常量时间位切片软件 AES 与纯标量 P-256。原 8 行同轮刷新，与 v0.2.0 数据差异在 ±0.07x 以内；其中最短的 X25519（Go ≈ 28 ms）仍含约 3 ms 进程启动，比值为近似值。

v0.2.0 对照：SHA-256 0.16x、SHA-512 0.32x、HMAC-SHA256 0.21x、Ed25519 0.47x、X25519 0.96x、HKDF-SHA256 0.34x、ChaCha20-Poly1305 0.34x、P-256 ES256 0.16x。

v0.2.0：69 / 69 单测（含 40 个红队测试）；`wasm_smoke` 4 模式 stdout 均为 `3525 B`、SHA-256 `feceef7d07daa52fb9aaf44c09dec5047d1b5838c71024d3ea1bd8bce296d7ee`。v0.2.0 红队审计无 P0，修复 P1 RT-4（常量时间 RSA CRT）、P2 RT-5（常量时间 P-256 标量运算）与 P2 RT-6（RSA `e < 2^33` 上限），三项修复不改变任何输出：8 个基准的 stdout 修复前后逐字节一致。领先项：峰值 RSS 1.80–2.05 MiB，比 Go 的 4.92–12.11 MiB 低 2.6×–6.6×；X25519 达 Go 的 0.96x。落后项：8 个负载全部慢于 Go（0.16x–0.96x），P-256 ES256 与 SHA-256 最弱（0.16x）。两侧实现手段不对等：Go 在 `darwin/arm64` 上用 ARMv8 加密扩展（`SHA256H` / `SHA512H`）加速 SHA-256 / SHA-512，ChaCha20 / Poly1305 用 NEON / ARM64 汇编，Ed25519 / P-256 用手写 ARM64 汇编与预计算表；本包是零 C FFI、零汇编的纯标量 Pion 代码，Native 与 `wasm32` 共用同一实现，签名路径额外付出无分支常量时间查表与运算的开销。

### brotli

0.1.8 将码长直方图、规范码游标和码长解码表合并到 82 个槽位，直接查表路径支持变长插入、字典引用和重叠复制。上下文映射引用完整八位码树时，按块切换到位反转路径，常规循环省去逐字节判断。静态字典使用不可变字节串批量复制。

Linux x86_64，AMD Ryzen 7 PRO 8845HS，`flock` 锁定 CPU 11。两版 Pion 均为 `PION_REV = eddb5a0e` release，0.1.7 基线 `cb332355`。Rust 为 `brotli 7.0.0` release，C 为系统 `libbrotlidec 1.1.0`。每批预热一轮，逐轮轮换，各实现 stdout SHA-256 全轮一致。耗时为中位数，含启动、读入和末轮校验。倍率按每轮参照耗时除以新版耗时取几何均值，区间为对数配对比值的双侧 95% Student t 置信区间。Δ 为新版耗时中位数相对旧版的变化。[复现说明及全部明细](packages/brotli/README.md#head-to-head-benchmarks)

#### 主榜四项

C 驱动用 `-O3`，每进程解码十次。Web 20 MiB、模拟 WOFF2 10 MiB、Small 5,120 包、命令流 12.54 MB。WOFF2 跑 301 轮，其余各 101 轮。

| Workload | Rounds | 0.1.8 ms | 0.1.7 ms | Old/Pion [95% CI] | Median Δ | Rust ms | Rust/Pion [95% CI] | C ms | C/Pion [95% CI] |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 101 | 18.697 | 18.718 | 0.993 [0.957, 1.030] | -0.11% | 30.649 | 1.669 [1.614, 1.726] | 23.989 | 1.304 [1.250, 1.359] |
| WOFF2 q11 | 301 | 21.442 | 21.469 | 0.987 [0.963, 1.011] | -0.12% | 27.126 | 1.247 [1.214, 1.281] | 21.279 | 0.993 [0.969, 1.018] |
| Small q5 | 101 | 25.583 | 28.930 | 1.134 [1.094, 1.176] | -11.57% | 66.317 | 2.619 [2.511, 2.731] | 23.105 | 0.888 [0.850, 0.927] |
| hp_cmds | 101 | 45.364 | 43.779 | 0.969 [0.948, 0.990] | +3.62% | 109.977 | 2.393 [2.344, 2.444] | 65.945 | 1.440 [1.412, 1.468] |

这批测试与包审计重叠，16 个逻辑核的一分钟负载曾达到 40.86。相对 0.1.7，Web 耗时中位数减少 0.11%，WOFF2 减少 0.12%，两项配对区间均跨 1，未确认变化。上一轮 0.1.7 对 0.1.6 的 Web 耗时增加 0.50%，也未确认回退。WOFF2 相对 C 的配对区间跨 1。Small 耗时减少 11.57%，仍落后 C。命令流耗时增加 3.62%，本批显示回退。

| Workload | Decoder | Median ms | Min ms | P95 ms | MB/s | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 0.1.8 | 18.697 | 15.589 | 26.941 | 1121.66 | 5.98 |
| Web q6 | 0.1.7 | 18.718 | 15.854 | 27.314 | 1120.41 | 5.97 |
| Web q6 | Rust | 30.649 | 25.368 | 43.830 | 684.26 | 9.59 |
| Web q6 | C | 23.989 | 18.956 | 41.093 | 874.22 | 9.00 |
| WOFF2 q11 | 0.1.8 | 21.442 | 14.296 | 33.936 | 489.03 | 4.08 |
| WOFF2 q11 | 0.1.7 | 21.469 | 13.230 | 30.937 | 488.42 | 4.07 |
| WOFF2 q11 | Rust | 27.126 | 19.088 | 40.672 | 386.55 | 6.43 |
| WOFF2 q11 | C | 21.279 | 15.446 | 33.573 | 492.77 | 5.96 |
| Small q5 | 0.1.8 | 25.583 | 22.153 | 59.758 | 106.42 | 2.11 |
| Small q5 | 0.1.7 | 28.930 | 23.954 | 71.981 | 94.11 | 2.10 |
| Small q5 | Rust | 66.317 | 58.098 | 167.958 | 41.05 | 2.49 |
| Small q5 | C | 23.105 | 19.179 | 47.862 | 117.83 | 2.11 |
| hp_cmds | 0.1.8 | 45.364 | 35.129 | 56.379 | 276.45 | 9.49 |
| hp_cmds | 0.1.7 | 43.779 | 34.851 | 56.649 | 286.46 | 9.47 |
| hp_cmds | Rust | 109.977 | 85.304 | 128.411 | 114.03 | 11.06 |
| hp_cmds | C | 65.945 | 53.137 | 74.874 | 190.17 | 10.20 |

#### 独立审计七项

C 驱动用 `-O2`，按 `run_audit.sh` 每进程约 200 MB 的迭代规则，Rust 沿用主榜解码循环，校验输出改为审计格式。驱动和工作量不同，单独统计。

| Workload | Rounds | Pion ms | Rust ms | Rust/Pion [95% CI] | C ms | C/Pion [95% CI] |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| dict | 21 | 535.249 | 950.082 | 1.774 [1.712, 1.839] | 679.489 | 1.267 [1.233, 1.303] |
| literals | 21 | 171.744 | 1371.101 | 8.174 [7.800, 8.565] | 391.404 | 2.318 [2.200, 2.442] |
| literals_cm | 21 | 977.448 | 1854.143 | 1.982 [1.866, 2.104] | 1357.008 | 1.363 [1.275, 1.457] |
| cmds | 21 | 425.876 | 1078.139 | 2.572 [2.416, 2.739] | 541.630 | 1.282 [1.211, 1.357] |
| copy_long | 21 | 67.362 | 142.347 | 2.207 [2.118, 2.301] | 105.554 | 1.624 [1.548, 1.703] |
| copy_short | 21 | 92.091 | 260.650 | 2.710 [2.585, 2.842] | 181.337 | 1.972 [1.902, 2.044] |
| copy_rle | 21 | 107.200 | 359.004 | 3.392 [3.272, 3.516] | 311.456 | 3.029 [2.857, 3.211] |

#### Small q5 分阶段诊断

另编计时探针，21 轮交替运行相同的 512 × 50 包，输出哈希一致。每格为 25,600 包累计微秒的中位数，总计单独取中位数。Pion 在解码入口、压缩块头读取前后、正文返回和解码结束计时，Google C v1.1.0 在驱动分配输出前、压缩块头前、正文准备前、块完成和销毁解码器后计时。正文含输出准备，收尾含 C 输出交付和清理。含探针开销，排除分包和末轮校验。正式成绩使用无插桩构建。

| Phase | Pion µs | C µs | Pion − C µs | C/Pion |
| --- | ---: | ---: | ---: | ---: |
| Init + stream header | 4184.0 | 5427.5 | -1243.5 | 1.297 |
| Compressed header + trees | 51347.2 | 31455.9 | +19891.4 | 0.613 |
| Body | 42215.8 | 37970.7 | +4245.1 | 0.899 |
| Finish | 4613.1 | 7007.3 | -2394.2 | 1.519 |
| Total | 102108.9 | 86302.2 | +15806.7 | 0.845 |

压缩块头与建树的阶段中位数比 C 多 19,891.4 µs，正文多 4,245.1 µs。主要差距在压缩块头和建树，这些数据不足以归因于编译器后端。

#### 独立复测

包审计结束后，用相同的无插桩二进制、输入、锁和 CPU 独立复测。等待期间未取得一分钟负载低于 16 的窗口，随后按排队顺序取得锁，开始和结束时负载分别为 29.55 和 16.13。两批结果分列。WOFF2 相对旧版耗时中位数增加 0.08%，未确认回退，对 C 的配对倍率下界为 1.035。Web 和命令流相对旧版的区间均跨 1，首批命令流回退未复现。Small 比旧版节省 12.97% 耗时，仍落后 C，探针显示压缩块头与建树的差距最大。独立审计只复测了 literals_cm。

| Workload | Rounds | 0.1.8 ms | 0.1.7 ms | Old/Pion [95% CI] | Median Δ | Rust ms | Rust/Pion [95% CI] | C ms | C/Pion [95% CI] |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Web q6 | 101 | 20.550 | 21.218 | 1.028 [0.948, 1.114] | -3.15% | 34.234 | 1.712 [1.541, 1.904] | 27.237 | 1.292 [1.175, 1.420] |
| WOFF2 q11 | 301 | 12.280 | 12.270 | 1.002 [0.992, 1.012] | +0.08% | 15.389 | 1.238 [1.225, 1.251] | 12.980 | 1.044 [1.035, 1.054] |
| Small q5 | 101 | 14.971 | 17.203 | 1.152 [1.133, 1.171] | -12.97% | 36.686 | 2.465 [2.421, 2.509] | 13.419 | 0.904 [0.890, 0.918] |
| hp_cmds | 101 | 32.680 | 33.203 | 0.997 [0.973, 1.021] | -1.58% | 76.696 | 2.316 [2.257, 2.376] | 50.415 | 1.508 [1.480, 1.537] |

独立审计驱动

| Workload | Rounds | Pion ms | Rust ms | Rust/Pion [95% CI] | C ms | C/Pion [95% CI] |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| literals_cm | 21 | 769.842 | 1663.426 | 2.021 [1.810, 2.256] | 1202.906 | 1.542 [1.339, 1.775] |

Small q5 分阶段探针，21 对

| Phase | Pion µs | C µs | Pion − C µs | C/Pion |
| --- | ---: | ---: | ---: | ---: |
| Init + stream header | 3850.7 | 4174.8 | -324.1 | 1.084 |
| Compressed header + trees | 43548.9 | 24876.3 | +18672.6 | 0.571 |
| Body | 35622.7 | 29261.2 | +6361.5 | 0.821 |
| Finish | 4045.8 | 5492.5 | -1446.8 | 1.358 |
| Total | 87068.0 | 63804.8 | +23263.2 | 0.733 |

#### Brotli 0.1.9 小包解码

源码 `a9c0df4b`，基线 0.1.8 `3bb26f8b`。码长按位数分桶，每桶用 18 位表示出现的符号。按符号顺序生成 32 字节解码表，单符号码填满全部槽位且不消耗位。符号 16 和 17 独立处理重复长度。直方图、游标、解码表和最多 704 个非零码长记录共享 744 个 Int 槽位。单树块直接返回三张独立根表，保留各自的块计数器。多树正文函数未改。

Small q5 的 5,120 包分配剖析中，托管分配从 102,924 次降至 82,444 次，减少 20,480 次（19.90%），即每包少 4 次。托管分配量从 11.400 MB 降至 8.819 MB（−22.64%），引用计数增减从 471,569 次降至 297,489 次（−36.92%）。底层缓冲区累计分配量从 18.555 MB 增至 19.374 MB（+4.41%），每包增加 160 字节。两项分配量分别统计。插桩剖析与正式计时分开。

Linux x86_64，AMD Ryzen 7 PRO 8845HS，共享 `flock` 串行锁定 CPU 11。两版使用 Pion `eddb5a0e` 的 `pionc2` release。Google C 1.1.0 主榜驱动用 `-O3`，独立驱动用 `-O2`，Rust `brotli 7.0.0` 用 release。主榜每进程 10 遍，Small 每遍 512 包。独立基准每进程遍数为 200,000,000 除以解压字节数向下取整，限制在 3 到 400。两个批次不重叠。各实现预热 1 次，随后轮换顺序，逐次核对 stdout SHA-256。

表中时间单位为 ms。主表列墙钟中位数，明细另列子进程用户与系统 CPU 时间之和。两项均含进程启动、读取和输出摘要。倍率取每轮参考实现耗时除以 Pion 耗时的几何平均，括号为对数比值的双侧 95% Student t 置信区间。Median Δ 为相对旧版的墙钟中位耗时变化。

Small q5 从 14.202 ms 降到 12.502 ms，节省 1.700 ms（11.97%）。C 为 12.819 ms，配对倍率 1.017×，区间跨 1，未确认领先。WOFF2 相对旧版的配对倍率下界为 1.003。Web 中位耗时增加 2.91%，hp_cmds 降低 1.77%，两者相对旧版的配对区间均跨 1。

##### 主榜

| Workload | Rounds | Pion ms | Old/Pion (95% CI) | Median Δ | Rust ms | Rust/Pion (95% CI) | C ms | C/Pion (95% CI) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Web q6 | 101 | 11.715 | 1.003 [0.984, 1.022] | +2.91% | 18.015 | 1.507 [1.474, 1.542] | 14.280 | 1.234 [1.210, 1.259] |
| WOFF2 q11 | 301 | 15.884 | 1.015 [1.003, 1.027] | -4.59% | 19.767 | 1.256 [1.241, 1.272] | 16.194 | 1.034 [1.021, 1.048] |
| Small q5 | 101 | 12.502 | 1.120 [1.092, 1.147] | -11.97% | 34.904 | 2.747 [2.681, 2.815] | 12.819 | 1.017 [0.994, 1.039] |
| hp_cmds | 101 | 26.306 | 0.999 [0.979, 1.020] | -1.77% | 60.153 | 2.319 [2.267, 2.372] | 40.964 | 1.550 [1.526, 1.575] |

##### 独立基准

7 项相对 C 的倍率为 1.234–3.851×，相对 Rust 为 1.733–8.383×。两组区间下界均高于 1。

| Workload | Rounds | Pion ms | Old/Pion (95% CI) | Median Δ | Rust ms | Rust/Pion (95% CI) | C ms | C/Pion (95% CI) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| dict | 21 | 697.721 | — | — | 1132.510 | 1.733 [1.622, 1.852] | 815.474 | 1.234 [1.162, 1.310] |
| literals | 21 | 154.216 | — | — | 1326.275 | 8.383 [7.812, 8.997] | 375.857 | 2.446 [2.281, 2.624] |
| literals_cm | 21 | 1127.522 | — | — | 2176.408 | 2.008 [1.878, 2.147] | 1473.765 | 1.366 [1.275, 1.464] |
| cmds | 21 | 475.565 | — | — | 1301.144 | 2.892 [2.728, 3.065] | 578.011 | 1.257 [1.208, 1.308] |
| copy_long | 21 | 72.644 | — | — | 224.556 | 2.979 [2.804, 3.166] | 156.167 | 2.029 [1.906, 2.159] |
| copy_short | 21 | 73.697 | — | — | 245.521 | 3.123 [2.918, 3.342] | 180.537 | 2.338 [2.219, 2.462] |
| copy_rle | 21 | 79.650 | — | — | 335.620 | 4.115 [3.869, 4.376] | 308.156 | 3.851 [3.629, 4.086] |

##### 各实现明细

| Workload | Impl | Wall min | Wall median | Wall P95 | CPU median | CPU P95 | CPU/Pion (95% CI) | MB/s | RSS MiB |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Web q6 | 0.1.9 | 8.656 | 11.715 | 14.108 | 11.349 | 13.707 | 1.000 | 1790.15 | 5.98 |
| Web q6 | 0.1.8 | 9.170 | 11.384 | 14.171 | 10.904 | 13.805 | 1.003 [0.984, 1.022] | 1842.23 | 5.98 |
| Web q6 | Rust | 13.104 | 18.015 | 21.547 | 17.685 | 21.107 | 1.520 [1.486, 1.555] | 1164.12 | 9.69 |
| Web q6 | C | 11.283 | 14.280 | 17.257 | 13.967 | 16.827 | 1.237 [1.213, 1.262] | 1468.57 | 9.31 |
| WOFF2 q11 | 0.1.9 | 11.361 | 15.884 | 19.547 | 14.989 | 18.852 | 1.000 | 660.14 | 4.08 |
| WOFF2 q11 | 0.1.8 | 11.582 | 16.648 | 19.666 | 15.921 | 18.884 | 1.014 [1.003, 1.025] | 629.84 | 4.09 |
| WOFF2 q11 | Rust | 14.060 | 19.767 | 25.163 | 19.375 | 24.112 | 1.262 [1.248, 1.277] | 530.47 | 6.52 |
| WOFF2 q11 | C | 12.208 | 16.194 | 19.970 | 15.694 | 19.309 | 1.032 [1.021, 1.043] | 647.50 | 5.96 |
| Small q5 | 0.1.9 | 11.191 | 12.502 | 19.693 | 12.190 | 18.867 | 1.000 | 217.76 | 2.10 |
| Small q5 | 0.1.8 | 12.878 | 14.202 | 19.759 | 13.878 | 19.289 | 1.122 [1.095, 1.150] | 191.70 | 2.11 |
| Small q5 | Rust | 31.461 | 34.904 | 42.024 | 34.515 | 41.659 | 2.788 [2.721, 2.857] | 78.00 | 2.51 |
| Small q5 | C | 11.692 | 12.819 | 17.180 | 12.504 | 16.742 | 1.017 [0.994, 1.040] | 212.39 | 2.11 |
| hp_cmds | 0.1.9 | 23.634 | 26.306 | 36.513 | 25.981 | 36.095 | 1.000 | 476.73 | 9.53 |
| hp_cmds | 0.1.8 | 24.309 | 26.780 | 29.319 | 26.384 | 28.885 | 1.000 [0.979, 1.020] | 468.30 | 9.49 |
| hp_cmds | Rust | 56.944 | 60.153 | 86.521 | 59.784 | 86.086 | 2.335 [2.283, 2.388] | 208.49 | 11.18 |
| hp_cmds | C | 38.337 | 40.964 | 49.563 | 40.589 | 49.102 | 1.558 [1.534, 1.583] | 306.15 | 10.20 |
| dict | 0.1.9 | 484.200 | 697.721 | 786.367 | 682.375 | 770.975 | 1.000 | 285.85 | 5.29 |
| dict | C | 667.178 | 815.474 | 897.557 | 813.780 | 888.275 | 1.233 [1.164, 1.305] | 244.58 | 5.68 |
| dict | Rust | 942.519 | 1132.510 | 1264.233 | 1129.947 | 1217.074 | 1.727 [1.621, 1.840] | 176.11 | 20.05 |
| literals | 0.1.9 | 145.560 | 154.216 | 205.918 | 153.530 | 203.492 | 1.000 | 1291.88 | 4.83 |
| literals | C | 350.454 | 375.857 | 496.173 | 373.893 | 470.653 | 2.421 [2.292, 2.557] | 530.07 | 6.83 |
| literals | Rust | 1103.507 | 1326.275 | 1536.976 | 1323.544 | 1506.675 | 8.414 [7.881, 8.982] | 150.22 | 11.68 |
| literals_cm | 0.1.9 | 777.633 | 1127.522 | 1425.496 | 1083.392 | 1212.925 | 1.000 | 176.70 | 4.93 |
| literals_cm | C | 1268.281 | 1473.765 | 1878.698 | 1401.512 | 1495.280 | 1.349 [1.282, 1.420] | 135.18 | 5.45 |
| literals_cm | Rust | 1727.268 | 2176.408 | 2823.591 | 2069.715 | 2212.348 | 1.988 [1.882, 2.100] | 91.54 | 13.20 |
| cmds | 0.1.9 | 330.523 | 475.565 | 583.080 | 473.960 | 524.647 | 1.000 | 419.29 | 9.47 |
| cmds | C | 440.380 | 578.011 | 736.348 | 576.666 | 727.451 | 1.289 [1.244, 1.336] | 344.98 | 9.48 |
| cmds | Rust | 880.425 | 1301.144 | 2179.329 | 1298.397 | 1572.213 | 2.820 [2.720, 2.924] | 153.25 | 10.13 |
| copy_long | 0.1.9 | 64.633 | 72.644 | 105.589 | 70.901 | 101.404 | 1.000 | 2657.24 | 32.28 |
| copy_long | C | 122.803 | 156.167 | 228.317 | 150.832 | 167.152 | 1.991 [1.862, 2.129] | 1236.06 | 16.06 |
| copy_long | Rust | 176.302 | 224.556 | 276.802 | 223.324 | 251.354 | 2.994 [2.797, 3.204] | 859.62 | 28.17 |
| copy_short | 0.1.9 | 67.132 | 73.697 | 92.192 | 73.074 | 90.490 | 1.000 | 2619.27 | 32.32 |
| copy_short | C | 162.800 | 180.537 | 196.694 | 179.789 | 195.960 | 2.351 [2.230, 2.477] | 1069.21 | 16.33 |
| copy_short | Rust | 192.090 | 245.521 | 269.958 | 244.720 | 268.970 | 3.145 [2.938, 3.366] | 786.21 | 27.18 |
| copy_rle | 0.1.9 | 60.477 | 79.650 | 96.672 | 79.106 | 96.008 | 1.000 | 2423.51 | 32.23 |
| copy_rle | C | 302.909 | 308.156 | 321.596 | 307.285 | 320.667 | 3.868 [3.646, 4.103] | 626.41 | 15.99 |
| copy_rle | Rust | 307.374 | 335.620 | 348.636 | 332.158 | 347.710 | 4.131 [3.884, 4.394] | 575.15 | 28.98 |

##### Small q5 分阶段探针

| Phase | Pion µs | C µs | Pion − C µs | C/Pion |
|---|---:|---:|---:|---:|
| Init + stream header | 2519.0 | 2642.5 | -123.4 | 1.049 |
| Compressed header + trees | 22681.7 | 19321.7 | +3360.0 | 0.852 |
| Body | 24005.0 | 23671.8 | +333.2 | 0.986 |
| Finish | 2638.4 | 3621.8 | -983.3 | 1.373 |
| Total | 51678.3 | 48919.7 | +2758.6 | 0.947 |

探针沿用 0.1.8 的五处单调时钟打点，每轮 512 包 × 50 遍，共 21 对，逐轮校验输出。每行取累计微秒的中位数，总计按轮单独取中位数。压缩块头与建树仍多用 3.360 ms，正文多用 0.333 ms。插桩下总耗时多 2.759 ms（+5.64%），与包含启动、输入和摘要的无插桩主榜分列。

原生及 Wasm32 的 dev、release 各通过 19/19，四份烟测输出 SHA-256 一致，8 线程各 100 轮 `wrong=0`，全仓 11,131/11,131。Linux 分段运行已有审计用例，6/6 单测通过。2,190 条向量、28 条异常输入与 24,000 条固定种子样本共 26,218 条，Pion 对 Google C 零差异，与 0.1.8 存档逐行一致。Rust 与 C 有 533 条判定差异，与旧版记录一致。Wasm32 的 4 GiB 线性内存上限仍适用，扩容时新旧缓冲区会同时占用空间。本轮未重跑极限内存负载。

### unicode_bidi

参考实现：Rust [`unicode-bidi`](https://github.com/servo/unicode-bidi) `0.3.18`（`--release`）。通过 `sh packages/unicode_bidi/bench/run_bench.sh` 在 `Darwin arm64` 上调用 `scripts/bench_compare.py --warmup 1 --rounds 5` 严格交替采样，所有轮次 stdout SHA-256 逐字节一致。详见 [`packages/unicode_bidi/README.md`](packages/unicode_bidi/README.md)。

| Benchmark | Pion Median (ms) | Rust Median (ms) | Pion Throughput (MB/s) | Rust Throughput (MB/s) | Speedup vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: |
| Pure LTR fast path (`40k ops`, `3.98 MB`) | 63.711 | 68.927 | 62.43 | 57.71 | **1.08x** |
| Mixed Arabic/Hebrew/English (`10k ops`, `900 KB`) | 46.083 | 38.388 | 19.54 | 23.46 | 0.83x |
| Deep nested isolates & brackets (`5k ops`, `383 KB`) | 30.637 | 27.972 | 12.52 | 13.71 | 0.91x |
| Per-line `visual_runs` + `reorder_line` (`10k ops`, `900 KB`) | 69.079 | 48.495 | 13.04 | 18.57 | 0.70x |

红队：11 / 11 单测，`audit` 18 / 18，Unicode 16.0.0 全码点表 0 / 1,112,064 偏差，`BidiCharacterTest` 91,707 / 91,707 + `BidiTest` 770,241 / 770,241 零失败。领先项：Pure LTR 快路径反超 Rust 至 **1.08x**。落后项：Mixed 0.83x、Deep 嵌套隔离与配对括号 0.91x、逐行 `visual_runs` + `reorder_line` 0.70x。

### hyphenation

参考实现：Rust [`hyphenation`](https://github.com/tapeinos/hyphenation) `=0.8.4`（`--release`, `lto = true`），双方执行完全相同的 `hyph-en-us` 4,938 模式 + 1,441 例外表。通过 `packages/hyphenation/audit/scripts/bench_fair.py`（底层调用 `scripts/bench_compare.py --warmup 1 --rounds 5`）严格交替采样，stdout SHA-256 逐字节一致。详见 [`packages/hyphenation/README.md`](packages/hyphenation/README.md)。

**1. Batch Hyphenation — `bench100k`（100,000 draws × 10 = 1,000,000 ops，10.28 MB）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_hyph`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_into` | **144.435** | 142.740 | 155.014 | **71.21** | **144.44** | 10.02 MiB | **3.38x** |
| `pion_alloc` | 145.391 | 143.380 | 149.541 | 70.74 | 145.39 | 10.02 MiB | **3.35x** |
| `rust_hyph` | 487.704 | 472.676 | 509.784 | 21.09 | 487.70 | 9.06 MiB | 1.00x (baseline) |
| `rust_opp` | 475.928 | 448.806 | 499.748 | 21.61 | 475.93 | 12.94 MiB | 1.02x |

_SHA-256: `569e94245a2ebfa02b5152c63d86f731704a7cc8b5cadbe4a0cf98f0f34254c5`._

**2. Batch Hyphenation — Full Distinct Dictionary（235,915 distinct words × 10 = 2,359,150 ops，22.57 MB）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_hyph`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_into` | **457.358** | 450.269 | 729.512 | **49.36** | **193.87** | 18.58 MiB | **2.53x** |
| `pion_alloc` | 466.959 | 464.261 | 633.838 | 48.34 | 197.94 | 18.58 MiB | **2.47x** |
| `rust_hyph` | 1,154.906 | 1,126.700 | 1,227.287 | 19.55 | 489.54 | 15.56 MiB | 1.00x (baseline) |
| `rust_opp` | 1,156.373 | 1,093.154 | 2,045.208 | 19.52 | 490.17 | 21.98 MiB | 1.00x |

_SHA-256: `9a65ebd3301a0401dfa90968e96d0a34ad36bc8ed6a15952b2a0476fc2f78b26`._

**3. Dictionary Load（4,938 patterns + 1,441 exceptions × 20 loads）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_from_text`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_from_tex` | **33.691** | 32.945 | 34.960 | **1,684,545.80** | 4.72 MiB | **1.02x** |
| `rust_from_text` | 34.398 | 32.425 | 40.342 | 1,719,883.35 | 4.48 MiB | 1.00x (baseline) |
| `rust_bincode` (pre-compiled) | 10.458 | 10.082 | 11.593 | 522,904.20 | 2.23 MiB | 3.29x |

_SHA-256: `bd519a5b90095c9523b1d7ca8d114f327f4b87d62b2eec8f11c1560c84c5ca6b`._

红队：11 / 11 单测，`audit` 21 / 21，80 语种 99.995% 一致。领先项：三项公平对比全部领先 Rust `hyphenation =0.8.4`（`bench100k` **3.38x**、全词典 **2.53x**、文本词典建树 **1.02x**）。落后项：相比 Rust 预编译 `bincode` 反序列化（10.458 ms，2.23 MiB），从文本现场建树为 0.31x；各负载峰值 RSS 略高于 Rust `rust_hyph`（10.02 vs 9.06 MiB、18.58 vs 15.56 MiB、4.72 vs 4.48 MiB）。

### pdf

参考实现：Rust [`pdf-writer`](https://github.com/typst/pdf-writer) `0.12.1` + `flate2 1.1`（`rust_backend`, `--release`）。v0.2.0（新增 `/Annots` 超链接注释与 `/Outlines` 书签目录树，无链接/书签文档输出零回归）通过 `packages/pdf/bench/run_bench.sh` 在 `Linux x86_64`（`AFK-surf/pion@974cc45155`）上调用 `scripts/bench_compare.py --warmup 1 --rounds 5` 严格交替采样，stdout SHA-256 逐字节一致，且全部产出 PDF 通过 Rust `lopdf 0.35.0` 与 `qpdf 12.2.0 --check`（0 warnings/errors）第三方解析校验。详见 [`packages/pdf/README.md`](packages/pdf/README.md)。

| Workload | Pion v0.2.0 Median (Min / P95) | 历史 v0.1.1 记录 (Linux) | Rust `pdf-writer` Median (Min / P95) | Pion Throughput / ns/op | Pion Peak RSS | Rust Peak RSS | Speedup vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 100-Page Vector + Text Report (`/FlateDecode`) | 11.23 ms (10.04 / 13.05) | 14.45 ms (0.44x) | **9.87 ms** (7.24 / 25.49) | 112.3 us/page | 3.39 MiB | **2.96 MiB** | 0.88x |
| 10-Page 800×600 RGBA Image Export (`/FlateDecode`, 14.4 MB RGB) | **93.09 ms** (92.68 / 100.11) | 125.09 ms (0.81x) | 106.73 ms (97.93 / 141.13) | 154.70 MB/s | 23.57 MiB | **23.28 MiB** | **1.15x** |
| 10-Page 800×600 RGBA Image Export (`/RunLengthDecode`, 14.4 MB RGB) | 61.61 ms (59.84 / 73.55) | 72.89 ms (0.75x) | **50.70 ms** (48.90 / 65.62) | 233.74 MB/s | 44.02 MiB | **35.19 MiB** | 0.82x |

验收：15 / 15 单测（复用 `flate` 20 / 20），`audit` 30 / 30，`wasm_smoke` 4 模式 SHA-256 一致，`thread_smoke` 8 线程 × 200 轮 `wrong=0`，`.pionsig` 0 个 `@pion-mut-global`。三项中位耗时均低于 `v0.1.1` 的 Linux 历史记录，`images_flate` 达 Rust `pdf-writer` 的 **1.15x**，`report100` 为 0.88x，`images_rle` 为 0.82x。

#### PDF v0.3.0

Linux x86-64, AMD Ryzen 7 PRO 8845HS, Pion `aaef0a1c827c`, native release. The Standard 14 result builds the same `report100` driver against v0.2.0 (`07f40336`) and the measured candidate (`83beaf0c`), with 4 warmups and 61 alternating rounds on the same logical CPU. The embedded-font rows use the `cidfont` driver with the same 100 pages, input font and text in both modes, with 3 warmups and 31 alternating rounds per font. File writes and qpdf checks run outside the samples. All rows use `scripts/bench_compare.py`.

| 100-page workload | Median / min / P95 (ms) | Pages/s | Peak RSS (MB) | PDF bytes |
| --- | ---: | ---: | ---: | ---: |
| Standard 14, v0.2.0 | 9.190 / 8.634 / 10.244 | 10,882 | 3.22 | 94,831 |
| Standard 14, v0.3.0 | 9.310 / 8.792 / 10.823 | 10,741 | 3.61 | 94,831 |
| DejaVu Sans TrueType, full | 24.994 / 24.137 / 29.882 | 4,001 | 7.05 | 421,268 |
| DejaVu Sans TrueType, subset | 6.598 / 6.041 / 9.347 | 15,155 | 5.21 | 39,664 |
| Nimbus Sans CFF1, full | 7.585 / 6.984 / 11.197 | 13,184 | 3.64 | 77,500 |
| Nimbus Sans CFF1, subset | 5.917 / 5.183 / 10.007 | 16,900 | 3.50 | 36,154 |

The Standard 14 PDF is byte-identical at 94,831 B. Median latency moved by +1.3% (9.190 to 9.310 ms) and peak RSS by +0.37 MiB (3.07 to 3.44 MiB). The same standard-only executable grew from 178,552 to 209,808 bytes, with the SFNT subsetter and CFF writer excluded by the linker. TrueType subsetting is 3.79× faster than full embedding and saves 381,604 B (90.6%). CFF1 subsetting is 1.28× faster and saves 41,346 B (53.3%).

Stdout SHA-256 was identical in each comparison. Standard 14: `7d94df94115001e969984e9db0d70326bb24f34637864b595207d2e4e1fec0e2`. Both embedded pairs: `e86f8839b750788dec8e0b6bd35aa1f707a9e8316e70fda9e48ed984efe2df39`. The generated PDFs have these SHA-256 digests.

| Output | SHA-256 |
| --- | --- |
| std-baseline | `f8681583f6a70609bb8ba4cc6b0fccea35eb47ba6516a75718d6abf9aee387e9` |
| bench-ttf-full | `26afda83148bbf8a580e1f4840171b554ee0a61f822fc19aa7c45703dbdcd6fa` |
| bench-ttf-subset | `65dc469efb53eec9d25dac184ce14a08f65b7122b8a5864a097f9a89370e0c81` |
| bench-cff-full | `5f6515a493da3bba661110b95f747267eb0b21cb1df19ddfff88b129a0c1911b` |
| bench-cff-subset | `a6ef633b1b93432d47568670a47f09edbdbe143b77a1e83e07068a965b6ce941` |

#### PDF v0.4.0

Linux x86-64, Pion `d73fd5ede158` (pinned by CI), qpdf 12.2.0, Poppler 25.03.0, and FontTools 4.69.1. The release `report100` executable produced byte-identical 94,831-byte Standard 14 PDFs at the v0.3.0 baseline (`2f1fc0bb`) and with v0.4.0. The PDF SHA-256 is `f8681583f6a70609bb8ba4cc6b0fccea35eb47ba6516a75718d6abf9aee387e9`.

`packages/pdf/bench/verify_cidfont.py` runs the `glyphrun` benchmark driver with each checked-in font and both embedding modes. Every output passes `qpdf --check`, and Poppler extracts the exact text, including both ligatures and the emoji ZWJ cluster. The verifier decodes the content stream and width table to check all eight glyph origins. It also checks that the continuation has a distinct CID and the expected outline, that mixed shaped and unshaped text shares its font resource, and that FontTools finds the same outline for every shown CID. Folio independently extracts each cluster in the Native and Wasm32 unit tests.

| Font fixture | Subset PDF (bytes) | Full PDF (bytes) |
| --- | ---: | ---: |
| TrueType (`unicode.ttf`) | 2,312 | 4,405 |
| Name-keyed CFF1 (`unicode.otf`) | 2,503 | 3,518 |
| CID-keyed CFF1 (`cid.otf`) | 2,007 | 2,990 |

#### PDF v0.4.1

Linux x86-64, AMD Ryzen 7 PRO 8845HS, CI Pion `1c9c44f7`, native release. The same drivers compare PDF 0.4.0 with flate 0.1.6 at `7076e01b`, PDF 0.4.1 with flate 0.1.7, and Rust `pdf-writer 0.12.1` with `flate2 1.1.11` (rust_backend). All three use the same page contents. The timed image cases include generation of ten 800×600 RGBA inputs and process 14.4 MB of RGB. File writes and validation run outside the samples.

`scripts/bench_compare.py` ran under `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 3` with two warmups and 31 interleaved rounds. The first report sample was noisy (8.338 ms versus Rust 6.942 ms, 0.83×). A longer run with five warmups and 151 rounds gave 6.035 versus 6.563 ms (1.09×). The report row includes all 182 samples per implementation. One-minute load averages before and after the PDF runs were 6.38 → 5.71 and 4.62 → 4.49.

Times are median / min / P95 in ms. Rates (µs/page for the report, MB/s for images) and peak RSS follow the column order 0.4.0 / 0.4.1 / Rust. The delta measures median latency against 0.4.0.

| Workload | 0.4.0 | 0.4.1 | Rust | Rates | Peak RSS (MiB) | Delta | Rust / 0.4.1 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `report100` | 9.002 / 8.482 / 14.224 | 6.091 / 5.554 / 9.075 | 6.606 / 6.030 / 9.680 | 90.02 / 60.91 / 66.06 | 5.41 / 5.45 / 3.03 | -32.3% | **1.08×** |
| `images_flate` | 84.526 / 82.599 / 99.109 | 71.714 / 70.199 / 78.208 | 91.085 / 89.440 / 95.095 | 170.36 / 200.80 / 158.09 | 26.25 / 26.23 / 23.37 | -15.2% | **1.27×** |
| `images_rle` | 51.020 / 49.454 / 56.761 | 40.979 / 39.177 / 44.764 | 45.424 / 43.304 / 49.804 | 282.24 / 351.40 / 317.01 | 46.07 / 39.91 / 35.41 | -19.7% | **1.11×** |

The report reuses DEFLATE scratch space across pages. In a separate `--profile=alloc,rc` run this reduced cumulative backing allocations from 73.02 MB to 2.17 MB. The one-shot image encoder releases compressed streams as it copies them into the output. RLE peak RSS fell by 6.16 MiB but remains 4.50 MiB above Rust.

All three implementations emitted identical benchmark summaries. The two Pion versions also emitted identical PDF files. Rust uses a different PDF serialization. Both writers passed `lopdf 0.35.0` page counts and `qpdf 12.2.0 --check`.

| Workload | Stdout SHA-256 | Pion bytes | Pion PDF SHA-256 |
| --- | --- | ---: | --- |
| `report100` | `7d94df94115001e969984e9db0d70326bb24f34637864b595207d2e4e1fec0e2` | 94,831 | `f8681583f6a70609bb8ba4cc6b0fccea35eb47ba6516a75718d6abf9aee387e9` |
| `images_flate` | `74c5342fa6c81381a630877cea23629417c1f156fe97416fa51be3ec1fe74408` | 853,334 | `e24c118195e722d3d3e70abc0a1be8384c8e0259014ecaff543de59d8f330f25` |
| `images_rle` | `ad0fbe7e187bcafec5da4aad3cf54f686d0a595c7adbe8b804ae9c4b98dddd04` | 11,062,260 | `202d4e6a4e8073388d49e6142e4e5b77c78947269aa611ff70f5ef4d25d6bf71` |

The 100-page CIDFont runs used the three checked-in fixtures and the text from `verify_cidfont.py` with two warmups and 31 interleaved rounds. Rates are µs/page. All six PDFs and the six corresponding glyph-run fixtures matched 0.4.0 byte for byte. Poppler and FontTools checks covered text, glyph placement and outlines.

| Fixture and mode | 0.4.0 | 0.4.1 | Rates | Peak RSS (MiB) | Delta | 0.4.0 / 0.4.1 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `unicode.ttf-subset` | 6.121 / 4.357 / 6.805 | 3.050 / 2.830 / 4.036 | 61.21 / 30.50 | 3.11 / 3.07 | -50.2% | **2.01×** |
| `unicode.ttf-full` | 6.561 / 4.499 / 7.204 | 4.115 / 3.038 / 5.124 | 65.61 / 41.15 | 3.09 / 4.84 | -37.3% | **1.59×** |
| `unicode.otf-subset` | 4.792 / 4.379 / 7.103 | 3.115 / 2.842 / 4.054 | 47.92 / 31.15 | 5.01 / 3.10 | -35.0% | **1.54×** |
| `unicode.otf-full` | 5.192 / 4.488 / 7.184 | 4.010 / 2.996 / 4.453 | 51.92 / 40.10 | 3.15 / 3.07 | -22.8% | **1.29×** |
| `cid.otf-subset` | 4.797 / 4.445 / 7.096 | 3.165 / 2.927 / 4.263 | 47.97 / 31.65 | 4.77 / 4.76 | -34.0% | **1.52×** |
| `cid.otf-full` | 6.284 / 4.424 / 7.394 | 4.174 / 2.893 / 4.760 | 62.84 / 41.74 | 3.15 / 4.90 | -33.6% | **1.51×** |

### fts

参考实现：SQLite [FTS5](https://www.sqlite.org/fts5.html)（C `-O3 -lsqlite3` 与 Python `sqlite3`，均为 `:memory:`，`tokenize="unicode61 tokenchars '_'"`）。`sh packages/fts/bench/run_bench.sh 10000` 在确定性的 10,000 文档多语言 + 代码语料（英文、中文、日文、韩文、`CamelCase`、`snake_case`、`#PR`、十六进制 SHA）上跑 30 个查询（精确、CJK、代码词、短语、前缀、`NOT`），调用 `scripts/bench_compare.py --warmup 1 --rounds 5` 严格交替采样，三方 stdout SHA-256 逐字节一致。Pion 在建索引时现场分词，SQLite FTS5 摄入同源 `fts5_index_text` 产出的 token。编译器 `AFK-surf/pion@8d110a3`。详见 [`packages/fts/README.md`](packages/fts/README.md)。

**1. 10,000 文档建索引 + 30 查询（620,254 B 原文，`sha256:1d044d63afdb2ecb...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `sqlite_fts5_c`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 45.518 | 43.582 | 46.837 | 13.63 | 25.41 MiB | 0.71x |
| `sqlite_fts5_c` | 32.386 | 31.103 | 33.194 | 19.15 | 6.53 MiB | 1.00x (baseline) |
| `sqlite_fts5_py` | 61.211 | 60.792 | 62.303 | 10.13 | 16.44 MiB | 0.53x |

**2. 10,000 文档建索引 + 600 查询（30 查询 × 20 次，`sha256:742eb42a94d684ec...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `sqlite_fts5_c`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 226.551 | 217.275 | 265.433 | 377585.42 | 25.41 MiB | 0.87x |
| `sqlite_fts5_c` | 196.257 | 192.415 | 204.213 | 327095.42 | 6.58 MiB | 1.00x (baseline) |
| `sqlite_fts5_py` | 223.737 | 222.254 | 226.689 | 372895.07 | 16.58 MiB | 0.88x |

红队：23 / 23 单测（含 11 个红队测试），`audit/difftest.py` 对 SQLite 3.54.0 FTS5 9 个种子约 34,000 次查询与 21,600 次摘要 0 差异（token、`MATCH` 表达式、结果顺序与 BM25 分值 ±1e-12、摘要 UTF-8 安全）；`wasm_smoke` 4 模式 stdout SHA-256 均为 `1ebc76fd113f109093c0d76af062b1300d6b6a5846920a24552ff45759715562`。领先项：30 查询负载快于 Python `sqlite3`（45.5 vs 61.2 ms）。落后项：两个负载均慢于 C SQLite FTS5（0.71x / 0.87x）；600 查询负载与 Python `sqlite3` 基本持平（226.6 vs 223.7 ms）；峰值 RSS 25.41 MiB，约为 C 的 3.9×、Python `sqlite3` 的 1.5×。

### zip

参考实现：Go `go1.27.3` 标准库 `archive/zip` 与 Rust `1.100.0` [`zip`](https://github.com/zip-rs/zip2) `=2.2.3`（`--release --locked`，`default-features = false, features = ["deflate"]`，经 `packages/zip/bench/rust/Cargo.lock` 锁定 `flate2 1.1.11` / `miniz_oxide 0.9.1` / `crc32fast 1.5.5`）。`sh packages/zip/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`--warmup 1 --rounds 5`，严格交替）运行，三方 stdout SHA-256 逐字节一致。

**1. 全量解压 + CRC-32（200 个混合 JSON / 日志 / 源码文件，23,566,337 B 解压后，`sha256:df6e3ff7b79285ec...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `go_zip`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 51.997 | 46.998 | 59.155 | 453.22 | 6.23 MiB | 0.83x |
| `go_zip` | 43.306 | 42.174 | 43.810 | 544.18 | 15.42 MiB | 1.00x (baseline) |
| `rust_zip` | 29.660 | 29.248 | 30.896 | 794.55 | 4.75 MiB | 1.46x |

**2. Deflate L6 打包写出（同 200 个文件，`sha256:a8a92fa0e98f2bdc...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `go_zip`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 160.149 | 153.976 | 181.847 | 147.15 | 55.72 MiB | 0.49x |
| `go_zip` | 78.654 | 72.730 | 81.822 | 299.62 | 65.97 MiB | 1.00x (baseline) |
| `rust_zip` | 121.926 | 103.381 | 130.851 | 193.28 | 28.53 MiB | 0.65x |

**3. 20,000 条目 CD 扫描 + 60,000 次随机按名查找（3 × 20,000 ops，`sha256:5a54f9e6c779591b...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `go_zip`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 43.756 | 36.921 | 48.859 | 729.27 | 15.06 MiB | **2.33x** |
| `go_zip` | 101.993 | 86.057 | 113.823 | 1699.88 | 28.86 MiB | 1.00x (baseline) |
| `rust_zip` | 159.757 | 147.226 | 201.739 | 2662.62 | 18.20 MiB | 0.64x |

红队：15 / 15 单测（复用 `flate` 20 / 20），`audit` 18 / 18（3 P0 + 7 P1 + 5 P2 全部修复）；62 个构造向量 + 12,000 例变异 fuzz 0 崩溃，4 模式输出逐字节一致；65,536 个对抗碰撞文件名打开耗时 0.09 s（修复前 13.4 s，对照组 0.10 s）。领先项：W3 大归档 CD 索引 + 随机查找为 Go 的 **2.33x**、Rust `zip` 的 **3.65x**（729.3 ns/op，峰值 RSS 约为 Go 的一半），W1 峰值 RSS 比 Go 低 2.5×，W2 峰值 RSS 比 Go 低 10.25 MiB。落后项与 caveat：W1 为 Go 的 0.83x、Rust 的 0.57x，W2 为 Go 的 0.49x、Rust 的 0.76x，剖析确认 `zip` 自身头部 / 分帧开销 ≤ 10%，差距来自 `packages/flate` 的标量 Slice-by-16 CRC-32（比 Go / Rust 的 ARMv8 `CRC32X` 慢约 4.5×）与标量 LZ77 L6 匹配；W2 的 SHA-256 门禁只覆盖元数据（文件数、解压总量、CRC 异或），不覆盖压缩后体积，L6 下 `flate` 输出 2,317,817 B，比 Go `compress/flate` 的 2,237,829 B 大 **3.6%**；W3 的 Store 条目在 Pion 中是零拷贝 `Bytes::slice`，而 Go（`io.ReadAll` 经 `fs.File`，首次 `Open` 还会建排序目录树）与 Rust（`read_to_end`）都会拷贝负载，领先部分反映 API 语义差异；单个归档 / 条目上限为 2 GiB − 1（内存 `Bytes` + 32 位 `Int`）。

### dns

参考实现：Go 1.27.3 [`miekg/dns`](https://github.com/miekg/dns) `v1.1.63`（`-mod=readonly`，锁定 `go.sum`）与 Rust 1.100.0 [`hickory-proto`](https://github.com/hickory-dns/hickory-dns) `0.24.2`（`--release --locked`）。`sh packages/dns/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`--warmup 1 --rounds 5`，严格交替）运行，stdout 覆盖完整名称 / AAAA / TXT 与完整编码线格式字节，三方 SHA-256 逐字节一致；对抗基准由 `sh packages/dns/audit/bench/run_adv_bench.sh` 产出（A1–A7 SHA-256 均一致）。

**1. 混合响应批量解码（200,000 个 A / AAAA / CNAME / MX / TXT / SRV / SOA / OPT 响应，32,627,200 B，`sha256:3fa1bb3a9936a8b8...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_hickory) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 268.973 | 267.223 | 270.015 | 121.30 | 1344.86 | 2.22 MiB | 0.91x |
| `go_miekg_dns` | 264.416 | 257.589 | 266.582 | 123.39 | 1322.08 | 16.58 MiB | 0.93x |
| `rust_hickory` | 245.879 | 244.680 | 249.039 | 132.70 | 1229.39 | 2.44 MiB | 1.00x (baseline) |

**2. 带压缩的批量响应编码（200,000 个，`sha256:1fa867834398d9f1...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_hickory) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 100.887 | 100.177 | 102.464 | 323.40 | 504.43 | 4.50 MiB | 1.52x |
| `go_miekg_dns` | 97.707 | 93.693 | 101.225 | 333.93 | 488.54 | 16.86 MiB | 1.57x |
| `rust_hickory` | 152.929 | 150.142 | 155.991 | 213.35 | 764.65 | 4.52 MiB | 1.00x (baseline) |

**3. 查询构造 + 编码 + 解码往返（500,000 ops，`sha256:86090f4893c5869a...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs rust_hickory) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 109.090 | 107.476 | 112.043 | 218.18 | 1.86 MiB | 1.49x |
| `go_miekg_dns` | 78.874 | 76.821 | 81.206 | 157.75 | 16.23 MiB | 2.07x |
| `rust_hickory` | 162.928 | 161.232 | 163.773 | 325.86 | 2.23 MiB | 1.00x (baseline) |

**4. 对抗基准（A1–A7）**

| Workload | Pion | Go `miekg/dns` | Rust `hickory-proto` | Pion vs Rust |
| --- | ---: | ---: | ---: | ---: |
| A1 small response encode (1M msgs), ns/op | **161.74** | 172.06 | 253.22 | **1.57x** |
| A2 500-owner encode, µs/msg | 60.80 | **41.48** | 197.39 | **3.25x** |
| A3 2,000-owner encode (>16 KiB), µs/msg | 223.19 | **121.69** | 1202.71 | **5.39x** |
| A4 2,000 **colliding** owners encode, µs/msg | 232.10 | **120.64** | 1758.90 | **7.58x** |
| A5 2,750-owner encode (~62 KiB), µs/msg | 296.30 | **147.65** | 1547.98 | **5.22x** |
| A6 2,750 **colliding** owners encode, µs/msg | 305.60 | **150.93** | 2537.59 | **8.30x** |
| A7 2,000-owner decode, µs/msg | **177.39** | 214.09 | 189.91 | **1.07x** |

红队：23 / 23 单测，`audit` 70 / 70（5 P0 + 15 P1 + 12 P2 全部修复）；10,178 例差分（消息 6,389、名称 1,548、IPv6 635、TCP 806、DoH 800）Native == Wasm32 逐字节一致，0 panic / trap；635 / 635 个 IPv6 与 Go `netip` / Rust `std::net` 完全一致。领先项：A1 小响应压缩编码 161.74 ns/op 同时领先 Go（172.06）与 Rust（253.22）；W2 为 Rust 的 **1.52x**（Go 的 0.97x），W3 为 Rust 的 **1.49x**；A7 2,000 owner 解码同时领先 Go 与 Rust；按消息加种子的哈希使碰撞负载与普通负载基本持平（A4 / A3 = 1.04，A6 / A5 = 1.03）；各负载峰值 RSS 约为 Go 的 1/4–1/9。落后项：W1 混合解码为 Rust 的 0.91x、Go 的 0.98x；W3 为 Go 的 0.72x；500–2,750 owner 大响应编码（A2 / A3 / A5）比 Go 慢约 1.5–2.0×（仍比 Rust 快 3.25–5.39×）。

### protobuf

参考实现：Rust [`prost`](https://github.com/tokio-rs/prost) `0.13.5`（`--release --locked`）与 Go [`google.golang.org/protobuf`](https://github.com/protocolbuffers/protobuf-go) `v1.36.6`（`protowire`；`DynamicMessage` 对比使用 `dynamicpb` / `protojson`），依赖经 `Cargo.lock` 与 `go.sum` 锁定。W1–W3 由 `sh packages/protobuf/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`--warmup 1 --rounds 5`，严格交替）产出，三方 stdout SHA-256 逐字节一致；`DynamicMessage` 对比来自 `sh packages/protobuf/audit/run_audit.sh` 第 6 节（SHA-256 校验一致）。

**1. OTel / RPC Span 批量解码（100,000 个嵌套 span，24,398,500 B，`sha256:34e1a7ae7c6c0e93...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_prost) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 115.646 | 105.939 | 117.208 | 210.97 | 1156.46 | 2.84 MiB | 0.47x |
| `rust_prost` | 54.200 | 53.464 | 56.525 | 450.15 | 542.00 | 2.50 MiB | 1.00x (baseline) |
| `go_protobuf` | 43.227 | 41.709 | 44.736 | 564.43 | 432.27 | 11.08 MiB | 1.25x |

**2. OTel / RPC Span 批量编码（100,000 个嵌套 span，`sha256:f534611558427306...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_prost) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 39.001 | 37.328 | 39.826 | 625.60 | 390.00 | 3.12 MiB | 0.47x |
| `rust_prost` | 18.271 | 17.146 | 19.970 | 1335.40 | 182.71 | 3.19 MiB | 1.00x (baseline) |
| `go_protobuf` | 16.866 | 16.352 | 17.339 | 1446.63 | 168.66 | 5.28 MiB | 1.08x |

**3. packed `sint64` + `double` 往返（8 × 400k 值，19,110,272 B，`sha256:092a2171c4c9da7c...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_prost) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 24.728 | 23.752 | 25.456 | 772.83 | 7.73 | 13.02 MiB | 0.91x |
| `rust_prost` | 22.519 | 21.396 | 22.737 | 848.62 | 7.04 | 10.97 MiB | 1.00x (baseline) |
| `go_protobuf` | 21.188 | 21.007 | 21.988 | 901.95 | 6.62 | 24.34 MiB | 1.06x |

**4. `DynamicMessage` vs Go `dynamicpb`**

| Workload | Pion Median (ms) | Go `dynamicpb` Median (ms) | Pion Speedup (vs Go) | Peak RSS (Pion / Go) |
| --- | ---: | ---: | ---: | ---: |
| OTel spans (2,000 × 20): Dynamic Decode | 127.275 | 205.256 | **1.61x** | 3.80 / 16.97 MiB |
| OTel spans (2,000 × 20): Dynamic Decode + Proto3 JSON | 270.435 | 440.897 | **1.63x** | 3.97 / 18.03 MiB |
| OTel spans (2,000 × 20): Dynamic Decode + Re-encode | 217.606 | 365.582 | **1.68x** | 3.89 / 16.98 MiB |
| `map<string,int64>` 50k distinct entries (×5): Decode + JSON | 113.330 | 194.031 | **1.71x** | 22.16 / 40.88 MiB |
| `map<string,int64>` 50k distinct entries (×5): Roundtrip | 107.533 | 90.999 | 0.85x | 20.02 / 27.48 MiB |
| `merge_unknown_10000` (40 KB adversarial merge) | 11.038 | 11.732 | **1.06x** | 3.91 / 9.66 MiB |
| `bigschema_2000` (2,000-message schema, 20k `Leaf`) | 16.762 | 34.043 | **2.03x** | 12.97 / 28.28 MiB |

红队：29 / 29 单测，`audit` 44 / 44（4 P0 + 7 P1 + 5 P2，F-1–F-16 全部修复）；212 个定向向量 + 6,006 例线格式变异与 2,000 例 `.proto` 变异 fuzz，对 Go `protowire` / `dynamicpb` / `protojson` / `protocompile` 与 Rust `prost` 三方差分。领先项：`DynamicMessage` 解码 / JSON / 重编码与 2,000 消息大 schema 为 Go `dynamicpb` 的 **1.61x–2.03x**，峰值 RSS 低 4–4.5×；对抗合并 `merge_unknown_10000` 为 Go 的 1.06x。落后项：手写嵌套 Span 解码 / 编码为 Rust `prost` 的 0.47x（Go 的 0.37x / 0.43x），根因是 `Span` / `KeyValue` / `SpanEvent` 逐字段堆分配、`Array` push 增长与 `WireWriter` 逐字节拷贝（Rust / Go 下沉为 SIMD `memcpy`）；packed 往返为 Rust 的 0.91x、Go 的 0.86x；`map<string,int64>` 5 万条往返为 Go 的 0.85x。

### graphql

参考实现：Rust [`apollo-parser`](https://github.com/apollographql/apollo-rs) `=0.8.4`（`cargo build --release`，基线 `1.00x`）与 Node.js [`graphql`](https://github.com/graphql/graphql-js) `16.10.0`（`parse({ noLocation: true })`、`stripIgnoredCharacters`、`print`）。`sh packages/graphql/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`--warmup 1 --rounds 5`，严格交替）运行，三方 stdout SHA-256 逐字节一致；Pion 使用默认 `ParseOptions`。

**1. 大型 Schema SDL 解析（3 × 2,040,452 B = 6.12 MB，`sha256:9cf6ac8cb35d6b5a...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_apollo`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | **82.777** | 81.175 | 83.853 | **73.95** | 31.19 MiB | **1.34x** |
| `rust_apollo` (`apollo-parser 0.8.4`) | 110.948 | 109.095 | 120.548 | 55.17 | **23.17 MiB** | 1.00x (baseline) |
| `node_graphqljs` (`graphql 16.10.0`) | 159.354 | 155.201 | 167.396 | 38.41 | 301.61 MiB | 0.70x |

**2. 复杂可执行查询解析 + 静态校验（20,000 个查询，`sha256:ca78a77d644df252...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_apollo`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 211.478 | 208.869 | 212.338 | 10,573.92 | 2.73 MiB | **1.85x** |
| `rust_apollo` (`apollo-parser 0.8.4`) | 391.700 | 381.426 | 406.097 | 19,585.02 | **2.70 MiB** | 1.00x (baseline) |
| `node_graphqljs` (`graphql 16.10.0`) | **168.720** | 166.912 | 177.995 | **8,436.00** | 72.91 MiB | **2.32x** |

**3. 查询压缩 + 重解析 + 打印往返（10,000 个查询 / 7.25 MB，`sha256:9f372181ffe8ee03...`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_apollo`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | **226.587** | 221.770 | 240.716 | **31.99** | **22,658.68** | **2.75 MiB** | **1.23x** |
| `rust_apollo` (`apollo-parser 0.8.4`) | 278.217 | 271.302 | 304.855 | 26.05 | 27,821.66 | 2.97 MiB | 1.00x (baseline) |
| `node_graphqljs` (`graphql 16.10.0`) | 1,050.477 | 1,003.847 | 1,124.690 | 6.90 | 105,047.74 | 81.27 MiB | 0.26x |

红队：33 / 33 单测，`audit` 30 / 30（2 P0 + 4 P1 + 9 P2 全部修复）；6,000 例语法生成文档 AST 与 `graphql-js` 100% 一致。领先项：3 项负载全部领先 Rust `apollo-parser`（**1.34x / 1.85x / 1.23x**），大 SDL 解析与压缩往返分别为 Node `graphql-js` 的 **1.93x** / **4.64x**，峰值 RSS 比 Node 低 10–30×。落后项与 caveat：W2 20k 小查询落后 V8 热 JIT（0.80x，但 Pion 同时跑全部 13 条规则，峰值 RSS 2.73 vs 72.91 MiB）；W1 峰值 RSS 高于 Rust（31.19 vs 23.17 MiB，40 万平铺字段时高至 3×）；`apollo-parser` 构造无损 Rowan CST 而非紧凑 AST，其 W3 "打印" 为 CST 原文 `to_string()`；Node 计时含每轮约 40 ms 进程启动与 JIT 预热；**Wasm32 caveat**：`audit/scripts/perf.py` 在 Node 下实测 Pion Wasm32 比 Pion Native 慢 1.9–2.7×，5 个语料中 4 个解析比 `graphql-js` 慢 1.3–1.8×（仅转义密集字符串领先，打印与压缩仍领先 `graphql-js`）；`validate_executable` 只含 13 条 schema-free 规则，schema-aware 类型检查不在 `v0.1.0` 范围内。

### woff2

参考实现：纯 Rust [`wuff`](https://github.com/googlefonts/wuff) `0.2.10`（`--release`）。`sh packages/woff2/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替）运行于真实 TrueType 字体（`Arial.ttf` 755 KB / 3,381 glyphs、`Monaco.ttf` 517 KB / 1,678 glyphs）；每个解码出的 SFNT 表载荷——含完整重建的 `glyf` 与 `loca` 表——均经全 SFNT SHA-256 验证 **100% 逐字节一致**，且 Pion 解码出的 SFNT 整字体校验和精确等于 `0xB1B0AFBA`。详见 [`packages/woff2/README.md`](packages/woff2/README.md)。

| Workload | `pion` Median (Throughput) | `rust_wuff` Median (Throughput) | `pion` Peak RSS | `rust_wuff` Peak RSS | `pion` vs `rust_wuff` |
| --- | ---: | ---: | ---: | ---: | ---: |
| WOFF2 Decode: `Arial.woff2` (755 KB SFNT × 10) | 66.423 ms (116.91 MB/s) | 36.295 ms (213.95 MB/s) | **7.84 MiB** | 9.80 MiB | 0.55x |
| WOFF2 Decode: `Monaco.woff2` (517 KB SFNT × 10) | 33.235 ms (159.21 MB/s) | 19.566 ms (270.45 MB/s) | 5.20 MiB | 4.75 MiB | 0.59x |
| WOFF1 Decode: `Arial.woff` (755 KB SFNT × 10) | 43.867 ms (176.27 MB/s) | 29.495 ms (262.15 MB/s) | 6.59 MiB | 5.66 MiB | 0.67x |

红队：35 / 35 单测，`run_audit.sh all` 退出码 0，110 / 110 真实字体（含 `glyf`/`loca`）与 Rust `wuff` 逐字节一致，12k `--release` fuzz 0 crash。领先项：`Arial.woff2` 峰值 RSS 低于 Rust `wuff`（7.84 vs 9.80 MiB）。落后项：3 项吞吐为 `wuff` 的 0.55x / 0.59x / 0.67x（底层分别复用纯 Pion `brotli` 与 `flate`，叠加 SFNT 轮廓重建与边界校验开销）。

### mp4

参考实现：独立纯 Rust [`symphonia-format-isomp4`](https://github.com/pdeljanov/Symphonia) `0.5.5`（`--release`），配合强制 **`ffprobe` 真值校验**（全部 4 组语料在 `pos/size/dts/pts/dur/key` 上与 `ffprobe` 精确一致，含 2-`trun`/1-`traf` 多 `trun` fMP4 分片）。`sh packages/mp4/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替）运行，全轮次 stdout SHA-256 逐字节一致。详见 [`packages/mp4/README.md`](packages/mp4/README.md)。

| Workload | `pion` Median (`µs/iter`) | `rust_symphonia` Median (`µs/iter`) | `pion` Peak RSS | `rust_symphonia` Peak RSS | Speedup vs `rust_symphonia` | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Standard MP4 Demux (H.264 720p B-frames + AAC-LC, 309 samples × 1,000) | **18.043 ms (`18.04 µs/iter`)** | 894.839 ms (`894.84 µs/iter`) | **8.86 MiB** | 9.80 MiB | **49.60×** | `4d2ee24b3c8a09ff...` |
| YouTube MSE fMP4 Video (`sidx`+`moof`+`mdat`, 60 samples, init+seg × 1,000) | **13.992 ms (`13.99 µs/iter`)** | 373.335 ms (`373.33 µs/iter`) | **5.30 MiB** | 7.69 MiB | **26.68×** | `e65578c1240d7bf2...` |
| Multi-`trun` fMP4 Video (2 `trun`s/`traf`, 60 samples, init+seg × 1,000) | **11.052 ms (`11.05 µs/iter`)** | 392.389 ms (`392.39 µs/iter`) | **5.30 MiB** | 7.67 MiB | **35.50×** | `e65578c1240d7bf2...` |
| YouTube MSE fMP4 Audio (AAC-LC 48kHz, 92 samples, init+seg × 2,000) | **14.700 ms (`7.35 µs/iter`)** | 43.697 ms (`21.85 µs/iter`) | **2.05 MiB** | 2.66 MiB | **2.97×** | `5564d952aa7922c1...` |

进程内微基准（`mp4_audit prof-fmp4`，300k 轮 `yt_init_0.m4s` + `yt_seg_0_1.m4s`）：`parse_init_segment` = **0.83 µs/iter**（250 ms / 300k），`parse_media_segment` = **0.87 µs/iter**（262 ms / 300k）。

红队与诚实口径说明：8 / 8 单测，`redteam_test` 22 / 22 全绿，`compare` 37 / 37 与 `ffprobe` 逐样本对齐且 31 条 `elst` 偏移归零，12,000 例 Native / Wasm32 fuzz 0 崩溃 / 0 分歧，`trun`/`stco` 放大炸弹在 1.9 MiB RSS 下 0 ms 拒收。**口径说明**：fMP4 基准每轮均同时解析 init 与 media segment，按 `µs/iter` 而非被 `mdat` 体积虚增的 `MB/s` 报告；`symphonia-format-isomp4` 的 `next_packet()` 会把 `mdat` 载荷拷入逐包 `Vec<u8>`，而 `packages/mp4` 是返回 `(offset, size)` 范围的零拷贝解复用器，倍率同时反映了纯 Pion 元数据解析效率与零拷贝索引设计。

### glsl

参考实现：Rust [`glsl`](https://crates.io/crates/glsl) `7.0.0`（`--release`，LTO）。`sh packages/glsl/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替）运行于真实 Three.js PBR（ES 1.00）、WebGL2 Shadertoy 光线步进（ES 3.00）与 2D 后处理（ES 1.00）片元着色器，双方输出规范化反射摘要并经 SHA-256 逐字节一致校验。详见 [`packages/glsl/README.md`](packages/glsl/README.md)。

| Workload | `pion` Median (Throughput) | `rust_glsl` Median (Throughput) | `pion` Peak RSS | `rust_glsl` Peak RSS | `pion` vs `rust_glsl` | Reflection SHA-256 (identical) |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Three.js PBR ES 1.00 Frag (`4.77 KB × 500`) | **63.358 ms (37.61 MB/s)** | 1,505.716 ms (1.58 MB/s) | **2.25 MiB** | 2.75 MiB | **23.77x** | `a1a0175c13201ce9...` |
| WebGL2 Shadertoy ES 3.00 Frag (`2.88 KB × 500`) | **38.506 ms (37.33 MB/s)** | 1,502.805 ms (0.96 MB/s) | **2.12 MiB** | 2.67 MiB | **39.03x** | `f848fbeb2be7e14d...` |
| 2D Post-Process ES 1.00 Frag (`1.44 KB × 500`) | **35.911 ms (20.08 MB/s)** | 910.515 ms (0.79 MB/s) | **2.05 MiB** | 2.56 MiB | **25.35x** | `6afda6cb4886d4b6...` |

真值编译与红队验证：真实 macOS OpenGL 4.1 Core（`4.1 Metal - 91.7 | GLSL: 4.10`）`judge` **75 / 75 PASS**（74 / 74 有效 WebGL1/WebGL2 着色器对编译链接全过 + 1 / 1 非法 UTF-8 BOM 拒收），`verify_gl41.c` 基准语料 **5 / 5 PASS**；`audit unit` **26 / 26** 全绿，12,000 例 Native / Wasm32 fuzz 0 崩溃 / 0 差异，50k `#define` 由 2 s 降至 49 ms。**口径说明**：本基准对比 **parse + reflect** 吞吐（Pion 侧同时完成 ES→410 Core 转译，且支持函数体内 `#ifdef`/`#if`）；Rust `glsl 7.0.0` 通过 `nom` 构造完整递归下降表达式 AST 并按原 ES 方言打印，不做 ES→410 转译，倍率同时反映前端架构定位差异。

### http2

参考实现：Rust `h2` `0.4.20`（`--release --locked`，基线）与 Go `golang.org/x/net` `v0.62.0`（`http2.Framer` + `ReadMetaHeaders` + `http2/hpack`）。以下内容如实摘录自 [`packages/http2/README.md`](packages/http2/README.md)；红队审计与公平基准证据见 `packages/http2/audit/`。

Run with `sh packages/http2/bench/run_bench.sh` via `scripts/bench_compare.py --warmup 1 --rounds 5` (strictly interleaved, locked `go.sum` / `Cargo.lock`, mandatory full-content stdout SHA-256 verification) on **Darwin arm64** against modern production HTTP/2 engines:
- **Go 1.27.3** `golang.org/x/net` **v0.62.0** (`http2.Framer` + `ReadMetaHeaders` + `http2/hpack`, `-mod=readonly`)
- **Rust 1.100.0** **`h2` 0.4.20** (its own `hpack` engine + `h2::Codec`, `--release --locked`, Huffman ON)

#### 1. HPACK Header Stream Decode (100,000 header blocks, Huffman + Dynamic Table)

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `66 B` (`sha256:1612b3b496634b49...`) | Input: `3445400 B` | Ops: `100000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_h2_0.4.20) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 145.847 | 144.318 | 148.793 | 23.62 | 1458.47 | 2.16 MiB | 0.80x |
| `go_x_net_v0.62` | 135.819 | 135.606 | 136.535 | 25.37 | 1358.19 | 16.70 MiB | 0.86x |
| `rust_h2_0.4.20` | 116.742 | 113.514 | 117.552 | 29.51 | 1167.42 | 2.17 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `1612b3b496634b49335a3f0368965080d2bd520bc4b686084ac5736acfaf2294`._

#### 2. HPACK Batch Header Encode (100,000 header blocks, Huffman ON + Dynamic Table)

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `73 B` (`sha256:d966eddf243ed850...`) | Input: `28562500 B` | Ops: `100000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_h2_0.4.20) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 55.688 | 54.932 | 55.860 | 512.90 | 556.88 | 3.56 MiB | 0.73x |
| `go_x_net_v0.62` | 59.137 | 58.811 | 60.249 | 482.99 | 591.37 | 14.31 MiB | 0.69x |
| `rust_h2_0.4.20` | 40.547 | 40.198 | 40.835 | 704.43 | 405.47 | 5.28 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `d966eddf243ed850ad2685fd406e46937173b02817e5dd9293ddbced9d986693`._

#### 3. Mixed HTTP/2 Frame Engine (200,000 frames: Deframe + CONTINUATION + HPACK)

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `59 B` (`sha256:e96a6c442cacb947...`) | Input: `5689500 B` | Ops: `200000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_h2_0.4.20) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 82.564 | 81.492 | 83.443 | 68.91 | 412.82 | 2.17 MiB | 0.87x |
| `go_x_net_v0.62` | 84.889 | 83.337 | 85.383 | 67.02 | 424.44 | 16.41 MiB | 0.85x |
| `rust_h2_0.4.20` | 72.177 | 71.340 | 72.691 | 78.83 | 360.88 | 2.28 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `e96a6c442cacb947bdf20398303b9c673a6c0d0b90c43b0bc60b5bb80bfd910c`._

#### Objective Analysis
- **HPACK Encode (Huffman ON)**: With the $O(1)$ open-addressing dynamic-table hash index and zero-copy string Huffman encoding, Pion (`55.7 ms`, `512.9 MB/s`) is **faster than Go `x/net v0.62.0`** (`59.1 ms`, `483.0 MB/s`) and reaches **0.73×** of Rust `h2 0.4.20` (`40.5 ms`), at `3.56 MiB` peak RSS (vs `5.28 MiB` Rust / `14.31 MiB` Go).
- **Frame Engine (200k frames)**: Pion (`82.6 ms`, `68.9 MB/s`) is **faster than Go `x/net v0.62.0` `Framer + ReadMetaHeaders`** (`84.9 ms`, `67.0 MB/s`) and reaches **0.87×** of Rust `h2::Codec` (`72.2 ms`), at `2.17 MiB` peak RSS (level with Rust `2.28 MiB`).
- **HPACK Decode (100k blocks)**: With reusable Huffman scratch buffers and zero `to_bytes()` length copies, Pion (`145.8 ms`, `23.6 MB/s`) reaches **0.80×** of Rust `h2 0.4.20` (`116.7 ms`) and stays within 7% of Go `x/net v0.62.0` (`135.8 ms`, `0.86×`).

### jsonschema

参考实现：Rust `jsonschema =0.29.1`（基线）与 Node `ajv@8.17.1`。端到端负载含进程启动、JSON 解析与编译；稳态斜率由 `audit/bench/steady_state.py` 去除固定开销后测得。以下内容如实摘录自 [`packages/jsonschema/README.md`](packages/jsonschema/README.md)。

Measured on `Darwin arm64` using `scripts/bench_compare.py` (`--warmup 1 --rounds 5`, strictly interleaved, mandatory byte-for-byte stdout SHA-256 verification).

- **Pion**: `packages/jsonschema` compiled with `pionc build --release`
- **Rust**: `jsonschema =0.29.1` (`Cargo.lock` locked, `cargo build --locked --release`)
- **Node.js**: `ajv@8.17.1` (`ajv/dist/2020`, single reused `Ajv2020` instance in all workloads)

Reproduce via:
```sh
sh packages/jsonschema/bench/run_bench.sh
sh packages/jsonschema/audit/run_audit.sh bench
```

#### End-to-End Workloads (`run_bench.sh`, includes process start-up + JSON parse + compile)

| Workload | Pion Median (ms) | Rust Median (ms) | Node `ajv` Median (ms) | Pion RSS | Rust RSS | Pion vs Rust | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| **W1**: MCP tool call batch (50,000 ops) | 30.346 | 21.039 | 77.882 | 4.12 MiB | 34.73 MiB | 0.69x | `719e1b73...` |
| **W2**: Manifest / workflow batch (20,000 ops) | 28.730 | 21.832 | 83.605 | 4.03 MiB | 40.70 MiB | 0.76x | `2b436286...` |
| **W3**: Compile + validate E2E (2,000 schemas) | **29.104** | 30.392 | 201.044 | **4.50 MiB** | 30.92 MiB | **1.04x** | `561dcae3...` |

#### Steady-State Validation Slope (Fixed Start-up Removed, 2,000 Iterations)

Because short batch runs (20–85 ms) include fixed process start-up, file I/O, JSON parsing, and schema compilation, `audit/bench/steady_state.py` measures the pure validation slope (`ns/op`) between `0` and `2,000` iterations:

| Workload | Pion fixed / steady | Rust fixed / steady | Node `ajv` fixed / steady | Pion steady vs Rust |
| --- | ---: | ---: | ---: | ---: |
| **W1** (MCP tool call) | 4.5 ms / **396 ns/op** | 10.1 ms / 116 ns/op | 68.7 ms / 91 ns/op | 0.29x |
| **W2** (Manifest / workflow) | 3.6 ms / **977 ns/op** | 12.5 ms / 268 ns/op | 68.5 ms / 421 ns/op | 0.27x |

#### Adversarial Head-to-Head Benchmarks (`audit/run_audit.sh bench`)

| Workload | Pion Median (ms) | Rust Median (ms) | Node `ajv` Median (ms) | Pion RSS | Rust RSS | Pion vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| **a1**: Wide objects (1,000 keys, `additionalProperties`) | 34.108 | 17.558 | 127.740 | 10.83 MiB | 18.25 MiB | 0.51x |
| **a2**: `unevaluatedProperties`, 300-key objects | 45.313 | 36.359 | 103.189 | **5.25 MiB** | 22.47 MiB | 0.80x |
| **a3**: `uniqueItems`, 2,000-element arrays of objects | 67.332 | 41.414 | 22,487.369 | 20.19 MiB | 41.62 MiB | 0.62x |
| **a4**: Recursive `$ref` tree depth 40 | 31.425 | 28.071 | 73.028 | **5.53 MiB** | 21.34 MiB | 0.89x |
| **a5**: W1 MCP schema, 5,000 distinct instances | 57.743 | 33.913 | 85.902 | 14.03 MiB | 45.75 MiB | 0.59x |

#### Benchmark Takeaways

- **Compile + Validate (W3)** & **Cold/CLI latency**: Pion leads Rust slightly (`1.04x`) and is `6.9x` faster than reused-instance `ajv` while keeping Peak RSS at **4–5 MiB** (7–10x lower than Rust and 15–19x lower than Node).
- **Steady-state throughput (W1/W2/a1/a5)**: Once start-up is amortized, Rust `jsonschema` (per-keyword compiled trait objects over `serde_json::Map`) and V8-JIT'd `ajv` are ~3–4x faster per call than Pion's interpreter-style node dispatch.
- **Adversarial complexity (`a2`, `a3`, `run_audit.sh dos`)**: All quadratic paths are eliminated (`unevaluatedProperties` 50k keys in 4–6 ms, `uniqueItems` 4k deep-colliding arrays in 4–5 ms, `compile_refs_8000` in 6 ms vs Rust 15 ms, `$ref` DAG 2^22 in 91 ms / 3 MB vs Rust 7.0 s / 15.8 GB).

### mime

#### v0.2.4 Media type parsing and separate hash control

Pion `eddb5a0e`, source `732d1600` vs baseline `372ee05c`, release builds on a shared Ryzen 7 PRO 8845HS (Linux x86-64). The parser selects candidate subtypes by byte, then validates the full spelling and delimiter. It skips unnecessary whitespace scans, directly builds single-parameter arrays, and shares exact IANA charset and RFC 3676 spellings. Accessors dispatch on major length and reuse ASCII case comparison. Each parse still returns a fresh mutable array.

The original driver is unchanged. To reproduce the diagnostic, run `python3 packages/mime/zero_copy_bench.py "$scratch/control"` with an existing scratch parent outside the repository, then build that directory with `pionc build --release`. Only the Pion driver's hash input changes from a copied Bytes buffer to `String.code_unit_at`. Length and each unsigned UTF-8 byte enter the same modulo recurrence. Rust 1.100.0 (`mime` 0.3.18, `infer` 0.16.0) borrows bytes via `as_bytes()` and Go 1.27.0 indexes strings directly. Both tables reuse those same runs. The original Rust driver has no mixed-header, QP or multipart mode and Go has no equivalent sniff mode. QP never calls the string hash. Rust can borrow the essence and parameters from input while Pion materializes an owned result. The control still includes digest arithmetic, lookups, process startup and input handling.

One warmup then 201 rounds of headers_mt, 81 each of headers_full, sniff and qp, and 41 of multipart under `flock ~/.cache/shelf/.bench-cpu.lock` and `taskset -c 6`. A scratch copy of `scripts/bench_compare.py` added child CPU time (wait4 user + system) and stored each full stdout SHA-256. The first implementation rotated every round. All digests matched within workloads across both drivers and all languages. The ASCII headers_mt corpus has 1,000 lines drawn from ten templates, iterated 200 times. Its checksum was 569648993 (stdout SHA-256 `b8e823b81e6f5cca03be4d98c61a840d24916cdf331841e2cf064cffbc7a7bb6`). The mixed headers include decoded non-ASCII strings. A separate seven-string probe including empty, combining, CJK and four-byte UTF-8 agreed across both Pion hashes, Go, Rust and a byte reference.

Ratios are paired geometric means of row time divided by 0.2.4 time under the indicated driver. Percentages are (ratio − 1) × 100. Brackets show two-sided 95% Student t intervals on log ratios, LB the one-sided 95% lower bound. Above 1 favors 0.2.4. Rates use wall medians in ns/op or decimal MB/s for qp and multipart. RSS is peak MiB. Shared-host scheduling particularly affects wall p95.

##### Original driver

| Workload | Build | Wall med / min / p95 ms | CPU med ms | Rate | RSS MiB | Wall ratio | CPU ratio |
|---|---|---:|---:|---:|---:|---:|---:|
| headers_mt | 0.2.4 | 44.182 / 26.642 / 83.655 | 38.868 | 220.91 | 1.87 | — | — |
| headers_mt | 0.2.3 | 45.516 / 27.451 / 88.027 | 40.063 | 227.58 | 1.87 | 1.0180× (+1.80%) [0.9866, 1.0505] LB 0.9916 | 1.0276× (+2.76%) [1.0149, 1.0404] LB 1.0170 |
| headers_mt | Rust | 31.019 / 21.353 / 62.644 | 26.827 | 155.10 | 2.22 | 0.7067× (-29.33%) [0.6780, 0.7367] LB 0.6826 | 0.6999× (-30.01%) [0.6901, 0.7099] LB 0.6917 |
| headers_mt | Go | 85.480 / 48.421 / 162.614 | 77.453 | 427.40 | 12.47 | 1.8953× (+89.53%) [1.8299, 1.9631] LB 1.8403 | 1.9964× (+99.64%) [1.9639, 2.0294] LB 1.9691 |
| headers_full | 0.2.4 | 149.585 / 104.844 / 281.535 | 116.118 | 747.92 | 2.00 | — | — |
| headers_full | 0.2.3 | 145.027 / 100.109 / 299.568 | 116.191 | 725.13 | 2.00 | 1.0041× (+0.41%) [0.9393, 1.0733] LB 0.9497 | 0.9975× (-0.25%) [0.9866, 1.0086] LB 0.9884 |
| headers_full | Go | 209.066 / 137.079 / 327.922 | 163.556 | 1045.33 | 11.31 | 1.3157× (+31.57%) [1.2370, 1.3995] LB 1.2496 | 1.4036× (+40.36%) [1.3766, 1.4311] LB 1.3809 |
| sniff | 0.2.4 | 21.869 / 11.789 / 57.428 | 10.859 | 218.69 | 1.80 | — | — |
| sniff | 0.2.3 | 22.141 / 12.216 / 52.928 | 10.890 | 221.41 | 1.80 | 0.9695× (-3.05%) [0.8732, 1.0764] LB 0.8883 | 1.0090× (+0.90%) [0.9951, 1.0232] LB 0.9974 |
| sniff | Rust | 31.258 / 17.040 / 82.650 | 16.289 | 312.58 | 2.23 | 1.4241× (+42.41%) [1.2444, 1.6299] LB 1.2722 | 1.5076× (+50.76%) [1.4916, 1.5239] LB 1.4942 |
| qp | 0.2.4 | 91.048 / 66.968 / 169.983 | 76.281 | 184.27 | 47.95 | — | — |
| qp | 0.2.3 | 94.621 / 61.542 / 190.423 | 76.627 | 177.31 | 47.79 | 1.0431× (+4.31%) [0.9831, 1.1069] LB 0.9927 | 1.0010× (+0.10%) [0.9843, 1.0180] LB 0.9870 |
| qp | Go | 139.254 / 95.477 / 230.910 | 119.609 | 120.48 | 56.49 | 1.4697× (+46.97%) [1.3969, 1.5462] LB 1.4086 | 1.5642× (+56.42%) [1.5352, 1.5939] LB 1.5399 |
| multipart | 0.2.4 | 72.858 / 59.981 / 97.120 | 66.174 | 719.95 | 56.66 | — | — |
| multipart | 0.2.3 | 77.230 / 53.693 / 104.173 | 69.295 | 679.19 | 56.66 | 1.0368× (+3.68%) [0.9834, 1.0931] LB 0.9921 | 1.0225× (+2.25%) [0.9941, 1.0517] LB 0.9988 |
| multipart | Go | 127.420 / 94.667 / 157.210 | 119.612 | 411.66 | 118.77 | 1.6930× (+69.30%) [1.6249, 1.7640] LB 1.6361 | 1.7649× (+76.49%) [1.7175, 1.8137] LB 1.7254 |

##### Zero-copy hash diagnostic

| Workload | Build | Wall med / min / p95 ms | CPU med ms | Rate | RSS MiB | Wall ratio | CPU ratio |
|---|---|---:|---:|---:|---:|---:|---:|
| headers_mt | 0.2.4 | 39.881 / 24.590 / 82.043 | 34.926 | 199.41 | 1.87 | — | — |
| headers_mt | 0.2.3 | 41.453 / 25.811 / 96.939 | 36.943 | 207.27 | 1.87 | 1.0613× (+6.13%) [1.0202, 1.1040] LB 1.0267 | 1.0566× (+5.66%) [1.0433, 1.0700] LB 1.0455 |
| headers_mt | Rust | 31.019 / 21.353 / 62.644 | 26.827 | 155.10 | 2.22 | 0.7755× (-22.45%) [0.7454, 0.8068] LB 0.7502 | 0.7758× (-22.42%) [0.7676, 0.7841] LB 0.7689 |
| headers_mt | Go | 85.480 / 48.421 / 162.614 | 77.453 | 427.40 | 12.47 | 2.0797× (+107.97%) [1.9923, 2.1711] LB 2.0062 | 2.2128× (+121.28%) [2.1811, 2.2450] LB 2.1862 |
| headers_full | 0.2.4 | 141.132 / 94.954 / 268.030 | 110.966 | 705.66 | 2.00 | — | — |
| headers_full | 0.2.3 | 148.024 / 103.095 / 285.052 | 112.315 | 740.12 | 2.00 | 1.0933× (+9.33%) [1.0250, 1.1661] LB 1.0359 | 1.0094× (+0.94%) [1.0008, 1.0181] LB 1.0022 |
| headers_full | Go | 209.066 / 137.079 / 327.922 | 163.556 | 1045.33 | 11.31 | 1.4025× (+40.25%) [1.3166, 1.4939] LB 1.3303 | 1.4590× (+45.90%) [1.4338, 1.4847] LB 1.4379 |
| sniff | 0.2.4 | 20.687 / 10.683 / 55.883 | 9.807 | 206.87 | 1.80 | — | — |
| sniff | 0.2.3 | 19.512 / 11.323 / 48.059 | 9.884 | 195.12 | 1.80 | 1.0156× (+1.56%) [0.9354, 1.1027] LB 0.9481 | 1.0069× (+0.69%) [0.9959, 1.0180] LB 0.9977 |
| sniff | Rust | 31.258 / 17.040 / 82.650 | 16.289 | 312.58 | 2.23 | 1.6102× (+61.02%) [1.4748, 1.7581] LB 1.4961 | 1.6634× (+66.34%) [1.6469, 1.6801] LB 1.6496 |
| multipart | 0.2.4 | 76.461 / 54.944 / 97.528 | 66.371 | 686.02 | 56.66 | — | — |
| multipart | 0.2.3 | 75.658 / 54.882 / 100.744 | 67.171 | 693.30 | 56.66 | 1.0123× (+1.23%) [0.9563, 1.0716] LB 0.9654 | 1.0107× (+1.07%) [0.9727, 1.0502] LB 0.9790 |
| multipart | Go | 127.420 / 94.667 / 157.210 | 119.612 | 411.66 | 118.77 | 1.6729× (+67.29%) [1.5977, 1.7517] LB 1.6100 | 1.7759× (+77.59%) [1.7207, 1.8329] LB 1.7298 |

##### Paired headers_mt checks

The original-driver wall interval crossed 1, so a separate fixed 401-round Pion-only replication used the same two drivers, core and rotation. All rounds are retained. The first two rows isolate hash consumption within a version. The replication compares versions within a driver. Each ratio is first time divided by second time.

| Comparison | Wall medians ms | CPU medians ms | Wall ratio | CPU ratio |
|---|---:|---:|---:|---:|
| 0.2.3 original / direct | 45.516 / 41.453 | 40.063 / 36.943 | 1.0526× (+5.26%) [1.0087, 1.0984] LB 1.0157 | 1.0780× (+7.80%) [1.0640, 1.0921] LB 1.0663 |
| 0.2.4 original / direct | 44.182 / 39.881 | 38.868 / 34.926 | 1.0973× (+9.73%) [1.0522, 1.1444] LB 1.0594 | 1.1084× (+10.84%) [1.0928, 1.1241] LB 1.0953 |
| Original 0.2.3 / 0.2.4 | 47.233 / 46.346 | 40.518 / 39.298 | 1.0287× (+2.87%) [0.9995, 1.0588] LB 1.0042 | 1.0355× (+3.55%) [1.0249, 1.0463] LB 1.0266 |
| Direct 0.2.3 / 0.2.4 | 43.883 / 41.346 | 37.306 / 35.426 | 1.0470× (+4.70%) [1.0211, 1.0736] LB 1.0253 | 1.0414× (+4.14%) [1.0327, 1.0502] LB 1.0341 |
| Original pooled 602, 0.2.3 / 0.2.4 | 46.201 / 45.297 | 40.371 / 39.166 | 1.0251× (+2.51%) [1.0030, 1.0478] LB 1.0065 | 1.0329× (+3.29%) [1.0246, 1.0412] LB 1.0259 |
| Direct pooled 602, 0.2.3 / 0.2.4 | 43.100 / 40.619 | 37.183 / 35.319 | 1.0518× (+5.18%) [1.0297, 1.0743] LB 1.0332 | 1.0465× (+4.65%) [1.0392, 1.0538] LB 1.0403 |

The 602-round rows combine paired log ratios from both runs as a descriptive summary. Original-driver wall evidence is weaker than CPU evidence. Neither run individually excludes 1 at two-sided 95% for original wall time, though the replication's one-sided lower bound exceeds 1. Direct-hash gains survive both clocks in both runs. Rust still leads on headers_mt, while Pion leads Go. Mixed headers improve on the direct driver. The original mixed-header CPU estimate slightly favors 0.2.3. Its interval and the sniff, QP and multipart intervals include parity, so small regressions remain possible. The original sniff wall estimate favors 0.2.3 despite a lower median for 0.2.4. The Pion release benchmark executable grew from 161,488 to 163,536 bytes (+1.27%).

##### Allocation and CPU profiles

Separate whole-program `--profile=alloc,rc` runs count managed bytes and non-atomic RC operations. Nine separate `--profile=cpu` runs per cell give pooled SIGPROF self samples. Short sniff runs yield too few samples to infer a hotspot ranking. Timing tables use only uninstrumented binaries.

The original hash accounts for 280,000 copies (18.40 MB) on headers_mt. Removing those copies leaves digest arithmetic. The 80,000 baseline value slices are four values repeated 20,000 times apiece across the ten templates. Reusing exact `iso-8859-1` and `flowed` literals saves 40,000 strings (1.76 MB), leaving version and boundary values as owned slices. Single-parameter arrays save 0.64 MB. On the direct driver the parser changes save 40,000 allocations (8.32%) and 2.40 MB (8.13%). The 200,000 MediaType objects and 200,000 mutable arrays still cost 9.60 and 15.04 MB respectively, together 90.89% of direct managed bytes. Other rows include runtime initialization, arguments and input setup. The driver's World is outside the library. Mixed-header RC traffic increases with the deferred array on multi-parameter inputs even as total allocation falls.

| headers_mt, count / bytes | 0.2.3 original | 0.2.3 direct | 0.2.4 original | 0.2.4 direct |
|---|---:|---:|---:|---:|
| hash_str Bytes | 280,000 / 18,400,000 | 0 / 0 | 280,000 / 18,400,000 | 0 / 0 |
| media_tail Array | 140,000 / 9,920,000 | 140,000 / 9,920,000 | 140,000 / 9,920,000 | 140,000 / 9,920,000 |
| media_params Array | 60,000 / 5,760,000 | 60,000 / 5,760,000 | 60,000 / 5,120,000 | 60,000 / 5,120,000 |
| media_params String | 80,000 / 4,160,000 | 80,000 / 4,160,000 | 40,000 / 2,400,000 | 40,000 / 2,400,000 |
| split_lines String | 1,000 / 67,200 | 1,000 / 67,200 | 1,000 / 67,200 | 1,000 / 67,200 |
| Other String | 5 / 304 | 5 / 304 | 5 / 304 | 5 / 304 |
| Other Bytes | 1 / 48 | 1 / 48 | 1 / 48 | 1 / 48 |
| Other Array | 22 / 1,456 | 22 / 1,456 | 22 / 1,456 | 22 / 1,456 |
| MediaType | 200,000 / 9,600,000 | 200,000 / 9,600,000 | 200,000 / 9,600,000 | 200,000 / 9,600,000 |
| Other Enum | 1 / 40 | 1 / 40 | 1 / 40 | 1 / 40 |
| Other World | 1 / 40 | 1 / 40 | 1 / 40 | 1 / 40 |

| Workload | Version / hash | Allocations / bytes | RC inc / dec | SIGPROF hash_str / total | Largest other self samples |
|---|---|---:|---:|---:|---|
| headers_mt | 0.2.3 original | 761,030 / 47,909,088 | 300,003 / 1,061,022 | 25 / 50 | pion_alloc_uninit 4, media_params 4, pion_rc_dec 3, parse_media_type 2 |
| headers_mt | 0.2.3 direct | 481,030 / 29,509,088 | 300,003 / 781,022 | 16 / 43 | media_params 4, bench_headers_mt 4, [external] 3, media_key 2 |
| headers_mt | 0.2.4 original | 721,030 / 45,509,088 | 300,003 / 1,021,022 | 22 / 71 | pion_rc_dec 7, pion_alloc_uninit 6, media_params 6, pion_rc_mask 5 |
| headers_mt | 0.2.4 direct | 441,030 / 27,109,088 | 300,003 / 741,022 | 23 / 69 | media_params 9, pion_rc_dec 8, bench_headers_mt 6, pion_destroy 4 |
| headers_full | 0.2.3 original | 2,603,032 / 161,275,616 | 1,100,003 / 3,703,024 | 32 / 144 | pion_alloc_uninit 16, pion_destroy 10, [external] 8, parse_params_block 8 |
| headers_full | 0.2.3 direct | 2,343,032 / 143,355,616 | 1,100,003 / 3,443,024 | 30 / 139 | pion_alloc_uninit 14, decode_rfc2047 13, parse_params_block 11, pion_destroy 8 |
| headers_full | 0.2.4 original | 2,583,032 / 159,035,616 | 1,160,003 / 3,743,024 | 27 / 244 | pion_alloc_uninit 27, pion_rc_dec 20, pion_destroy 15, parse_params_fast 15 |
| headers_full | 0.2.4 direct | 2,323,032 / 141,115,616 | 1,160,003 / 3,483,024 | 38 / 291 | pion_destroy 23, pion_alloc_uninit 21, parse_params_block 21, [external] 16 |
| sniff | 0.2.3 original | 235,130 / 14,171,160 | 100,003 / 335,122 | 2 / 3 | pion_bytes_from_ptr 1 |
| sniff | 0.2.3 direct | 135,130 / 7,611,160 | 100,003 / 235,122 | 3 / 5 | pion_destroy 1, pion_rc_dec 1 |
| sniff | 0.2.4 original | 235,130 / 14,171,160 | 100,003 / 335,122 | 6 / 11 | pion_rc_dec 2, pion_bytes_alloc_uninit 1, sniff_mime 1, pion_alloc_uninit 1 |
| sniff | 0.2.4 direct | 135,130 / 7,611,160 | 100,003 / 235,122 | 3 / 9 | pion_alloc_uninit 2, match_ascii_at 2, pion_bytes_from_ptr 1, pion_bytes_alloc_uninit 1 |

#### v0.2.3 Media type parsing and accessors

Source `07e1b9ff` vs `3bb26f8b`, both built with Pion `eddb5a0e` in release mode. Linux x86-64 on a shared Ryzen 7 PRO 8845HS, pinned to CPU 6 under `flock ~/.cache/shelf/.bench-cpu.lock`. Go 1.27.0 stdlib, Rust 1.100.0 release with `mime` 0.3.18, `infer` 0.16.0 (sniff) and 0.22.0 (sniff_type).
The unchanged drivers and corpora from `bench/run_bench.sh` and `bench/run_sniff_type.sh` ran under a scratch copy of `scripts/bench_compare.py` extended to record child CPU time from wait4 and each stdout digest. One warmup and 41 measured rounds rotated the first implementation. Every invocation matched its workload's SHA-256. Media-binary and documents are the two sniff_type sets.

Ratios divide each row's time by 0.2.3 in the same round. Brackets give two-sided 95% Student t intervals for the geometric mean, calculated on paired log ratios (40 df). Above 1 favors 0.2.3. Wall times include process startup and input reads. Rates are ns/op except decimal MB/s for multipart and qp. RSS is peak MiB.

| Workload | Build | Wall median / min / p95 ms | CPU median ms | Rate | RSS | Wall ratio | CPU ratio |
|---|---|---:|---:|---:|---:|---:|---:|
| headers_mt | 0.2.3 | 29.613 / 27.288 / 44.938 | 28.363 | 148.07 | 1.87 | — | — |
| headers_mt | 0.2.2 | 31.978 / 29.085 / 46.113 | 30.699 | 159.89 | 1.87 | 1.064 [1.033, 1.095] | 1.068 [1.036, 1.100] |
| headers_mt | Rust | 22.691 / 20.557 / 29.229 | 21.529 | 113.45 | 2.22 | 0.748 [0.716, 0.781] | 0.739 [0.707, 0.772] |
| headers_mt | Go | 52.092 / 45.490 / 75.440 | 50.500 | 260.46 | 10.83 | 1.773 [1.717, 1.831] | 1.801 [1.744, 1.859] |
| headers_full | 0.2.3 | 90.513 / 66.754 / 123.282 | 88.761 | 452.56 | 2.00 | — | — |
| headers_full | 0.2.2 | 99.668 / 71.448 / 128.071 | 97.709 | 498.34 | 1.99 | 1.046 [1.003, 1.091] | 1.045 [1.001, 1.091] |
| headers_full | Go | 121.448 / 83.416 / 166.841 | 119.558 | 607.24 | 11.51 | 1.277 [1.210, 1.347] | 1.280 [1.213, 1.350] |
| multipart | 0.2.3 | 51.824 / 43.748 / 62.169 | 50.237 | 1012.16 | 56.66 | — | — |
| multipart | 0.2.2 | 51.874 / 41.732 / 64.415 | 50.204 | 1011.17 | 56.65 | 1.010 [0.977, 1.045] | 1.011 [0.978, 1.045] |
| multipart | Go | 96.884 / 78.963 / 116.405 | 95.303 | 541.41 | 120.35 | 1.854 [1.792, 1.919] | 1.878 [1.814, 1.945] |
| qp | 0.2.3 | 65.363 / 42.182 / 110.409 | 62.726 | 256.68 | 47.97 | — | — |
| qp | 0.2.2 | 63.090 / 38.033 / 113.487 | 61.259 | 265.93 | 47.61 | 0.981 [0.943, 1.021] | 0.989 [0.948, 1.032] |
| qp | Go | 100.673 / 66.232 / 177.163 | 98.744 | 166.65 | 56.55 | 1.540 [1.478, 1.605] | 1.563 [1.504, 1.624] |
| sniff | 0.2.3 | 9.682 / 8.240 / 13.137 | 8.394 | 96.82 | 1.80 | — | — |
| sniff | 0.2.2 | 9.557 / 8.171 / 13.734 | 8.413 | 95.57 | 1.80 | 0.979 [0.942, 1.018] | 0.983 [0.946, 1.021] |
| sniff | Rust | 15.165 / 13.160 / 20.385 | 13.845 | 151.65 | 2.20 | 1.546 [1.509, 1.584] | 1.626 [1.586, 1.668] |
| media-binary | 0.2.3 | 18.674 / 15.849 / 22.534 | 17.336 | 116.90 | 26.85 | — | — |
| media-binary | 0.2.2 | 19.101 / 17.205 / 23.373 | 17.799 | 119.57 | 26.83 | 1.010 [0.981, 1.040] | 1.009 [0.979, 1.041] |
| media-binary | Rust | 25.696 / 23.089 / 29.021 | 24.207 | 160.86 | 14.61 | 1.352 [1.323, 1.381] | 1.374 [1.343, 1.405] |
| documents | 0.2.3 | 6.078 / 4.598 / 9.579 | 4.750 | 148.39 | 2.37 | — | — |
| documents | 0.2.2 | 6.275 / 4.757 / 8.999 | 4.905 | 153.21 | 2.37 | 1.000 [0.928, 1.078] | 1.003 [0.926, 1.087] |
| documents | Rust | 229.191 / 180.882 / 279.194 | 227.448 | 5595.48 | 2.37 | 35.394 [33.093, 37.856] | 45.099 [41.930, 48.507] |

Both clocks show gains on headers_mt and headers_full. Rust mime remains faster on headers_mt. For multipart, qp, sniff and both sniff_type sets, both intervals against 0.2.2 include 1. The wall point estimates favor 0.2.2 on qp and sniff, so these measurements cannot establish zero slowdown.

Separate `--profile=alloc,rc` runs include the complete driver. Registered essences return literals and the generic three-part concatenation already used one allocation. Ordinary parameters use the original string, and RFC 2231 name indexes promote to hash tables at eight entries. All parses own fresh mutable arrays.

| Workload | Managed allocations | Managed MB | RC increments | RC decrements |
|---|---:|---:|---:|---:|
| headers_mt | 1,101,030 → 761,030 (−30.88%) | 64.549 → 47.909 (−25.78%) | 500,003 → 300,003 (−40.00%) | 1,601,022 → 1,061,022 (−33.73%) |
| headers_full | 3,303,032 → 2,603,032 (−21.19%) | 213.116 → 161.276 (−24.32%) | 1,180,003 → 1,100,003 (−6.78%) | 4,483,024 → 3,703,024 (−17.40%) |

On headers_mt, the Pion driver's `hash_str` copies strings into Bytes (280,000 allocations, 18.4 MB), while Rust hashes borrowed slices. Across 24 additional SIGPROF runs per build, hashing accounted for 69/175 baseline and 57/137 candidate self samples. The candidate also allocates 200,000 MediaType records, 200,000 parameter arrays and 80,000 value strings.

#### Media type parser trials on Pion `d599b924` (0.2.2 unchanged)

Linux x86-64, shared Ryzen 7 PRO 8845HS, Pion `d599b924` release, Rust 1.100.0 release. Baseline `7e066d49`.
`flock ~/.cache/shelf/.bench-cpu.lock taskset -c 6` ran `scripts/bench_compare.py` with one warmup and 180 (headers_mt) or 48 (other workloads) measured rounds, rotating the starting implementation. Stdout SHA-256 matched in every invocation within each workload.
Ratios are geometric means of paired time ratios with one-sided bounds [LB95, UB95] computed as exp(mean(d) ± t(0.95, n−1) × sd(d)/√n) for log ratio d.
The references are Go 1.27.0, Rust `mime` 0.3.18, `infer` 0.16.0 for magic bytes and `infer` 0.22.0 for structured sniffing. The drivers and corpus generators are those of `bench/run_bench.sh` and `bench/run_sniff_type.sh`. Cells show median/min/p95 ms · ns/op (MB/s for multipart and qp) · peak MiB.

The parser-only candidate returns `Result` directly on simple input and calls the RFC parser on fallback. This removes the intermediate optional result. Profiling `headers_mt` with `--profile=alloc,rc` showed 300,003 increments and 1,401,022 decrements, down by 200,000 each. Allocations remained 1,101,030 (64.549 MB). Every parse still owns a fresh mutable parameter array. The library remains at 0.2.2 because the speedup did not repeat.

| Workload | Old | Candidate | Rust | Go | Old/new | Rust/new | Go/new |
|---|---|---|---|---|---|---|---|
| `headers_mt` | 40.259/32.210/51.416 · 201.30 · 1.74 | 40.414/30.876/52.173 · 202.07 · 1.74 | 28.591/22.910/37.743 · 142.96 · 2.19 | 69.249/54.141/87.422 · 346.25 · 11.15 | 1.0173 [1.0001,1.0348] | 0.7130 [0.7009,0.7253] | 1.7101 [1.6865,1.7340] |
| `headers_full` | 123.726/98.340/214.468 · 618.63 · 1.81 | 123.727/88.999/236.598 · 618.63 · 1.85 | – | 158.200/118.749/342.979 · 791.00 · 11.07 | 1.0085 [0.9767,1.0414] | – | 1.2821 [1.2416,1.3239] |
| `multipart` | 53.863/46.258/62.256 · 973.84 · 56.55 | 52.298/46.587/62.159 · 1002.98 · 56.55 | – | 90.965/86.213/114.184 · 576.64 · 118.70 | 1.0096 [0.9915,1.0280] | – | 1.7674 [1.7353,1.8000] |
| `qp` | 54.791/49.666/74.858 · 306.20 · 46.31 | 55.469/48.978/84.811 · 302.46 · 46.31 | – | 81.251/72.325/120.715 · 206.49 · 53.91 | 0.9763 [0.9420,1.0118] | – | 1.4535 [1.3835,1.5270] |
| `sniff` | 9.646/8.715/12.035 · 96.46 · 1.74 | 9.523/8.932/12.151 · 95.23 · 1.74 | 14.312/13.576/17.193 · 143.12 · 2.20 | – | 0.9879 [0.9681,1.0080] | 1.4662 [1.4365,1.4965] | – |
| `media-binary` | 28.005/23.551/45.280 · 175.31 · 26.68 | 28.053/23.161/55.545 · 175.62 · 26.68 | 31.790/30.201/65.645 · 199.01 · 14.59 | – | 1.0189 [0.9893,1.0494] | 1.2092 [1.1680,1.2518] | – |
| `documents` | 7.644/4.881/10.856 · 186.61 · 2.18 | 7.685/4.833/9.150 · 187.62 · 2.18 | 185.435/174.179/222.078 · 4527.23 · 2.34 | – | 1.0394 [0.9767,1.1062] | 26.6960 [25.3851,28.0745] | – |

In the 180-round four-way run, old/new just cleared parity at LB95 1.0001, despite the median rising from 40.259 to 40.414 ms. In an independent 180-round old/new run, medians were 52.884 and 51.605 ms, but the paired ratio was 0.9891 [0.9556, 1.0238]. Pooling the 360 log ratios gave 1.0031 [0.9840, 1.0225], so this specific direct-`Result` rewrite did not establish a repeatable throughput gain. The trial does not isolate the cost of reference counting or rule out other parser changes.

**Other trials**

Interning parameter names and values after token scanning added substring comparisons and yielded old/new 0.9615 [0.9432, 0.9800] on headers_mt (81 rounds). Comparing common names including the equals sign before scanning gave 0.9906 [0.9711, 1.0105] with the direct return (48 rounds). Delaying the parameter array until its exact length was known saved 0.640 MB, but old/new was 1.0107 [0.9861, 1.0360] on headers_mt and 0.9804 [0.9401, 1.0224] on headers_full (48 rounds). The existing case-insensitive comparison already checks exact equality.

Returning common registered strings from `essence()` by length and field comparisons saved 180,000 concatenations (9.280 MB) in 200,000 media-type parses, giving 1.0662 [1.0481, 1.0847] over 120 rounds. But mixed headers slowed from 107.835 to 112.183 ms (+4.03%, old/new 0.9569 [0.9305, 0.9840], 48 rounds). The mixed driver has only 80,000 media-type calls. The `text/html` and `multipart/form-data` cases save 40,000 allocations (2.080 MB). The other 40,000 calls still concatenate. In `objdump -d`, the original caller directly invokes `pion_str_concat_n` at 0x141d7. The trial calls an out-of-line `MediaType::essence` at 0x145ca, so misses pay for both dispatch and concatenation. A separate 48-round repeat gave 0.9817 [0.9371, 1.0283]. The extra work on misses is observable, but the exact time cost is sensitive to host load. The dispatch was discarded.

- `headers_mt` — `b8e823b81e6f5cca03be4d98c61a840d24916cdf331841e2cf064cffbc7a7bb6`
- `headers_full` — `549e031f7958ce5eb731bb7517877082c7bc83ba1a3de8b1eea76fe6b0f5e55c`
- `multipart` — `792007fefaba0ec5c328a7a9142c02d667d6ddd0dc58658935440ecc48101e39`
- `qp` — `7680fc8584f4cf31ba330eeed449ffca494efff3c06efee79d148707bd1862bd`
- `sniff` — `58428bd96f4707549477eb91fc02e793a497fabf19415d34b2c81cabdd3d7526`
- `media-binary` — `445a1f52a1b8a6bd98cb1741c5a114d08e4f64e75cbb6781af7794f89fb1e6a7`
- `documents` — `71b73c3593b31d8d95a715c80dc14b76d04f400dd567ab9a313cd6e39aa9b40a`

#### v0.2.2 Media type

Linux x86-64, shared Ryzen 7 PRO 8845HS, Pion `1c9c44f7` and Rust 1.100.1 release. Each comparison used the standard drivers and `scripts/bench_compare.py` under `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 2`, one warmup and 101 measured pairs alternating the starting implementation. Times are median/min/p95. Ratios divide reference time by Pion time. For paired log ratios x, GM = exp(mean(x)) and the one-sided 95% lower bound LB95 = exp(mean(x) − t₀.₉₅,₁₀₀ × sd(x)/√101). Each row uses its own paired run.

| Reference | Reference ms | Pion ms | ns/op (ref / Pion) | Peak MiB (ref / Pion) | Median ratio | Paired GM | LB95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Pion 0.2.1 at `ac5b45f5` | 48.550/33.208/62.448 | 45.184/31.150/60.693 | 242.75 / 225.92 | 3.70 / 3.54 | 1.075× | 1.057× | 1.031× |
| Rust `mime` 0.3.18 | 29.354/22.193/30.561 | 43.908/29.966/47.080 | 146.77 / 219.54 | 2.25 / 3.54 | 0.669× | 0.673× | 0.666× |
| Go 1.27.0 stdlib | 71.387/48.233/92.056 | 42.591/29.264/52.722 | 356.93 / 212.96 | 12.70 / 3.57 | 1.676× | 1.710× | 1.670× |

Stdout SHA-256 `b8e823b81e6f5cca03be4d98c61a840d24916cdf331841e2cf064cffbc7a7bb6` matched every invocation.

The 200,000-parse median fell 6.9% from 0.2.1. Reusing immutable strings for common registered types and reserving space for simple parameters reduced managed allocations from 1,441,030 to 1,101,030 (−23.6%) and managed bytes from 77.189 to 64.549 MB (−16.4%). The standard corpus repeats ten header forms, seven of which use the canonical path. The result depends on that mix. Each public `MediaType` still owns two `String` fields and a fresh mutable `Array[Param]`. The profile recorded 200,000 parameter arrays and 200,000 `essence()` concatenations (10.56 MB for the concatenations). Rust returns an essence slice. This explains part of the remaining difference without establishing a hard lower bound.

#### v0.2.1

Run `sh packages/mime/bench/run_bench.sh` and `sh packages/mime/bench/run_sniff_type.sh <output-directory>`. References are Go stdlib, Rust `mime 0.3.18`, `infer 0.16.0` for magic bytes and `infer 0.22.0` for structured files.

Linux x86_64, Ryzen 7 PRO 8845HS, one pinned CPU on a shared host. Pion `1c9c44f7` release, Go 1.27.5 and Rust 1.100.0 release with locked dependencies. The comparison adds the previous release built from `cf08fcbb` to the standard drivers and rotates the order using `scripts/bench_compare.py` with one warmup and 25 measured rounds. Speeds are reference median divided by Pion median. All rounds use identical stdout. Small differences are sensitive to host load.

| Workload | Previous ms | Current ms | Time change | Reference | Reference ms | Previous speed | Current speed |
| --- | ---: | ---: | ---: | --- | ---: | ---: | ---: |
| 50 MiB multipart | 80.413 | 79.865 | -0.7% | `go_stdlib` | 135.413 | 1.684× | 1.696× |
| Mixed headers | 86.959 | 79.404 | -8.7% | `go_stdlib` | 88.899 | 1.022× | 1.120× |
| Media type | 52.396 | 35.194 | -32.8% | `go_stdlib` | 56.618 | 1.081× | 1.609× |
| Media type | 52.396 | 35.194 | -32.8% | `rust_mime` | 25.488 | 0.486× | 0.724× |
| Quoted-printable | 69.843 | 63.969 | -8.4% | `go_stdlib` | 100.410 | 1.438× | 1.570× |
| Magic bytes | 8.800 | 8.832 | +0.4% | `rust_infer` | 13.544 | 1.539× | 1.534× |
| Media / binary | 21.129 | 20.107 | -4.8% | `rust_infer` | 28.321 | 1.340× | 1.409× |
| Documents | 7.011 | 7.187 | +2.5% | `rust_infer` | 190.752 | 27.208× | 26.542× |

| Workload | Implementation | Median ms | Min ms | p95 ms | Throughput | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 50 MiB multipart | `previous` | 80.413 | 47.420 | 218.852 | 652.31 MB/s | 56.57 |
| 50 MiB multipart | `pion` | 79.865 | 48.203 | 212.243 | 656.78 MB/s | 56.52 |
| 50 MiB multipart | `go_stdlib` | 135.413 | 82.375 | 357.458 | 387.36 MB/s | 120.65 |
| Mixed headers | `previous` | 86.959 | 72.628 | 141.721 | 136.85 MB/s | 1.81 |
| Mixed headers | `pion` | 79.404 | 68.652 | 124.846 | 149.87 MB/s | 1.80 |
| Mixed headers | `go_stdlib` | 88.899 | 67.937 | 152.469 | 133.86 MB/s | 10.88 |
| Media type | `previous` | 52.396 | 41.774 | 66.005 | 115.66 MB/s | 1.74 |
| Media type | `pion` | 35.194 | 30.005 | 46.873 | 172.19 MB/s | 3.41 |
| Media type | `go_stdlib` | 56.618 | 45.870 | 71.293 | 107.03 MB/s | 11.14 |
| Media type | `rust_mime` | 25.488 | 21.469 | 30.269 | 237.76 MB/s | 2.18 |
| Quoted-printable | `previous` | 69.843 | 40.304 | 117.978 | 240.21 MB/s | 47.20 |
| Quoted-printable | `pion` | 63.969 | 33.089 | 101.028 | 262.27 MB/s | 47.14 |
| Quoted-printable | `go_stdlib` | 100.410 | 65.201 | 147.383 | 167.09 MB/s | 56.39 |
| Magic bytes | `previous` | 8.800 | 8.187 | 10.838 | 542.03 MB/s | 1.74 |
| Magic bytes | `pion` | 8.832 | 8.314 | 10.164 | 540.10 MB/s | 1.73 |
| Magic bytes | `rust_infer` | 13.544 | 13.053 | 17.318 | 352.19 MB/s | 2.18 |
| Media / binary | `previous` | 21.129 | 18.184 | 28.439 | 132.27 ns/op | 26.71 |
| Media / binary | `pion` | 20.107 | 19.134 | 23.056 | 125.87 ns/op | 26.75 |
| Media / binary | `rust_infer` | 28.321 | 24.150 | 30.555 | 177.29 ns/op | 14.59 |
| Documents | `previous` | 7.011 | 4.846 | 10.382 | 171.16 ns/op | 2.18 |
| Documents | `pion` | 7.187 | 4.907 | 10.675 | 175.46 ns/op | 2.18 |
| Documents | `rust_infer` | 190.752 | 172.096 | 221.572 | 4657.02 ns/op | 2.32 |

<details>
<summary>Verified stdout SHA-256 for each workload</summary>

- 50 MiB multipart `792007fefaba0ec5c328a7a9142c02d667d6ddd0dc58658935440ecc48101e39`
- Mixed headers `549e031f7958ce5eb731bb7517877082c7bc83ba1a3de8b1eea76fe6b0f5e55c`
- Media type `b8e823b81e6f5cca03be4d98c61a840d24916cdf331841e2cf064cffbc7a7bb6`
- Quoted-printable `7680fc8584f4cf31ba330eeed449ffca494efff3c06efee79d148707bd1862bd`
- Magic bytes `58428bd96f4707549477eb91fc02e793a497fabf19415d34b2c81cabdd3d7526`
- Media / binary `445a1f52a1b8a6bd98cb1741c5a114d08e4f64e75cbb6781af7794f89fb1e6a7`
- Documents `71b73c3593b31d8d95a715c80dc14b76d04f400dd567ab9a313cd6e39aa9b40a`

</details>

The common parser scans lowercase tokens on the original string. Escapes, duplicate keys, long parameter lists and RFC 2231 still use the general parser. The 10 media-type templates exercise simple parameters. Rust `mime` stores offsets into one string and borrows the essence. Pion still materializes separate type, subtype and parameter strings and joins the essence on demand. This workload remains slower than Rust.

Go multipart reads through a streaming reader while Pion parses a memory buffer. The structured benchmark runs 4,096 passes over 39 media/binary files and 10 documents. Both drivers report extensions and MIME types, with aliases normalized in the Rust driver. Neither sniffer nor the multipart search changed in this patch.

#### Historical v0.1.0 Red-Team Adversarial Performance Probes (`sh packages/mime/audit/run_audit.sh perf`)

All probes verified with identical stdout SHA-256 against Go 1.27 (`--warmup 1 --rounds 5`):

| Adversarial Probe | Pion Before | Pion After | Go 1.27 | Pion/Go (After) |
| --- | ---: | ---: | ---: | ---: |
| 8 MiB random body (typical) | 19.7 ms | **13.2 ms** | 19.1 ms | **0.7x** (faster) |
| 8 MiB near-miss (`--boundary1234567890`) | 19.6 ms | **14.5 ms** | 17.1 ms | **0.9x** (faster) |
| **P1-4**: 8 MiB periodic worst case (`a`×70) | 576.7 ms | **16.8 ms** | 20.4 ms | **0.8x** (faster, **34× speedup**) |
| 1000 tiny parts fan-out | — | **10.8 ms** | 14.4 ms | **0.7x** (faster) |
| **P0-1**: 64 × 60 KiB plain-param bomb | 4,646 ms | **75.8 ms** | 50.5 ms | **1.5x** (**61× speedup**) |
| **P0-1**: 64 × 60 KiB RFC 2231 param bomb | 13,171 ms | **136.4 ms** | 184.0 ms | **0.7x** (faster, **96× speedup**) |
| Wasm32 release: `bmh_worst_8.bin` | 2.43 s | **0.09 s** | — | **27× speedup** |
| Wasm32 release: `mp_cont_bomb.bin` | 12.02 s | **0.31 s** | — | **39× speedup** |


### asn1

参考实现：Go `go1.27.3` 标准库（`crypto/x509` + `encoding/pem` + `encoding/asn1`）与 Rust（`x509-parser 0.16.0`、`der 0.7.10`、`pem 3.0.6`）。以下内容如实摘录自 [`packages/asn1/README.md`](packages/asn1/README.md)。

Measured on `Darwin arm64` via `sh packages/asn1/bench/run_bench.sh` and `sh packages/asn1/audit/run_audit.sh bench` using `scripts/bench_compare.py` (`--warmup 1 --rounds 5`, strictly interleaved, mandatory stdout SHA-256 verification) comparing:
- **`pion`**: `packages/asn1` (`pionc 0.1.0 --release`)
- **`go_x509` / `go_asn1`**: Go `go1.27.3` stdlib (`crypto/x509` + `encoding/pem` + `encoding/asn1`)
- **`rust_x509` / `rust_der`**: Rust (`x509-parser 0.16.0`, `der 0.7.10`, `pem 3.0.6`, `--release --locked`)

#### 1. Real PEM Cert Chain Full Parse (100 multi-algo X.509 v3 certs × 100 = 10,000 certs, 11,010,800 B)

_SHA-256 verified identical across all implementations and rounds: `3ab4b31423628fc3545d5a72b7f0da1ba3412305cd485e56ac37a732545cd923`._

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `go_x509`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 68.050 | 67.790 | 69.271 | 161.80 | 6804.99 | 3.08 MiB | 0.89x |
| `go_x509` | 60.654 | 59.571 | 62.331 | 181.54 | 6065.36 | 16.55 MiB | 1.00x (baseline) |
| `rust_x509` | 59.519 | 59.284 | 65.117 | 185.00 | 5951.85 | 2.66 MiB | 1.02x |

#### 2. Pure DER X.509 v3 Parse + 3× SAN Hostname Verify (50,000 certs, 38,604,000 B)

_SHA-256 verified identical across all implementations and rounds: `63790b358ff1381909ec8b61dab2061b036ac91dfeb24a6b1d608ede566fa33e`._

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `go_x509`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 215.075 | 210.849 | 226.265 | 179.49 | 4301.50 | 2.56 MiB | 0.85x |
| `go_x509` | 182.652 | 177.559 | 199.655 | 211.35 | 3653.04 | 18.91 MiB | 1.00x (baseline) |
| `rust_x509` | 95.695 | 94.139 | 98.284 | 403.41 | 1913.90 | 2.30 MiB | 1.91x |

#### 3. Generic ASN.1 DER TLV Encode + Decode Roundtrip (100,000 structures, 7,635,000 B)

_SHA-256 verified identical across all implementations and rounds: `19093852fc5c5b2e675595878a529fd55915f8af43d6e897ef276720d041cd86`._

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `go_asn1`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 120.671 | 119.352 | 122.347 | 63.27 | 1206.71 | 1.94 MiB | **1.48x** |
| `go_asn1` | 178.035 | 176.802 | 181.341 | 42.88 | 1780.35 | 16.34 MiB | 1.00x (baseline) |
| `rust_der` | 41.362 | 40.861 | 47.660 | 184.59 | 413.62 | 1.94 MiB | 4.30x |

#### 4. Adversarial-Shape X.509 Benchmarks (`audit/run_audit.sh bench`)

_All stdout SHA-256 hashes verified identical across Pion, Go 1.27, and Rust in every round._

| Shape | Work | `pion` (ms) | `go_x509` (ms) | `rust_x509` (ms) | `pion` vs Go | `pion` vs Rust | Peak RSS pion / go / rust (MiB) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| `real` | 8 OpenSSL certs × 20,000 | 600.539 | 471.353 | 291.890 | 0.78x | 0.49x | 2.39 / 17.41 / 2.27 |
| `big_rsa_cert` | RSA-4096 cert × 100,000 | 410.845 | 306.991 | 192.480 | 0.75x | 0.47x | 2.23 / 16.91 / 2.22 |
| `many_rdn` | 1 cert, 4,000-RDN subject × 300 | 182.252 | 140.372 | 122.758 | 0.77x | 0.67x | 2.64 / 16.81 / 3.95 |
| `many_san` | 1 cert, 4,000 dNSName SANs × 300 | 50.075 | 42.320 | 35.189 | 0.85x | 0.70x | 2.83 / 16.08 / 2.64 |
| `many_ext` | 1 cert, 4,000 extensions × 20 | 25.863 | 26.475 | 13.979 | **1.02x** | 0.54x | 3.14 / 15.36 / 2.83 |

Single-certificate extension cliff (`N = 64,000` distinct extensions, `1.2 MB` DER): **Pion `0.01 s` CPU** vs Go `0.02 s` vs Rust `0.00 s` (down from `4.10 s` prior to O(1) duplicate-OID hashing).

#### Honest Performance Notes

- **Strengths**:
  - **Generic DER TLV Roundtrip (`1.48×` Go `encoding/asn1`)**: Direct `DerWriter` / `DerReader` encoding and cursor-based decoding avoid Go's reflection overhead (`120.7 ms` vs `178.0 ms`) while using **8.4× less peak RSS** (`1.94 MiB` vs `16.34 MiB`).
  - **Adversarial Extensions (`1.02×` Go `crypto/x509`)**: Hybrid O(1) duplicate-OID hashing over raw DER slices and single-buffer OID formatting eliminate the O(N²) cliff (`many_ext` improved `16.6×`, from `0.08×` to `1.02×` Go; 64k-extension cert runs in `0.01 s` vs Go's `0.02 s`).
  - **Low Memory Footprint Across All Workloads**: Peak RSS stays at `1.94–3.14 MiB` across all benign and adversarial workloads — matching Rust (`1.94–3.95 MiB`) and using **5×–8.5× less memory** than Go (`15.36–18.91 MiB`).
  - **PEM + X.509 Pipeline**: Reaching `0.89×` Go `crypto/x509` (`161.8 MB/s`) and `0.87×` Rust `x509-parser` while strictly enforcing DER canonicality, inner/outer algorithm matching, duplicate-extension rejection, and full extension decoding.
- **Remaining Gaps**:
  - **Pure DER X.509 Parse (`0.85×` Go, `0.44×` Rust `x509-parser`)**: `Bytes::slice` copies into owned buffers for returned fields (`tbs_bytes`, `raw`, keys, signatures, DN/SAN strings), and `x509-parser` borrows `&[u8]` slices directly and lazily parses extensions without DER canonicality or duplicate-extension checks.
  - **Generic DER vs Rust `der` (`0.34×` Rust)**: Rust `der` reuses pre-allocated `Vec<u8>` buffers and pre-parsed `ObjectIdentifier` constants across iterations, whereas `DerWriter` in Workload 3 allocates per-record sequence buffers and re-encodes the OID string per iteration.

### sdp

参考实现：纯 Rust [`webrtc-rs/sdp`](https://github.com/webrtc-rs/sdp) `0.9.0`（`--release`）。`sh packages/sdp/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替）运行于真实 Chrome / Google Meet Offer（11,142 B：音频 + 双视频 + DataChannel、BUNDLE、VP8/VP9/H.264/AV1/Opus、12 条 `extmap`、Simulcast `rid`/`simulcast`、`ssrc-group:SIM`/`FID`、14 条 ICE candidate）与 Google Meet SFU Answer（9,370 B：`ice-lite`、10 条 bundled m-line），双方在规范结构摘要与完整 CRLF 序列化输出上均经 SHA-256 逐字节一致校验。详见 [`packages/sdp/README.md`](packages/sdp/README.md)。

| Workload | `pion` Median (Throughput) | `rust_sdp` Median (Throughput) | `pion` Peak RSS | `rust_sdp` Peak RSS | `pion` vs `rust_sdp` |
| --- | ---: | ---: | ---: | ---: | ---: |
| SDP Parse: Google Meet Offer (`11,142 B × 2000`) | **54.080 ms (412.06 MB/s)** | 105.431 ms (211.36 MB/s) | **2.08 MiB** | 2.53 MiB | **1.95x** |
| SDP Roundtrip: Google Meet Offer (`11,142 B × 2000`) | **87.608 ms (254.36 MB/s)** | 127.865 ms (174.28 MB/s) | **2.30 MiB** | 2.67 MiB | **1.46x** |
| SDP Roundtrip: Google Meet SFU Answer (`9,370 B × 2000`) | **85.317 ms (219.65 MB/s)** | 141.306 ms (132.62 MB/s) | **2.31 MiB** | 2.55 MiB | **1.66x** |

红队：10 / 10 单测，`audit` 31 / 31 全绿（1 P0 + 4 P1 + 18 P2 全部修复：P0-1 放大炸弹 RSS 从 4.95 GB 降至 3.72 MiB、Wasm32 零 OOM、18k × 2 Native/Wasm32 fuzz 0 崩溃 / 0 分歧）。3 项真实 WebRTC SDP 负载全面领先 Rust `webrtc-rs/sdp 0.9.0`（**1.46×–1.95×**）且峰值 RSS 均更低（2.08–2.31 vs 2.53–2.67 MiB）。

### stun

参考实现：Rust [`webrtc-rs/stun`](https://github.com/webrtc-rs/stun) `v0.8.0`（`--release`，底层由 `ring` 汇编 SHA-1 加速）。`sh packages/stun/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替）运行于 100,000 个真实 WebRTC ICE STUN 三路混合包（Binding Request + Binding Success Response IPv4 / IPv6，均带 `MESSAGE-INTEGRITY` 与 `FINGERPRINT`），全部编码线格式与校验和摘要经 SHA-256 逐字节一致校验。详见 [`packages/stun/README.md`](packages/stun/README.md)。

| Workload | `pion` Median (`ns/op`) | `rust_webrtc_stun` Median (`ns/op`) | `pion` Peak RSS | `rust_webrtc_stun` Peak RSS | `pion` vs `rust_webrtc_stun` | Stdout SHA-256 (Identical) |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Encode + Sign (`MI` + `FP`, 100k pkts) | 331.526 ms (`3315.26 ns/op`) | **198.978 ms (`1989.78 ns/op`)** | **1.86 MiB** | 2.08 MiB | 0.60x | `eb1d673bb93fca8f...` |
| Decode + Verify `FP` + Verify `MI` (100k pkts) | 368.555 ms (`3685.55 ns/op`) | **142.332 ms (`1423.31 ns/op`)** | **1.89 MiB** | 2.11 MiB | 0.39x | `2739a0786b801d32...` |

红队：12 / 12 单测（复用 `crypto` 69 / 69），`audit unit` **30 / 30** 全绿（5 P1 + 12 P2 全部修复：DoS 36.1 s → 0.01 s、fuzz 60k × 4 0 崩 0 diff、compare 30,126 条 0 安全差异）。领先项：两项峰值 RSS 均低于 Rust（1.86 / 1.89 vs 2.08 / 2.11 MiB）。落后项：编码签名 0.60×、解码验签 0.39×，根因是本包使用 Native/Wasm32 共用的纯标量 Pion `crypto::Sha1` + 查表 CRC-32，而 `webrtc-rs/stun` 底层调用 `ring` ARM64 汇编 SHA-1。

### rtp

参考实现：Rust [`webrtc-rs`](https://github.com/webrtc-rs/webrtc)（`rtp 0.12.0`、`rtcp 0.12.0`、`webrtc-srtp 0.14.0`，`--release`）。`sh packages/rtp/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替）运行，全部 4 项负载经 stdout SHA-256 逐字节一致校验（证明线格式与密文/认证标签精确互通）。详见 [`packages/rtp/README.md`](packages/rtp/README.md)。

| Workload | Pion Median (ms) | Rust `webrtc-rs` Median (ms) | Pion Rate / Throughput | Pion Peak RSS | Rust Peak RSS | Speedup vs Rust | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| RTP Parse + Marshal (1,200 B + 3 RFC 5285 1-byte exts × 50,000) | 82.330 | **32.447** | 1,646.61 ns/op | **1.80 MiB** | 2.08 MiB | 0.39x | `1490e46b1e6d14d1…` (exact) |
| RTCP Compound Parse + Marshal (SR + PLI + NACK × 50,000) | 72.339 | **62.501** | 1,446.79 ns/op | **1.84 MiB** | 2.20 MiB | 0.86x | `5727aeb0e46e2972…` (exact) |
| SRTP `AES128_CM_HMAC_SHA1_80` Protect + Unprotect (5,000 × 1,200 B = 12 MB) | 271.028 | **131.295** | 44.28 MB/s | **1.88 MiB** | 2.08 MiB | 0.48x | `3a80d94aed49bb1f…` (exact) |
| SRTP `AEAD_AES_128_GCM` Protect + Unprotect (5,000 × 1,200 B = 12 MB) | 247.303 | **120.209** | 48.52 MB/s | **1.86 MiB** | 2.11 MiB | 0.49x | `9709ef15a59a9dfc…` (exact) |

红队与诚实说明：10 / 10 单测（复用 `crypto` 69 / 69），`audit/` 零改动且 `run_audit.sh all` 全绿（**22 / 22** unit = 14 / 14 control + 8 / 8 redteam、Rust `webrtc-rs` 双向 **282 / 282 + 492 / 492** 互通、12k fuzz 0 崩 / 0 trap / 0 diff、10 万伪造 SSRC DoS 从 10.0 s / 9.1 MiB 降至 **0.24 s / 1.9 MiB**）。领先项：全部 4 项峰值 RSS 均低于 Rust（1.80–1.88 vs 2.08–2.20 MiB），RTCP 复合包达 Rust 的 0.86×。落后项：RTP 1,200 B 为 0.39×（Rust 用零拷贝引用计数 `bytes::Bytes::slice()`，Pion 拷贝载荷至自有 `Bytes`）；SRTP CM-SHA1（44.28 MB/s，0.48×）与 GCM（48.52 MB/s，0.49×）由 Native/Wasm32 通用纯标量 Pion 代码在开启收发双向重放保护下跑出，对照 Rust 硬件 AES/PMULL/SHA1 指令（且未开重放窗），吞吐仍达 >350 Mbps。

### webm

参考实现：纯 Rust [`matroska-demuxer`](https://crates.io/crates/matroska-demuxer) `0.6.1`（`--release`）。`sh packages/webm/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替）运行于 4 组真实 `ffmpeg` 编码 WebM 语料（VP9 + Opus、Pure Opus、AV1 + Opus、YouTube 风格 MSE Init + 独立 Cluster Media Segment），每条轨道元数据与每一帧（`track_number`、`size`、`pts_ns`、`pts_ms`、`is_keyframe` 及逐帧载荷 FNV-1a 64-bit 哈希）均经全 stdout SHA-256 逐字节一致校验。详见 [`packages/webm/README.md`](packages/webm/README.md)。

| Workload | `pion` Median (Throughput) | `rust_matroska` Median (Throughput) | `pion` Peak RSS | `rust_matroska` Peak RSS | `pion` vs `rust_matroska` | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| VP9 + Opus 12s WebM (563 KB × 200) | **12.852 ms (8,761.93 MB/s)** | 21.545 ms (5,226.74 MB/s) | 3.39 MiB | **2.86 MiB** | **1.68x** | `63ce66873b5cadea...` |
| Pure Opus 60s Audio WebM (959 KB × 200) | **17.994 ms (10,653.33 MB/s)** | 31.679 ms (6,051.33 MB/s) | 4.25 MiB | **3.31 MiB** | **1.76x** | `265c035f8bbcce75...` |
| AV1 + Opus 10s WebM (360 KB × 200) | **13.200 ms (5,454.25 MB/s)** | 19.635 ms (3,666.69 MB/s) | 2.97 MiB | **2.59 MiB** | **1.49x** | `5b30808c7978885e...` |
| YouTube MSE Init + Clusters (562 KB × 200) | **13.249 ms (8,490.17 MB/s)** | 20.020 ms (5,618.56 MB/s) | 3.39 MiB | **3.30 MiB** | **1.51x** | `90ce627eec08617d...` |

红队：10 / 10 单测，`audit/` 零改动且 `audit unit` **19 / 19** 全绿（11 / 11 redteam + 8 / 8 control，1 P0 + 2 P1 + 11 P2 全部根治），12,000 例 Native / Wasm32 fuzz 0 崩溃 / 0 `wasm_trap` / 0 差异。领先项：凭借 `0xA3` `SimpleBlock` 快路径与零拷贝帧索引，4 项真实语料全面领先 Rust `matroska-demuxer 0.6.1`（**1.49×–1.76×**）。落后项：4 项峰值 RSS 略高于 Rust（2.97–4.25 vs 2.59–3.31 MiB）。

### csp

参考实现：基于 `servo/rust-url`（`url = 2.5.9`）与 `percent-encoding = 2.3.2` 的独立 Rust W3C CSP3 + WHATWG Fetch CORS 实现（`packages/csp/bench/rust`，`cargo build --release`）。`sh packages/csp/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=11`，严格交替）运行，双方全部决策字段（`allowed`、`violated_directive`、`effective_directive`、`matched_source`、`exposed_headers`、`format_origin`、`max_age`）逐字节 FNV-1a 64-bit 哈希并经 SHA-256 逐字节一致校验。详见 [`packages/csp/README.md`](packages/csp/README.md)。

| Workload | `pion` Median (`ns/op`) | `rust_csp` Median (`ns/op`) | `pion` Min / P95 (ms) | `rust_csp` Min / P95 (ms) | `pion` Peak RSS | `rust_csp` Peak RSS | `pion` vs `rust_csp` | Stdout SHA-256 (Identical) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Real-World CSP3 Parse + Eval (10k policies + 100k checks) | 96.534 ms (`965.34 ns/op`) | **65.204 ms (`652.04 ns/op`)** | 95.560 / 104.051 | 64.188 / 69.148 | 2.80 MiB | **2.31 MiB** | 0.68x | `0c6bda1f51bef097...` |
| WHATWG Fetch CORS Preflight + Response + Origin (200k ops) | 67.541 ms (`337.71 ns/op`) | **42.427 ms (`212.13 ns/op`)** | 66.518 / 84.032 | 41.177 / 47.698 | 2.73 MiB | **2.16 MiB** | 0.63x | `f78bb5cbd9976a46...` |

红队：18 / 18 单测（复用 `url` 50 / 50），`audit/` 零改动且 `run_audit.sh all` 全绿（**32 / 32** unit = 12 / 12 control + 20 / 20 redteam，全部 2 P0 + 6 P1 + 10 P2 根治），对 Node WHATWG `URL` + CSP3 §6.7.2 独立参考差分 **88,856 / 88,856 (100.0%)** 零 bypass / 零 over-block / 零 origin mismatch，30k × 4 fuzz 零崩零差异，DoS 探针全线性（20k 指令 4 ms、100k 源 26 ms）。两项吞吐如实落后 Rust `servo/rust-url` 基线（0.68× / 0.63×），峰值 RSS 接近（2.73–2.80 vs 2.16–2.31 MiB）。

### cel

参考实现：Go [`google/cel-go`](https://github.com/google/cel-go) `v0.24.1`。`sh packages/cel/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，全部轮次与实现 stdout SHA-256 逐字节一致）运行。详见 [`packages/cel/README.md`](packages/cel/README.md)。

| Workload | `pion` Median (`ns/op`) | `go_cel` Median (`ns/op`) | `pion` Min / P95 (ms) | `go_cel` Min / P95 (ms) | `pion` Peak RSS | `go_cel` Peak RSS | `pion` vs `go_cel` | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 Compiled IAM / K8s Admission Batch Eval (1,000,000 ops) | 366.844 ms (`366.84`) | **144.705 ms (`144.70`)** | 345.430 / 466.154 | 131.740 / 150.039 | **2.95 MiB** | 17.66 MiB | 0.39x | `593c1a054b215439…` |
| W2 Macros + Regex `matches` + Timestamp Batch Eval (20,000 ops) | **32.911 ms (`1645.58`)** | 145.960 ms (`7297.99`) | 29.035 / 34.086 | 117.004 / 148.032 | **3.36 MiB** | 19.20 MiB | **4.43x** | `8e806c8d63c22d1a…` |
| W3 End-to-End Compile + Eval (2,000 ops) | **22.450 ms (`11224.79`)** | 152.088 ms (`76043.96`) | 16.331 / 24.091 | 145.405 / 188.257 | **3.34 MiB** | 17.69 MiB | **6.77x** | `c32a199ce3539235…` |

红队：14 / 14 单测（复用 `time` + `regex`），`audit/` 零改动且 `audit` **30 / 30** 全绿（24 / 24 redteam + 6 / 6 control，3 P0 + 11 P1 + 9 P2 全部根治）。领先项：手写单遍解析器写入扁平 `Array[ExprNode]` arena（无 ANTLR / protobuf `CheckedExpr` / 反射类型检查），宏走专用 `Comprehension` 节点、常量 `matches()` 预编译 RE2 兼容自动机。落后项：W1 稳态 1M 次已编译小规则求值仅 0.39×——Go 规划器把表达式编译为特化闭包树且默认零成本预算跟踪，Pion 为 AST 解释求值并对每次求值强制执行 `EvalLimits`（深度、成本、累计输出字节）。

### wasm

参考实现：Rust `wasmparser` / `wasm-encoder` / `wasmprinter` `0.221.3`（`--release --locked`）。`sh packages/wasm/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行于真实 395,839 B 编译器生成 `.wasm` 语料。详见 [`packages/wasm/README.md`](packages/wasm/README.md)。

| Workload | `pion` Median (Throughput) | Rust Median (Throughput) | `pion` Min / P95 (ms) | Rust Min / P95 (ms) | `pion` Peak RSS | Rust Peak RSS | `pion` vs Rust | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 Full Binary Decode + Instruction Traversal (20 × 395,839 B) | 127.484 ms (62.10 MB/s) | **31.710 ms (249.66 MB/s)** (`rust_wasmparser`) | 127.245 / 127.900 | 30.928 / 32.015 | 10.36 MiB | **2.66 MiB** | 0.25x | `6b66e630579352fa…` |
| W2 Full WebAssembly Spec Validation (20 × 395,839 B) | 105.034 ms (75.37 MB/s) | **29.676 ms (266.77 MB/s)** (`rust_wasmparser`) | 104.840 / 106.352 | 29.273 / 29.852 | **3.06 MiB** | 3.77 MiB | 0.28x | `287af374249e4709…` |
| W3 Decode → Re-encode + WAT Disassembly (5 × 395,839 B) | **86.426 ms (22.90 MB/s)** | 107.445 ms (18.42 MB/s) (`rust_wasmtools`) | 85.767 / 88.055 | 106.149 / 107.714 | 41.30 MiB | **20.50 MiB** | **1.24x** | `8963bf896344fc38…` |

红队：14 / 14 单测，`audit/` 零改动且 `audit` **63 / 63** 全绿（27 / 27 redteam + 36 / 36 control，7 P0 + 12 P1 + 8 P2 全部根治）；20,335 模块对 Rust `wasmparser` 与 Node v24 V8 三方差分 0 `ACCEPTS_INVALID` / 0 `REJECTS_VALID`，5,565 / 5,565 WASM2 合法 fuzz 模块 WAT 语义等价。领先项：W3 往返 + WAT 1.24×（`write_indent` 50 层封顶、整数 / 十六进制直写 `StringBuilder`），W2 单遍流式校验峰值 RSS 3.06 MiB 低于 Rust。落后项：W1 解码 0.25×（`decode_module` 物化完整 `Module` / `Array[Instr]` AST，而 `wasmparser` 零拷贝流式 `Operator`），W2 校验 0.28×。

### ical

参考实现：Rust [`rrule`](https://github.com/fmeringdal/rust-rrule) `0.14.0` + [`icalendar`](https://github.com/hoodie/icalendar-rs) `0.16.17`（`--release --locked`）。`sh packages/ical/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。详见 [`packages/ical/README.md`](packages/ical/README.md)。

| Workload | `pion` Median (Throughput / Latency) | Rust Median (Throughput / Latency) | `pion` Min / P95 (ms) | Rust Min / P95 (ms) | `pion` Peak RSS | Rust Peak RSS | `pion` vs Rust | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 4,000-VEVENT `.ics` Parse + Serialize Roundtrip (1.93 MB) | **47.27 ms (40.76 MB/s)** | 74.34 ms (25.92 MB/s) (`rust_icalendar`) | 45.59 / 49.21 | 70.98 / 78.51 | **15.73 MiB** | 51.06 MiB | **1.57x** | `e4e48bf0c572404c…` |
| W2 Complex `RRULE` Expansion (80 rules, 58,000 occs) | **14.72 ms (`253.85 ns/op`)** | 24.70 ms (`425.86 ns/op`) (`rust_rrule`) | 13.82 / 15.04 | 24.03 / 29.12 | **2.27 MiB** | 7.78 MiB | **1.68x** | `8a01a8a0a03b5cbc…` |
| W3 `RRuleSet` Window Query Batch (200 sets, 72,200 occs) | 26.04 ms (`130.21 µs/set`) | **24.18 ms (`120.90 µs/set`)** (`rust_rrule`) | 25.70 / 26.29 | 23.08 / 24.75 | **2.42 MiB** | 7.81 MiB | 0.93x | `f79e28a0fac65a54…` |

红队：23 / 23 单测（复用 `time` 262 / 262），`audit/` 零改动且 `audit` **38 / 38** 全绿（24 / 24 redteam + 14 / 14 control，2 P0 + 8 P1 + 9 P2 全部根治）；4,000 条规则三方差分（`python-dateutil` + Rust `rrule`）一致率 75.4% → 87.6%，剩余 54 处差异均为参考实现偏离 RFC，0 真实缺陷；DoS 断崖 `D1a` 4,107 MiB / 1.29 s → 2.8 MiB / 0.01 s、`VTIMEZONE` `SECONDLY` `offset_at` 15.4 s → 0.00 s。领先项：W1 单遍流式反折行 + 扁平 `Array[Property]`，W2 惰性 `(days × timeset)` 流式展开。落后项：W3 `RRuleSet` 窗口查询 0.93×（流式 `ZonedRuleStream` 与逐次时区解析开销），但 RSS 低 3.2×；W2 / W3 语料仅 UTC。

### ssh

参考实现：Go [`golang.org/x/crypto/ssh`](https://pkg.go.dev/golang.org/x/crypto/ssh) `v0.38.0`（`go1.27.3 darwin/arm64`）；Go 未导出的 `|1|` 哈希主机匹配、RFC 4253 分包与 `SSHSIG` 由 `bench/go/main.go` / `audit/diff/go/main.go` 中等价 Go 实现补齐。`sh packages/ssh/bench/run_bench.sh` 与 `sh packages/ssh/audit/run_audit.sh bench` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，6 项全部 stdout SHA-256 逐字节一致）运行。Go 峰值 RSS 含约 10–14 MiB 运行时基线。详见 [`packages/ssh/README.md`](packages/ssh/README.md)。

| Workload | `pion` Median (`ns/op`) | Go Median (`ns/op`) | `pion` Min / P95 (ms) | Go Min / P95 (ms) | `pion` Peak RSS | Go Peak RSS | `pion` vs Go | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 20,000 × `authorized_keys` parse + SHA-256 fingerprint | 88.459 ms (`4422.96`) | **41.307 ms (`2065.36`)** | 72.433 / 89.921 | 39.917 / 43.428 | **2.16 MiB** | 16.22 MiB | 0.47x | `8a48c5cbe0f0ef40…` |
| W2 5,000 × `known_hosts` (`\|1\|` HMAC-SHA1) + 1,000 × Cert Ed25519 CA verify | 214.219 ms (`35703.14`) | **72.530 ms (`12088.38`)** | 203.608 / 223.219 | 69.580 / 96.976 | **2.27 MiB** | 17.11 MiB | 0.34x | `201b5c12cfa6c460…` |
| W3 1,000 × `SSHSIG` Ed25519 verify + 50,000 × RFC 4253 packet roundtrip | 148.606 ms (`2913.84`) | **54.266 ms (`1064.04`)** | 145.698 / 160.819 | 51.365 / 59.989 | **2.09 MiB** | 14.66 MiB | 0.37x | `b09bb6eb1cb7a2df…` |
| `SSHSIG` RSA-2048 (`rsa-sha2-256`, 200×) | 93.666 ms (`468332.50`) | **22.696 ms (`113480.62`)** | 92.260 / 103.798 | 19.759 / 24.033 | **2.33 MiB** | 10.33 MiB | 0.24x | `6d403f5828734861…` |
| `SSHSIG` ECDSA P-256 (`sha512`, 500×) | 977.063 ms (`1954126.83`) | **40.443 ms (`80885.25`)** | 841.482 / 1255.210 | 35.611 / 44.862 | **2.38 MiB** | 11.61 MiB | 0.04x | `b8ac5346e99ad98e…` |
| `SSHSIG` Ed25519 (`sha512`, 500×) | 77.757 ms (`155514.17`) | **36.629 ms (`73258.42`)** | 72.249 / 79.627 | 35.430 / 38.689 | **2.25 MiB** | 10.33 MiB | 0.47x | `b8ac5346e99ad98e…` |

红队：19 / 19 单测（复用 `base64` + `crypto`），`audit/` 零改动且 `audit` **36 / 37**（16 / 16 control 全绿；2 P0 + 8 P1 + 11 P2 中仅保留 `p1_sshsig_verify_has_no_trust_anchor`：按已批准方案 `sshsig_verify` 保持 `ssh-keygen -Y check-novalidate` 语义，信任锚校验由 `sshsig_verify_with_key` / `sshsig_verify_allowed` 提供）。落后项：全部 6 项吞吐落后——Go `crypto/*` 使用 ARMv8 加密扩展与域运算汇编，`packages/crypto` 为纯标量可移植 Pion（ECDSA P-256 仅 0.04×，约慢 20–25×）。领先项：峰值 RSS 2.1–2.4 MiB vs Go 10.3–17.1 MiB；`known_hosts` 通配 `("a*" × n) + "b"` 在 `n = 20,000` 仍 0.03–0.05 s，而 Go `knownhosts`（`n = 11` 58.5 s）与 OpenSSH `ssh-keygen -F`（`n = 11` 17.0 s）指数回溯。

### http_client

#### `v0.1.0`：池化 HTTP/1.1 keep-alive 与 HTTP/2 多路复用调度（对 Rust `hyper`）

对照为 Rust `hyper 1.13.1` + `hyper-util 0.1.22`（legacy 池化 `Client`；HTTP/2 下即 `h2 0.4.21`）+ `tokio 1.54.2` 单线程运行时，`--release`（`lto = "thin"`、`codegen-units = 1`）。两边都是「客户端 + 进程内服务端」走内存：Pion 用 `http_client` 驱动基于 `http1` / `http2` 包的服务端，Rust 用 hyper 客户端对 hyper 服务端（`tokio::io::duplex`）；每个响应体为 `ok:<path>`（带 `content-type` 与 `content-length`），stdout 输出请求数、字节数与与完成顺序无关的摘要，两边逐字节一致。`h1`：单连接顺序 keep-alive 往返（并发 1，池化复用）；`h2`：单连接 100 并发流（服务端 `SETTINGS_MAX_CONCURRENT_STREAMS = 100`）。空闲 Linux x86_64 VM（12 vCPU `Intel Xeon @ 2.20GHz`，负载均值 < 2），`pionc` 自 `AFK-surf/pion@974cc451` 自举，`bench_compare.py` `--warmup 1 --rounds 9` 严格交替。脚本：`sh packages/http_client/bench/run_bench.sh`（`N=100000` 复测 ≥ 100 ms 口径）。

| Workload | `pion_http_client` | `rust_hyper` | Speedup | Peak RSS (Pion / Rust) |
| --- | ---: | ---: | ---: | ---: |
| H1 keep-alive 池化往返 10,000 次 | 39.237 ms (3,924 ns/op) | 65.144 ms (6,514 ns/op) | **1.66x** | 2.88 / 3.25 MiB |
| H1 keep-alive 池化往返 100,000 次 | 358.166 ms (3,582 ns/op) | 622.903 ms (6,229 ns/op) | **1.74x** | 4.88 / 3.38 MiB |
| H2 100 并发流多路复用 10,000 次 | 63.480 ms (6,348 ns/op) | 114.429 ms (11,443 ns/op) | **1.80x** | 2.88 / 4.50 MiB |
| H2 100 并发流多路复用 100,000 次 | 593.741 ms (5,937 ns/op) | 1111.408 ms (11,114 ns/op) | **1.87x** | 3.00 / 4.50 MiB |

如实说明：10,000 次两项 Pion 运行不足 100 ms，按任务要求列出，另以 100,000 次复测（倍率一致）。两边都包含服务端的工作与各自的调度：Rust 一侧的时间里有 tokio 任务唤醒与 `duplex` 管道，Pion 一侧的驱动循环是同步直调；这是 Rust 应用里 `reqwest` / `hyper` 实际承担的开销，也是本包作为 Sans-IO 状态机省掉的部分，不代表纯协议编解码的倍率（编解码对比见 `http1` / `http2` 段）。H1 100,000 次 Pion 峰值 RSS 高于 hyper（4.88 vs 3.38 MiB），其余三项低于 hyper；Pion 的 RSS 在 10,000 → 300,000 次之间保持平稳（无随请求数增长的状态）。

#### H1 keep-alive pooled round trips (10,000 sequential requests, one connection)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | vs `rust_hyper` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_http_client` | 39.237 | 38.630 | 41.471 | 3923.7 | 2.88 MiB | **1.66x** |
| `rust_hyper` | 65.144 | 64.568 | 65.476 | 6514.4 | 3.25 MiB | 1.00x (baseline) |

_stdout SHA-256 identical across implementations and rounds: `483530756656142161a5adbd85964ebf6cbd3fb010feb422ad2687b293a82ab0`._

#### H1 keep-alive pooled round trips (100,000)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | vs `rust_hyper` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_http_client` | 358.166 | 357.500 | 361.597 | 3581.7 | 4.88 MiB | **1.74x** |
| `rust_hyper` | 622.903 | 611.981 | 627.205 | 6229.0 | 3.38 MiB | 1.00x (baseline) |

_stdout SHA-256 identical across implementations and rounds: `aa1b969873c5e702a1031e4d0df2f0a35ef4dbcc702100362a887a464e4414cb`._

#### H2 multiplexed dispatch (10,000 requests, 100 concurrent streams, one connection)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | vs `rust_hyper` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_http_client` | 63.480 | 62.760 | 64.789 | 6348.0 | 2.88 MiB | **1.80x** |
| `rust_hyper` | 114.429 | 113.415 | 116.101 | 11442.9 | 4.50 MiB | 1.00x (baseline) |

_stdout SHA-256 identical across implementations and rounds: `017bf671187a27d7008d1ff1c1634860007b47a384e12d8f51f1dc3004a226b5`._

#### H2 multiplexed dispatch (100,000)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | vs `rust_hyper` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_http_client` | 593.741 | 591.028 | 596.192 | 5937.4 | 3.00 MiB | **1.87x** |
| `rust_hyper` | 1111.408 | 1103.190 | 1126.404 | 11114.1 | 4.50 MiB | 1.00x (baseline) |

_stdout SHA-256 identical across implementations and rounds: `e9c13555f858d15bb032e6ea4a169824f8295bf3bb302573de39485b1a1f6b31`._

### http_cache

参考实现：纯 Rust [`http-cache-semantics`](https://crates.io/crates/http-cache-semantics) `3.0.0`（`--release`），在计时循环外预构建 `http::Request` / `http::Response` 对象以保持严格对等口径。`sh packages/http_cache/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替）运行于 12 组真实 YouTube / Twitter(X) / Cloudflare CDN / GitHub API 场景（`3,912 B × 5,000 = 60,000` 次策略 + `Vary` + 条件重验证 + 304 合并评估），双方完整规范决策摘要经 SHA-256 逐字节一致校验（`381d374237a9503d7bf37d00fce5073ac74741213a17cefb98a1264cc44f229e`）。详见 [`packages/http_cache/README.md`](packages/http_cache/README.md)。

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `http-cache-semantics 3.0.0` prebuilt) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` (`--release`) | **65.263** | 63.918 | 70.426 | **299.71** | **1,087.72** | **2.05 MiB** | **1.14x** |
| `rust_http_cache_semantics_prebuilt` (`3.0.0`, `--release`) | 74.413 | 71.017 | 78.214 | 262.86 | 1,240.22 | 2.50 MiB | 1.00x (baseline) |

红队：12 / 12 单测，`audit/` 零改动且 `audit unit` **30 / 30** 全绿（10 / 10 control + 20 / 20 redteam，全部 1 P0 + 6 P1 + 9 P2 根治：P0-1 `private="field"`/`no-cache="field"` 防跨用户 `Set-Cookie` 泄露、P1-2 禁 206 投毒、P1-3/4/5 304 严检、P1-6 Vary 哈希索引消 CPU DoS、P1-7 `max_total_bytes` 全额计入头字节）。领先项：严格对等预构建口径下快于 Rust `http-cache-semantics 3.0.0` **1.14×**，且峰值 RSS 更低（2.05 vs 2.50 MiB）。

### git

参考实现：Rust [`gix`](https://github.com/GitoxideLabs/gitoxide)（`gix-object 0.46` + `gix-pack 0.56` + `gix-index 0.37` + `gix-packetline 0.18`，`--release --locked`）。`sh packages/git/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行；W1 的 `gix-pack` 基线为公平单遍解码循环（每条目仅 inflate 一次）。详见 [`packages/git/README.md`](packages/git/README.md)。

| Workload | `pion` Median (Throughput) | `rust_gix` Median (Throughput) | `pion` Peak RSS | `rust_gix` Peak RSS | `pion` vs `rust_gix` | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| W1 Synthetic Packfile v2 Full Unpack + `OFS_DELTA` Resolve + SHA-1 (× 5, 159.9 KB) | 39.470 ms (4.05 MB/s) | **17.805 ms (8.98 MB/s)** | 4.36 MiB | **4.20 MiB** | 0.45x | `6375ce4b19dad182…` |
| W1 (real pack) `pion-packages` own `.git` Packfile v2 (6.1 MB × 1) | 221.075 ms (27.81 MB/s) | **110.195 ms (55.79 MB/s)** | 48.50 MiB | **23.70 MiB** | 0.50x | `fade04aed0186d6f…` |
| W2 Large Tree (200 × 150) + 2,000 Commit Parse & Re-encode (× 3, 5.35 MB) | 37.943 ms (141.13 MB/s) | **20.510 ms (261.09 MB/s)** | 5.66 MiB | **4.00 MiB** | 0.54x | `cf3f4606e657d786…` |
| W3 `.git/index` v2 + v4 (2,000 files each) + 10,000 `pkt-line` Decode (× 5, 4.71 MB) | 17.577 ms (268.08 MB/s) | **7.895 ms (596.83 MB/s)** | 5.25 MiB | **3.36 MiB** | 0.45x | `c3065f79872ee914…` |

红队：26 / 26 单测（复用 `flate` + `crypto` + `diff`），`audit/` 零改动且 `audit` **40 / 40** 全绿（31 / 31 redteam + 9 / 9 control）；`run_audit.sh --quick` 4 模 **2,038 / 2,038** 记录一致，0 diff / 0 crash / 0 trap。落后项：全部 4 项吞吐落后 `gix`（0.45–0.54×）——纯 Pion `zlib_inflate_at` + 标量 `crypto::Sha1` 对 `miniz_oxide` + `sha1_smol` + `memmap2`；W2 / W3 每条目分配独立 `String` / `Bytes`，而 `gix` 借用 `&[u8]` 零拷贝；`PackReader::open` 物化已解析对象，真实 6.1 MB 包峰值 RSS 48.50 vs 23.70 MiB。W2 经零分配 tree 比较器与已排序快路径从 70.4 ms 提速至 37.9 ms（1.86×）。

### jq

参考实现：Go [`github.com/itchyny/gojq`](https://github.com/itchyny/gojq) `v0.12.17`。`sh packages/jq/bench/run_bench.sh` 与 `sh packages/jq/audit/bench/run_blindspots.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。详见 [`packages/jq/README.md`](packages/jq/README.md)。

| Workload | `pion` Median (ms) | `gojq` Median (ms) | `pion` Peak RSS | `gojq` Peak RSS | `pion` vs `gojq` | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| W1 10k K8s / API events aggregation (`select` + `group_by` + `map` + `sort_by`, × 5) | 89.242 | **50.694** | **23.75 MiB** | 24.02 MiB | 0.57x | `a8fb7ca11b5f520f…` |
| W2 Deep nested tree extract + `\|=` path rewrite (× 10) | **18.116** | 29.080 | **5.41 MiB** | 13.22 MiB | **1.61x** | `0e0ecf194f9eb7e3…` |
| W3 End-to-end Compile + Eval (1,000 queries) | **34.467** | 42.824 | **4.47 MiB** | 14.03 MiB | **1.24x** | `0856973c670c20d5…` |
| B0 Startup floor (`.` on `null`) | **9.317** | 9.755 | **3.48 MiB** | 6.52 MiB | **1.05x** | `ba20c457b9f476ed…` |
| B1 Wide array `\|=` (`[range(20000)]`) | **13.549** | 19.845 | **5.91 MiB** | 12.38 MiB | **1.46x** | `67a670ba038aa058…` |
| B2 Wide array `=` (`[range(20000)]`) | **10.711** | 16.166 | **5.08 MiB** | 11.84 MiB | **1.51x** | `0eb4bfffcb8d8eae…` |
| B3 5k-key object `.[] \|= . + 1` | **14.376** | 16.383 | **9.41 MiB** | 11.98 MiB | **1.14x** | `2a558e4d2c486388…` |
| B4 `to_entries \| from_entries` on 20k keys | **23.102** | 26.431 | **18.45 MiB** | 19.45 MiB | **1.14x** | `0eb4bfffcb8d8eae…` |
| B5 `"a" * 50000 \| indices("aa")` | **11.682** | 14.565 | **6.41 MiB** | 14.73 MiB | **1.25x** | `2c10fe1df8ae7a2d…` |
| B6 2k `has` lookups on a 20k-key object | 18.959 | **17.511** | **10.92 MiB** | 12.11 MiB | 0.92x | `a0fd9d82673f5825…` |
| B7 `"ab" * 50000 \| gsub("a"; "x")` | **11.063** | 5171.332 | **10.22 MiB** | 2623.95 MiB | **467.46x** | `2898ea78580f87fc…` |

红队：39 / 39 单测（依赖树合计 377 / 377，复用 `json5` + `regex` + `base64` + `url`），`audit/` 零改动且 `audit` **35 / 35** 全绿（28 / 28 redteam + 7 / 7 control）；9,021 例 4 模差分 0 模式不一致 / 0 崩溃 / 0 trap，三方精确一致 8,551 / 9,021（94.8%）；69 例 DoS / 深嵌套探针在 Native + 4 模 Wasm32 下 0 SIGABRT / 0 OOM / 0 超时。领先项：W2 / W3 与 B0–B5 / B7（单遍结构化 `\|=` / `=`、惰性 `ObjHashIndex`、KMP `indices`、跨调用正则缓存），峰值 RSS 低 1.0–3.1×。落后项：W1 0.57×（5 MB 输入跨 `json5::Json5Value` ↔ `JqVal` 桥接与 `group_by` / `sort_by` 中间物化）、B6 0.92×。

`v0.1.4`（`run_json` + 编译期根路径投影）：15 万行 NDJSON（21.2 MB）每进程编译一次、逐行求值，`Linux x86_64` 独占空闲 VM（Intel Xeon 2.20 GHz），`--release --strip`，1 预热 + 7 轮轮转，每次 stdout 与 Python oracle 逐字节一致；CPU 中位数（user + sys）。`run` = `v0.1.3` 的 `parse_json` → `run` → `to_json`；参考行为 Blood `bjq 0.1.1` 发行二进制（闭源，仅作外部对照，未进 `bench/`）。

| Query | `bjq 0.1.1` | `v0.1.3` `run` | `v0.1.4` `run_json` 无投影 | `v0.1.4` `run_json` | `run_json` vs `run` | vs `bjq` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `.user.id` | **90.0 ms** | 901.9 ms | 657.5 ms | 311.0 ms | −65.5% | 0.29x |
| `select(.status >= 400) \| {id: .user.id, path, ms}` | **102.7 ms** | 1035.6 ms | 726.2 ms | 467.7 ms | −54.8% | 0.22x |
| `.ms + 1` | **247.3 ms** | 921.4 ms | 682.7 ms | 300.0 ms | −67.4% | 0.82x |
| `select(.status == 503) \| .user.id` | **90.0 ms** | 945.4 ms | 673.3 ms | 354.0 ms | −62.6% | 0.25x |

峰值 RSS Pion **2.50–2.62 MiB** / `bjq` 3.75–4.00 MiB；可执行文件 888 KB（GNU ld，`v0.1.3` 驱动 876 KB，`bjq` 2.4 MB）。`.id + 1` 对 `9007199254740993`：Pion 输出 `9007199254740994`，`bjq` 输出 `9007199254740992`。`pionc bench --compare`（每迭代 2,000 行）−55.8% ~ −69.5%，`managed_alloc_bytes` −71% ~ −80%。正确性：50 / 50 单测、`audit` 35 / 35、`wasm_smoke` 4 模一致；`v0.1.3` 与 `v0.1.4` 的 `eval_json_with_limits` 在 147,000 组（查询 × 输入 × `max_depth` × `max_steps`）与红队语料 9,021 例上逐字节一致。仍落后项：四个查询全部落后 `bjq`（0.22–0.82x），剩余开销为每行 `String` 与剪枝对象分配及求值器装箱。

`v0.1.5`（SIMD + 8 字节 SWAR 字符串扫描 + 零拷贝 `run_json_bytes*` / `run_json_bytes_into*` + 编译期 `DirectPlan` 直通计划）：15 万行 NDJSON（24 MB，含嵌套 `user` 对象、转义与非 ASCII 字符串），`Linux x86_64`，`--release`，1 预热 + 7 轮轮转，三路输出 SHA-256 逐字节一致；CPU 中位数（user + sys）：

| Query | `v0.1.4` `run_json` | `v0.1.5` `run_json` | `v0.1.5` `run_json_bytes_into` | `bytes_into` vs `v0.1.4` |
| --- | ---: | ---: | ---: | ---: |
| `.user.id` | 122.2 ms | **76.8 ms** (1.59x, −37.2%) | **55.2 ms** | **2.21x** (−54.8%) |
| `select(.status >= 400) \| {id: .id, path: .path}` | 135.0 ms | **82.8 ms** (1.63x, −38.7%) | **70.4 ms** | **1.92x** (−47.9%) |
| `select(.status >= 400) \| {id: .user.id, path, ms}` | 158.0 ms | **97.8 ms** (1.62x, −38.1%) | **71.6 ms** | **2.20x** (−54.6%) |
| `.ms + 1` | 109.3 ms | **70.9 ms** (1.54x, −35.1%) | **46.2 ms** | **2.37x** (−57.7%) |
| `.rare` | 84.6 ms | **70.1 ms** (1.21x, −17.2%) | **45.7 ms** | **1.85x** (−46.0%) |
| `select(.status == 503) \| .user.id` | 144.1 ms | **76.6 ms** (1.88x, −46.8%) | **50.1 ms** | **2.87x** (−65.2%) |

`--profile=all`（`.user.id`，15 万行）：托管堆分配由 `v0.1.4` 的 **3,600,082 次（208.97 MB）** 降至 `v0.1.5` `run_json` 的 **900,087 次（74.57 MB，−75.0%）** 与 `run_json_bytes_into` 的 **87 次（1.05 MB，−99.998%，每行 0 堆分配）**；RC `dec` 由 **8,850,130 次** 降至 **142 次（−99.998%）**。大整数精确性：`.id + 1` 对 `9007199254740993` 保持 `9007199254740994`。正确性：58 / 58 单测（Debug / Release / Wasm32）全绿，8,517 例语料三路对拍 0 差异，`wasm_smoke` 4 模一致。

### qrcode

参考实现：Rust [`qrcode`](https://crates.io/crates/qrcode) `0.14.1`（基线），另列 Nayuki [`qrcodegen`](https://github.com/nayuki/QR-Code-generator) `1.8.0` 与 [`fast_qr`](https://crates.io/crates/fast_qr) `0.14.0`（均 `--release --locked`）。`sh packages/qrcode/audit/run_audit.sh bench` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，全部实现与轮次 stdout SHA-256 逐字节一致）运行。详见 [`packages/qrcode/README.md`](packages/qrcode/README.md)。

| Workload | `pion` Median (ms) | `qrcode 0.14.1` | `qrcodegen 1.8.0` | `fast_qr 0.14.0` | `pion` Peak RSS | Ref Peak RSS (`qrcode` / `qrcodegen` / `fast_qr`) | `pion` vs `qrcode 0.14.1` | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 Batch URL / 2FA OTP URI Encode (10,000 ops, v2–v6 M/Q) | 1115.197 | 5382.242 | 1171.980 | **511.794** | **1.89 MiB** | 2.48 / 2.42 / 2.17 MiB | **4.83x** | `a58f60af0df01ae7…`（四实现 `audit/oracle`；双实现 `bench/` W1 `ef441039…`、W3 `ff4e4671…`） |
| W2 Large Multi-Version Binary Encode (300 ops, v10–v40 + RS) | 772.248 | 2987.593 | 712.249 | **216.022** | **2.16 MiB** | 3.14 / 2.94 / 2.30 MiB | **3.87x** | `0de3a5ce50d6c474…` |
| Real-World Mixed-Case Payloads (10,000 ops, DP optimizer) | **1098.078** | 8118.516 | — | — | **1.92 MiB** | 2.64 MiB / — / — | **7.39x** | `bebae88dbe9b0261…` |

红队：17 / 17 单测，`audit/` 零改动且 `audit` **21 / 21** 全绿（13 / 13 redteam + 8 / 8 control）；对 `qrcodegen 1.8.0` 1,280 / 1,280 固定掩码符号逐像素一致、160 / 160 自动掩码精确一致，12,000 串 DP 分段 0 次次优，与 `rqrr 0.11.0` 交叉解码 2,689 / 2,689 + 771 / 771（镜像），4,688 次注错 0 静默误纠。领先项：全部负载快于 `qrcode 0.14.1`（3.87–7.39×），W1 略快于 `qrcodegen`（1.05×），四实现中峰值 RSS 最低；混合负载因精确 O(n) DP 分段选出更小版本（`qrcodegen` / `fast_qr` 无混合模式优化，无法通过 SHA-256 门禁故未列）。落后项：`fast_qr` 在 W1 / W2 分别快 2.18× / 3.57×，`qrcodegen` 在 W2 快约 8%。

### mqtt

参考实现：Rust [`rumqttc`](https://crates.io/crates/rumqttc) `0.25.1`（`--release --locked`，基线）与 Go [`github.com/eclipse/paho.golang/packets`](https://github.com/eclipse/paho.golang) `v0.23.0`（`go.sum` 锁定）。`sh packages/mqtt/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。`rumqttc` 不支持 MQTT 5.0 `AUTH`（`InvalidPacketType(15)`），故 W2 只测 14 种共有报文，W2b 全 15 种报文对照 Go；W3 `TopicTrie` 为同一层级索引 Trie 算法的跨语言对照（`rumqttc` 无路由器、`paho` `StandardRouter` 为线性扫描）。详见 [`packages/mqtt/README.md`](packages/mqtt/README.md)。

| Workload | `pion` Median (`ns/op`) | Reference Median (`ns/op`) | `pion` Min / P95 (ms) | `pion` Peak RSS | Ref Peak RSS | `pion` vs Ref | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 200,000 × MQTT 5.0 `PUBLISH` Encode + Stream Decode | 334.738 ms (`1673.69`) | **99.373 ms (`496.86`)** (`rust_rumqttc`)；Go 731.590 ms (`3657.95`) | 329.079 / 346.464 | **2.09 MiB** | 5.67 MiB（Go 18.39 MiB） | 0.30x（vs Go **2.19x**） | `938ea9a3ff656f3c…` |
| W2 500,000 × Mixed 3.1.1 + 5.0 Stream Decode (137 B chunks) | 101.253 ms (`202.51`) | **44.190 ms (`88.38`)** (`rust_rumqttc`) | 96.911 / 125.585 | **2.16 MiB** | 5.72 MiB | 0.44x | `43806b6c796e18ec…` |
| W2b 500,000 × MQTT 5.0 All 15 Packets (incl. `AUTH`) Stream Decode | **140.293 ms (`280.59`)** | 402.232 ms (`804.46`) (`go_paho`) | 133.876 / 150.471 | **2.14 MiB** | 18.28 MiB | **2.87x** | `24dd6070f01db72f…` |
| W3 `TopicTrie` 10,000 Wildcard Subs × 100,000 Publishes | 238.851 ms (`2388.52`) | **151.683 ms (`1516.83`)** (`rust_trie_foldhash`)；SipHash 294.326 ms、FNV 169.125 ms、Go 355.923 ms | 224.283 / 265.019 | **3.83 MiB** | 6.39 MiB（Go 13.12 MiB） | 0.64x（vs SipHash **1.23x**、vs Go **1.49x**） | `b7e0b1e8964642f6…` |

红队：22 / 22 单测，`audit/` 零改动且 `audit` **37 / 37** 全绿（25 / 25 redteam + 12 / 12 control）。领先项：编解码对 Go `paho` 快 2.19×（W1）/ 2.87×（W2b），内存低约 8.5–9×；`TopicTrie` 快于 Go（1.49×）与 Rust `std` SipHash（1.23×）且 RSS 最低。落后项：Rust `rumqttc` 原始编解码快 2.3–3.4×（W1 0.30×、W2 0.44×，零拷贝 `bytes::Bytes` 切片且校验更少，Pion 强制完整 OASIS UTF-8 / 属性 / 原因码合规）；W3 对同为种子化快速哈希的 Rust `foldhash` 慢 1.57×（0.64×）。

### bson

参考实现：Rust [`bson`](https://crates.io/crates/bson) `2.15.0`（`--release --locked`）。`sh packages/bson/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。公平口径：W1 的 `rust_ref` 严格按引用遍历 `Document`（无 `doc.clone()`），并另列零拷贝 `RawDocument` 遍历 `rust_raw`（快于 Pion 1.92×，如实列出）；W3 中 Rust 公开 ExtJSON API 经 `serde_json::Value` 且消费输入（每文档需 `doc.clone()`）。详见 [`packages/bson/README.md`](packages/bson/README.md)。

#### W1: BSON Decode (50,000 composite documents, 12,012,500 B)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_ref`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` (`--release`, owned `BsonDocument` + walk) | 59.839 | 57.878 | 67.074 | 200.75 | 1196.77 | 2.83 MiB | **1.67x** |
| `rust_ref` (`bson 2.15.0`, `Document::from_reader` + walk by ref) | 99.650 | 97.915 | 110.859 | 120.55 | 1993.01 | 2.84 MiB | 1.00x (baseline) |
| `rust_raw` (`bson 2.15.0`, `RawDocument::from_bytes` zero-copy walk) | **31.190** | 30.627 | 32.818 | 385.14 | 623.80 | 2.50 MiB | **3.19x** (`rust_raw` is **1.92x** faster than Pion) |

- Verified stdout SHA-256: `5aaa2cd2a70a7fd150fdbe14ebfe1ef0c98b0a5c6cc23cd95f70595cae079a09`
- Note: `rust_ref` walks `Document` strictly by reference (no `doc.clone()`). For read-only traversal without materializing an owned DOM, Rust's zero-copy `RawDocument` API (`rust_raw`) validates every element on the fly and is ~1.92x faster than Pion's owned-tree decode.

#### W2: BSON Encode (50,000 composite documents, 12,012,500 B)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_bson`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` (`--release`) | 44.761 | 44.409 | 45.382 | 268.37 | 895.23 | 4.45 MiB | **1.05x** |
| `rust_bson` (`2.15.0`, `--release --locked`) | 47.095 | 46.181 | 48.115 | 255.07 | 941.90 | 5.72 MiB | 1.00x (baseline) |

- Verified stdout SHA-256: `fb667c1dcaef24a105c6ba39aa0d733c65a33f7b9327d7877b94392fb11a7d7f`

#### W3: BSON ↔ Extended JSON v2 Canonical + Relaxed Roundtrip (20,000 docs, 4,805,000 B)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_bson`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` (`--release`) | 175.664 | 173.493 | 189.812 | 27.35 | 8783.22 | 4.73 MiB | **1.40x** |
| `rust_bson` (`2.15.0`, `--release --locked`) | 245.903 | 243.389 | 253.249 | 19.54 | 12295.13 | 5.98 MiB | 1.00x (baseline) |

- Verified stdout SHA-256: `f3a6ca6a2132d4c515a511e57fcfc1b1c126809eb78834e70af071b89ad9d016`
- Note: Rust `bson`'s public Extended JSON API goes through `serde_json::Value` (with `preserve_order` / `IndexMap`), and `into_*_extjson(self)` consumes its input (requiring a `doc.clone()` per document). Pion serializes/parses directly between `BsonDocument` and JSON text.

### resp

参考实现：Rust [`redis-protocol`](https://crates.io/crates/redis-protocol) `6.0.0`（`--release`，锁定 `Cargo.lock`）。`sh packages/resp/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。公平口径：Rust 侧使用惯用零拷贝 `decode_bytes_mut`（红队修复中去掉了 `buf.clone().freeze()`），W3 双方都解析 `MOVED` 与 `ASK` 并物化 owned `host`。详见 [`packages/resp/README.md`](packages/resp/README.md)。

#### W1: 200,000 Mixed RESP3 Responses Streaming Decode (137B chunks)

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` | Input: `5,731,182 B` | Ops: `200,000` | Stdout SHA-256: `b0e9a02f61dab29da01cc60bc45f762ab23d89118c6a46803b38bedc5d2989f9`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_redis_protocol`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` (`--release`) | 53.333 | 53.107 | 53.644 | 107.46 | 266.66 | 12.67 MiB | 0.94x |
| `rust_redis_protocol` (`6.0.0`, `--release`) | **50.346** | **49.699** | **50.428** | **113.84** | **251.73** | **7.55 MiB** | **1.00x (baseline)** |

#### W2: 500,000 Pipelined Commands Encode + Decode Roundtrip (`SET`/`GET`/`HSET`/`MGET`)

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` | Ops: `500,000` | Stdout SHA-256: `378354e9ec08373e4055fba30435922b5f828c3dee13f0d6a793834c941816c0`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_redis_protocol`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` (`--release`) | 278.751 | 278.111 | 298.877 | 557.50 | 2.80 MiB | 0.75x |
| `rust_redis_protocol` (`6.0.0`, `--release`) | **207.744** | **206.120** | **214.488** | **415.49** | **2.31 MiB** | **1.00x (baseline)** |

#### W3: 2,000,000 Cluster `key_slot` (`{hash_tag}`) + 500,000 `MOVED`/`ASK` Redirect Parse

Platform: `Darwin arm64` | Warmup: `1` | Rounds: `5` | Ops: `2,000,000` | Stdout SHA-256: `dcb9d7eab4bae30aa394d5aab73c52a40d4545a0665a28eca07c9b94285ebf00`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_redis_protocol`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` (`--release`) | 48.325 | 47.142 | 48.850 | 24.16 | **1.73 MiB** | 0.67x |
| `rust_redis_protocol` (`6.0.0`, `--release`) | **32.137** | **31.968** | **32.798** | **16.07** | 1.94 MiB | **1.00x (baseline)** |

> **Honest Performance Analysis**:
> - **W1 (0.94x vs Rust `redis-protocol` zero-copy `decode_bytes_mut`)**: After fixing the Rust harness to use idiomatic zero-copy `decode_bytes_mut` (eliminating `buf.clone().freeze()`) and upgrading Pion's `StreamDecoder` to an O(n) incremental state machine, Pion reaches near parity with Rust (`53.3 ms` vs `50.3 ms`, `107.5 MB/s` vs `113.8 MB/s`).
> - **W2 (0.75x)**: `redis-protocol` uses zero-copy `bytes::Bytes` reference-counted sub-slicing during batch decode, whereas Pion allocates owned `Bytes` slices per `BulkString`.
> - **W3 (0.67x, improved from 0.31x)**: Both sides now parse `MOVED` and `ASK` and materialize an owned `host` string; Pion's single-pass `key_slot` and zero-`to_bytes()` `parse_cluster_redirect` cut median runtime from `109.9 ms` to `48.3 ms` (`2.27x` faster), with the remaining gap due to bounds-checked CRC16 table lookups vs Rust's `crc16` crate.

### hcl

参考实现：Go [`github.com/hashicorp/hcl/v2`](https://github.com/hashicorp/hcl) `v2.23.0`（`hclsyntax` / `hclwrite` / `cty`）。`sh packages/hcl/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行；W3 `format_hcl` 输出与 `hclwrite.Format` 逐字节一致。详见 [`packages/hcl/README.md`](packages/hcl/README.md)。

#### W1: Large Terraform Infra Config (`1,111` top-level / `2,111` total blocks) Parse + AST Walk (`15x`)

10 `variable` blocks, 1 `locals` block, 1,000 `resource "aws_instance"` blocks (each with tags, `<<-EOF` heredoc with template interpolation, and nested `root_block_device` block), and 100 `module` blocks.
SHA-256: `e436af329e7f4df18a33834d963893262b40bfbdefe75b17231a2a508bb06e5f`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `go_hcl`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 590.412 | 556.260 | 636.540 | 39360769.47 | 24.05 MiB | 0.71x |
| `go_hcl` | 420.075 | 402.781 | 431.032 | 28004966.67 | 59.62 MiB | 1.00x (baseline) |

#### W2: Batch Parse + `EvalContext` Full Expressions / `for` / Templates / Built-ins (`1,000x`)

End-to-end parse + `EvalContext` evaluation of templates (`${...}`, `%{for}`, `%{if}`, `~`), `for` tuple & object (`...` grouping) comprehensions, full splat `[*]`, ternary with type unification, arbitrary-precision `BigDec` arithmetic (with exact small-integer fast path), and built-ins (`lower`, `upper`, `join`, `concat`, `merge`, `length`, `min`, `max`), serialized via streaming budgeted canonical JSON.
SHA-256: `93ab6ab3ed8ffd56375ac5bbd2ac59a08af2db8f8e0bfbda4ae50e6034cc2b8b`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `go_hcl`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 42.036 | 41.320 | 42.280 | 42036.46 | 3.00 MiB | **3.08x** |
| `go_hcl` | 129.594 | 126.871 | 131.298 | 129593.58 | 15.12 MiB | 1.00x (baseline) |

#### W3: Batch Canonical Formatting `format_hcl` vs `hclwrite.Format` (`3,000x`)

Realistic Terraform configuration featuring multi-line `tags = { ... }` attribute blocks (breaking `=` alignment groups), multi-line lists, aligned trailing `#`/`//` comments, nested `versioning`/`lifecycle` blocks, `locals` with `for` comprehension, blank lines, and heredoc preservation — verified byte-for-byte identical to `hclwrite.Format`.
SHA-256: `7a4ec307b3a987955ac58fb6a748b43c0242950e35c5a4b48480c14a7de98224`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `go_hcl`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 123.722 | 122.713 | 126.061 | 41240.79 | 2.56 MiB | **1.37x** |
| `go_hcl` | 169.535 | 165.330 | 172.597 | 56511.75 | 18.41 MiB | 1.00x (baseline) |

#### Objective Performance & Tradeoff Notes

- **Expression & Template Evaluation (W2, 3.08x faster, 5.0x lower RSS)**: `packages/hcl` evaluates a flat `Array[ExprNode]` arena directly over `HclValue`, combining an exact small-integer fast path with pure-Pion arbitrary-precision `BigDec` arithmetic and a streaming `max_output_bytes`-budgeted JSON encoder, avoiding `go-cty`'s reflection/type-descriptor boxing while preserving `go-cty` precision and safety budgets.
- **Canonical Formatting (W3, 1.37x faster, 7.2x lower RSS)**: Even with a full syntax validation pass (`parse_file_impl`) and full multi-line value group breaking + trailing comment alignment, `format_hcl` outperforms `hclwrite.Format` on realistic Terraform configurations with 7.2x lower peak RSS.
- **Large Config Parsing (W1, 0.71x speed, 2.5x lower RSS)**: After upgrading `ExprNode::LitNumber` to carry full `HclValue` (supporting exact `BigDec` literals) and adding full bracket-newline tracking, single-pass parsing on 2,111-block files is currently ~0.71x of Go's `hclsyntax.ParseConfig` while maintaining 2.5x lower peak RSS (24.05 MiB vs 59.62 MiB).
- **Safety & Cross-Runtime Guarantees**: All recursion paths clamp `max_depth` to a stack-safe ceiling (`160`) to prevent native stack overflow (`SIGSEGV`) and Wasm32 `RangeError`; all number-to-integer conversions are range-checked to avoid Wasm32 `f64→i32/i64` traps; `max_output_bytes` bounds templates, `join`, `format`, `jsonencode`, and `eval_body_to_json` incrementally.

### email

#### v0.1.5 W1 MIME tree

Linux x86-64, shared Ryzen 7 PRO 8845HS, Pion `1c9c44f7` and Rust 1.100.1 release. Each comparison used the standard drivers and `scripts/bench_compare.py` under `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 2`, one warmup and 101 measured pairs alternating the starting implementation. Times are median/min/p95. Ratios divide reference time by Pion time. For paired log ratios x, GM = exp(mean(x)) and the one-sided 95% lower bound LB95 = exp(mean(x) − t₀.₉₅,₁₀₀ × sd(x)/√101). Each row uses its own paired run.

| Reference | Reference ms | Pion ms | ns/op (ref / Pion) | Peak MiB (ref / Pion) | Median ratio | Paired GM | LB95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Pion 0.1.4 at `ac5b45f5` | 33.086/27.119/44.174 | 28.615/25.080/39.402 | 6617.23 / 5722.91 | 4.00 / 3.99 | 1.156× | 1.114× | 1.093× |
| Rust `mail-parser` 0.9.4 | 45.108/28.371/49.292 | 37.401/24.979/40.164 | 9021.53 / 7480.24 | 2.77 / 2.65 | 1.206× | 1.188× | 1.169× |

Stdout SHA-256 `38ce7a358e162dc3d24eac354cec116c69bb18e9285ee0bf01e87773ce8a59d4` matched every invocation.

The W1 median fell 13.5% from 0.1.4. The header scanner records the first case-insensitive occurrence of each MIME field as it appends headers and passes the same work item to the iterative tree parser. Adjacent byte slices and string conversions compile into a single copy. Folded headers and encoded words write literal ranges directly. A separate allocation profile over 5,000 messages recorded 480,295 → 340,295 managed allocations (−29.1%) and 39.575 → 33.655 MB (−15.0%). W2 and W3 below are historical measurements.

#### v0.1.4

Run `sh packages/email/bench/run_bench.sh`. W1 parses 250 distinct messages 20 times, hashes the decoded subject, both bodies and attachments, and compares with Rust `mail-parser 0.9.4`. W2 compares 100,000 address and date operations with Go `net/mail`. W3 compares 2,000 build, sign and verify cycles with Go `go-msgauth 0.7.0`.

Linux x86_64, Ryzen 7 PRO 8845HS, one pinned CPU on a shared host. Pion `1c9c44f7` release, Go 1.27.5 and Rust 1.100.0 release with locked dependencies. The comparison adds the previous release built from `cf08fcbb` to the standard drivers and rotates the order using `scripts/bench_compare.py` with one warmup and 25 measured rounds (61 for W1). Speeds are reference median divided by Pion median. All rounds use identical stdout. W1 varies with host load. The separate 21-round two-way run recorded 35.902 ms for Pion and 33.961 ms for Rust (0.946×). The 61-round comparison below also includes the previous Pion release. These runs do not establish a consistent W1 lead.

| Workload | Previous ms | Current ms | Time change | Reference | Reference ms | Previous speed | Current speed |
| --- | ---: | ---: | ---: | --- | ---: | ---: | ---: |
| W1 MIME tree | 64.916 | 48.138 | -25.8% | `rust_mail_parser` | 54.702 | 0.843× | 1.136× |
| W2 Addresses and dates | 124.318 | 124.593 | +0.2% | `go_net_mail` | 736.072 | 5.921× | 5.908× |
| W3 DKIM | 903.213 | 864.691 | -4.3% | `go_msgauth` | 284.342 | 0.315× | 0.329× |

| Workload | Implementation | Median ms | Min ms | p95 ms | Throughput | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| W1 MIME tree | `previous` | 64.916 | 51.907 | 112.118 | 97.75 MB/s | 2.61 |
| W1 MIME tree | `pion` | 48.138 | 40.382 | 92.591 | 131.82 MB/s | 2.64 |
| W1 MIME tree | `rust_mail_parser` | 54.702 | 42.317 | 88.658 | 116.00 MB/s | 2.73 |
| W2 Addresses and dates | `previous` | 124.318 | 94.191 | 190.036 | 100.48 MB/s | 2.11 |
| W2 Addresses and dates | `pion` | 124.593 | 101.922 | 203.939 | 100.26 MB/s | 2.10 |
| W2 Addresses and dates | `go_net_mail` | 736.072 | 590.663 | 1045.055 | 16.97 MB/s | 12.31 |
| W3 DKIM | `previous` | 903.213 | 649.691 | 2822.834 | 451606.66 ns/op | 1.86 |
| W3 DKIM | `pion` | 864.691 | 662.054 | 2353.362 | 432345.45 ns/op | 1.86 |
| W3 DKIM | `go_msgauth` | 284.342 | 198.678 | 1171.928 | 142171.09 ns/op | 12.82 |

<details>
<summary>Verified stdout SHA-256 for each workload</summary>

- W1 MIME tree `38ce7a358e162dc3d24eac354cec116c69bb18e9285ee0bf01e87773ce8a59d4`
- W2 Addresses and dates `1d0df93f8a814b8bdecfc1a80825b48d26caeb67c3cbcdbbc9c5835608d786a6`
- W3 DKIM `22223d47651049b1e97bcb09f9a11326f3dc32ac91d74fb790a04d19fabe7eda`

</details>

W1 now builds the tree in document order while popping work from the stack. Header scanning uses bounded byte searches and exact wide reads. Pion owns message fields, while Rust can borrow slices. W3 uses the Pion builder and a supplied public key. Go writes equivalent bytes to a buffer and uses an in-memory TXT callback. The checksum covers the unsigned bytes, verified domain, header count and canonical body hash.

#### DKIM cost breakdown

A separate diagnostic build timed the same W3 calls using Linux thread CPU time to exclude scheduler delays. Only this build redirected instrumentation calls to `clock_gettime(CLOCK_THREAD_CPUTIME_ID)` at link time. The main benchmark uses uninstrumented wall time. The two versions alternated for 25 rounds after one warmup. All 2,000 signatures verified per round and the original stdout digest matched after removing timer lines. Timings include measurement overhead. Independent medians of per-run times and shares need not sum exactly. The residual includes the builder's transfer encoding. The Base64 rows cover DKIM fields.

| W3 bucket | Previous ms | Current ms | Current share |
| --- | ---: | ---: | ---: |
| Total | 882.875 | 869.226 | 100.00% |
| Ed25519 sign | 371.822 | 371.593 | 42.61% |
| Ed25519 verify | 408.088 | 405.065 | 46.60% |
| SHA-256 | 16.428 | 16.402 | 1.84% |
| Base64 encode | 3.635 | 3.693 | 0.41% |
| Base64 decode | 3.866 | 3.924 | 0.44% |
| Body canonicalization | 3.856 | 3.869 | 0.43% |
| Header selection and canonicalization | 8.555 | 8.041 | 0.91% |
| Header parsing | 10.726 | 8.776 | 0.99% |
| Builder, tag handling, checksum and remaining work | 53.269 | 52.835 | 5.78% |
| Ed25519 subtotal | 780.198 | 776.050 | 89.17% |
| All other work | 102.677 | 98.073 | 10.83% |

**W3 DKIM (0.329× Go) remains a separate cryptography performance issue.** Constant-time `crypto::ed25519` signing and verification account for 93.69% of the measured loop. This parser update leaves the cryptographic implementation and its constant-time requirements unchanged.

A second 25-round diagnostic timed only the two Ed25519 calls and the full loop to reduce timer overhead. Their combined share was 93.48% before and 93.69% after the change. The median remaining CPU time fell from 56.039 to 50.447 ms per 2,000 messages (−10.0%). The fully instrumented table above includes substantially more clock reads.

Ed25519 dominates W3. The remaining time includes the full builder, DKIM processing and benchmark checksumming. The email changes preserve the constant-time crypto implementation.

### jsonpath

参考实现：Rust [`serde_json_path`](https://crates.io/crates/serde_json_path) `0.7.2` + [`json-patch`](https://crates.io/crates/json-patch) `4.2.0` + `serde_json 1.0.154`（`cargo build --locked --release`）。`sh packages/jsonpath/bench/run_bench.sh` 在 `Darwin arm64` 上经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。详见 [`packages/jsonpath/README.md`](packages/jsonpath/README.md)。

| Workload | Ops | Pion Median (ms) | Rust Median (ms) | Pion ns/op | Rust ns/op | Pion RSS | Rust RSS | Pion vs Rust | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 复杂 K8s / OpenAPI JSONPath 编译 + 查询 + 规范化路径 | 120 | **47.282** | 185.938 | **394,018** | 1,549,480 | **4.67 MiB** | 5.95 MiB | **3.93x** | `c7c81662...` |
| W2 预编译 JSONPath 热路径吞吐 | 50,000 | 67.176 | **37.848** | 1,344 | **757** | 2.62 MiB | 2.59 MiB | 0.56x | `7cca3a68...` |
| W3 RFC 6902 `diff_patch` + `apply_patch` + RFC 7396 `merge_patch` 往返 | 5,000 | 32.687 | **24.468** | 6,537 | **4,894** | 3.03 MiB | 2.92 MiB | 0.75x | `3a784896...` |

诚实说明：W1 的 3.93× 主要来自 `serde_json_path 0.7.2` 在 `match()` / `search()` 中对**每个被求值节点**调用 `Regex::new`，而 Pion 在解析期预编译常量 I-Regexp；按查询类别拆分（`audit/REPORT.md` §7），含正则的 2 条查询 Pion 快 3.25–6.08×，不含正则的 4 条仅快 1.12–1.16×。W2（0.56×）与 W3（0.75×）落后于 Rust 借用 `&Value` 零拷贝与原地 `&mut Value` 修改，峰值 RSS 相当（约 2.6–3.0 MiB）。

红队：14 / 14 单测（依赖树合计 37 / 37，复用 `regex`），`audit/` 零改动且 `run_audit.sh` **301 PASS / 0 FAIL**（官方 CTS 715 / 715、194 例 RFC 差分、4 模一致与 DoS 探针；2 P0 + 2 P1 + 5 P2 全部修复）。

### svg

参考实现：Rust [`svgtypes`](https://crates.io/crates/svgtypes) `0.15.3` / [`roxmltree`](https://crates.io/crates/roxmltree) `0.20.0` 同算法实现（基线）、地道 Rust `svgtypes::SimplifyingPathParser` + [`kurbo`](https://crates.io/crates/kurbo) `0.11.3`，以及非等价参考 Node `svgo@3.3.2`。`sh packages/svg/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。详见 [`packages/svg/README.md`](packages/svg/README.md)。

| Workload | Input | Pion Median (ms) | Reference Median (ms) | Pion vs Ref | Pion RSS | Ref RSS | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1a 50,000 路径解析 + 三次归一 + 精确包围盒（同 F.6.5 / bbox 算法） | 3,836,510 B | 65.902 | **31.062** (`rust_svgtypes_same_algo`) | 0.47x | 9.08 MiB | **5.59 MiB** | `2afc7ef3...` |
| W1b 同输入，地道 `svgtypes` + `kurbo`（弧近似容差 0.1，校验和不同） | 3,836,510 B | 65.902 | **43.426** (`rust_svgtypes_kurbo`) | 0.66x | 9.08 MiB | **5.66 MiB** | `5b88be8c...`（Rust） |
| W2 2,000 嵌套图标 DOM + 变换 + 形状转路径 + 精确包围盒 | 1,742,279 B | 34.072 | **18.748** (`rust_roxmltree_svgtypes`) | 0.55x | 5.92 MiB | **3.95 MiB** | `f54a394e...` |
| W3a 2,000 图标优化（同 pass，输出 1,146,400 B / -33.4%） | 1,742,279 B | 30.566 | **19.720** (`rust_roxmltree_svgtypes`) | 0.65x | 5.95 MiB | **3.89 MiB** | `dd7a5dad...` |
| W3b 非等价参考：`svgo@3.3.2` 默认约 30 插件（输出 885,794 B / -48.5%，含约 100 ms Node 启动） | 1,742,279 B | — | 671.579 (`node_svgo`) | 不计倍率 | — | 176.77 MiB | `0775ffca...` |

诚实说明：同算法下 Pion 全部落后 Rust（0.47× / 0.55× / 0.65×），换来的是 0-ULP IEEE-754 数值解析、Payne-Hanek 确定性三角函数与完整 XML 1.0 合法性检查，四模输出逐字节一致；W3b 的 `svgo` 压缩率更高、做的 pass 更多，仅作非等价参考，不报加速比。

红队：29 / 29 单测，`audit/` 零改动且 `QUICK=1 run_audit.sh` 全绿（P0 3 / 3、P1 38 / 38、P2 69 / 69、control 25 / 25，4 模字节一致 9 / 9；6 P1 + 21 P2 全部修复）。

### promql

参考实现：Go [`github.com/prometheus/prometheus`](https://github.com/prometheus/prometheus) `v0.302.1`（`promql/parser`；W3 为 `promql.Engine` + `util/teststorage` 内存 TSDB head，`-mod=readonly`）。`sh packages/promql/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。详见 [`packages/promql/README.md`](packages/promql/README.md)。

| Workload | Ops | Pion Median (ms) | Go Median (ms) | Pion ns/op | Go ns/op | Pion RSS | Go RSS | Pion vs Go | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 10 条生产告警 / 看板查询解析 + 规范 `String()` | 20,000 | 210.604 | **151.355** | 10530.20 | **7567.73** | **2.98 MiB** | 30.53 MiB | 0.72x | `4468c0ee...` |
| W2 5 个复杂指标选择器解析 + 匹配器 / 区间 / `offset` 抽取 | 50,000 | 357.538 | **143.705** | 7150.76 | **2874.09** | **2.91 MiB** | 29.69 MiB | 0.40x | `b30b421d...` |
| W3 `histogram_quantile` 即时求值 + `sum by (job) (rate(...))` 区间求值（5,600 点） | 200 | **17.750** | 46.888 | **3169.73** | 8372.87 | **2.80 MiB** | 35.97 MiB | **2.64x** | `86a8fa5b...` |

诚实说明：W3 领先含 Go `teststorage` 建 TSDB head 的约 20 ms 开销（审计复测 Go 纯循环 37.02 ms、`promql.Engine` 38.92 ms，Pion 13.22 ms）。W1 / W2 是 Pion 弱项：解析期对每个 `=~` / `!~` 匹配器在 `packages/regex` 中完整构建 NFA + LazyDFA 以校验语法并拒绝空匹配选择器，而 Go 借 `FastRegexMatcher` 对常见字面量 / 选择分支跳过 DFA 构建。三项峰值 RSS 均低 10.2–12.8×。

红队：19 / 19 单测（依赖树合计 42 / 42，复用 `regex`），`audit/` 零改动且 `run_audit.sh` **53 / 53** 全绿（570 手写 + 2,000 变异解析例、188 求值例、31 个 DoS 场景；1 P0 + 9 P1 + 9 P2 全部修复）。

### lua

参考实现：Go [`github.com/yuin/gopher-lua`](https://github.com/yuin/gopher-lua) `v1.1.1`（`-mod=readonly`；语义基准为 PUC-Rio Lua 5.4.7）。`sh packages/lua/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。详见 [`packages/lua/README.md`](packages/lua/README.md)。

| Workload | Pion Median (ms) | `gopher_lua` Median (ms) | Pion vs Go | Pion RSS | Go RSS | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| W1 Sieve(4000) × 20 + Fib(24) + 表排序 / 聚合 | 124.518 | **28.668** | 0.23x | **4.47 MiB** | 11.27 MiB | `d7cc60262c67e477...` |
| W2 闭包 + 元表 OOP + 模式 `gsub` / `gmatch` / `format`（1,500 轮） | 50.590 | **33.985** | 0.67x | **6.56 MiB** | 12.41 MiB | `1491a40b15329ee8...` |
| W3 公平：编译 + 新建沙箱 VM 执行 2,000 脚本（Go `SkipOpenLibs` + `base/table/string/math`） | **43.806** | 103.180 | **2.36x** | **2.78 MiB** | 19.97 MiB | `364896bb37ecca3a...` |
| W3 全库：同上，Go 默认 `lua.NewState()` 打开全部库 | **46.906** | 165.528 | **3.53x** | **2.78 MiB** | 13.56 MiB | `364896bb37ecca3a...` |

诚实说明：领先仅在新建沙箱启动（W3，公平配置 2.36×）；W1（0.23×）与 W2（0.67×）的持续紧循环明显落后，原因是逐指令扣燃料、`LuaValue` 带标签装箱与每次访问的栈 / 表句柄边界检查。红队审计指出 W3 早期 2.81× 对比了 Go 全库 `NewState`，公平化后（Go 只开同等库子集）审计时为 1.76×，修复后的公平配置为 2.36×。

红队：19 / 19 单测，`audit/` 零改动且 `run_audit.sh tests` **44 / 45**（11 P0 + 21 P1 + 10 P2 修复；唯一 FAIL `p1_7_int_float_compare_exact` 为不可变用例期望笔误：`2^53 + 1 > 2^53 + 0.0` 两侧均为浮点，PUC-Rio Lua 5.4.7 输出 `false`，测试却期望 `true`）。

### openapi

参考实现：Go [`github.com/getkin/kin-openapi`](https://github.com/getkin/kin-openapi) `v0.131.0`（`openapi3` 加载 + `doc.Validate`、`routers/gorillamux`、`openapi3filter`，`-mod=readonly`）。`sh packages/openapi/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。详见 [`packages/openapi/README.md`](packages/openapi/README.md)。

| Workload | Ops | Pion Median (ms) | Go Median (ms) | Pion ns/op | Go ns/op | Pion RSS | Go RSS | Pion vs Go | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 大型规范解析 + `$ref` + 静态校验（`parse` + `validate`） | 10 | **21.078** | 124.374 | **2,107,816.70** | 12,437,408.30 | **4.48 MiB** | 20.84 MiB | **6.05x** | `6aa62f1f...` |
| W1 同工作量：`parse` + `validate` + `Validator::from_doc` | 10 | **32.626** | 124.374 | **3,262,595.80** | 12,437,408.30 | **6.77 MiB** | 20.84 MiB | **3.81x** | `6aa62f1f...` |
| W2 RFC 6570 路由 + 路径参数抽取 | 50,000 | **19.483** | 222.918 | **389.66** | 4,458.37 | **4.50 MiB** | 23.38 MiB | **11.44x** | `4c4d7b67...` |
| W3 请求体 + 参数校验 | 10,000 | **20.895** | 66.362 | **2,089.48** | 6,636.23 | **6.95 MiB** | 21.47 MiB | **3.18x** | `070f4fda...` |

诚实说明：W1 中 Go `LoadFromData` 占其总时间约 96–99%（构建类型化 `Schema` 与解析引用），因此同工作量口径应以 Pion `parse` + `validate` + `Validator::from_doc`（解析并编译全部请求 / 响应视图 Schema）对比，为 **3.81×**。W2 中 Go `http.NewRequest` 构造约占 9%，其余为 `gorillamux` 逐路由正则匹配。W3 中 Go 的 `http.NewRequest` + `FindRoute` 约占 74%，`kin-openapi` 纯 `ValidateRequest` 约 1.7 µs / 请求（首错即停），Pion 完整循环（路由 + 收集全部错误的参数 / 请求体校验）约 2.1 µs / 请求，**纯校验大致持平**，3.18× 端到端领先主要来自前缀树路由与免 `net/http.Request` 开销。外部文件 / HTTP `$ref` 不在本包（零 `World`）范围内。

红队：24 / 24 单测（依赖树合计 700 / 700，复用 `json5` + `yaml` + `jsonschema`），`audit/` 零改动且红队单测 **31 / 31**、对 Go 差分 **109 / 110**（1 P0 + 12 P1 + 11 P2 修复；唯一剩余 `param.dangling_ref` 为不可变审计内部单测（要求加载成功且不再放行请求）与差分（要求加载期报错）互斥）。

### avro

参考实现：Go [`github.com/hamba/avro/v2`](https://github.com/hamba/avro) `v2.28.0`（`go.sum` 锁定），基线为与 Pion 动态 `AvroValue` 同口径的 `map[string]any`，另列编译期 typed `struct` 反射路径。50,000 条嵌套 `TelemetryEvent` 记录（Go 线格式输入 2,607,112 B）。`sh packages/avro/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行，同时双向校验 Rabin 指纹、50,000 条二进制数据与 5,000 条 OCF 的互操作。详见 [`packages/avro/README.md`](packages/avro/README.md)。

| Workload | Pion Median (ms) | `go_hamba_any` Median (ms) | `go_hamba_struct` Median (ms) | Pion RSS | `any` RSS | `struct` RSS | Pion vs `any` | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 二进制编码 + 解码往返 | 109.163 | 79.457 | **33.958** | 72.03 MiB | 98.31 MiB | **56.73 MiB** | 0.73x | `f2ea3fe5...` |
| W2 Schema 演进 Writer v1 → Reader v2 批量解码 | 47.841 | 34.008 | **15.572** | 51.42 MiB | 41.69 MiB | **17.83 MiB** | 0.71x | `75f2b111...` |
| W3 `.avro` OCF deflate 50 块写 + 读 | 146.121 | 99.143 | **54.536** | 69.03 MiB | 104.55 MiB | **54.16 MiB** | 0.68x | `5ba2533c...` |

诚实说明：对同口径动态 `go_hamba_any`，Pion 迭代式栈安全动态 `AvroValue` 路径为 **0.68–0.73×**，W1 / W3 峰值 RSS 低 27–34%（W2 高 23%）；Go 编译期 typed `struct` 路径免去逐记录动态 AST 分配，比 `go_hamba_any` 快 1.82–2.34×、比 Pion 快 2.68–3.21×，如实列出。

红队：23 / 23 单测（依赖树合计 43 / 43，复用 `flate`），`audit/` 零改动且红队单测 **25 / 25**、对 hamba 差分 **10,053 / 10,054**（2 P0 + 3 P1 + 9 P2 修复；唯一剩余 `res:alias-and-name-both-in-writer` 为 F-07 修复后 Pion 取原名字段、hamba 取别名字段的预期分歧，验收判定为 `hamba-deviation`）。

### kdl

参考实现：Rust [`kdl`](https://crates.io/crates/kdl) `6.7.1`（`--release --locked`）。`sh packages/kdl/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。详见 [`packages/kdl/README.md`](packages/kdl/README.md)。

| Workload | Input | Pion Median (ms) | Rust Median (ms) | Pion MB/s | Rust MB/s | Pion RSS | Rust RSS | Pion vs Rust | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 大型真实 KDL v2 配置解析（3 × 2,685,430 B） | 8,056,290 B | **204.810** | 3,999.952 | **39.34** | 2.01 | **25.97 MiB** | 104.06 MiB | **19.53x** | `4d534077...` |
| W2 解析 + 格式化 + 重解析往返（20 × 73,467 B） | 1,469,340 B | **109.090** | 1,503.416 | **13.47** | 0.98 | **2.97 MiB** | 8.17 MiB | **13.78x** | `758d0f0b...` |
| W3 小配置高频解析 + 抽取（AST 访问器） | 3,744,000 B | **137.341** | 1,562.345 | **27.26** | 2.40 | **2.05 MiB** | 2.52 MiB | **11.38x** | `5bc8e0df...` |
| W3 同上，Pion `kdl::query` 选择器引擎 | 3,744,000 B | **125.344** | 1,562.345 | **29.87** | 2.40 | **2.08 MiB** | 2.52 MiB | **12.46x** | `5bc8e0df...` |
| W4 10 万属性宽节点解析（3 × 1,277,790 B） | 3,833,370 B | **154.170** | 1,569.316 | **24.86** | 2.44 | **29.86 MiB** | 84.44 MiB | **10.18x** | `a2cbf936...` |

诚实说明：Rust `kdl 6.7.1` 是保留注释、空白、原始数字 / 字符串表示与 span 的**无损 CST** 解析器（`winnow` + `miette`，`i128` 整数），支持保格式编辑；`packages/kdl` 是单遍手写字节扫描的**语义 AST** 解析器（`Int64` + Eisel-Lemire `Double`），以放弃注释 / 空白保留与 `i128` 范围换取 10–19× 吞吐与 1.2–4.0× 更低 RSS。本榜对照的是参考 crate，而非同构的纯 AST Rust 解析器。W2 中 Rust 额外对 CST 做 `autoformat()` 的 trivia 改写；W3 Rust 查询 API 默认关闭，故基线与 `pion_accessor` 均走直接访问器。

红队：32 / 32 单测，`audit/` 零改动且 `run_audit.sh` **840 PASS / 8 FAIL**（1 P0 + 4 P1 + 10 P2 修复，0 P0 / 0 P1 剩余；8 项 FAIL 均为不可变审计既定约束：5 例超 `Int64` 整数、1 例 `n{a}`、2 例旧硬编码字节长），官方 v2 套件 317 / 319。

### xpath

参考实现：Rust [`sxd-xpath`](https://crates.io/crates/sxd-xpath) `0.4.2`（`--locked --release`，基线）与 C `libxml2`（`cc -O2`）。`sh packages/xpath/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，三方 stdout SHA-256 逐字节一致）运行；共享机器上交替运行约有 5–20% 波动。详见 [`packages/xpath/README.md`](packages/xpath/README.md)。

| Workload | Input | Pion Median (ms) | `rust_sxd` Median (ms) | `c_libxml2` Median (ms) | Pion RSS | Rust RSS | C RSS | vs Rust | vs C | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 3,000 书目录 10 条预编译复合查询（5 轮） | 866,214 B | 101.466 | 320.295 | **85.358** | 13.88 MiB | 23.47 MiB | **13.55 MiB** | **3.16x** | 0.84x | `960c749c...` |
| W2 高频编译 + 求值（20,000 次 × 10 条） | 50 items | 420.083 | 535.888 | **299.880** | 2.73 MiB | 3.09 MiB | **2.08 MiB** | **1.28x** | 0.71x | `921d3a93...` |
| W3 深层递归轴 + 聚合（5 轮） | 156,950 B | 49.204 | 69.649 | **42.092** | 5.20 MiB | 7.03 MiB | **4.55 MiB** | **1.42x** | 0.86x | `53319d51...` |
| W4 大节点集比较 `= != < >`（8,000 × 8,000，5 轮） | 182,939 B | **36.693** | 276.451 | 585.176 | 10.00 MiB | 23.98 MiB | **7.45 MiB** | **7.53x** | **15.95x** | `e3d9fad7...` |
| W5 > 1 MB 文档（50,000 元素 + 属性，默认 `XPathLimits`，5 轮） | 1,188,939 B | **168.141** | 404.483 | 195.615 | **27.69 MiB** | 46.75 MiB | 29.89 MiB | **2.41x** | **1.16x** | `943118fc...` |

诚实说明：5 项全部快于 Rust `sxd-xpath`（1.28–7.53×，RSS 低 1.13–2.40×）；对 C `libxml2` 在 W4（O(n + m) 哈希集 `=`、单遍 `!=` 与最值归约，**15.95×**）与 W5（扁平数组连续扫描与 `//@attr` 融合，**1.16×**）领先，但 W1（0.84×）、W2（0.71×，高频短查询编译）、W3（0.86×）落后 14–29%。

红队：29 / 29 单测（依赖树合计 67 / 67，复用 `xml`），`audit/` 零改动且 `run_audit.sh` **exit 0**（红队单测 38 / 38、数值模型 2,700 / 2,700、11,705 例语料 4 模逐字节一致、DoS 0 失败；0 P0 + 8 P1 + 4 P2 全部修复）。

### json

参考实现：Rust [`serde_json`](https://crates.io/crates/serde_json) `=1.0.145`（`--release`，默认特性，`bench/rust_bench/Cargo.lock` 锁定）与 Go `encoding/json`（go1.27.3 标准库）。`sh packages/json/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。详见 [`packages/json/README.md`](packages/json/README.md)。

| Workload | Input | Pion Median (ms) | Rust Median (ms) | Go Median (ms) | Pion MB/s | Pion RSS | Rust RSS | Go RSS | vs Rust | vs Go | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 大型真实 JSON 文档解析（5 × 3,444,775 B） | 17,223,875 B | 100.040 | **55.022** | 147.643 | 172.17 | 30.53 MiB | **29.23 MiB** | 44.64 MiB | 0.55x | **1.48x** | `f6dc207b...` |
| W2 解析 + 抽取 / 过滤 / 修改 + 序列化往返（8 × 2,074,535 B） | 16,596,280 B | 171.425 | **96.097** | 171.952 | 96.81 | **27.55 MiB** | 31.47 MiB | 44.12 MiB | 0.56x | 1.00x | `00d7bc92...` |
| W3 5 万键对象解析 + 25 万次随机查找 + RFC 8785 规范化（5 × 1,550,101 B） | 7,750,505 B | 156.211 | **100.787** | 379.590 | 49.62 | 22.33 MiB | **11.62 MiB** | 29.77 MiB | 0.65x | **2.43x** | `db0c9e14...` |

诚实说明：三项全部落后 Rust `serde_json`（0.55–0.65×），领先 / 持平 Go `encoding/json`。口径并不完全对等：`serde_json` 默认未开 `float_roundtrip`，浮点解析走更快但不保证 0-ULP 的路径，而本包严格 0-ULP；W3 中 Rust 用 `BTreeMap`（O(log n) 查找）并逐键分配字符串，略吃亏，W1 / W2 则略偏向 Rust。剩余差距来自解析前的整串 UTF-8 校验与带边界检查的字节扫描。W3 峰值 RSS 为 Rust 的 1.9 倍（索引与保序双结构）。对抗负载（`audit/run_audit.sh bench`）：4 万碰撞键 13.1 ms（Rust 的 0.83×，与普通键相差 1.1×），修复前为 2,624 ms。

红队：28 / 28 单测，`audit/` 零改动；2 P0 + 5 P1 + 5 P2 全部修复，发布验证中 `run_audit.sh tests jcs ptr utf8 hashdos` 全部通过；`wasm_smoke` 4 模式 stdout 均为 `446 B`、SHA-256 `0c0ec01bb7ab362dcf231b0bef02bde9c8cd31e640054d5940dd8586a475f8f9`。

### sse

参考实现：Rust [`eventsource-stream`](https://crates.io/crates/eventsource-stream) `=0.2.3`（`--release --locked`，直接以 `Waker::noop()` 轮询 `EventStream`，无异步运行时开销）。`sh packages/sse/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。详见 [`packages/sse/README.md`](packages/sse/README.md)。

| Workload | Input | Pion Median (ms) | Rust Median (ms) | Pion MB/s | Rust MB/s | Pion ns/event | Pion RSS | Rust RSS | Pion vs Rust | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 4 KiB 分块高吞吐流式解析（250,000 事件） | 21,433,090 B | **154.053** | 188.726 | **139.13** | 113.57 | **616.21** | 5.84 MiB | **4.59 MiB** | **1.23x** | `f012a70d...` |
| W2 64 B 网络碎片分块解析（100,000 事件） | 8,440,170 B | **79.450** | 80.230 | **106.23** | 105.20 | **794.50** | 3.52 MiB | **3.22 MiB** | 1.01x | `cb0286ac...` |
| W3 编码 + 解析往返（80,000 事件） | 6,752,136 B | 80.989 | **77.786** | 83.37 | **86.80** | 1,012.36 | 6.52 MiB | **6.19 MiB** | 0.96x | `b88c0954...` |

诚实说明：W1 领先来自直接在传入 `Bytes` 上按行扫描、不移动内部缓冲（`eventsource-stream` 每行 `split_off`）；W2 / W3 在噪声范围内持平。W3 两侧都按 4 KiB 分块喂入，避免触发 `eventsource-stream` 在单个大缓冲上的 O(N²) 缓冲移动。语料不含前导 BOM 与非法 UTF-8，因为上游 0.2.3 遇前导 BOM 会 panic、遇非法 UTF-8 会停滞。峰值 RSS 三项均比 Rust 高 0.30–1.25 MiB（每块返回的 `Array[SseEvent]` 与运行时堆规模）。

红队：20 / 20 单测，`audit/` 零改动；0 P0 + 3 P1 + 5 P2 全部修复，`audit/run_audit.sh` **exit 0**（3,087 条流 × 6 种分块对 §9.2.6 参考解析器 3,087 / 3,087 一致，Strict 模式 3,087 / 3,087，4 模逐字节一致）；`wasm_smoke` 4 模式 stdout 均为 `28 B`、SHA-256 `47b0f3077f6ce7915ba8c20cb42651dbc566b9fecf7571822b0148e3c6741312`。

### proxy

参考实现：Go `go1.27.3`。W1 为手写 Go 参考实现 `go_ref`（`net/url` + `net/netip` + 自写 `NO_PROXY` 匹配器，非 `x/net/http/httpproxy`，以保证双方 stdout 逐字节一致）；W2 为手写内联 Go 字节切片帧检查（非 `x/net/proxy`），Pion 侧走完整的类型化 `SocksGreeting` / `SocksRequest` / `SocksReply` 编解码；W3 为 Go `net/http.ReadRequest` / `ReadResponse` 加固定头重发（不做完整 CL/TE 走私校验），Pion 侧跑完整的 `parse_and_sanitize_forward_request` 防走私流水线。`sh packages/proxy/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。详见 [`packages/proxy/README.md`](packages/proxy/README.md)。

| Workload | Pion Median (ms) | Go Median (ms) | Pion ns/op | Pion RSS | Go RSS | Pion vs Go | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1 代理 URL 解析 + 强制脱敏 + `NO_PROXY` 匹配（200,000 ops，vs `go_ref`） | **59.627** | 71.454 | 298.14 | **1.84 MiB** | 16.00 MiB | **1.20x** | `96dfab9a...` |
| W2 SOCKS5 完整双向握手（`UserPass` + `ATYP=0x03`，500,000 rounds，vs `go_ref`） | 213.555 | **39.357** | 427.11 | **1.83 MiB** | 9.20 MiB | 0.18x | `04347885...` |
| W3 HTTP `CONNECT` + 明文正向代理头清洗（100,000 requests，vs `go_net_http`） | **245.813** | 382.039 | 2,458.13 | **1.95 MiB** | 19.59 MiB | **1.55x** | `97be02e5...` |

诚实说明（v0.1.1 性能补丁，API 与输出不变）：W3 领先 Go `net/http` **1.55x**（v0.1.0 为 0.85x），且 Pion 额外做了 Go 基准循环省略的 CL/TE 走私校验，峰值 RSS 低 10.0 倍；W1 领先手写 Go 参考 **1.20x**（v0.1.0 为 0.54x，RSS 低 8.7 倍），来自零分配 `NoProxyMatcher::matches` 与按 `code_unit_at` 直接扫描 URL；W2 仍落后（0.18x，v0.1.0 为 0.15x，271 → 214 ms，RSS 低 5.0 倍），Go 侧是不分配的内联字节切片循环，ARM64 反汇编显示余下差距主要是每轮约 42 对装箱 `Result[DecodeStatus[T], ProxyError]` / 枚举 / 非 `val` 结构体的分配与释放及 `Bytes::slice().to_string()` 双重拷贝。

红队：16 / 16 单测，`audit/` 零改动；2 P0 + 2 P1 + 11 P2 全部修复，`audit/run_audit.sh` **exit 0**（15 / 15 finding 与 10 / 10 control 通过、6 万例流式 fuzz `violations=0`、4 模 SHA-256 一致）；`wasm_smoke` 4 模式 stdout 均为 `30 B`、SHA-256 `f55443b19671d3efef568b67f2a3a147789897004ce10771f1be4961e0f26245`。

### gif

参考实现：Go `image/gif`（go1.27.3 标准库）。`decode_first` = Go `gif.Decode`（仅首帧）+ 调色板 → RGBA8888 对 Pion `decode_first_frame`；`decode_all` = Go `gif.DecodeAll` + 同语义合成（裁剪 / 透明 / Disposal，每帧一份快照）对 Pion `decode`。两侧都把每帧 RGBA 写到 stdout。`sh packages/gif/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。

| Workload | Pion Median (ms) | Pion Min / P95 (ms) | Go Median (ms) | Pion MB/s | Pion RSS | Go RSS | Pion vs Go | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 静态 512×512 × 60（红队修复后包基准） | — | — | — | — | — | — | **1.10x** | `86f9ea43...` |
| 动画 256×256 × 24 帧 × 30（红队修复后包基准） | — | — | — | — | — | — | **1.15x** | `17bfe25f...` |
| 静态 512×512 × 60（Wave 19 发布审计复测） | **84.769** | 82.208 / 89.078 | 90.543 | 742.18 | **4.23 MiB** | 11.92 MiB | **1.07x** | `86f9ea43...` |
| 动画 256×256 × 24 帧 × 30（Wave 19 发布审计复测） | **66.250** | 64.818 / 67.800 | 78.357 | 2,848.96 | **17.53 MiB** | 21.38 MiB | **1.18x** | `17bfe25f...` |

诚实说明：两项均领先 Go `image/gif`，峰值 RSS 更低；倍率在同机不同时段于 1.07–1.18x 间波动（发布复测时机器负载约 6）。两份基准输入都由 Go 编码器生成（满表 Clear 的 LZW、无隔行、无 LCT），未计时隔行与 Deferred Clear 路径，这两条路径的正确性由 439 份差分语料覆盖。Go 为 `RestoreToPrevious` 额外保存帧矩形，Pion 直接在快照上合成，属合理设计差异。对抗负载（`audit/run_audit.sh dos`）：1×1 画布 256 个 4096² 子帧炸弹 0.087 s 返回 `LimitExceeded`（修复前 5.4 s），1,088 MiB LZW 炸弹 2.57 s（修复前 30 s 不结束）。

红队：11 / 11 单测，`audit/` 零改动；2 P1 + 2 P2 全部修复，`audit/run_audit.sh` **exit 0**（`AUDIT PASS`：control 与红队用例全部通过，对 Go `image/gif` 439 / 439 语料 4 模 SHA-256 一致，3 万例变异 fuzz 0 崩溃、两侧都接受的 3,024 例全部一致）；`wasm_smoke` 4 模式 stdout 均为 `54 B`、SHA-256 `3d33ca29ba071d9042345a0c828b2f89c592d18910aaa068b1fa59c2a26392b7`。

### webvtt

参考实现：无可直接对拍的第三方 Go / Rust WebVTT 解析器输出，故基线为同规则、同输出的手写 Go 镜像：`go_ref`（`bench/go_bench`，包自带）与红队 F20 补充的 `go_tuned`（`audit/bench/go_tuned`，零拷贝行偏移与载荷、手写定宽时间戳与分词，并像 Pion 一样解析 `line` / `position` / anchor）。负载为 20 × 8,000 cues（27.5 MB）的解析 + `plain_text` + 2,000 次时间轴查询，`warmup=2`、`rounds=9` 严格交替，三方 stdout SHA-256 逐字节一致。

| Implementation | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS | vs `go_ref` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion`（红队修复后包基准） | — | — | — | — | **6.7 MiB** | **1.04x**（vs `go_tuned` 0.90x） |
| `go_ref` / `go_tuned`（红队修复后包基准） | — | — | — | — | 16.0 / 17.5 MiB | 1.00x / — |
| `pion`（Wave 19 发布审计复测） | 107.692 | 106.276 | 109.044 | 255.68 | **6.70 MiB** | **1.02x** |
| `go_ref`（Wave 19 发布审计复测） | 110.258 | 108.024 | 115.131 | 249.73 | 16.28 MiB | 1.00x (baseline) |
| `go_tuned`（Wave 19 发布审计复测） | **96.302** | 93.455 | 97.996 | 285.92 | 17.12 MiB | 1.14x |

诚实说明（红队 F20）：对包自带 `go_ref` 的 1.02–1.04x 领先主要来自后者的分配习惯（整串 `strings.Split`、逐时间戳 `strconv.ParseInt`、逐 cue `strings.Fields` / `strings.Join`）；对同规则零拷贝的 `go_tuned` Pion **落后**，为 0.89–0.90x。峰值 RSS 低 2.4–2.6×。语料已按时间排序（排序路径未计时）。时间轴热路径：10 万 cue 时约 `0.3 µs/query`；红队 F17 最坏情形（一条覆盖全程的早期长 cue）发布复测 0.17 µs/query（无长 cue 0.11 µs/query），修复前为 376 µs/query。

红队：16 / 16 单测，`audit/` 零改动；5 P1 + 15 P2 全部修复，`audit/run_audit.sh` **ALL GATES PASS**（W3C WPT `file-parsing` 52 / 52 + `cue-text-parsing` 78 / 78 共 130 / 130，Native 与 Wasm32 结果逐字节一致；F4 变异探针、F5 30 万层嵌套、F17 / F19 复杂度门禁全部通过）；`wasm_smoke` 4 模式 stdout 均为 `187 B`、SHA-256 `9fdfd81424b46738f872cc0e62ff3d0032ea701c49aa32528920423198982257`。

### webp

参考实现：Go `golang.org/x/image/webp` `v0.48.0`（go1.27.3）。基准输入是 `bench/go` 确定性生成的 512×512 WebP（VP8L 无损、VP8 有损、VP8X + ALPH），两侧各解码 30 次并输出 1,048,576 B RGBA8888；MB/s 按 30 MiB RGBA 输出计。`sh packages/webp/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行。

| Workload | Pion Median (ms) | Pion Min / Max / P95 (ms) | Go Median (ms) | Go Min / Max (ms) | Pion MB/s | Go MB/s | Pion RSS | Go RSS | Pion vs Go | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| VP8L 无损（Wave 20 发布复测） | **130.652** | 128.435 / 132.096 / 132.033 | 154.463 | 147.902 / 163.227 | 240.77 | 203.66 | **4.47 MiB** | 11.95 MiB | **1.18x** | `d17d1dff27faae74...` |
| VP8 有损（Wave 20 发布复测） | 147.946 | 138.070 / 168.802 / 166.400 | **143.284** | 142.104 / 150.921 | 212.63 | 219.54 | **4.39 MiB** | 12.89 MiB | 0.97x | `290259f8f8ad61a0...` |
| VP8X + ALPH（Wave 20 发布复测） | **179.968** | 175.499 / 185.194 / 184.285 | 192.009 | 187.954 / 205.486 | 174.79 | 163.83 | **4.80 MiB** | 11.97 MiB | **1.07x** | `19475dec78b0d4ff...` |
| VP8L / VP8 / VP8X + ALPH（`audit/run_audit.sh` 基准段，同机数分钟前） | 137.7 / 146.5 / 179.1 | — | 151.6 / 146.4 / 200.1 | — | — | — | — | — | 1.10x / 1.00x / 1.12x | 同上 |
| v0.2.0 VP8L 无损编码 512×512 RGBA（`exact`，进程内 ×10，Linux x86_64 vs C `libwebp 1.5.0 -z 4`） | **583.544** | 537.638 / — / 606.467 | 1267.907 | 1224.872 / 1446.911 (P95) | **17.97** | 8.27 | **8.79 MiB** | 27.07 MiB | **2.17x** | `e7da69a9c55682bc...` |

v0.2.0 编码基准说明（Linux x86_64，同机 `sh packages/webp/bench/run_bench.sh`）：基线为进程内 C `-O2 -lwebp` 基准程序（`packages/webp/bench/c/libwebp_encode_bench.c`，调用 `WebPEncode` + `WebPConfigLosslessPreset(&config, 4)` + `config.exact = 1`），两侧均一次性将 `alpha_512.rgba`（1,048,576 B）读入内存并在单进程内连续编码 10 次，最后将编码结果解码回 RGBA8888 输出到 stdout 并通过 `bench_compare.py` 强制校验与原始输入 RGBA8888 的 SHA-256（`e7da69a9c55682bc...`）逐字节一致。Pion 编码速度快 2.17×、峰值 RSS 低 3.08×（8.79 MiB vs 27.07 MiB）；编码体积为 190,690 B（5.50×），比 `libwebp -z 4`（169,386 B，6.19×）大约 12.6%（未启用 CrossColor 与 Meta-Huffman）。

诚实说明：VP8L 无损与 VP8X + ALPH 领先 Go；VP8 有损基本持平，本次发布复测落后 3%（0.97x，Pion 样本离散较大：138–169 ms），同机审计基准段为 1.00x（机器负载约 6–7）。三项峰值 RSS 均低 2.5–2.9×。三份输入都是确定性生成的单一图像，未计时 ANIM（本包不支持动画）、Meta-Huffman 大分组与多分区 VP8 路径，这些路径的正确性由差分语料与 fuzz 覆盖。对抗负载（`audit/run_audit.sh dos`，native release）：分配前拒绝的宽高炸弹均 ≤ 0.01 ms，34 字节 → 64 MiB RGBA 的 4096² 实心 VP8L 102.65 ms / 66.0 MiB，2,600 组完整最大 Huffman 码 194.23 ms / 77.4 MiB（libwebp 42 MiB），2,600 组不完整码 0.07 ms 返回 `InvalidHuffman`。

红队：11 / 11 单测，`audit/` 零改动；1 P0 + 5 P2 全部修复，`audit/run_audit.sh` **exit 0**（`AUDIT PASS`：20 / 20 红队与 control 用例 4 模通过，5 / 5 libwebp 裁决向量一致，622 份差分语料 4 模与 Go 一致（601 份 RGBA SHA-256 一致、21 份双方都拒绝），1 万例变异 fuzz 0 崩溃（8,373 双方拒绝、1,597 与 Go 一致、25 例 Pion 与 libwebp 拒绝而 Go 接受、4 例 Pion 与 libwebp 一致而 Go 不同、1 例两参考都拒绝而 Pion 宽松接受），Native 与 Wasm32 1 万例全部一致，12 / 12 DoS 炸弹在预算内，0 `extern "C"` / 0 `World` / 0 模块级可变状态）；`wasm_smoke` 4 模式 stdout 均为 `55 B`、SHA-256 `8a00bb493b1061cbc6ec503a8fe400de88fbf6fb5fc39956ca9f54e41bd65eec`。

### wgsl

参考实现：Rust [`naga`](https://github.com/gfx-rs/wgpu/tree/trunk/naga) `=24.0.0`（`--release`，`bench/rust_bench`）。输入为 `bench/gen_corpus.py` 确定性生成的 3 份真实着色器（PBR 顶点 + 片元、Compute Reduction、Particle Physics Compute，合计 5,070 B），两侧各跑 200 轮，每轮 7 次完整编译（解析 + 校验 + MSL 生成 + GLSL 生成，按入口点分别生成 GLSL），共 1,400 次；MB/s 按 1,014,000 B 输入计。`sh packages/wgsl/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行，Darwin arm64（Apple M5 Max (Darwin arm64)，Apple M5 Max，机器负载约 5–6）。

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_naga`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_wgsl`（Wave 21 发布复测） | **121.677** | 118.496 | 125.682 | 8.33 | 86911.79 | **3.19 MiB** | **1.36x** |
| `rust_naga`（Wave 21 发布复测） | 165.073 | 154.963 | 218.984 | 6.14 | 117909.02 | 4.47 MiB | 1.00x (baseline) |
| `pion_wgsl`（`audit/run_audit.sh` 基准段，同机数分钟前） | **119.795** | 115.927 | 125.521 | 8.46 | 85568.07 | **3.19 MiB** | **1.34x** |
| `rust_naga`（`audit/run_audit.sh` 基准段，同机数分钟前） | 160.174 | 148.294 | 168.398 | 6.33 | 114409.76 | 4.47 MiB | 1.00x (baseline) |

两侧 stdout 均为 `74 B`、SHA-256 `6e66de24898b48469f8f2344442668fc1e35ede7ba40009fe3d884c55b0d03f1`。红队修复前的包基准（93.374 ms vs 175.349 ms，1.88x）已作废：修复给校验器补上了名称解析、类型与控制流检查，并让生成的 MSL / GLSL 真正可编译，修复后 Pion 侧中位数为 121.677 ms（不同时段同机测得，未做严格对照）。

| 阶段分拆（200 × 3 份着色器，各 1 遍，`run_audit.sh bench`） | 仅解析 | 解析 + 校验 |
| --- | ---: | ---: |
| `pion_wgsl` | 26 ms | 41 ms |
| `naga =24.0.0` | 45.6 ms（含名称解析与 IR 降级） | 49.7 ms |

诚实说明（红队 P2-5）：两端管线做的工作不同，倍率不能当作同等功能编译器的对比。`pion_wgsl` 词法 / 语法分析得到 AST，在 AST 上做静态校验（名称解析、类型检查、属性 / 布局 / 入口点与控制流规则）后直接生成 MSL 与 GLSL；naga 先解析并降为 naga IR（名称解析、完整类型推导），再以 `naga::valid::Validator` + `ValidationFlags::all()` 做一致性、uniformity 与控制流校验，最后经 IR 后端生成。阶段分拆显示 Pion 的校验阶段（约 15 ms）比 naga（约 4 ms）重，领先主要来自解析与直接生成。基准 stdout 只是 6 个计数器（入口点数、绑定数、`wg_x` 之和、MSL / GLSL 成功数），SHA-256 门禁只证明两侧处理了同一语料，不证明生成代码相同；`glsl_ok` 仅检查 `#version ` 前缀。生成代码是否真能编译由审计 `judge` 门禁单独裁决：三份基准着色器的 MSL 经 `xcrun -sdk macosx metal -std=macos-metal2.4`、GLSL 经 `glslangValidator` 16.6.0 均编译通过。

红队：20 / 20 单测，`audit/` 零改动；4 P0 + 7 P1 + 5 P2 全部修复，`audit/run_audit.sh` **exit 0**（`AUDIT RESULT: PASS`：0 `extern "C"` / 0 `World` / 0 模块级可变状态；56 例（7 control + 49 红队）× 4 模通过；`judge` 47 / 47 份 naga 接受的合法着色器返回 `Ok` 且 MSL 经 `xcrun metal`、GLSL 经 `glslangValidator` 编译通过，49 / 49 份 naga 拒绝的非法着色器被拒；`gpu` 10 / 10 计算核在本机 Apple Silicon Metal GPU 上与 WGSL 规定结果一致（`- -x`、`arrayLength`、`continue` → `continuing`、`vec3` / `@size` 布局、`round` 银行家舍入、零初始化与 3 个对照）；`dos` 104 / 104（26 个最大 2 MB 的对抗输入 × 4 模，含 `ParseLimits` 设为 0 / 负值）≤ 0.23 s 结束、0 崩溃；`fuzz` 5,000 例 × 4 模（seed `20261124`）0 崩溃 / 0 挂起、4 模判定逐字节一致，与 naga 的一致性（仅供参考）：双方接受 62、双方拒绝 4,741、Pion 接受而 naga 拒绝 13、Pion 拒绝而 naga 接受 184（其中 174 例是截断成只剩注释或空白的变异体，naga 当作空模块接受，Pion 返回 `EmptySource`；10 例为解析拒绝））；`wasm_smoke` 4 模式 stdout 均为 `5,312 B`、SHA-256 `e6cfe5f0fefe1503c736e7a303b5cf6e436b95d55e603f71bfacfe7a38ff9455`。

### exif

参考实现：Rust [`kamadak-exif`](https://github.com/kamadak/exif-rs) `=0.6.2`（`--release`，锁定 `Cargo.lock`，`bench/rust_bench`）。输入为 `bench/gen_corpus.py` 确定性生成的 4 容器相机尺寸语料（JPEG：APP0 + EXIF APP1 + XMP + ICC + 256 KB 扫描数据；大端 TIFF；WebP：VP8X / ICCP / VP8L + EXIF；PNG：`eXIf` + 4 KB IDAT；合计 436,924 B，每文件 72 个 tag，覆盖 IFD0 / ExifIFD / GPSIFD / InteropIFD / IFD1，含 30 KB MakerNote 与 11 KB 缩略图），两侧各解析 25,000 轮（100,000 次解析，输入 10,923,100,000 B）并输出规范化 tag 转储供逐字节校验；MB/s 按全部输入字节计。`EXIF_BENCH_ITERS=25000 sh packages/exif/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行，Darwin arm64（Apple M5 Max (Darwin arm64)，Apple M5 Max，机器负载约 8–9）。

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_kamadak_exif`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_exif`（Wave 22 发布复测） | **465.537** | 451.831 | 469.664 | 23463.46 | 4655.37 | **3.45 MiB** | **1.33x** |
| `rust_kamadak_exif`（Wave 22 发布复测） | 618.723 | 577.935 | 641.880 | 17654.26 | 6187.23 | 4.09 MiB | 1.00x (baseline) |
| `pion_exif`（`audit/run_audit.sh` 基准段，同机数分钟前） | **445.268** | 436.595 | 471.288 | 24531.50 | 4452.68 | **3.20 MiB** | **1.40x** |
| `rust_kamadak_exif`（`audit/run_audit.sh` 基准段，同机数分钟前） | 621.175 | 583.293 | 672.827 | 17584.57 | 6211.75 | 4.02 MiB | 1.00x (baseline) |
| `pion_exif`（包基准，`packages/exif/README.md`） | **455.693** | 432.801 | 477.372 | 23970.31 | 4556.93 | **3.20 MiB** | **1.32x** |
| `rust_kamadak_exif`（包基准，`packages/exif/README.md`） | 600.636 | 596.498 | 605.550 | 18185.88 | 6006.36 | 3.95 MiB | 1.00x (baseline) |

两侧 stdout 均为 `248,232 B`、SHA-256 `02764eb38819db71c2dfdbe4a5026fb7a9cbcf59c1b7116415a0901c73c46c8e`（与包 README 一致）。三次测量为不同时段同机结果，差异属负载波动。

| 红队 `gen_bench_real.py` 相机尺寸 EXIF 对照（同一组 `--release` 二进制，`run_audit.sh bench`） | Pion | `kamadak-exif` | ns/op（Pion vs Rust） | Speedup |
| --- | ---: | ---: | ---: | ---: |
| 1,500 B MakerNote | **84.2 ms** | 86.5 ms | 4,210 vs 4,325 | **1.03x** |
| 30,000 B MakerNote | **94.8 ms** | 123.8 ms | 4,741 vs 6,192 | **1.31x** |

诚实说明（红队 P1-2）：修复前的包基准 `1.01x` 只在不具代表性的小语料上成立，且 `UNDEFINED` 字段逐字节复制；修复后 `UNDEFINED` 改为 `Bytes::slice` 零拷贝，基准语料扩为含 30 KB MakerNote 的相机尺寸 4 容器语料。领先主要来自大 `UNDEFINED` 值（MakerNote / 缩略图）不复制：MakerNote 只有 1,500 B 时两者基本持平（1.03x），30 KB 时为 1.31x。两侧语义差异如实列出（审计 `fuzz` 分类）：Pion 在 SOS 处停止、忽略 IEND 之后的 `eXIf`、要求 `eXIf` 的 4 字节 CRC 存在、拒绝 IFD0 偏移 0（`kamadak-exif` 返回 0 个字段）；Pion 跳过零值 / `count != 1` / 非 LONG 的子 IFD 指针并忽略子 IFD 的 next 指针（`kamadak-exif` 报错），接受带 `Exif\0\0` 前缀的 WebP `EXIF` 分块，并把类型 13（IFD，TIFF TN1）按 LONG 解码。基准语料上两侧输出逐字节一致。

红队：10 / 10 单测，`audit/` 零改动；0 P0 + 2 P1 + 6 P2 全部修复，`STRICT=1 audit/run_audit.sh` **exit 0**（`AUDIT PASS (0 P0)`、0 OPEN：11 例（5 红队 + 6 control）× 4 模通过；`diff` 37 / 37 份合法样本（12 种类型 LE / BE 内联与外部值、相机 IFD0 / Exif / GPS / Interop / IFD1、JPEG / WebP / PNG 容器与 `kamadak-exif` 自带测试图）逐字段与访问器均与 `kamadak-exif 0.6.2` 一致；`adv` 209 / 209 份对抗容器 / TIFF 结构 / GPS / 限额样本符合预期、4 模一致；`trunc` 6,755 个逐字节前缀 × 4 模 0 崩溃 / 0 超时（双方拒绝 5,829、一致 922、Pion 因要求 `eXIf` CRC 更严 4）；`fuzz` 10,000 例变异（LCG seed `0x5EEDE1F0`）× 4 模 0 崩溃 / 0 超时（双方拒绝 6,904、一致 2,280、类型 13 / 指针类型差异但值相同 469、Pion 对指针宽松 276 + 子 IFD next 宽松 37、Pion 更严 27 + 7）；`dos` 14 / 14 资源炸弹 native 与 wasm32 均 0 违例（65,535 条目 0.001 ms 拒绝、4,096 条目 0.12 ms、4 MiB 重叠外部值 ≤ 0.076 ms / 2.4 MiB、1 MiB NUL ASCII 3.57 ms / 15.1 MiB），`format_canonical` 4,096 条目升序 458 µs / 降序 462 µs；`harness` 注入 panic 与静默值错误均被门禁捕获；0 `extern "C"` / 0 `World` / 0 import / 0 依赖 / 0 模块级可变状态）；`wasm_smoke` 4 模式 stdout 均为 `56 B`、SHA-256 `87f92b30cb019e7116d9996b19ef2de8a60e1700d9d723dba062cb0035d98ffa`（与包 README 一致）。

### icc

参考实现：Rust [`qcms`](https://crates.io/crates/qcms) `=0.3.0`（`--release`，启用 `precache_output_transform()`，即 Firefox 生产配置，记作 `rust_qcms_pre`，为基线）与 [`moxcms`](https://crates.io/crates/moxcms) `=0.9.2`（`--release`，ARM64 NEON），锁定 `Cargo.lock`，`bench/rust_bench`。输入由 `bench/gen_corpus.py` 确定性生成：Display-P3 v4（`para` type 3 + `mluc`，444 B）、sRGB v2（`curv[1024]`，2,476 B）、AdobeRGB v2（`curv` gamma，432 B）、Rec.2020 v4（`para` type 3 709 TRC，440 B）与一帧 1920×1080 RGBA8（8,294,400 B）。Scenario A 每次迭代完成「解析 + 建 sRGB 变换 + 变换饱和非中性探针 `(200, 70, 40)`」并输出探针结果；Scenario B 对同一帧做 20 次 Display-P3 → sRGB 原地变换并输出全帧 RGB 摘要，两者 stdout 都依赖实际色彩计算（红队 P2-5）。`sh packages/icc/bench/run_bench.sh` 经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行，Darwin arm64（Apple M5 Max (Darwin arm64)，Apple M5 Max，机器负载约 4–6），Wave 23 发布复测。

1080p 像素精度门禁（单帧，基准前执行）：Pion 与 `qcms_pre` max_err **2 LSB**、逐字节一致 97.77%、≤ 1 LSB **99.9995%**；与 `moxcms` max_err **2 LSB**、逐字节一致 97.15%、≤ 1 LSB **99.9981%**；Alpha 100% 不变，输出与输入不同（抗恒等检查）。三者对精确 ICC 浮点参考的误差见下方红队 `diff` 段。

#### Scenario A：解析 + `Transform::to_srgb` + 饱和探针（每 profile 20,000 次）

| Profile | Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_qcms_pre`) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Display-P3 v4 `para3` | `pion_icc` | **30.258** | 30.012 | 30.844 | 293.48 | 1512.88 | **2.06 MiB** | **1.68x** |
| | `rust_qcms_pre` | 50.890 | 49.884 | 51.117 | 174.49 | 2544.50 | 2.41 MiB | 1.00x (baseline) |
| | `rust_moxcms` | 856.125 | 852.541 | 860.394 | 10.37 | 42806.27 | 2.80 MiB | 0.06x |
| sRGB v2 `curv[1024]` | `pion_icc` | 60.565 | 59.318 | 63.238 | 817.64 | 3028.24 | **2.08 MiB** | 0.91x |
| | `rust_qcms_pre` | **54.914** | 53.683 | 57.225 | 901.77 | 2745.70 | 2.34 MiB | 1.00x (baseline) |
| | `rust_moxcms` | 842.186 | 834.556 | 856.543 | 58.80 | 42109.31 | 2.81 MiB | 0.07x |
| AdobeRGB v2 `curv` gamma | `pion_icc` | **70.213** | 65.896 | 74.105 | 123.05 | 3510.64 | **2.06 MiB** | **1.17x** |
| | `rust_qcms_pre` | 82.256 | 80.362 | 84.743 | 105.04 | 4112.80 | 2.36 MiB | 1.00x (baseline) |
| | `rust_moxcms` | 895.762 | 877.232 | 899.644 | 9.65 | 44788.11 | 2.69 MiB | 0.09x |
| Rec.2020 v4 `para3` | `pion_icc` | 71.605 | 67.460 | 72.501 | 122.90 | 3580.26 | **2.06 MiB** | 0.71x |
| | `rust_qcms_pre` | **50.809** | 49.297 | 52.042 | 173.20 | 2540.45 | 2.41 MiB | 1.00x (baseline) |
| | `rust_moxcms` | 860.987 | 855.620 | 898.413 | 10.22 | 43049.35 | 2.89 MiB | 0.06x |

stdout 各 41 B，SHA-256：Display-P3 `bfab1395f954808782156ed4125543d12e82495c818e9589ddcd4cd2aadfc164`、sRGB `4f0219fbd2f566ab0b8b91b71c3531f9fb896964d91f14a2e22d267634759dd1`、AdobeRGB `fc752cea3860aee23c0273c3235c0e849f33af105dad5e3754951af14a5b1cea`、Rec.2020 `3fc88aa71cd3806015d59947f1f7fd0d75cf91e6bcb39423a0b047b71fbd6a03`（三方全部轮次一致）。

#### Scenario B：1920×1080 RGBA8 Display-P3 → sRGB（20 帧，41,472,000 px，165,888,000 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | MP/s | ns/px | Peak RSS | Speedup (vs `rust_qcms_pre`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `rust_moxcms`（`0.9.2 --release`，NEON） | **52.097** | 51.269 | 55.635 | 3184.19 | 796.1 | 1.26 | 18.33 MiB | **1.93x** |
| `rust_qcms_pre`（`0.3.0 --release`，预缓存标量） | 100.764 | 99.100 | 101.599 | 1646.31 | 411.6 | 2.43 | **10.16 MiB** | 1.00x (baseline) |
| `pion_icc`（`--release`，纯标量） | 107.813 | 107.513 | 110.297 | 1538.66 | 384.7 | 2.60 | 17.98 MiB | 0.93x |

stdout 70 B，SHA-256 `304ed618391e46e05dcb4c4b9ba8c728aff1cb8539466affa99642f2a2da176a`（三方全部轮次一致）。

如实说明：领先项为 Display-P3（1.68x）与 AdobeRGB（1.17x）的解析 + 建变换，以及对 `moxcms` 全部 4 个 profile 的建变换（12.0–28.3x，`moxcms` 建变换开销固定在约 42–45 µs）。落后项：sRGB `curv[1024]`（0.91x）与 Rec.2020 `para3`（0.71x）的解析 + 建变换慢于预缓存 `qcms`；1080p 像素变换为预缓存 `qcms` 的 0.93x（纯标量 Q14 整数管线，峰值 RSS 高 7.8 MiB），仅为 NEON `moxcms` 的 0.48x。红队前包 README 声称的 Scenario A `245x` / Scenario B `1.99x` 是对未开预缓存的 `qcms` 与恰好命中编译期 LUT 捷径的单一 Display-P3 语料得出的（红队 P1-1 / P1-2），修复后基线改为预缓存 `qcms` 并扩为 4 个 profile；本表为 Wave 23 发布复测，与包 README 中修复时的数据（1.72x / 0.90x / 1.14x / 0.66x / 0.84x）同向，差异属负载波动。

红队：10 / 10 单测，`audit/` 与 `src/` 零改动；1 P0 + 3 P1 + 6 P2 全部修复。`STRICT=1 sh packages/icc/audit/run_audit.sh <段>` 10 个核心门禁段逐段 `AUDIT PASS (0 P0)`、0 OPEN、exit 0：`build` 4 模编译 + `qcms 0.3.0` / `moxcms 0.9.2` oracle（`cargo --locked`）+ 语料（diff 37、adv 149、trunc 2,464、fuzz 10,000、dos 12，另 11 份 macOS ColorSync 配置文件参与差分、3 份 LUT 配置文件参与 adv，仓库外只读）；`cases` 9 / 9（5 红队 + 4 control）× 4 模；`unit` 包单测 10 / 10 + 审计 9 / 9；`diff` 48 份合法配置文件 × 40,033 像素 × 4 模，对精确 ICC 浮点参考最差 **1 LSB**（`zero_matrix.icc` 一栏 `moxcms` 拒绝建变换，不涉及 Pion）；`adv` 152 条记录 × 4 模 0 崩溃 / 0 超时，145 例符合预期 + 4 例原 P0-1 / P2-3 / P2-4 已不复现 + 3 份系统 CMYK / Lab / XYZ LUT 配置文件返回 `UnsupportedProfile`；`trunc` 2,464 个逐字节前缀 × 4 模 0 崩溃 / 0 超时；`fuzz` 10,000 例变异（LCG seed `0x5EED1CC`）× 4 模 0 崩溃 / 0 超时；`dos` 12 / 12 炸弹 native 0 违例（预算 250 ms / 512 MiB，重复标签炸弹 ≤ 2.0 ms 以 `InvalidTagTable` 拒绝，最重 `single_desc_16MiB` 27.7 ms / 52.7 MiB；wasm32 最重 `jpeg_255x65519_chunks` 40.3 ms）；`portability` 0 依赖 / 0 模块级 `let mut` / 仓库内 0 份 `.icc` / `.icm`；`smoke` 4 模输出一致且与 README 相同。审计脚本的 `bench` 段（`run_audit.sh` 第 276–303 行）硬编码修复前的断言 `sp >= 245.31 / 2` 与 `s2 >= 1.99 * 0.75`，与 P1-1 / P1-2 要求的预缓存 `qcms` 公平对拍互斥；按 `audit/` 不可改原则未运行该段，改由上方 `bench/run_bench.sh` 完整复测（1080p 精度门禁 + 5 / 5 场景 SHA-256 一致）代替。`wasm_smoke` 4 模式（native debug / native `--release` / wasm32 debug / wasm32 `--release`）stdout 均为 `57 B`（`icc_wasm_smoke: OK pixels=216 fnv64=10050272235678599435`）、SHA-256 `b56030c6f7788a959d955facedb0df32e7750f5380f7d5cb7f8d11e6e5072354`（与包 README 一致）。

### encoding

#### `v0.1.1` 性能优化复测（Linux x86_64）

`sh packages/encoding/bench/run_bench.sh`（`warmup=1`、`rounds=5` 严格交替，stdout SHA-256 逐字节一致）。优化：外提不可变表、按桶索引的 CJK 反查二分、EUC-KR 韩文音节 O(1) 直查表（11,172 个 KS X 1001 + CP949 音节）、无分支 UTF-8 快路与无除法指针运算。Wasm32 `wasm_smoke` 549 / 550 KiB（debug / `--release`）。

| Workload | `pion_encoding` Median (ms) | Throughput | `rust_encoding_rs` Median (ms) | Throughput | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: |
| Decode UTF-8 HTML | 51.695 | 2,027.47 MB/s | **11.974** | 8,753.00 MB/s | 0.23x |
| Decode GB18030 HTML | 241.405 | 434.19 MB/s | **85.870** | 1,220.62 MB/s | 0.36x |
| Decode Shift_JIS HTML | 230.746 | 454.31 MB/s | **91.941** | 1,140.20 MB/s | 0.40x |
| Encode Big5 HTML | **222.858** | 94.07 MB/s | 503.733 | 41.62 MB/s | **2.26x** |
| Encode gb18030 HTML | **166.894** | 125.65 MB/s | 512.246 | 40.94 MB/s | **3.07x** |
| Encode Shift_JIS HTML | **70.912** | 295.62 MB/s | 132.529 | 158.18 MB/s | **1.87x** |
| Encode EUC-KR HTML | **65.786** | 318.69 MB/s | 135.709 | 154.49 MB/s | **2.06x** |

如实说明：四项 CJK `encode_html` 全部领先（1.87–3.07x）；三项解码仍落后（0.23–0.40x），`encoding_rs` 在 x86_64 上以 SSE2 / AVX2 SIMD 批量跳过 ASCII 并校验 UTF-8，本包为纯标量 Pion，已对接 `pionc` Wave L。以下为 `v0.1.0`（Wave 24）发布时的 Darwin arm64 数据，保留作历史记录。

参考实现：Mozilla Rust [`encoding_rs`](https://crates.io/crates/encoding_rs) `=0.8.44`（`--release`，默认特性；解码走 ARM64 NEON SIMD ASCII / UTF-8 快路，编码走默认特性的直查 / 线性表），锁定 `Cargo.lock`，`bench/rust_bench`。输入由 `bench/gen_corpus.py` 确定性生成约 1 MiB 的真实 HTML：解码为 UTF-8（1,048,098 B）、GB18030（1,048,152 B）、Shift_JIS（1,048,302 B）三份，各迭代 100 次；编码为四份 UTF-8 HTML（含目标编码不可表示字符，走 WHATWG HTML `&#...;` NCR 回退），分别以 `encode_html` 编为 Big5（1,048,182 B）、gb18030（1,048,550 B）、Shift_JIS（1,048,140 B）、EUC-KR（1,048,274 B），各迭代 20 次；两端 stdout 均为输出摘要，依赖实际编解码结果。`sh packages/encoding/bench/run_bench.sh`（由 `STRICT=1 sh packages/encoding/audit/run_audit.sh bench` 原样调用）经 `scripts/bench_compare.py`（`warmup=1`、`rounds=5`，严格交替，stdout SHA-256 逐字节一致）运行，Darwin arm64（Apple M5 Max (Darwin arm64)，Apple M5 Max，机器负载约 7–11），Wave 24 发布复测。

| Workload | Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_encoding_rs`) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Decode UTF-8 HTML | `pion_encoding` | 47.195 | 46.864 | 47.740 | 2220.79 | 471948.33 | 5.19 MiB | 0.30x |
|  | `rust_encoding_rs` | **14.345** | 14.042 | 15.500 | 7306.60 | 143445.41 | 9.16 MiB | 1.00x (baseline) |
| | stdout `66 B`，SHA-256 `a91a4e2b8cc8af6ea8de77d80bc6c867d3afc815e6bb08d55dfaabaca7765b77` | | | | | | | |
| Decode GB18030 HTML | `pion_encoding` | 243.813 | 237.194 | 249.301 | 429.90 | 2438130.42 | 14.20 MiB | 0.26x |
|  | `rust_encoding_rs` | **64.240** | 62.885 | 68.314 | 1631.63 | 642395.00 | 9.20 MiB | 1.00x (baseline) |
| | stdout `69 B`，SHA-256 `94487d91ee2a0125581c167ab66a7abc3ed06c2a44fc6fd72f1690e66811e2e7` | | | | | | | |
| Decode Shift_JIS HTML | `pion_encoding` | 226.179 | 221.879 | 230.276 | 463.48 | 2261787.08 | 8.42 MiB | 0.38x |
|  | `rust_encoding_rs` | **86.963** | 86.726 | 90.576 | 1205.46 | 869628.75 | 9.17 MiB | 1.00x (baseline) |
| | stdout `66 B`，SHA-256 `a4fa59d716856512279f24d5725713a263b4202a6a0f47ccd4f14aee7560fc27` | | | | | | | |
| Encode Big5 HTML | `pion_encoding` | **357.426** | 355.995 | 364.414 | 58.65 | 17871327.10 | 6.84 MiB | 1.11x |
|  | `rust_encoding_rs` | 397.445 | 390.358 | 412.585 | 52.75 | 19872245.85 | 5.17 MiB | 1.00x (baseline) |
| | stdout `69 B`，SHA-256 `50b401286a01be27101b76c0c2c263c25c1f32f73dbfe7805400e3ef1560cf42` | | | | | | | |
| Encode gb18030 HTML | `pion_encoding` | **363.519** | 356.892 | 370.631 | 57.69 | 18175943.75 | 6.77 MiB | 1.01x |
|  | `rust_encoding_rs` | 367.104 | 364.368 | 375.116 | 57.13 | 18355214.55 | 9.20 MiB | 1.00x (baseline) |
| | stdout `72 B`，SHA-256 `c7778ca8e20d6ca0171ec9a0e4941dd0a288210adc1cdca777b46a2d3b313673` | | | | | | | |
| Encode Shift_JIS HTML | `pion_encoding` | 195.433 | 193.652 | 201.599 | 107.26 | 9771658.35 | 6.77 MiB | 0.56x |
|  | `rust_encoding_rs` | **109.661** | 108.865 | 112.372 | 191.16 | 5483029.20 | 5.17 MiB | 1.00x (baseline) |
| | stdout `69 B`，SHA-256 `7735b27e122dc82b854b9ae271384e70a3e20a87eb050a9ee3945c5f3425a4c5` | | | | | | | |
| Encode EUC-KR HTML | `pion_encoding` | 308.335 | 303.767 | 310.073 | 68.00 | 15416768.75 | 6.80 MiB | 0.20x |
|  | `rust_encoding_rs` | **60.401** | 59.792 | 62.546 | 347.10 | 3020066.65 | 5.16 MiB | 1.00x (baseline) |
| | stdout `70 B`，SHA-256 `688d78b8655634da22a5e8ddc9b9a9e2fd561a66e9526c01d1812e9cdd61a285` | | | | | | | |

如实说明：领先项为 `encode_html` Big5（**1.11x**）与 gb18030（**1.01x**，持平），以及 UTF-8 解码峰值 RSS（5.19 vs 9.16 MiB）、gb18030 编码峰值 RSS（6.77 vs 9.20 MiB）。落后项：三项解码为 `encoding_rs` 的 0.26–0.38x（`encoding_rs` 以 NEON 16 字节 SIMD 批量跳过 ASCII 并校验 UTF-8，本包为纯标量 Pion，UTF-8 仅 8 字节展开校验；GB18030 解码峰值 RSS 高 5.0 MiB）；`encode_html` Shift_JIS 0.56x、EUC-KR 0.20x（`encoding_rs` 对部分常用区段有专用快路，见下方 GBK `U+3042` / EUC-KR `U+AC00` 单码点 16 ms vs 1 ms；本包 CJK 编码统一走码点有序不可变表的 O(log N) 二分，以换取零启动分配与零模块级可变状态）。不在随包基准内的单码点最坏情况（`dos` 段，1 MiB 单一码点 `encode_html`）：Big5 `U+00E9` 36 ms vs `encoding_rs` 289 ms、gb18030 `U+4E2D` 11 ms vs 47 ms；落后的是 `encoding_rs` 有直查快路的 GBK `U+3042` / EUC-KR `U+AC00`（16 ms vs 1 ms）、Big5 `U+20000`（17 ms vs 5 ms）与 windows-1252 不可表示字符 NCR（11 ms vs 4 ms）。本表与包 README 中修复时的数据（0.30x / 0.25x / 0.39x / 1.09x / 0.99x / 0.56x / 0.20x）同向，差异属负载波动。

红队：36 / 36 单测，`audit/` 与 `src/` 零改动；0 P0 + 2 P1 + 5 P2 全部修复（P1-1 旧 CJK 编码器线性查表最坏 1.4–5.6 s / MiB；P1-2 模块级可变 `FixedArray` 码表；P2-1 ISO-2022-JP `encode_html` 在 NCR 前离开 Roman 态；P2-2 `last = true` 后 `had_errors()` 丢失；P2-3 `DecodeError` 偏移按块计且可为负；P2-4 非法 UTF-8 `String` 使编码器出错；P2-5 README 声明无依据）。`STRICT=1 sh packages/encoding/audit/run_audit.sh <段>` 9 个可单独运行的核心门禁段逐段 `AUDIT PASS (0 P0)`、0 OPEN、exit 0，且每段末尾都执行 `clean_check`（`git status --porcelain --ignored -- packages/encoding` 干净；脚本无独立的 `clean_check` 段参数）：`build` 4 模编译 + `encoding_rs 0.8.44` oracle（`cargo --locked`）+ 10 组语料；`cases` 10 / 10（6 control + 4 红队）× 4 模；`unit` 包单测 36 / 36 + 审计 10 / 10；`diff` **1,921,335** 例（标签 7,766、单字节 15,196、DBCS 394,752、三字节 39,048、四字节 83,557、ISO-2022-JP 200,960、UTF 360,696、BOM 157,920、流式 96,000、编码 565,440）× 4 模逐字节一致，对 `encoding_rs` 0 差异；`dos` 4 MiB 解码炸弹（gb18030 4 字节回退 / 截断前导、GBK、ISO-2022-JP 转义、UTF-8 / UTF-16 截断、Big5、EUC-JP、Shift_JIS、EUC-KR、`x-user-defined`、windows-1252、`replacement`）native 整块 ≤ 77 ms、1 字节流式 ≤ 250 ms、RSS ≤ 48 MiB，wasm32 1 MiB gb18030 回退炸弹 1 字节流式 105 ms、Big5 `U+00E9` 编码最坏 42 ms；`portability` 0 `extern "C"` / 0 `World` / 0 import / 0 依赖 / 0 模块级 `let mut`（50 个不可变 `String` 表）；`smoke` 4 模输出一致且与 README 相同；`bench` 7 / 7 场景 SHA-256 一致；`harness` 注入 4 种解码缺陷（gb18030 回退字节、Big5 ASCII 尾字节、UTF-8 `EF BB` 续读、ISO-2022-JP 转义回放）均被差分门禁捕获。审计脚本的 `docs` 段（`run_audit.sh` 第 222 行）硬编码修复前的体积断言 `[ "$got" = "358 423 296 297" ]`，与 P1-1 新增 O(log N) 不可变反查表后的实测体积 `553 633 495 496` KiB（与包 README 一致）互斥；按 `audit/` 不可改原则未运行该段。`wasm_smoke` 4 模式（native debug / native `--release` / wasm32 debug / wasm32 `--release`，553 / 633 / 495 / 496 KiB）stdout 均为 `60 B`（`encoding_wasm_smoke: OK checks=13 fnv64=5273225285721917244`）、SHA-256 `0d48911ddc9b1d317b8d4ff6d2d2a2ab0868f1a67d231dec65589e56001ce4df`（与包 README 一致）。

### css_color

#### `v0.1.1` 性能优化复测（Linux x86_64）

`sh packages/css_color/bench/run_bench.sh`（`warmup=1`、`rounds=5` 严格交替，stdout SHA-256 逐字节一致）。优化：硬件 `Double::sqrt()` + 位级 IEEE-754 `f64`（`to_bits` / `from_bits`、Estrin 形式 Chebyshev 传递函数、2 步 Halley `cbrt`），仍零 `extern "C"`、4 模逐位一致。Wasm32 `wasm_smoke` 180,751 / 179,811 B（debug / `--release`）。

| Scenario | Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput / ns/op | Peak RSS | Speedup (vs `rust_color`) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| A 解析 + sRGB | `pion_css_color` | 42.549 | 40.855 | 46.664 | 146.91 MB/s · 208.37 ns/op | **2.51 MiB** | 0.96x |
|  | `rust_color` | **40.947** | 40.240 | 42.376 | 152.65 MB/s · 200.53 ns/op | 2.67 MiB | 1.00x (baseline) |
| B 4 段管线 | `pion_css_color` | 111.433 | 111.086 | 120.446 | 272.85 ns/op | **2.55 MiB** | 0.84x |
|  | `rust_color` | **93.553** | 92.509 | 93.616 | 229.07 ns/op | 2.86 MiB | 1.00x (baseline) |

如实说明：A 基本持平（0.96x），B 仍落后（0.84x，`color` 用 `f32` + 平台 `libm`，本包坚持纯 `f64` 逐位确定），已对接 `pionc` Wave L。以下为 `v0.1.0`（Wave 25）发布时的 Darwin arm64 数据，保留作历史记录。

参考实现：Rust Linebender [`color`](https://crates.io/crates/color) `=0.3.3`（`--release`，`f32` + 平台 `libm`，锁定 `Cargo.lock`，`bench/rust_bench`，记作 `rust_color`，为基线）。输入由 `bench/gen_corpus.py` 确定性生成 2,042 条 `color 0.3.3` 也接受的 CSS Color 4 颜色串（62,507 B：命名色、hex、`rgb()` / `hsl()` / `hwb()`、`lab()` / `lch()` / `oklab()` / `oklch()`、`color()` 各空间）。Scenario A 每条解析并转为 sRGB、钳位后累加，迭代 100 次（204,200 次，6,250,700 B）；Scenario B 对同一批颜色做 4 段转换 `sRGB → Oklch → Display-P3 → Lab → sRGB`，迭代 200 次（408,400 次）；两端 stdout 均为依赖计算结果的累加器摘要，防死代码消除。`sh packages/css_color/bench/run_bench.sh`（`scripts/bench_compare.py`，`--warmup 1 --rounds 5` 严格交替）；本表为 Wave 25 发布复测，同次 `STRICT=1 audit/run_audit.sh` 的 `bench` 段复测为 0.45x / 0.25x。

#### Scenario A：CSS Color 4 解析 + sRGB 转换（2,042 条 × 100，204,200 次，6,250,700 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_color`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_css_color`（`--release`，纯 Pion 软件 `f64`） | 66.646 | 66.390 | 67.075 | 93.79 | 326.38 | 2.36 MiB | 0.45x |
| `rust_color`（`0.3.3 --release`，`f32` + `libm`） | **29.791** | 29.613 | 30.059 | 209.81 | 145.89 | **2.23 MiB** | 1.00x (baseline) |

stdout 36 B，SHA-256 `c388997920336ccd903e0c995941b01604987512094f34bfe146c1521c8599fb`（两端全部轮次一致）。

#### Scenario B：4 段色彩空间管线 `sRGB → Oklch → Display-P3 → Lab → sRGB`（2,042 色 × 200，408,400 次）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_color`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_css_color`（`--release`，纯 Pion 软件 `f64`） | 296.204 | 295.065 | 299.662 | 725.28 | 2.56 MiB | 0.25x |
| `rust_color`（`0.3.3 --release`，`f32` + `libm`） | **74.826** | 74.063 | 75.912 | 183.22 | **2.30 MiB** | 1.00x (baseline) |

stdout 38 B，SHA-256 `24a5eb3e4f3021341d8fffe960b9616ab5544804029514e6c80e9c580af23288`（两端全部轮次一致）。Scenario B 无字节输入，不计 MB/s。

差分精度（`bench/diff_oracle.py`，基准前执行，仅含 `color 0.3.3` 接受的输入）：

| Suite | Cases | Max Float Error | Max 8-bit Error | Pass Rate |
| --- | ---: | ---: | ---: | ---: |
| 解析 + 空间转换（`Srgb` / `Oklab` / `DisplayP3`） | 2,042 | `9.3e-5` | `0 LSB` | `100.00%` 精确 |
| `color-mix()`（14 空间 + 4 种色相插值 + alpha 缩放） | 360 | `3.0e-6` | `1 LSB` | `100.00%` ≤ 1 LSB |
| Oklch 二分色域映射 | 160 | — | — | `160 / 160` 落入色域 |

如实说明：两项均落后 `color 0.3.3`——解析 + sRGB 转换 **0.45x**（包 README 修复时 0.43x），4 段管线 **0.25x**，峰值 RSS 略高（2.36 / 2.56 vs 2.23 / 2.30 MiB）。原因：本包全部超越函数（`pow` / `cbrt` / `sin` / `cos` / `atan2` / `sqrt`）以纯 Pion IEEE-754 软件 `f64` 实现、零 `extern "C"`，以换取 Native / Wasm32 debug / release 4 模逐位一致与对 ED 参考 ≤ 1e-9 的精度；`color` 以 `f32` 计算并调用平台 `libm`。Scenario B 每次转换都经过多次 `cbrt` / `pow` / `atan2` / `sin` / `cos`，差距大于以解析为主的 Scenario A。

红队：40 / 40 单测，`audit/` 与 `src/` 零改动；0 P0 + 2 P1 + 14 P2 全部修复。`STRICT=1 sh packages/css_color/audit/run_audit.sh`（全部 13 段）`AUDIT PASS (0 P0)`、0 OPEN、exit 0：`cases` 25 / 25 × 4 模；WPT 11,654 条向量 11,405 通过、247 条超出范围、2 条 `rec2020` 已知裁决差异、0 条无法解释；`determinism` 全部语料 + 1,424 例色域映射 + 228 个 DoS 炸弹 + 32,368 次 API 极值调用 4 模逐字节一致；`dos` 最坏 0.71 ms（Wasm32 1.50 ms）；`harness` 5 / 5 注入缺陷被捕获。`wasm_smoke` 4 模 stdout `62 B`，SHA-256 `74a7423765ce57c187e60dbb52669bd4d3fee96f6d1ebcba914c45546d1e5455`。

### cookie

#### `v0.1.1` 性能优化复测（Linux x86_64）

`sh packages/cookie/bench/run_bench.sh`（`warmup=1`、`rounds=5` 严格交替，stdout SHA-256 逐字节一致，差分 200 / 200 与 106 / 106 不变）。优化：单遍零分配 `Set-Cookie` 扫描（O(1) 属性分派 + 免装箱 IMF-fixdate 快路）；PSL 改为单块只读反向标签哈希字典树（26×26 ccTLD 直查表 + 4,096 槽 TLD 哈希 + 32,768 槽边哈希 + 去重标签池）。Wasm32 `wasm_smoke` 310 KiB（`v0.1.0` 448 KiB）。

| Scenario | Implementation | Median (ms) | Throughput / ns/op | Peak RSS | Speedup |
| --- | --- | ---: | ---: | ---: | ---: |
| A `Set-Cookie` 解析 | `pion_cookie` | 91.080 | 285.46 MB/s · 227.70 ns/op | **1.97 MiB** | 0.93x |
|  | `rust_cookie` `0.18.3` | **84.426** | 307.96 MB/s · 211.07 ns/op | 2.34 MiB | 1.00x (baseline) |
| B PSL 查找 | `pion_cookie` | **25.161** | 110.73 MB/s · 118.68 ns/op | **2.14 MiB** | **1.05x** |
|  | `rust_psl` `2.1.261` | 26.543 | 104.96 MB/s · 125.20 ns/op | 2.76 MiB | 1.00x (baseline) |

如实说明：PSL 查找反超（1.05x）；`Set-Cookie` 解析接近持平（0.93x，本包额外执行完整 RFC 6265bis 校验）。以下为 `v0.1.0`（Wave 26）发布时的 Darwin arm64 数据，保留作历史记录。

参考实现：Rust [`cookie`](https://crates.io/crates/cookie) `=0.18.3`（`--release`，记作 `rust_cookie`）与 [`psl`](https://crates.io/crates/psl) `=2.1.261`（`--release`，整张 PSL 在编译期生成 `match` 树，记作 `rust_psl`），锁定 `bench/rust/Cargo.lock`，两者分别为对应场景的基线。输入由 `bench/gen_data.py` 确定性生成：200 条只含两端语义重叠属性（`Expires` / `Max-Age` / `Domain` / `Path` / `Secure` / `HttpOnly` / `SameSite` / `Partitioned`、引号值、多 `=`、重复属性）的 `Set-Cookie` 头（13,000 B），以及 106 个 ASCII / Punycode 域名（Mozilla `test_psl.txt` 向量 + 常见 ICANN / Private / 通配符 / 例外 / IP，1,393 B）；各迭代 2,000 次。基准前先以 `iters=0` 逐行差分：`Set-Cookie` **200 / 200**、PSL **106 / 106**，0 分歧。两端 stdout 均为依赖解析结果的摘要，防死代码消除。`sh packages/cookie/bench/run_bench.sh`（`scripts/bench_compare.py`，`--warmup 1 --rounds 5` 严格交替）；本表为 Wave 26 发布复测，同次 `STRICT=1 audit/run_audit.sh` 的 `bench` 段复测为 0.49x / 0.21x，包 README 修复时为 0.51x / 0.22x。

#### Scenario A：RFC 6265bis `Set-Cookie` 解析（200 条 × 2,000，400,000 次，26,000,000 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_cookie`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_cookie`（`--release`） | 121.602 | 121.055 | 122.349 | 213.81 | 304.00 | **2.03 MiB** | 0.50x |
| `rust_cookie`（`0.18.3 --release`） | **60.322** | 59.099 | 60.989 | 431.02 | 150.80 | 2.30 MiB | 1.00x (baseline) |

stdout 67 B，SHA-256 `1d47970dd34f311281a9a1edefe14da268686e40c1f240c1265a6f6e94336efd`（两端全部轮次一致）。

#### Scenario B：Mozilla PSL 可注册域 + 公共后缀查找（106 域 × 2,000，212,000 次，2,786,000 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_psl`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_cookie`（`--release`，167.9 KiB 只读有序表二分） | 88.841 | 86.994 | 89.070 | 31.36 | 419.06 | **2.19 MiB** | 0.20x |
| `rust_psl`（`2.1.261 --release`，编译期 `match` 树） | **17.468** | 16.497 | 17.994 | 159.49 | 82.40 | 2.58 MiB | 1.00x (baseline) |

stdout 64 B，SHA-256 `cc25e7a528a65575e17713dee9c60da3799d06b35085150f88016f9cde06ca0a`（两端全部轮次一致）。

如实说明：两项均落后 Rust——`Set-Cookie` 解析 **0.50x**，PSL 查找 **0.20x**；峰值 RSS 两项均略低（2.03 / 2.19 vs 2.30 / 2.58 MiB）。原因：本包的解析器按 RFC 6265bis 完整执行 CTL 拒绝、4096 / 1024 B 上限、§5.1.1 cookie-date 算法、前缀校验与无效 `Path` / `SameSite` 回落，`cookie 0.18.3` 不做这些检查（审计差分中 3,922 例里 1,774 例因此不同，Pion 均与 draft-22 参考模型一致）；`psl` 把整张 PSL 编译进 Rust `match` 树（每次约 82 ns），本包把 10,472 条规则存为 167.9 KiB 不可变有序串 + 节点标志索引，每次匹配约 7.3 次二分（审计信息：按节点标志遍历可降到约 2.4 次），换来零启动分配、零模块级可变状态、Wasm32 release 457 KiB 与 Native / Wasm32 4 模逐字节一致，且查询前做 UTS #46 规范化与 Punycode，Unicode IDN 与 `xn--` 写法结果相同。

红队（独立 Opus，三轮复审后 `SIGN-OFF`）：15 / 15 单测，`audit/` 与 `src/` 零改动；0 P0 + 6 P1 + 12 P2 全部修复。`STRICT=1 sh packages/cookie/audit/run_audit.sh`（全部 13 段）`RESULT: clean`、0 P0、0 OPEN、exit 0：`cases` 28 / 28 × 4 模；参考模型对 parse 3,922 / date 4,027 / match 2,032 例与 jar 450 个场景 0 分歧（psl 31,499 例中 8 例为可接受的 fail-closed 拒绝）；`test_psl.txt` 77 / 77；内嵌表与钉住的 PSL `@763a4c200052` 10,472 条规则逐条一致；全部语料 + 15 个 DoS 炸弹 + API 极值扫描 4 模逐字节一致；`dos` 最坏 0.344 s（Wasm32 0.528 s）；`harness` 5 / 5 注入缺陷被捕获。`wasm_smoke` 4 模（native debug / native `--release` / wasm32 debug / wasm32 `--release`，524,792 / 673,416 / 467,637 / 468,077 B）stdout `189 B`，SHA-256 `0769a8149bcd31b944aee1db152d40abe8bd34ea02a29936ff9d5e93caf08c4a`（与包 README 一致）。

### opentype

#### `v0.1.1` 性能优化复测（Linux x86_64）

优化：零分配 `Face::parse`、流式简单 `glyf`、免装箱 `cmap` / `loca`。本轮只在 `Linux x86_64` 复测了 `synthetic_512.ttf`，Arial.ttf 未复测；Wasm32 `wasm_smoke` 92,288 / 92,015 B（debug / `--release`），SHA-256 前缀 `f8311f93f4000564` 4 模一致。

| Implementation | Median (ms) | Min (ms) | P95 (ms) | µs/op | Peak RSS | Speedup (vs `rust_ttf_parser`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_opentype`（`--release`） | 4.466 | 4.098 | 4.741 | 22.33 | **10.90 MiB** | 0.67x |
| `rust_ttf_parser`（`0.25.1 --release`，LTO） | **2.988** | 2.772 | 3.342 | 14.94 | 11.29 MiB | 1.00x (baseline) |

stdout SHA-256 `743e55b9beb82d9cda6edd244071c1bfac6f1f34b38520bbd4ad4aae3928f3f7`（两端全部轮次一致）。如实说明：仍落后（0.67x；`v0.1.0` Darwin arm64 为 0.79x，跨平台比值不可直接比较），已通过反汇编对接 `pionc` Wave L。以下为 `v0.1.0`（Wave 27）发布时的 Darwin arm64 数据，保留作历史记录。

参考实现：Rust [`ttf-parser`](https://crates.io/crates/ttf-parser) `0.25.1`（`--release`，`opt-level = 3`、`lto = true`、`codegen-units = 1`，记作 `rust_ttf_parser`），锁定 `bench/rust_bench/Cargo.lock`。环境：Apple M5 Max (Darwin arm64)，`pionc 0.1.0`，`--release`。负载：每次迭代惰性 `Face::parse` + 256 次 `cmap` / `hmtx` 查询 + 64 个 `glyf` 轮廓，共 200 次；`Face::parse` 只触及被查询的表，因此报告单次迭代耗时（µs/op）而非整文件 MB/s（表中 Throughput 为 bench_compare 按整文件字节数折算的名义值，仅供参考）。输入：系统字体在原位只读（不复制、不提交），另由 `bench/gen_fallback_font.py` 确定性生成 512 字形 2 轴可变字体 `synthetic_512.ttf`（22,796 B）作为无系统字体环境的兜底。基准前先做逐项差分（TTC 面数、`head` / `hhea` / `OS/2` / `post`、全 Unicode `cmap` 摘要、全 `hmtx` 摘要、`gid < 256` 字偶对矩阵、全 `glyf` 包围盒、`gid < 512` 轮廓命令流、`fvar` 轴表）：**8 / 8** 字体面（`synthetic_512.ttf`、Arial、Georgia、Times New Roman、Courier New、Helvetica TTC 面 0 / 1、SFNS 可变字体）0 分歧。`sh packages/opentype/bench/run_bench.sh`（`scripts/bench_compare.py`，`--warmup 1 --rounds 5` 严格交替）；本表为 Wave 27 发布复测，同次 `STRICT=1 audit/run_audit.sh` 的 `bench` 段复测为 0.61x / 0.74x，包 README 记为 0.62x / 0.70x（测试时本机有其他并发负载，比值有数个百分点波动）。

#### Scenario A：Arial.ttf（3,381 字形，200 次，154,647,200 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | µs/op | Peak RSS | Speedup (vs `rust_ttf_parser`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_opentype`（`--release`） | 17.542 | 15.827 | 17.757 | 8815.93 | 87.71 | 3.44 MiB | 0.56x |
| `rust_ttf_parser`（`0.25.1 --release`，LTO） | **9.860** | 9.422 | 10.841 | 15684.43 | 49.30 | **2.72 MiB** | 1.00x (baseline) |

stdout 45 B，SHA-256 `844d1e676bcb6b0bf0569fb430e6ab7f76fc845c5350445de896495bc37f5b7c`（两端全部轮次一致）。

#### Scenario B：`synthetic_512.ttf`（512 字形 2 轴可变字体，200 次，4,559,200 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | µs/op | Peak RSS | Speedup (vs `rust_ttf_parser`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_opentype`（`--release`） | 12.215 | 11.072 | 13.346 | 373.24 | 61.08 | 2.00 MiB | 0.79x |
| `rust_ttf_parser`（`0.25.1 --release`，LTO） | **9.698** | 8.500 | 12.575 | 470.14 | 48.49 | 2.00 MiB | 1.00x (baseline) |

stdout 43 B，SHA-256 `743e55b9beb82d9cda6edd244071c1bfac6f1f34b38520bbd4ad4aae3928f3f7`（两端全部轮次一致）。

如实说明：两项均落后 Rust——Arial **0.56x**、`synthetic_512` **0.79x**；Arial 峰值 RSS 略高（3.44 vs 2.72 MiB），合成字体持平。审计 `dos` 段另对 19 个畸形字体炸弹计时：本包 native 最坏 21 ms、Wasm32 最坏 50 ms，`ttf-parser` 在其中 2 个（`diamond_16e8` 复合字形菱形引用、`cmap_many_records` 900 条别名编码记录）上超时（> 10 s）。

红队（独立 Opus，多轮复审后 `SIGN-OFF`）：33 / 33 单测；0 P0 + 2 P1 + 12 P2 全部修复。`STRICT=1 sh packages/opentype/audit/run_audit.sh` `AUDIT PASS (0 P0)`、0 OPEN、exit 0：`cases` 16 / 16 × 4 模；152 个合成字体与 553 个系统字体面对 `ttf-parser 0.25.1` / `skrifa 0.44.0` 0 条未归因分歧；20,000 + 1,600 个变异输入 4 模一致无崩溃；19 个炸弹全部在预算内；`harness` 5 / 5 注入缺陷被捕获。`wasm_smoke` 4 模（native debug / native `--release` / wasm32 debug / wasm32 `--release`，125,592 / 141,784 / 79,678 / 80,092 B）stdout `66 B`，SHA-256 `c6ff6601c00f35604a1d44c21c8301f64a0ac68b62ac33594ae0ec0b168e2cda`（与包 README 一致）。

### hls

参考实现：Rust [`m3u8-rs`](https://crates.io/crates/m3u8-rs) `6.0.1`（`--release --locked`，记作 `rust_m3u8_rs`），锁定 `bench/rust_bench/Cargo.lock`。环境：Apple M5 Max (Darwin arm64)，`pionc 0.1.0`，`--release`。`m3u8-rs` 是宽松解析器而非校验器，Rust 端自行计算隐式字节范围偏移；两端输出相同字段子集的摘要。差分（`bench/diff_oracle.py`）：200 个合成合法 Master、Media（VOD / EVENT、显式与隐式 `BYTERANGE`、`KEY`、`MAP`、`DISCONTINUITY`）与 LL-HLS 播放列表，**0 / 2,350** 字段记录偏差。

#### 主语料：`bench/gen_corpus.py`（70 个播放列表 × 50 次，3,500 次解析，21,627,600 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_m3u8_rs`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_hls`（`--release`） | **97.242** | 96.304 | 98.990 | 222.41 | 27783.31 | 4.03 MiB | **1.39x** |
| `rust_m3u8_rs`（`6.0.1 --release`） | 134.893 | 134.446 | 136.028 | 160.33 | 38540.90 | **3.52 MiB** | 1.00x (baseline) |

stdout 71 B，SHA-256 `79b0e9cdc47d0b92698be972697b6d660bd8896edbf6cfc2f20e08b790d3bcce`（两端全部轮次一致）。

#### 现实语料：`audit/diff/altbench.py`（60 个播放列表 × 5 次，300 次解析，42,287,085 B）

长绝对 URL、每个分片带 `EXT-X-PROGRAM-DATE-TIME`、每 10 个分片 AES-128 密钥轮换（含 `IV`）、显式字节范围与更大的 Master；只使用两端处理一致的特性。

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_m3u8_rs`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_hls`（`--release`） | 126.932 | 126.468 | 130.474 | 333.15 | 423106.53 | 27.44 MiB | 0.91x |
| `rust_m3u8_rs`（`6.0.1 --release`） | **115.993** | 114.931 | 118.008 | 364.57 | 386641.67 | **13.77 MiB** | 1.00x (baseline) |

SHA-256 `5435f14cac58923a0ea773283d88c4212c0bd043e4e3d5f1150582c4e6a482e4`（两端全部轮次一致）。

如实说明：主语料领先 **1.39x**，峰值 RSS 略高（4.03 vs 3.52 MiB）；现实语料落后（**0.91x**），峰值 RSS 约为 Rust 的 2 倍（27.44 vs 13.77 MiB），原因是本包执行完整 RFC 8216bis 严格校验、ISO 8601 日期校验并保留逐分片元数据，而 `m3u8-rs` 不做这些校验。包 README 记录的上一次测量为主语料 1.35x、现实语料 0.84x，与本次同机复测方向一致。

红队（独立 Opus，多轮复审后 `SIGN-OFF`）：13 / 13 单测；1 P0 + 6 P1 + 14 P2 共 21 项全部修复。`STRICT=1 sh packages/hls/audit/run_audit.sh` `no open findings`、exit 0：红队 + 对照用例 28 / 28 × 4 模；4,280 个输入（260 命名 + 4,020 种子与变异）对独立 RFC 8216bis 参考模型 0 条未解释偏差；命名、变异、API 与 DoS 输出 4 模逐字节一致；18 个 DoS 炸弹在 native 与 Wasm32 `--release` 上全部在预算内；5 / 5 注入缺陷被捕获。`wasm_smoke` 4 模（native debug / native `--release` / wasm32 debug / wasm32 `--release`）stdout SHA-256 `ccb403999c3dd751365666e2813bb49a01ea55e6fd3bfe0c34a52f4ebb4fb933`（与包 README 一致），Wasm32 debug / `--release` 实测 239,459 / 237,733 B。

### dash

参考实现：Rust [`dash-mpd-core`](https://crates.io/crates/dash-mpd-core) `=0.1.0`（`dash-mpd 0.21.0` 的核心 MPD 解析 crate，`--release --locked`，记作 `rust_dash_mpd`），锁定 `bench/rust_bench/Cargo.lock`。环境：Apple M5 Max (Darwin arm64)，`pionc 0.1.0`（`AFK-surf/pion@1e609a5`），`--release`；发布复测时机器负载较高（load average ≈ 19）。`dash-mpd-core` 是宽松解析器，不做 XML 1.0 与 xs 词法严格校验；两端输出相同字段子集的摘要。差分（`sh packages/dash/bench/run_bench.sh` 的 parity 段，`iters=0`）：60 个合成 MPD（15 个静态 `SegmentBase`、15 个动态 `SegmentTemplate` + `SegmentTimeline`、15 个多 `Period` Widevine / PlayReady `cenc:pssh` DRM、15 个 `SegmentList`）在 `MPD` / `Period` / `AdaptationSet` / `Role` / `ContentProtection` / `SegmentTemplate` / `SegmentTimeline` / `Representation` / `SegmentBase` / `SegmentList` 上逐字段比对，**60 / 60 一致，0 偏差**。

#### 主语料：`bench/gen_data.py`（60 个 MPD × 200 次，12,000 次解析，23,996,400 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_dash_mpd`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_dash`（`--release`） | **212.539** | 189.593 | 226.348 | 112.90 | 17711.61 | **2.94 MiB** | **1.30x** |
| `rust_dash_mpd`（`0.1.0 --release`） | 277.300 | 247.499 | 284.851 | 86.54 | 23108.36 | 8.61 MiB | 1.00x (baseline) |

stdout 54 B，SHA-256 `a3b2d1251c237963f906d078a0d9db5daf1b579f080af22dc3753e1412cae7ba`（两端全部轮次一致）。

#### 现实语料：`audit/diff/altbench.py`（12 个 MPD，1,078,211 B）

多 `Period` 插播广告、Widevine + PlayReady `pssh`、2 小时 `SegmentTimeline`、带令牌的长 URL；由 `STRICT=1 sh packages/dash/audit/run_audit.sh` 的 `bench` 段产出。

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_dash_mpd`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_dash`（`--release`） | **334.877** | 318.330 | 449.944 | 64.39 | 1395321.00 | **9.80 MiB** | **1.18x** |
| `rust_dash_mpd`（`0.1.0 --release`） | 395.973 | 386.542 | 438.451 | 54.46 | 1649887.85 | 15.39 MiB | 1.00x (baseline) |

SHA-256 `8491d0142aa2faeb74a3f6c6b6e82a44ef9042b0caf4762d4b367042c3aea3d8`（两端全部轮次一致）。

如实说明：两组语料均领先且峰值 RSS 更低（主语料 2.94 vs 8.61 MiB，现实语料 9.80 vs 15.39 MiB），但 `pion_dash` 的 P95 在现实语料上高于 Rust（449.944 vs 438.451 ms），绝对吞吐也明显低于包 README 记录的低负载测量（131.13 MB/s、1.31x）。本次为高负载下的同机复测，审计 `bench` 段同时复测主语料为 1.35x / 111.6 MB/s；红队 `SIGN-OFF` 记录的低负载测量为主语料 1.39x、现实语料 1.96x，倍率随负载波动，方向一致。

红队（独立 Opus，多轮复审后 `SIGN-OFF`）：26 / 26 单测；1 P0 + 6 P1 + 11 P2 共 18 项全部修复。`STRICT=1 sh packages/dash/audit/run_audit.sh` `no open findings`、exit 0：红队 + 对照用例 28 / 28 × 4 模；2,225 个 MPD（225 命名 + 2,000 种子与变异）与 387 个 API 向量对独立参考模型 0 条未解释偏差；XML 层对 `pyexpat` 0 条分歧；命名、变异、API 与 `format_mpd` 输出 4 模逐字节一致；36 / 36 个 DoS 炸弹在 native 与 Wasm32 `--release` 上全部在预算内；5 / 5 注入缺陷被捕获。`wasm_smoke` 4 模（native debug / native `--release` / wasm32 debug / wasm32 `--release`）stdout SHA-256 `2ce81a010a29ef5fc9e0715fb3a1c7af049a3ebea6ed2c41549a1b08074ec625`（与包 README 一致），Wasm32 debug / `--release` 实测 226,079 / 219,335 B。

### lepton

参考实现：Rust [`lepton_jpeg`](https://crates.io/crates/lepton_jpeg) `0.5.8`（`--release`，`DEFAULT_THREAD_POOL` 多线程，记作 `rust_lepton_jpeg`）。`v0.1.1` 已全量对齐 Dropbox / Microsoft Lepton v1（`0xCF 0x84`）wire 格式，支持 Rust ↔ Pion 双向（含多线程多分区）逐字节 SHA-256 互读。环境：Linux `x86_64`，`pionc 0.1.0`（`--release`），`rustc 1.100.0`。由 `sh packages/lepton/bench/run_bench.sh`（`scripts/bench_compare.py`，`--warmup 1 --rounds 5` 严格交替）生成确定性 512×512 基线 RGB（`SOF0`，50,288 B）与渐进式灰度（`SOF2`，44,142 B）JPEG；每轮向 stdout 输出还原后的完整 JPEG 字节流并与原图 SHA-256 逐字节比对一致。

#### Baseline 512×512 RGB JPEG (`SOF0`, 50,288 B) 往返 ×10（502,880 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_lepton_jpeg`) | Compressed Size |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_lepton`（`--release`，单线程） | 492.906 | 431.986 | 518.083 | 1.02 | 9.15 MiB | 0.18x | **36,325 B (−27.77%)** |
| `rust_lepton_jpeg`（`0.5.8 --release`，多线程） | **90.721** | 84.685 | 92.255 | **5.54** | **6.70 MiB** | 1.00x (baseline) | 36,349 B (−27.72%) |

stdout 50,288 B，SHA-256 `7e9035d180b1c0be324c85c16b4048a7500c10b2c65d71e11ac903945216689d`（两端全部轮次与原图逐字节一致）。

#### Progressive 512×512 Luma JPEG (`SOF2`, 44,142 B) 往返 ×10（441,420 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_lepton_jpeg`) | Compressed Size |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_lepton`（`--release`，单线程） | 338.301 | 333.371 | 363.444 | 1.30 | 7.94 MiB | 0.27x | **32,523 B (−26.32%)** |
| `rust_lepton_jpeg`（`0.5.8 --release`，多线程） | **92.803** | 84.010 | 104.691 | **4.76** | **6.00 MiB** | 1.00x (baseline) | 32,551 B (−26.26%) |

stdout 44,142 B，SHA-256 `ae6a32d2b290b90721081c6723ac8e17660aaaf467d279735d59fe5e2b11839d`（两端全部轮次与原图逐字节一致）。

#### Baseline 512×512 RGB JPEG (`SOF0`, 50,288 B) 解码 ×10（502,880 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_lepton_jpeg`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_lepton`（`--release`，单线程） | 134.210 | 131.944 | 146.237 | 3.75 | 6.34 MiB | 0.32x |
| `rust_lepton_jpeg`（`0.5.8 --release`，多线程） | **43.144** | 40.404 | 48.908 | **11.66** | **5.36 MiB** | 1.00x (baseline) |

stdout 50,288 B，SHA-256 `7e9035d180b1c0be324c85c16b4048a7500c10b2c65d71e11ac903945216689d`（两端全部轮次与原图逐字节一致）。

如实说明：单线程纯 Pion `lepton` 对齐 Dropbox Lepton v1（`0xCF 0x84`）后实现与 Rust `lepton_jpeg 0.5.8` 100% 双向线格式互通（含多线程多分区 `HH >= 2`），压缩率略优于多线程 Rust（基线 −27.77% vs −27.72%，渐进 −26.32% vs −26.26%），吞吐为多线程 SIMD Rust 的 `0.18x`–`0.32x`。`wasm_smoke` 4 模（native debug / native `--release` / wasm32 debug / wasm32 `--release`）输出 `lepton_wasm_smoke: OK checks=4 base=202 prog=1193 fnv64=16628512372661904470` 全部一致。

### bzip2

参考实现：Rust [`bzip2`](https://crates.io/crates/bzip2) `0.6.1`（锁定 `libbz2-rs-sys` `=0.2.7` 后端，`--release`，记作 `rust_bzip2`；编码器金标测试另对齐 `libbz2-rs-sys 0.2.3`）。环境：Intel Xeon Platinum 8581C（`Linux x86_64`），`pionc 0.1.0 (amd64_sysv, self-hosted)` `--release`，`rustc 1.96.0`。`sh packages/bzip2/bench/run_bench.sh`（`scripts/bench_compare.py`，`--warmup 1 --rounds 5` 严格交替）。输入为确定性生成的 768 KiB（`786,432 B`）结构化 JSON/HTTP 日志语料；基准前先做全量字节 SHA-256 校验，压缩输出（`786,432 B → 34,946 B`，`sha256:d4cb2a2a092f2c02...`）与解压输出（`34,946 B → 786,432 B`，`sha256:ea091dc1e46ec9ab...`）两端均逐字节一致。

#### 1. L6 压缩（768 KiB × 3 = 2,359,296 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_bzip2`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_bzip2`（`--release`） | 656.495 | 518.935 | 1252.113 | 3.59 | 15.34 MiB | 0.41x |
| `rust_bzip2`（`0.6.1 --release`） | **269.012** | 259.422 | 386.063 | 8.77 | **7.77 MiB** | 1.00x (baseline) |

stdout 98 B，SHA-256 `07e5114911044ec15c475eca5f1bf25c341775bb97a9827a93c381a2c735b725`（两端全部轮次一致）。

#### 2. L6 解压（768 KiB × 10 = 7,864,320 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_bzip2`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_bzip2`（`--release`） | 267.268 | 220.058 | 348.702 | 29.42 | 8.79 MiB | 0.68x |
| `rust_bzip2`（`0.6.1 --release`） | **182.432** | 150.926 | 224.205 | 43.11 | **6.46 MiB** | 1.00x (baseline) |

stdout 94 B，SHA-256 `ccde469114e3ca2cddabfae68d2ee9c68bdea42889495e9d4119e3960495cff2`（两端全部轮次一致）。

如实说明：两项均落后 Rust——L6 压缩 **0.41x**（主要在 BWT 块排序内循环，Peak RSS 15.34 vs 7.77 MiB），L6 解压 **0.68x**（Peak RSS 8.79 vs 6.46 MiB）。12 / 12 单测通过；`wasm_smoke` 4 模（native debug / native `--release` / wasm32 debug / wasm32 `--release`）stdout SHA-256 `3e8ba80c873e78ff09aa9f9cdc8c6dde0b9aeb3ecc48890e141b6594a6594de4` 逐字节一致。

### preflate

参考实现：Rust [`preflate-rs`](https://crates.io/crates/preflate-rs) `0.7.6`（`--release`，记作 `rust_preflate_rs`）。环境：Linux x86_64（AMD Ryzen 7 PRO 8845HS），`pionc 0.1.0 --release`。负载：由 `sh packages/preflate/bench/run_bench.sh` 确定性生成 `964,166 B`（~942 KiB）合成重复结构化 JSON/日志明文语料，经 Python `zlib`（`wbits=-15`）压缩为 L1 / L6 / L9 原始 DEFLATE 流；每轮执行 `3` 次完整 `analyze` + `reencode` 往返（共处理 `2,892,498 B` 明文），并将重建的原始 DEFLATE 流写至 stdout，由 `scripts/bench_compare.py`（`--warmup 1 --rounds 5`，严格交替）强制校验与原始 DEFLATE 流 SHA-256 逐字节一致。

#### zlib L1（186,902 B DEFLATE，× 3 = 2,892,498 B 明文）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Corrections | Speedup (vs `rust_preflate_rs`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion`（`--release`） | 90.985 | 87.427 | 100.869 | 31.79 | **7.04 MiB** | 57 B (0.03%) | 0.51x |
| `rust_preflate_rs`（`0.7.6 --release`） | **46.661** | 46.158 | 47.482 | 61.99 | 7.56 MiB | **28 B** (0.01%) | 1.00x (baseline) |

stdout `186,902 B`，SHA-256 `751431aadfa8321968d213859d618ed38f5c3a45b1fc97b5ae668770d5254a18`（与原始 DEFLATE 及两端全部轮次逐字节一致）。

#### zlib L6（151,737 B DEFLATE，× 3 = 2,892,498 B 明文）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Corrections | Speedup (vs `rust_preflate_rs`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion`（`--release`） | 164.980 | 159.876 | 176.674 | 17.53 | **6.96 MiB** | **46 B** (0.03%) | 0.50x |
| `rust_preflate_rs`（`0.7.6 --release`） | **82.277** | 80.235 | 101.630 | 35.16 | 7.59 MiB | 7,166 B (4.72%) | 1.00x (baseline) |

stdout `151,737 B`，SHA-256 `d2c58f601a6a2bdbd1f893c5de3a42f1f17f587069d11f0f5780b6d5321025eb`（与原始 DEFLATE 及两端全部轮次逐字节一致）。

#### zlib L9（136,769 B DEFLATE，× 3 = 2,892,498 B 明文）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Corrections | Speedup (vs `rust_preflate_rs`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion`（`--release`） | 468.736 | 447.986 | 566.958 | 6.17 | **6.87 MiB** | **46 B** (0.03%) | 0.24x |
| `rust_preflate_rs`（`0.7.6 --release`） | **112.447** | 108.326 | 157.295 | 25.72 | 7.38 MiB | 8,744 B (6.39%) | 1.00x (baseline) |

stdout `136,769 B`，SHA-256 `8ca8b1c8a544151b6295829abddef3f9deef3af7a9d361096e9766ff46af4d20`（与原始 DEFLATE 及两端全部轮次逐字节一致）。

如实说明：吞吐方面三档均落后 Rust `preflate-rs 0.7.6`（L1 **0.51x**、L6 **0.50x**、L9 **0.24x**），主要差距在于纯 Pion 标量哈希链查找在深链（L6 / L9）上的循环开销；峰值 RSS 三档均略低于 Rust（**6.87–7.04 MiB** vs 7.38–7.59 MiB）；修正流紧凑度方面，在该合成重复 JSON 日志语料上 L6 / L9 仅 **46 B**（0.03%），分别比 `preflate-rs` 的 7,166 B / 8,744 B 小 **155.8×** 与 **190.1×**（L1 为 57 B vs 28 B；真实异构语料下的压缩比会随上游压缩器家族与熵分布变化）。`wasm_smoke` 4 模（native debug / native `--release` / wasm32 debug / wasm32 `--release`）stdout `318 B`，SHA-256 `d8af29f4fc481ddc1bc36529945e7df6d1c5ec86e80c724da7933ddc3244753f` 逐字节一致。

### idna

#### `v0.1.1` 性能优化复测（Linux x86_64）

`scripts/bench_compare.py`（`--warmup 1 --rounds 5` 严格交替，stdout SHA-256 逐字节一致），200 域名 × 200 次 × (`to_ascii` + `to_unicode`) = 80,000 次。Wasm32 `wasm_smoke` 71,499 / 71,725 B（debug / `--release`）。

| Corpus | Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Speedup (vs `rust_idna`) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 多语种 IDN | `pion_idna` | **15.795** | 15.599 | 16.412 | 41.09 | 197.44 | **1.04x** |
|  | `rust_idna` `1.1.0`（LTO） | 16.471 | 16.281 | 16.863 | 39.40 | 205.89 | 1.00x (baseline) |
| 2 真实浏览器流量 | `pion_idna` | **6.996** | 6.692 | 7.192 | 103.21 | 87.45 | **1.05x** |
|  | `rust_idna` `1.1.0`（LTO） | 7.342 | 7.314 | 7.991 | 98.34 | 91.77 | 1.00x (baseline) |

stdout SHA-256：语料 1 `2c0f91c034c05db0125d616d557f0925e75817cb9684987aaf23452853673d1b`，语料 2 `fe08124d195da1027bb2c0a777a7085590492f2f1343a6502de21720e6127528`。Peak RSS 本节点 `/usr/bin/time` 未报告。以下为 `v0.1.0`（Wave 30）发布时的 Darwin arm64 数据，保留作历史记录。

参考实现：Rust [`idna`](https://crates.io/crates/idna) `=1.1.0`（`--release`，LTO，记作 `rust_idna`），锁定 `bench/rust_bench/Cargo.lock`。环境：Apple M5 Max (Darwin arm64)，`pionc 0.1.0`（`AFK-surf/pion@1e609a5`），`--release`；`sh packages/idna/bench/run_bench.sh` 复测时 load average ≈ 6。工作量：每组 200 个域名 × 200 次，每次 `to_ascii` + `to_unicode`，共 80,000 次操作。差分先行：`bench/run_bench.sh` 的 258 例全选项差分语料（`url` 与 `strict_hyphens` 两组选项，`to_ascii` 输出 + `to_unicode` 有效性与输出）对 Rust `idna 1.1.0` **258 / 258 逐字节一致、0 偏差**。

#### 语料 1：多语种 IDN（100% IDN / Punycode / NFD / 全角，649,000 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_idna`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_idna`（`--release`） | 77.321 | 60.707 | 108.474 | 8.39 | 966.52 | 2.48 MiB | 0.34x |
| `rust_idna`（`1.1.0 --release`，LTO） | **26.143** | 21.885 | 63.289 | 24.82 | 326.79 | **2.17 MiB** | 1.00x (baseline) |

stdout 88 B，SHA-256 `2c0f91c034c05db0125d616d557f0925e75817cb9684987aaf23452853673d1b`（两端全部轮次一致）。

#### 语料 2：真实浏览器流量（70% ASCII / 30% IDN 与 Punycode，722,000 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_idna`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_idna`（`--release`） | 24.835 | 23.967 | 28.221 | 29.07 | 310.44 | 2.48 MiB | 0.79x |
| `rust_idna`（`1.1.0 --release`，LTO） | **19.740** | 18.999 | 20.335 | 36.58 | 246.75 | **2.11 MiB** | 1.00x (baseline) |

stdout 89 B，SHA-256 `fe08124d195da1027bb2c0a777a7085590492f2f1343a6502de21720e6127528`（两端全部轮次一致）。

如实说明：两组语料均落后 Rust `idna 1.1.0`，峰值 RSS 也略高（2.48 vs 2.11–2.17 MiB）。语料 1 本次复测抖动较大（两端 P95 均明显高于中位数）；同次发布中 `STRICT=1 sh packages/idna/audit/run_audit.sh` 的 `bench` 段独立复测为语料 1 **0.43x**（46.549 vs 19.796 ms）、语料 2 **0.70x**（16.952 vs 11.828 ms），包 README 记录为 0.46x / 0.71x。审计的第二语料 `audit/diff/altbench.py`（200 个 63 字节长标签、NFD 密集、A-label 为主、含 Bidi）为 **0.35x**（104.750 vs 36.581 ms，SHA-256 `08a305845bd57fa3e8af4d4f379eb8cd33335cb4f296a3aecdb4ce36399159b5`，REPORT.md `INFO-8`）。差距主要来自纯 Pion 标量 UTF-8 / NFC / 映射表查找与每个标签的 `String` 分配，Rust 侧为 ICU4X 预编译 trie 与 ASCII 快路径。`display_domain` / `skeleton`（UTS #39 防同形异义）无 Rust 对等实现，审计内仅测 Pion 自身：`display_domain_default` 519–1,937 ns/op、`skeleton` 726–801 ns/op。

红队（独立 Opus，多轮复审后 `SIGN-OFF`）：31 / 31 单测；6 P1 + 11 P2 共 17 项全部修复。`STRICT=1 sh packages/idna/audit/run_audit.sh` `no open findings`、exit 0：红队 + 对照用例 33 / 33 × 4 模；独立 Python 参考模型 191,710 项与 Rust `idna 1.1.0` 40,360 项检查 0 条未解释偏差；10,090 个输入的 `bidiSkeleton` 与完整 UAX #9 16.0 参考模型 100% 一致；20 / 20 个 DoS 炸弹在 native 与 Wasm32 `--release` 上全部在预算内（最坏 1 MB `skeleton` native 0.035 s / Wasm32 0.084 s）；7 / 7 注入缺陷被对照用例捕获。

### structured_fields

#### `v0.1.1` 性能优化复测（Linux x86_64）

`sh packages/structured_fields/bench/run_bench.sh`（`--warmup 1 --rounds 5` 严格交替，stdout SHA-256 逐字节一致）。优化：零拷贝 `code_unit_at` / `slice` 解析、64 位位掩码字符分类、仅错误路径做 ASCII 扫描、`StringBuilder` 直写整数 / 小数 / 字符串。

| Corpus | Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_sfv`) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 真实浏览器请求头 | `pion` | **73.620** | 69.908 | 89.881 | 96.51 | 613.50 | 2.09 MiB | **1.03x** |
|  | `rust_sfv` `0.16.1` | 76.044 | 68.881 | 81.949 | 93.43 | 633.70 | 2.09 MiB | 1.00x (baseline) |
| 2 复杂嵌套 | `pion` | 99.589 | 87.863 | 111.735 | 71.86 | 1,556.08 | **2.07 MiB** | 0.91x |
|  | `rust_sfv` `0.16.1` | **90.799** | 82.730 | 119.072 | 78.81 | 1,418.73 | 2.15 MiB | 1.00x (baseline) |

stdout SHA-256：语料 1 `02d5fdad1e5bb9ddbb8dd72577d8ae8f8ce158884a7db93a1805b2c83207c5a6`，语料 2 `3debee67da84f79a28a8d51b9cbe60f1244b60f54b8d4c76aebb64d085bd2972`。如实说明：语料 2 剩余约 9% 差距来自 AST 节点逐个堆分配与引用计数（Rust 为扁平按值 `Vec` / `IndexMap`）。以下为 `v0.1.0`（Wave 31）发布时数据，保留作历史记录。

参考实现：Rust [`sfv`](https://crates.io/crates/sfv) `=0.16.1`（`--release`，记作 `rust_sfv`），锁定 `bench/rust_bench/Cargo.lock`。环境：`Linux x86_64`（16 核共享机器，复测时 load average ≈ 8），`pionc 0.1.0`（abi `pionc-v0.19`），`--release`，`rustc 1.100.0`；`sh packages/structured_fields/bench/run_bench.sh`（`scripts/bench_compare.py --warmup 1 --rounds 5`，严格交替）。差分先行：`bench/run_bench.sh` 的 251 个官方 `httpwg/structured-field-tests` 核心向量（解析 + 序列化）对 Rust `sfv 0.16.1` **251 / 251 逐字节一致、0 偏差**。

#### 语料 1：真实浏览器请求头（24 种 × 5,000 = 120,000 次解析 + 序列化，7,105,000 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_sfv`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion`（`--release`） | 176.599 | 163.442 | 204.919 | 40.23 | 1,471.66 | **2.08 MiB** | 0.37x |
| `rust_sfv`（`0.16.1 --release`） | **65.457** | 62.618 | 85.683 | 108.54 | 545.48 | 2.18 MiB | 1.00x (baseline) |

stdout 64 B，SHA-256 `02d5fdad1e5bb9ddbb8dd72577d8ae8f8ce158884a7db93a1805b2c83207c5a6`（两端全部轮次一致）。

#### 语料 2：复杂嵌套 RFC 9651（16 种 × 4,000 = 64,000 次解析 + 序列化，7,156,000 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_sfv`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion`（`--release`） | 176.204 | 167.680 | 187.038 | 40.61 | 2,753.19 | **2.03 MiB** | 0.47x |
| `rust_sfv`（`0.16.1 --release`） | **82.094** | 77.955 | 87.141 | 87.17 | 1,282.72 | 2.20 MiB | 1.00x (baseline) |

stdout 64 B，SHA-256 `3debee67da84f79a28a8d51b9cbe60f1244b60f54b8d4c76aebb64d085bd2972`（两端全部轮次一致）。

如实说明：两组语料均落后 Rust `sfv 0.16.1`，峰值 RSS 略低（2.03–2.08 vs 2.18–2.20 MiB）。同次发布中 `STRICT=1 sh packages/structured_fields/audit/run_audit.sh` 的 `bench` 段独立复测为语料 1 **0.36x**（182.489 vs 65.547 ms）、语料 2 **0.52x**（173.430 vs 89.921 ms），包 README 记录为 0.39x / 0.44x；共享机器负载会让比值浮动。差距主要来自纯 Pion 对每个 token / key 分配独立 `String`，Rust 侧在解析时使用零拷贝字节切片与 `IndexMap`。

红队（独立 Opus，`SIGN-OFF` 于 `aae61ca`）：30 / 30 单测；2 P2 全部修复（0 P0 / 0 P1）。`STRICT=1 sh packages/structured_fields/audit/run_audit.sh` `OPEN findings: none`、exit 0：红队 + 对照用例 14 / 14 × 4 模；官方 `httpwg/structured-field-tests` 全部 20 个文件 1,607 / 1,607 解析 + 553 / 553 序列化；24,857 个解析输入与 5,254 个序列化 AST 对独立参考模型与 Rust `sfv 0.16.1` 0 条未解释分歧；30 / 30 个 DoS 炸弹在 native 与 Wasm32 `--release` 上全部在预算内（最坏 1 M 不同键字典 native 1.27 s / 367 MiB、Wasm32 1.67 s）；15 / 15 注入缺陷被对照用例捕获。

### Unicode 16.0.0 normalization and properties

#### `unicode_props` 0.1.2 on Pion `28ddda31`

The generated trie and extension pool index the same 171-entry static `ImmArray[Script]`.
Removing the five early returns from each Script name method lets the compiler lower the dense matches to indexed loads.
On this ELF build the static array symbol is in `.data`.
The category-only probe retained no Script symbols and its full `.rodata` grew by 32 bytes, from 26,824 to 26,856 bytes (+0.12%).
The Wasm32 probe shrank from 29,981 to 29,264 bytes (−2.39%), including a 24,234-byte data section. It was byte-identical to a build with the Script and extension sources removed.
All three properties agreed with Unicode 16.0.0 across 1,114,112 codepoints.

A is 0.1.1 on `ecd99e6d`, B is 0.1.2 on `28ddda31`, and R is Rust 1.100.0 with `unicode-general-category` 1.1.0 and `unicode-script` 0.5.7 (LTO).
A/B includes both the package changes and three compiler commits.
Each of 24 rounds used 600 passes over the UTF-32LE input from `scripts/bench_unicode.py`, counting three property queries per codepoint.
All four R/B lower bounds exceed one. Long combining went from 0.9254× to 1.3059× Rust.

See the [measurement method](#pion_rev-regression-checks-on-6812481b) for the paired log ratios and one-sided bounds.
Cells show median/min/p95 ms · ns/op · MB/s · peak RSS in MB. A dash means no byte denominator.

| Case | A | B | R | R/B | A/B | R/A | SHA-256 prefix |
|---|---|---|---|---|---|---|---|
| ascii | 136.539/120.152/203.584 · 11.67 · 114.25 · 2.08 | 104.729/92.181/168.725 · 8.95 · 148.96 · 2.08 | 250.273/215.840/381.290 · 21.39 · 62.33 · 2.30 | 2.3363 (+133.63%) [2.1963, 2.4852] | 1.3017 (+30.17%) [1.2196, 1.3894] | 1.7948 (+79.48%) [1.7335, 1.8582] | `f1c7ca9ad4b66e19` |
| latin | 154.908/117.976/194.818 · 13.66 · 97.61 · 2.22 | 114.823/81.241/186.892 · 10.13 · 131.68 · 2.21 | 238.833/179.424/387.497 · 21.06 · 63.31 · 2.30 | 2.0608 (+106.08%) [1.9365, 2.1932] | 1.3062 (+30.62%) [1.2214, 1.3968] | 1.5778 (+57.78%) [1.4834, 1.6781] | `22d3d6827347a1d1` |
| cjk_hangul | 106.976/86.849/116.846 · 14.50 · 91.98 · 2.08 | 74.149/54.441/83.722 · 10.05 · 132.70 · 2.08 | 150.084/119.474/180.632 · 20.34 · 65.56 · 2.24 | 2.0711 (+107.11%) [1.9820, 2.1643] | 1.4705 (+47.05%) [1.3976, 1.5473] | 1.4084 (+40.84%) [1.3493, 1.4701] | `17629cc84a7c5967` |
| long_combining | 318.574/253.837/385.374 · 21.60 · 61.73 · 2.99 | 225.180/157.806/317.267 · 15.27 · 87.33 · 3.00 | 292.596/230.143/362.547 · 19.84 · 67.21 · 2.26 | 1.3059 (+30.59%) [1.2405, 1.3748] | 1.4112 (+41.12%) [1.3338, 1.4932] | 0.9254 (-7.46%) [0.8911, 0.9610] | `10e84306314c6f15` |

#### `unicode_norm` `v0.1.1` / `unicode_props` `v0.1.1`: before and after

Same machine, same corpora and runner as the `v0.1.0` table below: Linux x86-64 (AMD Ryzen 7 PRO 8845HS, 16-core shared machine, load average 5–11 during the runs), pinned to one core with `taskset -c 4`, Pion `4dead7c2780eacdf6dbba65759176e81909e1d0f` (CI `PION_REV`) `--release`, Rust 1.100.1 `--release` with LTO. "Before" is `v0.1.0` measured in the same session. One warmup, five interleaved rounds; stdout SHA-256 matched across both implementations in every round. Shared-machine noise moves ratios by about ±10%.

| Package | Corpus | Iterations | Input MB | Pion ms median [min, p95] | Rust ms median [min, p95] | Pion / Rust MB/s | Pion / Rust peak RSS MiB | Before | After | stdout SHA-256 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `unicode_norm` | ASCII | 12,000 | 312.00 | 7.423 [7.155, 7.459] | 107.132 [106.301, 108.550] | 42034.52 / 2912.31 | 1.73 / 2.05 | 0.36x | **14.43x** | `50a12d8ba6136bf705ae025bd4cc3d6877059c86aa288e0d6c0e499532842305` |
| `unicode_norm` | Mixed Latin | 600 | 19.20 | 112.613 [110.792, 119.601] | 167.162 [162.254, 176.446] | 170.50 / 114.86 | 1.73 / 2.16 | 0.56x | **1.48x** | `05c800dca587d8840b9c1d72fe4a576ea63188e024c2fa9e35c90e6b10437aa1` |
| `unicode_norm` | CJK/Hangul | 600 | 27.12 | 120.514 [115.200, 128.920] | 147.731 [144.530, 162.285] | 225.04 / 183.58 | 1.89 / 2.19 | 0.28x | **1.23x** | `08653e25760dbb635d67c9d4ea76bf24d91d9be45020b9b1fdf5f114721009fc` |
| `unicode_norm` | Long combining run | 600 | 39.33 | 196.828 [174.957, 223.975] | 217.391 [215.052, 227.681] | 199.80 / 180.90 | 2.21 / 2.29 | 0.20x | **1.10x** | `3bd85b5918ee7003d8bb22cc2de4bf443c983f3107c0cbee105c133d4a2324a0` |
| `unicode_props` | ASCII | 600 | 15.60 | 98.638 [97.924, 104.861] | 189.389 [182.663, 196.733] | 158.15 / 82.37 | 2.01 / 2.21 | 0.89x | **1.92x** | `f1c7ca9ad4b66e190080c32d6e069c9794b97b374faed8a844a49136f63b84b6` |
| `unicode_props` | Mixed Latin | 600 | 15.12 | 109.809 [107.562, 110.147] | 160.450 [159.052, 166.002] | 137.69 / 94.23 | 2.13 / 2.18 | 0.78x | **1.46x** | `22d3d6827347a1d100314cac480f417f3794bd0d85cfaf1caf092c601646eec6` |
| `unicode_props` | CJK/Hangul | 600 | 9.84 | 82.539 [81.890, 88.091] | 109.981 [109.137, 114.800] | 119.22 / 89.47 | 2.05 / 2.14 | 0.84x | **1.33x** | `17629cc84a7c5967dcab723ab0d364390864d16551d51f1dfbbb33d898a5bfeb` |
| `unicode_props` | Long combining run | 600 | 19.67 | 252.229 [235.917, 264.460] | 229.378 [201.224, 239.929] | 77.97 / 85.73 | 2.82 / 2.10 | 0.65x | **0.91x** | `10e84306314c6f1585c5814ef5905a1452752686a3167a6a274efedf3fdc0769` |

Seven of the eight cases now lead Rust. `unicode_props` on the long combining run still trails at 0.91x.

`unicode_norm` changes. Normalization starts with the quick check. An input whose codepoints all have a Yes quick check, in canonical order, is returned without allocating. Otherwise segments that pass are copied as bytes, and each segment with a Maybe or No result, or out of order, is rescanned from the preceding stable starter (canonical combining class 0 with a Yes quick check) to the next one, then decoded, decomposed, reordered and composed. ASCII runs are skipped with `simd_find_ascii_special2_str`. The combining class and both quick-check properties of a form come from one two-stage table. Canonical and compatibility decompositions are 16-bit tries instead of binary searches. Composition is only tried for codepoints with a Maybe quick check. NFC/NFD and NFKC/NFKD share one implementation monomorphized over a `Form` trait, so NFC-only programs still drop every compatibility table. Output is written as UTF-8 bytes into one buffer.

`unicode_props` changes. Script_Extensions uses a two-stage table instead of a binary search over ranges. The new `script_extension_set(cp) -> ScriptExtensions` (`length`, `get`, `contains`) reads the set without allocating, like Rust's compact `ScriptExtension`; the benchmark iterates it in place of the allocating `script_extensions`, which is unchanged. `has_script_extension` compares IDs. The five most common scripts are tested before the `match` jump tables of `script_from_id` and `Script::short_name`.

The remaining gap is code generation. pionc lowers `script_from_id` (`Int` to `Script`) and `Script::short_name` to jump tables, so each Script_Extensions element costs two indirect jumps. A `ImmArray[Script]` lookup in place of `script_from_id` measured 1.62x / 1.49x / 1.12x / 1.13x on the four property corpora (0.87x / 0.85x without it). pionc materializes a literal `ImmArray` statically only for scalar and `String` elements, so that table would be built at package initialization and linked into category-only programs. It is not used. A static table for unit-enum literals, or lowering dense constant `match` to a table load, in pionc would close the gap without linking Script data into category-only programs.

Read-only data (`sh scripts/check_unicode_table_sizes.sh`, GNU ld, `.rodata*` over a 768 B hello): NFC-only program 42,880 B → **41,440 B** (limit 44,000 B), with no compatibility symbol linked. Category-only program 26,016 B → 26,016 B (limit 27,000 B), with no Script or Script_Extensions symbol linked.

Verification: all Parts 0–5 of `NormalizationTest.txt` (19,965 rows, 399,300 relations) and the 1,094,979 singleton scalars omitted by Part 1, and all 1,114,112 codepoints for the three property files, with 0 mismatches in Native and Wasm32, dev and release. One million random strings (marks, Hangul, compatibility characters, malformed UTF-8) matched `v0.1.0` in all four forms, the exact predicates and the codepoint-array functions.

#### `v0.1.0`

Linux x86-64 with an AMD Ryzen 7 PRO 8845HS, Pion `974cc451558060e28affaa6d83adeececbb50a2f` and Rust 1.100.1. Both builds use release mode and Rust uses LTO. References are `unicode-normalization 0.1.24`, `unicode-general-category 1.1.0` and `unicode-script 0.5.7`, each with Unicode 16.0.0 data. [Benchmark runner](scripts/bench_unicode.py).

Normalization measures four passes per iteration, one per form. Each implementation uses its quick check to reuse an already normalized string. Property lookups measure General_Category, Script and Script_Extensions once per codepoint, using pre-encoded 32-bit codepoint input. Each scenario uses one warmup and five interleaved rounds. The raw stdout includes the result transcript and the measured iterations' totals. SHA-256 matched across both implementations in every round.

| Package | Corpus | Iterations | Input MB | Pion ms median [min, p95] | Rust ms median [min, p95] | Pion / Rust MB/s | Pion / Rust peak RSS MiB | Speedup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `unicode_norm` | ASCII | 12,000 | 312.00 | 302.772 [246.657, 322.550] | 170.722 [160.583, 332.076] | 1030.48 / 1827.53 | 2.05 / 2.13 | 0.56x |
| `unicode_norm` | Mixed Latin | 600 | 19.20 | 352.836 [351.130, 361.136] | 165.522 [160.664, 198.783] | 54.42 / 116.00 | 2.22 / 2.17 | 0.47x |
| `unicode_norm` | CJK/Hangul | 600 | 27.12 | 673.529 [644.766, 757.471] | 218.542 [201.279, 220.218] | 40.27 / 124.10 | 2.26 / 2.17 | 0.32x |
| `unicode_norm` | Long combining run | 600 | 39.33 | 1309.143 [1188.611, 1402.513] | 326.947 [232.058, 345.022] | 30.04 / 120.28 | 2.31 / 2.28 | 0.25x |
| `unicode_props` | ASCII | 600 | 15.60 | 327.479 [261.330, 333.274] | 223.583 [196.141, 252.988] | 47.64 / 69.77 | 4.23 / 2.18 | 0.68x |
| `unicode_props` | Mixed Latin | 600 | 15.12 | 323.579 [301.995, 348.896] | 235.116 [183.614, 245.932] | 46.73 / 64.31 | 2.45 / 2.12 | 0.73x |
| `unicode_props` | CJK/Hangul | 600 | 9.84 | 221.022 [204.244, 241.859] | 159.694 [140.040, 169.427] | 44.52 / 61.62 | 2.38 / 2.11 | 0.72x |
| `unicode_props` | Long combining run | 600 | 19.67 | 521.716 [420.161, 614.468] | 296.147 [249.810, 316.067] | 37.69 / 66.40 | 3.18 / 2.15 | 0.57x |

Pion trails Rust in all eight cases. Normalization throughput ranges from 0.25x to 0.56x of Rust, with the largest gap on long combining runs. Property throughput ranges from 0.57x to 0.73x. Each property scenario includes the allocation and traversal of the Pion Script_Extensions array, while the Rust API supplies an iterable compact set.

Native GNU ld 2.44 size probes measured 800 B of ELF `.rodata*` for hello, 43,616 B for the NFC-only program (+42,816 B), and 26,752 B for the category-only program (+25,952 B). Symbol checks verified the NFC-only binary links canonical decomposition data and drops the compatibility data. The category-only binary links General_Category data and drops both Script and Script_Extensions data.

### unicode_segment

#### `unicode_segment` `v0.1.2` / `unicode_width` `v0.1.1`：查找表换成多级 trie（前后对比，macOS ARM64）

只换表的编码，结果逐码点不变（`src/equiv_test.pion` 对照 0.1.1 / 0.1.0 录制的摘要）。体积（`--release` 最小程序，只读数据 = `__const` + `__cstring`）：只用 `str_width` 30,382 → 7,574 B；只用 `graphemes` 58,742 → 5,462 B；只用 `words` 58,742 → 13,254 B；只用 `sentences` 58,742 → 9,950 B；两包全部公开函数 58,742 + 30,382 → 26,782 + 7,574 B。包代码段（`pionc diag native-size`，调全部公开函数）：`unicode_segment` 31,932 → 30,544 B，`unicode_width` 2,432 → 2,324 B。

速度：同一台空闲 Apple M5 Pro（macOS 27.2，负载约 1.2），旧 / 新两个 `--release` 驱动程序交替运行 15 轮，取 `/usr/bin/time -l` 的 `cycles elapsed` 最小值（墙钟分辨率只有 10 ms，不用），每对输出逐字节一致。语料：纯 ASCII（370 KB）、中日韩混排（322 KB）、emoji 与组合记号密集（367 KB），以及包自带基准的两份语料。

| Function | Corpus | 0.1.x Mcycles (min) | new Mcycles (min) | new / old | instructions new / old |
| --- | --- | ---: | ---: | ---: | ---: |
| `grapheme_indices` | ascii | 201.1 | 200.9 | 0.999 | 0.997 |
| `grapheme_indices` | cjk | 302.6 | 287.5 | 0.950 | 1.065 |
| `grapheme_indices` | emoji | 526.3 | 380.2 | 0.722 | 0.589 |
| `grapheme_indices` | multilingual | 223.3 | 197.1 | 0.883 | 0.977 |
| `grapheme_indices` | technical | 161.9 | 161.9 | 1.000 | 0.998 |
| `grapheme_count` | ascii | 42.4 | 42.3 | 0.998 | 0.992 |
| `grapheme_count` | cjk | 227.0 | 229.0 | 1.009 | 1.003 |
| `grapheme_count` | emoji | 483.0 | 335.1 | 0.694 | 0.528 |
| `grapheme_count` | multilingual | 158.3 | 143.9 | 0.909 | 0.892 |
| `graphemes + grapheme_width` | ascii | 938.1 | 938.2 | 1.000 | 1.000 |
| `graphemes + grapheme_width` | cjk | 852.0 | 838.9 | 0.985 | 1.018 |
| `graphemes + grapheme_width` | emoji | 938.0 | 791.1 | 0.843 | 0.748 |
| `word_bounds` | ascii | 265.3 | 262.8 | 0.990 | 1.004 |
| `word_bounds` | cjk | 334.9 | 351.6 | 1.050 | 1.084 |
| `word_bounds` | emoji | 574.1 | 434.5 | 0.757 | 0.670 |
| `word_bounds` | multilingual | 237.8 | 233.8 | 0.983 | 1.000 |
| `word_bounds` | technical | 206.4 | 209.1 | 1.013 | 1.005 |
| `unicode_word_bounds` | ascii | 249.5 | 253.1 | 1.015 | 1.004 |
| `unicode_word_bounds` | cjk | 332.6 | 349.5 | **1.051** | 1.087 |
| `unicode_word_bounds` | emoji | 567.7 | 426.8 | 0.752 | 0.663 |
| `sentence_bounds` | ascii | 160.3 | 165.7 | 1.033 | 1.000 |
| `sentence_bounds` | cjk | 266.8 | 289.7 | **1.086** | 1.048 |
| `sentence_bounds` | emoji | 451.0 | 287.7 | 0.638 | 0.522 |
| `sentence_bounds` | multilingual | 197.2 | 195.6 | 0.992 | 0.954 |
| `sentence_bounds` | technical | 112.0 | 116.8 | 1.042 | 1.000 |
| `str_width` | ascii | 110.5 | 110.9 | 1.003 | 1.000 |
| `str_width` | cjk | 204.9 | 204.0 | 0.996 | 0.995 |
| `str_width` | emoji | 229.8 | 234.1 | 1.019 | 0.996 |
| `str_width` | multilingual | 150.7 | 147.5 | 0.979 | 0.996 |
| `str_width_cjk` | ascii | 112.4 | 113.4 | 1.009 | 1.000 |
| `str_width_cjk` | cjk | 204.4 | 204.4 | 1.000 | 0.995 |
| `str_width_cjk` | emoji | 234.8 | 231.6 | 0.987 | 0.996 |
| `unicode_width bench/pion_bench` | width corpus | 450.4 | 440.8 | 0.979 | 0.997 |
| `unicode_segment bench/pion_bench (G+W+UW+S)` | multilingual | 72.8 | 69.8 | 0.958 | 0.984 |
| `unicode_segment bench/pion_bench (G+W+UW+S)` | technical | 62.5 | 62.8 | 1.004 | 1.003 |

落后项如实列出：`word_bounds` / `unicode_word_bounds` 中日韩 +5%、`sentence_bounds` 中日韩 +8.6%（单词表每次查询 4 次访存、句子表 3 次，旧表 2 次）；`sentence_bounds` 纯 ASCII +3.3% 与技术文档 +4.2% 的指令数与旧版相同（ASCII 内层循环机器码逐条相同，只是地址对齐不同）。emoji 文本全部快 16%–36%（补充平面码点从约 10 轮二分变成 O(1)）。


#### `v0.1.1` 性能优化复测（Linux x86_64）

`scripts/bench_compare.py`（`--warmup 1 --rounds 5` 严格交替，stdout SHA-256 逐字节一致），每轮字素 + 词 + `unicode_words` + 句四遍。Wasm32 `wasm_smoke` 93,774 / 93,749 B（debug / `--release`）。

| Corpus | Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Speedup (vs `rust_segment`) |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 1 多语种 Web / 社交 | `pion_segment` | **25.709** | 23.421 | 43.238 | 212.09 | **1.56x** |
|  | `rust_segment` `1.12.0`（LTO） | 40.160 | 37.239 | 60.102 | 135.78 | 1.00x (baseline) |
| 2 技术文档 / 密集标点 | `pion_segment` | **18.473** | 17.589 | 23.381 | 266.77 | **3.27x** |
|  | `rust_segment` `1.12.0`（LTO） | 60.418 | 58.123 | 62.916 | 81.57 | 1.00x (baseline) |

stdout SHA-256：语料 1 `ec165b39282eeeee184088d9eb7422bb069d4f01fada5acd2dcd3d0008a9e9a8`，语料 2 `b5b966a2fa1a51a41723176d7a5f833609c13df3ccf66be50e45151e20c01472`。以下为 `v0.1.0`（Wave 32）发布时数据，保留作历史记录。

参考实现：Rust [`unicode-segmentation`](https://github.com/unicode-rs/unicode-segmentation) `=1.12.0`（Unicode 16.0.0 的最后一个版本；`--release`、`lto = true`、`codegen-units = 1`，记作 `rust_segment`），锁定 `bench/rust_bench/Cargo.lock`。环境：`Linux x86_64`（16 核共享机器，复测时 load average ≈ 11–13），`pionc 0.1.0`（abi `pionc-v0.19`），`--release`，`rustc 1.100.0`；`sh packages/unicode_segment/bench/run_bench.sh`（`scripts/bench_compare.py --warmup 1 --rounds 5`，严格交替）。每轮对整个语料依次做字素簇、词边界、`unicode_words` 与句边界四遍分段，`--bytes` 按语料字节 × 40 轮 × 4 遍计。差分先行：`bench/run_bench.sh` 的 20 行多语种 / 边界语料在 `grapheme_indices`、`word_bounds`、`unicode_word_bounds`、`sentence_bounds` 上对 Rust `unicode-segmentation 1.12.0` **20 / 20 逐字节一致、0 偏差**。

#### 语料 1：多语种 Web / 社交（34,080 B × 40 轮 × 4 遍 = 5,452,800 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_segment`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_segment`（`--release`） | 98.330 | 89.891 | 172.157 | 55.45 | 2.75 MiB | 0.55x |
| `rust_segment`（`1.12.0 --release`，LTO） | **53.672** | 49.867 | 129.095 | 101.59 | **2.05 MiB** | 1.00x (baseline) |

stdout 72 B，SHA-256 `ec165b39282eeeee184088d9eb7422bb069d4f01fada5acd2dcd3d0008a9e9a8`（两端全部轮次一致）。

#### 语料 2：技术文档与密集标点 / 数字 / 缩写（30,800 B × 40 轮 × 4 遍 = 4,928,000 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_segment`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_segment`（`--release`） | 131.262 | 119.431 | 208.599 | 37.54 | 2.93 MiB | 0.55x |
| `rust_segment`（`1.12.0 --release`，LTO） | **71.575** | 70.386 | 75.013 | 68.85 | **2.13 MiB** | 1.00x (baseline) |

stdout 73 B，SHA-256 `b5b966a2fa1a51a41723176d7a5f833609c13df3ccf66be50e45151e20c01472`（两端全部轮次一致）。

如实说明：两组语料均落后 Rust `unicode-segmentation 1.12.0`，峰值 RSS 也略高（2.75–2.93 vs 2.05–2.13 MiB）。同次发布中 `STRICT=1 sh packages/unicode_segment/audit/run_audit.sh` 的 `bench` 段独立复测为语料 1 **0.58x**（84.733 vs 49.311 ms）、语料 2 **0.59x**（113.993 vs 67.457 ms），包 README 记录为 0.51x / 0.45x；共享机器负载会让比值浮动。

光标遍历（`next_grapheme_boundary` 走到末尾再 `prev_grapheme_boundary` 走回 0，审计 `dos` 段，native `--release` 进程内计时）：韩文散文 31,200 B **1.6 ms**（Rust `GraphemeCursor` 同一遍历 0.38 ms）、韩文音节 48,000 B **3.1 ms**（Rust 0.48 ms）、英文散文 54,000 B 5.4 ms（Rust 0.90 ms）；修复前韩文两项分别为 4.7 s / 10.2 s。长串国旗 RI 的光标遍历因 RI 奇偶性需回扫整段而为二次方（32,000 B 7.5 s），Rust `GraphemeCursor` 同样回扫（INFO-4）。

红队（独立 Opus，`SIGN-OFF` 于 `d67d755`）：13 / 13 单测；1 P1 + 1 P2 全部修复（0 P0）。`STRICT=1 sh packages/unicode_segment/audit/run_audit.sh` `no open findings`、exit 0：1,114,112 个码点 × 7 个属性 0 错位；官方 UAX #29 16.0.0 测试集 3,431 / 3,431 × 4 模；对 Rust `unicode-segmentation 1.12.0` / `1.13.3` 0 条未解释分歧（Rust 侧 WB6 / WB12 缺陷与 Unicode 17 漂移已归因）；21 种 O(n²) 炸弹形状 × 5 个 API 全部线性（最坏 0.26 s / 69 MiB），Wasm32 `--release` 一致；14 / 14 注入缺陷被门禁捕获。

### unicode_linebreak

#### `v0.1.2` 回归修复（当前版本）

修复 `v0.1.1` 回归：`line_breaks` 的 CJK `ID ÷ ID` 紧循环漏置 `prev_is_ea`，非东亚宽度 `ID` + CJK + 引号时 LB19a 误判为不可断（`"🛠岩“東"` 修复后为 `[4, 7, 13]`）。改动为紧循环入口一次赋值，热循环体不变；`Linux x86_64` 同机 `bench_compare.py`（`--warmup 1 --rounds 5`）复测：语料 1 43.934 ms vs `rust_icu_segmenter` 37.873 ms（0.86x），语料 2 51.173 ms vs 48.305 ms（0.94x），差分 123 / 123，两组 stdout SHA-256 与 `v0.1.1` 相同。

#### `v0.1.1` 性能优化复测（Linux x86_64）

`scripts/bench_compare.py`（`--warmup 1 --rounds 5` 严格交替，stdout SHA-256 逐字节一致）。优化：3 级查找表 + `47×64` DFA 成对动作表合并为单块 `table_blob`（`45,326 B`），内联 ASCII 词 / 数字与 CJK 快路。Wasm32 `wasm_smoke` 94,646 B（debug 与 `--release`）。

| Corpus | Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_icu_segmenter`) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 多语种 Web / 新闻 | `pion_linebreak` | 53.230 | 51.745 | 61.350 | 157.49 | 2.30 MiB | 0.87x |
|  | `rust_icu_segmenter` `2.4.0`（LTO） | **46.286** | 44.003 | 61.164 | 181.12 | **2.12 MiB** | 1.00x (baseline) |
| 2 技术文档 | `pion_linebreak` | 65.854 | 60.288 | 81.442 | 132.41 | 2.30 MiB | 0.89x |
|  | `rust_icu_segmenter` `2.4.0`（LTO） | **58.761** | 53.997 | 78.228 | 148.40 | **2.14 MiB** | 1.00x (baseline) |

stdout SHA-256：语料 1 `4f3e0ed13a6f354869c8eef2e97ac96a6d28ae32f3edf72b4d8efbd8e3fec21d`，语料 2 `15c9425ff0699122e752b8361caabefe61c54c5231ee7211ec7ce2ef9eaf665e`。如实说明：较 `v0.1.0`（0.16x / 0.14x）大幅缩小，仍略落后。以下为 `v0.1.0`（Wave 33）发布时数据，保留作历史记录。

参考实现：Rust [`icu_segmenter`](https://crates.io/crates/icu_segmenter) `=2.4.0`（`LineSegmenter::new_auto`，`Strict` / `Normal` 选项，`--release`、LTO，记作 `rust_icu_segmenter`），锁定 `bench/rust_bench/Cargo.lock`。环境：`Linux x86_64`（16 核共享机器，复测时 load average ≈ 19–20），`pionc 0.1.0`（abi `pionc-v0.19`），`--release`，`rustc 1.100.0`；`sh packages/unicode_linebreak/bench/run_bench.sh`（`scripts/bench_compare.py --warmup 1 --rounds 5`，严格交替）。每轮对整个语料求一遍全部断点（`line_breaks` / `segment_str`），输出断点数与 FNV-64 摘要。差分预言：`bench/gen_corpus.py` 生成的 **123 / 123** 例断点输出与 `icu_segmenter 2.4.0` 逐字节一致、**0 偏差**（`icu_segmenter 2.4.0` 偏离 Unicode 16.0.0 的规则，如 LB15c、CJK 旁 LB19a、LB20a 词首连字符、LB25 非数字 `$(` / `)$`，不进差分语料，由官方 `LineBreakTest.txt` 16,672 / 16,672 与审计参考模型单独覆盖）。

#### 语料 1：多语种 Web / 新闻排版（41,916 B × 200 轮 = 8,383,200 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_icu_segmenter`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_linebreak`（`--release`） | 364.567 | 332.558 | 400.178 | 23.00 | 1,822,834.58 | 2.30 MiB | 0.16x |
| `rust_icu_segmenter`（`2.4.0 --release`，LTO） | **56.889** | 48.214 | 76.299 | 147.36 | 284,442.29 | **2.20 MiB** | 1.00x (baseline) |

stdout 78 B，SHA-256 `4f3e0ed13a6f354869c8eef2e97ac96a6d28ae32f3edf72b4d8efbd8e3fec21d`（两端全部轮次一致）。

#### 语料 2：技术文档 / 数字 / 密集标点（43,600 B × 200 轮 = 8,720,000 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_icu_segmenter`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_linebreak`（`--release`） | 439.479 | 430.015 | 498.332 | 19.84 | 2,197,393.46 | 2.30 MiB | 0.14x |
| `rust_icu_segmenter`（`2.4.0 --release`，LTO） | **59.982** | 57.733 | 95.823 | 145.38 | 299,908.02 | **2.16 MiB** | 1.00x (baseline) |

stdout 79 B，SHA-256 `15c9425ff0699122e752b8361caabefe61c54c5231ee7211ec7ce2ef9eaf665e`（两端全部轮次一致）。

如实说明：两组语料均明显落后 Rust `icu_segmenter 2.4.0`（约 6–7 倍），峰值 RSS 略高（2.30 vs 2.16–2.20 MiB）。同次发布中 `STRICT=1 sh packages/unicode_linebreak/audit/run_audit.sh` 的 `bench` 段独立复测为语料 1 **0.21x**（652.354 vs 134.984 ms）、语料 2 **0.26x**（797.260 vs 206.977 ms），包 README 记录为 0.16x / 0.14x；共享机器负载会让比值浮动。

`next_break_opportunity` 逐个遍历全部断点（审计 `dos` 段，native `--release` 进程内计时，4n / n 比值门限 < 8）：拉丁 / 韩文 / 希伯来 / 假名 / CJK / 非法字节 / 混排新闻语料 4n 均为 5–18 ms、比值 3.5–4.3，修复前 16 KB 即需数秒；仅由 12 个非锚点类组成的纯标点串（`"- "`、RI SP、VI SP、U+2010 SP，d32–d35）经该游标遍历为文档声明的二次方（8–40 KB 3.4–5.9 s），同类输入改用 `LineBreakIter`（d36–d41，最大 2.5 MB）全部线性（4n 24–141 ms）。

红队（独立 Opus，`SIGN-OFF` 于 `b84c35e`）：21 / 21 单测；1 P1 + 4 P2 全部修复（0 P0）。`STRICT=1 sh packages/unicode_linebreak/audit/run_audit.sh` `no open findings`、exit 0：1,114,112 个码点 0 错位（含 6 个标志位）；官方 `LineBreakTest.txt` 16.0.0 16,672 / 16,672（位置与种类）× 4 模；72,217 个输入对独立参考模型与 Rust `icu_segmenter 2.4.0` 0 条未解释分歧；41 种 DoS 炸弹中除文档声明的 d32–d35 外全部线性，Wasm32 `--release` 一致；32 / 32 注入缺陷被门禁捕获。

### zstd

#### `v0.2.1`：以 C `libzstd` 为主基线（空闲机复测）

C `libzstd 1.5.7`（经 Rust `zstd 0.13.3`，即 Rust 应用实际链接的实现）为主基线，纯安全 Rust `ruzstd 0.9.0` 次之，并列出同机 `v0.2.0` 作前后对照。空闲 Linux x86_64 VM（12 vCPU `Intel Xeon @ 2.20GHz`，全程负载均值 0.5–1.3），`pionc` 自 `AFK-surf/pion@974cc451` 种子自举，Rust 1.100 `--release`，`bench_compare.py` `--warmup 1 --rounds 9` 严格交替，各实现与各轮 stdout SHA-256 一致；语料与命令同 `packages/zstd/bench/run_bench.sh`（解压输入为官方 `zstd 1.5.7 -3` 帧）。

| Workload | `pion_zstd` v0.2.1 | v0.2.0 | C `libzstd` | `ruzstd` | **Pion / libzstd** | Pion / ruzstd |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 解压 Web（1 MiB × 200） | 853.0 MB/s | 848.9 MB/s | 1316.6 MB/s | 396.0 MB/s | **0.65x** | 2.15x |
| 流式解压 Web（64 KiB 分片） | 638.1 MB/s | 635.6 MB/s | 1296.4 MB/s | 418.9 MB/s | **0.49x** | 1.52x |
| L3 压缩 Web（1 MiB × 50） | 308.3 MB/s | 307.4 MB/s | 561.8 MB/s | — | **0.55x** | — |
| 流式 L3 压缩 Web（64 KiB 写入） | 277.4 MB/s | 276.5 MB/s | 520.8 MB/s | — | **0.53x** | — |
| 最快档压缩 Web（Pion L1 / libzstd L1 / ruzstd Fastest） | 348.6 MB/s | 347.1 MB/s | 710.0 MB/s | 84.4 MB/s | **0.49x** | 4.13x |
| 解压二进制日志（1 MiB × 200） | 416.2 MB/s | 402.3 MB/s | 757.7 MB/s | 182.9 MB/s | **0.55x** | 2.28x |
| 流式解压二进制日志 | 346.5 MB/s | 339.8 MB/s | 755.1 MB/s | 189.0 MB/s | **0.46x** | 1.83x |
| L3 压缩二进制日志 | 101.5 MB/s | 102.8 MB/s | 214.1 MB/s | — | **0.47x** | — |
| 流式 L3 压缩二进制日志 | 97.0 MB/s | 97.1 MB/s | 205.4 MB/s | — | **0.47x** | — |
| 最快档压缩二进制日志 | 138.4 MB/s | 138.6 MB/s | 318.8 MB/s | 55.4 MB/s | **0.43x** | 2.50x |

如实说明：Pion 在全部 10 项上落后 C `libzstd`（压缩 0.43–0.55x，一次性解压 0.55–0.65x，流式解压 0.46–0.49x），领先 `ruzstd` 1.5–4.1x。`v0.2.1` 把 4 流 Huffman 字面量解码改为两两交错（4 路位读取器连同表、输出与边界指针超出寄存器堆，每个符号都在溢出 / 重载），callgrind 计：二进制日志 1 MiB 一次解压中 Huffman 解码 4.51 M → 2.91 M 条指令（−35%），整次解压 22.0 M → 20.4 M（−7.3%），Web 10.06 M → 9.95 M；墙钟二进制日志一次性 +3.5%、流式 +2.0%，Web 在噪声内，压缩不变（输出字节与 `v0.2.0` 相同）。剩余差距的根因是代码生成而非算法：同输入下 L3 匹配查找约 38 M 对 17 M 条指令 / MiB（`ZSTD_compressBlock_doubleFast`），序列编码约 15 M 对 7 M，序列解码 + 执行 14.7 M 对 7.5 M（`ZSTD_decompressSequences_bmi2`），Huffman 解码 2.9 M 对 1.5 M（`libzstd` 汇编循环），即同样工作约 2 倍指令：`libzstd` 以 BMI2（`shlx` / `shrx`，变量移位不经 `cl`）、16 字节 SSE 拷贝和能把 17 个活跃值留在寄存器里的分配器编译，`pionc` 后端每次变量移位为 `mov`+`shl %cl`、每次 wild copy 两次 8 字节搬运、double-fast 探测循环有溢出。要再追需后端改进（移位指令选择、更宽拷贝），不在本包范围。

#### zstd v0.2.1 Decompress: Web HTML/CSS/JS/JSON (1 MiB x 200, official zstd -3)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | vs C `libzstd` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 245.846 | 245.172 | 249.478 | 853.03 | 4.08 MiB | 0.65x |
| `pion_zstd_v0.2.0` | 247.046 | 245.570 | 248.734 | 848.89 | 4.08 MiB | 0.64x |
| `rust_zstd` | 159.280 | 157.918 | 161.403 | 1316.64 | 5.95 MiB | 1.00x (baseline) |
| `rust_ruzstd` | 529.607 | 523.571 | 534.643 | 395.98 | 9.45 MiB | 0.30x |

_stdout SHA-256 identical across all implementations and rounds: `7f58e84af1106e3e0894671ab694570494292889660b5ffc4c9979e24f3628a1`._

#### zstd v0.2.1 Streaming Decompress: Web HTML/CSS/JS/JSON (64 KiB in/out pieces, 1 MiB x 200)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | vs C `libzstd` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 328.676 | 323.773 | 329.807 | 638.06 | 7.25 MiB | 0.49x |
| `pion_zstd_v0.2.0` | 329.950 | 327.019 | 333.278 | 635.60 | 7.25 MiB | 0.49x |
| `rust_zstd` | 161.771 | 161.002 | 168.153 | 1296.37 | 5.89 MiB | 1.00x (baseline) |
| `rust_ruzstd` | 500.655 | 498.291 | 503.636 | 418.88 | 6.61 MiB | 0.32x |

_stdout SHA-256 identical across all implementations and rounds: `7f58e84af1106e3e0894671ab694570494292889660b5ffc4c9979e24f3628a1`._

#### zstd v0.2.1 Compress L3: Web HTML/CSS/JS/JSON (1 MiB x 50)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | vs C `libzstd` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 170.072 | 168.839 | 176.685 | 308.27 | 6.67 MiB | 0.55x |
| `pion_zstd_v0.2.0` | 170.535 | 169.076 | 174.401 | 307.44 | 6.71 MiB | 0.55x |
| `rust_zstd` | 93.328 | 92.038 | 94.487 | 561.77 | 5.36 MiB | 1.00x (baseline) |

_stdout SHA-256 identical across all implementations and rounds: `74268d59251e0fc870ba2a155c322be0f16c5fcb111fb357923d25d9c0e15a95`._

#### zstd v0.2.1 Streaming Compress L3: Web HTML/CSS/JS/JSON (64 KiB writes, 1 MiB x 50)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | vs C `libzstd` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 189.000 | 185.409 | 191.730 | 277.40 | 7.95 MiB | 0.53x |
| `pion_zstd_v0.2.0` | 189.587 | 187.317 | 191.810 | 276.54 | 7.95 MiB | 0.53x |
| `rust_zstd` | 100.662 | 98.822 | 102.438 | 520.84 | 5.98 MiB | 1.00x (baseline) |

_stdout SHA-256 identical across all implementations and rounds: `74268d59251e0fc870ba2a155c322be0f16c5fcb111fb357923d25d9c0e15a95`._

#### zstd v0.2.1 Compress fastest: Web HTML/CSS/JS/JSON (Pion L1 / libzstd L1 / ruzstd Fastest, 1 MiB x 50)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | vs C `libzstd` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 150.416 | 148.518 | 151.705 | 348.56 | 5.86 MiB | 0.49x |
| `pion_zstd_v0.2.0` | 151.040 | 149.953 | 153.760 | 347.12 | 5.86 MiB | 0.49x |
| `rust_zstd` | 73.846 | 73.454 | 74.921 | 709.97 | 4.00 MiB | 1.00x (baseline) |
| `rust_ruzstd` | 621.507 | 617.542 | 629.927 | 84.36 | 7.37 MiB | 0.12x |

_stdout SHA-256 identical across all implementations and rounds: `d7fb918eac26ab4deb4be4860c97099fe1dde597c1b07b7bcdd7d011ebe0e9b4`._

#### zstd v0.2.1 Decompress: Structured Binary Log (1 MiB x 200, official zstd -3)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | vs C `libzstd` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 503.914 | 503.075 | 507.026 | 416.17 | 4.31 MiB | 0.55x |
| `pion_zstd_v0.2.0` | 521.325 | 519.370 | 522.940 | 402.27 | 4.31 MiB | 0.53x |
| `rust_zstd` | 276.761 | 273.457 | 280.775 | 757.75 | 6.21 MiB | 1.00x (baseline) |
| `rust_ruzstd` | 1146.685 | 1139.305 | 1159.676 | 182.89 | 9.63 MiB | 0.24x |

_stdout SHA-256 identical across all implementations and rounds: `64a862169e301b5a2b361f6b9da15b8fbdbdae3131d993113b91bd0e9c613303`._

#### zstd v0.2.1 Streaming Decompress: Structured Binary Log (64 KiB in/out pieces, 1 MiB x 200)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | vs C `libzstd` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 605.199 | 596.295 | 609.750 | 346.52 | 7.41 MiB | 0.46x |
| `pion_zstd_v0.2.0` | 617.199 | 615.220 | 618.999 | 339.79 | 7.41 MiB | 0.45x |
| `rust_zstd` | 277.729 | 274.400 | 282.718 | 755.11 | 6.08 MiB | 1.00x (baseline) |
| `rust_ruzstd` | 1109.710 | 1104.963 | 1127.201 | 188.98 | 6.88 MiB | 0.25x |

_stdout SHA-256 identical across all implementations and rounds: `64a862169e301b5a2b361f6b9da15b8fbdbdae3131d993113b91bd0e9c613303`._

#### zstd v0.2.1 Compress L3: Structured Binary Log (1 MiB x 50)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | vs C `libzstd` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 516.725 | 508.236 | 529.411 | 101.46 | 6.99 MiB | 0.47x |
| `pion_zstd_v0.2.0` | 509.973 | 503.664 | 514.790 | 102.81 | 6.98 MiB | 0.48x |
| `rust_zstd` | 244.927 | 240.719 | 249.095 | 214.06 | 5.55 MiB | 1.00x (baseline) |

_stdout SHA-256 identical across all implementations and rounds: `8bdae872c27b3f751cacef1846d5405adf238b50294f62ba19380cffa9bcc0e9`._

#### zstd v0.2.1 Streaming Compress L3: Structured Binary Log (64 KiB writes, 1 MiB x 50)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | vs C `libzstd` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 540.487 | 532.146 | 545.535 | 97.00 | 9.45 MiB | 0.47x |
| `pion_zstd_v0.2.0` | 539.689 | 532.781 | 551.990 | 97.15 | 9.43 MiB | 0.47x |
| `rust_zstd` | 255.230 | 250.138 | 261.137 | 205.42 | 6.11 MiB | 1.00x (baseline) |

_stdout SHA-256 identical across all implementations and rounds: `8bdae872c27b3f751cacef1846d5405adf238b50294f62ba19380cffa9bcc0e9`._

#### zstd v0.2.1 Compress fastest: Structured Binary Log (Pion L1 / libzstd L1 / ruzstd Fastest, 1 MiB x 50)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | vs C `libzstd` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd` | 378.712 | 375.875 | 384.410 | 138.44 | 6.17 MiB | 0.43x |
| `pion_zstd_v0.2.0` | 378.387 | 375.956 | 380.415 | 138.56 | 6.17 MiB | 0.43x |
| `rust_zstd` | 164.482 | 163.705 | 165.212 | 318.75 | 4.45 MiB | 1.00x (baseline) |
| `rust_ruzstd` | 947.155 | 928.361 | 960.582 | 55.35 | 7.65 MiB | 0.17x |

_stdout SHA-256 identical across all implementations and rounds: `1529e1a8657999bdd46cd03ccecbdbd6d662c60234ac782bc92199e64177e125`._


#### `v0.2.0` 流式编解码与性能

Debian 13 Linux x86_64（AMD Ryzen 7 PRO 8845HS，16 线程，测量时有其他并发负载，负载均值约 20–30），`pionc 0.1.0`（`AFK-surf/pion@835e38ca`，ABI `pionc-v0.42`）与 Rust `--release`；对照为纯安全 Rust `ruzstd 0.9.0` 与 C `libzstd 1.5.7`（经 Rust `zstd 0.13.3`）。`sh packages/zstd/bench/run_bench.sh`（`ROUNDS=9`）：`bench_compare.py` 预热 1 轮、交替 9 轮，每轮 stdout SHA-256 一致；双向互通 **1,116 / 1,116** 逐字节一致（含流式解码 1 字节到 64 KiB 切分与流式编码 0–9 级）。流式场景为 64 KiB 输入分片、每次最多取出 64 KiB 输出（解码）或 64 KiB 写入（编码）。

| Workload | `pion_zstd` | `rust_ruzstd` (pure Rust) | `rust_zstd` (C libzstd) | Pion vs ruzstd | Pion vs libzstd |
| --- | ---: | ---: | ---: | ---: | ---: |
| Decompress: Web HTML/CSS/JS/JSON (1 MiB x 200, official zstd -3) | 1421.0 MB/s | 669.5 MB/s | 1906.0 MB/s | 2.12x | 0.75x |
| Streaming Decompress: Web HTML/CSS/JS/JSON (64 KiB in/out pieces, 1 MiB x 200) | 978.3 MB/s | 817.0 MB/s | 1970.7 MB/s | 1.20x | 0.50x |
| Compress L3: Web HTML/CSS/JS/JSON (1 MiB x 50) | 221.3 MB/s | — | 397.2 MB/s | — | 0.56x |
| Streaming Compress L3: Web HTML/CSS/JS/JSON (64 KiB writes, 1 MiB x 50) | 252.3 MB/s | — | 474.4 MB/s | — | 0.53x |
| Compress fastest: Web HTML/CSS/JS/JSON (Pion L1 vs ruzstd Fastest vs libzstd L1, 1 MiB x 50) | 575.5 MB/s | 152.8 MB/s | 1021.7 MB/s | 3.77x | 0.56x |
| Decompress: Structured Binary Log (1 MiB x 200, official zstd -3) | 763.9 MB/s | 332.2 MB/s | 996.8 MB/s | 2.30x | 0.77x |
| Streaming Decompress: Structured Binary Log (64 KiB in/out pieces, 1 MiB x 200) | 579.0 MB/s | 364.6 MB/s | 1084.0 MB/s | 1.59x | 0.53x |
| Compress L3: Structured Binary Log (1 MiB x 50) | 143.7 MB/s | — | 307.3 MB/s | — | 0.47x |
| Streaming Compress L3: Structured Binary Log (64 KiB writes, 1 MiB x 50) | 152.3 MB/s | — | 316.8 MB/s | — | 0.48x |
| Compress fastest: Structured Binary Log (Pion L1 vs ruzstd Fastest vs libzstd L1, 1 MiB x 50) | 294.3 MB/s | 109.4 MB/s | 606.2 MB/s | 2.69x | 0.49x |

L3 压缩率与 `zstd -3` 持平（Web 83,768 B vs 83,786 B；二进制日志 262,756 B vs 262,084 B；v0.1.3 为 106,298 B / 346,527 B）。如实说明：解压一次性快于 `ruzstd` 2.1–2.3×，流式 1.2–1.6×，仍为 C `libzstd` 的 0.50–0.77×；L3 压缩为 `libzstd` 的 0.47–0.56×（cachegrind：指令数约为 `libzstd` 的 2.1 倍，D1 缺失相差 6% 以内，差距在指令数而非缓存）。同机 v0.1.3 → v0.2.0：Web / 二进制日志解压 1.53× / 1.85×，L3 压缩 1.07× / 1.21× 且输出小 21% / 24%。


#### `v0.1.3` 独立帧压缩与解压

Debian 13 Linux x86_64，2 vCPU，4 GiB，`pionc 0.1.0`（`AFK-surf/pion@b4bb9d70d90982f182827ce753d5d79271c39c97`，ABI `pionc-v0.42`）与 Rust 1.100.1 均用 `--release`，系统 `libzstd 1.5.7` 的外置对照用 `cc -O3`。两组实验均用 `scripts/bench_compare.py` 预热 1 轮、同机交替 5 轮，每轮 stdout 的 SHA-256 一致。

总榜四行取自 `sh packages/zstd/bench/run_bench.sh`，按整个进程计时。Web 与二进制日志解压分别达到纯 Rust `ruzstd 0.7.3` 的 1.45×、1.37×，均慢于 C。L3 压缩分别达到 Rust `zstd 0.13.5` 调用 C 的 0.61×、0.46×。双向校验 193/193 通过。

下表是另一次实验。A 为 `ac1afced` 的 v0.1.2，B 为 v0.1.3 单次调用，R 每个进程创建一个 `ZstdCompressor`，C 为每帧创建压缩上下文的系统 libzstd。解压 R 栏重复测量 B 的同一程序。表内为函数时间中位数与原文吞吐，包含结果分配，排除进程启动、读文件、摘要和 R 的一次性初始化。峰值 RSS 取五轮进程最大值，包含输入、工作区及末轮输出。MB 为 10⁶ B，MiB 为 2²⁰ B。

原有 8 个语料压缩为 L3 无校验 × 5，解压为同一份官方 L3 带校验输出 × 10。`high_entropy_32k` 具有周期性。`rnd` 与 `jsonl` 每轮各处理 32 个独立的 1 MiB 带校验帧，解压使用对应级别的官方带校验帧。`rnd` 用 Python `random.Random(20261212).randbytes`，`jsonl` 用种子 19937 生成 512 条 64 KiB Base64 JSON 记录。压缩时比较原文摘要，解压时比较输出摘要。计时外另逐帧解码比对原文，B、R 的压缩结果也逐字节相同。

| c 压缩 d 解压 | A ms / MiB/s | B ms / MiB/s | R ms / MiB/s | C ms / MiB/s | B 相对 A | R 相对 A | R 相对 B | R 相对 C | RSS MB A / B / R / C |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| jsonl-c1 | 2078.221 / 15.40 | 398.688 / 80.26 | 395.488 / 80.91 | 196.058 / 163.22 | 5.21× | 5.25× | 1.01× | 0.50× | 66.76 / 63.34 / 63.81 / 61.38 |
| jsonl-c3 | 4688.901 / 6.82 | 396.743 / 80.66 | 391.303 / 81.78 | 223.495 / 143.18 | 11.82× | 11.98× | 1.01× | 0.57× | 66.97 / 63.55 / 63.81 / 67.18 |
| jsonl-c9 | 6331.454 / 5.05 | 856.341 / 37.37 | 857.514 / 37.32 | 404.976 / 79.02 | 7.39× | 7.38× | 1.00× | 0.47× | 67.01 / 64.08 / 63.81 / 80.01 |
| jsonl-d1 | 448.442 / 71.36 | 404.920 / 79.03 | 402.861 / 79.43 | 181.352 / 176.45 | 1.11× | 1.11× | 1.01× | 0.45× | 62.39 / 61.15 / 61.16 / 61.05 |
| jsonl-d3 | 452.857 / 70.66 | 387.264 / 82.63 | 386.601 / 82.77 | 177.882 / 179.89 | 1.17× | 1.17× | 1.00× | 0.46× | 62.39 / 61.04 / 61.15 / 61.09 |
| jsonl-d9 | 476.222 / 67.20 | 407.701 / 78.49 | 398.505 / 80.30 | 197.226 / 162.25 | 1.17× | 1.20× | 1.02× | 0.49× | 62.38 / 61.11 / 61.15 / 61.08 |
| rnd-c1 | 1920.410 / 16.66 | 157.389 / 203.32 | 154.071 / 207.70 | 139.494 / 229.40 | 12.20× | 12.46× | 1.02× | 0.91× | 73.19 / 69.41 / 71.07 / 69.81 |
| rnd-c3 | 4537.492 / 7.05 | 150.072 / 213.23 | 148.057 / 216.13 | 141.458 / 226.22 | 30.24× | 30.65× | 1.01× | 0.96× | 73.40 / 69.49 / 70.97 / 70.59 |
| rnd-c9 | 6226.118 / 5.14 | 554.066 / 57.75 | 545.768 / 58.63 | 319.367 / 100.20 | 11.24× | 11.41× | 1.02× | 0.59× | 73.29 / 69.94 / 71.11 / 80.56 |
| rnd-d1 | 234.654 / 136.37 | 125.247 / 255.50 | 121.111 / 264.22 | 122.636 / 260.93 | 1.87× | 1.94× | 1.03× | 1.01× | 70.50 / 69.41 / 69.41 / 69.35 |
| rnd-d3 | 233.805 / 136.87 | 121.539 / 263.29 | 120.747 / 265.02 | 117.149 / 273.16 | 1.92× | 1.94× | 1.01× | 0.97× | 70.62 / 69.41 / 69.27 / 69.30 |
| rnd-d9 | 238.704 / 134.06 | 124.509 / 257.01 | 123.636 / 258.82 | 121.798 / 262.73 | 1.92× | 1.93× | 1.01× | 0.99× | 70.49 / 69.41 / 69.41 / 69.35 |
| binlog_1m-c3 | 247.065 / 20.24 | 180.959 / 27.63 | 158.881 / 31.47 | 54.089 / 92.44 | 1.37× | 1.56× | 1.14× | 0.34× | 6.75 / 5.05 / 6.18 / 4.43 |
| binlog_1m-d3 | 119.987 / 83.34 | 91.208 / 109.64 | 90.842 / 110.08 | 28.932 / 345.64 | 1.32× | 1.32× | 1.00× | 0.32× | 4.76 / 3.44 / 3.44 / 3.42 |
| cjk_utf8-c3 | 5.081 / 45.42 | 4.295 / 53.73 | 0.312 / 739.71 | 4.007 / 57.60 | 1.18× | 16.29× | 13.77× | 12.84× | 3.11 / 2.69 / 3.88 / 2.76 |
| cjk_utf8-d3 | 2.307 / 200.08 | 0.483 / 955.65 | 0.480 / 961.62 | 0.985 / 468.61 | 4.78× | 4.81× | 1.01× | 2.05× | 2.06 / 2.04 / 2.04 / 2.07 |
| empty-c3 | 0.018 / — | 0.021 / — | 0.022 / — | 0.392 / — | 0.86× | 0.82× | 0.95× | 17.82× | 2.05 / 2.04 / 3.75 / 2.11 |
| empty-d3 | 0.151 / — | 0.103 / — | 0.104 / — | 0.320 / — | 1.47× | 1.45× | 0.99× | 3.08× | 2.04 / 2.04 / 2.04 / 2.11 |
| high_entropy_32k-c3 | 4.511 / 34.64 | 2.949 / 52.98 | 1.029 / 151.85 | 4.349 / 35.93 | 1.53× | 4.38× | 2.87× | 4.23× | 2.81 / 2.57 / 3.87 / 2.58 |
| high_entropy_32k-d3 | 1.994 / 156.72 | 0.810 / 385.80 | 0.805 / 388.20 | 0.649 / 481.51 | 2.46× | 2.48× | 1.01× | 0.81× | 2.06 / 2.04 / 2.04 / 2.06 |
| one_byte-c3 | 1.527 / 0.00 | 0.023 / 0.21 | 0.025 / 0.19 | 0.412 / 0.01 | 66.39× | 61.08× | 0.92× | 16.48× | 2.45 / 2.04 / 3.63 / 2.06 |
| one_byte-d3 | 0.171 / 0.06 | 0.106 / 0.09 | 0.104 / 0.09 | 0.260 / 0.04 | 1.61× | 1.64× | 1.02× | 2.50× | 2.04 / 2.04 / 2.04 / 2.11 |
| rle_200k-c3 | 16.185 / 60.34 | 1.530 / 638.28 | 1.091 / 895.11 | 5.247 / 186.12 | 10.58× | 14.84× | 1.40× | 4.81× | 4.66 / 2.57 / 4.13 / 3.04 |
| rle_200k-d3 | 8.626 / 226.42 | 2.420 / 807.08 | 2.392 / 816.52 | 2.777 / 703.32 | 3.56× | 3.61× | 1.01× | 1.16× | 2.51 / 2.13 / 2.17 / 2.20 |
| rle_64k-c3 | 11.205 / 27.89 | 0.843 / 370.70 | 0.388 / 805.41 | 3.981 / 78.50 | 13.29× | 28.88× | 2.17× | 10.26× | 3.56 / 2.31 / 3.88 / 2.76 |
| rle_64k-d3 | 2.572 / 243.00 | 0.588 / 1062.93 | 0.585 / 1068.38 | 1.278 / 489.05 | 4.37× | 4.40× | 1.01× | 2.18× | 2.17 / 2.04 / 2.04 / 2.11 |
| web_1m-c3 | 95.444 / 52.39 | 68.246 / 73.26 | 60.377 / 82.81 | 23.748 / 210.54 | 1.40× | 1.58× | 1.13× | 0.39× | 6.30 / 5.62 / 5.85 / 4.17 |
| web_1m-d3 | 84.057 / 118.97 | 46.662 / 214.31 | 46.515 / 214.98 | 19.194 / 521.00 | 1.80× | 1.81× | 1.00× | 0.41× | 4.60 / 3.21 / 3.23 / 3.24 |

##### 压缩体积（MB）与占原文比例

| 输入 | 原文 MB | A | B | R | C | B − A 字节与变化率 |
| --- | --- | --- | --- | --- | --- | --- |
| jsonl-c1 | 33.554432 | 26.904837 (80.1827%) | 25.233612 (75.2020%) | 25.233612 (75.2020%) | 25.231708 (75.1963%) | -1671225 (-6.2116%) |
| jsonl-c3 | 33.554432 | 27.082398 (80.7118%) | 25.233604 (75.2020%) | 25.233604 (75.2020%) | 25.231671 (75.1962%) | -1848794 (-6.8266%) |
| jsonl-c9 | 33.554432 | 27.143470 (80.8938%) | 25.232244 (75.1979%) | 25.232244 (75.1979%) | 25.231673 (75.1962%) | -1911226 (-7.0412%) |
| rnd-c1 | 33.554432 | 33.555648 (100.0036%) | 33.555648 (100.0036%) | 33.555648 (100.0036%) | 33.555648 (100.0036%) | +0 (+0.0000%) |
| rnd-c3 | 33.554432 | 33.555648 (100.0036%) | 33.555648 (100.0036%) | 33.555648 (100.0036%) | 33.555616 (100.0035%) | +0 (+0.0000%) |
| rnd-c9 | 33.554432 | 33.555648 (100.0036%) | 33.555648 (100.0036%) | 33.555648 (100.0036%) | 33.555616 (100.0035%) | +0 (+0.0000%) |
| binlog_1m-c3 | 1.048576 | 0.352983 (33.6631%) | 0.346527 (33.0474%) | 0.346527 (33.0474%) | 0.262084 (24.9943%) | -6456 (-1.8290%) |
| cjk_utf8-c3 | 0.048400 | 0.000142 (0.2934%) | 0.000142 (0.2934%) | 0.000142 (0.2934%) | 0.000141 (0.2913%) | +0 (+0.0000%) |
| empty-c3 | 0.000000 | 0.000009 (—) | 0.000009 (—) | 0.000009 (—) | 0.000009 (—) | +0 (+0.0000%) |
| high_entropy_32k-c3 | 0.032768 | 0.001805 (5.5084%) | 0.001823 (5.5634%) | 0.001823 (5.5634%) | 0.001352 (4.1260%) | +18 (+0.9972%) |
| one_byte-c3 | 0.000001 | 0.000010 (1000.0000%) | 0.000010 (1000.0000%) | 0.000010 (1000.0000%) | 0.000010 (1000.0000%) | +0 (+0.0000%) |
| rle_200k-c3 | 0.204800 | 0.000018 (0.0088%) | 0.000018 (0.0088%) | 0.000018 (0.0088%) | 0.000026 (0.0127%) | +0 (+0.0000%) |
| rle_64k-c3 | 0.065536 | 0.000011 (0.0168%) | 0.000011 (0.0168%) | 0.000011 (0.0168%) | 0.000020 (0.0305%) | +0 (+0.0000%) |
| web_1m-c3 | 1.048576 | 0.107496 (10.2516%) | 0.106298 (10.1374%) | 0.106298 (10.1374%) | 0.083786 (7.9905%) | -1198 (-1.1145%) |

随机帧 L3 的主要收益来自单槽搜索、长串未命中时跳步、原始块直通与批量读取。单次调用耗时下降 96.69%，复用再节省 2.015 ms，但峰值 RSS 增加 1.48 MB。空输入压缩 5 次从 18 µs 增至 21 µs（复用 22 µs）。JSONL L9 压缩占比由 80.8938% 降至 75.1979%，比 C 多 571 B，耗时仍约为 C 的 2.1 倍。补充的 32 种输入 × 10 级别体积比较中，43 项减小、273 项不变、4 项增大，最大增幅为代码语料 L3 的 1.17608%。

#### `v0.1.1` 性能优化复测（Linux x86_64）

本次发版集成时 `sh packages/zstd/bench/run_bench.sh` 复测：双向互通 **193 / 193** 逐字节一致、0 偏差；`bench_compare.py`（`warmup=1`、`rounds=5` 严格交替，stdout SHA-256 逐字节一致）。优化：零分配序列 / Huffman 解码热循环与 LZ77 scratch 复用；压缩率不变（Web L3 10.25%、二进制日志 L3 33.66%）。`wasm_smoke` 4 模 SHA-256 `f0c876d54108186eaaf54a5145f74b569db0d110e91656ba5d44707b49903acd` 一致，体积 native debug / `--release` 205,200 / 414,104 B，Wasm32 debug / `--release` 125,892 / 135,880 B。

| Workload | `pion_zstd` Median (MB/s) | `rust_ruzstd` Median (MB/s) | `rust_zstd`（C `libzstd`）Median (MB/s) | Speedup |
| --- | ---: | ---: | ---: | ---: |
| Web 解压（1 MiB × 10） | 29.372 ms (357.00) | **19.705 ms** (532.13) | 8.852 ms (1184.55) | 0.67x vs `rust_ruzstd` |
| Web L3 压缩（1 MiB × 5） | 28.053 ms (186.89) | — | **9.439 ms** (555.45) | 0.34x vs `rust_zstd` |
| 二进制日志解压（1 MiB × 10） | 42.608 ms (246.10) | **33.079 ms** (316.99) | 12.702 ms (825.52) | 0.78x vs `rust_ruzstd` |
| 二进制日志 L3 压缩（1 MiB × 5） | 86.451 ms (60.65) | — | **21.369 ms** (245.35) | 0.25x vs `rust_zstd` |

stdout SHA-256：`ce547f687028b827577ad0a0bf2c84c9e71d663f54df593fe712ad74aa92dfe3` / `2b5d4428dca7838c019efd8f69db252906473b9ddedf19f0190d77c71f5b8c91` / `5f8e39c39b42cf20fad0f7f241155d9820aee99bc19dedc71cf02025a21edecd` / `abefb692fc74ff2a266a1de00f9d1a7501eb6685efcbb651262f0a4067362bab`。如实说明：解压与 L3 压缩仍落后（复测时本机有其他并发负载），已对接 `pionc` Wave L。以下为 `v0.1.0`（Wave 34）发布时数据，保留作历史记录。

参考实现：纯安全 Rust [`ruzstd`](https://crates.io/crates/ruzstd) `0.7.3`（解压基线，记作 `rust_ruzstd`）与 C [`libzstd`](https://github.com/facebook/zstd) `1.5.7`（经 Rust `zstd 0.13.5` / `zstd-sys 2.1.3+zstd.1.5.7`，记作 `rust_zstd`，压缩基线），均为 `--release`，锁定 `bench/rust/Cargo.lock`。环境：`Linux x86_64`（16 核共享机器，复测时 load average ≈ 16），`pionc 0.1.0`（abi `pionc-v0.19`），`--release`，`rustc 1.100.0`，`zstd` CLI `v1.5.7`；`sh packages/zstd/bench/run_bench.sh`（`scripts/bench_compare.py --warmup 1 --rounds 5`，严格交替）。解压语料为官方 `zstd -3` 压出的帧，压缩为 Level 3；每轮输出解出 / 压出字节数与摘要，各实现 stdout 逐字节一致。双向互通预言：8 个确定性语料（空、1 字节、64 KiB RLE、200 KiB 多块 RLE、32 KiB 高熵、CJK UTF-8、1 MiB Web、1 MiB 二进制日志）上官方 `zstd 1.5.7`（`-1` / `-3` / `-9` / `-19`，带与不带 `--check`）→ Pion 解压 64 / 64、多帧 + Skippable 帧 1 / 1、Pion Level 0 / 1 / 3 / 6（带与不带校验和）→ 官方 `zstd -d` 与 `ruzstd` 128 / 128，合计 **193 / 193** 逐字节一致、**0 偏差**。

#### 1. Web HTML / CSS / JS / JSON 解压（1 MiB × 10 = 10,485,760 B，官方 `zstd -3`）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_ruzstd`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd`（`--release`） | 61.486 | 54.625 | 64.708 | 170.54 | **5.43 MiB** | 0.70x |
| `rust_ruzstd`（`0.7.3 --release`） | 42.958 | 38.938 | 47.059 | 244.09 | 8.48 MiB | 1.00x (baseline) |
| `rust_zstd`（C `libzstd 1.5.7`） | **26.472** | 24.981 | 30.277 | 396.11 | 5.87 MiB | 1.62x |

stdout 83 B，SHA-256 `ce547f687028b827577ad0a0bf2c84c9e71d663f54df593fe712ad74aa92dfe3`（三端全部轮次一致）。

#### 2. Web HTML / CSS / JS / JSON L3 压缩（1 MiB × 5 = 5,242,880 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_zstd`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd`（`--release`） | 51.940 | 49.957 | 52.250 | 100.94 | **5.18 MiB** | 0.52x |
| `rust_zstd`（C `libzstd 1.5.7`） | **26.775** | 24.404 | 36.843 | 195.81 | 5.50 MiB | 1.00x (baseline) |

stdout 71 B，SHA-256 `2b5d4428dca7838c019efd8f69db252906473b9ddedf19f0190d77c71f5b8c91`（两端全部轮次一致；压缩基准的 stdout 是模式、级别与输入长度 / FNV-64 摘要，两端压缩字节本身不同，互通性由上文 193 项双向预言单独校验）。

#### 3. 结构化二进制日志解压（1 MiB × 10 = 10,485,760 B，官方 `zstd -3`）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_ruzstd`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd`（`--release`） | 104.792 | 104.661 | 110.227 | 100.06 | **5.62 MiB** | 0.70x |
| `rust_ruzstd`（`0.7.3 --release`） | 73.303 | 64.766 | 123.264 | 143.05 | 9.90 MiB | 1.00x (baseline) |
| `rust_zstd`（C `libzstd 1.5.7`） | **43.680** | 32.450 | 62.107 | 240.06 | 6.20 MiB | 1.68x |

stdout 83 B，SHA-256 `5f8e39c39b42cf20fad0f7f241155d9820aee99bc19dedc71cf02025a21edecd`（三端全部轮次一致）。

#### 4. 结构化二进制日志 L3 压缩（1 MiB × 5 = 5,242,880 B）

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_zstd`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_zstd`（`--release`） | 198.374 | 176.063 | 235.770 | 26.43 | 6.23 MiB | 0.37x |
| `rust_zstd`（C `libzstd 1.5.7`） | **72.980** | 64.343 | 85.313 | 71.84 | **6.00 MiB** | 1.00x (baseline) |

stdout 71 B，SHA-256 `abefb692fc74ff2a266a1de00f9d1a7501eb6685efcbb651262f0a4067362bab`（两端全部轮次一致）。

#### 压缩率（1 MiB 语料）

| Corpus | Raw Size | `zstd -3` | `pion_zstd` L3 | `pion_zstd` L6 |
| --- | ---: | ---: | ---: | ---: |
| Web HTML / CSS / JS / JSON | 1,048,576 B | **83,790 B (7.99%)** | 107,496 B (10.25%) | 100,949 B (9.63%) |
| 结构化二进制日志 | 1,048,576 B | **262,088 B (24.99%)** | 352,983 B (33.66%) | 323,238 B (30.83%) |

如实说明：解压落后纯安全 Rust `ruzstd 0.7.3`（0.70×），与 C `libzstd 1.5.7` 差约 2.3–2.4 倍；L3 压缩落后 `libzstd`（0.52× / 0.37×），且压缩器只用 Predefined / RLE 序列编码与 Direct Huffman 权重，各级压缩率均低于 `zstd -1`（红队 INFO I-5）。峰值 RSS 解压时低于 `ruzstd`、与 `libzstd` 持平。本次复测在高负载共享机器上进行，绝对耗时高于包 README 记录（包 README 为 0.60× / 0.33× / 0.47× / 0.22×），比值随机器负载浮动。

红队（独立，`RT-zstd`，首轮 `SIGN-OFF` 于 `2f0490f`）：0 P0 / 0 P1 / 0 P2。`STRICT=1 sh packages/zstd/audit/run_audit.sh` `OPEN findings: none`、exit 0：包单测 8 / 8、对照用例 16 / 16 × 4 模；1,159 / 1,159 合法流逐字节一致；222 / 222 RFC 畸形帧；7,000 / 7,000 变异 fuzz 与独立参考模型一致；960 / 960 压缩帧被 `libzstd` / `ruzstd` / `zstd -d` 互通解出；xxHash64 对 `twox-hash 2.1.5` 0 偏差；27 / 27 DoS 炸弹 native 与 Wasm32 `--release` 一致且在预算内（最坏为默认 64 MiB 输出上限下的 RLE / 匹配 / 多帧炸弹，约 0.4–0.5 s、116 MiB 后 `LimitExceeded`，自定义 64 KiB 上限下 ≤ 0.01 s、≤ 4 MiB）；25 / 25 注入缺陷被门禁捕获。

### `bigint` (`v0.1.0`)

Measured on `Linux x86_64` (shared build host) with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.22, self-hosted)` (`--release`), `go1.24.4`, and `moon 0.1.20261119` (`--target native --release`) via `scripts/bench_compare.py` (`--warmup 1 --rounds 5`, strictly interleaved, mandatory stdout SHA-256 byte-for-byte verification).

#### 1. `pidigits` (`N = 2500`, 4,142 B stdout)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Speedup (vs `go_big`) |
| --- | ---: | ---: | ---: | ---: | ---: |
| `pion_buf` (`BigIntBuf`) | 410.386 | 365.872 | 905.533 | 164154.22 | **2.58x** |
| `pion_imm` (immutable `BigInt`) | 479.667 | 391.374 | 731.743 | 191866.76 | **2.21x** |
| `moonbit` (`core/bigint`) | 511.851 | 227.424 | 553.491 | 204740.29 | 2.07x |
| `go_big` (`math/big`) | 1058.243 | 631.957 | 1536.305 | 423297.29 | 1.00x (baseline) |

stdout SHA-256 `32d5af36b0c5eb370536b97699a5f9d67e4c49d937bf45f02caee5cbaa7b3c19` (all implementations and rounds identical).

#### 2. Multi-Limb Multiply + Knuth `div_rem` (2,000 rounds, 512×384-bit, 159 B stdout)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Speedup (vs `go_big`) |
| --- | ---: | ---: | ---: | ---: | ---: |
| `pion` (`BigInt`) | 40.453 | 21.625 | 63.483 | 20226.26 | 0.59x |
| `go_big` (`math/big`) | 23.911 | 18.596 | 81.969 | 11955.37 | 1.00x (baseline) |
| `moonbit` (`core/bigint`) | 23.984 | 13.758 | 71.886 | 11992.11 | 1.00x |

stdout SHA-256 `e2c4f488962288ba67041c075c1befc355efe0e27f24b879722b5cdb2dac9b7d` (all implementations and rounds identical).

如实说明：本次在共享高负载机器上实测，绝对耗时存在一定抖动；`pidigits N=2500` 中加入 O(1) `rem_est >= q` 短路后，`pion_buf` 与 `pion_imm` 均显著快于 Go `math/big`（2.21×–2.58×），与 MoonBit `core/bigint` 处于同一梯队（MoonBit 单轮 min 最低为 `227.4 ms`），`pion_buf` 与 `pion_imm` 之间在噪声范围内互有胜负；512×384 位乘除循环（`40.45 ms`，min `21.63 ms`）落后 Go（`23.91 ms`，0.59×）与 MoonBit（`23.98 ms`，min `13.76 ms`），主要来自纯 schoolbook + QBE 32-bit limb 除法循环未展开。

<a name="netstack"></a>

## `netstack` v0.1.0

Two raw IPv4 TCP endpoints transfer the repository README 256 times (53,454,080 bytes) over a loss-free virtual link with MTU 1,500 and 65,536-byte send and receive buffer limits. Linux x86_64 (Xeon Platinum 8581C), Pion `56d114a3`, and Rust 1.96.0 with smoltcp 0.12.0 `--release` and LTO. One warmup and five interleaved rounds via `scripts/bench_compare.py`. Peak RSS comes from five additional interleaved runs measured with Linux `wait4`.

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Pion netstack | 284.274 | 235.985 | 326.638 | 188.04 | 2.45 MB | 0.34× |
| Pion netstack before transport review changes (`d1daf0f`) | 274.000 | 232.725 | 343.399 | 195.09 | 2.70 MB | 0.35× |
| smoltcp | 95.515 | 94.721 | 124.959 | 559.64 | 2.59 MB | 1.00× |

The stdout output (byte count and rolling hash of delivered payload) was identical in every timed run. SHA-256 `a8a39cc5b392b1cac7d7fd78c3d4aa66a6124a1d0e911ba9271d06f2339b2434`. Reproduce the current implementation and reference comparison with `sh packages/netstack/bench/run_bench.sh`.

## Network protocol packages `netaddr`, `noise`, `wireguard` 0.1.0

Same Linux x86_64 host (Ryzen 7 PRO 8845HS), Pion `22eabaa7` release builds and Go 1.24.4. Each comparison used one warmup, five interleaved rounds, matching inputs and SHA-256-identical stdout. Reproduce with `sh scripts/bench_network.sh`.

| Workload | Implementation | Median (ms) | Min (ms) | p95 (ms) | ns/op | Peak RSS (MiB) | Speedup vs Go |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 400,000 dual-stack CIDR parses, masks and formats | Pion | 71.653 | 67.399 | 108.031 | 179.13 | 1.87 | 0.92× |
| Same CIDR workload | Go `net/netip` | 65.658 | 55.306 | 82.749 | 164.14 | 6.91 | 1.00× |
| 1,000 alternating Noise IK and IKpsk2 handshake round trips | Pion | 2939.388 | 2409.823 | 3033.262 | 2939387.70 | 2.00 | 0.15× |
| Same Noise workload | Go `flynn/noise` v1.1.0 | 438.671 | 425.516 | 476.515 | 438671.15 | 7.73 | 1.00× |
| 60,000 in-place WireGuard seal/open pairs, 1,200-byte payload | Pion | 842.946 | 803.817 | 893.731 | 14049.10 | 1.86 | 0.08× |
| Same WireGuard workload | Go `x/crypto/chacha20poly1305` v0.37.0 | 71.301 | 61.262 | 97.688 | 1188.35 | 2.14 | 1.00× |

The Pion runs used less peak RSS and took longer in all three workloads. The WireGuard comparison covers the data record and AEAD only. The Noise comparison includes both handshake messages, payload authentication and the transcript hash. Pion allocation profiling at sample rate 1 recorded zero heap allocations in transport and AEAD across 60,000 successful seal/open pairs. The process made 95 allocations (6,648 bytes) outside that loop for setup and output.

- `netaddr` SHA-256: `947e62a7281f106b4e3eab46f58fbfa7b581da12b9a40e731d7bb6cefea5c465`
- `noise` SHA-256: `e0f3e92197f6c73f17cb5380d49b8c9f103f99ffcca29617d5ee68f11da2446f`
- `wireguard` SHA-256: `12f1eafb7069abe2cc24622246669f95cf06a447b33b569d2b53f000755f56c8`

### `tls13` (`v0.6.5`): running transcript hash

Run 2026-12-14 on an otherwise idle cloud VM (Intel Xeon @ 2.20 GHz, 12 vCPUs, AVX-512F and
AES-NI but no SHA extensions, so `crypto_accel` SHA-256 runs its portable C block function; one-minute
load average 2.77 when the runs started, just after the builds, 1.67 at the end), every process
pinned to core 1 (`taskset -c 1`); Pion `974cc451` bootstrapped from the seed on the VM,
`--release`; Rust 1.100.1 `--release` with fat LTO and one codegen unit; rustls 0.23.49
(aws-lc-rs). `scripts/bench_compare.py`, 1 warmup and 9 strictly interleaved rounds, stdout SHA-256
identical across all implementations and rounds. 0.6.4 (`964e9a02`) and 0.6.5 built from the same
bench driver and measured in the same rounds.

| Workload | Implementation | Median / min / p95 (ms) | Throughput | Peak RSS (MiB) | vs baseline |
| --- | --- | ---: | ---: | ---: | ---: |
| 2,000 handshakes X25519 + 4 B ping | `pion_0.6.4` | 872.0 / 871.3 / 876.8 | 435,989 ns/op | 2.75 | 0.63× |
| 2,000 handshakes X25519 + 4 B ping | `pion_0.6.5` | 827.9 / 824.9 / 829.9 | 413,941 ns/op | 2.62 | 0.67× |
| 2,000 handshakes X25519 + 4 B ping | `rustls` | 552.1 / 550.3 / 558.6 | 276,063 ns/op | 4.25 | 1.00× |
| 2,000 handshakes X25519MLKEM768 + 4 B ping | `pion_0.6.4` | 1,494.0 / 1,490.8 / 1,517.5 | 747,003 ns/op | 2.75 | 0.53× |
| 2,000 handshakes X25519MLKEM768 + 4 B ping | `pion_0.6.5` | 1,221.1 / 1,217.7 / 1,230.7 | 610,564 ns/op | 2.75 | 0.65× |
| 2,000 handshakes X25519MLKEM768 + 4 B ping | `rustls` | 791.3 / 786.4 / 794.9 | 395,652 ns/op | 4.50 | 1.00× |
| 2,000 QUIC v1 TLS handshakes | `pion_0.6.4` | 823.8 / 818.7 / 827.7 | 411,895 ns/op | 2.75 | 0.75× |
| 2,000 QUIC v1 TLS handshakes | `pion_0.6.5` | 774.6 / 771.0 / 777.8 | 387,295 ns/op | 2.75 | 0.80× |
| 2,000 QUIC v1 TLS handshakes | `rustls` | 619.0 / 613.8 / 621.3 | 309,508 ns/op | 4.25 | 1.00× |
| 64 MiB as 16 KiB records, AES-128-GCM | `pion_0.6.4` | 80.6 / 79.8 / 82.3 | 832.7 MB/s | 2.75 | 1.23× |
| 64 MiB as 16 KiB records, AES-128-GCM | `pion_0.6.5` | 80.4 / 79.7 / 82.1 | 835.2 MB/s | 2.75 | 1.24× |
| 64 MiB as 16 KiB records, AES-128-GCM | `rustls` | 99.3 / 98.8 / 102.5 | 675.7 MB/s | 4.25 | 1.00× |
| 64 MiB as 16 KiB records, ChaCha20-Poly1305 | `pion_0.6.4` | 91.1 / 90.5 / 91.7 | 736.7 MB/s | 2.75 | 1.64× |
| 64 MiB as 16 KiB records, ChaCha20-Poly1305 | `pion_0.6.5` | 90.7 / 90.1 / 91.9 | 740.2 MB/s | 2.75 | 1.64× |
| 64 MiB as 16 KiB records, ChaCha20-Poly1305 | `rustls` | 149.0 / 148.6 / 149.2 | 450.5 MB/s | 4.38 | 1.00× |

Hashes: `13a28d48…` (both handshake rows), `f5221864…` (QUIC), `a6ae5787…` (bulk). 0.6.4 hashed
the whole transcript again for every `Hash(transcript)`: about five times per side (handshake
keys, CertificateVerify, both Finished, the application secrets), each over everything so far.
0.6.5 keeps a running SHA-256 / SHA-384 and takes a digest of its state, so each message is hashed
once. Handshakes are 5.1 % (X25519), 18.3 % (X25519MLKEM768: the hellos carry the 1,184- and 1,088-byte
key shares, so the re-hashed prefix was longest) and 6.0 % (QUIC) faster; the record rows do not touch the
transcript and are unchanged (within 0.5 %). The gain depends on the SHA-256 speed: on Apple M5 Max
(ARMv8 SHA-256 instructions; `/usr/bin/time -l`, 3,000 handshakes, two runs each) instructions
retired drop 1.3 % (X25519, 6.85 → 6.77 G), 4.1 % (X25519MLKEM768, 9.84 → 9.44 G) and 1.4 % (QUIC,
6.60 → 6.51 G). A second run on a 2-vCPU Xeon @ 2.00 GHz cloud VM (no SHA extensions, noisier: p95
up to 1.84× the median) gave the same picture: −4.7 %, −16.0 % and −6.2 % for the three handshakes.

### `tls13` (`v0.6.4`): block copies for handshake encoding and the transcript

Run 2026-12-14 on an otherwise idle Colab VM (Intel Xeon @ 2.20 GHz, 12 vCPUs; one-minute load
average 2.09 when the runs started, just after the builds, 1.20–1.92 between workloads and 1.36 at
the end), every process pinned to core 1 (`taskset -c 1`); Pion `974cc451` bootstrapped
from the seed on the VM, `--release`; Rust 1.100.1 `--release` with fat LTO and one codegen unit.
`scripts/bench_compare.py`, 1 warmup and 9 strictly interleaved rounds, stdout SHA-256 identical
across all implementations and rounds. Old (`61bf8ce5`) and new packages built from the same
bench drivers in the same rounds. The Pion driver now builds its client and server configurations once, as the rustls
program builds its `Arc` configs once (before, it re-parsed the certificate and re-hashed the pin
per session); both versions ran with it. rustls 0.23.49 (aws-lc-rs).

| Workload | Implementation | Median / min / p95 (ms) | Throughput | Peak RSS (MiB) | vs baseline |
| --- | --- | ---: | ---: | ---: | ---: |
| 2,000 handshakes X25519 + 4 B ping | `pion_0.6.3` | 895.6 / 893.0 / 899.2 | 447,790 ns/op | 2.75 | 0.62× |
| 2,000 handshakes X25519 + 4 B ping | `pion_0.6.4` | 876.9 / 875.6 / 882.9 | 438,471 ns/op | 2.75 | 0.63× |
| 2,000 handshakes X25519 + 4 B ping | `rustls` | 556.5 / 554.1 / 560.4 | 278,262 ns/op | 4.25 | 1.00× |
| 2,000 handshakes X25519MLKEM768 + 4 B ping | `pion_0.6.3` | 1,600.6 / 1,593.2 / 1,613.0 | 800,313 ns/op | 2.88 | 0.50× |
| 2,000 handshakes X25519MLKEM768 + 4 B ping | `pion_0.6.4` | 1,498.7 / 1,490.7 / 1,504.3 | 749,368 ns/op | 2.75 | 0.53× |
| 2,000 handshakes X25519MLKEM768 + 4 B ping | `rustls` | 793.7 / 789.1 / 796.5 | 396,856 ns/op | 4.50 | 1.00× |
| 2,000 QUIC v1 TLS handshakes | `pion_0.6.3` | 833.8 / 828.5 / 838.4 | 416,879 ns/op | 2.75 | 0.74× |
| 2,000 QUIC v1 TLS handshakes | `pion_0.6.4` | 824.9 / 821.0 / 833.5 | 412,436 ns/op | 2.75 | 0.75× |
| 2,000 QUIC v1 TLS handshakes | `rustls` | 618.7 / 615.3 / 625.8 | 309,332 ns/op | 4.25 | 1.00× |
| 64 MiB as 16 KiB records, AES-128-GCM | `pion_0.6.3` | 81.9 / 80.5 / 83.5 | 819.8 MB/s | 2.75 | 1.22× |
| 64 MiB as 16 KiB records, AES-128-GCM | `pion_0.6.4` | 81.4 / 80.2 / 82.7 | 824.4 MB/s | 2.75 | 1.23× |
| 64 MiB as 16 KiB records, AES-128-GCM | `rustls` | 100.0 / 99.3 / 100.3 | 671.4 MB/s | 4.12 | 1.00× |
| 64 MiB as 16 KiB records, ChaCha20-Poly1305 | `pion_0.6.3` | 91.6 / 90.9 / 99.9 | 732.7 MB/s | 2.75 | 1.64× |
| 64 MiB as 16 KiB records, ChaCha20-Poly1305 | `pion_0.6.4` | 91.4 / 90.7 / 92.4 | 734.5 MB/s | 2.75 | 1.64× |
| 64 MiB as 16 KiB records, ChaCha20-Poly1305 | `rustls` | 150.0 / 149.4 / 154.8 | 447.3 MB/s | 4.50 | 1.00× |

Hashes: `13a28d48…` (both handshake rows), `f5221864…` (QUIC), `a6ae5787…` (bulk). The bulk rows
are ahead of rustls on this host (it has no VAES; the earlier EPYC host had). The hybrid handshake
gains 6.4 % here and 18 % in instructions on Apple M5 Max (`/usr/bin/time -l`: 12.07 → 9.91 G for
3,000 handshakes; X25519: 7.53 → 6.87 G): `StringBuilder::write_bytes` copies byte by byte with Pion
`974cc451` (one runtime call per byte), and the 1,184- and 1,088-byte ML-KEM key shares went
through it several times per handshake; 0.6.4 encodes into a growing byte buffer with block
copies, hashes the transcript in place and writes `HkdfLabel` into one exactly sized buffer.
What remains is mostly cryptography (X25519, Ed25519, ML-KEM, SHA-256 are 60–75 % of the samples;
the `crypto_accel` kernels match `ring` on M5 Max: X25519 key generation + agreement 22.0 vs
23.2 µs, Ed25519 sign 7.0 vs 6.6 µs, verify 18.5 vs 18.4 µs) against aws-lc-rs's assembly, plus one
avoidable cost: `ServerKey::Ed25519` holds a seed, so every server handshake re-derives the key pair
(SHA-512 + one base-point multiplication, 7 µs of a 14 µs signature); caching it needs an API change.

### `tls13` (`v0.6.3`): ML-KEM-768 and ChaCha20-Poly1305 on `crypto_accel` 0.1.5

Google Colab VM: Linux x86_64 (kernel 6.6), AMD EPYC 9B45 (Zen 5, AVX-512), 48 vCPUs, idle (1-minute load average 1.42 at the start, 1.04 at the end, our own benchmark process included); every process pinned to one core with `taskset -c 1`. Pion `974cc451` (`pionc` bootstrapped from the seed on the same VM) `--release`, C kernels built by GCC 13.3.0; Rust 1.100.1 `--release` with fat LTO and one codegen unit (`CARGO_PROFILE_RELEASE_LTO=fat CARGO_PROFILE_RELEASE_CODEGEN_UNITS=1`, also for benches whose `Cargo.toml` asks for thin LTO). `scripts/bench_compare.py`, 1 warmup and 9 strictly interleaved rounds; stdout SHA-256 identical across all implementations and rounds (hashes below). Previous releases were built from `60fd94d6` and measured in the same rounds.

0.6.3 switches the X25519MLKEM768 key share from the `mlkem768` package to `crypto_accel::mlkem768_*` (identical bytes; the portable package still runs on Wasm32) and gets the faster ChaCha20-Poly1305 and Ed25519 kernels of `crypto_accel` 0.1.5. Same programs as `sh packages/tls13/bench/run_bench.sh` (Go not run here).

| Workload | Implementation | Median / min / p95 (ms) | Throughput | Peak RSS (MiB) | vs baseline |
| --- | --- | ---: | ---: | ---: | ---: |
| 2,000 handshakes + 4 B ping (X25519) | `pion_0.6.3` | 369.9 / 369.5 / 370.8 | 184,965 ns/op | 2.62 | 0.61× |
| 2,000 handshakes + 4 B ping (X25519) | `pion_0.6.2` | 387.3 / 385.5 / 388.1 | 193,634 ns/op | 2.25 | 0.58× |
| 2,000 handshakes + 4 B ping (X25519) | `rustls` | 223.9 / 223.3 / 224.9 | 111,956 ns/op | 4.50 | 1.00× |
| 2,000 handshakes (X25519MLKEM768) | `pion_0.6.3` | 546.8 / 544.7 / 547.8 | 273,408 ns/op | 2.62 | 0.58× |
| 2,000 handshakes (X25519MLKEM768) | `pion_0.6.2` | 1038.3 / 1033.3 / 1044.2 | 519,133 ns/op | 2.25 | 0.30× |
| 2,000 handshakes (X25519MLKEM768) | `rustls` | 315.6 / 314.8 / 316.0 | 157,795 ns/op | 4.50 | 1.00× |
| 2,000 QUIC v1 TLS handshakes | `pion_0.6.3` | 349.8 / 348.7 / 353.0 | 174,893 ns/op | 2.62 | 0.68× |
| 2,000 QUIC v1 TLS handshakes | `pion_0.6.2` | 366.3 / 365.8 / 366.7 | 183,173 ns/op | 2.25 | 0.65× |
| 2,000 QUIC v1 TLS handshakes | `rustls` | 239.0 / 238.8 / 239.5 | 119,519 ns/op | 4.12 | 1.00× |
| 256 MiB, AES-128-GCM | `pion_0.6.3` | 103.1 / 102.9 / 103.4 | 2,603 MB/s | 2.62 | 0.61× |
| 256 MiB, AES-128-GCM | `pion_0.6.2` | 103.2 / 103.1 / 103.4 | 2,601 MB/s | 2.25 | 0.61× |
| 256 MiB, AES-128-GCM | `rustls` | 63.2 / 63.0 / 63.9 | 4,245 MB/s | 4.50 | 1.00× |
| 256 MiB, ChaCha20-Poly1305 | `pion_0.6.3` | 212.2 / 211.9 / 212.3 | 1,265 MB/s | 2.62 | 1.12× |
| 256 MiB, ChaCha20-Poly1305 | `pion_0.6.2` | 340.5 / 340.4 / 341.1 | 788 MB/s | 2.25 | 0.70× |
| 256 MiB, ChaCha20-Poly1305 | `rustls` | 238.5 / 238.1 / 238.9 | 1,126 MB/s | 4.12 | 1.00× |

- 2,000 handshakes + 4 B ping (X25519): `13a28d4889e7bf818f8c336668ce5ea8d977f2391a67ff9e92f69db48d75474c`
- 2,000 handshakes (X25519MLKEM768): `13a28d4889e7bf818f8c336668ce5ea8d977f2391a67ff9e92f69db48d75474c`
- 2,000 QUIC v1 TLS handshakes: `f522186410e8cdecd91e5866e400a97316f87f18ba1cf958790b0b0674efa9cd`
- 256 MiB, AES-128-GCM: `a7f9f622281b1d08acebce509cc65c1ab08e04018af0f466e66754ce6229fd6a`
- 256 MiB, ChaCha20-Poly1305: `a7f9f622281b1d08acebce509cc65c1ab08e04018af0f466e66754ce6229fd6a`

- The hybrid handshake is 1.90× faster than 0.6.2 (0.30× → 0.58× of rustls); ChaCha20-Poly1305 bulk is 1.60× faster and now ahead of rustls (1.12×).
- X25519 and QUIC handshakes gain 4–5%. AES-128-GCM bulk is unchanged between the releases (0.61× of rustls).

### `tls13` (`v0.6.0`): client and server against rustls

2026-12-14, AMD Ryzen 7 PRO 8845HS (one pinned core, shared host), Pion `835e38ca` `--release`, rustls 0.23.49 (aws-lc-rs) and Go 1.24.4, `sh packages/tls13/bench/run_bench.sh` (1 warmup, 9 interleaved rounds, stdout SHA-256 identical). Pion `TlsClient` <-> `TlsServer` and `QuicTlsClient` <-> `QuicTlsServer`; rustls and Go also run both ends in one process. Method, hashes and the profile breakdown: [packages/tls13/BENCHMARKS.md](packages/tls13/BENCHMARKS.md).

| Workload | Implementation | Median / min / p95 (ms) | ns/op | MB/s | Peak RSS (MiB) | vs rustls |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 2,000 handshakes + 4 B ping (X25519) | `pion` | 468.9 / 446.7 / 491.5 | 234,455 | — | 2.79 | 0.66× |
| 2,000 handshakes + 4 B ping (X25519) | `rustls` | 308.3 / 294.2 / 360.8 | 154,163 | — | 4.61 | 1.00× |
| 2,000 handshakes + 4 B ping (X25519) | `go_crypto_tls` | 648.6 / 613.1 / 697.1 | 324,302 | — | 11.49 | 0.48× |
| 2,000 handshakes (X25519MLKEM768) | `pion` | 1224.4 / 1177.2 / 1318.2 | 612,218 | — | 2.66 | 0.33× |
| 2,000 handshakes (X25519MLKEM768) | `rustls` | 403.5 / 382.5 / 424.0 | 201,769 | — | 4.93 | 1.00× |
| 2,000 QUIC v1 TLS handshakes | `pion` | 491.8 / 427.2 / 649.3 | 245,900 | — | 2.79 | 0.72× |
| 2,000 QUIC v1 TLS handshakes | `rustls` | 353.3 / 301.5 / 435.8 | 176,671 | — | 4.38 | 1.00× |
| 256 MiB, AES-128-GCM | `pion` | 118.7 / 109.1 / 131.0 | — | 2,262 | 2.79 | 0.83× |
| 256 MiB, AES-128-GCM | `rustls` | 98.9 / 95.2 / 106.8 | — | 2,715 | 4.70 | 1.00× |
| 256 MiB, AES-128-GCM | `go_crypto_tls` | 130.0 / 120.6 / 143.9 | — | 2,065 | 6.95 | 0.76× |
| 256 MiB, ChaCha20-Poly1305 | `pion` | 348.1 / 329.4 / 375.5 | — | 771 | 2.84 | 0.69× |
| 256 MiB, ChaCha20-Poly1305 | `rustls` | 239.9 / 224.3 / 246.8 | — | 1,119 | 4.56 | 1.00× |

Pion is behind rustls on every row (0.33–0.83×) and ahead of Go `crypto/tls` on handshakes and AES-GCM bulk. The hybrid handshake runs ML-KEM-768 in pure Pion.

### `tls13` (`v0.1.0`)

Measured on `Linux x86_64` (shared 8-core `INTEL(R) XEON(R) PLATINUM 8581C` build host, under load) with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.24, self-hosted)` (`AFK-surf/pion@56d114a3`, `--release`) and `go1.24.4` via `sh packages/tls13/bench/run_bench.sh` (`scripts/bench_compare.py`, `--warmup 1 --rounds 5`, strictly interleaved, mandatory stdout SHA-256 byte-for-byte verification). Both implementations run client and server in one process: TLS 1.3, X25519, `TLS_AES_128_GCM_SHA256`, Ed25519 leaf pinned by SHA-256 (no chain verification). Go: `crypto/tls` client + server over `net.Pipe`. Pion: `tls13::TlsClient` against a minimal in-process responder (`bench/pion_bench`) doing the same per-handshake public-key work (ephemeral X25519 key + ECDH on both sides, Ed25519 sign + verify).

#### 1. 2,000 full handshakes + 4-byte ping (32 B stdout)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `go_crypto_tls`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 4253.475 | 4062.703 | 5861.398 | 2126737.27 | N/A | 0.28x |
| `go_crypto_tls` | 1188.776 | 1156.277 | 1246.115 | 594388.24 | N/A | 1.00x (baseline) |

stdout SHA-256 `a08ad42c5e9d8b34ba39e73b1917714fc71e7b50fc0bdc6771cd35b6df1451ed` (all implementations and rounds identical).

#### 2. 1 handshake + 64 MiB client → server application records (16 KiB writes, 30 B stdout)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `go_crypto_tls`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 3137.806 | 2793.049 | 3517.447 | 21.39 | N/A | 0.10x |
| `go_crypto_tls` | 325.477 | 291.084 | 330.788 | 206.19 | N/A | 1.00x (baseline) |

stdout SHA-256 `a2312e61a71c3b9755362a242f629e65db93d89d20de822434d4fa0742903a34` (all implementations and rounds identical).

如实说明：两项均落后 Go。握手 0.28×（2.13 ms vs 0.59 ms / 次）主要来自 `crypto` 的纯 Pion X25519 / Ed25519 对比 Go 手写汇编；记录收发 0.10×（21.4 vs 206.2 MB/s）主要来自 `crypto` 的可移植软件 AES-GCM 对比 Go 的 AES-NI + CLMUL，以及记录层每条记录的拷贝。主机无 `/usr/bin/time`，峰值 RSS 未采集。

## AEAD and record data-plane update

Baseline `6176f91`, Linux x86_64 on an AMD Ryzen 7 PRO 8845HS, Pion `22eabaa7` native release, and Go 1.26.0. Each comparison pins all implementations to the same logical CPU and runs one warmup and five rotating rounds with `scripts/bench_compare.py`. GNU Time 1.9 records peak RSS. The host was shared.

The crypto cases use the inputs from `packages/crypto/bench/run_bench.sh`. The AES small-packet rate counts one operation per seal or open. Both bulk rates count processed bytes in both operations.

| Workload | Implementation | Median / min / p95 (ms) | ns/op | MB/s | Peak RSS (MiB) | Speed vs baseline |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| ChaCha20-Poly1305, 4 MiB pair | before | 98.3 / 93.9 / 101.2 | — | 85.31 | 2.29 | 1.00× |
| ChaCha20-Poly1305, 4 MiB pair | after | 94.4 / 89.5 / 98.1 | — | 88.86 | 2.32 | 1.04× |
| ChaCha20-Poly1305, 4 MiB pair | go | 14.4 / 13.9 / 15.2 | — | 581.75 | 7.22 | 6.82× |
| AES-256-GCM, 256 B packets | before | 4666.1 / 3735.8 / 6062.0 | 15,554 | 16.46 | 2.18 | 1.00× |
| AES-256-GCM, 256 B packets | after | 3968.2 / 3549.5 / 4329.4 | 13,227 | 19.35 | 2.18 | 1.18× |
| AES-256-GCM, 256 B packets | go | 136.9 / 118.7 / 245.3 | 456 | 560.98 | 9.05 | 34.08× |
| AES-256-GCM, 64 KiB pairs | before | 3514.7 / 3242.2 / 3838.1 | 3,514,665 | 37.29 | 2.27 | 1.00× |
| AES-256-GCM, 64 KiB pairs | after | 3340.3 / 3135.5 / 3483.7 | 3,340,250 | 39.24 | 2.31 | 1.05× |
| AES-256-GCM, 64 KiB pairs | go | 94.2 / 89.3 / 104.0 | 94,229 | 1390.99 | 8.22 | 37.30× |

All timed outputs matched byte for byte.

- ChaCha20-Poly1305, 4 MiB pair `9db22190a99f30db58021231553e710a5d8565def80c3f5ca966f892fb4aca06`
- AES-256-GCM, 256 B packets `1ba141137b446d4f7a6ee007e38d45e91d7d6ac880359fde80e2e1c4309af10b`
- AES-256-GCM, 64 KiB pairs `2ff467f7562587b6c048b0e0d40609def2bb56297f58fdab050a0bc86e46a4c0`

Pion allocation profiling at sample rate 1 gives the following total managed and backing heap bytes. The AES numbers divide the full process totals by 150,000 small pairs or 1,000 large pairs, so they include setup. The ChaCha20 benchmark performs one bulk pair.

| Metric | Before | After | Change |
| --- | ---: | ---: | ---: |
| ChaCha20-Poly1305, allocated bytes per 4 MiB pair | 8,541,478 | 8,541,478 | 0 |
| AES-256-GCM, allocated bytes per 256 B pair | 6,400 | 6,112 | −288 (−4.50%) |
| AES-256-GCM, allocated bytes per 64 KiB pair | 137,039 | 136,751 | −288 (−0.21%) |
| Crypto release Wasm smoke build | 224,614 B | 223,816 B | −798 B (−0.36%) |

TLS bulk ran at 24.63 → 24.08 MB/s and 20.34 → 22.50 MB/s. Allocated bytes per application record fell by 50.5%. WireGuard TransportScratch improved from 17,809 to 16,122 ns per pair. Peer event processing improved from 18,445 to 17,211 ns per pair. Full timings, allocation methodology and Wasm sizes are in the [TLS benchmarks](packages/tls13/BENCHMARKS.md) and [WireGuard benchmarks](packages/wireguard/BENCHMARKS.md).

## Post-quantum packages `sha3`, `mlkem768` 0.1.0

Same Linux x86_64 sandbox (2 paravirtual vCPUs), Pion `22eabaa7` release builds and Go 1.24.4 standard library. Each comparison used one warmup, five interleaved rounds, matching inputs and SHA-256-identical stdout. Peak RSS was not available on this host. Reproduce with `sh scripts/bench_pqc.sh`.

| Workload | Implementation | Median (ms) | Min (ms) | p95 (ms) | Throughput | ns/op | Speedup vs Go |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 32 SHA3-256 digests of 1 MiB plus a 1 MiB SHAKE256 squeeze | Pion | 492.194 | 491.847 | 492.337 | 70.30 MB/s | 14914962.58 | 0.40× |
| Same SHA3 workload | Go `crypto/sha3` | 194.966 | 194.656 | 195.255 | 177.48 MB/s | 5908071.45 | 1.00× |
| 1,000 ML-KEM-768 `KeyGen(d ‖ z)` + `Decaps` rounds | Pion | 484.057 | 483.870 | 485.108 | — | 484056.66 | 0.62× |
| Same ML-KEM workload | Go `crypto/mlkem` | 300.611 | 299.459 | 301.357 | — | 300610.89 | 1.00× |

Pion was slower in both workloads. Go's amd64 Keccak permutation is hand-written assembly, while the Pion permutation is portable straight-line `UInt64` code that is also the `#verify` kernel. The ML-KEM workload decapsulates a fixed-pattern ciphertext, so every round takes the implicit-rejection path: full decryption, re-encryption, constant-time comparison and selection. Pion keeps every coefficient in canonical form and reduces after each multiplication, without lazy reduction. Go's public API has no deterministic encapsulation, so encapsulation is measured only inside decapsulation.

- `sha3` SHA-256: `56628e148a5e33247dbb803f87ed9a04f66a43d229f23d9f9d7d73146a38eee9`
- `mlkem768` SHA-256: `98e889f791c90f072f490905f2fb762aecdd2733072611978d5459704c4927a2`

## crypto_accel 0.1.15 — AES-GCM tail and tag

A is 0.1.14 at `e35a77ed`. B overlaps encryption of J0 with tail counters,
uses one eight-lane round loop for longer tails and hashes short AAD directly.
The schedule format and API are unchanged. On Linux x86-64 (Xeon, 2.20 GHz)
each group ran on one logical CPU with one warmup and nine measured rounds.
A copy of `scripts/bench_compare.py` reversed the entire implementation order
on alternate measured rounds. All stdout SHA-256 digests matched within each
group. Timing includes process startup. Each cell for an implementation gives
median [min, p95] milliseconds / MB per second / peak RSS in MiB. Ratios give
A/B for the medians and the median [min, p95] of nine paired A/B times.
Values above 1 favor B. Percentiles use linear interpolation.

### C seal and open

Each iteration seals and opens one record in place with a cached key. AAD is
13 bytes. Plaintext byte i is (37i + 91) mod 256, key and AAD use offsets 17
and 29. The iteration counter occupies the last four bytes of a 12-byte nonce
in big-endian order. Each row uses floor(110000000 / (190 + 0.27 × size))
iterations. Both directions count toward throughput. The first and last
ciphertext and tag are checked byte for byte against OpenSSL 3.0.13 EVP.
The output includes a rolling digest sampling one tag byte per iteration and
SHA-256 of the last recovered plaintext with its tag. EVP runs in each round
as a timing reference and reuses the key with a fresh IV.

The geometric mean of the 16 paired medians at 20, 1000, 1200 and 1452 bytes
is 1.0424×. All 16 improve. The four 64-byte cases improve by 6.99–10.81%.
At 256 bytes GCC loses 0.39% for AES-128 and gains 0.31% for AES-256.
Clang gains 6.23% and 5.48%, respectively. At 16 KiB the paired medians
range from effectively flat to 1.0295×.

| Compiler, AES bits, bytes | A | B | Median ratio | Paired ratio | EVP |
|---|---|---|---:|---|---|
| gcc-128-20 | 105.46 [105.15, 105.75] / 213.5 / 5.50 | 97.25 [96.95, 97.62] / 231.5 / 5.50 | 1.0844 | 1.0852 [1.0799, 1.0872] | 415.72 [415.04, 418.71] / 54.2 / 5.50 |
| gcc-128-64 | 86.10 [85.83, 88.98] / 788.9 / 5.62 | 80.82 [80.01, 86.52] / 840.5 / 5.62 | 1.0653 | 1.0699 [0.9951, 1.0770] | 393.72 [392.70, 398.47] / 172.5 / 5.50 |
| gcc-128-256 | 114.56 [114.29, 114.91] / 1897.3 / 5.62 | 115.06 [114.78, 115.92] / 1889.0 / 5.62 | 0.9956 | 0.9961 [0.9837, 0.9987] | 363.67 [363.16, 364.61] / 597.7 / 5.50 |
| gcc-128-1000 | 191.93 [186.48, 192.84] / 2491.9 / 5.62 | 186.37 [183.99, 186.83] / 2566.2 / 5.50 | 1.0298 | 1.0290 [1.0096, 1.0371] | 303.62 [301.09, 307.89] / 1575.2 / 5.50 |
| gcc-128-1200 | 184.96 [182.93, 187.89] / 2777.0 / 5.62 | 180.53 [178.59, 181.93] / 2845.0 / 5.62 | 1.0245 | 1.0253 [1.0113, 1.0387] | 281.15 [278.94, 284.52] / 1826.9 / 5.38 |
| gcc-128-1452 | 199.60 [196.57, 201.34] / 2749.7 / 5.62 | 194.80 [192.07, 196.66] / 2817.4 / 5.50 | 1.0246 | 1.0201 [1.0091, 1.0404] | 269.11 [268.08, 271.74] / 2039.5 / 5.50 |
| gcc-128-16384 | 230.16 [225.06, 233.27] / 3394.3 / 5.62 | 229.52 [224.07, 233.20] / 3403.8 / 5.62 | 1.0028 | 1.0000 [0.9876, 1.0220] | 199.59 [198.37, 200.56] / 3914.2 / 5.50 |
| gcc-256-20 | 109.60 [109.16, 110.33] / 205.5 / 5.62 | 99.95 [99.36, 100.22] / 225.3 / 5.50 | 1.0965 | 1.0981 [1.0908, 1.1038] | 430.86 [430.27, 431.90] / 52.3 / 5.50 |
| gcc-256-64 | 95.59 [94.16, 96.42] / 710.6 / 5.62 | 86.29 [84.75, 89.33] / 787.2 / 5.50 | 1.1078 | 1.1081 [1.0667, 1.1166] | 400.90 [399.12, 414.66] / 169.4 / 5.50 |
| gcc-256-256 | 132.24 [131.36, 135.24] / 1643.7 / 5.62 | 133.03 [131.25, 134.76] / 1633.8 / 5.62 | 0.9940 | 1.0031 [0.9867, 1.0066] | 380.11 [378.74, 385.03] / 571.8 / 5.50 |
| gcc-256-1000 | 223.00 [222.34, 224.99] / 2144.7 / 5.50 | 217.92 [217.13, 219.14] / 2194.6 / 5.50 | 1.0233 | 1.0228 [1.0179, 1.0350] | 341.29 [340.26, 342.44] / 1401.4 / 5.50 |
| gcc-256-1200 | 220.61 [219.76, 222.24] / 2328.2 / 5.62 | 215.80 [215.01, 218.30] / 2380.0 / 5.62 | 1.0223 | 1.0221 [1.0120, 1.0276] | 319.35 [319.01, 328.88] / 1608.3 / 5.50 |
| gcc-256-1452 | 235.76 [235.39, 236.89] / 2327.9 / 5.50 | 232.49 [231.67, 234.52] / 2360.7 / 5.62 | 1.0141 | 1.0136 [1.0028, 1.0206] | 313.40 [312.93, 315.92] / 1751.2 / 5.50 |
| gcc-256-16384 | 289.46 [287.63, 297.24] / 2699.0 / 5.62 | 285.74 [284.47, 289.71] / 2734.2 / 5.62 | 1.0130 | 1.0095 [0.9995, 1.0421] | 261.83 [261.53, 262.56] / 2983.9 / 5.38 |
| clang-128-20 | 102.38 [102.23, 102.98] / 219.9 / 5.62 | 93.80 [93.56, 94.49] / 240.1 / 5.62 | 1.0914 | 1.0907 [1.0844, 1.0989] | 414.94 [413.21, 418.68] / 54.3 / 5.38 |
| clang-128-64 | 81.57 [79.86, 81.92] / 832.8 / 5.50 | 75.17 [73.98, 76.44] / 903.6 / 5.50 | 1.0851 | 1.0853 [1.0539, 1.0911] | 392.67 [391.60, 395.53] / 173.0 / 5.50 |
| clang-128-256 | 122.96 [118.23, 123.74] / 1767.7 / 5.50 | 115.85 [111.25, 116.99] / 1876.2 / 5.62 | 1.0614 | 1.0623 [1.0464, 1.0867] | 364.18 [363.06, 371.00] / 596.8 / 5.50 |
| clang-128-1000 | 203.60 [199.89, 205.37] / 2349.0 / 5.62 | 195.91 [191.19, 196.54] / 2441.2 / 5.50 | 1.0393 | 1.0419 [1.0203, 1.0508] | 302.65 [300.58, 307.43] / 1580.3 / 5.50 |
| clang-128-1200 | 201.29 [201.02, 202.32] / 2551.6 / 5.62 | 194.08 [192.01, 194.70] / 2646.5 / 5.50 | 1.0372 | 1.0403 [1.0322, 1.0454] | 280.69 [278.66, 284.82] / 1829.8 / 5.50 |
| clang-128-1452 | 218.69 [216.51, 223.34] / 2509.6 / 5.62 | 211.28 [208.07, 212.66] / 2597.7 / 5.62 | 1.0351 | 1.0325 [1.0256, 1.0683] | 268.80 [268.07, 272.56] / 2041.8 / 5.50 |
| clang-128-16384 | 269.76 [263.95, 271.05] / 2896.1 / 5.50 | 262.07 [258.80, 266.32] / 2981.0 / 5.62 | 1.0293 | 1.0295 [0.9840, 1.0402] | 199.45 [199.03, 201.33] / 3917.0 / 5.50 |
| clang-256-20 | 105.83 [105.56, 106.60] / 212.8 / 5.62 | 96.89 [96.49, 97.29] / 232.4 / 5.62 | 1.0923 | 1.0935 [1.0892, 1.0969] | 429.53 [428.81, 431.85] / 52.4 / 5.50 |
| clang-256-64 | 91.44 [91.11, 91.75] / 742.8 / 5.50 | 82.85 [82.03, 83.73] / 819.9 / 5.62 | 1.1037 | 1.1020 [1.0864, 1.1135] | 399.66 [397.81, 404.22] / 170.0 / 5.50 |
| clang-256-256 | 141.00 [138.74, 141.30] / 1541.5 / 5.62 | 133.50 [133.19, 134.72] / 1628.1 / 5.62 | 1.0562 | 1.0548 [1.0323, 1.0584] | 379.04 [378.52, 380.50] / 573.4 / 5.50 |
| clang-256-1000 | 255.78 [246.92, 258.61] / 1869.8 / 5.62 | 247.42 [241.27, 248.02] / 1933.0 / 5.62 | 1.0338 | 1.0310 [1.0142, 1.0443] | 340.71 [339.73, 341.93] / 1403.7 / 5.38 |
| clang-256-1200 | 256.00 [253.06, 257.98] / 2006.3 / 5.50 | 249.82 [246.12, 250.22] / 2055.9 / 5.50 | 1.0247 | 1.0241 [1.0124, 1.0415] | 320.70 [320.30, 323.06] / 1601.5 / 5.50 |
| clang-256-1452 | 276.01 [273.85, 276.54] / 1988.4 / 5.62 | 272.24 [271.01, 273.10] / 2015.9 / 5.62 | 1.0138 | 1.0142 [1.0056, 1.0176] | 313.59 [312.94, 317.69] / 1750.1 / 5.50 |
| clang-256-16384 | 354.96 [351.50, 356.06] / 2201.0 / 5.62 | 354.53 [353.65, 355.03] / 2203.6 / 5.62 | 1.0012 | 1.0007 [0.9914, 1.0048] | 262.24 [261.76, 264.30] / 2979.1 / 5.50 |

### Single-file build

Each compiler built `aes_gcm.c` with `-O3 -Wall -Wextra -Werror` in alternating
order. The table reports the ELF .text section in bytes and median wall time
in milliseconds.

| Compiler | A bytes | B bytes | A ms | B ms | Median ratio | Paired ratio |
|---|---:|---:|---:|---:|---:|---|
| GCC 13.3 | 61320 | 48845 | 2173.47 | 1857.35 | 1.1702 | 1.1736 [1.1644, 1.1798] |
| Clang 18.1 | 38202 | 37017 | 985.78 | 974.25 | 1.0118 | 1.0103 [1.0057, 1.0174] |

### Pion and endpoint

Pion `974cc451` built the native benchmarks with `--release`. The two builds
differ only in the AES-GCM C source. The package's `bench/pion_bench` uses
31-byte AAD and floor(16777216 / size) iterations. EVP and Rust
`aws-lc-rs` 1.18.1 (`--release`, `LessSafeKey`) use the same input and output
recipe. The Rust driver copies the detached tag into the buffer before open
and restores it afterward for the final checksum. Keys are cached in all
four drivers. The endpoint row runs `endpoint-single 67108864 20000` with
multipath disabled, 64 MiB in each direction and 20,000 1000-byte datagrams.

| Workload | A | B | Median ratio | Paired ratio | EVP | Rust |
|---|---|---|---:|---|---|---|
| pion-128-64 | 108.98 [108.60, 109.63] / 307.9 / 2.00 | 106.86 [106.51, 107.88] / 314.0 / 2.00 | 1.0198 | 1.0198 [1.0073, 1.0252] | 201.33 [200.64, 202.74] / 166.7 / 5.50 | 94.02 [93.75, 96.17] / 356.9 / 2.25 |
| pion-128-1350 | 17.92 [17.88, 18.03] / 1871.9 / 2.00 | 17.85 [17.82, 17.89] / 1879.5 / 2.00 | 1.0041 | 1.0051 [1.0006, 1.0081] | 21.57 [21.45, 21.66] / 1555.8 / 5.50 | 14.13 [14.03, 14.52] / 2375.0 / 2.38 |
| pion-128-16384 | 12.27 [12.18, 12.34] / 2733.8 / 2.00 | 12.20 [12.02, 12.29] / 2750.0 / 2.00 | 1.0059 | 1.0046 [1.0005, 1.0119] | 12.97 [12.88, 13.62] / 2587.6 / 5.50 | 10.01 [9.95, 10.64] / 3353.3 / 2.38 |
| pion-256-64 | 113.18 [112.87, 113.84] / 296.5 / 2.00 | 111.72 [111.24, 112.95] / 300.3 / 2.00 | 1.0130 | 1.0130 [0.9996, 1.0181] | 204.83 [203.88, 211.90] / 163.8 / 5.50 | 98.93 [98.26, 100.45] / 339.2 / 2.25 |
| pion-256-1350 | 20.23 [20.06, 20.39] / 1658.7 / 2.00 | 20.15 [20.00, 20.26] / 1665.2 / 2.00 | 1.0040 | 1.0054 [0.9963, 1.0097] | 24.29 [24.20, 24.61] / 1381.1 / 5.38 | 17.14 [17.07, 17.23] / 1957.5 / 2.38 |
| pion-256-16384 | 14.81 [14.69, 15.10] / 2265.7 / 2.00 | 14.72 [14.55, 14.83] / 2279.3 / 2.00 | 1.0060 | 1.0120 [0.9922, 1.0190] | 15.74 [15.63, 15.88] / 2131.5 / 5.50 | 12.86 [12.81, 13.17] / 2608.6 / 2.38 |
| endpoint_single_64m | 634.62 [631.00, 637.28] / 243.0 / 5.89 | 631.36 [626.22, 634.15] / 244.3 / 5.89 | 1.0052 | 1.0060 [0.9943, 1.0119] | — | — |

For 64-byte records the four payload blocks use four lanes and J0 is
encrypted separately. A multiple of 128 bytes bypasses the tail function.
Pion gains 1.30–1.98% at 64 bytes. B beats EVP and trails Rust on all six
Pion record workloads. Small differences on short runs are sensitive to
startup and scheduling. The endpoint improved in eight of nine pairs,
with a paired median of 1.0060× and a range that crosses parity.
The endpoint comparison uses the QUIC sources at `e35a77ed` on both sides.

## crypto_accel 0.1.14: SHA-256 on AVX2 and BMI2

On x86-64 without SHA extensions, the AVX2 kernel now overlaps the message schedule with
scalar rounds. SHA extensions, SSSE3 and portable compression are unchanged.
A is 0.1.13 at `033920c8`, B is 0.1.14. Each runtime comparison used one warmup and nine timed
rounds pinned to one logical CPU per group on Linux x86-64 Xeon VMs. All digests matched.
We reran groups when EVP took over 55 ms (median of three probes) to hash 16 MiB in 1 MiB updates.
Sampling noise remains visible in the paired ranges.
Speeds give the ratio of median times (reference / row), then the median of paired
ratios [min, p95]. Values above 1 favor the row. Percentiles use linear interpolation.

### Native streaming loop

The C harness hashes 16 MiB in updates of the specified byte count, repeating a 1 MiB
buffer with byte i equal to (31i + floor(i/57)) mod 256. Timing covers updates and
finalization. Each round reverses the order of A, the 16-round and 4-round loops,
and OpenSSL EVP SHA-256. Both compilers use `-O3`. The table shows B, the four-round loop.
Across the five sizes, the geometric mean of paired median speedups over A is 1.101×
with GCC and 1.004× with Clang. Against the 16-round loop the corresponding ratios
are 1.003× and 0.9995×. The shorter loop also reduces code size and compiler time.
Clang loses 1.6%, 2.2%, 0.2% and 1.1% at 256 B, 1 KiB, 16 KiB and 1 MiB respectively.
EVP remains faster across all sizes.

| Compiler / bytes | ms med/min/p95 | MB/s | vs A | vs EVP |
|---|---:|---:|---:|---:|
| gcc 64 | 55.29/54.08/70.72 | 303.4 | 1.216 · 1.209 [0.934, 1.256] | 0.945 · 0.943 [0.711, 0.978] |
| gcc 256 | 50.81/48.97/58.66 | 330.2 | 1.043 · 1.044 [0.835, 1.156] | 0.847 · 0.844 [0.719, 0.914] |
| gcc 1024 | 50.75/48.55/62.38 | 330.6 | 1.064 · 1.077 [0.836, 1.108] | 0.859 · 0.856 [0.669, 0.912] |
| gcc 16384 | 47.83/47.32/51.01 | 350.8 | 1.081 · 1.080 [1.006, 1.212] | 0.886 · 0.883 [0.825, 1.015] |
| gcc 1048576 | 49.46/47.89/54.89 | 339.2 | 1.103 · 1.100 [0.976, 1.289] | 0.872 · 0.873 [0.795, 0.972] |
| clang 64 | 55.07/53.43/66.07 | 304.7 | 1.073 · 1.074 [0.868, 1.108] | 0.898 · 0.902 [0.764, 0.947] |
| clang 256 | 51.43/49.84/58.22 | 326.2 | 0.985 · 0.984 [0.832, 1.088] | 0.844 · 0.843 [0.701, 0.905] |
| clang 1024 | 51.52/50.36/64.20 | 325.6 | 0.985 · 0.978 [0.712, 1.047] | 0.828 · 0.824 [0.604, 0.852] |
| clang 16384 | 53.52/51.55/56.29 | 313.5 | 0.992 · 0.998 [0.951, 1.153] | 0.844 · 0.857 [0.808, 0.927] |
| clang 1048576 | 50.28/49.43/50.89 | 333.7 | 0.989 · 0.989 [0.976, 1.219] | 0.835 · 0.844 [0.818, 0.872] |

Single-file compilation of `sha256.c` with a fresh compiler process per sample,
one warmup and five timed rounds. Each cell gives object `.text` bytes / median ms.

| Compiler | A | 16 rounds | 4 rounds |
|---|---:|---:|---:|
| GCC 13.3 | 13723 / 968.6 | 15403 / 1050.3 | 11947 / 842.6 |
| Clang 18.1 | 11625 / 838.0 | 13257 / 827.9 | 9977 / 734.1 |

### Pion streaming and updater

Pion `59087669`, release mode, using `scripts/bench_compare.py` with rotating order
and identical stdout. Numeric workloads are the existing 256 MiB SHA-256 stream benchmark
in updates of that many bytes, compared with OpenSSL EVP and Rust sha2 0.10.9.
The updater workloads include fixture construction and verification. Delta applies
50 patches to 256 KiB inputs and large applies four to 32 MiB inputs.
MB/s uses nominal output bytes for updater. RSS is peak process memory.
Updater median time fell from 104.00 to 98.27 ms for delta and from 1619.12 to 1540.13 ms
for large. The paired range for delta includes slowdowns.

| Workload | Build | ms med/min/p95 | MB/s | RSS MB | vs A | vs EVP |
|---|---|---:|---:|---:|---:|---:|
| delta | A | 104.00/102.83/111.68 | 126.0 | 4.33 | 1.000 · 1.000 [1.000, 1.000] | — |
| delta | B | 98.27/96.48/109.52 | 133.4 | 4.33 | 1.058 · 1.062 [0.901, 1.116] | — |
| large | A | 1619.12/1573.30/2382.38 | 82.9 | 105.52 | 1.000 · 1.000 [1.000, 1.000] | — |
| large | B | 1540.13/1519.46/1842.15 | 87.1 | 105.52 | 1.051 · 1.057 [1.009, 1.532] | — |
| 64 | A | 1131.89/1111.73/1611.33 | 237.2 | 2.75 | 1.000 · 1.000 [1.000, 1.000] | 0.735 · 0.733 [0.669, 0.872] |
| 64 | B | 968.41/954.47/1321.49 | 277.2 | 2.75 | 1.169 · 1.174 [0.839, 1.587] | 0.860 · 0.863 [0.604, 1.330] |
| 64 | sha2 | 1532.03/1515.81/2594.83 | 175.2 | 3.01 | 0.739 · 0.739 [0.428, 1.050] | 0.543 · 0.538 [0.307, 0.876] |
| 64 | evp | 832.45/798.27/1346.30 | 322.5 | 6.42 | 1.360 · 1.364 [1.049, 1.481] | 1.000 · 1.000 [1.000, 1.000] |
| 1350 | A | 884.44/856.52/991.77 | 303.5 | 2.88 | 1.000 · 1.000 [1.000, 1.000] | 0.806 · 0.807 [0.677, 1.000] |
| 1350 | B | 829.50/797.78/1347.40 | 323.6 | 2.88 | 1.066 · 1.070 [0.684, 1.100] | 0.860 · 0.869 [0.513, 1.044] |
| 1350 | sha2 | 1479.80/1456.35/2519.84 | 181.4 | 3.01 | 0.598 · 0.588 [0.330, 0.618] | 0.482 · 0.474 [0.298, 0.492] |
| 1350 | evp | 713.13/692.00/864.85 | 376.4 | 6.42 | 1.240 · 1.239 [0.891, 1.414] | 1.000 · 1.000 [1.000, 1.000] |
| 4096 | A | 875.05/851.01/1223.07 | 306.8 | 2.75 | 1.000 · 1.000 [1.000, 1.000] | 0.816 · 0.813 [0.654, 0.909] |
| 4096 | B | 832.21/796.57/1275.52 | 322.6 | 2.88 | 1.051 · 1.068 [0.691, 1.183] | 0.858 · 0.846 [0.552, 1.070] |
| 4096 | sha2 | 1469.56/1445.37/2227.09 | 182.7 | 3.01 | 0.595 · 0.589 [0.350, 0.787] | 0.486 · 0.479 [0.294, 0.704] |
| 4096 | evp | 713.69/684.08/1036.46 | 376.1 | 6.42 | 1.226 · 1.230 [1.046, 1.439] | 1.000 · 1.000 [1.000, 1.000] |
| 16384 | A | 888.36/861.40/1322.88 | 302.2 | 2.75 | 1.000 · 1.000 [1.000, 1.000] | 0.832 · 0.830 [0.559, 1.190] |
| 16384 | B | 828.30/801.07/1264.70 | 324.1 | 2.75 | 1.073 · 1.059 [0.992, 1.127] | 0.893 · 0.887 [0.554, 1.278] |
| 16384 | sha2 | 1523.29/1489.69/2133.99 | 176.2 | 3.01 | 0.583 · 0.589 [0.377, 0.817] | 0.485 · 0.486 [0.413, 0.675] |
| 16384 | evp | 739.33/711.75/1208.04 | 363.1 | 6.29 | 1.202 · 1.204 [0.722, 1.564] | 1.000 · 1.000 [1.000, 1.000] |

## crypto_accel 0.1.13: Curve25519 tables and group operations on radix 2^64

A = `crypto_accel` 0.1.12 (`76b30a77`), B = 0.1.13. Machine: idle 2-vCPU Intel Xeon VM at 2.00 GHz
(BMI2 + ADX; load average 0.87 before the run), one pinned core. Strictly alternating runs (rounds
alternate AB and BA), 1 warmup + 9 rounds. "pair" is the median over rounds of A / B within the
round; p95 is about 1.5× the median for every row on this VM (both vCPUs share one core).

C entry points (the C driver of 0.1.12 calling the exported functions, median ns of 9 rounds):

| Operation | A median | B median | A / B | pair | A min | B min | A p95 | B p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| GCC 13.3 `-O3` | | | | | | | | |
| `ed25519_verify_msg` | 48,994 | 48,197 | 1.02× | 1.02× | 47,536 | 46,836 | 71,331 | 69,078 |
| `ed25519_vk_verify` | 41,286 | 40,263 | 1.03× | 1.04× | 40,651 | 38,968 | 63,946 | 61,473 |
| `ed25519_sign_expanded` (64 B) | 21,688 | 17,935 | 1.21× | 1.21× | 20,878 | 17,567 | 34,881 | 26,514 |
| `ed25519_base` (public key) | 17,954 | 14,217 | 1.26× | 1.27× | 17,740 | 14,004 | 29,424 | 21,766 |
| `x25519_base` | 17,882 | 14,434 | 1.24× | 1.27× | 17,564 | 13,927 | 28,734 | 20,944 |
| `x25519` | 47,193 | 45,170 | 1.04× | 1.05× | 45,890 | 44,368 | 62,353 | 60,782 |
| Clang 18.1 `-O3` | | | | | | | | |
| `ed25519_verify_msg` | 48,842 | 47,152 | 1.04× | 1.03× | 46,798 | 46,658 | 74,665 | 69,271 |
| `ed25519_vk_verify` | 41,148 | 39,853 | 1.03× | 1.06× | 40,834 | 38,893 | 62,270 | 59,260 |
| `ed25519_sign_expanded` (64 B) | 21,372 | 17,452 | 1.22× | 1.23× | 20,977 | 16,860 | 34,085 | 26,409 |
| `ed25519_base` (public key) | 18,864 | 14,713 | 1.28× | 1.28× | 18,037 | 14,437 | 30,076 | 21,239 |
| `x25519_base` | 19,072 | 14,782 | 1.29× | 1.27× | 18,319 | 14,266 | 31,357 | 22,289 |
| `x25519` | 46,740 | 45,505 | 1.03× | 1.04× | 45,801 | 44,212 | 66,439 | 65,417 |

Pion level (`scripts/bench_compare.py`, drivers built once with Pion `974cc451` `--release` on an
x86-64 Linux station and copied to the VM; stdout SHA-256 identical across both and all rounds):
`packages/crypto_accel/bench/v015` (20,000 operations) and `packages/quic/bench/pion`
(`handshake 1000`):

| Workload | A median | B median | B min | B p95 | B / A | Peak RSS A → B |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ed25519 verify, key decoded per call | 50.83 µs | 50.22 µs | 49.45 µs | 73.79 µs | 1.01× (+1%) | 2.88 → 2.88 MiB |
| Ed25519 verify, prepared key | 44.20 µs | 42.54 µs | 42.19 µs | 65.65 µs | 1.04× (+4%) | 2.88 → 2.88 MiB |
| Ed25519 sign, 130 B | 22.43 µs | 18.51 µs | 17.81 µs | 27.85 µs | 1.21× (+21%) | 2.38 → 2.38 MiB |
| QUIC full handshake + close | 604.26 µs | 594.01 µs | 570.92 µs | 817.74 µs | 1.02× (+2%) | 3.00 → 3.12 MiB |

Where the time went (earlier runs on the same kind of VM, C driver, GCC, min of the rounds;
indicative, not A/B-gated): the radix-2^64 tables and the SSE2 selection give most of the
fixed-base gain (public key 16,486 → 13,455 ns without inlining the group operations, 13,133 ns
with); inlining the group operations is worth 1–3% on every Edwards row and is kept only in the
two hot loops (as fast as inlining everywhere in a direct comparison, and 32 KB less code under
GCC); the register-resident `fe64_sqn` is worth up to 1%. Operands in memory instead of a `memory`
clobber on the multiplication and squaring gave X25519 a further 1–3% but need more registers than
GCC has with `-fno-omit-frame-pointer`; not included.

Verification and the ladder stay within 1–5%: both are bound by the radix-2^64 multiplication
and squaring (their carry chains run on the two ADX ports), which this release does not change.
Code size (`size -A`, `-O3`): GCC `.text` 135,606 → 145,382 B and `.rodata` 38,688 → 69,504 B
(the 30 KB radix-2^64 tables); Clang `.text` 265,614 → 201,298 B, `.rodata` 38,408 → 69,232 B. The
Pion drivers grow from 477,552 to 518,704 B (Ed25519) and from 1,329,664 to 1,366,680 B (QUIC).

## crypto_accel 0.1.12: Ed25519 on radix 2^64

A = `crypto_accel` 0.1.11 (`dc5c030b`), B = 0.1.12; same Pion compiler (`974cc451`), `--release`,
C kernels built by the host `cc` (GCC 13.3) with the package's `-O3`. Machine: idle 2-vCPU Intel
Xeon VM at 2.00 GHz (BMI2 + ADX), one pinned core. Strictly alternating runs (rounds alternate AB
and BA), 1 warmup + 9 rounds, stdout SHA-256 identical across all implementations and rounds.

Pion level (`scripts/bench_compare.py`): `packages/crypto_accel/bench/v015` (`ed25519-verify`,
`ed25519-vk`, `ed25519-sign`, 20,000 operations, against ed25519-dalek 2.2.0 `--release`) and
`packages/quic/bench/pion` (`handshake 1000`, against noq-proto 1.7.0 `--release`, fat LTO):

| Workload | A median | B median | B min | B p95 | Rust median | B / A | B vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ed25519 verify, key decoded per call | 59.79 µs | 47.93 µs | 46.71 µs | 73.59 µs | 67.11 µs (dalek) | 1.25× (+25%) | 1.40× |
| Ed25519 verify, prepared key | 51.41 µs | 41.82 µs | 40.78 µs | 62.19 µs | 54.10 µs (dalek) | 1.23× (+23%) | 1.29× |
| Ed25519 sign, 130 B | 23.85 µs | 21.01 µs | 20.43 µs | 24.77 µs | 23.28 µs (dalek) | 1.14× (+14%) | 1.11× |
| QUIC full handshake + close | 645.68 µs | 622.21 µs | 581.72 µs | 914.33 µs | 618.95 µs (noq-proto) | 1.04× (+4%) | 0.99× |

Peak RSS: 2.88 → 3.00 MiB (verify rows), 2.38 → 2.38 MiB (sign), 3.00 → 3.12 MiB (handshake). In
the same handshake run 0.1.11 was at 0.96× of noq-proto and 0.1.12 at 0.99×; the handshake p95
of all three implementations is about 1.5× its median on this VM.

C entry points (a C driver calling the exported functions, median ns of 9 rounds, AB/BA
rotation over four builds: A, B, B with the 0.1.11 squaring (C), and B with the 0.1.11
memory-clobbering addition and subtraction (D)):

| Operation | A 0.1.11 | B 0.1.12 | B / A | C (old squaring) | D (old add/sub) |
| --- | ---: | ---: | ---: | ---: | ---: |
| `ed25519_verify_msg` | 56,039 | 44,998 | 1.25× (+25%) | 45,868 | 47,475 |
| `ed25519_vk_verify` | 48,030 | 38,398 | 1.25× (+25%) | 39,465 | 41,088 |
| `ed25519_sign_expanded` (64 B) | 22,156 | 20,172 | 1.10× (+10%) | 21,046 | 20,488 |
| `ed25519_base` (public key) | 19,318 | 16,843 | 1.15× (+15%) | 17,142 | 17,083 |
| `x25519_base` | 19,306 | 17,099 | 1.13× (+13%) | 17,265 | 17,142 |
| `x25519` | 43,468 | 43,667 | 1.00× (-0.5%) | 44,198 | 43,327 |

Both primitive changes pay on this Xeon (the old squaring costs 2% of a verification, the old
addition and subtraction 5.5%). X25519 is level: its ladder was already on radix 2^64.

The same C driver on a shared AMD Ryzen 7 PRO 8845HS (Zen 4, load about 8, not idle; GCC 14.2):
verify 32,373 → 26,736 ns (1.21×), prepared key 27,412 → 23,170 ns (1.18×), sign 11,571 →
10,581 ns (1.09×), public key 10,507 → 9,285 ns (1.13×), `x25519_base` 10,624 → 9,496 ns (1.12×),
`x25519` 25,666 → 26,186 ns (0.98×). On this CPU neither primitive change is a clear gain over
the 0.1.11 ones within the noise (verify 26,724 with the old squaring, 26,279 with the old
addition and subtraction).

The verification gain stays below 1.3×: the radix-2^64 multiplication is bound by its carry-flag
chains (TSC ticks per multiplication about 38 against 55 for radix 2^51 on Zen 4, latency-bound),
and the precomputed tables are converted from radix 2^51 on use.

## crypto_accel 0.1.11: GHASH in the POLYVAL domain, X25519 on radix 2^64

A = `crypto_accel` 0.1.10 (`15c8a451`), B = 0.1.11; same Pion compiler (`974cc451`), `--release`,
C kernels built by the host `cc` (GCC 14) with the package's `-O3`. Strictly alternating
`scripts/bench_compare.py` runs (rounds alternate AB and BA), one pinned core, 1 warmup + 9 rounds (15 for the X25519, Ed25519
and handshake rows, re-run after a noisy-neighbour burst hit both sides of the first run), stdout
SHA-256 identical between A and B in every row. Machine: idle 2-vCPU Intel Xeon VM at 2.00 GHz,
AES-NI + PCLMULQDQ + AVX2 + BMI2 + ADX, no VAES (the 128-bit AES-GCM path). Workloads: a
deterministic Pion driver calling `seal_in_place_fast` (1,000,000 x 1000 B, 833,333 x 1200 B,
60,000 x 16 KiB; 21-byte AAD) and `open_in_place_fast` on a fresh copy of one sealed record per call
(the copy is included in the open rows), `x25519` / `x25519_public_key` / `Ed25519KeyPair::sign` /
`ed25519_verify_strict` / `Ed25519VerifyingKey::verify_strict`, and `packages/quic/bench/pion`
(`datagram 50000 1000`, `bulk 67108864 1200`, `handshake 1000`). Medians:

| Workload | Xeon 0.1.10 | Xeon 0.1.11 | Xeon 0.1.11 / 0.1.10 |
| --- | ---: | ---: | ---: |
| AES-128-GCM seal 1000 B | 1009 MB/s | 1282 MB/s | 1.27× (+27%) |
| AES-128-GCM seal 1200 B | 1140 MB/s | 1506 MB/s | 1.32× (+32%) |
| AES-128-GCM seal 16 KiB | 1807 MB/s | 3255 MB/s | 1.80× (+80%) |
| AES-128-GCM open 1000 B | 1489 MB/s | 2262 MB/s | 1.52× (+52%) |
| AES-128-GCM open 1200 B | 1591 MB/s | 2481 MB/s | 1.56× (+56%) |
| AES-128-GCM open 16 KiB | 2037 MB/s | 3249 MB/s | 1.59× (+59%) |
| AES-256-GCM seal 1000 B | 887 MB/s | 1097 MB/s | 1.24× (+24%) |
| AES-256-GCM seal 1200 B | 950 MB/s | 1266 MB/s | 1.33× (+33%) |
| AES-256-GCM seal 16 KiB | 1644 MB/s | 2594 MB/s | 1.58× (+58%) |
| AES-256-GCM open 1000 B | 1310 MB/s | 1877 MB/s | 1.43× (+43%) |
| AES-256-GCM open 1200 B | 1406 MB/s | 2115 MB/s | 1.50× (+50%) |
| AES-256-GCM open 16 KiB | 1733 MB/s | 2742 MB/s | 1.58× (+58%) |
| X25519 shared secret | 50.51 µs | 42.98 µs | 1.17× (+17%) |
| X25519 public key | 20.67 µs | 19.70 µs | 1.05× (+5%) |
| Ed25519 sign (130 B) | 23.28 µs | 22.78 µs | 1.02× (+2%) |
| Ed25519 verify (130 B) | 59.05 µs | 60.39 µs | 0.98× (-2%) |
| Ed25519 verify, prepared key | 52.18 µs | 50.12 µs | 1.04× (+4%) |
| quic datagram 50k x 1000 B | 5.54 µs | 4.55 µs | 1.22× (+22%) |
| quic bulk 64 MiB | 304 MB/s | 345 MB/s | 1.14× (+14%) |
| quic handshake x 1000 | 660.47 µs | 659.82 µs | 1.00× (+0%) |

Every row is listed, including the unchanged ones: the Ed25519 rows move within the run-to-run
spread (their field arithmetic is unchanged; the minimum of B is within 0.33% of A or below it),
and the QUIC handshake is dominated by work outside these kernels. The VAES / VPCLMULQDQ path was
checked for correctness (62,014 differential cases against OpenSSL with `wide=1`, sanitizers) on
a shared AMD Zen 4 host; no idle VAES VM was available for an A/B in this release.

Why the Edwards operations stay on radix 2^51 (TSC ticks per operation, Xeon above, GCC 14):

| Field operation | radix 2^51 | radix 2^64 MULX/ADX |
| --- | ---: | ---: |
| multiplication, latency | 40.9 | 33.3 |
| multiplication, throughput (4 chains) | 30.5 | 27.5 |
| squaring, throughput | 32.7 | 21.2 |
| subtraction, latency | 10.6 | 9.8 |
| addition, latency | 0.3 | 9.7 |

The ladder is squaring-heavy and gains; a fixed-base comb step (7 multiplications, 6 additions or
subtractions and a radix-2^51 table entry to convert) would cost about 255 ticks against 231.

## crypto_accel 0.1.8: SHA-256 on x86-64 without SHA extensions

0.1.8 adds two SHA-256 block kernels for x86-64 CPUs without the SHA extensions: the message
schedule four words at a time in vector registers (two blocks per register with AVX2, RORX from
BMI2 in the rounds; one block with SSSE3) and the rounds in scalar registers. The SHA extensions
and the ARMv8 instructions stay first; portable C, also reworked, is the fallback.

Run 2026-12-15 on a Google Colab L4 VM (Intel Xeon @ 2.20 GHz, 12 vCPUs, AVX2, BMI2 and AVX-512F,
no SHA extensions; load average 1.5 at the start), every process pinned to core 1
(`taskset -c 1`); Pion `974cc451` `--release` built on a Debian GCC 14 host, the C kernels with
GCC 14 `-O3`; OpenSSL 3.0.13 of the VM (its own AVX2 SHA-256). `scripts/bench_compare.py`, 1 warmup
and 7 strictly interleaved rounds, stdout SHA-256 identical across all implementations and rounds
(`sh packages/crypto_accel/bench/run_sha256_bench.sh <dir>`, with `PION_STREAM_BASE` set to the
same driver built against 0.1.7 at `e4623bcb`). 256 MiB hashed by one `Sha256Accel` in pieces:

| Updates | 0.1.7 | 0.1.8 | `crypto` (Pion) | OpenSSL | 0.1.8 vs 0.1.7 | 0.1.8 vs OpenSSL |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 16 KiB | 180.8 MB/s | 300.6 MB/s | 122.2 MB/s | 369.3 MB/s | 1.66× | 0.81× |
| 4 KiB | 180.8 MB/s | 300.0 MB/s | 122.3 MB/s | 369.1 MB/s | 1.66× | 0.81× |
| 1,350 B | 179.3 MB/s | 292.8 MB/s | 120.9 MB/s | 362.3 MB/s | 1.63× | 0.81× |
| 64 B | 170.7 MB/s | 233.6 MB/s | 121.0 MB/s | 315.1 MB/s | 1.37× | 0.74× |

Medians (ms) for 16 KiB updates: 0.1.7 1,484.9, 0.1.8 893.0, `crypto` 2,195.9, OpenSSL 726.9; peak
RSS 2.75 MiB for the Pion programs and 6.12 MiB for OpenSSL. In the same rounds `updater` 0.3.1's
bench (50 `SFDELTA1` 256 KiB delta applies, each followed by SHA-256) took 213.0 ms against 0.1.7
and 156.5 ms against 0.1.8 (1.36×).

Supplementary microbenchmark (not `bench_compare.py`): each block kernel alone, 256 MiB in one call
and in one-block calls (64-byte updates go through the latter), best of three in one C program
(GCC 14 `-O3`), three runs:

| Kernel | One call | One-block calls |
| --- | ---: | ---: |
| 0.1.7 portable C | 182.5 MB/s | 182.0 MB/s |
| 0.1.8 portable C | 225.1 MB/s | 207.4 MB/s |
| 0.1.8 SSSE3 | 246.0 MB/s | 221.0 MB/s |
| 0.1.8 AVX2 + BMI2 | 302.4 MB/s | 235.3 MB/s |
| OpenSSL `EVP_Digest` | 372.5 MB/s | |

0.1.8 stays 18.6–25.9 % below OpenSSL (OpenSSL is 22.9–34.9 % faster): its assembly interleaves the next blocks' message schedule with the
rounds, while these kernels schedule a pair of blocks first and then run its rounds. On a Google
Colab T4 VM (Xeon @ 2.00 GHz, 2 vCPUs) the 16 KiB row moved from 180.7 to 287.7 MB/s.

On a CPU with the SHA extensions (AMD Ryzen 7 PRO 8845HS, shared, load average ~19, `taskset -c 7`,
9 rounds) the kernel is unchanged: 16 KiB updates 2,072.7 (0.1.7) and 2,049.1 MB/s (0.1.8) median,
126.7 and 126.9 ms minimum. 64-byte updates went from 1,163.0 to 1,612.4 MB/s because the stack
wipe after each call is now a `memset` behind a compiler barrier instead of a volatile byte loop.

## crypto_accel 0.1.5: ChaCha20-Poly1305, ML-KEM-768, Ed25519 verifying keys and RSA-2048 key generation

Google Colab VM: Linux x86_64 (kernel 6.6), AMD EPYC 9B45 (Zen 5, AVX-512), 48 vCPUs, idle (1-minute load average 1.42 at the start, 1.04 at the end, our own benchmark process included); every process pinned to one core with `taskset -c 1`. Pion `974cc451` (`pionc` bootstrapped from the seed on the same VM) `--release`, C kernels built by GCC 13.3.0; Rust 1.100.1 `--release` with fat LTO and one codegen unit (`CARGO_PROFILE_RELEASE_LTO=fat CARGO_PROFILE_RELEASE_CODEGEN_UNITS=1`, also for benches whose `Cargo.toml` asks for thin LTO). `scripts/bench_compare.py`, 1 warmup and 9 strictly interleaved rounds; stdout SHA-256 identical across all implementations and rounds (hashes below). Previous releases were built from `60fd94d6` and measured in the same rounds.

Run `CPU=1 sh packages/crypto_accel/bench/v015/run_bench.sh`. `pion_0.1.5` is the native path, `pion_portable` the portable Pion code on the same binary (`portable` argument: the `mlkem768` package, `ChaCha20Poly1305Key::new_software_only`, `rsa_generate_2048_software`; this is what Wasm32 runs). The `pion_0.1.4` rows are the same program built against `crypto_accel` 0.1.4, which has no ML-KEM kernel (the `mlkem768` package, as `tls13` 0.6.2 used), no `Ed25519VerifyingKey` (the prepared-key row calls the one-shot `ed25519_verify_strict`) and no RSA key generation. Rust: aws-lc-rs 1.20.0 (ML-KEM-768, ChaCha20-Poly1305, RSA), ed25519-dalek 2.2.0, RustCrypto `rsa` 0.9.10.

| Workload | Implementation | Median / min / p95 (ms) | Throughput | Peak RSS (MiB) | vs baseline |
| --- | --- | ---: | ---: | ---: | ---: |
| ML-KEM-768, 20,000 × (keygen + encaps + decaps) | `pion_0.1.5` | 1035.8 / 1034.2 / 1037.6 | 51,789 ns/op | 1.88 | 0.80× |
| ML-KEM-768, 20,000 × (keygen + encaps + decaps) | `pion_0.1.4_mlkem768_pkg` | 5447.0 / 5413.5 / 5511.4 | 272,350 ns/op | 1.88 | 0.15× |
| ML-KEM-768, 20,000 × (keygen + encaps + decaps) | `rust_aws_lc` | 829.2 / 827.5 / 831.3 | 41,462 ns/op | 3.00 | 1.00× |
| ChaCha20-Poly1305, 256 MiB of 16 KiB records sealed + opened | `pion_0.1.5` | 198.3 / 197.9 / 198.4 | 1,354 MB/s | 1.88 | 1.02× |
| ChaCha20-Poly1305, 256 MiB of 16 KiB records sealed + opened | `pion_0.1.4` | 326.1 / 326.0 / 326.5 | 823 MB/s | 1.88 | 0.62× |
| ChaCha20-Poly1305, 256 MiB of 16 KiB records sealed + opened | `pion_portable` | 1305.5 / 1302.4 / 1377.5 | 206 MB/s | 1.88 | 0.16× |
| ChaCha20-Poly1305, 256 MiB of 16 KiB records sealed + opened | `rust_aws_lc` | 202.5 / 202.1 / 203.0 | 1,326 MB/s | 2.25 | 1.00× |
| Ed25519 strict verify, key decoded per call (20,000) | `pion_0.1.5` | 638.6 / 637.4 / 644.5 | 31,931 ns/op | 2.62 | 1.03× |
| Ed25519 strict verify, key decoded per call (20,000) | `pion_0.1.4` | 716.0 / 714.2 / 718.0 | 35,798 ns/op | 1.88 | 0.92× |
| Ed25519 strict verify, key decoded per call (20,000) | `rust_dalek` | 655.6 / 653.8 / 672.2 | 32,779 ns/op | 2.62 | 1.00× |
| Ed25519 strict verify, prepared key (20,000) | `pion_0.1.5` | 540.3 / 539.7 / 543.4 | 27,017 ns/op | 2.62 | 1.10× |
| Ed25519 strict verify, prepared key (20,000) | `pion_0.1.4_oneshot` | 715.1 / 714.5 / 717.7 | 35,757 ns/op | 1.88 | 0.83× |
| Ed25519 strict verify, prepared key (20,000) | `rust_dalek` | 594.6 / 592.7 / 622.4 | 29,728 ns/op | 2.25 | 1.00× |
| Ed25519 sign, 130 B, one key (20,000) | `pion_0.1.5` | 256.2 / 254.4 / 256.5 | 12,808 ns/op | 1.88 | 0.97× |
| Ed25519 sign, 130 B, one key (20,000) | `pion_0.1.4` | 313.8 / 311.5 / 343.6 | 15,692 ns/op | 1.88 | 0.79× |
| Ed25519 sign, 130 B, one key (20,000) | `rust_dalek` | 247.6 / 247.5 / 248.3 | 12,382 ns/op | 2.25 | 1.00× |
| RSA-2048 key generation (30 keys) | `pion_0.1.5` | 3305.5 / 3272.7 / 3311.5 | 110.2 ms/key | 1.88 | 0.46× |
| RSA-2048 key generation (30 keys) | `pion_portable` | 12643.2 / 12629.3 / 12650.3 | 421.4 ms/key | 1.88 | 0.12× |
| RSA-2048 key generation (30 keys) | `rust_aws_lc` | 1530.7 / 1432.4 / 1734.0 | 51.0 ms/key | 3.00 | 1.00× |
| RSA-2048 key generation (30 keys) | `rust_rustcrypto` | 3382.7 / 2952.2 / 3730.7 | 112.8 ms/key | 2.62 | 0.45× |

- ML-KEM-768, 20,000 × (keygen + encaps + decaps): `c7441a242476d2b6abe9e3f26a54ccd87e8537f028aedf044667001a6fb7acb5`
- ChaCha20-Poly1305, 256 MiB of 16 KiB records sealed + opened: `5425515e6da0ac85f8195c4ce271359e141380d09f65fa22e8662364ed0c5119`
- Ed25519 strict verify, key decoded per call (20,000): `6447146b24ebefd3e896a66e10e1d7b347ae1023553ad8f7855392f13c9720fe`
- Ed25519 strict verify, prepared key (20,000): `6447146b24ebefd3e896a66e10e1d7b347ae1023553ad8f7855392f13c9720fe`
- Ed25519 sign, 130 B, one key (20,000): `208b36a48fcd2728de66935021c0f6683debaa3e9924d26ce54554dd6081344b`
- RSA-2048 key generation (30 keys): `58ccd0a70fd846c0b75973c3e133cc194e83c75abdc45bffea05405ac61a57c5`

- ML-KEM-768 is 5.26× faster than the `mlkem768` package and reaches 0.80× of aws-lc-rs, which stays ahead.
- ChaCha20-Poly1305 is 1.65× faster than 0.1.4 and ahead of aws-lc-rs (1.02×) on 16 KiB records, with the AVX-512F ChaCha20 path on this CPU.
- Ed25519: verification with the key decoded on every call is 1.03× of dalek; a prepared `Ed25519VerifyingKey` is 1.10× of dalek's `VerifyingKey`; signing is 0.97×.
- RSA-2048 key generation trails aws-lc-rs (0.46×) and ties RustCrypto `rsa` (1.02×). Key generation time depends on how many candidates are rejected: Pion uses 30 fixed seeds (the same keys in every round, so its spread is small), the Rust programs draw fresh randomness (wider spread). Every Pion key also passes OpenSSL 3.5 `EVP_PKEY_check`, `EVP_PKEY_private_check` and `EVP_PKEY_pairwise_check` and an RSA-SHA256 sign/verify round trip.

## crypto_accel

AES-128/256-GCM 同机对照，Linux x86_64（Intel 虚拟机，4 vCPU，固定 CPU 0，支持 AES-NI 与 PCLMULQDQ），Pion `22eabaa`、GCC 14.2.0、Go 1.24.4（`GOMAXPROCS=1`）。每轮复用已展开的 key，在同一缓冲区 seal 后 open。每个负载使用相同的明文、31 B AAD 和逐记录递增的 12 B nonce。吞吐计入两次处理的有效载荷字节。

运行 `sh packages/crypto_accel/bench/run_bench.sh /tmp/crypto-accel-bench`。每种实现预热 1 轮、交替采样 5 轮，六组的 stdout SHA-256 均逐轮一致。硬件路径为纯 Pion 的 **14.40–29.53×**，吞吐达到 Go 标准库的 **71.5–79.6%**。


| 密钥类型 | 负载 | 实现 | 中位数 (ms) | 最小值 (ms) | P95 (ms) | MB/s | 峰值 RSS (MiB) | 相对纯 Pion |
| --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| AES-128-GCM | 64 B | `pion_software` | 2930.809 | 2929.594 | 2934.226 | 11.45 | 1.81 | 1.00× |
| AES-128-GCM | 64 B | `pion_accel` | 203.468 | 203.334 | 204.057 | 164.91 | 1.81 | 14.40× |
| AES-128-GCM | 64 B | `go_stdlib` | 150.271 | 150.113 | 150.593 | 223.29 | 3.70 | 19.50× |
| AES-128-GCM | 1,350 B | `pion_software` | 1405.855 | 1405.628 | 1411.348 | 23.87 | 1.81 | 1.00× |
| AES-128-GCM | 1,350 B | `pion_accel` | 54.506 | 54.407 | 54.946 | 615.59 | 1.81 | 25.79× |
| AES-128-GCM | 1,350 B | `go_stdlib` | 39.468 | 38.942 | 39.874 | 850.13 | 3.54 | 35.62× |
| AES-128-GCM | 16,384 B | `pion_software` | 1289.952 | 1289.167 | 1299.767 | 26.01 | 1.81 | 1.00× |
| AES-128-GCM | 16,384 B | `pion_accel` | 46.284 | 46.254 | 46.812 | 724.97 | 1.81 | 27.87× |
| AES-128-GCM | 16,384 B | `go_stdlib` | 33.084 | 32.676 | 33.206 | 1014.22 | 3.54 | 38.99× |
| AES-256-GCM | 64 B | `pion_software` | 3506.199 | 3505.560 | 3522.286 | 9.57 | 1.81 | 1.00× |
| AES-256-GCM | 64 B | `pion_accel` | 213.856 | 213.673 | 214.260 | 156.90 | 1.81 | 16.40× |
| AES-256-GCM | 64 B | `go_stdlib` | 170.237 | 169.818 | 171.165 | 197.10 | 3.70 | 20.60× |
| AES-256-GCM | 1,350 B | `pion_software` | 1720.659 | 1720.427 | 1721.981 | 19.50 | 1.81 | 1.00× |
| AES-256-GCM | 1,350 B | `pion_accel` | 61.936 | 61.415 | 62.306 | 541.73 | 1.81 | 27.78× |
| AES-256-GCM | 1,350 B | `go_stdlib` | 46.826 | 46.288 | 47.058 | 716.54 | 3.54 | 36.75× |
| AES-256-GCM | 16,384 B | `pion_software` | 1582.180 | 1581.349 | 1626.201 | 21.21 | 1.82 | 1.00× |
| AES-256-GCM | 16,384 B | `pion_accel` | 53.572 | 53.083 | 54.201 | 626.35 | 1.78 | 29.53× |
| AES-256-GCM | 16,384 B | `go_stdlib` | 40.479 | 39.472 | 44.393 | 828.94 | 3.54 | 39.09× |

| 密钥类型 | 负载 | stdout SHA-256 |
| --- | ---: | --- |
| AES-128-GCM | 64 B | `b22acd77fde713f87bec80c51b3e12be4bfbf909947e4357bfb6af86955160e6` |
| AES-128-GCM | 1,350 B | `32cfc3478419494ab3c867b0a6d8ac611dde7b58d908ec71ddf93da38eb93364` |
| AES-128-GCM | 16,384 B | `c8167de99e0e5909ac2f0762e50d146358931b39a0a3c48b1385344690379999` |
| AES-256-GCM | 64 B | `3e4ebdf64d71e6d8acb46a6b9e8c4362e5f5bd164961ab4c9eecfa339b3e26dc` |
| AES-256-GCM | 1,350 B | `8989b12777be92dc05d58a2521f1afce0457b29f0c4daa65eb42b40da2e553c2` |
| AES-256-GCM | 16,384 B | `f49df2b3dd70def55909af7a486be102353ad578d389563db558cb484f1e490a` |

## crypto_accel 0.1.4: streaming SHA-256 and Ed25519 key pair

Linux x86_64, AMD Ryzen 7 PRO 8845HS (SHA-NI) shared with other jobs (load average ~24 on 16 threads), every process pinned to one core with `taskset -c 11`; `pionc 0.1.0 (amd64_sysv, abi pionc-v0.42)` at `AFK-surf/pion@835e38ca` `--release`, `rustc 1.100.0` with `sha2` 0.10.9 and `ed25519-dalek` 2.2.0 (`opt-level = 3`, LTO, one codegen unit, default features: runtime SHA-NI and AVX2 dispatch). Run `BENCH_PIN="taskset -c 11" sh packages/crypto_accel/bench/run_stream_bench.sh /tmp/crypto-accel-stream`; one warmup and five interleaved rounds per implementation, stdout SHA-256 identical in every round. Times include building the 1 MiB input buffer and process start.

The SHA-256 workload hashes a 1 MiB buffer 256 times (256 MiB) through one streaming hasher in pieces of the given size and prints the digest. `pion_crypto` is `crypto::Sha256`, `pion_accel` is `crypto_accel::Sha256Accel`. `Sha256Accel` reaches 0.88–1.01× of Rust and 6.0–8.3× of the pure-Pion hasher; the 64-byte case trails most because each update is one native call for a single block.

### Streaming SHA-256, 16,384-byte updates

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs rust_sha2) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_crypto` | 954.665 | 869.191 | 1131.405 | 281.18 | 2.92 MiB | 0.12x |
| `pion_accel` | 127.536 | 117.691 | 129.510 | 2104.78 | 3.02 MiB | 0.93x |
| `rust_sha2` | 118.537 | 118.317 | 134.351 | 2264.58 | 2.95 MiB | 1.00x (baseline) |
_SHA-256 verified identical across all implementations and rounds: `818ae40d92f21a793ce439d28ec29b51c8779e1f53d3afeaae583e18e4d64fbf`._

### Streaming SHA-256, 4,096-byte updates

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs rust_sha2) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_crypto` | 1039.611 | 967.571 | 1072.475 | 258.21 | 2.90 MiB | 0.13x |
| `pion_accel` | 129.430 | 121.045 | 134.527 | 2073.98 | 2.91 MiB | 1.01x |
| `rust_sha2` | 130.826 | 119.708 | 203.788 | 2051.85 | 2.93 MiB | 1.00x (baseline) |
_SHA-256 verified identical across all implementations and rounds: `818ae40d92f21a793ce439d28ec29b51c8779e1f53d3afeaae583e18e4d64fbf`._

### Streaming SHA-256, 1,350-byte updates

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs rust_sha2) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_crypto` | 1022.083 | 900.972 | 1121.817 | 262.64 | 2.89 MiB | 0.12x |
| `pion_accel` | 123.643 | 123.356 | 125.443 | 2171.05 | 3.02 MiB | 0.98x |
| `rust_sha2` | 120.799 | 119.134 | 130.794 | 2222.16 | 2.89 MiB | 1.00x (baseline) |
_SHA-256 verified identical across all implementations and rounds: `818ae40d92f21a793ce439d28ec29b51c8779e1f53d3afeaae583e18e4d64fbf`._

### Streaming SHA-256, 64-byte updates

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs rust_sha2) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_crypto` | 930.690 | 871.327 | 976.701 | 288.43 | 2.95 MiB | 0.15x |
| `pion_accel` | 154.875 | 153.547 | 158.177 | 1733.24 | 2.96 MiB | 0.88x |
| `rust_sha2` | 136.061 | 135.081 | 136.448 | 1972.91 | 2.83 MiB | 1.00x (baseline) |
_SHA-256 verified identical across all implementations and rounds: `818ae40d92f21a793ce439d28ec29b51c8779e1f53d3afeaae583e18e4d64fbf`._

### Ed25519 signing

20,000 signatures of 130-byte messages with one key; stdout is the SHA-256 of all signatures. `pion_crypto_keypair` is `crypto::Ed25519KeyPair::sign`, `pion_accel_oneshot` is `crypto_accel::ed25519_sign(seed, msg)` (derives the key on every call), `pion_accel_keypair` is `crypto_accel::Ed25519KeyPair::sign`, `rust_dalek` is `SigningKey::sign`. Keeping the expanded key makes signing 1.70× faster than the one-shot call and brings it to 0.89× of dalek.

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs rust_dalek) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_crypto_keypair` | 1443.851 | 1369.175 | 1543.255 | 72192.53 | 2.94 MiB | 0.20x |
| `pion_accel_oneshot` | 560.606 | 540.384 | 576.715 | 28030.29 | 3.02 MiB | 0.52x |
| `pion_accel_keypair` | 330.633 | 317.169 | 341.038 | 16531.64 | 2.91 MiB | 0.89x |
| `rust_dalek` | 292.964 | 272.842 | 302.548 | 14648.23 | 2.87 MiB | 1.00x (baseline) |
_SHA-256 verified identical across all implementations and rounds: `11750e1c4f92c67af77eec05ef063f4411a4e715b9f9e2d2174110bcfccb1d56`._

## `disco` 0.1.0

Same Linux x86_64 sandbox (2 paravirtual vCPUs), Pion `22eabaa7` release builds and Go 1.27.4 with `tailscale.com` at `ec75c026e412` and `golang.org/x/crypto` v0.59.0. Each comparison used one warmup, five interleaved rounds, matching inputs and SHA-256-identical stdout. Peak RSS was not available on this host and is listed below from a separate run. Reproduce with `sh scripts/bench_disco.sh`.

Both workloads are also the differential test against upstream. The codec workload runs one deterministic corpus through upstream `disco.Parse` and `AppendMarshal` and through a verbatim copy of magicsock `betterAddr` (without the Geneve and MTU terms). It prints the first 4,096 cases line by line and an FNV-1a digest of all 200,000. The envelope workload seals Ping, Pong and CallMeMaybe messages, checks `LooksLikeDiscoWrapper` / `Source`, opens them with NaCl box and re-encodes the result.

| Workload | Implementation | Median (ms) | Min (ms) | p95 (ms) | ns/op | Speedup vs Go |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 200,000-case codec corpus: parse, re-encode, format and `betterAddr` | Pion | 344.392 | 341.986 | 344.870 | 1721.96 | 0.69× |
| Same codec corpus | Go `tailscale.com/disco` | 236.555 | 232.794 | 242.191 | 1182.78 | 1.00× |
| 100,000 envelope seal + open pairs (NaCl box) | Pion | 367.684 | 367.080 | 368.392 | 3676.84 | 0.33× |
| Same envelope workload | Go `x/crypto/nacl/box` | 121.096 | 118.263 | 128.030 | 1210.96 | 1.00× |

Pion was slower in both workloads. The envelope time is almost all XSalsa20-Poly1305 in `crypto`; Go's Poly1305 uses amd64 assembly. The codec workload includes per-case hex and address formatting on both sides. The path-selection state machine has no standalone upstream counterpart and is not timed here.

Peak RSS was measured separately on an 8-core Xeon Platinum 8581C Linux x86_64 host with `wait4` `ru_maxrss`. Three runs per implementation, median shown. The host was shared, so wall times from that run are not reported.

| Workload | Pion peak RSS | Go peak RSS |
| --- | ---: | ---: |
| Codec corpus | 18.96 MiB (19,416 KiB) | 19.07 MiB (19,528 KiB) |
| Envelope seal + open | 18.86 MiB (19,316 KiB) | 19.02 MiB (19,476 KiB) |

- codec SHA-256: `7e1d9aa0b92513b567ca789c9f76e2d8f69c8dac590eec0b8cf22def7db6ae62`
- envelope SHA-256: `a19baa831c76210b44441297e18ea4c2da75e5dff64bcf87025215c15ae26114`


## `mdns` 0.1.0

Google Colab VM (Linux x86_64, 2 vCPUs, Intel Xeon @ 2.00 GHz, idle; numbers from the build with the security-review fixes), Pion `835e38ca` release builds against Rust `--release` (LTO, `codegen-units = 1`, rustc 1.100.0) built on the same toolchain host. `scripts/bench_compare.py`, one warmup, nine strictly interleaved rounds, SHA-256-identical stdout. Reproduce with `sh packages/mdns/bench/run_bench.sh`.

Workload: 100,000 datagrams from `packages/mdns/bench/gen_packets.py` (35,307,000 B: 98,000 swarm-discovery style announcements of 980 peers with compressed names, one in seven with the addresses in the answers section, one in three with the cache-flush bit, the IPv4 addresses moving every 5,000 packets; 2,000 PTR queries), each parsed and run through republish dedup and change detection. The reference is swarm-discovery 0.6.3's `receiver::handle_msg` (with the answers-section and cache-flush fixes) and updater on `hickory-proto` 0.26.4. Both read the corpus file inside the measured time. Stdout: counts plus an order-independent hash of the 19,600 `Discovered` events.

| Workload | Implementation | Median (ms) | Min (ms) | p95 (ms) | MB/s | ns/op | Peak RSS | Speedup vs Rust |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 100k mDNS datagrams: parse + discovery state machine | Pion `mdns` | 483.479 | 476.094 | 722.594 | 73.03 | 4834.79 | 36.38 MiB | **1.06×** |
| Same corpus | Rust swarm-discovery 0.6.3 + hickory-proto 0.26.4 | 510.104 | 496.068 | 886.906 | 69.22 | 5101.04 | 36.88 MiB | 1.00× |

- SHA-256: `9c632c68ce0f3532d9fd5e0214c2d161537e258ca7782e36e2b4c072aaeb7ac0`
- The first version, which decoded every packet into a full `dns::Message`, ran at 0.81× (shared host) / 0.90× (this VM); the zero-copy scanner (`parse_inbound`, differentially tested against that decoder) gave the lead.

## `mainline_dht` 0.1.2

Google Colab VM: Linux x86_64 (kernel 6.6), AMD EPYC 9B45 (Zen 5, AVX-512), 48 vCPUs, idle (1-minute load average 1.42 at the start, 1.04 at the end, our own benchmark process included); every process pinned to one core with `taskset -c 1`. Pion `974cc451` (`pionc` bootstrapped from the seed on the same VM) `--release`, C kernels built by GCC 13.3.0; Rust 1.100.1 `--release` with fat LTO and one codegen unit (`CARGO_PROFILE_RELEASE_LTO=fat CARGO_PROFILE_RELEASE_CODEGEN_UNITS=1`, also for benches whose `Cargo.toml` asks for thin LTO). `scripts/bench_compare.py`, 1 warmup and 9 strictly interleaved rounds; stdout SHA-256 identical across all implementations and rounds (hashes below). Previous releases were built from `60fd94d6` and measured in the same rounds.

0.1.2 adds `ItemVerifier` (a mutable-item key decoded once) and verifies through `crypto_accel` 0.1.5's single-call strict verification (SHA-512 in C, width-8 NAF base-point table). The `bep44` bench still decodes the key on every item, so the BEP 44 gain below is the kernel alone. Reproduce with `sh packages/mainline_dht/bench/run_bench.sh`.

| Workload | Implementation | Median / min / p95 (ms) | Throughput | Peak RSS (MiB) | vs baseline |
| --- | --- | ---: | ---: | ---: | ---: |
| KRPC encode + decode (100,000) | `pion_0.1.2` | 247.3 / 245.7 / 249.6 | 2,473 ns/op | 1.88 | 1.13× |
| KRPC encode + decode (100,000) | `pion_0.1.1` | 246.0 / 245.0 / 247.5 | 2,460 ns/op | 1.88 | 1.14× |
| KRPC encode + decode (100,000) | `rust_n0_mainline` | 279.9 / 278.3 / 281.1 | 2,799 ns/op | 2.25 | 1.00× |
| closest-20 lookups (10,000) | `pion_0.1.2` | 270.4 / 270.1 / 271.3 | 27,038 ns/op | 1.88 | 1.63× |
| closest-20 lookups (10,000) | `pion_0.1.1` | 272.3 / 271.7 / 274.3 | 27,226 ns/op | 1.88 | 1.62× |
| closest-20 lookups (10,000) | `rust_n0_mainline` | 441.2 / 436.5 / 448.8 | 44,117 ns/op | 2.25 | 1.00× |
| BEP 44 sign + verify (1,000) | `pion_0.1.2` | 48.2 / 48.1 / 48.3 | 48,178 ns/op | 1.88 | 0.91× |
| BEP 44 sign + verify (1,000) | `pion_0.1.1` | 54.6 / 54.4 / 54.7 | 54,576 ns/op | 1.88 | 0.80× |
| BEP 44 sign + verify (1,000) | `rust_n0_mainline` | 43.8 / 43.8 / 45.0 | 43,830 ns/op | 2.25 | 1.00× |

- KRPC encode + decode (100,000): `82fb2565ba129a4c6664b905a2c328021d6f4d679466472a9a904c1ff3ebd67b`
- closest-20 lookups (10,000): `163ab9ea2eef7fd6f6741122d0b693e408a56f546bdb29e01956bb862b87bbae`
- BEP 44 sign + verify (1,000): `9c90ba27c32fb16c3df6ac3c9df2a9c365c6dc2cce698b08dfa0ab4374d2a850`

- BEP 44 sign + verify: 1.13× faster than 0.1.1, 0.91× of n0-mainline + ed25519-dalek (0.1.1: 0.80×). KRPC (1.13×) and routing (1.63×) do not touch the changed code; 0.1.1 and 0.1.2 are within noise.

## `mainline_dht` 0.1.1

Google Colab VM (Linux x86_64, 2 vCPUs, Intel Xeon @ 2.00 GHz, idle), Pion `974cc451` release builds, Rust n0-mainline 0.6.0 (`--release`, LTO, `codegen-units = 1`, rustc 1.100.1) built on the same VM; `scripts/bench_compare.py`, one warmup, nine strictly interleaved rounds, SHA-256-identical stdout. 0.1.1 and 0.1.0 were measured in the same rounds. Reproduce with `sh packages/mainline_dht/bench/run_bench.sh`.

0.1.1 changes only signing: `SigningKey` keeps the `crypto_accel::Ed25519KeyPair` expanded from its seed (clamped scalar, nonce prefix, public key) instead of re-deriving the public key on every `ed25519_sign`, so a signature costs one fixed-base multiplication. Signatures are byte-identical (RFC 8032 vectors and the BEP 44 stdout hash below).

| Workload | Implementation | Median (ms) | Min (ms) | p95 (ms) | ns/op | Peak RSS | Speedup vs Rust |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `krpc`: 100,000 KRPC encode + decode (10 kinds) | Pion 0.1.1 | 624.480 | 605.995 | 1165.338 | 6244.80 | 2.00 MiB | **1.09×** |
| Same | Pion 0.1.0 | 631.041 | 598.979 | 1143.933 | 6310.41 | 2.00 MiB | 1.08× |
| Same | Rust n0-mainline codec | 678.971 | 647.920 | 841.974 | 6789.71 | 2.50 MiB | 1.00× |
| `routing`: 10,000 closest-20 lookups over 256 nodes | Pion 0.1.1 | 624.274 | 604.941 | 1022.907 | 62427.37 | 2.00 MiB | **1.39×** |
| Same | Pion 0.1.0 | 619.685 | 609.948 | 643.533 | 61968.47 | 2.00 MiB | 1.40× |
| Same | Rust `ClosestNodes` | 865.460 | 841.341 | 1167.823 | 86545.99 | 2.38 MiB | 1.00× |
| `bep44`: 1,000 mutable items signed + verified (Ed25519, half salted) | Pion 0.1.1 | 102.852 | 99.501 | 109.898 | 102851.98 | 2.00 MiB | 0.79× |
| Same | Pion 0.1.0 | 122.067 | 119.965 | 138.649 | 122066.48 | 2.00 MiB | 0.67× |
| Same | Rust n0-mainline + ed25519-dalek | 81.410 | 78.328 | 93.457 | 81410.53 | 2.50 MiB | 1.00× |

- krpc SHA-256: `82fb2565ba129a4c6664b905a2c328021d6f4d679466472a9a904c1ff3ebd67b`
- routing SHA-256: `163ab9ea2eef7fd6f6741122d0b693e408a56f546bdb29e01956bb862b87bbae`
- bep44 SHA-256: `9c90ba27c32fb16c3df6ac3c9df2a9c365c6dc2cce698b08dfa0ab4374d2a850`
- BEP 44 is still behind Rust. Under callgrind, signing is now 32% of the workload (one `ge_scalarmult_base` per signature) and `crypto_accel::ed25519_verify_strict` 65%; the remaining gap is in verification. KRPC and routing do not use the changed code; their 0.1.0 / 0.1.1 rows are the same build within noise.

## `mainline_dht` 0.1.0

Same Colab VM, toolchains and method as `mdns` above. Reference: n0-mainline 0.6.0 (`--release`, LTO). Its KRPC codec (`common/messages.rs`, `messages/internal.rs` on `serde_bencode` 0.2) is copied into the bench because the crate does not export it; `ClosestNodes`, `Node`, `Id` and `MutableItem` come from the crate, verification from `ed25519-dalek` as the crate does. Reproduce with `sh packages/mainline_dht/bench/run_bench.sh`.

| Workload | Implementation | Median (ms) | Min (ms) | p95 (ms) | ns/op | Peak RSS | Speedup vs Rust |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `krpc`: 100,000 KRPC encode + decode (ping, find_node, get_peers, get, put mutable, error; 10 kinds, 16,925,556 B encoded) | Pion | 666.280 | 653.712 | 909.397 | 6662.80 | 2.00 MiB | 1.02× |
| Same | Rust n0-mainline codec | 681.239 | 664.756 | 1181.340 | 6812.39 | 2.38 MiB | 1.00× |
| `routing`: 10,000 closest-20 lookups over 256 nodes | Pion | 602.010 | 583.440 | 1004.963 | 60201.01 | 2.00 MiB | **1.35×** |
| Same | Rust `ClosestNodes` | 815.016 | 803.404 | 1019.394 | 81501.57 | 2.25 MiB | 1.00× |
| `bep44`: 1,000 mutable items signed + verified (Ed25519, half salted) | Pion (`crypto_accel` Ed25519) | 121.853 | 119.819 | 134.190 | 121852.95 | 2.00 MiB | 0.63× |
| Same | Rust n0-mainline + ed25519-dalek | 77.187 | 71.414 | 102.127 | 77186.91 | 2.50 MiB | 1.00× |

- krpc SHA-256: `82fb2565ba129a4c6664b905a2c328021d6f4d679466472a9a904c1ff3ebd67b` (the hash covers every encoded byte: the Pion encoder is byte-identical to n0-mainline's `serde_bencode` output)
- routing SHA-256: `163ab9ea2eef7fd6f6741122d0b693e408a56f546bdb29e01956bb862b87bbae`
- bep44 SHA-256: `9c90ba27c32fb16c3df6ac3c9df2a9c365c6dc2cce698b08dfa0ab4374d2a850`

Pion leads on routing (the closest set appends in O(1) with hash sets for the one-per-IP and duplicate rules and sorts once when read, instead of a binary insertion with an O(n) shift per node and a CRC-32C per comparison) and ties on KRPC. BEP 44 trails: Ed25519 goes through `crypto_accel` (native radix-2^51 kernels; pure-Pion `crypto` on Wasm32, byte-identical), which took it from 0.16× (512.264 ms with the pure-Pion `crypto` ref10 field, same VM) to 0.63×. The remaining gap is mostly `crypto_accel::ed25519_sign(seed, msg)` deriving the public key again on every signature (one extra base-point multiplication; dalek keeps the expanded key), plus the strict verification (canonical scalar, small-order checks).

## MASQUE v0.2.0

Linux x86_64 (AMD Ryzen 7 PRO 8845HS), `pionc 0.1.0 (amd64_sysv, abi pionc-v0.40, self-hosted)` (`AFK-surf/pion@89eaafa8ee`, `--release`) and `go1.24.4`. Measured via `sh packages/masque/bench/run_bench.sh` (`ROUNDS=40000`, `scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved). In v0.2.0, `masque` delegates QUIC varints to `quic` and Capsule TLV framing / Quarter Stream ID helpers to `http3` (`http3::CapsuleDecoder::with_policy` + zero-allocation `feed_one` per-capsule decoding). Peak RSS stays at `1.87 MiB` (`1,961,984 B`) vs Go's `29.90 MiB` (`31,354,880 B`), while delegating through `quic`/`http3` yields `61.52 MB/s` vs Go `71.39 MB/s` (`0.86x`) on this host. Both implementations cross-decode each other's corpus identically.

### masque wire roundtrips (v0.2.0)

The Go baseline uses quic-go v0.54.1 for QUIC varints and Capsule framing and Go's netip package for CONNECT-IP address bodies. Cross-decode corpus SHA-256 `3f1d412fb528e9bcb7327cf1c090b7a32bed34af80b873e26c8852354c12f27b`.

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `20 B` (`sha256:14bb9355c7df209e...`) | Input: `7520000 B` | Ops: `280000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs go) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 122.238 | 118.292 | 131.267 | 61.52 | 436.56 | 1.87 MiB | 0.86x |
| `go` | 105.341 | 99.491 | 121.677 | 71.39 | 376.22 | 29.90 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `14bb9355c7df209e7be14e433ddd0369a6780a8afd583c364a56b58ace86030d`._

## MASQUE v0.1.0

Linux x86_64 (AMD Ryzen 7 PRO 8845HS), Pion `22eabaa7` and Go 1.24.4. Each round decodes and re-encodes its wire corpus 40,000 times. Both implementations also consume the other encoder's full corpus and reproduce it byte for byte. The runner uses GNU time 1.9 for peak RSS.

### masque wire roundtrips

The Go baseline uses quic-go v0.54.1 for QUIC varints and Capsule framing and Go's netip package for CONNECT-IP address bodies. Cross-decode corpus SHA-256 `3f1d412fb528e9bcb7327cf1c090b7a32bed34af80b873e26c8852354c12f27b`.

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `20 B` (`sha256:14bb9355c7df209e...`) | Input: `7520000 B` | Ops: `280000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs go) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 107.246 | 102.305 | 124.971 | 70.12 | 383.02 | 1.90 MiB | 2.06x |
| `go` | 220.562 | 177.974 | 405.629 | 34.09 | 787.72 | 111.82 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `14bb9355c7df209e7be14e433ddd0369a6780a8afd583c364a56b58ace86030d`._

## ML-DSA-87 0.1.0

Apple M5 Max (macOS arm64), Pion `89eaafa8ee` release and Node.js 24.22.2 with `@noble/post-quantum` 0.7.1. Each process runs 256 operations. Key generation uses 256 seeds, signing uses one key and 256 messages, and verification uses one valid signature. Each adapter streams all output bytes into SHA-256 in operation order and prints the digest. The inputs to the digest are the full public and secret keys, the full signatures, or one result byte per verification. The timings include startup, workload setup, and hashing. The comparison runner checked the SHA-256 of stdout across one warmup and five interleaved rounds per implementation.

| Operation | Implementation | Median (ms) | Min (ms) | p95 (ms) | ns/op | Peak RSS (MiB) | Speedup vs Noble |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Keygen | Pion | 55.260 | 54.859 | 55.988 | 215,857 | 1.98 | 9.81× |
| Keygen | Noble | 541.904 | 518.836 | 552.748 | 2,116,812 | 62.67 | 1.00× |
| Deterministic sign | Pion | 150.359 | 149.179 | 153.028 | 587,340 | 2.05 | 15.58× |
| Deterministic sign | Noble | 2,341.993 | 2,324.733 | 2,408.576 | 9,148,409 | 68.56 | 1.00× |
| Verify | Pion | 53.986 | 52.772 | 92.178 | 210,884 | 2.05 | 11.05× |
| Verify | Noble | 596.506 | 587.020 | 646.307 | 2,330,102 | 62.48 | 1.00× |

- Keygen. _SHA-256 verified identical across all implementations and rounds: `911bed3cd96d25ec2a06e50f30766e6c7574932f1a0256e4022f52171ffba052`._
- Deterministic sign. _SHA-256 verified identical across all implementations and rounds: `54aa1631a8623452897b12baa02d9996816ad4636caf97aaf03807a7648db8ff`._
- Verify. _SHA-256 verified identical across all implementations and rounds: `b4bd4b8d059e1ba02458c5bf9d9c1cbbca4b6c721afbebaf9189bf0716fd60dc`._

```sh
work=$(mktemp -d)
pionc build --release -o "$work/pion" packages/mldsa87/bench/pion
cp packages/mldsa87/bench/noble.mjs "$work/"
npm install --prefix "$work" --no-save @noble/post-quantum@0.7.1
for op in keygen sign verify; do
  python3 scripts/bench_compare.py --title "ML-DSA-87 $op" \
    --impl "Pion=$work/pion $op" --impl "Noble=node $work/noble.mjs $op" \
    --baseline Noble --ops 256 --warmup 1 --rounds 5
done
```

## QUIC v0.1.0

Measured on `Linux x86_64` (shared 16-thread `AMD Ryzen 7 PRO 8845HS` host, load average about 10–16 during the run) with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.40, self-hosted)` (`AFK-surf/pion@89eaafa8`, `--release`) and `go1.24.4` via `sh packages/quic/bench/run_bench.sh` (`scripts/bench_compare.py`, `--warmup 1 --rounds 5`, strictly interleaved, mandatory stdout SHA-256 byte-for-byte verification). The Go reference uses quic-go v0.54.1 `quicvarint` and the Go standard library AES-128-GCM and AES-ECB header-protection primitives that quic-go's internal packet sealer uses; quic-go's sealer itself is not importable. This host has no `/usr/bin/time`, so `bench_compare.py` reports peak RSS (`ru_maxrss`, in MiB) through its small C `fork`/`exec`/`wait4` helper. The helper keeps the Python runner's own RSS out of the measurement: with 96 MiB extra allocated in the runner, a 5 MiB test program still reported 1.56–1.61 MiB, against 1.57–1.58 MiB without it.

### quic varint encode + decode

4,000,000 values drawn from a shared 64-bit LCG, spread across the 1-, 2-, 4- and 8-byte encodings, written into one buffer and read back. Both sides print the encoded byte count, sum and an FNV-style fold.

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `83 B` (`sha256:1e6a535c2e932bd8...`) | Ops: `4000000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs quic_go) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 137.929 | 130.540 | 151.479 | 34.48 | 32.47 MiB | 0.59x |
| `quic_go` | 80.734 | 73.925 | 87.779 | 20.18 | 16.84 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `1e6a535c2e932bd88b4628b6b5dcd4be535b3a191a1f83f2a1f931662514127b`._

### quic packet protection

200,000 short-header packets (8-byte DCID, 4-byte packet number, 1,162-byte payload, 1,191 bytes on the wire) protected and then unprotected with the RFC 9001 client Initial keys for DCID `8394c8f03e515708`. Both sides fold the first and last 16 bytes of every protected packet and check every opened payload.

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `59 B` (`sha256:0b1d9d2dbc9ec07a...`) | Input: `238200000 B` | Ops: `200000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs quic_go) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 8556.549 | 8025.350 | 8672.734 | 27.84 | 42782.74 | 2.00 MiB | 0.03x |
| `quic_go` | 243.910 | 212.490 | 320.522 | 976.59 | 1219.55 | 103.30 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `0b1d9d2dbc9ec07acd832a85191acf4ead914a5d56e321d9f4cc9198d1179b61`._

Both workloads trail Go on speed. Varint coding runs at 0.59× (34.5 vs 20.2 ns per value). Pion also has the higher peak RSS there (32.5 vs 16.8 MiB) because it preallocates 8 bytes per value. The Pion path goes through `Result`-returning `write_varint` / `read_varint` with per-byte bounds checks, while `quicvarint` appends to a slice. Packet protection runs at 0.03× (27.8 vs 976.6 MB/s) because `quic` seals with the portable pure-Pion AES-GCM from `crypto`, and Go uses AES-NI and CLMUL. There Pion has the lower peak RSS (2.0 vs 103.3 MiB).

Cross-check on a GitHub-hosted `ubuntu-latest` runner (`AMD EPYC 7763`, GNU time for RSS, Go 1.26.11), with the same stdout hashes:

- Varint: 0.54× (45.5 vs 24.7 ns per value), peak RSS 32.5 vs 16.9 MiB.
- Packet protection: 0.02× (18.0 vs 1,032.5 MB/s), peak RSS 2.1 vs 8.3 MiB.

Pion's RSS matches across the two hosts. Go's packet-protection RSS does not: 103.3 MiB on the 16-thread host against 8.3 MiB on the runner.

## QUIC v0.3.8 / `tls13` v0.6.6

2026-12-15, dedicated Colab T4 VM (Intel(R) Xeon(R) CPU @ 2.00GHz), Pion `974cc451`, native `--release`.
A is `e8146969` (QUIC 0.3.7, TLS 0.6.5), B is QUIC 0.3.8 with TLS 0.6.6.
`scripts/bench_compare.py` alternated AB / BA for ten rounds after one warmup per binary.
Both drivers use the same in-memory QUIC pair. The hybrid variant restricts both peers to
X25519MLKEM768 and supplies 64 bytes from the benchmark entropy stream for the client seed.
SHA-256 prefixes refer to identical stdout in every run. Rates are ns/op for handshakes
and DATAGRAM echoes, MB/s for streams. CPU times are child-process user plus system time,
including the measurement helper. These timings compare two Pion builds.

| Workload | A median / min / p95 ms | B median / min / p95 ms | Δ median | CPU median ms A → B | A → B rate | Peak RSS MB A → B | SHA-256 |
|---|---:|---:|---:|---:|---:|---:|---|
| 500 X25519 | 300.83 / 288.16 / 466.98 | 284.51 / 270.54 / 436.81 | -5.43% | 299.53 → 284.07 | 601669.35 → 569023.97 | 3.28 → 3.28 | `b513abd57f84` |
| 500 X25519MLKEM768 | 422.39 / 401.48 / 629.92 | 392.49 / 376.17 / 640.55 | -7.08% | 421.92 → 391.94 | 844786.85 → 784979.77 | 3.41 → 3.28 | `b513abd57f84` |
| 50,000 × 1,000 B echoes | 230.16 / 220.88 / 244.87 | 228.56 / 222.87 / 238.07 | -0.69% | 229.91 → 228.21 | 4603.19 → 4571.28 | 3.54 → 3.41 | `346feefa2d03` |
| 64 MiB, MTU 1200 | 192.54 / 186.41 / 207.63 | 192.22 / 187.99 / 208.10 | -0.17% | 192.25 → 191.94 | 348.54 → 349.13 | 17.97 → 17.97 | `4948d6ade60d` |
| 64 MiB, MTU 1452 | 219.45 / 174.53 / 316.82 | 291.15 / 175.16 / 308.22 | +32.68% | 218.08 → 277.99 | 305.81 → 230.49 | 16.07 → 16.07 | `4948d6ade60d` |

Separate `--profile=alloc,rc` whole-process totals include startup and teardown.
RC counts include ordinary and atomic increments and decrements.

| Workload | RC operations A → B | Managed allocations A → B | Managed KB A → B |
|---|---:|---:|---:|
| 10 X25519 | 107,395 → 95,115 (-11.43%) | 26,629 → 22,309 (-16.22%) | 1,419.344 → 1,211.344 (-14.65%) |
| 1,000 × 1,000 B echoes | 320,115 → 315,039 (-1.59%) | 25,343 → 24,935 (-1.61%) | 1,482.512 → 1,462.864 (-1.33%) |

The 10-round MTU 1452 series varied substantially on both binaries. A second series
reused the same binaries for both MTUs with one warmup and 30 AB / BA rounds.
The paired change is the median of the per-round B/A changes.

| MTU | Rounds | A median / min / p95 ms | B median / min / p95 ms | Δ median | Paired change | MB/s A → B | RSS MB A → B |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1200 | 10 | 192.54 / 186.41 / 207.63 | 192.22 / 187.99 / 208.10 | -0.17% | -0.07% | 348.54 → 349.13 | 17.97 → 17.97 |
| 1200 | 30 | 193.79 / 186.63 / 349.54 | 199.88 / 187.68 / 335.17 | +3.14% | -0.24% | 346.30 → 335.75 | 17.97 → 17.97 |
| 1452 | 10 | 219.45 / 174.53 / 316.82 | 291.15 / 175.16 / 308.22 | +32.68% | +1.14% | 305.81 → 230.49 | 16.07 → 16.07 |
| 1452 | 30 | 175.01 / 168.01 / 308.27 | 176.91 / 168.44 / 299.75 | +1.08% | +0.85% | 383.45 → 379.34 | 16.07 → 16.07 |

## QUIC v0.3.6

Run 2026-12-15 on an otherwise idle Colab VM (Intel Xeon @ 2.00 GHz, 2 vCPUs, load average 0.34 at
the start); Pion `974cc451`, `--release`, binaries built on Debian 13 (GCC 14.2). Old (`7f978bc5`:
`quic` 0.3.5, `crypto_accel` 0.1.11) and new bench drivers (the same driver source on both sides)
alternate AB / BA, 1 warmup and 10 rounds per workload; stdout SHA-256 identical between old and
new in every round. Times are wall-clock; CPU is the process's user + system time.

| Workload | old median / min / p95 ms | new median / min / p95 ms | Δ median | CPU median ms (old / new) | peak RSS MiB |
|---|---|---|---|---|---|
| `datagram 50000 1000` | 232.30 / 219.22 / 442.66 | 226.59 / 220.66 / 456.77 | −2.5 % | 231.43 / 226.22 | 13.12 / 13.12 |
| `bulk 67108864 1200` | 189.69 / 185.47 / 211.32 | 187.67 / 182.68 / 202.00 | −1.1 % | 189.14 / 187.25 | 17.02 / 17.02 |
| `handshake 1000` | 625.75 / 607.88 / 1035.83 | 622.93 / 604.69 / 1007.45 | −0.4 % | 625.02 / 622.16 | 13.14 / 13.14 |
| `datagram_clock 10000 1000 100` | 73.29 / 72.08 / 77.50 | 73.28 / 72.55 / 86.54 | 0.0 % | 71.78 / 71.78 | 44.50 / 44.50 |
| `datagram_clock 10000 1000 0` | 70.22 / 69.15 / 75.62 | 70.49 / 69.48 / 83.75 | +0.4 % | 69.77 / 70.10 | 44.38 / 44.38 |
| `datagram_loops 10000 1000 100` (host wall clock) | 110.96 / 70.42 / 146.36 | 116.85 / 68.84 / 119.83 | +5.3 % | 107.09 / 112.85 | 44.50 / 44.38 |

Hashes: `346feefa…` DATAGRAM 50000, `4948d6ad…` stream, `70a320c5…` handshake, `2247d3c8…` both
`datagram_clock` rows. The two `datagram_clock` rows run the 64-window echo of 10,000 DATAGRAMs on
the host clock with a 1 ms-tick event loop (timers rounded up to whole milliseconds, arrivals
delivered at once) and 100 µs / 0 µs one-way delay: old and new slept a median of 1 ms and 0 ms
in all, so this single-loop harness, where the peer's in-flight packets always wake the loop
before a pacing deadline, does not reproduce the 1 ms sleeps the 0.3.5 pacer causes in a client
event loop of its own; the peak RSS of these rows includes the harness's link queues.

`datagram_loops 10000 1000 100` puts client and server in event loops of their own on a virtual
clock (100 µs one-way delay, timers rounded up to 1 ms, processing free): deterministic, the
10,000 echoes take 80.6 ms of virtual time with 0.3.5 and 71.8 ms with 0.3.6 (−10.9 %), with no
timer wakeup on either side: the old pacer's 1–5 µs holds after 25 packets were released by the
next arriving packet, a round-trip later. That result is the virtual time the program prints, not a wall-clock measurement;
the last table row is the same program's host wall-clock time in the same 10 alternating rounds
(identical stdout), where it is simulation cost only: both sides ran about 70 ms in rounds 0–3 and
about 117 ms in rounds 4–9 (the VM slowed for both alike), so the +5.3 % median and the CPU
medians reflect that shift, not the pacer.

Exact counts (`--profile=rc`, whole run divided by the operations; client and server together):

| | 0.3.5 | 0.3.6 | Δ |
|---|---:|---:|---:|
| RC operations per handshake (`handshake 200`) | 12,728.1 | 10,720.0 | −15.8 % |
| in `PacketKeys::wipe` | 1,088.0 | 640.0 | −41.2 % |
| in `wipe_bytes` | 576.0 | 0.0 | −100 % |
| in HKDF-Expand (`hkdf_sha256_expand_accel`) | 912.0 | 240.0 | −73.7 % |
| in `KeyDirection::wipe` | 362.0 | 234.0 | −35.4 % |
| objects destroyed per handshake | 2,649.6 | 2,649.6 | 0 |
| RC operations per DATAGRAM echo (`datagram 10000 1000`) | 311.94 | 310.65 | −0.4 % |
| objects destroyed per echo | 22.92 | 22.92 | 0 |

- The `mut Bytes` argument of `wipe_bytes` retains and releases the buffer and writes it back into
  its field or local; the new `zero_bytes` writes through the shared buffer (no RC operation). What
  is left in `PacketKeys::wipe` is the `let mut` copy each key engine needs for its `mut self`
  `wipe` in `crypto_accel` and the empty buffers assigned to the wiped fields.
- The echo path is unchanged but for `flush_path` no longer calling `make_packet_raw` for retired
  levels; its remaining RC operations are the ones listed for 0.3.5 below.

## QUIC v0.3.5 / `crypto_accel` v0.1.10

Run 2026-12-15 on an otherwise idle Colab VM (Intel Xeon @ 2.20 GHz, 12 vCPUs, load average 0.74
at the start and 1.28–1.40 during the runs), every process pinned to core 1 (`taskset -c 1`); Pion
`974cc451` bootstrapped from the seed on the VM, `--release`, GCC 13.3. Old (`20def086`: `quic`
0.3.4, `crypto_accel` 0.1.9) and new bench drivers alternate strictly through
`scripts/bench_compare.py`, 1 warmup and 9 rounds per workload; stdout SHA-256 identical between
old and new in every round. No Rust rows: this release changes only the Pion side (the noq-proto
baselines are in the sections below).

| Workload | old median / min / p95 ms | new median / min / p95 ms | Δ median | speedup | peak RSS (MiB, old / new) |
|---|---|---|---|---|---|
| `datagram 20000 1000` | 154.6 / 152.6 / 164.6 | 118.0 / 115.4 / 122.2 | −23.7 % | 1.31× | 3.38 / 3.38 |
| `datagram 50000 1000` | 376.5 / 374.0 / 382.8 | 282.7 / 281.6 / 286.1 | −24.9 % | 1.33× | 3.38 / 3.38 |
| `bulk 67108864 1200` | 307.7 / 298.9 / 309.5 | 243.7 / 238.9 / 248.4 | −20.8 % | 1.26× | 17.00 / 17.02 |
| `bulk 67108864 1452` | 276.9 / 275.9 / 280.2 | 226.1 / 221.2 / 230.6 | −18.3 % | 1.22× | 15.20 / 15.20 |
| `handshake 1000` | 688.6 / 685.7 / 694.0 | 681.4 / 679.2 / 687.4 | −1.0 % | 1.01× | 3.00 / 3.00 |

Hashes: `dbc1e94a…` DATAGRAM 20000, `346feefa…` DATAGRAM 50000, `4948d6ad…` both stream rows,
`70a320c5…` handshake.

Exact counts (deterministic). RC calls and `pion_alloc_uninit` calls are counted in the release
binaries under callgrind (calls into `pion_rc_inc` / `pion_rc_dec`, per echo, `datagram 4000`
minus `datagram 2000`); heap objects, bytes and RC operations of the `--profile=alloc,rc` build
are per echo, `datagram 20000` minus `datagram 0`; instructions are callgrind `Ir`.

| DATAGRAM echo, per echo | 0.3.4 | 0.3.5 | Δ |
|---|---:|---:|---:|
| instructions (`Ir`) | 54,970 | 43,146 | −21.5 % |
| RC calls, release binary | 703.7 | 276.2 | −60.7 % |
| heap allocations, release binary | 27.5 | 22.7 | −17.6 % |
| heap objects, `--profile=alloc` | 27.61 | 22.76 | −17.6 % |
| heap bytes, `--profile=alloc` | 1,579.7 | 1,344.1 | −14.9 % |
| RC operations, `--profile=rc` | 705.7 | 311.2 | −55.9 % |
| RC calls in `make_packet` → `make_packet_raw` | 106.4 | 48.3 | −54.6 % |
| RC calls in `seal_packet` | 44.7 | 16.0 | −64.2 % |
| RC calls in header protection (`mask_ok` + AES block) | 116.0 | 8.0 | −93.1 % |
| RC calls in packet sealing (`seal_in_place` + AEAD wrapper + header copy) | 66.0 | 4.0 | −93.9 % |
| RC calls in packet opening (`open_application` + `open_fast` + AEAD wrapper) | 110.0 | 26.0 | −76.4 % |
| RC calls in `detect_loss` (0.09 calls per echo) | 16.9 | 14.8 | −12.3 % |
| RC calls in `receive_on` / `receive_protected` | 24.0 / 24.0 | 24.0 / 24.0 | 0 % |

Other workloads (instructions from callgrind; objects and RC operations from `--profile=alloc,rc`
over the whole run): `bulk 4194304 1200` instructions −17.5 %, `bulk 4194304 1452` −16.3 %;
`bulk 16777216 1200` heap objects 222,350 → 207,501 (−6.7 %), RC operations 5,899,579 →
2,556,084 (−56.7 %); `handshake 100` instructions −1.1 %, `handshake 200` heap objects −1.5 %,
RC operations −12.4 %.

- Most of the RC traffic removed came from `mut Bytes` parameters: with this compiler a call
  passing a `mut` argument retains and releases that argument and every other heap argument at
  each layer, and the AEAD and header-protection calls forwarded the packet buffer `mut` through
  three layers. `Bytes` are written in place without `mut`, so `crypto_accel` 0.1.10 adds
  `encrypt_block_fast` and `seal_aad_prefix_fast` / `open_aad_prefix_fast` (associated data =
  `buf[0, off)`, no header copy), and the `quic` packet path drops `mut` where the buffer is only
  written. Loads of `mut` fields are retained too: the nonce and mask scratch buffers became
  immutable fields, and the congestion controller and ACK history are loaded once per packet.
- What remains per echo is mostly API objects (`Transmit`, `QuicEvent`, the queued
  `Transmission`, `SentPacket`, the copied datagram payload) and field writes of the receive path
  (`receive_on`, `receive_protected`: unchanged at 24 RC calls each). The AES-GCM kernels are
  now 45 % of the instructions of an echo (`seal_fused` + `open_fused` + `ghash`).
- `detect_loss` runs once per ACK (0.09 times per echo here: the in-memory link acknowledges
  batches); its per-call RC change is the reused scratch arrays and the `Int64` loss deadline
  (one boxed `Option` per call instead of one per outstanding packet).

## QUIC v0.3.4 / `iroh_endpoint` v0.3.2

Run 2026-12-15 on an otherwise idle Colab VM (Intel Xeon @ 2.20 GHz, 12 vCPUs, load average 0.59
at the start); Pion `974cc451` `--release`. Old (`7a106caa`: `quic` 0.3.3, `iroh_endpoint` 0.3.1)
and new bench drivers alternate strictly, 1 warmup and 9 rounds per workload; stdout SHA-256 is
identical between old and new in every workload. Heap objects, RC operations and `scalar_tuple`
objects are exact counts from `--profile=alloc,rc` builds of the same drivers (deterministic);
peak RSS from `/usr/bin/time` on the build host. No Rust rows: this release changes only the Pion
side (the Rust baselines are in the sections below).

| Workload | old median ms | new median ms | Δ | min ms (old / new) | heap objects | RC ops (inc+dec) | `scalar_tuple` objects | peak RSS (MiB) |
|---|---|---|---|---|---|---|---|---|
| `mesh 2000` (iroh)¹ | 721.0 | 460.8 | -36.1% | 716.8 / 458.0 | 9,167,421 → 7,436,030 (-18.9%) | 30,364,512 → 28,982,469 (-4.6%) | 274,508 → 111,945 | 3.8 → 5.2 |
| `demux 20000000` (iroh) | 261.9 | 249.6 | -4.7% | 258.0 / 247.0 | 4,640 → 4,640 (+0.0%) | 4,623 → 4,623 (+0.0%) | 0 → 0 | 5.8 → 5.9 |
| `demux-slab 20000000` (iroh) | 315.0 | 309.7 | -1.7% | 314.0 / 308.9 | 4,643 → 4,643 (+0.0%) | 4,628 → 4,628 (+0.0%) | 0 → 0 | 7.8 → 7.7 |
| `endpoint 33554432 20000` (iroh) | 622.6 | 610.7 | -1.9% | 618.2 / 608.3 | 3,172,776 → 2,500,954 (-21.2%) | 56,734,451 → 55,130,855 (-2.8%) | 319,684 → 4,376 | 6.1 → 6.1 |
| `endpoint-single 33554432 20000` (iroh) | 545.8 | 537.4 | -1.5% | 542.3 / 532.8 | 2,712,260 → 2,474,577 (-8.8%) | 52,070,215 → 51,530,370 (-1.0%) | 1,300 → 1,225 | 5.6 → 5.6 |
| `datagram 50000 1000` (quic) | 373.2 | 374.3 | +0.3% | 371.4 / 372.1 | 1,427,755 → 1,377,751 (-3.5%) | 35,339,512 → 35,289,508 (-0.1%) | 104 → 104 | 3.1 → 3.2 |
| `bulk 67108864 1452` (quic) | 257.8 | 254.8 | -1.2% | 254.5 / 253.2 | 775,401 → 727,271 (-6.2%) | 19,563,390 → 19,427,194 (-0.7%) | 166 → 166 | 15.3 → 15.2 |
| `bulk 67108864 1200` (quic) | 292.2 | 285.5 | -2.3% | 283.3 / 281.1 | 939,256 → 880,886 (-6.2%) | 23,720,593 → 23,553,799 (-0.7%) | 166 → 166 | 17.0 → 16.8 |
| `handshake 1000` (quic) | 732.6 | 735.5 | +0.4% | 730.9 / 734.1 | 2,692,139 → 2,688,139 (-0.1%) | 14,528,218 → 14,524,218 (-0.0%) | 107,000 → 107,000 | 3.0 → 3.0 |

¹ Re-run alone (same VM type, 1 warmup and 9 interleaved rounds) after review: probes go to a
new list each round again (`Route.probes` is public; a list a caller kept must not change).

- `mesh`: the bootstrap circuit id is fixed per router (before: two BLAKE3 instances per sent
  packet), circuit ids and accepted paths are memoized per router (bounded at 256 entries; the
  path memo empties when the directory changes), a path is checked with one role lookup per hop,
  `(origin, request)` and `(target)` keys are written in place instead of returned as tuples,
  and expiry computes the next deadline in the same pass. CPU
  instructions −43 % (cachegrind, 500 rounds: 1,444.7 M → 816.8 M). Peak RSS +1.4 MiB: the memos
  of the 24 routers.
- `endpoint`: PATH_ACK frames decode without a `(frame, next)` tuple and without `read_varint`
  tuples, the QUIC router and the endpoint look up handles without a boxed `Option[UInt64]`, and
  stream writes and datagrams no longer box a `(Conn, engine)` tuple.
- `demux` / `demux_slab`: no source change (classification already allocates nothing); the
  differences are run-to-run and code-layout noise.
- `quic` in-memory workloads: within noise (instructions: DATAGRAM −0.2 %, stream −0.5 %,
  handshakes 0 %; cachegrind). The pending queue's compaction now moves the rest once instead of
  out and back: a 4096-deep queue drained one by one costs 2.51 M → 2.16 M instructions (−14 %), a
  queue held 1024 deep for 4096 enqueue/take pairs 2.28 M → 1.92 M (−16 %); the in-flight list is
  unchanged (0.66 M for 4096 packets acknowledged 16 at a time).
- A power-of-two ring buffer for the pending and in-flight queues (no compaction at all, each
  freed slot cleared at once) was measured and not kept: with this compiler every slot write is a
  `pion_arr_set` call with its reference counting, +16 % / +11 % / +68 % instructions on the three
  queue workloads above, +2.3 % on the DATAGRAM echo.

## QUIC v0.3.3

Run 2026-12-14 on an otherwise idle Colab VM (Intel Xeon @ 2.20 GHz, 12 vCPUs; one-minute load
average 2.09 when the runs started, just after the builds, 1.20–1.92 between workloads and 1.36 at
the end), every process pinned to core 1 (`taskset -c 1`); Pion `974cc451` bootstrapped
from the seed on the VM, `--release`; Rust 1.100.1 `--release` with fat LTO and one codegen unit.
`scripts/bench_compare.py`, 1 warmup and 9 strictly interleaved rounds, stdout SHA-256 identical
across all implementations and rounds. Old (`61bf8ce5`) and new packages built from the same
bench drivers in the same rounds.

| Workload | Implementation | Median / min / p95 (ms) | Throughput | Peak RSS (MiB) | vs baseline |
| --- | --- | ---: | ---: | ---: | ---: |
| 64 MiB stream, 1200 B payloads | `pion_0.3.2` | 300.8 / 296.7 / 304.5 | 223.1 MB/s | 17.00 | 0.59× |
| 64 MiB stream, 1200 B payloads | `pion_0.3.3` | 294.0 / 286.3 / 302.1 | 228.2 MB/s | 17.00 | 0.61× |
| 64 MiB stream, 1200 B payloads | `noq_proto` | 177.9 / 175.0 / 180.5 | 377.2 MB/s | 17.27 | 1.00× |
| 64 MiB stream, 1452 B payloads | `pion_0.3.2` | 272.1 / 264.4 / 281.9 | 246.7 MB/s | 15.20 | 0.59× |
| 64 MiB stream, 1452 B payloads | `pion_0.3.3` | 261.3 / 258.9 / 268.4 | 256.9 MB/s | 15.21 | 0.61× |
| 64 MiB stream, 1452 B payloads | `noq_proto` | 160.4 / 156.3 / 162.7 | 418.3 MB/s | 16.95 | 1.00× |
| 50,000 × 1000 B DATAGRAM echo | `pion_0.3.2` | 378.5 / 375.7 / 380.7 | 7,570 ns/op | 3.25 | 0.64× |
| 50,000 × 1000 B DATAGRAM echo | `pion_0.3.3` | 366.5 / 365.2 / 370.4 | 7,330 ns/op | 3.38 | 0.66× |
| 50,000 × 1000 B DATAGRAM echo | `noq_proto` | 241.7 / 240.2 / 246.6 | 4,834 ns/op | 4.00 | 1.00× |
| 1,000 handshakes + close | `pion_0.3.2` | 785.3 / 783.2 / 789.7 | 785,345 ns/op | 3.12 | 0.81× |
| 1,000 handshakes + close | `pion_0.3.3` | 771.6 / 770.5 / 779.8 | 771,610 ns/op | 3.12 | 0.82× |
| 1,000 handshakes + close | `noq_proto` | 634.1 / 632.6 / 637.2 | 634,121 ns/op | 4.00 | 1.00× |
| 1,000 handshakes + close | `noq_proto_resumed` (session resumption, the old driver) | 480.5 / 476.7 / 501.9 | 480,543 ns/op | 4.12 | 1.32× |

Baseline: `noq_proto` with full handshakes (session resumption disabled).

Hashes: `4948d6ad…` both stream rows, `346feefa…` DATAGRAM, `70a320c5…` handshake.

**The handshake row was not a like-for-like comparison before this run.** The noq driver left
rustls's client session cache on, so from the second connection on noq-proto resumed with a PSK
(no certificate, no CertificateVerify signature, no chain verification) while Pion ran full
handshakes; the 0.58–0.65× handshake ratios of the earlier QUIC sections compare full handshakes
against resumptions. `bench/noq` now sets `Resumption::disabled()` (same stdout); against full
handshakes Pion is at 0.82× (0.3.2: 0.81×). The last row keeps the resuming driver for reference.

0.3.3 takes the per-packet heap objects of a DATAGRAM echo from 18.9 to 14.3 and of a stream
packet from 21.6 to 16.5 (exact counts from `pionc run --profile=alloc,rc`: `Result`s of the
nonce / AEAD / header-protection steps, `Option`s of the packet, the router and two timestamps,
the frame tuple), and an ACK now visits only the in-flight packets up to its largest
acknowledged number instead of copying the whole in-flight list. On this host that is +2–4 % on
the single-path rows (0.59–0.64× → 0.61–0.66×); the in-flight change matters where windows are
large (`iroh_endpoint` below: +18–23 %). Every packet still costs about 350 RC operations (353
per DATAGRAM packet, 415 per stream packet, `--profile=rc`). Share of `pion_rc_inc` + `pion_rc_dec`
in the top-of-stack (self) samples of the release binaries (`sample`, Apple M5 Max under load,
3 s per binary; counts from the saved sample files, base → new): DATAGRAM 378 / 2,012 (18.8 %) →
751 / 2,130 (35.3 %), stream 310 / 1,224 (25.3 %) → 358 / 1,302 (27.5 %). The share rises where
other work went away and the host was shared, so read these as an order of magnitude: RC is a
fifth to a third of Pion's own CPU on the packet path. Most of these operations are the
increments and decrements emitted around borrowed arguments and field loads (an AEAD call forwards
the same `Bytes` through three layers, 10–11 RC operations per layer); compiler issues with
minimal reproductions: [AFK-surf/pion#811](https://github.com/AFK-surf/pion/issues/811) (RC on
borrowed arguments and field loads), [#812](https://github.com/AFK-surf/pion/issues/812)
(`StringBuilder::write_bytes` copies byte by byte), [#813](https://github.com/AFK-surf/pion/issues/813)
(scalar `Result` / `Option` are boxed).

Exact counts before and after (`pionc run --release --profile=alloc,rc`, same programs; the
handshake and endpoint rows include `tls13` 0.6.4 and `iroh_endpoint` 0.3.1):

| Workload (profile run) | Heap objects 0.3.2 → 0.3.3 | RC inc + dec 0.3.2 → 0.3.3 |
| --- | ---: | ---: |
| DATAGRAM echo (`datagram 50000 1000`), per packet | 18.9 → 14.3 (−24.5 %) | 364 → 353 (−3.0 %) |
| 1200 B stream (`bulk 16777216 1200`), per packet | 21.6 → 16.5 (−23.6 %) | 426 → 415 (−2.6 %) |
| handshake (`handshake 200`), per handshake | 2,738 → 2,718 (−0.7 %) | 14,266 → 14,522 (+1.8 %) |
| `tls13` X25519 handshake (`hs 200`), per handshake | 1,024 → 994 (−2.9 %) | 2,654 → 2,922 (+10.1 %) |
| `tls13` X25519MLKEM768 handshake (`hs-hybrid 200`) | 1,041 → 1,016 (−2.4 %) | 2,687 → 2,980 (+10.9 %) |
| `iroh_endpoint` endpoint multipath (`endpoint 8388608 5000`) | 999,225 → 815,252 (−18.4 %) | 17.32 M → 14.24 M (−17.8 %) |
| `iroh_endpoint` endpoint single path (`endpoint-single 8388608 5000`) | 887,114 → 694,911 (−21.7 %) | 16.93 M → 13.01 M (−23.1 %) |

The handshake RC count rises because the byte buffer that replaced `StringBuilder` is a Pion
struct whose methods pay the same argument RC as everything else; the instructions per handshake
still fall (7–18 %), since the byte-by-byte copies are gone. RC share of the self samples for
`iroh_endpoint` (same method as above, base → new): multipath 552 / 2,045 (27.0 %) → 450 / 2,075
(21.7 %), single path 378 / 2,081 (18.2 %) → 670 / 2,088 (32.1 %); in the handshakes the X25519 /
Ed25519 / SHA-256 kernels take most of the samples and RC 1–8 %.

## QUIC v0.3.2

Run 2026-12-14 on an otherwise idle VM (Intel Xeon @ 2.20 GHz, 12 vCPUs, one-minute load
average 0.9–1.3), Pion `974cc451` `--release`, Rust (stable, `--release`, fat LTO,
`codegen-units = 1`) with noq-proto 1.7.0; `bench_compare.py` with 1 warmup and 9 strictly
interleaved rounds, stdout SHA-256 identical across the three implementations and all rounds
(`4948d6ad…` both bulk rows, `346feefa…` DATAGRAM, `70a320c5…` handshake). Same workloads as
v0.3.0 below; 0.3.1 and 0.3.2 built from their sources in the same run.

| Workload | Implementation | Median / min / p95 (ms) | Peak RSS (MiB) | vs noq-proto |
| --- | --- | ---: | ---: | ---: |
| 64 MiB stream, 1200 B payloads | `pion` 0.3.1 | 305.6 / 298.6 / 332.9 | 17.00 | 0.58× |
| 64 MiB stream, 1200 B payloads | `pion` 0.3.2 | 303.2 / 295.5 / 324.8 | 17.00 | 0.59× |
| 64 MiB stream, 1200 B payloads | `noq_proto` | 178.2 / 172.6 / 186.9 | 17.27 | 1.00× |
| 64 MiB stream, 1452 B payloads | `pion` 0.3.1 | 279.6 / 270.4 / 292.1 | 15.07 | 0.57× |
| 64 MiB stream, 1452 B payloads | `pion` 0.3.2 | 271.0 / 265.5 / 285.8 | 15.20 | 0.59× |
| 64 MiB stream, 1452 B payloads | `noq_proto` | 159.3 / 156.6 / 168.3 | 16.94 | 1.00× |
| 50,000 × 1000 B DATAGRAM echo | `pion` 0.3.1 | 387.2 / 385.8 / 390.7 | 3.25 | 0.62× |
| 50,000 × 1000 B DATAGRAM echo | `pion` 0.3.2 | 380.5 / 378.1 / 384.7 | 3.38 | 0.63× |
| 50,000 × 1000 B DATAGRAM echo | `noq_proto` | 239.9 / 239.2 / 243.5 | 4.12 | 1.00× |
| 1,000 handshakes + close | `pion` 0.3.1 | 775.7 / 770.8 / 781.3 | 3.00 | 0.62× |
| 1,000 handshakes + close | `pion` 0.3.2 | 785.3 / 782.0 / 792.5 | 2.88 | 0.61× |
| 1,000 handshakes + close | `noq_proto` | 481.5 / 477.2 / 488.6 | 4.25 | 1.00× |

These connections do not enable the multipath extensions, and 0.3.2 costs them nothing
measurable: −0.8 % to −3.1 % on the stream and DATAGRAM rows and +1.2 % on handshakes, all
within a few percent. Pion still trails noq-proto (0.59–0.63×). One profiling round (`pionc run
--profile=cpu,alloc,rc`, 16 MiB bulk) found no hotspot outside what the v0.3.0 notes describe:
the remaining allocations per packet are the send-buffer copy, the packet buffer and one copy per
received packet; with no candidate worth 5 % the speed work stopped there. Within multipath,
per-path timers are cached when a path is swapped out, PATH_ACK is written straight into the
packet buffer and a path with nothing due is not visited when sending.

## QUIC v0.3.0

Final run 2026-12-14 on an otherwise idle VM (Intel Xeon @ 2.00 GHz, 2 vCPUs, one-minute load
average 0.5), Pion `835e38ca` `--release`, Rust 1.100.0 with noq-proto 1.7.0 (`--release`, fat
LTO, `codegen-units = 1`, ring 0.17.14 via rustls 0.23.49); `bench_compare.py` with 1 warmup and
9 strictly interleaved rounds, stdout SHA-256 identical across implementations and rounds
(`4948d6ad…` for both bulk rows, `346feefa…` DATAGRAM, `70a320c5…` handshake).

The workloads run a Pion `QuicClient` + `QuicEndpoint` and two noq-proto `Endpoint`s over the
same lossless zero-latency in-memory link on a virtual clock (no sockets or kernel); each round
both sides ingest every arrived datagram and then send, CUBIC on both sides, X25519 and an
Ed25519 certificate chain verified against its CA, AES-128-GCM only, one NEW_TOKEN per
connection on both servers (noq additionally issues its default number of spare connection IDs,
the Pion endpoint one to this client). Stream bytes are checksummed every 64th byte by stream
offset in both programs.

| Workload | Implementation | Median / min / p95 (ms) | Peak RSS (MiB) | vs noq-proto |
| --- | --- | ---: | ---: | ---: |
| 64 MiB stream, 1200 B payloads | `pion` | 324.8 / 317.8 / 365.6 | 16.88 | 0.62× |
| 64 MiB stream, 1200 B payloads | `noq_proto` | 201.8 / 184.4 / 212.6 | 17.34 | 1.00× |
| 64 MiB stream, 1452 B payloads | `pion` | 293.7 / 290.2 / 309.5 | 15.07 | 0.59× |
| 64 MiB stream, 1452 B payloads | `noq_proto` | 174.3 / 165.0 / 183.1 | 16.82 | 1.00× |
| 50,000 × 1000 B DATAGRAM echo | `pion` | 423.1 / 404.8 / 751.9 | 3.12 | 0.65× |
| 50,000 × 1000 B DATAGRAM echo | `noq_proto` | 276.7 / 254.6 / 493.5 | 4.00 | 1.00× |
| 1,000 handshakes + close | `pion` | 905.6 / 900.8 / 1302.8 | 3.00 | 0.59× |
| 1,000 handshakes + close | `noq_proto` | 534.7 / 522.4 / 876.5 | 4.12 | 1.00× |

Pion trails noq-proto on all four workloads (0.59–0.65×) with lower peak RSS. Per-packet
profiles (`perf`, 256 MiB bulk and 200,000-datagram runs): AES-GCM and header protection take
about a quarter of the samples (Pion's packet protection alone matches Go's, row below); the rest
is the per-packet connection path, where `pion_rc_inc`/`pion_rc_dec` take about 15% and
allocation 5–7%. About 21 heap objects remain per data packet across both ends (STREAM chunk,
frame and Transmission objects, events, `SentPacket`, one copy per received packet), most of them
implied by the API (`Bytes` has no shared views) or by the compiler's reference counting of
object arguments and missing inlining; earlier optimization rounds took the same rows from
0.52–0.56× to here. The two bulk rows and the DATAGRAM row include SipHash-2-4 routing and the
CID ownership check added after the security review.

The packet-protection and varint rows below were measured with quic-go on the shared AMD Ryzen 7
PRO 8845HS host (load average 25–35, 5 interleaved rounds):

| Workload | Implementation | Median / min / p95 (ms) | ns/op | MB/s | Peak RSS (MiB) | vs quic-go |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 4,000,000 varints encode + decode | `pion` | 204.5 / 181.9 / 260.1 | 51.1 | — | 17.44 | 0.40× |
| 4,000,000 varints encode + decode | `quic_go` | 82.3 / 80.4 / 106.5 | 20.6 | — | 16.79 | 1.00× |
| 200,000 packets protect + unprotect | `pion` | 367.8 / 339.3 / 529.4 | 1,839.2 | 647.6 | 2.79 | 0.99× |
| 200,000 packets protect + unprotect | `quic_go` | 365.9 / 272.0 / 819.2 | 1,829.7 | 650.9 | 37.93 | 1.00× |

Packet protection now matches Go (0.99×, was 0.18× in v0.1.1): header protection reuses an
expanded AES key (`crypto_accel::AesBlockKey`) and packets are assembled and sealed in one
buffer. The varint code is unchanged since v0.1.1 (0.53× then; this run's 0.40× reflects the
heavier host load).

## QUIC v0.1.1

Both versions were rebuilt and measured on the same Linux x86-64 host (AMD
Ryzen 7 PRO 8845HS, 16 logical CPUs, AES-NI and PCLMULQDQ) with Pion
`89eaafa8` in release mode and Go 1.24.4. Each run of
`sh packages/quic/bench/run_bench.sh` used one warmup and five interleaved
rounds per implementation, with peak RSS measured by the runner’s private
`wait4` helper.
The host's one-minute load average ranged from 4.59 to 8.02. The Go reference
uses quic-go v0.54.1 for varints and the standard library for packet protection.

### QUIC varint encode + decode (4,000,000 values)

| Run | Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speed vs Go |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| v0.1.0 | Pion | 129.549 | 128.875 | 132.607 | 32.39 | 32.51 MiB | 0.61× |
| v0.1.0 | Go | 78.810 | 70.768 | 88.431 | 19.70 | 16.79 MiB | 1.00× |
| v0.1.1 | Pion | 135.726 | 132.054 | 144.451 | 33.93 | 32.53 MiB | 0.53× |
| v0.1.1 | Go | 71.390 | 69.134 | 75.106 | 17.85 | 16.67 MiB | 1.00× |

Identical stdout SHA-256 across both versions, both implementations and every
round: `1e6a535c2e932bd88b4628b6b5dcd4be535b3a191a1f83f2a1f931662514127b`.

Pion median time increased by 6.177 ms (+4.8%) and peak RSS by 0.02 MiB
(+0.06%). The varint implementation is unchanged. The Go reference's median
also differed between the two runs (−7.420 ms, −9.4%).

### QUIC packet protection (200,000 packets, 1,191 bytes each)

| Run | Implementation | Median (ms) | Min (ms) | P95 (ms) | MB/s | ns/op | Peak RSS | Speed vs Go |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| v0.1.0 | Pion | 8050.432 | 7864.021 | 8464.682 | 29.59 | 40252.16 | 2.06 MiB | 0.03× |
| v0.1.0 | Go | 235.332 | 199.744 | 279.395 | 1012.19 | 1176.66 | 18.05 MiB | 1.00× |
| v0.1.1 | Pion | 1301.034 | 1258.299 | 1382.890 | 183.09 | 6505.17 | 2.15 MiB | 0.18× |
| v0.1.1 | Go | 233.740 | 213.057 | 255.869 | 1019.08 | 1168.70 | 14.94 MiB | 1.00× |

Identical stdout SHA-256 across both versions, both implementations and every
round: `0b1d9d2dbc9ec07acd832a85191acf4ead914a5d56e321d9f4cc9198d1179b61`.

Packet throughput increased by 153.50 MB/s (+519%, 6.19×) from the same-host
v0.1.0 rerun. The original v0.1.0 report measured 27.84 MB/s (0.03× Go).
Peak RSS rose by 0.09 MiB (+4.4%) in the same-host rerun. Pion now reaches
0.18× Go's packet throughput with 2.15 MiB peak RSS against Go's 14.94 MiB.
The packet workload includes AES header protection in addition to the
accelerated AES-GCM seal and open.

## Huffman v0.1.0

`packages/huffman` 将 RFC 7541 静态 Huffman 编解码提取为 `< 250` 行纯函数 `#verify` 共用核（零 `externals`），由 `http2` 与 `http3` 共用。以下在 `Linux x86_64` 上以共享 `huffman` 重测 `packages/http2` HPACK 100k blocks 基准（`--warmup 1 --rounds 5`，strictly interleaved，stdout SHA-256 逐字节一致）：

### HPACK Header Stream Decode (100k blocks)

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `66 B` (`sha256:1612b3b496634b49...`) | Input: `3445400 B` | Ops: `100000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_h2_0.4.20) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 79.173 | 77.778 | 82.101 | 43.52 | 791.73 | 2.03 MiB | 1.55x |
| `go_x_net_v0.62` | 205.806 | 183.367 | 256.507 | 16.74 | 2058.06 | 16.31 MiB | 0.60x |
| `rust_h2_0.4.20` | 122.941 | 117.638 | 172.328 | 28.02 | 1229.41 | 2.15 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `1612b3b496634b49335a3f0368965080d2bd520bc4b686084ac5736acfaf2294`._

### HPACK Batch Header Encode (100k blocks)

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `73 B` (`sha256:d966eddf243ed850...`) | Input: `28562500 B` | Ops: `100000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs rust_h2_0.4.20) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 48.560 | 43.885 | 54.464 | 588.20 | 485.60 | 3.22 MiB | 1.22x |
| `go_x_net_v0.62` | 90.300 | 72.282 | 93.742 | 316.31 | 903.00 | 13.42 MiB | 0.65x |
| `rust_h2_0.4.20` | 59.053 | 52.846 | 62.290 | 483.67 | 590.54 | 5.22 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `d966eddf243ed850ad2685fd406e46937173b02817e5dd9293ddbced9d986693`._

## HTTP/3 v0.1.0

在 `Linux x86_64` 上执行 `sh packages/http3/bench/run_bench.sh`（`ROUNDS=40000`，`--warmup 1 --rounds 5`，与 Go `quic-go/http3` + `qpack` 双向交叉编码校验 `cmp` 一致，语料 SHA-256 `660b174696a9535be9721355af85af397b0963e64855c54dbd0366be0ba321dd`）：

### http3 QPACK, Frame, Capsule & Datagram roundtrips

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `20 B` (`sha256:ff690b5453c579ab...`) | Input: `25640000 B` | Ops: `280000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs go) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 261.793 | 245.070 | 322.024 | 97.94 | 934.97 | 2.01 MiB | 0.62x |
| `go` | 161.237 | 147.427 | 197.732 | 159.02 | 575.85 | 69.12 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `ff690b5453c579ab7dde093116dee9032456c862786a0edeec0e358abc66ade1`._

`pion` 吞吐约为 Go 参考实现的 `0.62×`（97.94 vs 159.02 MB/s，中位耗时 261.793 vs 161.237 ms），但峰值内存仅 `2.01 MiB`（vs Go `69.12 MiB`）。

## ML-KEM shared core and 1024

Native Linux x86_64, Go 1.24.4. The 768 build before and after sharing the core
uses the same inputs and benchmark loop. Each round generates an encapsulation key
and decapsulates a fixed-pattern ciphertext through the implicit-rejection path.

### ML-KEM-768 KeyGen and Decaps

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `10 B` (`sha256:98e889f791c90f07...`) | Ops: `1000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs go) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion-before` | 274.885 | 220.529 | 330.238 | 274884.61 | 1.94 MiB | 0.65x |
| `pion` | 221.189 | 204.401 | 297.771 | 221189.32 | 1.89 MiB | 0.81x |
| `go` | 179.115 | 153.861 | 209.892 | 179114.73 | 8.03 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `98e889f791c90f072f490905f2fb762aecdd2733072611978d5459704c4927a2`._

### ML-KEM-1024 KeyGen and Decaps

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `11 B` (`sha256:035ac5287f2b29a4...`) | Ops: `1000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs go) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 429.018 | 357.028 | 491.588 | 429018.42 | 2.00 MiB | 0.73x |
| `go` | 313.977 | 271.500 | 326.293 | 313976.87 | 8.12 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `035ac5287f2b29a4f2adc7ab8f0e6dd23f84bc288cf5d6f04266d65707114437`._

## Folio W1 (pure-vector pages) vs hayro 0.9.0

First measurements, not yet a gate result: one run of 1 warm-up + 5 rounds on a shared Linux x86-64 host
(AMD Ryzen 7 PRO 8845HS, load average falling from 10 to 4.5 during the run), each sample one process pinned with
`taskset` to one core, engines rotated every round, no A/A noise floor yet. Driver:
`packages/folio/cli/bench/bench_w1.py`, which rejects a run unless its output is exactly the expected page line
(W0 `expected.py`) with its engine's golden RGBA SHA-256 and every timing iteration present once. Rust: the
product worker (`packages/folio/bench/rust-oracle`, Rust 1.95.0, wasm `+simd128` + `wasm-opt -Oz`, native
`opt-level = "z"` and `opt-level = 3`). Folio: `packages/folio/cli` built with pionc 2a516be `--release`. Node
24.22.1. Correctness: all samples accepted (Folio native and wasm32 both equal the wasm32 golden). Pages:
`vector_paths`, `path_rendering_16`, `integration_coat_of_arms`, `page_rotation_90`, `cropbox_rotate_2page` page 1,
each at long edge 256 / 1024 / 4096 px (15 scenarios).

The frame step is building the worker's frame (header + RGBA pixels) and copying it. For Rust the copy is the host
copying the frame out of the worker, as the product does (in JavaScript, out of linear memory, for wasm). Folio has
no worker ABI yet, so its copy is a proxy: a copy of the frame inside the program (inside wasm for the wasm
build), and Folio's times are sums of its own phases with that proxy. A real host-side copy of the first frame is
left to the worker ABI slice. Sum over the 15 scenarios of the medians (ms):

- **cold end-to-end**: wasm compile + instantiate (wasm only) + copy the file in + open + first frame;
- **first frame**: the first frame step in the process;
- **steady frame**: median of frame steps 2–10 in the same process.

| Engine | Cold end-to-end | First frame | Steady frame |
| --- | ---: | ---: | ---: |
| Rust wasm32 (product) | 1981.8 | 1723.3 | 473.8 |
| Folio wasm32 | 1737.5 (0.88x) | 1658.3 (0.96x) | 668.2 (1.41x) |
| Rust native `opt-level = "z"` | 662.6 | 660.7 | 557.2 |
| Rust native `opt-level = 3` | 407.5 | 406.3 | 364.8 |
| Folio native | 1028.5 (1.55x oz, 2.52x o3) | 1027.6 (1.56x oz, 2.53x o3) | 929.2 (1.67x oz, 2.55x o3) |

Per scenario (Folio / Rust, below 1 is faster): wasm32 cold end-to-end 0.29x–1.20x (faster in 13 of 15), first
frame 0.30x–1.23x (12 of 15), steady frame 0.55x–2.43x (7 of 15; worst `integration_coat_of_arms` at 1024 px).
Native vs `opt-level = 3`: cold 1.16x–5.53x, steady 1.55x–10.8x (worst `vector_paths` at 1024 px); vs
`opt-level = "z"` Folio is slower in every scenario except one cold run (0.91x).

Wasm32 size (bytes; Rust includes fonts, CMaps and image codecs that Folio W1 does not have yet, so this is not a
same-capability comparison):

| Artifact | Raw | gzip -9 | Brotli q11 |
| --- | ---: | ---: | ---: |
| Rust `pdf-worker.wasm` | 3,115,887 | 1,505,078 | 1,247,334 |
| Folio `folio-cli.wasm` | 268,774 | 101,868 | 82,992 |
| `pion_wasm_rt_web.mjs` (needed by Folio) | 56,694 | 14,310 | 12,818 |

Wasm32 start-up (median): compile 13.2 ms (Rust) vs 2.0 ms (Folio), instantiate 0.8 ms vs 1.3 ms, open 2.2 ms vs
1.5 ms. Linear memory high-water mark: at most 1,902 (Rust) vs 3,493 (Folio) pages; Folio uses more pages in 11
of 15 scenarios (all 1024 and 4096 px renders, and `integration_coat_of_arms` at 256 px) and fewer in the other 4.

Peak RSS (GNU `time`, one run without timing): wasm32 under Node at most 266.2 MB (Rust) vs 255.8 MB (Folio), Folio
lower in all 15 scenarios; native at most 118.1 MB (Rust `opt-level = 3`) vs 180.9 MB (Folio), Folio higher in 9
of 15 (the 1024 and 4096 px renders except `cropbox_rotate_2page` at 1024 px).

## HPKE v0.1.0

Measured on macOS arm64 (Apple M4, shared host) with `pionc 0.1.0 (arm64_apple, abi pionc-v0.41)` `--release` and `go1.27.4` via `sh packages/hpke/bench/run_bench.sh` (`--warmup 1 --rounds 5`, strictly interleaved, identical stdout SHA-256). Both programs run sender and recipient in one process with DHKEM(X25519, HKDF-SHA256), HKDF-SHA256 and AES-128-GCM.

| Workload | Pion median / min / p95 | Go `crypto/hpke` median / min / p95 | Per operation, Pion and Go | Peak RSS, Pion and Go | Pion vs Go |
| --- | ---: | ---: | ---: | ---: | ---: |
| 300 sender and recipient setups, one 512-byte message and two exports each | 104.3 / 102.5 / 105.6 ms | 29.8 / 29.2 / 30.2 ms | 347.7 µs and 99.3 µs | 2.00 and 9.58 MiB | 0.29x |
| 2,048 messages of 16 KiB sealed and opened | 639.0 / 627.6 / 661.9 ms (52.5 MB/s) | 29.7 / 26.7 / 34.1 ms (1,129.8 MB/s) | 312.0 µs and 14.5 µs | 2.09 and 11.86 MiB | 0.05x |

Pion is slower on both. The setup time is X25519 in portable Pion, and the message path is the software AES-GCM of `crypto`, while Go uses assembly and the CPU's AES instructions. ECH seals one or two short messages per connection, so the setup row is the relevant one there.

## PNG v0.1.0

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41)` `--release` and Go stdlib `image/png` via `sh packages/png/bench/run_bench.sh` (`--warmup 1 --rounds 5`, strictly interleaved, identical stdout SHA-256).

| Workload | Pion median / min / p95 | Go `image/png` median / min / p95 | Throughput, Pion and Go | Peak RSS, Pion and Go | Pion vs Go |
| --- | ---: | ---: | ---: | ---: | ---: |
| Decode 512×512 RGBA8888 × 50 (52.43 MB) | 349.7 / 302.0 / 467.2 ms | 643.2 / 519.2 / 687.1 ms | 149.91 and 81.51 MB/s | 4.86 and 9.91 MiB | **1.84x** |
| Decode 512×512 Indexed 8-bit × 50 (52.43 MB) | 169.9 / 156.7 / 235.2 ms | 241.2 / 117.6 / 291.7 ms | 308.62 and 217.36 MB/s | 4.21 and 8.34 MiB | **1.42x** |
| Decode 512×512 16-bit RGBA64 × 30 (31.46 MB) | 582.0 / 472.5 / 612.1 ms | 1449.9 / 1328.8 / 1595.9 ms | 54.05 and 21.70 MB/s | 5.30 and 14.67 MiB | **2.49x** |
| Decode 512×512 Adam7 Interlaced × 30 (31.46 MB) | 426.5 / 372.7 / 513.0 ms | 746.8 / 703.8 / 986.5 ms | 73.75 and 42.12 MB/s | 5.93 and 11.42 MiB | **1.75x** |
| Decode 512×512 Grayscale 8-bit × 50 (52.43 MB) | 352.8 / 249.3 / 785.2 ms | 553.7 / 474.7 / 925.9 ms | 148.61 and 94.69 MB/s | 4.18 and 11.19 MiB | **1.57x** |
| Encode 512×512 RGBA8888 × 10 (10.49 MB) | 685.0 / 339.2 / 712.5 ms | 482.8 / 412.5 / 659.2 ms | 15.31 and 21.72 MB/s | 5.67 and 8.22 MiB | 0.70x |

Encoded PNG size (`512×512` RGBA8888): Pion `19,963 B` (`19.5 KiB`) vs Go `image/png` `15,463 B` (`15.1 KiB`, `+29.1%`). Pion leads all 5 decode workloads (`1.42x–2.49x`) with ~2× lower RSS, and trails Go on RGBA8 encode speed (`0.70x`) and compressed size.

## ThumbHash v0.1.0

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41)` `--release` and Node.js `evanw/thumbhash` reference via `sh packages/thumbhash/bench/run_bench.sh` (`--warmup 1 --rounds 5`, strictly interleaved, non-canceling streaming FNV-1a digest and identical stdout SHA-256).

| Workload | Pion median / min / p95 | Node.js `evanw/thumbhash` median / min / p95 | Per operation, Pion and Node | Peak RSS, Pion and Node | Pion vs Node |
| --- | ---: | ---: | ---: | ---: | ---: |
| Encode 32×24 RGBA × 500 | 36.8 / 32.3 / 37.9 ms | 242.7 / 217.2 / 273.4 ms | 73.6 µs and 485.3 µs | 1.76 and 65.96 MiB | **6.60x** |
| Decode → 32×24 RGBA × 1,000 | 85.2 / 69.1 / 93.1 ms | 654.7 / 546.2 / 729.6 ms | 85.2 µs and 654.7 µs | 1.64 and 59.26 MiB | **7.69x** |
## TUI / Terminal Core (`unicode_width`, `vt100`, `cellbuf` v0.1.0)

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41)` `--release` and `rustc` `--release` (`opt-level = 3`, `lto = true`) via `scripts/bench_compare.py` (`--warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 verified byte-for-byte identical across all implementations and rounds).

| Package / Workload | Baseline | Pion median (ms) | Baseline median (ms) | Throughput (Pion vs Baseline) | Peak RSS (Pion vs Baseline) | Speedup | Stdout SHA-256 |
| --- | --- | ---: | ---: | --- | --- | ---: | --- |
| `unicode_width`: `str_width` + `str_width_cjk` (75.8 MB ASCII + CJK + Emoji/ZWJ/VS16/VS15/Keycap) | Rust `unicode-width =0.2.3` | 336.17 | 146.74 | 225.60 vs 516.84 MB/s | 2.46 vs 2.23 MiB | 0.44x | `52de1db3b83b11fa…` |
| `vt100`: 24×80 ANSI/SGR/CUP/CJK stream (441.6 KB, x20) | Rust `vt100 =0.15.2` | 56.71 | 13.99 | 7.79 vs 31.56 MB/s | 2.15 vs 2.02 MiB | 0.25x | `afbf829964145f46…` |
| `cellbuf`: 120×40 double-buffered ANSI diff (500 incremental frames) | Rust `--release` reference double-buffered ANSI diff renderer (same algorithm + `unicode-width 0.2.3`) | 100.25 | 37.59 | 23.99 vs 63.98 M cells/s | 2.37 vs 2.46 MiB | 0.37x | `2524f928107a698c…` |

## ECO-C2: `rtree` / `frac_index` / `rough` / `lww` v0.1.0

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41)` `--release` vs Node.js `v24.22.1` (`--warmup 1 --rounds 5`, strictly interleaved, identical stdout SHA-256 across all rounds and implementations). `rtree` and `frac_index` are measured against real upstream npm packages (`rbush@4.0.1` and `fractional-indexing@4.0.0`); `rough` and `lww` are measured against same-algorithm JS port baselines (`bench/ref.mjs`, not upstream `rough.js`).

| Package | Workload | Pion Median (Min / P95) | Reference Median | Pion ns/op | Peak RSS (Pion / Ref) | Speedup |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| `rtree` | STR `bulk_load(10k)` + 2,000 sorted `query_rect` | **26.563 ms** (24.534 / 35.139) | 77.160 ms (npm `rbush@4.0.1`) | 2,213.60 | **6.54 MiB** / 64.29 MiB | **2.90x** |
| `frac_index` | 50,000 Base-62 keys (after / before / bisection) | **10.886 ms** (7.711 / 37.496) | 85.526 ms (npm `fractional-indexing@4.0.0`) | 217.72 | **2.28 MiB** / 69.01 MiB | **7.86x** |
| `rough` | 3,000 shapes (1k CrossHatch rect + 1k Hachure ellipse + 1k curved arrow) | **10.258 ms** (9.366 / 15.430) | 108.374 ms (`node_ref` 同算法 JS 移植基线) | 3,419.45 | **1.96 MiB** / 65.37 MiB | **10.56x** |
| `lww` | 10k `LwwMap` merge + 100k authority `merge_bytes` checks | **14.547 ms** (13.945 / 16.811) | 77.204 ms (`node_ref` 同算法 JS 移植基线) | 132.25 | **5.77 MiB** / 67.75 MiB | **5.31x** |
## geodata v0.1.0

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41)` `--release` and `go1.24.4` via `sh packages/geodata/bench/run_bench.sh` (`--warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 `8fa960ac7447282588cd6c0e1cc4b3ba2b9e27cde265bc4351dd2cb19f005e4d` verified identical). Both implementations read the same deterministic 244,856-byte (239.1 KiB) `.tgeo` v2 pack (8 GeoIP countries × 512 disjoint IPv4 intervals = 4,096 intervals; 8 GeoSite categories × 512 entries = 4,096 entries) and execute the same combined workload (`400,065` ops): 25× pack open/validation (snapshot copy, bounds, UTF-8, sortedness, and SHA3-384 digest) + 400,000 `lookup_v4` binary-search queries + 40× attribute-filtered GeoSite extractions (`cat3@cn` and `cat7@!cn`).

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs Go) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` (`--release`) | 129.639 | 117.490 | 164.168 | 324.04 | 3.25 MiB | 0.60× |
| `go` (`go1.24.4`, `crypto/sha3`) | 77.543 | 68.430 | 86.812 | 193.83 | 6.91 MiB | 1.00× (baseline) |

Note: both programs run the full open + lookup + extract sequence end-to-end without per-phase split timing; Pion uses 2.13× less peak RSS (3.25 MiB vs 6.91 MiB) and runs at 0.60× of Go on total wall time.

## geodata v0.2.0

Measured on `Linux x86_64` (`AMD Ryzen 7 PRO 8845HS`) with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.42, self-hosted)` (`AFK-surf/pion@835e38ca`, `--release`) and `go1.24.4` (`crypto/sha3`) via `sh packages/geodata/bench/run_bench.sh` (`--warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 verified byte-for-byte identical across every workload and round).

Inputs generated deterministically by `packages/geodata/bench/gen_pack.py`:
- **`pack.tgeo` (`316,601 B` / `309.2 KiB`)**: `.tgeo` v2 pack with 10 sorted GeoIP buckets — 8 ISO alpha-2 countries (`AU`, `CN`, `DE`, `GB`, `JP`, `KR`, `SG`, `US`, each 512 disjoint IPv4 intervals + 256 disjoint IPv6 intervals) plus 2 non-alpha-2 buckets (`CLOUDFLARE` overlapping `US`, and `PRIVATE`), and 8 GeoSite categories × 512 entries = 4,096 entries.
- **`pack.tasn` (`295,012 B` / `288.1 KiB`)**: `.tasn` v1 pack with 16,384 IPv4 transitions (8,192 assigned `/17` blocks alternating with 8,192 unassigned holes across `0x01000000..0x21000000`) and 8,192 IPv6 transitions (4,096 assigned blocks alternating with 4,096 unassigned holes across `hi` in `0x2001000000000000..0x2001000000004000`).

Sampling distributions:
- `combined`: 25× `GeoPack::open` + 400,000 `lookup_v4` (Knuth hash across 8 alpha-2 `/8` blocks) + 40× `extract_geosite_spec` (`cat3@cn`, `cat7@!cn`).
- `reverse_lookup_v4(alpha2_only=true)`: 200,000 queries — 80% Knuth-hashed across the 8 alpha-2 `/8` blocks (~20% overall hit rate across all 8 alpha-2 countries, skipping `CLOUDFLARE`/`PRIVATE`) + 20% in `PRIVATE`/unallocated space (guaranteed miss).
- `reverse_lookup_v6(alpha2_only=true)`: 200,000 queries — 80% Knuth-hashed across the 8 alpha-2 IPv6 prefixes (~40% overall hit rate, skipping `CLOUDFLARE`/`PRIVATE`) + 20% in `fc00::`/`fe80::` (guaranteed miss).
- `AsnPack::lookup_v4` / `lookup_v6`: 500,000 queries each — uniform Knuth hash across the full assigned+hole address span (50% hit / 50% miss).

| Workload | Pion Median (Min / P95) | Go Median (Min / P95) | Pion ns/op | Go ns/op | Peak RSS (Pion / Go) | Speedup (vs Go) | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `combined` (`400,065` ops) | 150.251 ms (135.330 / 183.999) | 108.976 ms (101.553 / 115.706) | 375.57 | 272.40 | **4.74 MiB** / 9.91 MiB | 0.73× | `8fa960ac74472825…` |
| `GeoPack::open_geoip_borrowed(verify_digest=true)` × 100 | 198.065 ms (182.446 / 234.835) | 137.127 ms (118.212 / 156.024) | 1,980,646.49 | 1,371,274.30 | **2.12 MiB** / 3.85 MiB | 0.69× | `9f231fa535dc1d5e…` |
| `GeoPack::open_geoip_borrowed(verify_digest=false)` × 500 | 39.962 ms (39.745 / 43.258) | 18.283 ms (18.041 / 26.902) | 79,924.70 | 36,565.42 | **2.03 MiB** / 3.68 MiB | 0.46× | `5ce64b1c31c46f0f…` |
| `GeoPack::reverse_lookup_v4(alpha2_only=true)` × 200k | 54.116 ms (44.264 / 88.277) | 36.687 ms (32.063 / 39.414) | 270.58 | 183.43 | **2.12 MiB** / 2.46 MiB | 0.68× | `07ea3112bcd6c988…` |
| `GeoPack::reverse_lookup_v6(alpha2_only=true)` × 200k | 100.073 ms (91.460 / 157.697) | 39.083 ms (37.835 / 44.809) | 500.37 | 195.41 | 3.87 MiB / 3.68 MiB | 0.39× | `e2cbd556d2268871…` |
| `AsnPack::open_borrowed(verify_digest=true)` × 100 | 211.412 ms (194.659 / 229.967) | 137.233 ms (124.610 / 155.871) | 2,114,119.44 | 1,372,333.09 | **2.04 MiB** / 3.68 MiB | 0.65× | `43b416486bf96110…` |
| `AsnPack::open_borrowed(verify_digest=false)` × 500 | 62.184 ms (55.202 / 81.137) | 32.925 ms (27.220 / 37.397) | 124,368.50 | 65,850.19 | **2.03 MiB** / 3.68 MiB | 0.53× | `f8e03264ae7b2918…` |
| `AsnPack::lookup_v4` × 500k | 65.770 ms (64.448 / 78.476) | 52.116 ms (50.887 / 66.057) | 131.54 | 104.23 | **2.04 MiB** / 5.77 MiB | 0.79× | `d5d46d75200ea109…` |
| `AsnPack::lookup_v6` × 500k | 119.724 ms (112.052 / 128.696) | 66.579 ms (57.386 / 72.049) | 239.45 | 133.16 | **2.03 MiB** / 3.68 MiB | 0.56× | `f079ab5a43c9ef5c…` |

Notes: skipping SHA3-384 (`verify_digest=false`) speeds up `GeoPack::open_geoip_borrowed` by **24.8×** (1.98 ms → 79.9 µs/open) and `AsnPack::open_borrowed` by **17.0×** (2.11 ms → 124.4 µs/open). Pion stays at ~2.0–2.1 MiB peak RSS across single-pack workloads (1.8×–2.8× lower than Go), while IPv6 128-bit comparison loops currently trail Go (`0.39×`–`0.56×`).

Reference production-scale pack measurements (same host): `.tgeo` (16.66 MB) `open_geoip_borrowed` `74.6 ms → 5.1 ms` (`verify_digest=true → false`); `.tasn` (7.29 MiB) `open_borrowed` `31.3 ms → 1.8 ms` (`verify_digest=true → false`), `RssAnon +20–44 KB`.


## `wasm_vm` v0.1.0

Measured on Linux `x86_64` (`Intel Xeon Platinum 8581C`, shared host) with `pionc 0.1.0` (`AFK-surf/pion@ce0d4edd`, `#483` PIR leaf-inlining fix, `--release`) vs Rust `wasmi 0.45.0` (`--release`, `lto = "fat"`, `codegen-units = 1`, `rustc 1.96.0`) via `scripts/bench_compare.py` (`--warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 `043eebc0e985834fbda29b41fe2f315b8731028e5f9f42372f69aa3c6553311d` byte-for-byte identical) and `packages/wasm_vm/bench/compare.py` (5 interleaved rounds, all 7 FNV-1a checksums identical).

> Baseline comparison (`pionc 7a164387` -> `ce0d4edd`, `AFK-surf/pion#483`): Before `#483`, `ld`/`st` in `packages/wasm_vm/src/exec.pion` were not inlined into `run`, yielding whole-suite `0.51x` (fuel on, 4438.740 vs 2251.958 ms) / `0.42x` (fuel off, 3518.402 vs 1461.006 ms) and 6-workload geomean `0.45x` / `0.46x` vs `wasmi`. With `ce0d4edd`, relative 6-workload geomean jumps ~2.0× to `0.91x` (fuel on) / `0.85x` (fuel off): `fib_rec` (**1.31x** / **1.01x**), `sha256_64kb` (**1.02x** / 0.95x), and `warm_instantiate` (**1.08x** / **1.01x**) match or beat `wasmi`, `cold_instantiate` is near parity (0.98x / 0.98x), while `sieve_100k` (0.72x / 0.73x), `json_filter_1k` (0.75x / 0.68x), and `sched_score_100` (0.79x / 0.82x) still trail `wasmi`.

> Headline metric: the 6-workload geomean **0.91x / 0.85x** (fuel on / off) and whole suite 0.82x / 0.80x. Single workloads are noisy on this shared host and are not headline numbers, `fib_rec` (1.31x fuel on vs 1.01x fuel off) least of all. The `7a164387` column above was measured in an earlier session than the `ce0d4edd` numbers, so the ~2.0x (fuel on) / ~1.85x (fuel off) geomean gains it implies are cross-session ratios; an independent re-run of both compilers in one session measured a 1.98–1.99x speedup of `wasm_vm` itself from `7a164387` to `ce0d4edd`.

| Mode / Workload | `wasm_vm` (Pion `ce0d4edd`) | `wasmi 0.45` (Rust) | Speedup (vs `wasmi`) | Prev `7a164387` (vs `wasmi`) | Pion Peak RSS | `wasmi` Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Whole suite (`bench_compare.py`, fuel on) | 852.966 ms | 700.557 ms | 0.82x | 0.51x | **4.86 MiB** | 9.06 MiB |
| Whole suite (`bench_compare.py`, fuel off) | 822.622 ms | 658.827 ms | 0.80x | 0.42x | **4.94 MiB** | 8.66 MiB |
| `fib_rec` (fuel on / off) | **43.600 / 45.431 ms** | 57.236 / 45.693 ms | **1.31x / 1.01x** | 0.61x / 0.63x | — | — |
| `sieve_100k` (fuel on / off) | 6.456 / 6.089 ms | 4.659 / 4.428 ms | 0.72x / 0.73x | 0.29x / 0.32x | — | — |
| `sha256_64kb` (fuel on / off) | **14.979** / 15.629 ms | 15.253 / 14.913 ms | **1.02x** / 0.95x | 0.36x / 0.32x | — | — |
| `json_filter_1k` (fuel on / off) | 18.920 / 20.557 ms | 14.241 / 14.062 ms | 0.75x / 0.68x | 0.39x / 0.41x | — | — |
| `sched_score_100` (fuel on / off) | 1.351 / 1.365 ms | 1.061 / 1.123 ms | 0.79x / 0.82x | 0.31x / 0.36x | — | — |
| `cold_instantiate` (fuel on / off) | 0.762 / 0.767 ms | 0.750 / 0.749 ms | 0.98x / 0.98x | 1.09x / 0.95x | — | — |
| `warm_instantiate` (fuel on / off) | **0.032 / 0.033 ms** | 0.035 / 0.034 ms | **1.08x / 1.01x** | 0.98x / 0.96x | — | — |
| **6-workload geomean (fuel on / off)** | — | — | **0.91x / 0.85x** | 0.45x / 0.46x | — | — |
## `argon2` / `totp` / `psl` v0.1.0 + `crypto` AES-CBC v0.7.0（Linux x86_64，同机头对头基准）

测试环境：`Linux x86_64`、`pionc`（`AFK-surf/pion@7a164387`、`--release`）、`go1.24.4 linux/amd64`（`golang.org/x/crypto v0.26.0`、`golang.org/x/net v0.28.0`），均经 `scripts/bench_compare.py --warmup 1 --rounds 5` 严格交替采样且 stdout SHA-256 逐字节一致。

注：`argon2` Pion 路径单线程顺序填满各 lane，Go `x/crypto/argon2` 按 lane 派发 goroutine 并使用 amd64 汇编——在多核空闲主机（如 macOS arm64 18 核）上 `p=4` 落后于 Go 并行实现（约 ~0.26×），下表 `p=4` 的 1.33× 仅限高并发受限共享核 Linux 容器场景；`crypto` AES-256-CBC Pion 路径为纯标量位切片常量时间实现（加密串行 1 块、解密并行 4 块），Go `crypto/aes` 使用 AES-NI 硬件指令。

| Package | Workload | Pion Median | Reference Median | Speedup (vs Ref) | Pion Peak RSS | Ref Peak RSS | Stdout SHA-256 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| `argon2` | Argon2id 4×（`m=16384 KiB, t=2, p=1, out=32B`） | **310.446 ms** | 342.533 ms (`go_xcrypto` `v0.26.0` amd64 ASM) | **1.10x** | **17.83 MiB** | 34.82 MiB | `2b811454b1471533...` |
| `argon2` | Argon2id 4×（`m=16384 KiB, t=2, p=4, out=32B`） | **405.034 ms** | 540.489 ms (`go_xcrypto` `v0.26.0` amd64 ASM + goroutines) | **1.33x** | **17.84 MiB** | 50.86 MiB | `b106f9931abca643...` |
| `totp` | RFC 6238 TOTP-SHA256 8-digit × 20,000 | 398.042 ms | **195.326 ms** (`go_stdlib` `crypto/hmac` + SHA-256) | 0.49x | **2.00 MiB** | 7.08 MiB | `e8724a6168cc7f37...` |
| `psl` | `registrable_domain` × 20,000（O(log N) 只读表） | **18.192 ms** | 35.093 ms (`go_xnet` `publicsuffix` `v0.28.0`) | **1.93x** | **1.96 MiB** | 4.69 MiB | `276310b4bac4c53e...` |
| `crypto` | AES-256-CBC + PKCS#7 加密（200 × 4 KiB = 800 KiB） | 112.858 ms (7.26 MB/s) | **27.155 ms** (30.17 MB/s, `go_stdlib` AES-NI) | 0.24x | **2.10 MiB** | 4.96 MiB | `8193e513c15c6a14...` |
| `crypto` | AES-256-CBC + PKCS#7 解密（200 × 4 KiB = 800 KiB） | 54.961 ms (14.91 MB/s) | **20.018 ms** (40.92 MB/s, `go_stdlib` AES-NI) | 0.36x | **2.10 MiB** | 4.09 MiB | `751820286608791a...` |
## ECO-C1: `dmath` + `ordered_collections` + `utf16` + `path` (`v0.1.0`)

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41, self-hosted)` (`--release`, `AFK-surf/pion@7a164387`), `cc -O2` (`glibc libm`), Node.js `v24.22.1`, and Python 3 via `scripts/bench_compare.py` (`--warmup 1 --rounds 5`, strictly interleaved, lightweight 32-bit unsigned checksums with zero JS `BigInt`, mandatory stdout SHA-256 verification).

| Package | Workload | Input / Ops | Pion Median | Reference Median | Speedup (vs Ref) | Pion Peak RSS | Ref Peak RSS | Verified SHA-256 |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| `dmath` | `parse_double` (exact IEEE-754) | 50,000 ops | 1065.913 ms | 44.357 ms (`c_strtod` `-O2`) | 0.04x | 1.74 MiB | 1.64 MiB | `fcc45fbf40a1e295` |
| `dmath` | Transcendental `sin`/`cos`/`exp`/`ln`/`pow` | 5,000,000 ops | 507.030 ms (101.41 ns/op) | 189.944 ms (`c_libm` `-O2 -lm`, 37.99 ns/op) | 0.37x | 1.70 MiB | 1.98 MiB | `13eae843a7f6543c` |
| `ordered_collections` | `OrderedMap` 100k ins/get + 25k upd/del + 10k ins + iter | 260,000 ops | **320.557 ms** | 1220.883 ms (`node_map`) / 673.992 ms (`python_dict`) | **3.81x** vs Node / **2.10x** vs Python | **12.66 MiB** | 81.95 MiB / 23.87 MiB | `7672f8f6c80e2db4` |
| `utf16` | UTF-16 code-unit decode + UTF-8/UTF-16 offset map | 5,824,000 B | **664.831 ms** (8.76 MB/s) | 2178.259 ms (`node_utf16`, 2.67 MB/s) | **3.28x** | **1.74 MiB** | 58.12 MiB | `05b2a7e27557b81a` |
| `path` | Mixed POSIX + Windows path ops (`join`/`normalize`/`resolve`/`relative`/`dirname`/`basename`/`extname`/`parse`/`format`) | 960,000 ops | **1592.227 ms** (1658.57 ns/op) | 2688.426 ms (`node:path`, 2800.44 ns/op) | **1.69x** | **1.64 MiB** | 64.03 MiB | `cc3aa20cd291114b` |

Notes: `dmath::parse_double` (`0.04x`) trails glibc `strtod` due to its pure-Pion big-integer fallback path, and `dmath` transcendental math (`0.37x` vs C `libm -O2`) trades throughput for cross-platform bit-exact Native/Wasm32 determinism.

## flate v0.1.6 + updater v0.3.6

Linux x86-64, 2 vCPUs, Intel Xeon 2.00 GHz, Pion `974cc451`, Node.js 22.23.5.
A is `920e1459` with the same benchmark driver as B. B uses the bounded raw
DEFLATE API and the new replay loops. Each comparison used
`scripts/bench_compare.py`, one warmup per binary, nine rounds alternating
AB/BA, and exact stdout SHA-256 agreement across all runs. Times include
startup, input construction and verification. MB/s counts reconstructed
bytes in decimal MB. RSS is the largest sample in decimal MB.

| Workload | Build | Median ms | Min ms | P95 ms | MB/s | Peak RSS MB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| delta, 50 × 256 KiB | A | 138.18 | 136.29 | 140.88 | 94.86 | 4.75 |
| | B | 109.07 | 103.20 | 116.20 | 120.17 | 4.62 |
| large, 4 × 32 MiB | A | 1998.27 | 1956.03 | 2606.63 | 67.17 | 108.24 |
| | B | 1621.30 | 1597.82 | 2464.89 | 82.78 | 105.79 |
| manifest, 1000 verifications | A | 322.25 | 315.17 | 342.06 | — | 2.23 |
| | B | 321.90 | 315.43 | 336.93 | — | 2.10 |
| delta, separate Node comparison | Node | 331.36 | 200.89 | 361.96 | 39.56 | 84.91 |
| | B | 168.30 | 104.99 | 176.43 | 77.88 | 4.61 |
| manifest, separate Node comparison | Node | 187.95 | 181.91 | 345.79 | — | 53.99 |
| | B | 342.80 | 313.06 | 619.40 | — | 2.23 |

| Time ratio | Ratio of medians | Median of paired ratios [min, P95] |
| --- | ---: | ---: |
| delta A/B | 1.267× | 1.282× [1.172, 1.319] |
| large A/B | 1.233× | 1.213× [0.894, 1.627] |
| manifest A/B | 1.001× | 1.004× [0.934, 1.057] |
| delta Node/B | 1.969× | 2.028× [1.422, 2.125] |
| manifest Node/B | 0.548× | 0.558× [0.373, 0.583] |

The Node comparison uses its own paired B samples because timing varied
across runs. Node uses OpenSSL and zlib through `node:crypto` and `node:zlib`
and implements the benchmark's single-record delta. It remains faster on
manifest verification. The large workload has a separate control chunk,
30 sparse 1 MiB difference chunks and two 1 MiB literal chunks. It checks
the old digest and an independently constructed target digest on every
replay. One or more large rounds favored A. In separate allocation profiles
of the large driver, backing allocations fell from 546.00 to 338.14 MB,
managed allocations from 275.40 to 65.51 KB and RC operations from
20,357 to 7,869. The manifest allocation and RC totals were unchanged.

## Updater v0.3.5 (SA-IS without type bits and a caller-side compressor)

Google Colab T4 VMs: Linux x86-64, 2 vCPUs (Xeon @ 2.00 GHz). Pion `974cc451`
release. Both drivers read the inputs inside the process; the encode driver also writes the patch. Each
driver is built once against 0.3.4 and once against 0.3.5, with identical local dependencies. The timer
is the process wall time. CPU is user plus system time. Peak RSS is the process's maximum resident set.
One warmup, then rounds that alternate the arm order (ABBA). Every number below is recomputed from the
raw JSON lines of the runs.

Input (not in the tree): a deterministic 120 MiB synthetic build. *old* is 125,829,120 B of code-like
blocks drawn from a 6,000-block vocabulary, each copy with up to 3 point mutations. *new* is
126,143,693 B: 4-byte displacements shifted in 6% of the 4 KiB pages, a 1.2 MiB region regenerated,
0.8 MiB inserted, 0.5 MiB deleted and 300 8-byte edits.

**`suffix_array(old)`** (one VM, two runs, 1 warmup per arm in each: 8 measured rounds of 0.3.4 and 9 of
0.3.5; the first run's time limit cut its round 5 of 0.3.4).
Both versions produce the same array (order hash `7878114851462481426`).

| Version | Median (ms) | Min (ms) | P95 (ms) | CPU median (ms) | Peak RSS (MiB) | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.3.4 | 74894.1 | 73652.0 | 77562.2 | 74339.0 | 644.12 | 1.00× |
| 0.3.5 | 28435.1 | 28077.3 | 29628.6 | 28235.2 | 601.88 | 2.63× |

**`encode_verified_delta_bytes(old, new, chunk_size=DELTA_CHUNK)`**, 1 MiB chunks, level 6, 9 rounds. The
third arm calls `encode_verified_delta_bytes_with_compressor` with deflate on a second thread (a
4-deep `Channel[ImmBytes]`, as in the package's `thread_smoke`). All 60 runs of both tables (warmups included)
wrote the same 2,408,500 B patch (SHA-256 `795ef8bb7a6d6e7142a116a88c54fd68d8070d21ffbcca5d68c2466bacb5c038`).
The first table is unpinned. In the second, the serial arms are pinned to CPU 0 and the threaded arm to
CPUs 0 and 1.

| Arm (unpinned) | Median (ms) | Min (ms) | P95 (ms) | CPU median (ms) | Peak RSS (MiB) | Paired speedup (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.3.4 | 7264.3 | 6188.4 | 7454.3 | 7133.9 | 375.51 | 1.00× |
| 0.3.5 serial | 5733.8 | 5437.8 | 6495.5 | 5671.4 | 373.78 | 1.28× |
| 0.3.5, deflate on a thread | 5829.4 | 5385.2 | 6583.5 | 6416.4 | 378.70 | 1.18× |

| Arm (pinned) | Median (ms) | Min (ms) | P95 (ms) | CPU median (ms) | Peak RSS (MiB) | Paired speedup (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.3.4 | 7177.4 | 6283.6 | 7575.2 | 7114.2 | 375.42 | 1.00× |
| 0.3.5 serial | 6448.3 | 5486.3 | 6757.4 | 6347.2 | 373.79 | 1.10× |
| 0.3.5, deflate on a thread | 6046.1 | 5516.4 | 6703.2 | 6615.5 | 378.67 | 1.14× |

- Paired speedup is the median over rounds of 0.3.4's wall time divided by the arm's wall time in the
  same round.
- Run times on these VMs alternate between two levels about 1 s apart from one process to the next,
  independent of version. The paired ratios therefore span 0.94× to 1.37× for the serial arm.
- The encode gain is smaller than the sorting gain: the same-block pass leaves only part of *old* to sort
  on this input.
- On these 2-vCPU VMs the threaded arm's median CPU time is 0.27 to 0.74 s above the serial arm's, and its
  median wall time is 0.10 s higher (unpinned) and 0.40 s lower (pinned). This input shows no reliable
  gain from the thread on these VMs.
- Peak RSS against 0.3.4: 0.3.5 serial is 1.73 MiB lower unpinned (1.63 MiB pinned); the threaded arm is
  3.18 MiB higher unpinned (3.25 MiB pinned), for the chunks in flight.

## Updater v0.3.4 (verified delta encoding)

Linux x86-64, Xeon 2.00 GHz, one pinned CPU, Pion `7f48b0a8e9` release, identical local
dependencies (`crypto_accel` 0.1.10). The baseline calls 0.3.3 `encode_delta_bytes`,
`apply_delta_bytes` with the target length, then compares all output bytes. 0.3.4 calls
`encode_verified_delta_bytes`, which performs the same replay but reuses the old digest
computed during encoding. This is not a speedup claim for encoding alone or for applying
untrusted patches.

Synthetic ELF rebuild as in 0.3.0, with 244 old files (130,291,164 B concatenated), a
130,426,880 B target tar, generated file names, file sizes, 1 MiB chunks and level 6.
All runs emitted the same 1,319,240 B patch (SHA-256
`8ce8f8e5fff67d44f4e440b239b7f32744761651028477903a9062cf2a3efc06`).

`scripts/bench_compare.py`, one warmup and 11 alternating rounds. Process times include
reading the inputs and writing the patch; throughput counts the target bytes.

| Encoder and replay | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS (MiB) | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.3.3, separate calls | 5166.581 | 4875.384 | 6370.569 | 25.24 | 382.41 | 1.00× |
| 0.3.4, verified | 4639.089 | 4491.052 | 5718.385 | 28.11 | 385.04 | 1.11× |

Inside the process, the median for encoding plus replay fell from 4960.314 to 4422.025 ms
(−10.85%). Peak RSS rose by 2.63 MiB. On a separate 4 MiB edited ELF sample, Callgrind
counted 1,293,606,883 vs 1,172,651,588 instructions (−9.35%). The saving depends on the
cost of hashing the old input; it need not carry over to CPUs with SHA extensions.

## Updater v0.3.1 (delta encoding and replay)

Linux x86-64, 12 vCPUs (Xeon @ 2.20 GHz without SHA-NI), Pion `d44d56b1` release. The inputs and
reference are the same as in [0.3.0](#updater-v030-sa-is--bsdiff-delta-encoder). Both package
versions were linked locally to the same CLI. Its file reads, delta generation, replay, checks,
digest reporting and atomic write are included. The reference includes Node.js, C with one zlib worker
and verification. All runs use 1 MiB chunks and level 6. The first round ran 0.3.0, 0.3.1, C and
the second reversed that order. RSS is the largest sum across the process tree sampled every 20 ms.

| Input | Encoder | Wall (s), both rounds | Peak RSS (MiB) | Delta (bytes) |
| --- | --- | ---: | ---: | ---: |
| Real | 0.3.0 | 31.03 / 31.23 | 789.6 | 3,596,779 |
| Real | 0.3.1 | 24.68 / 24.87 | 789.7 | 3,596,779 |
| Real | C | 13.43 / 13.42 | 1,452.4 | 3,528,699 |
| Synthetic | 0.3.0 | 12.46 / 12.42 | 391.7 | 1,324,674 |
| Synthetic | 0.3.1 | 8.52 / 8.49 | 391.7 | 1,324,674 |
| Synthetic | C | 3.66 / 3.64 | 691.7 | 1,302,037 |

The two Pion releases produced byte-identical deltas. The decompressed records also matched C.
Mean wall time fell **20.4%** on real and **31.6%** on synthetic, to **1.85×** and **2.33×**
the reference. Both still exceed 1.3×. These are end-to-end comparisons with different verification
costs. The CLI hashes the old tree three times and the new data twice (including the reconstructed
bytes). The package now uses `crypto_accel` for three of those operations. Its native SHA-256
implementation used portable C on this CPU. The CLI still uses `crypto` for its own digests.

One separate instrumented run per version and input, in seconds. The encoder includes the old
digest. Replay includes old and reconstructed digest checks. The final row counts all hashes,
including those already in the two preceding totals. Search and output exclude compression.

| Stage | Real 0.3.0 | Real 0.3.1 | Synthetic 0.3.0 | Synthetic 0.3.1 |
| --- | ---: | ---: | ---: | ---: |
| Whole files | 0.28 | 0.32 | 0.25 | 0.27 |
| Same blocks | 1.03 | 0.89 | 0.34 | 0.30 |
| SA-IS | 5.81 | 5.27 | 0.63 | 0.58 |
| Prefix buckets | 0.27 | 0.27 | 0.13 | 0.13 |
| Other index work, including offset mapping | 1.27 | 0.09 | 0.34 | 0.03 |
| Search and record output | 8.00 | 5.91 | 3.66 | 1.56 |
| DEFLATE | 1.28 | 1.27 | 0.52 | 0.52 |
| Encoder total | 20.05 | 15.47 | 6.93 | 4.12 |
| Replay total | 5.59 | 3.56 | 2.76 | 1.82 |
| SHA-256 across CLI and library | 10.58 | 8.60 | 5.29 | 4.32 |

## Updater v0.3.0 (SA-IS + bsdiff delta encoder)

0.3.0 replaces the encoder's exact-match search (a 16,384-slot 4-byte hash, matches of 32 bytes or more) with
bsdiff over an SA-IS suffix array, after whole-file and same-block passes (see `packages/updater/README.md`).
Measured on one Google Colab VM (12 vCPU Xeon @ 2.20 GHz, 52 GB), Pion `974cc451` `--release`, two strictly
alternating rounds of 0.2.0, 0.3.0 and the reference per input (sizes identical in both rounds; times are round 1 /
round 2); the variant rows (other chunk size, no `file_sizes`) ran once after them. Each Pion run reads the old
tree (regular files in UTF-8 byte order, laid end to end), encodes with `files` and `file_sizes`, applies the
delta back with `apply_delta_bytes` and writes it, as an updater CLI does. The reference is a C encoder (SA-IS +
the same passes + bsdiff, zlib level 6, 1 MiB chunks, `-O3`, deflating on a second thread), driven from Node.js,
its verify included. Peak RSS: the whole process tree, sampled every 20 ms.

Inputs (not in the tree): *real*, two consecutive Linux x64 builds of a 260 MB desktop application (old: the
installed tree, 29 files, 260,142,516 B; new: the next build's raw tar, 260,485,120 B); *synth*, 130 MB of
machine ELF bytes with a rebuilt main binary (4-byte displacements shifted in 6% of its pages, a recompiled
1.2 MB region, 0.8 MB inserted, 0.5 MB deleted, 300 small edits) and 240 small resource files changed, added or
removed.

| Input | Encoder | Delta | Records | Wall (encode + apply back) | Encode | Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| real | 0.2.0, 64 KiB chunks | 102,298,889 B (97.56 MiB) | 47 | 29.67 / 29.93 s | 19.83 / 20.03 s | 1,466 MB |
| real | 0.2.0, 1 MiB chunks | 99,440,934 B (94.83 MiB) | 47 | 29.75 s | 19.94 s | 1,455 MB |
| real | **0.3.0, 1 MiB chunks** | **3,596,779 B (3.43 MiB)** | 76,587 | 30.84 / 31.62 s | 22.14 / 22.90 s | **1,047 MB** |
| real | 0.3.0, 64 KiB chunks | 3,695,993 B (3.52 MiB) | 76,587 | 32.29 s | 23.50 s | 1,047 MB |
| real | 0.3.0, no `file_sizes` | 3,596,786 B (3.43 MiB) | 76,589 | 31.76 s | 23.05 s | 1,047 MB |
| real | C reference | 3,528,699 B (3.37 MiB) | 76,587 | 15.09 / 16.22 s | — | 1,452 MB |
| synth | 0.2.0, 64 KiB chunks | 43,316,725 B (41.31 MiB) | 155 | 13.82 / 13.81 s | 9.03 / 9.02 s | 737 MB |
| synth | 0.2.0, 1 MiB chunks | 41,157,072 B (39.25 MiB) | 155 | 13.80 s | 9.03 s | 719 MB |
| synth | **0.3.0, 1 MiB chunks** | **1,324,674 B (1.26 MiB)** | 11,866 | 11.32 / 11.40 s | 6.97 / 7.04 s | **515 MB** |
| synth | 0.3.0, 64 KiB chunks | 1,373,753 B (1.31 MiB) | 11,866 | 11.49 s | 7.14 s | 516 MB |
| synth | 0.3.0, no `file_sizes` | 1,326,628 B (1.27 MiB) | 12,123 | 11.22 s | 6.89 s | 515 MB |
| synth | C reference | 1,302,037 B (1.24 MiB) | 11,866 | 3.74 / 3.72 s | — | 692 MB |

- At the same 1 MiB chunks 0.3.0 makes a delta 27.65× (real: 99,440,934 → 3,596,779 B) and 31.07× (synth:
  41,157,072 → 1,324,674 B) smaller than 0.2.0 (28.44× / 32.70× against 0.2.0's default 64 KiB chunks), and
  1.019× (real) / 1.017× (synth) the C reference's size. The uncompressed record streams are byte-identical to the
  reference's (real: 262,323,208 B, synth: 130,711,664 B, same SHA-256), so the ~2% left is `flate` level 6 against
  zlib level 6 on the same bytes.
- 0.2.0 copied 0.29% (real) / 0.45% (synth) of the new bytes from old; 0.3.0 copies 99.78% / 99.30% as `new - old`
  differences, 1.1% / 0.48% of them nonzero (relocated pointers and offsets).
- Lagging: end to end 0.3.0 takes 2.0× (real) and 3.0× (synth) the C reference's wall time; its encode alone takes
  1.47× / 1.86× of the reference's whole run (read, encode, verify), and the apply-back adds 7.8 s / 3.9 s.
  Peak RSS is 0.72× / 0.74× the reference's: the suffix array is built in place in one `Int` array (4 bytes per
  sorted old byte) where the reference allocates its LMS, name and order arrays beside it.
- All deltas of 0.3.0 (both chunk sizes, with and without `file_sizes`) and of the reference apply byte for byte
  through the C `SFDELTA1` applier, a JavaScript applier and `apply_delta_bytes`; a changed or missing old file
  and 8 kinds of patch tampering (payload, magic, old SHA-256, made size, unsafe path, truncation, trailing byte) are
  refused by all three (43/43 per input; a crash, timeout or missing input counts as a failure, not a refusal).

## Updater v0.2.0 (`std/json` migration)

0.2.0 moves `updater` from this repository's `json` package to the standard library `std/json` (see `packages/updater/README.md`). Same Google Colab VM and Pion `974cc451` build as `mainline_dht` 0.1.1 above; 0.1.4 and 0.2.0 measured in the same strictly interleaved rounds (`scripts/bench_compare.py`, two warmups, 21 rounds), SHA-256-identical stdout. The JSON path workload is a bench of its own (not in the tree): 20,000 × (`parse_release_feed` of a 640-byte feed + `machine_from_json_string` + `machine_to_json_string` of the 33-key WAL), the same source built against both versions.

| Workload | 0.1.4 median / min / p95 (ms) | 0.2.0 median / min / p95 (ms) | Peak RSS 0.1.4 / 0.2.0 | 0.2.0 vs 0.1.4 |
| --- | ---: | ---: | ---: | ---: |
| 1,000 Ed25519 signed manifest verifications (`sha256:8e697dce…`) | 331.907 / 315.340 / 600.629 | 334.868 / 318.447 / 644.289 | 2.25 / 2.25 MiB | 0.99× |
| 50 `SFDELTA1` 256 KiB delta applies + SHA-256 (`sha256:6c3f4156…`) | 277.404 / 265.102 / 469.024 | 275.210 / 264.937 / 492.252 | 4.43 / 4.42 MiB | 1.01× |
| JSON path: 20,000 × (feed parse + WAL load + WAL save) (`sha256:a380bd76…`) | 479.111 / 458.685 / 949.482 | 500.109 / 485.743 / 898.816 | 2.12 / 1.88 MiB | 0.96× |

- The two shipped workloads are unchanged within noise. The JSON-only path is 4% slower: under callgrind 0.2.0 runs 6% fewer instructions (3.685 G vs 3.925 G) and serializes 25% faster, but parsing costs more (331 vs 303 allocations per iteration; `std/json`'s byte-by-byte string scan and one `JsonField` per object field). The Wasm32 smoke build shrinks from 203,591 B to 170,596 B (release).

## Updater v0.1.0

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41)` `--release` and `Node.js v24.22.1` (`node:crypto` OpenSSL + `node:zlib`) via `sh packages/updater/bench/run_bench.sh` (`--warmup 1 --rounds 5`, strictly interleaved, 1× SHA-256 per iteration on both implementations, byte-identical stdout SHA-256 verified across all implementations and rounds).

| Workload | Pion median / min / p95 | Node.js median / min / p95 | Throughput / Latency (Pion vs Node) | Peak RSS (Pion vs Node) | Pion vs Node |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1,000 Ed25519 signed manifest verifications (`sha256:8e697dce…`) | 1224.5 / 798.2 / 2315.5 ms | 736.2 / 448.0 / 1297.5 ms | 1224.5 µs/op vs 736.2 µs/op | 2.29 vs 53.60 MiB | 0.60x |
| 50 `SFDELTA1` 256 KiB delta applies + 1× SHA-256 (`sha256:6c3f4156…`) | 1036.3 / 719.5 / 1892.5 ms | 336.0 / 212.3 / 532.8 ms | 12.65 MB/s vs 39.01 MB/s | 4.59 vs 91.61 MiB | 0.32x |

Pion is slower than Node.js on both workloads because `updater` runs 100% portable pure-Pion Ed25519 (`crypto`), `flate`, and software SHA-256 without native OpenSSL/zlib/SHA-NI assembly, while using 20x–23x less peak RSS (2.29–4.59 MiB vs 53.60–91.61 MiB) and compiling identically to Wasm32.

## JPEG v0.1.0 encoder

Measured on Linux x86-64 (AMD Ryzen 7 PRO 8845HS) with `pionc` a2532568 `--release`, Rust `jpeg-encoder =0.7.1` (`--release`, LTO, no `simd` feature, 4:4:4) and Go 1.24.4 `image/jpeg`. The run used `PIN_CPU=11 sh packages/jpeg/bench/encode/run_bench.sh`: `scripts/bench_compare.py`, one warmup, nine strictly interleaved rounds, identical stdout SHA-256. Go always writes 4:2:0, so it is listed for reference only. The host was shared (load average near 30 on 16 threads), so absolute times are noisy. The ratio to Rust held at 0.28× to 0.30× across the three workloads.

| Workload | Pion median / min / p95 | Rust `jpeg-encoder` median / min / p95 | Go `image/jpeg` 4:2:0 median | Peak RSS Pion / Rust / Go | Size Pion / Rust / Go | PSNR Pion / Rust / Go | Pion vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `2029.jpg` 388×477 q90 × 20 | 322.817 / 257.193 / 524.409 ms | **96.281** / 67.454 / 148.640 ms | 160.226 ms | 3.12 / 2.93 / 7.57 MiB | 76,959 / 77,838 / 65,289 B | 39.35 / 39.33 / 37.60 dB | 0.30x |
| 2500×1786 photo q90 × 2 | 760.303 / 611.207 / 1075.744 ms | **229.660** / 162.244 / 370.006 ms | 269.479 ms | 35.74 / 20.99 / 29.88 MiB | 962,353 / 962,549 / 856,473 B | 52.61 / 53.90 / 51.63 dB | 0.30x |
| 2500×1786 photo q75 × 2 | 895.523 / 633.396 / 2004.089 ms | **246.433** / 182.784 / 601.708 ms | 329.287 ms | 35.74 / 19.80 / 29.87 MiB | 391,978 / 390,833 / 312,847 B | 38.47 / 38.45 / 38.06 dB | 0.28x |

Pion trails Rust by about 3.3 to 3.6 times on every workload. About 70% of its time is the DCT. Pion uses a direct floating-point transform (1,024 multiply-adds per block, plus one division per coefficient), while Rust uses an integer AAN-style transform. The direct transform is kept so that the bytes match the Invar encoder on every target: 344 / 344 parity cases agree in native debug and release and in wasm32 debug and release. At equal quality, file sizes are within 0.3% of Rust's and PSNR is within 1.3 dB. Pion's peak RSS on the large photo is set by the harness, not the encoder: `fs_read_bytes` holds the 17.9 MB input twice, and with zero iterations the harness already peaks at 35.7 MiB.


## `strs` / `slices` / `maps` v0.1.0 (Go `strings` / `slices` / `maps`, Rust std)

Measured on Apple M5 Max (`Darwin arm64`) with `pionc` built from `AFK-surf/pion@c741962` (`--release`), Go 1.27.3 and Rust 1.100.0 (`--release`, LTO, `codegen-units = 1`) via `sh packages/{strs,slices,maps}/bench/run_bench.sh` (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 identical across all three implementations and all rounds). `strs` reads a 1 MiB mixed-script corpus from `packages/strs/bench/gen_corpus.py`; `slices` and `maps` generate inputs with the same 31-bit LCG in each language. Times are median / min / p95 in ms; speedup > 1.00x means Pion is faster.

| Package | Workload | Go | Rust | Pion | Pion throughput | Pion vs Go | Pion vs Rust | Peak RSS Go / Rust / Pion | SHA-256 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | --- |
| `strs` | to_lower (1 MiB mixed-script corpus x20) | 126.272 / 114.481 / 127.483 | 82.034 / 72.626 / 82.664 | 141.018 / 134.667 / 151.613 | 149.13 MB/s (Go 166.54, Rust 256.35) | 0.90x | 0.58x | 10.83 MiB / 3.58 MiB / 5.89 MiB | `7dfe5afce6f8ac58` |
| `strs` | fields (1 MiB mixed-script corpus x20) | 114.550 / 108.608 / 115.477 | 72.080 / 71.286 / 73.087 | 103.526 / 90.342 / 104.186 | 203.13 MB/s (Go 183.58, Rust 291.75) | **1.11x** | 0.70x | 11.22 MiB / 3.38 MiB / 5.86 MiB | `ef0efdfecbb73a17` |
| `strs` | lines (1 MiB mixed-script corpus x40) | 23.323 / 21.430 / 24.484 | 19.425 / 16.779 / 19.760 | 22.161 / 19.139 / 22.378 | 1897.91 MB/s (Go 1803.36, Rust 2165.23) | **1.05x** | 0.88x | 11.00 MiB / 3.61 MiB / 7.50 MiB | `e461370be6ab13ff` |
| `strs` | split_n (1 MiB mixed-script corpus x40) | 35.278 / 33.081 / 35.757 | 42.665 / 33.331 / 43.795 | 61.285 / 47.428 / 62.441 | 686.30 MB/s (Go 1192.24, Rust 985.80) | 0.58x | 0.70x | 10.81 MiB / 3.33 MiB / 5.86 MiB | `887940bba18be237` |
| `slices` | sort_by (n=200000 x5) | 183.260 / 167.026 / 194.834 | 22.818 / 19.254 / 24.328 | 89.340 / 78.319 / 93.578 | 89.34 ns/op (Go 183.26, Rust 22.82) | **2.05x** | 0.26x | 16.80 MiB / 5.12 MiB / 7.09 MiB | `83e9a206a45da693` |
| `slices` | map_filter (n=1000000 x10) | 42.537 / 35.785 / 43.720 | 14.302 / 13.142 / 14.496 | 93.898 / 86.073 / 94.926 | 9.39 ns/op (Go 4.25, Rust 1.43) | 0.45x | 0.15x | 66.20 MiB / 9.59 MiB / 13.69 MiB | `b38dfd1e914284df` |
| `slices` | dedup (n=1000000 x10) | 70.260 / 64.470 / 71.533 | 53.050 / 49.000 / 53.509 | 71.032 / 64.283 / 72.540 | 7.10 ns/op (Go 7.03, Rust 5.30) | 0.99x | 0.75x | 32.73 MiB / 7.95 MiB / 9.88 MiB | `472b99c5e8c3d546` |
| `slices` | binary_search (n=250000 x10) | 951.946 / 931.792 / 1002.543 | 174.948 / 156.698 / 175.950 | 615.966 / 583.192 / 683.531 | 61.60 ns/op (Go 95.19, Rust 17.49) | **1.55x** | 0.28x | 15.52 MiB / 2.89 MiB / 4.00 MiB | `662fd7c5e6ad4bc6` |
| `maps` | entries (n=100000 x5) | 134.791 / 128.963 / 159.808 | 62.844 / 61.714 / 64.847 | 278.303 / 227.367 / 297.756 | 556.61 ns/op (Go 269.58, Rust 125.69) | 0.48x | 0.23x | 29.11 MiB / 16.03 MiB / 27.98 MiB | `db13bfedfeae889a` |
| `maps` | count (n=1000000 x5) | 174.502 / 166.084 / 187.607 | 208.037 / 187.825 / 218.713 | 164.141 / 150.211 / 176.339 | 32.83 ns/op (Go 34.90, Rust 41.61) | **1.06x** | **1.27x** | 11.19 MiB / 3.25 MiB / 2.67 MiB | `88ed56e622d01f07` |

Pion is behind Rust on 9 of 10 workloads (ahead only on `maps` word counting) and behind Go on 5 (`to_lower`, `split_n`, `map` + `filter`, `entries`, and `dedup` at 0.99x). The `strs` and `slices` rows were re-run after the review fixes (PR head `8c09573c` and later) with a 1-minute load average of 9–13 on 18 cores, so absolute times are about 20 % above the first run while the interleaved ratios moved by at most 0.08; the `maps` rows are from the first run (`ad6328a2`; `maps` has changed only in comments since). Profiles (`pionc run --profile=cpu,alloc`): `split_n` spends about half of its samples allocating, copying and freeing the pieces (`pion_str_from_cstr` 26.8 %, `pion_destroy` 26.1 %, the substring search 5.1 %; hint `H_STRING_ALLOC_STORM`), because a Pion `String` slice copies its bytes where Go and Rust return views; `map` + `filter` allocates only twice per round and spends its time in the per-element loop (`map` 31.5 % self) and the indirectly called closures (23 %); `entries` is dominated by reference-count traffic on `String` elements in the generic merge sort. Peak RSS is below Go on every workload and above Rust on 9 of 10.

## `prompt` v0.1.0 (line editor vs golang.org/x/term)

Measured on Apple M5 Max (`Darwin arm64`, 1-minute load average 13 falling from 34 on 18 cores) with `pionc` built from `AFK-surf/pion@64a3a27` (`--release`) and Go 1.27.3 via `sh packages/prompt/bench/run_bench.sh` (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved). A deterministic key script from `packages/prompt/bench/gen_keys.py` (typing with non-ASCII letters and CJK, cursor motion, Home / End, Backspace / Delete, Ctrl+K / U / W / T, history recall; one Enter per line) is replayed through `prompt::LineEditor` (decoded by `vt100::InputParser` in 4096-byte reads) and through golang.org/x/term v0.48.0 `Terminal.ReadLine` (fed in 4096-byte reads, echo written to a counting sink). Both print every submitted line; stdout SHA-256 is identical for every implementation and round. `pion` renders a full frame and diffs it with `Renderer` after every key, as an echoing terminal must; `pion_no_render` runs the state machine alone (x/term has no such mode). Times are median / min / p95 in ms; speedup > 1.00x means Pion is faster.

| Workload | Go x/term | Pion (render) | Pion (no render) | Pion throughput (render / no render) | Pion vs Go (render / no render) | Peak RSS Go / Pion | SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | --- | --- |
| 20 000 lines, 813 395 B of keys | 38.760 / 38.086 / 39.724 | 164.664 / 163.450 / 166.188 | 47.047 / 46.182 / 47.276 | 4.94 / 17.29 MB/s (Go 20.99) | 0.24x / 0.82x | 10.52 MiB / 5.00 MiB | `7eb2d071204d7259` |
| 100 000 lines, 4 057 777 B of keys | 158.141 / 152.358 / 162.536 | 825.884 / 798.785 / 871.381 | 204.872 / 202.687 / 226.543 | 4.91 / 19.81 MB/s (Go 25.66) | 0.19x / 0.77x | 16.05 MiB / 15.11 MiB | `b1db628418e2c2ba` |

Pion is behind Go on all four. The state machine with decoding runs at 0.77–0.82x of x/term (which also echoes); a full frame rendered and diffed per key brings it to 0.19–0.24x (about 1.5 µs per key). Before the review fixes the same rows were 0.89–0.92x and 0.22–0.26x: putting every kept offset back on a grapheme boundary after each event (and bounding the work per drawn cluster) costs about 10 % of the state machine. Cost scales linearly (`/usr/bin/time -l`: 3.7 G vs 18.4 G instructions retired for 20 000 vs 100 000 lines with rendering, before the fixes). Profiles (`pionc run --profile=cpu,alloc`): the render path allocates about three string builders, two arrays and two structs per frame (`pion_alloc_uninit`, `pion_destroy`, `pion_rc_dec` lead the samples), where x/term writes only the changed cells; grapheme stepping through `unicode_segment` was the largest cost before the ASCII and non-ASCII-before-ASCII fast paths (instructions per run dropped from 15.0 G to 6.5 G under the profiler). Peak RSS is below Go at 20 000 lines and about equal at 100 000.

## `ansi` / `table` / `progress` v0.1.0 (chalk / comfy-table / indicatif)

Measured on Apple M5 Max (`Darwin arm64`) with `pionc` built from `AFK-surf/pion@38caa7f` (`--release`), Node v24.22.2, Go 1.27.3 and Rust 1.100.0 (`--release`, LTO, `codegen-units = 1`) via `sh packages/{ansi,table,progress}/bench/run_bench.sh` (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 identical across all implementations and rounds). The machine was shared and heavily loaded: the 1-minute load average was about 48–65 during the runs (18 cores), so absolute times are noisy and the `ansi` rows especially so (Rust `console`'s own `strip` median moved from 104 ms in an earlier, quieter run to 694 ms here); the ratios come from interleaved rounds. Times are median / min / p95 in ms; speedup > 1.00x means Pion is faster.

| Package | Workload | Baseline | Other | Pion | Pion throughput | Pion vs baseline | Pion vs other | Peak RSS baseline / other / Pion | SHA-256 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | --- |
| `ansi` | strip (1 MiB colored log x20; Node strip-ansi / Rust console) | 4160.373 / 1245.412 / 4882.707 | 693.855 / 338.678 / 1024.866 | 328.883 / 251.399 / 1122.153 | 63.77 MB/s (Node 5.04, Rust 30.23) | **12.65x** | **2.11x** | 62.47 / 3.67 / 4.70 MiB | `77e858c13d33cd31` |
| `ansi` | width (x20; Node string-width / Rust console) | 23998.051 / 17974.494 / 27101.889 | 648.684 / 451.740 / 1062.341 | 678.754 / 575.473 / 940.037 | 30.90 MB/s (Node 0.87, Rust 32.33) | **35.36x** | 0.96x | 72.34 / 3.23 / 4.75 MiB | `3e4c445c22603844` |
| `ansi` | truncate to 40 (x10; Node cli-truncate / Rust console) | 10889.922 / 9042.273 / 19554.197 | 290.106 / 210.908 / 1122.217 | 692.737 / 440.320 / 2841.037 | 15.14 MB/s (Node 0.96, Rust 36.15) | **15.72x** | 0.42x | 84.14 / 3.70 / 4.83 MiB | `05e9ee92093a48d0` |
| `ansi` | wrap hard to 32 (x5; Node wrap-ansi) | 2504.661 / 1926.995 / 2789.393 | — | 218.340 / 192.796 / 235.088 | 24.02 MB/s (Node 2.09) | **11.47x** | — | 80.28 / — / 4.80 MiB | `3d622a9a6e3e0222` |
| `table` | render UTF8_FULL fit to 100 (2,000 x 6 cells x20; Rust comfy-table e8e1b89) | 96.365 / 90.242 / 97.291 | — | 168.821 / 163.741 / 175.073 | 17.54 MB/s (Rust 30.72) | 0.57x | — | 12.77 / — / 9.05 MiB | `d15b69c029de19ec` |
| `table` | align_columns (x50; Go text/tabwriter) | 61.160 / 57.846 / 63.052 | — | 46.785 / 44.542 / 49.260 | 158.21 MB/s (Go 121.03) | **1.31x** | — | 12.03 / — / 4.33 MiB | `8e6748bff37b0c1c` |
| `progress` | 7 formatters x 200,000 values (Rust indicatif e946637) | 206.698 / 179.321 / 263.099 | — | 240.029 / 200.929 / 348.477 | 171.45 ns/op (Rust 147.64) | 0.86x | — | 2.14 / — / 1.95 MiB | `ecdfbed96bfba101` |

Weak spots: `ansi::truncate` builds the grapheme / escape pieces of the whole line before cutting while `console` stops at the cut; `table::render_fit` measures every line with `unicode_width` and rewraps cells on every arrangement pass. The `ansi` corpus is SGR-only because Rust `console` does not recognize OSC sequences; OSC handling is checked against Node in the unit tests.

## SIMD Byte-Search Rollout (`regex` v0.2.3, `markdown` v0.4.2, `json` v0.1.3, `csv` v0.1.3, `html` v0.1.3)

Measured on Linux x86_64 (16 cores, AVX2) with `pionc` built from `AFK-surf/pion@835e38ca` (`--release`, on-demand `libpionrt_simd.a` linking `simd_find_any3_*`, `simd_find_any4_*`, and `simd_find_ascii_special2_*`). Each row compares unmodified `main` (`89422c8d`) vs the SIMD-enabled package via `scripts/bench_compare.py --warmup 1 --rounds 5` (strictly interleaved, stdout SHA-256 verified byte-identical across all implementations and rounds). Times are median / min / p95 in ms; speedup > 1.00x means faster.

| Package | Workload | Before (ms) | After (ms) | Speedup | Delta | Peak RSS Before / After | SHA-256 |
| --- | --- | ---: | ---: | ---: | ---: | --- | --- |
| `regex` | `find_iter` (20k log lines x 10) | 60.328 / 57.498 / 64.587 | 18.240 / 17.014 / 20.906 | **3.31x** | -69.8% | 4.78 / 4.77 MiB | `16f877f2f550dcee` |
| `regex` | 3-branch alt `error\|warn\|fatal` (x 40) | 98.774 / 94.826 / 131.666 | 35.765 / 34.510 / 73.342 | **2.76x** | -63.8% | 3.66 / 3.77 MiB | `a14c5a034ad6e000` |
| `regex` | 4-branch alt `GET\|POST\|PUT\|HEAD` (x 40) | 88.232 / 85.377 / 105.569 | 7.225 / 6.361 / 15.442 | **12.21x** | -91.8% | 3.79 / 3.79 MiB | `4bebb773e824ef36` |
| `regex` | 4-byte class `[ \t\r\n]+` (dense spaces, x 5) | 37.795 / 32.161 / 83.928 | 38.783 / 31.719 / 77.427 | 0.97x | +2.6% | 3.72 / 3.75 MiB | `44aef87347af7cf1` |
| `markdown` | Mixed GFM -> HTML (2.50 MB) | 25.926 / 25.657 / 27.750 | 24.788 / 24.072 / 25.431 | **1.05x** | -4.4% | 18.75 / 18.73 MiB | `eb0ade9169dfd54f` |
| `json` | W1 Parse (6k events x 5) | 129.376 / 121.874 / 130.022 | 127.890 / 122.389 / 131.074 | **1.01x** | -1.1% | 30.32 / 30.39 MiB | `f6dc207b4a9af2d5` |
| `json` | W2 Parse+Mutate+Stringify (10k x 8) | 205.315 / 192.660 / 222.254 | 205.034 / 195.581 / 226.545 | 1.00x | -0.1% | 27.48 / 27.48 MiB | `00d7bc9247539a2f` |
| `json` | W3 Wide 50k Keys + Canonical Stringify (x 5) | 278.035 / 241.777 / 296.949 | 271.146 / 258.338 / 299.130 | **1.03x** | -2.5% | 17.58 / 17.56 MiB | `db0c9e142e81aa1b` |
| `json` | Medium/long string payloads parse + stringify (x 10) | 89.027 / 41.064 / 110.723 | 48.196 / 36.697 / 83.938 | **1.85x** | -45.9% | 8.82 / 8.82 MiB | `4b6917c003197055` |
| `csv` | Read 200k mixed rows x 2 | 76.054 / 74.910 / 79.149 | 71.721 / 70.401 / 74.226 | **1.06x** | -5.7% | 16.66 / 16.66 MiB | `1ead353719fe54e5` |
| `csv` | Read wide/long unquoted + quoted fields (8k x 10) | 19.214 / 18.726 / 24.856 | 11.356 / 10.620 / 14.538 | **1.69x** | -40.9% | 6.71 / 6.80 MiB | `6a2cad937741b594` |
| `html` | Parse + Extract (`mixed_pages.html` x 20) | 29.910 / 28.227 / 32.606 | 28.583 / 28.347 / 30.250 | **1.05x** | -4.4% | 2.79 / 2.88 MiB | `d288e1dc3c38f778` |
| `html` | Large prose HTML parse + `to_html` (2.5k sections x 10) | 92.706 / 79.152 / 108.196 | 69.433 / 66.698 / 70.859 | **1.34x** | -25.1% | 9.10 / 7.21 MiB | `8d17c37108a85216` |
| `html` | XSS Sanitize + Serialize (`ugc_xss.html` x 20) | 56.237 / 51.041 / 66.031 | 57.162 / 52.556 / 74.626 | 0.98x | +1.6% | 3.15 / 4.90 MiB | `07a42875443631f0` |

Notes: `json` and `csv` use inline 8-byte scalar pre-checks before invoking SIMD so short keys/fields avoid FFI call overhead (`W1/W2/W3` stay neutral-to-faster while longer strings/fields accelerate 1.69x–1.85x). Dense-match patterns (`[ \t\r\n]+` hitting every ~10 bytes) and short-tag-heavy `ugc_xss.html` stay near parity (0.97x–0.98x).

## `websocket` v0.3.0 / `http1` v0.2.0 热路径优化（Linux x86_64 同机，前后 + Rust 头对头）

两包热路径从逐字节标量循环改为纯 Pion 64 位字访问（`bytes_data_ptr` + `ptr_read_i64` / `ptr_write_i64`，无 `extern "C"`）：`websocket` 64 位 XOR 掩码 + 64 位 ASCII 累加、由 `#verify` 字节 DFA `utf8_dfa_step` 生成表的 shift-DFA UTF-8 校验（双依赖链）、文本暂存复用、新增零分配 `Decoder::next_into(Inbound)`；`http1` 64 位 SWAR 扫描（字段值 / request-target / SSE 换行与 ASCII、NUL 检查）、新增零拷贝 span API（`parse_request_spans` / `parse_response_spans` + 可复用 `HeadSpans`，与 owned API 共用同一套解析与防走私校验）、字段字符串一次分配。

同一台主机（12 vCPU Intel Xeon @ 2.20 GHz）上 `scripts/bench_compare.py --warmup 1 --rounds 5` 严格交替，`pion_before` 为上一版（同一 `pionc`，abi `pionc-v0.42`），所有实现所有轮次 stdout SHA-256 逐字节一致；表中为中位数。验证：`websocket` 196/196 单测（另在 `--target wasm32` debug / release 下 196/196）、红队 22/23（同上一版，唯一未过为未实现的 RFC 7692）、帧差分 154 例 / 握手 23 例 / 2,000 例变异 fuzz 输出与上一版逐字节一致；`http1` 54/54 单测（wasm32 下 54/54）、红队 33/33、101 例差分输出与上一版逐字节一致、200,000 例 fuzz 0 分歧；两包 4 模式 `wasm_smoke` stdout 一致（`websocket` `70d4188a…315c`，`http1` `7653f8c9…b01a`），`pionc extract-lean` 输出与上一版逐字节一致。

**`websocket` 流式对抗基准（`audit/run_audit.sh bench`）**

| Workload | Pion v0.2.1 (MB/s) | Pion v0.3.0 `next_message` (MB/s) | Pion v0.3.0 `next_into` (MB/s) | Rust `tungstenite` (MB/s) | v0.3.0 vs v0.2.1 | `next_message` vs Rust | `next_into` vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `big_64k` 64 KiB frames | 767.88 | 3,484.93 | 3,703.29 | 3,926.91 | 4.54x | 0.89x | 0.94x |
| `big_1m` 1 MiB frames | 742.41 | 2,969.47 | 3,366.06 | 981.73 | 4.00x | 3.02x | 3.43x |
| `big_16m` 16 MiB frames | 672.16 | 2,268.25 | 2,751.13 | 36.46 | 3.37x | 62.22x | 75.46x |
| `text_1m` UTF-8 1 MiB frames | 240.46 | 738.66 | 783.43 | 449.19 | 3.07x | 1.64x | 1.74x |
| `big_1m_c4k` 1 MiB, 4 KiB reads | 662.63 | 2,037.27 | 2,173.66 | 78.56 | 3.07x | 25.93x | 27.67x |
| `frag_storm` 1,000 × 10,000 × 10 B | 455.10 | 666.84 | 649.32 | 250.11 | 1.47x | 2.67x | 2.60x |
| `tiny_1m` 5M × 16 B frames | 193.23 | 239.60 | 381.52 | 312.74 | 1.24x | 0.77x | 1.22x |
| `drip_20k` 1-byte reads | 6.94 | 6.85 | 6.46 | 0.75 | 0.99x | 9.16x | 8.64x |

**`websocket` 50,000 帧混合（`bench/run_bench.sh`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS | vs rust_tungstenite |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_before` | 267.6 | 266.0 | 268.6 | 190.13 | 2.00 MiB | 0.46x |
| `pion` | 127.6 | 127.5 | 127.9 | 398.90 | 1.88 MiB | 0.96x |
| `rust_tungstenite` | 121.8 | 121.8 | 122.3 | 417.62 | 2.12 MiB | 1.00x |
| `go_coder_ws` | 321.4 | 319.7 | 324.1 | 158.30 | 11.04 MiB | 0.38x |

_stdout SHA-256 identical across all implementations and rounds: `7830282bc43598507bfee624e7f55c3bbd01505b2f8e8e4674117ca67e349c92`._

**`http1` 请求解析（`bench/run_bench.sh`，`pion_span` 为 span API）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS | vs rust_httparse |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_before` | 396.4 | 395.0 | 398.1 | 171.84 | 18.00 MiB | 0.41x |
| `pion` | 329.4 | 327.9 | 330.9 | 206.83 | 17.88 MiB | 0.49x |
| `pion_span` | 234.7 | 233.4 | 237.0 | 290.26 | 17.88 MiB | 0.69x |
| `rust_httparse` | 160.8 | 159.0 | 162.3 | 423.53 | 18.25 MiB | 1.00x |
| `go_net_http` | 853.6 | 852.3 | 864.9 | 79.81 | 39.75 MiB | 0.19x |

_stdout SHA-256 identical across all implementations and rounds: `22105653148191566895982242188d0a4099257942497e496744d4fdd6386da6`._

**`http1` 响应 + chunked（`pion` 为流式 `ChunkedDecoder`，`pion_span` 为 span API + 与 `httparse` 同口径的就地 `parse_chunk_size_with_limits`）**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS | vs rust_httparse |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_before` | 294.9 | 294.0 | 298.4 | 138.25 | 11.50 MiB | 0.51x |
| `pion` | 277.5 | 276.6 | 280.7 | 146.91 | 11.50 MiB | 0.54x |
| `pion_span` | 202.5 | 201.8 | 203.5 | 201.27 | 11.38 MiB | 0.74x |
| `rust_httparse` | 149.8 | 148.8 | 149.9 | 272.17 | 11.75 MiB | 1.00x |
| `go_net_http` | 543.8 | 538.6 | 551.5 | 74.96 | 27.00 MiB | 0.28x |

_stdout SHA-256 identical across all implementations and rounds: `013527f1383bbe4530655961b0a38850948e52cc635f27671c7c4d65c00da36c`._

**`http1` WHATWG SSE**

| Implementation | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS | vs rust_sse |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_before` | 420.7 | 419.6 | 422.7 | 105.10 | 44.25 MiB | 0.68x |
| `pion` | 359.3 | 358.4 | 370.0 | 123.07 | 44.38 MiB | 0.80x |
| `rust_sse` | 287.7 | 287.2 | 288.6 | 153.68 | 23.00 MiB | 1.00x |
| `go_sse` | 323.9 | 322.4 | 325.0 | 136.51 | 48.25 MiB | 0.89x |

_stdout SHA-256 identical across all implementations and rounds: `cfa251a98ea173c40138cf1f424b54fd6b0df67cddf2b41dc9eff50cde928cb0`._

如实说明：领先项为 `websocket` `big_1m` / `big_16m` / `text_1m` / `big_1m_c4k` / `frag_storm` / `drip_20k`（对 Rust 1.64x–62x）；仍落后项为 `websocket` `big_64k` 0.89x（`next_into` 0.94x）、`tiny_1m` 0.77x（`next_into` 1.22x）、混合帧 0.96x，以及 `http1` 请求 0.49x（span 0.69x）、响应 + chunked 0.54x（span 0.74x）、SSE 0.80x。`http1` 的剩余差距在每个字段约 200 条指令的解析器开销（帧长 / 走私 / `Host` 校验与记录）和 owned API 每字段两个 `String` 的分配释放；`websocket` 小帧的差距在每条消息的 `Bytes` + `Message` / `Result` 装箱分配与 RC 释放，`next_into` 已消除。



### adb_proto

`adb_proto` `0.1.0` 对 Rust [`libadb`](https://github.com/tarigo/libadb) `0.7.0`（`--release`，LTO，`codegen-units = 1`）：包解码用 libadb 的 `Packet::decode` 与 `Checksum`，Shell v2 用 libadb 的 `FrameDecoder`，流复用用参考实现的 `HashMap` 路由表（`Routes` 原样移植）。Colab VM（Intel Xeon @ 2.20 GHz，12 vCPU，负载 1.1，刚启动），`scripts/bench_compare.py` 1 次预热 + 9 轮严格交替，两侧 stdout SHA-256 每轮逐字节一致；每次运行把整套负载从头做 3 遍（流复用 20 遍），单次均在 100 ms 以上。脚本：`packages/adb_proto/bench/run_bench.sh`。

| 负载 | Pion 中位 | Rust 中位 | Pion / Rust | 峰值 RSS（Pion / Rust） |
| --- | ---: | ---: | ---: | ---: |
| ADB 包：100,000 个（3/4 为 64 B，1/4 为 4 KiB，隔一个带校验和）编码 + 按 16 KiB 读流式解码，×3（329 MB） | 223.4 ms（1,472 MB/s） | 212.9 ms（1,545 MB/s） | **0.95×** | 106.1 / 107.5 MiB |
| StreamMux：100,000 帧，8 会话 × 64 流，每帧新拷贝 64 B 负载，×20 | 131.2 ms（65.6 ns/帧） | 95.4 ms（47.7 ns/帧） | **0.73×** | 1.75 / 2.00 MiB |
| StreamMux：同上，负载为共享引用计数缓冲（只计路由），×20 | 82.3 ms（41.1 ns/帧） | 89.2 ms（44.6 ns/帧） | **1.08×** | 1.75 / 2.00 MiB |
| Shell v2：50,000 帧（16 B – 4 KiB）编码 + 经 64 KiB 接收缓冲解码，×3（311 MB） | 189.9 ms（1,639 MB/s） | 183.0 ms（1,701 MB/s） | **0.96×** | 100.9 / 101.0 MiB |

口径说明：`frames` 一项 Pion 用零拷贝的 `PacketDecoder::next_ref`（负载留在解码缓冲里），libadb 用 `Packet::decode`（`BytesMut::split_to` + `freeze`，同样零拷贝、引用计数）；两侧都只读首尾字节与长度，均在首部声明的校验和非零时全量校验；流复用的设备 ID 按每条流真实 ID 发送（0.1.0 复审后的严格隔离要求如此），两侧路由结果逐字节一致。

stdout SHA-256：frames `7b1f43819035c77f64deae97fe597b24c1021844ccf0b181ff7acd6856864ed2`，mux / mux_shared `eb1ce47b4153189822c6d87419ee236c1323f56631e54d13870d025fe86bddbd`，shell `9e64de0d3b4a8230fa9caa973399f566ce11be485e418e99e89fb67f9686005c`。

如实说明：领先项为流复用路由本身 1.08×（开放寻址 ID 表 + 原地改写，稳态零分配，对 SipHash `HashMap`）；包编解码 0.95×、Shell v2 0.96×；落后项为“每帧新分配 64 B 负载”的流复用 0.73×——差距在运行时：Pion 的 `Bytes` 是对象 + 缓冲两次分配，Rust 的 `Vec` / `Bytes` 拷贝是一次 `malloc`，每帧多约 24 ns。
## `iroh_relay` / `portmapper` v0.1.0 (Rust `iroh-relay` 1.3.0 / `portmapper` 0.19.3 + `igd-next` 0.17.1)

Linux x86_64 (Intel Xeon @ 2.20 GHz, 12 vCPU, idle VM), `rustc 1.100.0 (0ef1bc386 2026-11-09)`, `pionc` built from `AFK-surf/pion@835e38ca`, both `--release`, `--warmup 1 --rounds 9`, stdout SHA-256 identical across implementations and rounds. Run with `python3 packages/<name>/bench/bench_compare.py`. The Rust programs reuse the upstream crate-private codecs copied verbatim (see each package README).

| Workload | Pion median (ms) | Rust median (ms) | Pion p95 / Rust p95 (ms) | ns/op (Pion / Rust) | Peak RSS (Pion / Rust) | Pion vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `iroh_relay`: 100k relayed 1,200 B datagrams client → server → client + 10k Ping/Pong + 25k UDP relay packets | 105.876 | 98.218 | 108.316 / 99.224 | 1058.76 / 982.18 | 2.00 / 4.25 MiB | 0.93x (behind) |
| `portmapper`: 100k PCP MAP + 100k NAT-PMP exchanges, 25k SSDP + SOAP build/parse | 335.946 | 602.780 | 337.021 / 608.897 | 3359.46 / 6027.80 | 2.12 / 2.25 MiB | 1.79x (ahead) |

`iroh_relay` stays 7% behind: zeroed frame buffers and per-frame view and event objects cost more than Rust's `BytesMut` and `Bytes` slicing. `portmapper` is ahead on the mixed binary + XML workload (the split per part was not measured).

## `iroh_endpoint` v0.3.1

Run 2026-12-14 on an otherwise idle Colab VM (Intel Xeon @ 2.20 GHz, 12 vCPUs; one-minute load
average 2.09 when the runs started, just after the builds, 1.20–1.92 between workloads and 1.36 at
the end), every process pinned to core 1 (`taskset -c 1`); Pion `974cc451` bootstrapped
from the seed on the VM, `--release`; Rust 1.100.1 `--release` with fat LTO and one codegen unit.
`scripts/bench_compare.py`, 1 warmup and 9 strictly interleaved rounds, stdout SHA-256 identical
across all implementations and rounds. Old (`61bf8ce5`) and new packages built from the same
bench drivers in the same rounds.
`endpoint_single` runs the Pion endpoints with `multipath: false` (one path at a time, Disco
migration): the work the Rust program (two single-path noq-proto endpoints) does, so this row is
the like-for-like one; `endpoint` keeps the default multipath setup (relay path kept open as a
validated backup next to the direct path). Run `python3 packages/iroh_endpoint/bench/bench_compare.py`.

| Workload | Implementation | Median / min / p95 (ms) | Throughput | Peak RSS (MiB) | vs baseline |
| --- | --- | ---: | ---: | ---: | ---: |
| `endpoint` multipath, 32 MiB each way + 20k DATAGRAMs | `pion_0.3.0` | 726.6 / 719.8 / 730.2 | 119.9 MB/s | 6.12 | 0.31× |
| `endpoint` multipath, 32 MiB each way + 20k DATAGRAMs | `pion_0.3.1` | 615.9 / 611.6 / 624.1 | 141.4 MB/s | 6.20 | 0.37× |
| `endpoint` multipath, 32 MiB each way + 20k DATAGRAMs | `rust` | 224.9 / 222.5 / 228.3 | 387.3 MB/s | 15.46 | 1.00× |
| `endpoint` multipath, 64 MiB each way + 20k DATAGRAMs | `pion_0.3.0` | 1,310.0 / 1,303.1 / 1,320.5 | 117.7 MB/s | 6.16 | 0.31× |
| `endpoint` multipath, 64 MiB each way + 20k DATAGRAMs | `pion_0.3.1` | 1,083.0 / 1,081.2 / 1,090.5 | 142.4 MB/s | 6.21 | 0.37× |
| `endpoint` multipath, 64 MiB each way + 20k DATAGRAMs | `rust` | 400.9 / 394.2 / 402.6 | 384.7 MB/s | 15.45 | 1.00× |
| `endpoint_single` single path, 32 MiB each way + 20k DATAGRAMs | `pion_0.3.0` | 661.8 / 659.6 / 666.5 | 131.6 MB/s | 5.65 | 0.34× |
| `endpoint_single` single path, 32 MiB each way + 20k DATAGRAMs | `pion_0.3.1` | 539.4 / 533.3 / 554.8 | 161.5 MB/s | 5.75 | 0.42× |
| `endpoint_single` single path, 32 MiB each way + 20k DATAGRAMs | `rust` | 225.6 / 224.2 / 228.6 | 386.1 MB/s | 15.63 | 1.00× |
| `endpoint_single` single path, 64 MiB each way + 20k DATAGRAMs | `pion_0.3.0` | 1,169.9 / 1,165.7 / 1,179.8 | 131.8 MB/s | 5.65 | 0.34× |
| `endpoint_single` single path, 64 MiB each way + 20k DATAGRAMs | `pion_0.3.1` | 945.7 / 939.3 / 953.5 | 163.1 MB/s | 5.75 | 0.42× |
| `endpoint_single` single path, 64 MiB each way + 20k DATAGRAMs | `rust` | 399.6 / 398.4 / 408.5 | 385.9 MB/s | 15.59 | 1.00× |
| `demux` 20M datagrams | `pion_0.3.0` | 266.9 / 265.3 / 274.6 | 13.3 ns/op | 6.00 | 0.38× |
| `demux` 20M datagrams | `pion_0.3.1` | 266.8 / 263.6 / 269.8 | 13.3 ns/op | 6.00 | 0.38× |
| `demux` 20M datagrams | `rust` | 100.7 / 100.1 / 101.9 | 5.0 ns/op | 4.62 | 1.00× |
| `demux_slab` 20M datagrams | `pion_0.3.0` | 313.6 / 311.3 / 314.3 | 15.7 ns/op | 8.00 | 0.66× |
| `demux_slab` 20M datagrams | `pion_0.3.1` | 317.5 / 317.1 / 319.8 | 15.9 ns/op | 7.88 | 0.65× |
| `demux_slab` 20M datagrams | `rust` | 207.2 / 205.6 / 207.9 | 10.4 ns/op | 6.88 | 1.00× |
| `mesh` 2,000 rounds | `pion_0.3.0` | 756.9 / 753.4 / 760.1 | 378,446 ns/op | 4.12 | 0.81× |
| `mesh` 2,000 rounds | `pion_0.3.1` | 755.4 / 752.2 / 762.8 | 377,698 ns/op | 4.00 | 0.81× |
| `mesh` 2,000 rounds | `rust` | 611.0 / 607.9 / 616.6 | 305,481 ns/op | 3.50 | 1.00× |

Hashes as in 0.3.0 (`c363c976…`, `e93724d7…`, `805c399d…`, `a7f03f53…`); peak RSS 5.65–6.21 MiB
(Rust 15.5 MiB). Multipath against single path on the same version: 0.3.0 +9.8 % (32 MiB) and
+12.0 % (64 MiB), 0.3.1 +14.2 % and +14.5 %, which answers what the 0.35× → 0.31× step of 0.3.0
was: extra work (a second path kept validated), not a regression of the shared path. 0.3.1 is
faster than 0.3.0 by 18.0 % / 21.0 % (multipath, 32 / 64 MiB) and 22.7 % / 23.7 % (single path),
from `quic` 0.3.3 (ACKs no longer copy the in-flight list; fewer objects per packet) and from the
endpoint itself (no one-element event array per endpoint event, no `Option[UInt64]` per received
QUIC packet). `demux`, `demux_slab` and `mesh` do not touch this code; their differences are run to
run variation. The remaining gap of `endpoint` is the QUIC packet path (see QUIC v0.3.3).

## `iroh_endpoint` v0.3.0

Same VM and run as QUIC v0.3.2 above (1 warmup, 9 strictly interleaved rounds, stdout SHA-256
identical across the three implementations: `c363c976…` and `e93724d7…` for `endpoint`,
`805c399d…` `demux`, `a7f03f53…` `mesh`); `python3 packages/iroh_endpoint/bench/bench_compare.py`
workloads, 0.2.1 and 0.3.0 built in the same run.

| Workload | 0.2.1 median (ms) | 0.3.0 median (ms) | Rust median (ms) | 0.2.1 vs Rust | 0.3.0 vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: |
| `endpoint` 32 MiB each way + 20,000 DATAGRAMs | 629.6 | 707.3 | 222.6 | 0.35× | 0.31× |
| `endpoint` 64 MiB each way + 20,000 DATAGRAMs | 1,111.5 | 1,272.4 | 393.5 | 0.35× | 0.31× |
| `demux` 20M datagrams | 265.1 | 242.3 | 99.9 | 0.38× | 0.41× |
| `mesh` 2,000 rounds | 752.9 | 747.4 | 604.9 | 0.80× | 0.81× |

Peak RSS: `endpoint` 5.68 → 6.12 / 6.27 MiB (Rust 15.5 MiB), `demux` 6.00 → 6.12 MiB, `mesh`
4.00 MiB both. `endpoint` is 12–14 % slower in 0.3.0 because the workload itself changed: both
Pion endpoints negotiate multipath by default, so the connection keeps its relay path open as a
validated backup next to the direct path (keep-alives, a second set of path state and timers)
instead of migrating to the direct path, while the Rust baseline (two `noq-proto` endpoints)
still migrates a single path. `demux` and `mesh` do not touch QUIC; their differences are run to
run variation of the shared code.

## `iroh_endpoint` v0.2.1

Google Colab VM: Linux x86_64 (kernel 6.6), AMD EPYC 9B45 (Zen 5, AVX-512), 48 vCPUs, idle (1-minute load average 1.42 at the start, 1.04 at the end, our own benchmark process included); every process pinned to one core with `taskset -c 1`. Pion `974cc451` (`pionc` bootstrapped from the seed on the same VM) `--release`, C kernels built by GCC 13.3.0; Rust 1.100.1 `--release` with fat LTO and one codegen unit (`CARGO_PROFILE_RELEASE_LTO=fat CARGO_PROFILE_RELEASE_CODEGEN_UNITS=1`, also for benches whose `Cargo.toml` asks for thin LTO). `scripts/bench_compare.py`, 1 warmup and 9 strictly interleaved rounds; stdout SHA-256 identical across all implementations and rounds (hashes below). Previous releases were built from `60fd94d6` and measured in the same rounds.

0.2.1 compares the Disco and STUN magics as single little-endian loads and adds `classify_at` / `classify_batch` for receive slabs (`recvmmsg`, UDP GRO). `demux_slab` is a new workload (the same datagrams in one slab, classified 64 at a time, dispatched in place; same stdout as `demux`), so it has no 0.2.0 row. Run `python3 packages/iroh_endpoint/bench/bench_compare.py`.

| Workload | Implementation | Median / min / p95 (ms) | Throughput | Peak RSS (MiB) | vs baseline |
| --- | --- | ---: | ---: | ---: | ---: |
| demux, 20M datagrams | `pion_0.2.1` | 90.5 / 89.5 / 92.4 | 5 ns/op | 5.62 | 0.48× |
| demux, 20M datagrams | `pion_0.2.0` | 142.0 / 141.6 / 143.5 | 7 ns/op | 5.62 | 0.31× |
| demux, 20M datagrams | `rust` | 43.4 / 43.4 / 43.7 | 2 ns/op | 4.50 | 1.00× |
| demux, same datagrams in one slab (classify_batch) | `pion_0.2.1` | 108.9 / 108.6 / 111.1 | 5 ns/op | 7.50 | 0.61× |
| demux, same datagrams in one slab (classify_batch) | `rust` | 66.6 / 66.3 / 66.7 | 3 ns/op | 6.75 | 1.00× |
| endpoint, 32 MiB each way + 20k DATAGRAMs | `pion_0.2.1` | 274.5 / 272.8 / 275.7 | 317 MB/s | 5.62 | 0.35× |
| endpoint, 32 MiB each way + 20k DATAGRAMs | `pion_0.2.0` | 278.1 / 276.2 / 280.5 | 313 MB/s | 5.25 | 0.35× |
| endpoint, 32 MiB each way + 20k DATAGRAMs | `rust` | 96.1 / 95.4 / 97.8 | 906 MB/s | 15.28 | 1.00× |
| endpoint, 64 MiB each way + 20k DATAGRAMs | `pion_0.2.1` | 483.7 / 482.3 / 486.8 | 319 MB/s | 5.62 | 0.35× |
| endpoint, 64 MiB each way + 20k DATAGRAMs | `pion_0.2.0` | 489.5 / 487.6 / 491.1 | 315 MB/s | 5.25 | 0.34× |
| endpoint, 64 MiB each way + 20k DATAGRAMs | `rust` | 168.8 / 168.0 / 169.4 | 914 MB/s | 15.18 | 1.00× |
| mesh, 2,000 rounds | `pion_0.2.1` | 300.1 / 299.0 / 301.6 | 150,056 ns/op | 3.75 | 0.95× |
| mesh, 2,000 rounds | `pion_0.2.0` | 286.1 / 284.6 / 287.5 | 143,037 ns/op | 3.75 | 1.00× |
| mesh, 2,000 rounds | `rust` | 285.5 / 279.3 / 287.2 | 142,755 ns/op | 3.00 | 1.00× |

- demux, 20M datagrams: `805c399d373c82b0b0c6a8b6b099d024df60be8518e40d15e7ef777687cada23`
- demux, same datagrams in one slab (classify_batch): `805c399d373c82b0b0c6a8b6b099d024df60be8518e40d15e7ef777687cada23`
- endpoint, 32 MiB each way + 20k DATAGRAMs: `c363c976489e19b660185ecec30c5697a703d7528a23d702e5d0a1f2e3f14e8b`
- endpoint, 64 MiB each way + 20k DATAGRAMs: `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48`
- mesh, 2,000 rounds: `a7f03f53ed04a7041c12b1f27fefd441cb9ec2e86a18b7881662b31e51963b61`

- `demux` is 1.57× faster than 0.2.0 (0.31× → 0.48× of Rust); `demux_slab` reaches 0.61× of the Rust slab loop. Both stay behind Rust.
- `endpoint` is unchanged (0.35×): its cost is the QUIC connection path (see the 0.1.0 notes below).
- `mesh` measured 4.9% slower for 0.2.1 (300.1 vs 286.1 ms, non-overlapping ranges) although the router, `crypto` (BLAKE3) and the mesh bench code are identical between the two builds; the binaries differ only in the code linked for the new workloads and kernels. On Apple M5 Max the same A/B (0.2.0 bench, 0.2.0 bench against 0.2.1 packages, 0.2.1 bench; 15 rounds) shows no difference (245.2 / 237.4 / 245.3 ms median, minima 232.5 / 233.3 / 232.2 ms; that host had a load average of about 8 on 18 cores), so we attribute it, without having confirmed it with hardware counters on the VM, to code layout on this x86-64 host rather than to a change in the router; it is listed as measured.

## `iroh_endpoint` v0.1.0

Linux x86_64 (Intel Xeon @ 2.20 GHz, 12 vCPU, idle VM, load 0.9), `rustc 1.100.0 (0ef1bc386 2026-11-09)` (`--release`, fat LTO, `codegen-units = 1`), `pionc` built from `AFK-surf/pion@835e38ca` (`--release`), `--warmup 1 --rounds 9` strictly interleaved, stdout SHA-256 identical across implementations and rounds. Run with `python3 packages/iroh_endpoint/bench/bench_compare.py`. Rust baselines: the same classification rules (`demux`); two `noq-proto` 1.7.0 endpoints in memory with rustls 0.23 (ring + X25519MLKEM768 from noq's `ring-ml-kem`), rcgen Ed25519 certificates verified both ways and a server-side migration from the relay-side to the direct address (`endpoint`); `bench/rust/src/router.rs`, a Rust implementation of the same circuit router, whose output hash equals the Pion router's (`mesh`).

| Workload | Pion median (ms) | Rust median (ms) | Pion p95 / Rust p95 (ms) | Throughput or ns/op (Pion / Rust) | Peak RSS (Pion / Rust) | Pion vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `demux`: 20M mixed Disco / STUN / QUIC datagrams classified and dispatched | 520.857 | 95.579 | 531.914 / 96.625 | 26.04 / 4.78 ns/op | 6.00 / 4.75 MiB | 0.18x (behind) |
| `endpoint`: relay connect (mutual Ed25519, X25519MLKEM768) → direct, 32 MiB each way + 20k × 1000 B DATAGRAMs | 649.229 | 225.149 | 653.116 / 227.233 | 134.17 / 386.89 MB/s | 5.66 / 15.52 MiB | 0.35x (behind) |
| `endpoint`: same with 64 MiB each way | 1154.250 | 401.140 | 1161.915 / 414.126 | 133.61 / 384.45 MB/s | 5.66 / 15.53 MiB | 0.35x (behind) |
| `mesh`: 2,000 rounds of a 24-node circuit router (discovery, traffic, probes, link churn, circuit table) | 767.856 | 609.034 | 772.753 / 613.055 | 383928 / 304517 ns/round | 3.88 / 3.50 MiB | 0.79x (behind) |

Pion is behind on all three, with about a third of Rust's peak RSS on `endpoint`.
- `endpoint`: the gap is the `quic` connection path, not the endpoint layer: in a CPU profile of the 64 MiB run the `iroh_endpoint` functions (demultiplexing, path lookups, the output queue) take about 5% of the samples, the rest is per-packet QUIC work (`make_packet`, loss detection, acknowledgement, AES-GCM) and its RC traffic and allocation; `quic` alone is 0.59–0.62x of noq-proto one way (see the `quic` rows), and both directions at once double the per-packet bookkeeping on each side. The Pion side additionally runs Disco (sealed pings and pongs every few seconds of virtual time), which the noq baseline has no counterpart for.
- `demux`: the classifier and the benchmark's dispatch read bytes one at a time with bounds checks and call `classify` out of line; Rust compiles the six-byte magic and the 8-byte keys to single loads. 26 ns per datagram is about 0.5% of the per-packet QUIC cost above.
- `mesh`: was about 8x behind (a run on a busy host) before two fixes in this release: `CircuitRouter::expire` (run on every frame) now returns at once until the earliest timed entry is due, and the hot paths compare and key the 32-byte node ids by their four words (a `Key32` compared with `==` or used as a map key boxes a copy). The remaining gap is allocation of paths and messages per frame.

## QUIC v0.3.13

A is `bb612e91`. B pairs quic 0.3.13 with iroh_endpoint 0.3.6. Both used
Pion `d73fd5ed` on one Linux x86-64 Xeon VM with one warmup and nine
interleaved rounds. Ratios divide elapsed times.
DATAGRAM and 200 handshakes took 0.09% and 0.18% longer. The other five
medians fell. A separate 21-round DATAGRAM check measured a 0.23% increase.

Bulk sends 64 MiB at each UDP payload limit. Datagram echoes 50,000
messages of 1,000 bytes. Handshake opens and closes 200 or 1,000 connections.
Varint encodes and decodes four million values. Packets seals and opens
200,000 packets of 1,191 bytes. The last two use Go 1.24.6 with quic-go
v0.54.1 and Go cryptography as references. The others use Rust.
Rates are MB/s for byte workloads and ns/op for handshakes and varints.

| Workload | A ms | B ms | Δ ms (%) | Ref ms | Ref / B | Paired ref / B [min, P95] |
|---|---:|---:|---:|---:|---:|---:|
| bulk_1200 | 168.343 | 167.270 | -1.073 (-0.64%) | 169.737 | 1.01475 | 1.01139 [0.96495, 1.04536] |
| bulk_1452 | 157.321 | 155.211 | -2.110 (-1.34%) | 150.907 | 0.97227 | 0.97528 [0.94983, 0.98916] |
| datagram | 205.248 | 205.431 | +0.184 (+0.09%) | 240.196 | 1.16923 | 1.16939 [1.14618, 1.17712] |
| handshake_1000 | 519.830 | 518.186 | -1.644 (-0.32%) | 629.205 | 1.21425 | 1.21301 [1.20809, 1.22140] |
| handshake_200 | 105.768 | 105.954 | +0.186 (+0.18%) | 128.289 | 1.21080 | 1.21083 [1.20585, 1.22607] |
| packets | 457.042 | 453.148 | -3.894 (-0.85%) | 280.180 | 0.61830 | 0.62025 [0.61228, 0.62493] |
| varint | 201.957 | 198.545 | -3.412 (-1.69%) | 122.244 | 0.61570 | 0.61435 [0.60719, 0.61888] |

[Full measurements and stdout hashes](packages/quic/BENCHMARKS.md)

## QUIC v0.3.12

On Linux x86-64 with Pion `d73fd5ed`, median 64 MiB endpoint time fell
from 465.192 to 444.694 ms with multipath and from 420.815 to 404.702 ms
with one path. The single-path Rust reference took 400.935 and 399.269 ms
in those runs, respectively. Median time rose 0.07% for 1,000 handshakes
and 0.29% for 200. See [all workloads, changes and allocation counts](packages/quic/BENCHMARKS.md#quic-v0312).

## QUIC v0.3.11

On Linux x86-64 with Pion `aaef0a1c`, median 64 MiB endpoint time fell
from 659.098 to 614.124 ms with multipath and from 591.303 to 550.022 ms
with one path. The single-path Rust reference took 391.468 ms. Median
QUIC 1,452-byte bulk and DATAGRAM times fell 2.50% and 2.01%.
See [all workloads, individual changes and allocation counts](packages/quic/BENCHMARKS.md#quic-v0311).

## QUIC v0.3.10

2026-12-15. A is v0.3.9 at `e35a77ed`. B is v0.3.10 with the multipath primary
and CID caches and the new owned receive methods. Both use prebuilt Pion
`974cc451` in native release mode. The unchanged `iroh_endpoint` callers still
borrow their input buffers.

All three binaries per workload ran on CPU 0 of the same Linux x86_64 VM
(Intel Xeon 2.00 GHz, rustc 1.100.1, Go 1.27.5).
A temporary copy of `scripts/bench_compare.py` changed only the measured order.
After one warmup each, A and B alternated AB / BA for nine rounds, with the
reference rotating through the first, middle and last positions. Stdout matched
byte for byte across implementations and runs. Times show median / min / P95
in ms. Rates use decimal MB/s except for handshake and varint (ns/op). RSS
uses decimal MB. Each speedup divides the baseline time by the candidate time (B vs A
uses A/B) and reports the ratio of medians followed by the paired median
[min, P95]. P95 uses linear interpolation.

The endpoint driver transfers 64 or 32 MiB each way plus 20,000 datagrams
of 1,000 bytes. The Rust endpoint reference runs single path in all three rows.
Only Pion `endpoint_64m` exercises multipath. Rust noq-proto covers 64 MiB
bulk transfers at 1,200 and 1,452 byte UDP payloads, 50,000 echoes of 1,000
bytes and 1,000 handshakes with close. Go covers 4 million varint round trips
and 200,000 packet protection round trips at 1,191 bytes each.

| Workload | A ms | B ms | Ref ms | Rate A / B / Ref | Peak RSS MB A / B / Ref | SHA-256 prefix |
|---|---:|---:|---:|---:|---:|---|
| `endpoint_64m` | 734.39 / 701.78 / 1007.39 | 696.39 / 677.91 / 1258.24 | 377.12 / 361.50 / 531.51 | 209.99 / 221.45 / 408.93 | 6.65 / 6.66 / 16.57 | `e93724d73284` |
| `endpoint_single_64m` | 592.45 / 569.63 / 880.91 | 596.30 / 572.87 / 935.95 | 376.96 / 362.97 / 544.23 | 260.31 / 258.62 / 409.10 | 6.18 / 6.18 / 16.31 | `e93724d73284` |
| `endpoint_single_32m` | 339.54 / 323.74 / 619.85 | 339.24 / 326.95 / 589.28 | 210.55 / 202.28 / 318.47 | 256.55 / 256.78 / 413.71 | 6.18 / 6.18 / 15.91 | `c363c976489e` |
| `bulk_1200` | 196.90 / 178.23 / 314.30 | 188.38 / 177.23 / 335.40 | 170.18 / 156.30 / 286.14 | 340.84 / 356.25 / 394.35 | 17.97 / 17.97 / 18.15 | `4948d6ade60d` |
| `bulk_1452` | 168.75 / 163.54 / 185.31 | 165.08 / 162.68 / 168.44 | 140.51 / 137.79 / 152.30 | 397.69 / 406.51 / 477.62 | 16.07 / 16.07 / 17.77 | `4948d6ade60d` |
| `datagram` | 208.08 / 206.08 / 395.83 | 209.89 / 206.17 / 411.64 | 237.43 / 219.81 / 396.95 | 480.59 / 476.44 / 421.18 | 3.67 / 3.67 / 4.33 | `346feefa2d03` |
| `handshake` | 516.85 / 502.05 / 663.31 | 520.05 / 508.65 / 781.45 | 596.96 / 581.94 / 860.64 | 516846.89 / 520048.33 / 596957.70 | 3.28 / 3.28 / 4.19 | `70a320c5bdaf` |
| `varint` | 364.54 / 341.56 / 621.23 | 378.64 / 363.28 / 672.07 | 111.11 / 108.92 / 156.60 | 91.13 / 94.66 / 27.78 | 17.43 / 17.43 / 17.56 | `1e6a535c2e93` |
| `packets` | 490.58 / 481.44 / 758.80 | 491.01 / 478.43 / 804.46 | 274.31 / 261.36 / 454.01 | 485.54 / 485.12 / 868.36 | 2.88 / 3.01 / 7.63 | `0b1d9d2dbc9e` |

| Workload | B vs A | A vs Ref | B vs Ref |
|---|---:|---:|---:|
| `endpoint_64m` | 1.055× / 1.034 [0.749, 1.185] | 0.514× / 0.533 [0.364, 0.603] | 0.542× / 0.526 [0.306, 0.564] |
| `endpoint_single_64m` | 0.994× / 0.986 [0.747, 1.033] | 0.636× / 0.629 [0.607, 0.666] | 0.632× / 0.621 [0.492, 0.658] |
| `endpoint_single_32m` | 1.001× / 1.024 [0.573, 1.194] | 0.620× / 0.622 [0.340, 0.684] | 0.621× / 0.621 [0.359, 0.668] |
| `bulk_1200` | 1.045× / 1.006 [0.802, 1.074] | 0.864× / 0.858 [0.609, 1.028] | 0.903× / 0.883 [0.572, 0.957] |
| `bulk_1452` | 1.022× / 1.018 [0.997, 1.100] | 0.833× / 0.837 [0.726, 0.910] | 0.851× / 0.853 [0.819, 0.917] |
| `datagram` | 0.991× / 0.996 [0.874, 1.361] | 1.141× / 1.082 [0.733, 1.407] | 1.131× / 1.078 [0.929, 1.582] |
| `handshake` | 0.994× / 0.990 [0.698, 1.027] | 1.155× / 1.166 [1.109, 1.295] | 1.148× / 1.148 [0.805, 1.239] |
| `varint` | 0.963× / 0.915 [0.655, 1.362] | 0.305× / 0.317 [0.222, 0.371] | 0.293× / 0.292 [0.203, 0.347] |
| `packets` | 0.999× / 0.983 [0.893, 1.060] | 0.559× / 0.550 [0.486, 0.731] | 0.559× / 0.544 [0.470, 0.681] |

Six single-path 64 MiB A runs at each checkpoint gave median times (ms) before, between and after the two suites of 595.21 / 589.51 / 580.38.

The separate 64 MiB RC runs used `--profile=rc`, `PION_PROF_MODES=4`,
`PION_PROF_SAMPLE_RATE=1` and an unset `PION_RT_LIB`. The totals count
increments and decrements, including atomic operations. Function rows show
self counts. Zero means no attributed operations. The rows omit other
functions, so their changes need not sum to the total.

| RC inc + dec, including atomic | Multipath A → B | Single path A → B |
|---|---:|---:|
| `total` | 47,176,190 → 44,965,890 (-2,210,300, -4.69%) | 39,747,655 → 39,747,657 (+2, +0.00%) |
| `make_packet_raw` | 6,724,185 → 6,724,185 (+0, +0.00%) | 6,238,943 → 6,238,943 (+0, +0.00%) |
| `flush_path` | 2,342,009 → 2,342,009 (+0, +0.00%) | 2,328,217 → 2,328,217 (+0, +0.00%) |
| `mp_primary` | 1,794,846 → 0 (-1,794,846, -100.00%) | 0 → 0 |
| `mp_local_path` | 518,777 → 107,767 (-411,010, -79.23%) | 0 → 0 |
| `mp_route` | 617,668 → 1,160 (-616,508, -99.81%) | 0 → 0 |
| `store_slot` | 743,518 → 743,518 (+0, +0.00%) | 0 → 0 |
| `acknowledge` | 1,565,998 → 1,565,998 (+0, +0.00%) | 2,098,216 → 2,098,216 (+0, +0.00%) |
| `detect_loss` | 1,658,013 → 1,658,013 (+0, +0.00%) | 1,647,819 → 1,647,819 (+0, +0.00%) |

The multipath endpoint saved 38.00 ms at the median and 2,210,300 RC
operations (4.69%). Its P95 rose from 1,007.39 to 1,258.24 ms. The single-path
64 MiB median rose 3.85 ms and the 32 MiB median was nearly flat. Both bulk
medians improved. Datagram, handshake and packet protection medians were
slightly slower. Varint took 14.10 ms longer at the median, with paired
speedups spanning 0.655× to 1.362× (min to P95). This driver exercises
neither the receive methods nor the path scheduler. Baseline drift and wide
paired ranges limit conclusions about small changes.

### Initial results and single-path checks

The first build used separate send and ownership booleans. Its multipath check
also ran before matching a local CID in the packet decoder. The table preserves
this build's results against its own baseline. All nine stdout hashes matched
the final series.

| Workload | A ms | B ms | Ref ms | Rate A / B / Ref | Peak RSS MB A / B / Ref | SHA-256 prefix |
|---|---:|---:|---:|---:|---:|---|
| `endpoint_64m` | 709.48 / 690.34 / 1063.33 | 679.72 / 666.53 / 787.47 | 373.68 / 361.26 / 641.11 | 217.37 / 226.88 / 412.70 | 6.65 / 6.66 / 16.31 | `e93724d73284` |
| `endpoint_single_64m` | 592.49 / 573.73 / 829.64 | 589.65 / 573.29 / 896.79 | 378.99 / 358.36 / 640.08 | 260.29 / 261.54 / 406.92 | 6.18 / 6.18 / 16.30 | `e93724d73284` |
| `endpoint_single_32m` | 340.54 / 325.34 / 624.49 | 329.31 / 322.07 / 566.87 | 209.69 / 201.03 / 351.94 | 255.80 / 264.52 / 415.42 | 6.19 / 6.18 / 16.09 | `c363c976489e` |
| `bulk_1200` | 181.04 / 175.63 / 306.75 | 182.15 / 176.71 / 315.29 | 171.10 / 153.84 / 285.90 | 370.69 / 368.42 / 392.21 | 17.97 / 17.97 / 18.06 | `4948d6ade60d` |
| `bulk_1452` | 162.77 / 161.18 / 168.72 | 168.90 / 163.31 / 181.87 | 139.11 / 138.48 / 150.40 | 412.30 / 397.32 / 482.42 | 16.07 / 16.07 / 17.78 | `4948d6ade60d` |
| `datagram` | 221.62 / 207.87 / 406.16 | 222.81 / 207.16 / 394.39 | 227.27 / 219.16 / 396.12 | 451.22 / 448.81 / 440.01 | 3.67 / 3.67 / 4.19 | `346feefa2d03` |
| `handshake` | 523.33 / 502.42 / 737.66 | 521.35 / 505.16 / 706.86 | 596.21 / 580.01 / 879.98 | 523332.43 / 521353.62 / 596208.27 | 3.28 / 3.28 / 4.33 | `70a320c5bdaf` |
| `varint` | 359.21 / 343.05 / 610.01 | 350.88 / 339.13 / 626.00 | 110.72 / 109.43 / 140.34 | 89.80 / 87.72 / 27.68 | 17.43 / 17.43 / 17.56 | `1e6a535c2e93` |
| `packets` | 495.06 / 478.34 / 652.81 | 498.24 / 486.73 / 921.07 | 269.58 / 261.73 / 373.69 | 481.15 / 478.09 / 883.59 | 2.88 / 3.01 / 8.49 | `0b1d9d2dbc9e` |

| Workload | B vs A | A vs Ref | B vs Ref |
|---|---:|---:|---:|
| `endpoint_64m` | 1.044× / 1.046 [0.996, 1.364] | 0.527× / 0.532 [0.501, 0.680] | 0.550× / 0.545 [0.513, 0.865] |
| `endpoint_single_64m` | 1.005× / 0.994 [0.875, 1.067] | 0.640× / 0.645 [0.564, 0.944] | 0.643× / 0.657 [0.564, 0.936] |
| `endpoint_single_32m` | 1.034× / 1.038 [0.949, 1.166] | 0.616× / 0.605 [0.561, 0.808] | 0.637× / 0.634 [0.572, 0.807] |
| `bulk_1200` | 0.994× / 0.994 [0.898, 1.168] | 0.945× / 0.892 [0.767, 0.994] | 0.939× / 0.902 [0.795, 0.993] |
| `bulk_1452` | 0.964× / 0.976 [0.911, 1.002] | 0.855× / 0.859 [0.824, 0.909] | 0.824× / 0.847 [0.750, 0.892] |
| `datagram` | 0.995× / 0.980 [0.572, 1.115] | 1.025× / 1.035 [0.960, 1.531] | 1.020× / 1.051 [0.956, 1.097] |
| `handshake` | 1.004× / 1.010 [0.964, 1.116] | 1.139× / 1.166 [0.969, 1.307] | 1.144× / 1.158 [1.085, 1.283] |
| `varint` | 1.024× / 1.003 [0.961, 1.269] | 0.308× / 0.305 [0.215, 0.331] | 0.316× / 0.316 [0.207, 0.332] |
| `packets` | 0.994× / 0.982 [0.676, 1.017] | 0.545× / 0.539 [0.447, 0.623] | 0.541× / 0.538 [0.302, 0.562] |

Six single-path 64 MiB A runs at each checkpoint gave median times (ms) before, between and after the two suites of 585.08 / 588.14 / 594.30.

| RC inc + dec, including atomic | Multipath A → B | Single path A → B |
|---|---:|---:|
| `total` | 47,176,190 → 44,967,814 (-2,208,376, -4.68%) | 39,747,655 → 39,747,657 (+2, +0.00%) |
| `make_packet_raw` | 6,724,185 → 6,724,185 (+0, +0.00%) | 6,238,943 → 6,238,943 (+0, +0.00%) |
| `flush_path` | 2,342,009 → 2,342,009 (+0, +0.00%) | 2,328,217 → 2,328,217 (+0, +0.00%) |
| `mp_primary` | 1,794,846 → 0 (-1,794,846, -100.00%) | 0 → 0 |
| `mp_local_path` | 518,777 → 107,767 (-411,010, -79.23%) | 0 → 0 |
| `mp_route` | 617,668 → 1,160 (-616,508, -99.81%) | 0 → 0 |
| `store_slot` | 743,518 → 743,518 (+0, +0.00%) | 0 → 0 |
| `acknowledge` | 1,565,998 → 1,565,998 (+0, +0.00%) | 2,098,216 → 2,098,216 (+0, +0.00%) |
| `detect_loss` | 1,658,013 → 1,658,013 (+0, +0.00%) | 1,647,819 → 1,647,819 (+0, +0.00%) |

Four-way checks rotated the execution order for nine rounds after one warmup.
The first check isolated the multipath changes (T1), the owned API (T4) and
their initial combination. The last check compared the revised build with
a fresh A. Both used the same inputs and produced the same hashes as above.

| Check | Workload | A ms | Candidate ms | Candidate vs A |
|---|---|---:|---:|---:|
| T1 | bulk_1452 | 162.94 / 160.43 / 163.66 | 163.77 / 161.49 / 167.94 | 0.995× / 0.994 [0.959, 1.010] |
| T4 | bulk_1452 | 162.94 / 160.43 / 163.66 | 163.58 / 161.13 / 180.26 | 0.996× / 0.996 [0.894, 1.015] |
| Initial T1+T4 | bulk_1452 | 162.94 / 160.43 / 163.66 | 165.82 / 162.98 / 183.56 | 0.983× / 0.972 [0.888, 0.999] |
| T1 | datagram | 220.25 / 206.46 / 410.33 | 211.12 / 204.55 / 384.32 | 1.043× / 1.048 [0.918, 1.473] |
| T4 | datagram | 220.25 / 206.46 / 410.33 | 214.74 / 205.83 / 314.99 | 1.026× / 1.061 [0.933, 1.787] |
| Initial T1+T4 | datagram | 220.25 / 206.46 / 410.33 | 211.85 / 204.95 / 383.47 | 1.040× / 1.031 [0.908, 1.462] |
| T1 | packets | 493.10 / 478.84 / 913.75 | 566.50 / 548.81 / 882.44 | 0.870× / 0.869 [0.731, 1.504] |
| T4 | packets | 493.10 / 478.84 / 913.75 | 564.55 / 544.63 / 850.63 | 0.873× / 0.884 [0.464, 1.604] |
| Initial T1+T4 | packets | 493.10 / 478.84 / 913.75 | 497.65 / 484.52 / 861.86 | 0.991× / 0.999 [0.729, 1.476] |
| Revised | bulk_1452 | 173.99 / 165.60 / 274.55 | 163.45 / 159.96 / 279.25 | 1.065× / 1.021 [0.800, 1.107] |
| Revised | datagram | 213.78 / 206.20 / 419.52 | 209.15 / 205.07 / 317.93 | 1.022× / 1.029 [0.986, 1.864] |
| Revised | packets | 499.00 / 481.63 / 910.65 | 495.24 / 485.96 / 716.43 | 1.008× / 1.004 [0.980, 1.559] |

The initial combination lost all nine paired bulk rounds at 1,452 bytes.
The compiler passed the seventh argument on the stack. A six-argument
integer variant reached 0.995× paired on this workload but only 0.879× on
packets. The revised build passes one receive mode in a register, checks
multipath only on a local CID miss in the decoder and shares the eight-byte
CID comparison. The packet protection driver never calls the receive methods.
Its timing varied with code placement even when the disassembled protection
and benchmark routines matched after address normalization. The measurements
cannot isolate the cost of the stack argument alone.

## QUIC v0.3.9

2026-12-15. A is v0.3.8 (`76b30a77`), B is v0.3.9. Both use the same prebuilt
Pion `974cc451` with native `--release`. The lossless in-memory driver is
`packages/quic/bench/pion`. For the hybrid workload only, both copies restrict
both peers to X25519MLKEM768 and take a 64-byte client seed from the counter stream.

Each series uses an idle cloud Linux x86_64 VM and `scripts/bench_compare.py` with one
warmup per binary and alternating AB / BA order. SHA-256 prefixes identify stdout
that matched across binaries and runs. Times are median / min / p95 in ms.
Δ compares medians (B/A − 1). Paired Δ reports median / min / p95 of each round's
B/A − 1. Negative values mean less time. Rates are ns/op for echoes and handshakes
and MB/s for bulk. RSS uses decimal MB.

10 rounds on Intel(R) Xeon(R) CPU @ 2.00GHz. One-minute load sampled before and after each workload ranged from 0.65 to 0.78.

| Workload | A ms | B ms | Δ | Paired Δ | Rate A → B | Peak RSS MB A → B | SHA-256 |
|---|---:|---:|---:|---:|---:|---:|---|
| 50,000 × 1,000 B echoes | 240.27 / 224.90 / 457.36 | 236.15 / 214.22 / 425.64 | -1.72% | -2.13% / -13.97% / +22.64% | 4805.47 → 4722.92 | 3.54 → 3.67 | `346feefa2d03` |
| 500 X25519 | 294.64 / 280.54 / 469.19 | 295.49 / 277.45 / 454.72 | +0.29% | -1.71% / -6.46% / +32.56% | 589280.43 → 590984.70 | 3.28 → 3.28 | `b513abd57f84` |
| 500 X25519MLKEM768 | 407.54 / 383.17 / 559.59 | 398.75 / 388.33 / 543.84 | -2.16% | -2.62% / -11.58% / +15.09% | 815074.00 → 797499.18 | 3.41 → 3.28 | `b513abd57f84` |
| 64 MiB, MTU 1452 | 188.11 / 178.80 / 199.70 | 187.22 / 175.47 / 196.49 | -0.47% | -3.11% / -11.40% / +8.20% | 356.76 → 358.45 | 16.07 → 16.07 | `4948d6ade60d` |

30 rounds on Intel(R) Xeon(R) CPU @ 2.00GHz. One-minute load sampled before and after each workload ranged from 0.51 to 0.86.

| Workload | A ms | B ms | Δ | Paired Δ | Rate A → B | Peak RSS MB A → B | SHA-256 |
|---|---:|---:|---:|---:|---:|---:|---|
| 50,000 × 1,000 B echoes | 232.25 / 221.94 / 418.74 | 217.51 / 209.71 / 406.16 | -6.34% | -6.42% / -45.54% / +4.74% | 4644.91 → 4350.27 | 3.54 → 3.67 | `346feefa2d03` |
| 500 X25519 | 280.82 / 272.77 / 434.57 | 287.27 / 276.20 / 409.60 | +2.29% | +1.57% / -17.72% / +6.26% | 561648.15 → 574535.20 | 3.28 → 3.28 | `b513abd57f84` |
| 500 X25519MLKEM768 | 397.74 / 374.21 / 641.53 | 398.92 / 379.97 / 620.56 | +0.30% | -0.01% / -14.36% / +19.05% | 795479.36 → 797841.86 | 3.41 → 3.41 | `b513abd57f84` |
| 64 MiB, MTU 1452 | 208.07 / 198.06 / 364.75 | 198.05 / 191.66 / 329.41 | -4.82% | -4.60% / -29.76% / +6.93% | 322.52 → 338.85 | 16.07 → 16.19 | `4948d6ade60d` |

Separate native x86-64 `--profile=alloc,rc` runs count managed allocations and RC
increments and decrements, including atomic ones. QUIC columns sum self counts for
functions in the `quic` package. Process totals include the driver and dependencies.

| Workload | QUIC allocations A → B | QUIC RC A → B | Process allocations A → B | Process RC A → B |
|---|---:|---:|---:|---:|
| 50,000 × 1,000 B echoes | 1,128,905 → 779,187 (-30.98%) | 13,506,631 → 10,847,446 (-19.69%) | 1,135,093 → 785,375 (-30.81%) | 15,289,153 → 12,630,445 (-17.39%) |
| 500 X25519 | 405,023 → 403,523 (-0.37%) | 2,686,024 → 2,610,024 (-2.83%) | 1,108,639 → 1,107,139 (-0.14%) | 4,745,705 → 4,670,205 (-1.59%) |
| 500 X25519MLKEM768 | 445,023 → 443,023 (-0.45%) | 2,945,024 → 2,859,524 (-2.90%) | 1,165,139 → 1,163,139 (-0.17%) | 5,054,205 → 4,969,205 (-1.68%) |
| 64 MiB, MTU 1452 | 676,455 → 628,326 (-7.11%) | 7,525,412 → 6,609,785 (-12.17%) | 678,028 → 629,899 (-7.10%) | 8,399,068 → 7,483,443 (-10.90%) |

The fixed-size echo workload reuses private copies after transmission. The pool
retains up to 64 payloads per connection until reuse or close. A length mismatch
takes the ordinary copying path. Applications with varying sizes may see smaller gains.

Echo and bulk paired medians improved in both series. X25519 changed direction
between series and took 1.57% longer by the 30-round paired median. Hybrid
handshakes were nearly flat in that series. These samples do not establish a
handshake speedup or rule out a small slowdown.

## crypto v0.8.4

2026-12-15. A is crypto v0.8.3 (`2de3eabd`), B is crypto v0.8.4. Both use the same prebuilt Pion
`974cc451` with native `--release`. The `crypto` driver `packages/crypto/bench/pion_bench` gains a
`blake3_derive` mode (1,000,000 `blake3_derive_key` calls with a 26-byte context and 32 bytes of
key material); the A binary was built from the A sources with that driver file copied in, so both
run the same loop. `mesh 2000` is the `iroh_endpoint` circuit-router workload, whose circuit ids
are `blake3_derive_key` outputs.

One series on an idle cloud Linux x86_64 VM (Intel(R) Xeon(R) CPU @ 2.20GHz, 12 vCPUs) with
`scripts/bench_compare.py`: one warmup per binary, then 9 rounds in alternating AB / BA order.
SHA-256 prefixes identify stdout that matched across binaries and runs. Times are median / min /
p95 in ms. Δ compares medians (B/A − 1). Paired Δ reports median / min / p95 of each round's
B/A − 1. Negative values mean less time. Rates are ns/op. RSS uses decimal MB. One-minute load
sampled before and after each workload ranged from 1.46 to 1.79.

| Workload | A ms | B ms | Δ | Paired Δ | Rate A → B | Peak RSS MB A → B | SHA-256 |
|---|---:|---:|---:|---:|---:|---:|---|
| 1,000,000 × `blake3_derive_key` (32 B) | 4300.59 / 4289.56 / 4360.12 | 1186.19 / 1183.97 / 1189.03 | -72.42% | -72.43% / -72.87% / -72.31% | 4300.59 → 1186.19 | 1.84 → 1.84 | `e375ea7357b7` |
| `iroh_endpoint` `mesh 2000` | 461.22 / 459.81 / 470.63 | 461.98 / 458.26 / 464.41 | +0.17% | -0.16% / -2.07% / +0.84% | 230611.32 → 230991.92 | 5.24 → 5.24 | `a7f03f53ed04` |

Separate native x86-64 `--profile=alloc,rc` runs count managed allocations and RC increments and
decrements, including atomic ones. `crypto` columns sum self counts for functions in that package;
process totals include the driver and dependencies.

| Workload | `crypto` allocations A → B | `crypto` RC A → B | Process allocations A → B | Process RC A → B |
|---|---:|---:|---:|---:|
| 1,000,000 × `blake3_derive_key` | 24,000,002 → 3,000,002 (-87.50%) | 36,000,001 → 4,000,001 (-88.89%) | 24,000,009 → 3,000,009 (-87.50%) | 44,000,011 → 5,000,011 (-88.64%) |
| `mesh 2000` | 11,760 → 1,470 (-87.50%) | 21,070 → 1,960 (-90.70%) | 7,436,030 → 7,425,740 (-0.14%) | 28,982,470 → 28,963,360 (-0.07%) |

What changed:
- `blake3`, `blake3_xof`, `blake3_keyed`, `blake3_derive_key` and `blake3_derive_key_xof` hash an
  input of at most 1,024 bytes (one chunk, so no chaining-value stack) in two scratch arrays of 24
  and 16 words instead of building a streaming `Blake3Hasher` (key, chaining value, block words,
  output words, a 64-byte buffer and a 432-word stack). `derive_key` with a context of at most
  1,024 bytes reads the context string in place and runs both passes in the same two arrays. The
  keyed and derive-key paths zero both arrays before returning, as `wipe` did before.
- `Blake3Hasher` records the highest stack depth it reached; `wipe` and `reset` clear only the
  stack words below it (all words above it were never written) and clear the other arrays in
  separate loops, instead of 432 iterations with four range checks each.

The `blake3_derive_key` row is where the change shows: 3.63x the calls per second, 3 allocations
and 5 RC operations per call instead of 24 and 44. `mesh 2000` did not get faster: at A, its 2,000
rounds call `blake3_derive_key` 490 times in total, so `wipe` was a negligible share of that run;
the paired median is -0.16%, inside the spread of the series.

## iroh_endpoint v0.3.6

A is `bb612e91`. B pairs quic 0.3.13 with iroh_endpoint 0.3.6. Both used
Pion `d73fd5ed` on one Linux x86-64 Xeon VM with one warmup and nine
interleaved rounds. Ratios divide elapsed times.
Single-path 64 MiB finished ahead of Rust in all nine rounds. At 32 MiB
it took 1.207 ms longer by median. Multipath 64 MiB took 35.684 ms longer
than the single-path Rust reference. All three immediate-driver medians fell.

The transfer sends 32 or 64 MiB each way plus 20,000 datagrams of
1,000 bytes. Pion establishes a relay connection and migrates to UDP.
The default keeps multipath enabled. The single-path variant disables it.
Rust uses one path and models migration by changing the address.
The batch driver uses `drain_outputs`, `ingest_udp_owned` and `flush`.
The compatibility driver uses `poll_output` and borrowed `handle_udp` on
both revisions. Each driver has a separate Rust measurement. Rates are MB/s.

| Workload | A ms | B ms | Δ ms (%) | Ref ms | Ref / B | Paired ref / B [min, P95] |
|---|---:|---:|---:|---:|---:|---:|
| endpoint_64m | 443.645 | 425.513 | -18.132 (-4.09%) | 389.829 | 0.91614 | 0.91622 [0.89761, 0.95486] |
| endpoint_64m_compat | 627.667 | 613.137 | -14.530 (-2.31%) | 384.371 | 0.62689 | 0.62870 [0.62214, 0.63628] |
| endpoint_single_32m | 230.867 | 222.677 | -8.191 (-3.55%) | 221.470 | 0.99458 | 0.99659 [0.97871, 1.01638] |
| endpoint_single_32m_compat | 307.264 | 302.949 | -4.315 (-1.40%) | 219.623 | 0.72495 | 0.72374 [0.70922, 0.73898] |
| endpoint_single_64m | 403.473 | 387.426 | -16.048 (-3.98%) | 390.689 | 1.00842 | 1.01335 [1.00112, 1.02450] |
| endpoint_single_64m_compat | 535.997 | 527.492 | -8.506 (-1.59%) | 387.190 | 0.73402 | 0.73523 [0.71992, 0.74526] |

[Full measurements and stdout hashes](packages/iroh_endpoint/BENCHMARKS.md)

## `iroh_endpoint` v0.3.5

The benchmark transfers the output array with `drain_outputs()`, gives each UDP
packet to `ingest_udp_owned` and calls `flush` once per nonempty UDP batch.
The previous driver calls `poll_output` and `handle_udp_owned` once per packet.
The new receive path remembers the last live client CID. Server events reuse the
connection for consecutive data, writable and transmit events on the same handle.
Existing immediate UDP entry points retain their dispatch code.

### Method

The two component comparisons ran on one Linux x86_64 Intel Xeon 2.20 GHz
VM. The final comparison ran on another VM with the same CPU model. Both
had 12 logical CPUs. Each timing run pinned every release binary to CPU 0. Pion uses compiler `aaef0a1c` and
`quic` 0.3.11. A is `9b9d840c` (0.3.4). B_compat uses the new library with
the unchanged A driver. B_batch uses both new APIs. The Rust reference uses
rustc 1.100.0, locked `noq-proto` 1.7.0, fat LTO and one codegen unit.
Pion uses an in-memory relay and Disco. Rust models migration by changing
the client address seen by the server. Both transfer the named stream size
in each direction and send 20,000 datagrams of 1,000 bytes after migration.
Only the Pion multipath workload maintains a validated relay backup. Compare
single-path results for equivalent path management.

The timing tables use `scripts/bench_compare.py` with one warmup per build. All stdout
digests matched within each workload. Time ratios divide each row by the first
build for that workload. Paired ratios divide samples from the same round before
taking the median, minimum and linearly interpolated p95. Lower time ratios
are better. MB is decimal. Transfer rates include both streams and datagrams.
Demux reports ns per packet over 20 million packets and mesh reports ns per
round over 2,000 rounds. RSS is the largest measured process peak.

### Final comparison

Nine measured rounds alternate table order and reverse table order. The temporary
runner changes only the measured order from cyclic rotation to forward/reverse.
The two demux workloads and mesh compare the old and new Pion binaries.
Batching decreased median transfer time by 24.47–24.88% against A. The
unchanged driver also ran 0.32–1.06% faster by median. Rust remained faster
on all three transfers. On the 64 MiB workloads, batching cut RC operations
by 35.30% and 34.15%. Multipath backing allocations fell by 62,400 while
their cumulative size grew by 0.454 MB (0.10%).

| Transfer | B_compat vs A | B_batch vs A | B_batch vs Rust | B_batch / Rust time | Paired median [min, p95] |
|---|---:|---:|---:|---:|---:|
| `endpoint_64m` | -0.52% | -24.88% | +69.55 ms (+17.76%) | 1.1776 | 1.1776 [1.1631, 1.2005] |
| `endpoint_single_64m` | -0.32% | -24.47% | +19.33 ms (+4.88%) | 1.0488 | 1.0533 [1.0267, 1.0665] |
| `endpoint_single_32m` | -1.06% | -24.52% | +17.06 ms (+7.75%) | 1.0775 | 1.0779 [1.0479, 1.0842] |

| Workload | Build | Median / min / p95 ms | Δ ms (%) | Median ratio | Paired median [min, p95] | MB/s or ns/op | Peak RSS MB |
|---|---|---:|---:|---:|---:|---:|---:|
| `demux` | A | 219.22 / 217.59 / 221.68 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 10.961 | 6.029 |
| `demux` | B_batch | 216.61 / 215.40 / 221.00 | -2.61 (-1.19%) | 0.9881 | 0.9899 [0.9843, 1.0003] | 10.831 | 6.029 |
| `demux_slab` | A | 231.62 / 231.29 / 232.06 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 11.581 | 8.126 |
| `demux_slab` | B_batch | 211.25 / 211.12 / 211.53 | -20.37 (-8.80%) | 0.9120 | 0.9128 [0.9101, 0.9145] | 10.562 | 8.126 |
| `endpoint_64m` | A | 613.89 / 610.54 / 617.05 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 251.216 | 6.480 |
| `endpoint_64m` | B_compat | 610.69 / 606.78 / 620.64 | -3.20 (-0.52%) | 0.9948 | 0.9924 [0.9888, 1.0107] | 252.532 | 6.500 |
| `endpoint_64m` | B_batch | 461.18 / 455.28 / 470.14 | -152.71 (-24.88%) | 0.7512 | 0.7490 [0.7445, 0.7673] | 334.402 | 6.050 |
| `endpoint_64m` | Rust | 391.62 / 388.73 / 393.97 | -222.26 (-36.21%) | 0.6379 | 0.6371 [0.6315, 0.6419] | 393.791 | 16.179 |
| `endpoint_single_32m` | A | 314.10 / 310.45 / 315.42 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 277.331 | 6.038 |
| `endpoint_single_32m` | B_compat | 310.76 / 308.40 / 313.99 | -3.34 (-1.06%) | 0.9894 | 0.9913 [0.9821, 1.0009] | 280.311 | 6.038 |
| `endpoint_single_32m` | B_batch | 237.09 / 235.21 / 238.85 | -77.01 (-24.52%) | 0.7548 | 0.7567 [0.7488, 0.7637] | 367.407 | 5.976 |
| `endpoint_single_32m` | Rust | 220.03 / 217.19 / 224.70 | -94.07 (-29.95%) | 0.7005 | 0.7011 [0.6915, 0.7192] | 395.896 | 16.114 |
| `endpoint_single_64m` | A | 549.99 / 544.42 / 554.64 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 280.400 | 6.038 |
| `endpoint_single_64m` | B_compat | 548.22 / 542.46 / 552.59 | -1.77 (-0.32%) | 0.9968 | 0.9937 [0.9863, 1.0069] | 281.304 | 6.038 |
| `endpoint_single_64m` | B_batch | 415.41 / 412.16 / 421.69 | -134.58 (-24.47%) | 0.7553 | 0.7569 [0.7459, 0.7655] | 371.242 | 5.976 |
| `endpoint_single_64m` | Rust | 396.08 / 390.45 / 405.85 | -153.91 (-27.98%) | 0.7202 | 0.7158 [0.7101, 0.7387] | 389.355 | 16.470 |
| `mesh` | A | 368.99 / 363.58 / 370.43 | +0.00 (+0.00%) | 1.0000 | 1.0000 [1.0000, 1.0000] | 184493.738 | 5.374 |
| `mesh` | B_batch | 367.58 / 363.74 / 369.65 | -1.41 (-0.38%) | 0.9962 | 0.9942 [0.9844, 1.0078] | 183790.498 | 5.374 |

- `demux` · `805c399d373c82b0b0c6a8b6b099d024df60be8518e40d15e7ef777687cada23`
- `demux_slab` · `805c399d373c82b0b0c6a8b6b099d024df60be8518e40d15e7ef777687cada23`
- `endpoint_64m` · `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48`
- `endpoint_single_32m` · `c363c976489e19b660185ecec30c5697a703d7528a23d702e5d0a1f2e3f14e8b`
- `endpoint_single_64m` · `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48`
- `mesh` · `a7f03f53ed04a7041c12b1f27fefd441cb9ec2e86a18b7881662b31e51963b61`

### Allocation and reference counts

Separate whole-process builds use `--profile=alloc` with `PION_PROF_MODES=2`
and `--profile=rc` with `PION_PROF_MODES=4`. Both unset `PION_RT_LIB`.
Backing and managed MB count cumulative bytes divided by 1,000,000.
RC operations sum increments, decrements and destructions. Changes use A
as the reference. Each stream is 64 MiB.

| Workload | Build | Backing MB | Backing allocations | Managed objects | Managed MB | RC operations |
|---|---|---:|---:|---:|---:|---:|
| multipath | A | 458.763127 | 363,988 | 2,478,077 | 148.112600 | 35,387,679 |
| multipath | B_compat | 458.763127 (+0.000000, +0.0000%) | 363,988 (+0, +0.0000%) | 2,478,075 (-2, -0.0001%) | 148.112648 (+0.000048, +0.0000%) | 34,212,589 (-1,175,090, -3.3206%) |
| multipath | B_batch | 459.216895 (+0.453768, +0.0989%) | 301,588 (-62,400, -17.1434%) | 1,964,650 (-513,427, -20.7188%) | 120.717536 (-27.395064, -18.4961%) | 22,896,439 (-12,491,240, -35.2983%) |
| single | A | 458.502583 | 354,149 | 2,494,505 | 151.319816 | 32,191,347 |
| single | B_compat | 458.502583 (+0.000000, +0.0000%) | 354,149 (+0, +0.0000%) | 2,494,503 (-2, -0.0001%) | 151.319864 (+0.000048, +0.0000%) | 31,019,483 (-1,171,864, -3.6403%) |
| single | B_batch | 458.203329 (-0.299254, -0.0653%) | 295,492 (-58,657, -16.5628%) | 2,000,666 (-493,839, -19.7971%) | 126.525400 (-24.794416, -16.3854%) | 21,197,975 (-10,993,372, -34.1501%) |

### Unchanged controls

Disassembly of A and B_batch agrees for the functions below after removing
instruction addresses, replacing branch targets with symbols and offsets,
normalizing RIP-relative displacements and removing trailing alignment padding.
Entry addresses changed. These data do not establish the cause of any timing
difference. The control rows above include all measured samples.

| Function | A entry | B_batch entry | Instructions | Normalized SHA-256 |
|---|---:|---:|---:|---|
| `classify` | 0xccd89 | 0xccb99 | 92 | `4fa2973c0ac55a4bdc67ab3ff5c398add546e6e9c71401962769ceb55beb2526` |
| `classify_batch` | 0xcceb0 | 0xcccc0 | 366 | `f0ce5ff69446a4a82cb8114d19a1cfded636f195a42bdb2b33ad1e26beb16f7e` |
| `bench_demux` | 0xe6320 | 0xe63d0 | 231 | `fcd913d16485f38b6a67bb41df1f951e6c2190ad3ef0dfc365ed80bd06e59a2a` |
| `bench_demux_slab` | 0xe6690 | 0xe6740 | 639 | `26999f4c0170986a18ef17d1fa76d711a198777f7361e327717b6d3f85f02ec0` |
| `bench_mesh` | 0xe9090 | 0xe91c0 | 1394 | `bdc19ad169eb79b759e8b8c1f8b83264f89ec44e09b19c6b74fb16b7f67f2a59` |

See the [component comparisons](packages/iroh_endpoint/BENCHMARKS.md#component-measurements) for the queue, receive and lookup changes.

## `iroh_endpoint` v0.3.4

The Pion benchmark now hands the fresh UDP buffer from `poll_output()` to `handle_udp_owned`
once. This lets QUIC decrypt short packets in place. `handle_udp` still borrows its argument.
Both new builds transfer the relay segment copy to QUIC, saving the second copy. The unchanged
Rust driver feeds `BytesMut` to two single-path `noq-proto` 1.7.0 endpoints. Only Pion maintains
a validated relay backup in the multipath workload. The single-path rows disable that feature.
Demux and mesh do not use the new receive path.

- A runs 0.3.3 at `aed8e3c9`. B_borrowed runs 0.3.4 with A's driver. B_owned runs 0.3.4 with
  the new driver. All three use `crypto_accel` 0.1.15, `quic` 0.3.10 and Pion `974cc451` in release mode.
- Rust uses 1.100.1, the locked dependencies, release mode, fat LTO and one codegen unit.
- All four ran on the same Linux x86_64 machine (Intel Xeon 2.20 GHz, pinned to logical CPU 0). A temporary copy of
  `scripts/bench_compare.py` changed only the four-way rotation to forward/reverse order.
  Each workload ran once for warmup and nine times for measurement in table order on odd
  rounds and reversed on even rounds. Every stdout SHA-256 matched within each workload.
- The transfer rate counts both streams plus 20,000 datagrams of 1,000 bytes each. The other
  rows report ns per packet for demux and ns per router round for mesh. RSS is the maximum
  process peak across measured rounds. MB is decimal.

The owned driver reduced median time by 3.79% on multipath 64 MiB, 1.99% on single-path
64 MiB and 2.30% on single-path 32 MiB against A. The borrowed driver took 0.51%, 0.27%
and 0.35% longer respectively, with unchanged UDP and QUIC borrowed function bodies.
Rust remained faster on all three transfers.

The slab median rose 5.65% for B_borrowed and 0.13% for B_owned. All three Pion binaries
had the same 335 instructions in `classify_batch` after normalizing addresses and relocations
(SHA-256 `87e532164d76577cbe91791bbd6f7cac17fe2d74e7913d4dce26a3e423089a64`).
Its entry moved from 0xd7b10 in A to 0xd7b40 in B_borrowed and stayed at 0xd7b10 in B_owned.
That is consistent with layout sensitivity, though the comparison does not establish causality.

| Workload | Build | Median / min / p95 (ms) | MB/s or ns/op | Peak RSS (MB) |
| --- | ---: | ---: | ---: | ---: |
| `endpoint_64m` | A | 714.40 / 711.43 / 718.66 | 215.869 | 6.656 |
| `endpoint_64m` | B_borrowed | 718.05 / 710.47 / 726.49 | 214.772 | 6.656 |
| `endpoint_64m` | B_owned | 687.35 / 682.15 / 690.29 | 224.366 | 6.615 |
| `endpoint_64m` | Rust | 403.72 / 388.77 / 407.05 | 381.991 | 16.286 |
| `endpoint_single_64m` | A | 615.00 / 611.21 / 623.64 | 250.762 | 6.181 |
| `endpoint_single_64m` | B_borrowed | 616.64 / 615.07 / 621.29 | 250.095 | 6.177 |
| `endpoint_single_64m` | B_owned | 602.76 / 595.94 / 608.54 | 255.852 | 6.181 |
| `endpoint_single_64m` | Rust | 395.55 / 385.46 / 406.78 | 389.884 | 16.314 |
| `endpoint_single_32m` | A | 349.43 / 346.73 / 356.57 | 249.292 | 6.177 |
| `endpoint_single_32m` | B_borrowed | 350.63 / 347.61 / 356.42 | 248.435 | 6.181 |
| `endpoint_single_32m` | B_owned | 341.41 / 339.56 / 348.58 | 255.148 | 6.181 |
| `endpoint_single_32m` | Rust | 218.80 / 217.21 / 224.07 | 398.112 | 16.306 |
| `demux` | A | 264.10 / 258.92 / 265.58 | 13.205 | 6.291 |
| `demux` | B_borrowed | 243.07 / 239.78 / 243.90 | 12.153 | 6.291 |
| `demux` | B_owned | 265.13 / 258.25 / 266.54 | 13.257 | 6.291 |
| `demux` | Rust | 99.66 / 99.57 / 100.81 | 4.983 | 4.981 |
| `demux_slab` | A | 256.36 / 255.00 / 257.82 | 12.818 | 8.389 |
| `demux_slab` | B_borrowed | 270.85 / 270.29 / 274.49 | 13.543 | 8.389 |
| `demux_slab` | B_owned | 256.69 / 255.43 / 258.02 | 12.835 | 8.389 |
| `demux_slab` | Rust | 204.65 / 204.04 / 206.27 | 10.233 | 7.209 |
| `mesh` | A | 442.41 / 436.49 / 466.77 | 221203.261 | 5.636 |
| `mesh` | B_borrowed | 442.38 / 435.95 / 469.59 | 221188.062 | 5.505 |
| `mesh` | B_owned | 442.06 / 434.60 / 462.14 | 221030.677 | 5.505 |
| `mesh` | Rust | 602.05 / 599.30 / 608.91 | 301022.993 | 3.670 |

Each cell gives the ratio of median times, then the median [minimum, p95] of nine paired
time ratios. Above 1 means the denominator ran faster. B and O denote B_borrowed and B_owned.

| Workload | A/B | A/O | B/O | Rust/O |
| --- | ---: | ---: | ---: | ---: |
| `endpoint_64m` | 0.995× · 0.995 [0.981, 1.004] | 1.039× · 1.044 [1.031, 1.049] | 1.045× · 1.046 [1.035, 1.055] | 0.587× · 0.587 [0.569, 0.591] |
| `endpoint_single_64m` | 0.997× · 1.000 [0.986, 1.010] | 1.020× · 1.027 [1.006, 1.038] | 1.023× · 1.030 [1.011, 1.034] | 0.656× · 0.657 [0.642, 0.674] |
| `endpoint_single_32m` | 0.997× · 1.000 [0.990, 1.003] | 1.023× · 1.023 [1.005, 1.033] | 1.027× · 1.026 [1.007, 1.034] | 0.641× · 0.643 [0.621, 0.658] |
| `demux` | 1.087× · 1.087 [1.071, 1.094] | 0.996× · 0.999 [0.978, 1.016] | 0.917× · 0.918 [0.913, 0.934] | 0.376× · 0.377 [0.373, 0.386] |
| `demux_slab` | 0.946× · 0.945 [0.929, 0.953] | 0.999× · 0.999 [0.992, 1.005] | 1.055× · 1.055 [1.052, 1.066] | 0.797× · 0.796 [0.792, 0.807] |
| `mesh` | 1.000× · 0.999 [0.986, 1.023] | 1.001× · 0.999 [0.989, 1.038] | 1.001× · 1.004 [0.981, 1.022] | 1.362× · 1.368 [1.301, 1.389] |

Separate whole-process profiles include setup and use `--profile=alloc` and `--profile=rc`
with `PION_RT_LIB` unset and `PION_PROF_MODES` set to 2 and 4 respectively. RC counts include
increments, decrements and destructions. Changes are relative to A. Backing bytes count cumulative
allocations, not peak live memory.
For the two 64 MiB workloads, B_owned added 206,648 and 205,205 increments respectively.
Destructions fell by the same counts and decrements stayed unchanged.

| Workload | Build | Backing bytes | Backing allocations | Managed objects | Managed bytes | RC operations |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `endpoint_64m` | A | 627,770,496 | 788,401 | 3,431,886 | 187,922,760 | 48,397,757 |
| `endpoint_64m` | B_borrowed | 627,731,037 (-39,459, -0.0063%) | 787,264 (-1,137, -0.1442%) | 3,430,749 (-1,137, -0.0331%) | 187,868,192 (-54,568, -0.0290%) | 48,397,757 (+0, +0.0000%) |
| `endpoint_64m` | B_owned | 466,301,064 (-161,469,432, -25.7211%) | 581,753 (-206,648, -26.2110%) | 3,225,238 (-206,648, -6.0214%) | 178,003,664 (-9,919,096, -5.2783%) | 48,397,757 (+0, +0.0000%) |
| `endpoint_single_64m` | A | 627,605,717 | 780,810 | 3,297,643 | 184,674,800 | 43,045,281 |
| `endpoint_single_64m` | B_borrowed | 627,605,254 (-463, -0.0001%) | 780,800 (-10, -0.0013%) | 3,297,633 (-10, -0.0003%) | 184,674,328 (-472, -0.0003%) | 43,045,281 (+0, +0.0000%) |
| `endpoint_single_64m` | B_owned | 466,208,555 (-161,397,162, -25.7163%) | 575,605 (-205,205, -26.2810%) | 3,092,438 (-205,205, -6.2228%) | 174,824,968 (-9,849,832, -5.3336%) | 43,045,281 (+0, +0.0000%) |

| Workload | Common stdout SHA-256 |
| --- | ---: |
| `endpoint_64m` | `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48` |
| `endpoint_single_64m` | `e93724d73284e05220ecd845fa22074f0b02facb0ee8102726f1a13dce6c2a48` |
| `endpoint_single_32m` | `c363c976489e19b660185ecec30c5697a703d7528a23d702e5d0a1f2e3f14e8b` |
| `demux` | `805c399d373c82b0b0c6a8b6b099d024df60be8518e40d15e7ef777687cada23` |
| `demux_slab` | `805c399d373c82b0b0c6a8b6b099d024df60be8518e40d15e7ef777687cada23` |
| `mesh` | `a7f03f53ed04a7041c12b1f27fefd441cb9ec2e86a18b7881662b31e51963b61` |

## `iroh_endpoint` v0.3.3

Linux x86_64, Intel(R) Xeon(R) CPU @ 2.00GHz. Each process ran on logical CPU 1. One-minute load at the start of each series ranged from 0.53 to 0.99. The reading after the last series was 1.04.
A is 0.3.2 at `2355eda2`, B is 0.3.3. Both use `crypto` 0.8.4, `quic` 0.3.9, `crypto_accel` 0.1.13
and Pion `974cc451` in release mode. R uses Rust 1.100.1 in release mode with fat LTO and one codegen unit.
The endpoint reference uses two single-path `noq-proto` 1.7.0 endpoints. The single-path rows compare
the same migration work. The multipath rows keep a validated backup relay path on the Pion side.

`packages/iroh_endpoint/bench/bench_compare.py --prebuilt-dir` ran B against A and separately
against R with one warmup and nine alternating rounds per pair. In the first series the reference
slot ran A with the same arguments as B, including `endpoint-single`. All stdout SHA-256 digests
matched across both series for each workload. Ratios divide the reference time by B's time.
The first ratio uses the two medians. The second uses the nine within-round ratios.

| Workload | A/B | Paired median [min, p95] | R/B | Paired median [min, p95] |
| --- | ---: | ---: | ---: | ---: |
| `demux` | 1.043× | 1.025 [0.999, 1.122] | 0.395× | 0.396 [0.361, 0.443] |
| `demux_slab` | 1.204× | 1.149 [0.576, 1.218] | 0.564× | 0.720 [0.434, 0.864] |
| `mesh` | 1.051× | 1.055 [0.941, 1.075] | 1.368× | 1.379 [0.792, 1.848] |
| `endpoint_32m` | 1.016× | 1.006 [0.965, 1.334] | 0.496× | 0.496 [0.348, 0.533] |
| `endpoint_single_32m` | 0.962× | 0.962 [0.613, 1.026] | 0.567× | 0.593 [0.562, 0.646] |
| `endpoint_64m` | 1.026× | 1.021 [0.631, 1.135] | 0.516× | 0.513 [0.317, 0.537] |
| `endpoint_single_64m` | 1.002× | 0.984 [0.662, 1.021] | 0.617× | 0.610 [0.590, 0.681] |

Each endpoint transfers 32 or 64 MiB each way plus 20,000 datagrams of 1,000 bytes.
Demux processes 20 million packets individually or in batches of 64. Mesh runs 2,000 rounds on 24 nodes.
Rates are MB/s for endpoint rows and ns/op for the others. B appears once per series.

| Workload | Series | Median / min / p95 (ms) | Rate | Peak RSS (MiB) |
| --- | --- | ---: | ---: | ---: |
| `demux` | A | 248.12 / 242.51 / 260.97 | 12.41 | 6.00 |
| `demux` | B vs A | 237.82 / 228.64 / 249.00 | 11.89 | 6.00 |
| `demux` | R | 93.97 / 91.32 / 104.57 | 4.70 | 4.62 |
| `demux` | B vs R | 238.20 / 231.37 / 251.77 | 11.91 | 6.00 |
| `demux_slab` | A | 305.27 / 288.74 / 589.10 | 15.26 | 7.88 |
| `demux_slab` | B vs A | 253.61 / 248.08 / 517.06 | 12.68 | 7.88 |
| `demux_slab` | R | 195.74 / 191.17 / 386.22 | 9.79 | 6.88 |
| `demux_slab` | B vs R | 347.17 / 249.64 / 524.49 | 17.36 | 7.88 |
| `mesh` | A | 449.72 / 430.68 / 454.19 | 224860.11 | 5.25 |
| `mesh` | B vs A | 427.97 / 417.81 / 454.89 | 213985.67 | 5.25 |
| `mesh` | R | 576.70 / 564.55 / 952.00 | 288351.62 | 3.50 |
| `mesh` | B vs R | 421.58 / 409.51 / 738.57 | 210787.98 | 5.25 |
| `endpoint_32m` | A | 425.81 / 402.96 / 748.89 | 204.57 | 6.14 |
| `endpoint_32m` | B vs A | 419.20 / 401.92 / 666.41 | 207.80 | 6.18 |
| `endpoint_32m` | R | 214.72 / 207.60 / 384.50 | 405.69 | 15.32 |
| `endpoint_32m` | B vs R | 432.70 / 404.42 / 779.03 | 201.32 | 6.13 |
| `endpoint_single_32m` | A | 352.47 / 342.51 / 679.58 | 247.14 | 5.76 |
| `endpoint_single_32m` | B vs A | 366.46 / 348.59 / 664.12 | 237.70 | 5.77 |
| `endpoint_single_32m` | R | 210.39 / 204.45 / 245.52 | 414.04 | 15.41 |
| `endpoint_single_32m` | B vs R | 371.18 / 345.86 / 392.31 | 234.68 | 5.76 |
| `endpoint_64m` | A | 769.20 / 746.66 / 1236.80 | 200.49 | 6.22 |
| `endpoint_64m` | B vs A | 749.45 / 721.94 / 1303.11 | 205.78 | 6.22 |
| `endpoint_64m` | R | 384.52 / 360.50 / 398.95 | 401.06 | 15.69 |
| `endpoint_64m` | B vs R | 744.77 / 733.04 / 1052.58 | 207.07 | 6.21 |
| `endpoint_single_64m` | A | 621.20 / 605.70 / 813.92 | 248.26 | 5.76 |
| `endpoint_single_64m` | B vs A | 619.77 / 605.64 / 1124.62 | 248.83 | 5.77 |
| `endpoint_single_64m` | R | 381.69 / 368.13 / 663.67 | 404.03 | 15.62 |
| `endpoint_single_64m` | B vs R | 618.30 / 594.89 / 1040.05 | 249.42 | 5.77 |

Separate `--profile=alloc,rc` runs include setup. RC counts use the profile diff total, including destruction.

| Workload | Managed objects A → B | Managed bytes A → B | Backing bytes A → B | RC operations A → B |
| --- | ---: | ---: | ---: | ---: |
| `demux` | 4,640 unchanged | 231,312 unchanged | 2,262,094 unchanged | 9,246 unchanged |
| `demux_slab` | 4,643 unchanged | 231,480 unchanged | 4,459,120 unchanged | 9,254 unchanged |
| `mesh` | 7,425,740 → 7,348,573 (-1.04%) | 386,543,680 → 382,222,328 (-1.12%) | 80,481,192 → 66,038,152 (-17.95%) | 36,389,082 → 35,475,940 (-2.51%) |
| `endpoint_32m` | 1,942,071 unchanged | 106,578,976 unchanged | 345,730,004 unchanged | 29,117,308 unchanged |
| `endpoint_single_32m` | 1,858,803 unchanged | 104,802,656 unchanged | 345,615,513 unchanged | 24,577,658 unchanged |

The slab loop validates both offsets and dispatches without calling `classify_at` per packet.
Scalar demux moved from 248.12 to 237.82 ms. Its classifier source is unchanged and the native
instructions differ only in the displacement of the bounds panic call. The timing difference
cannot be attributed to a classifier change. Slab results varied between series, with B at
253.61 ms against A and 347.17 ms against R. Single-path 32 MiB slowed from 352.47 to
366.46 ms (+3.97%). Single-path 64 MiB was nearly flat by median time, with a paired ratio of 0.984.

Endpoint dispatch removes redundant
map lookups and skips byte comparisons on identical path objects. Public events and queued outputs
retain their ownership. Mesh sizes temporary arrays up front and only rebuilds expired route lists
when an entry expires. Probe forwarding remains the largest managed allocation site.

## Folio image decoders: `ccitt` / `jbig2` / `jpeg2000` v0.1.1

On Linux x86-64 (Ryzen 7 PRO 8845HS), both Pion versions used `1c9c44f7d3`
in release mode. A is `c000fcb`, B is 0.1.1. Rust 1.100.1 used release builds
of hayro-ccitt 0.5.0, hayro-jbig2 0.4.0 and hayro-jpeg2000 0.5.0.
W is the last crate built for wasm32-wasip1 with simd128 under Node 24.22.1.
Native Rust's 9/7 float path produces different samples, so only W is the
byte-matched Rust reference for 9/7.

Each `scripts/bench_compare.py` run used one warmup and 21 interleaved
rounds under `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 3`.
One-minute load averages at the boundaries were 4.06, 4.06, 4.06, 3.82,
3.85 (codes, JBIG2, PDF 3 and PDF 4), then 19.42, 9.34, 8.21 (5/3 and 9/7).
The ratio divides each reference median by B. Δ compares B with A.

| Workload | A → B median (ms) | Δ time | Native Rust / B | W / B |
| --- | ---: | ---: | ---: | ---: |
| Group 4 codes ×200 | 11.592 → 7.259 | -37.38% | 1.172× | — |
| PDF 3 ×100 | 103.209 → 95.983 | -7.00% | 1.070× | — |
| PDF 4 ×100 | 111.735 → 100.213 | -10.31% | 1.111× | — |
| JBIG2 | 20.188 → 15.962 | -20.94% | 1.199× | — |
| 5/3 | 1299.910 → 674.656 | -48.10% | 1.004× | 1.365× |
| 9/7 | 157.560 → 122.808 | -22.06% | — | 1.880× |

| Workload | Build | Median / min / p95 (ms) | Input MB/s | Output MP/s | Peak RSS (MiB) |
| --- | --- | ---: | ---: | ---: | ---: |
| Group 4 codes ×200 | A | 11.592 / 11.103 / 12.709 | 47.00 | 35887.438 | 5.30 |
| Group 4 codes ×200 | A with B driver | 9.968 / 9.569 / 11.590 | 54.65 | 41732.291 | 3.14 |
| Group 4 codes ×200 | B | 7.259 / 6.895 / 7.705 | 75.05 | 57310.538 | 5.05 |
| Group 4 codes ×200 | Rust | 8.508 / 8.230 / 13.139 | 64.03 | 48893.433 | 2.88 |
| PDF 3 ×100 | A | 103.209 / 101.028 / 110.045 | 26.76 | 3554.071 | 7.12 |
| PDF 3 ×100 | A with B driver | 100.364 / 97.303 / 107.804 | 27.52 | 3654.810 | 6.21 |
| PDF 3 ×100 | B | 95.983 / 93.180 / 99.564 | 28.77 | 3821.631 | 4.30 |
| PDF 3 ×100 | Rust | 102.692 / 101.105 / 111.835 | 26.89 | 3571.978 | 3.82 |
| PDF 4 ×100 | A | 111.735 / 108.973 / 147.985 | 27.91 | 5973.002 | 10.25 |
| PDF 4 ×100 | A with B driver | 108.881 / 103.061 / 132.073 | 28.64 | 6129.578 | 6.42 |
| PDF 4 ×100 | B | 100.213 / 97.716 / 118.114 | 31.12 | 6659.740 | 8.24 |
| PDF 4 ×100 | Rust | 111.332 / 106.359 / 128.318 | 28.01 | 5994.618 | 4.51 |
| JBIG2 | A | 20.188 / 19.089 / 20.709 | 0.63 | 0.880 | 22.07 |
| JBIG2 | B | 15.962 / 15.227 / 16.921 | 0.80 | 1.113 | 13.19 |
| JBIG2 | Rust | 19.136 / 17.687 / 20.049 | 0.67 | 0.928 | 15.43 |
| 5/3 | A | 1299.910 / 1237.299 / 1688.370 | 4.72 | 2.420 | 57.11 |
| 5/3 | B | 674.656 / 639.416 / 972.771 | 9.10 | 4.663 | 57.12 |
| 5/3 | Rust | 677.084 / 640.068 / 845.911 | 9.06 | 4.646 | 81.09 |
| 5/3 | W | 920.908 / 855.597 / 1197.160 | 6.66 | 3.416 | 149.57 |
| 9/7 | A | 157.560 / 154.583 / 163.253 | 2.99 | 19.965 | 51.65 |
| 9/7 | B | 122.808 / 120.867 / 123.941 | 3.84 | 25.615 | 51.70 |
| 9/7 | W | 230.898 / 223.131 / 234.204 | 2.04 | 13.624 | 142.52 |
| 5/3 repeat | B | 646.535 / 633.848 / 659.469 | 9.49 | 4.866 | 57.06 |
| 5/3 repeat | Rust | 646.193 / 632.677 / 663.466 | 9.50 | 4.868 | 81.13 |

A further 21 alternating native-only 5/3 rounds (load 8.21 → 5.95) gave
0.999× with the same hash. Pooling all 42 measured samples for each
native build gives 654.705 ms for B and 655.526 ms for Rust (1.001×).

Separate release profiles with allocation and RC tracking include setup.
The Group 4 codes profile ran 2,000 iterations. Alternating change buffers
cut non-atomic increments from 3,212,002 to 12,002. JBIG2 symbol IDs grouped
by code length reduced backing allocations from 23.03 to 8.35 MB. JPEG 2000
uses a 64-bit code register, packed four-row context windows and a fused
5/3 lifting schedule. Its lossless managed allocations grew from 957,232 to
994,744 bytes with the new scratch tables.

The CCITT drivers print row count, consumed bytes and the entire bitmap in hex.
B writes hex to a pre-sized byte buffer. The control keeps A's decoder and
uses B's output code. With formatting held constant, decode plus output time
fell by 27.18%, 4.37% and 7.96% respectively. The three Group 4 inputs from
hayro-v0.9.0 use `k=-1`, no byte alignment, no EOL and EOB enabled.

- `codes_g4.bin` is 2,724 bytes at 5,200 × 400.
- `image_ccit_3.pdf` and `image_ccit_4.pdf` contribute their CCITTFaxDecode
  streams (27,619 bytes at 1,451 × 2,528 and 31,187 bytes at 2,336 × 2,857).
  These timings exclude PDF interpretation and rendering.
- `huffman_many_symbols.jbig2` is 12,780 bytes, page 0 at 163 × 109.
- The historical JPEG 2000 streams were unavailable. Both builds decoded
  the same new 2,048 × 1,536 RGB image with sinusoidal gradients and seeded
  ±12 noise. Run [generate.py](packages/jpeg2000/bench/generate.py) outside
  the checkout with Pillow 13.0.0. The lossless 5/3 and rate-20 lossy 9/7
  codestreams are 6,137,129 and 471,506 bytes. Only within-run comparisons
  use the same inputs.

Process startup is included. For file-output decoders, the measured wrapper
appends the lowercase SHA-256 of the complete output file and a newline to
the decoder's stdout. Every round matched these stdout hashes.

| Workload | SHA-256 |
| --- | --- |
| Group 4 codes ×200 | `72db33926d2d525a71d92f8d950c1b0190cccdd82e23fee8395191eba868f906` |
| PDF 3 ×100 | `9f4957766c1de66141090a3f8185cd3df762bd5ee6f74b6dd86fe18dfe795535` |
| PDF 4 ×100 | `314238e2ada75922f35e296731534fb107f17319c0d21400c2b87994c7eaa32a` |
| JBIG2 | `2e45873ff88e26ca895058fa952508976ba71ffe6d7e53e8748777dc52c44988` |
| 5/3 | `6da849162d30b1a2736149f4176e4f3813b063c4597c7f8b1633fb1857a8e176` |
| 9/7 | `9d8794e538159ae4e0c89b279b01d4f07adac700963b66108da0fca25a986ee9` |

Full upstream checks passed for 55 CCITT tests, 184 JBIG2 cases (183 exact,
401,109 matching bytes, one malformed-input tolerance check) and 224 JPEG 2000
cases (5,172,196 matching bytes against W). All three passed eight-thread
smoke tests with zero errors.

## Folio image decoders: `ccitt` / `jbig2` / `jpeg2000` v0.1.0

Linux x86-64 (AMD Ryzen 7 PRO 8845HS, shared host, load average 6–10 during the runs), `pionc` 974cc45155 `--release`,
Rust 1.100.1 `--release`, Node 24.22.1. Every timing below comes from `scripts/bench_compare.py` (one or two warmups,
strictly interleaved rounds) and its stdout SHA-256 matched across all implementations and rounds. Where a decoder
writes its output to a file, a wrapper prints the decoder's stdout followed by the SHA-256 of the decoded bytes, so
the checked stdout covers every output byte.

Correctness against the pinned Rust oracles on the full upstream suites (`hayro-v0.9.0` fixtures):

| Package | Oracle | Cases | Result |
| --- | --- | ---: | --- |
| `jpeg2000` | `hayro-jpeg2000 =0.5.0`, wasm32-wasip1 `+simd128` under Node (`bench/compare.py`) | 224 (208 streams + 16 non-default settings) | 224 / 224, 5,172,196 bytes identical |
| `jbig2` | `hayro-jbig2 =0.4.0` native (`bench/compare.py`) | 184 | 183 byte-exact + 1 decoder-tolerance check, 0 failures, 401,109 bytes |
| `ccitt` | hayro-ccitt 0.5.0 vectors in `upstream_test.pion` | 55 upstream tests | all pass |

`jpeg2000` on two 2048 × 1536 RGB codestreams written by Pillow 13.0.0 (OpenJPEG) from one seeded synthetic image
(sinusoidal gradients plus ±12 noise): `irreversible=False` (lossless 5/3, 6,132,741 bytes) and `irreversible=True`
at rate 20 (lossy 9/7, 471,820 bytes). One decode per process, output written to a temporary file and hashed.
`pion_main` is the decoder before this release's thread-safety change (main e35a77ed).

| Input | Decoder | Median (ms) | Min (ms) | p95 (ms) | Input MB/s | Output MP/s | Peak RSS | Pion vs it |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| lossless 5/3 | Pion | 1634.589 | 1252.416 | 1710.878 | 3.75 | 1.92 | 57.35 MiB | 1.00x |
| | Pion (main) | 1584.680 | 1224.649 | 1741.332 | 3.87 | 1.99 | 57.33 MiB | 0.97x |
| | Rust native | **855.940** | 699.921 | 1004.298 | 7.16 | 3.68 | 81.04 MiB | 0.52x |
| | Rust wasm32 (Node) | 1193.874 | 840.773 | 1295.196 | 5.14 | 2.63 | 148.69 MiB | 0.73x |
| lossy 9/7 | Pion | 188.814 | 172.170 | 231.307 | 2.50 | 16.66 | 53.38 MiB | 1.00x |
| | Pion (main) | **184.338** | 171.948 | 226.537 | 2.56 | 17.07 | 51.96 MiB | 0.98x |
| | Rust wasm32 (Node) | 272.633 | 217.461 | 342.248 | 1.73 | 11.54 | 144.12 MiB | **1.44x** |

Pion trails native Rust by 1.91x on the lossless stream and is 1.37x slower than the Rust wasm32 build there; on the
lossy stream it is 1.44x faster than the Rust wasm32 build. Rust native is left out of the lossy row: its 9/7
samples differ from the wasm32 canonical output (`fearless_simd` takes a different float path natively), so its
stdout hash does not match. Before / after this release, decoding in one process (bench driver repeat argument,
output discarded): lossy × 10 1784.676 vs 1787.682 ms median (11 rounds), lossless × 3 3895.443 vs 3928.745 ms; a
separate 21-round one-decode run gave 174.753 vs 178.346 ms. The thread-safety change is within noise.

`ccitt` and `jbig2` (Pion vs the Rust release build of the same hayro crate, 9 rounds):

| Workload | Pion median / min / p95 (ms) | Rust median / min / p95 (ms) | Input MB/s Pion / Rust | Output MP/s Pion / Rust | Peak RSS Pion / Rust | Pion vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `ccitt` upstream `codes_g4.bin` 5,200 × 400 Group 4, 200 decodes | 15.626 / 14.201 / 18.173 | **10.328** / 9.326 / 14.084 | 34.87 / 52.75 | 26622 / 40279 | 3.57 / 2.84 MiB | 0.66x |
| `jbig2` upstream `huffman_many_symbols.jbig2` (12,780 bytes) | 22.219 / 19.745 / 24.145 | **21.250** / 20.408 / 23.432 | 0.58 / 0.60 | — | 20.42 / 13.52 MiB | 0.96x |

Input MB/s is encoded bytes per second of wall time (for `ccitt`, the 2,724-byte stream × 200); output MP/s is decoded
pixels per second (`jbig2` reports bytes only). Times include process start-up.

Earlier pinned results for the two `ccitt` PDF images were 0.97x and 0.80x. All three packages publish with zero `@pion-mut-global`
lines in their `.pionsig` and pass an 8-thread `thread_smoke` (`wrong=0`).

## `tzdb` v0.1.1 vs jiff-tzdb 1.0.0

Linux x86_64, Pion `4dead7c2` Native `--release` for both versions, Rust 1.100.1
`--release` with LTO. All three binaries embed tzdata 2026f. Pion returns
fresh mutable TZif copies and Rust returns static slices. Exact Rust hits also
check the spelling. Walk includes sorting the Rust list by byte order. Each
miss tries both APIs. Cold measures process startup and one ignore-case hit.

Build the old benchmark from `07ae3ea0` and set `TZDB_PREVIOUS` to its executable.
Run `TZDB_SAMPLES=27 flock ~/.cache/shelf/.bench-cpu.lock taskset -c 3 sh packages/tzdb/bench/run_bench.sh 2000`.
The runner rotates all three binaries after one warmup per binary, with
1,196,000 queries per hot sample. Ignore-case and cold include a second
33-round run under the same lock, pooled with the first run.

Times are median / min / p95 in ms. The ns/op and peak RSS (MiB) columns list
0.1.0 / 0.1.1 / Rust in order. Ratios use the 0.1.1 median as denominator.

| Workload | Samples | 0.1.0 | 0.1.1 | Rust | ns/op | Peak RSS | Old/new | Rust/new |
| --- | ---: | --- | --- | --- | --- | --- | ---: | ---: |
| Exact | 27 | 226.192 / 197.885 / 281.132 | 106.494 / 72.606 / 126.362 | 179.274 / 139.947 / 216.227 | 189.12 / 89.04 / 149.89 | 1.96 / 1.95 / 2.16 | 2.12× | 1.68× |
| Ignore ASCII case | 60 | 320.281 / 278.754 / 364.191 | 149.750 / 111.827 / 172.875 | 158.023 / 136.262 / 183.042 | 267.79 / 125.21 / 132.13 | 1.97 / 1.96 / 2.12 | 2.14× | 1.06× |
| Unknown | 27 | 372.364 / 298.785 / 482.860 | 37.267 / 23.765 / 44.356 | 322.154 / 256.634 / 391.271 | 311.34 / 31.16 / 269.36 | 1.84 / 1.86 / 2.07 | 9.99× | 8.64× |
| Walk | 27 | 217.900 / 171.077 / 268.251 | 104.036 / 82.606 / 140.927 | 216.757 / 175.401 / 273.941 | 182.19 / 86.99 / 181.24 | 2.02 / 2.09 / 2.12 | 2.09× | 2.08× |
| Cold | 60 | 3.885 / 2.600 / 5.578 | 3.771 / 2.662 / 4.760 | 4.064 / 2.601 / 6.156 | 3885050.00 / 3770750.00 / 4064300.00 | 1.89 / 1.90 / 2.12 | 1.03× | 1.08× |

Stdout covers spelling and hit counts. Every measured run and warmup matched.

| Workload | SHA-256 |
| --- | --- |
| Exact | `d733a5069c8f218ae678ac9d77fe30870129392e956f607cbefc625eb3fe9310` |
| Ignore ASCII case | `199b96a11f915e96aaeb9f908963a2b559c28a280f458ea7dfbf8e723ad249ea` |
| Unknown | `baef87d6110329641cef8bf82b70801fb86bb7686a0aec0d14804c35eb255200` |
| Walk | `8f597a4017c26c51749dc1ec94e217db92c0ab26fd76cc8e30e3c2425c2e6d8f` |
| Cold | `14f1e2deef2d320e631dd2643fe192df46ed3f4c7a99ca5ad32050548931b464` |

The 2,048-slot table replaces a sorted index of 598 entries. Successful
lookups average 1.34 probes (maximum six). The lookup itself allocates
nothing before constructing the returned values. The concatenated TZif
payloads for all 598 names in byte order match 0.1.0 byte for byte
(SHA-256 `7c62f6b6b82400ef2174b607916c7d4df71fd21d313b6fe6bb1d090c32878326`).
The reference tests check 63,913 transitions against CPython zoneinfo.

| Bytes (release size probe) | 0.1.0 | 0.1.1 | Change |
| --- | ---: | ---: | ---: |
| `tzdb.bin` | 214,245 | 217,145 | +2,900 |
| Native ELF | 252,736 | 252,904 | +168 |
| Native `.rodata` | 224,576 | 227,456 | +2,880 |
| Wasm32 | 215,669 | 218,793 | +3,124 |
| Wasm32 gzip -9n | 66,792 | 67,444 | +652 |

## String similarity and Roaring bitmap

### String similarity

`strsim` 0.1.1 was measured separately from the Roaring rows. The runs were
Native release builds on Linux x86-64 (Intel Xeon Platinum 8581C, 8 vCPUs,
load average about 3, benchmark pinned to one core) with Pion
`4dead7c2780eacdf6dbba65759176e81909e1d0f` (the CI `PION_REV` at measurement time) against Rust
strsim 0.11.1 (`--release`, LTO). The benchmark runner used one warmup and
nine strictly interleaved measured rounds per implementation. All stdout
outputs matched by SHA-256.

Timing values are median / minimum / p95 in ms. Rate and peak RSS pairs are
Rust / Pion. The ratio is Rust median divided by Pion median.

| Workload | Rust ms | Pion ms | Rate (MB/s) | Peak RSS (MiB) | Ratio | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| levenshtein (ascii, 20k pairs x20) | 175.217 / 161.355 / 203.576 | 92.368 / 81.477 / 109.575 | 35.92 / 68.15 | 2.57 / 3.78 | 1.90x | `ed7b10996a139c86519e15cdea6c38234c7fccf51a25436984c46ca74ff06100` |
| damerau (ascii, 20k pairs x5) | 140.999 / 127.416 / 152.961 | 92.048 / 84.454 / 104.584 | 11.16 / 17.10 | 2.58 / 3.80 | 1.53x | `c3a42b4eb1f5ab7bc1f83af3e095bb959b268979b2660c4a9ebb0219e6dce202` |
| jaro_winkler (ascii, 20k pairs x20) | 257.196 / 227.251 / 277.419 | 145.180 / 131.309 / 157.429 | 24.47 / 43.36 | 2.58 / 3.79 | 1.77x | `960471da1aaeba2c3c3ff6873908d5c68e61cc68908b1cf9e3ed3474b4096e5d` |
| levenshtein (unicode, 20k pairs x20) | 177.994 / 163.945 / 203.950 | 126.908 / 112.291 / 147.933 | 39.03 / 54.74 | 2.73 / 3.93 | 1.40x | `4a50a3cc43acce71aa38e47de17cb9f13cb79a22dfac92672a9c6e41acc43d5f` |
| damerau (unicode, 20k pairs x5) | 131.346 / 123.510 / 138.104 | 60.893 / 55.783 / 68.891 | 13.22 / 28.52 | 2.70 / 3.91 | 2.16x | `bf693b44590f309ace3cf3d05e80ec773f0fe2e7133b0f0496eab370cc8ab2c2` |
| jaro_winkler (unicode, 20k pairs x20) | 242.207 / 227.999 / 255.358 | 184.453 / 174.396 / 191.734 | 28.68 / 37.66 | 2.78 / 3.93 | 1.31x | `eefe9320e046da2b1578e3983173d29d685a2f845dbad2e2c0d833e12d46e7a5` |

The 0.1.0 code was built with the same compiler and measured on the same host
just before 0.1.1 (five rounds; same corpora and checksums). Each version's
ratio is to the Rust median of its own run.

| Workload | 0.1.0 Pion ms | 0.1.1 Pion ms | 0.1.0 ratio | 0.1.1 ratio | Main change |
| --- | ---: | ---: | ---: | ---: | --- |
| levenshtein (ascii) | 321.493 | 92.368 | 0.56x | 1.90x | Myers bit-parallel (≤ 64 scalars), common prefix/suffix removal, one allocation |
| damerau (ascii) | 216.759 | 92.048 | 0.68x | 1.53x | Myers row step plus Zhao–Sahni transposition terms at candidate cells only |
| jaro_winkler (ascii) | 259.695 | 145.180 | 0.94x | 1.77x | Match bit vectors (≤ 64 scalars) |
| levenshtein (unicode) | 231.811 | 126.908 | 0.71x | 1.40x | Pattern decoded straight into the bit-vector table, text streamed |
| damerau (unicode) | 181.413 | 60.893 | 0.70x | 2.16x | As ASCII; non-ASCII scalars go through a hashed bit-vector table |
| jaro_winkler (unicode) | 220.721 | 184.453 | 1.09x | 1.31x | Single UTF-8 decode, bit vectors |

### Roaring bitmap

#### Roaring 0.1.3 on Pion `eddb5a0e`

A is 0.1.2 at `cb332355`, B is 0.1.3, and R is Rust 1.100.0 with
`roaring` 0.11.5 and LTO. Both Pion release builds used
`PION_REV = eddb5a0e`. On a shared Linux x86-64 Ryzen 7 PRO 8845HS,
`flock ~/.cache/shelf/.bench-cpu.lock taskset -c 5` ran
`scripts/bench_compare.py` with one warmup and 33 rotating triples per case.
The unchanged programs build both inputs from the same two seeds and run
100 operations or 5 million membership probes. Rust uses borrowed set
operators and checks its serialized length. Pion calls the bitmap methods
and writes an exactly sized buffer. Each serializer hashes the first 64
bytes and includes the full length in the checksum. All stdout SHA-256
hashes matched. Separate full-wire comparisons and cross-reads passed for
all three datasets and both upstream portable fixtures.

Cells give median/min/p95 ms · ns/op · MB/s · peak RSS in decimal MB.
MB/s normalizes all workloads to 100 copies of the first input's portable
size (432,628 / 1,049,608 / 904,180 bytes for sparse / dense / mixed).
For set operations and probes this measures normalized workload size. Each ratio is the geometric mean of paired process times
with throughput change and a two-sided 95% interval. For log ratios d,
the endpoints are exp(mean(d) ± 2.036933 × sd(d) / √33). A lower bound
above one favors B. Intervals describe individual cases on this shared host.

B led Rust in all 15 cases by the lower-bound criterion. The closest
estimate was sparse union at 1.1868×. Sparse serialization reached 1.2744×.
Compared with A, the five sparse gains ranged from 30.93% to 47.00%.
Nine of 15 intervals favored B and six spanned one. Dense union and mixed
membership had point estimates below one, so we repeated both cases.

| Case | A | B | R | A/B | R/B | SHA-256 prefix |
|---|---|---|---|---|---|---|
| sparse union | 404.42/269.66/497.80 · 4044180.54 · 106.98 · 6.99 | 267.84/182.40/345.18 · 2678359.35 · 161.53 · 6.02 | 325.57/274.76/367.45 · 3255677.65 · 132.88 · 4.81 | 1.4700 (+47.00%) [1.4041, 1.5390] | 1.1868 (+18.68%) [1.1360, 1.2399] | `7d0a5c571423ec9d` |
| sparse intersection | 171.86/99.63/277.05 · 1718554.79 · 251.74 · 5.29 | 125.07/70.37/196.86 · 1250653.77 · 345.92 · 4.76 | 251.98/205.19/296.17 · 2519833.96 · 171.69 · 3.78 | 1.3632 (+36.32%) [1.2338, 1.5061] | 1.9939 (+99.39%) [1.8322, 2.1699] | `8254a20cee145fde` |
| sparse contains | 147.02/121.91/194.88 · 29.40 · 294.27 · 5.16 | 103.54/90.10/126.05 · 20.71 · 417.84 · 4.63 | 212.01/194.46/272.11 · 42.40 · 204.06 · 3.81 | 1.4407 (+44.07%) [1.3639, 1.5219] | 2.0632 (+106.32%) [1.9577, 2.1743] | `1c68ebfa0d11cbe1` |
| sparse serialize | 57.17/44.37/93.44 · 571729.73 · 756.70 · 5.68 | 41.76/31.39/57.73 · 417568.72 · 1036.06 · 5.03 | 52.90/43.95/74.16 · 528983.86 · 817.85 · 4.17 | 1.4013 (+40.13%) [1.2922, 1.5195] | 1.2744 (+27.44%) [1.1745, 1.3828] | `97fcf46eae20b2df` |
| sparse deserialize | 64.83/52.94/104.16 · 648330.23 · 667.30 · 6.99 | 47.58/42.05/77.84 · 475836.12 · 909.20 · 6.07 | 79.45/69.67/113.66 · 794543.12 · 544.50 · 4.80 | 1.3093 (+30.93%) [1.2188, 1.4065] | 1.5782 (+57.82%) [1.5062, 1.6538] | `119b672222302be9` |
| dense union | 115.85/98.76/166.65 · 1158546.85 · 905.97 · 5.40 | 119.23/95.58/174.30 · 1192346.26 · 880.29 · 5.44 | 209.25/173.56/285.77 · 2092529.83 · 501.60 · 5.41 | 0.9671 (-3.29%) [0.9154, 1.0218] | 1.7232 (+72.32%) [1.6132, 1.8407] | `92110d7bee937846` |
| dense intersection | 210.80/193.61/321.18 · 2107997.85 · 497.92 · 5.41 | 192.02/185.04/270.74 · 1920180.27 · 546.62 · 5.42 | 254.38/240.58/306.23 · 2543811.97 · 412.61 · 5.12 | 1.0831 (+8.31%) [1.0453, 1.1224] | 1.3080 (+30.80%) [1.2649, 1.3526] | `afbca8369a521f00` |
| dense contains | 172.02/72.12/402.25 · 34.40 · 610.15 · 4.37 | 141.86/69.58/278.06 · 28.37 · 739.87 · 4.50 | 293.12/182.10/465.24 · 58.62 · 358.09 · 4.46 | 1.1679 (+16.79%) [1.0344, 1.3187] | 2.0515 (+105.15%) [1.8173, 2.3159] | `91d5bc37d71305af` |
| dense serialize | 64.46/57.98/86.34 · 644576.61 · 1628.37 · 5.42 | 59.56/54.16/77.88 · 595624.54 · 1762.20 · 5.55 | 145.46/132.78/186.02 · 1454580.62 · 721.59 · 5.51 | 1.0668 (+6.68%) [1.0152, 1.1209] | 2.4069 (+140.69%) [2.3081, 2.5099] | `660769a4e734a09b` |
| dense deserialize | 139.79/99.84/232.26 · 1397924.84 · 750.83 · 6.39 | 132.13/99.68/245.87 · 1321345.84 · 794.35 · 6.43 | 226.91/192.77/309.94 · 2269106.98 · 462.56 · 6.43 | 1.0695 (+6.95%) [0.9790, 1.1684] | 1.7741 (+77.41%) [1.6358, 1.9241] | `aab4006c2b34cb2d` |
| mixed union | 149.76/131.50/203.66 · 1497580.84 · 603.76 · 5.16 | 153.84/129.27/195.12 · 1538400.56 · 587.74 · 5.23 | 217.89/201.73/247.74 · 2178888.98 · 414.97 · 5.25 | 1.0132 (+1.32%) [0.9750, 1.0528] | 1.4233 (+42.33%) [1.3710, 1.4775] | `13e68fc71e5d064d` |
| mixed intersection | 87.73/80.97/114.11 · 877287.52 · 1030.65 · 4.76 | 87.75/81.95/99.38 · 877509.64 · 1030.39 · 4.76 | 198.84/187.68/219.99 · 1988396.88 · 454.73 · 4.92 | 1.0293 (+2.93%) [0.9622, 1.1010] | 2.2509 (+125.09%) [2.1744, 2.3301] | `e08bb641e0361fcb` |
| mixed contains | 189.38/154.23/316.97 · 37.88 · 477.45 · 4.50 | 187.11/158.20/356.35 · 37.42 · 483.23 · 4.50 | 235.75/202.68/355.09 · 47.15 · 383.53 · 3.94 | 0.9556 (-4.44%) [0.9018, 1.0125] | 1.2047 (+20.47%) [1.1420, 1.2710] | `0c0cecc5b9187c02` |
| mixed serialize | 55.22/49.00/78.49 · 552178.12 · 1637.48 · 5.42 | 53.32/48.54/62.31 · 533184.17 · 1695.81 · 5.42 | 106.37/97.48/123.46 · 1063656.55 · 850.07 · 5.00 | 1.0576 (+5.76%) [1.0033, 1.1148] | 1.9915 (+99.15%) [1.9319, 2.0530] | `6aa304d29e5d4e22` |
| mixed deserialize | 59.77/55.61/124.89 · 597673.52 · 1512.83 · 5.68 | 60.03/55.84/114.41 · 600253.20 · 1506.33 · 5.68 | 106.80/94.54/148.96 · 1068027.24 · 846.59 · 5.77 | 1.0052 (+0.52%) [0.9396, 1.0755] | 1.6287 (+62.87%) [1.5320, 1.7315] | `7e11da183a2831b9` |

The follow-up used 66 more rotating triples per case (t = 1.997138).
The two runs together give 99 pairs (t = 1.984467). The pooled intervals
are descriptive because we selected these two cases after the first run.

| Repeat | A | B | R | A/B | R/B | SHA-256 prefix |
|---|---|---|---|---|---|---|
| dense union | 146.30/98.83/257.16 · 1463042.82 · 717.41 · 5.40 | 138.70/96.77/221.63 · 1386974.26 · 756.76 · 5.44 | 239.52/174.40/342.79 · 2395198.92 · 438.21 · 5.38 | 1.0497 (+4.97%) [0.9954, 1.1069] | 1.6845 (+68.45%) [1.6059, 1.7669] | `92110d7bee937846` |
| mixed contains | 247.34/166.79/441.06 · 49.47 · 365.56 · 4.50 | 260.17/171.73/455.09 · 52.03 · 347.53 · 4.50 | 296.01/214.84/448.88 · 59.20 · 305.45 · 3.94 | 0.9663 (-3.37%) [0.9075, 1.0288] | 1.1332 (+13.32%) [1.0655, 1.2052] | `0c0cecc5b9187c02` |

| All 99 pairs | A/B | R/B |
|---|---|---|
| dense union | 1.0214 (+2.14%) [0.9813, 1.0631] | 1.6973 (+69.73%) [1.6338, 1.7631] |
| mixed contains | 0.9627 (-3.73%) [0.9199, 1.0075] | 1.1566 (+15.66%) [1.1062, 1.2093] |

Neither pooled upper bound against A was below one. Mixed membership
still has a negative point estimate, and the interval allows a slowdown.
The same case retained a lower bound of 1.1062× against Rust.

Array containers now own their u16 buffer, cardinality, prefix counts
and membership masks directly. The directory still moves one pointer per
key. A separate allocation profile subtracted the zero-operation process
from the 100-union process for each version. Managed allocation counts
went from 1,679,706 − 41,106 = 1,638,600 to 844,122 − 24,722 = 819,400.
The difference is exactly two allocations for each of 409,600 output
containers. Retains fell from 2,457,800 to 1,638,600 over the same window.
The rankings above use uninstrumented builds.

The merge now walks both ends using byte offsets. Serialization writes
the descriptors, offsets and payloads in one loop after computing the
layout. Each result remains independently editable. A prototype with
parallel key, cardinality and buffer arrays deferred constructing editable
containers until a subsequent access. It ran sparse union plus length in
227.84 ms versus 248.38 ms for flat containers with byte offsets in a
seven-round screen. That workload only reads the length. A separate nine-round Pion
screen added a membership probe for 0 and insertion of 42 before each
length read. The parallel prototype took 127.52 ms, the byte-offset
prototype 134.37 ms and B 121.72 ms. The screens ran under different
loads. Only within-screen comparisons are meaningful. We kept a single
editable representation to avoid rebuilding the directory on first access.

#### Roaring 0.1.2 on Pion `d599b924`

A is 0.1.1 at `7e066d49`, B is 0.1.2, and R is Rust 1.100.0 with `roaring` 0.11.5 and LTO.
All three used release builds on Linux x86-64 (Ryzen 7 PRO 8845HS). The host was shared.
We ran the unchanged workloads under `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 6`
using `scripts/bench_compare.py`, one warmup and 22 rotating triples per case.
Each process built both inputs and ran 100 operations or 5 million probes.
All stdout SHA-256 hashes matched in each case. Throughput counts 100 portable payloads
of 432,628, 1,049,608 and 904,180 bytes respectively for sparse, dense and mixed inputs.
Cells show median/min/p95 ms · ns/op · MB/s · peak RSS in decimal MB.
Ratios give the geometric mean of paired times and the percentage change in throughput.
Each bracket shows one-sided 95% lower and upper bounds, exp(mean(d) ± 1.720743 × sd(d) / √22)
for the paired log time ratio d. A lower bound above one favors B.

B led Rust in 13 of 15 cases by the lower-bound criterion, including all 11
previous wins. Sparse union and serialization still trailed Rust. Relative
to A, sparse union gained 13.11% and intersection gained 33.70%. Both sparse
codec estimates were slightly positive, with intervals spanning one.
None of the 15 A/B upper bounds fell below one. The 66-triple membership
repeat measured 0.9997× against A, with bounds of 0.9678 and 1.0327.
Small regressions remain possible.

| Case | A | B | R | A/B | R/B | SHA-256 prefix |
|---|---|---|---|---|---|---|
| sparse union | 412.75/328.31/480.92 · 4127476.41 · — · 6.93 | 362.90/289.47/432.84 · 3629032.07 · — · 6.93 | 321.89/290.79/367.20 · 3218875.39 · — · 4.91 | 1.1311 (+13.11%) [1.0897, 1.1742] | 0.8961 (-10.39%) [0.8590, 0.9348] | `7d0a5c571423ec9d` |
| sparse intersection | 250.58/181.95/400.57 · 2505842.08 · — · 5.23 | 184.69/132.12/303.69 · 1846852.68 · — · 5.23 | 256.59/221.20/328.67 · 2565923.66 · — · 3.87 | 1.3370 (+33.70%) [1.2418, 1.4395] | 1.3773 (+37.73%) [1.2840, 1.4774] | `8254a20cee145fde` |
| sparse contains | 169.89/154.90/235.83 · 33.98 · — · 5.10 | 180.70/150.17/254.24 · 36.14 · — · 5.09 | 236.78/208.51/280.77 · 47.36 · — · 3.72 | 0.9596 (-4.04%) [0.9165, 1.0048] | 1.2805 (+28.05%) [1.2049, 1.3608] | `1c68ebfa0d11cbe1` |
| sparse serialize | 52.41/46.98/59.71 · 524072.13 · 825.51 · 5.62 | 51.04/45.87/63.30 · 510447.47 · 847.55 · 5.62 | 49.88/45.43/54.99 · 498843.41 · 867.26 · 4.13 | 1.0184 (+1.84%) [0.9827, 1.0555] | 0.9541 (-4.59%) [0.9226, 0.9866] | `97fcf46eae20b2df` |
| sparse deserialize | 64.36/59.80/77.55 · 643571.69 · 672.23 · 6.93 | 64.93/60.73/73.10 · 649263.90 · 666.34 · 6.92 | 78.35/73.68/80.95 · 783511.55 · 552.17 · 4.71 | 1.0192 (+1.92%) [0.9868, 1.0527] | 1.1897 (+18.97%) [1.1638, 1.2161] | `119b672222302be9` |
| dense union | 128.91/115.84/146.19 · 1289082.34 · — · 5.28 | 127.23/117.17/158.46 · 1272267.33 · — · 5.28 | 212.49/197.65/244.27 · 2124938.18 · — · 5.44 | 0.9864 (-1.36%) [0.9623, 1.0110] | 1.6432 (+64.32%) [1.5773, 1.7119] | `92110d7bee937846` |
| dense intersection | 259.09/214.87/302.47 · 2590920.16 · — · 5.30 | 262.98/225.85/317.08 · 2629828.70 · — · 5.30 | 339.58/292.36/374.24 · 3395794.60 · — · 5.16 | 0.9686 (-3.14%) [0.9230, 1.0165] | 1.2469 (+24.69%) [1.1936, 1.3025] | `afbca8369a521f00` |
| dense contains | 173.94/92.78/266.65 · 34.79 · — · 4.30 | 165.19/108.46/279.18 · 33.04 · — · 4.31 | 274.64/215.17/391.30 · 54.93 · — · 4.37 | 0.9965 (-0.35%) [0.9030, 1.0997] | 1.7410 (+74.10%) [1.5957, 1.8996] | `91d5bc37d71305af` |
| dense serialize | 94.55/72.88/134.31 · 945525.99 · 1110.08 · 5.36 | 90.91/74.00/116.39 · 909078.41 · 1154.58 · 5.36 | 183.43/166.02/226.35 · 1834284.19 · 572.22 · 5.55 | 1.0627 (+6.27%) [0.9909, 1.1396] | 2.0693 (+106.93%) [1.9778, 2.1651] | `660769a4e734a09b` |
| dense deserialize | 152.92/109.73/211.01 · 1529221.83 · 686.37 · 6.34 | 158.24/111.87/214.99 · 1582408.54 · 663.30 · 6.34 | 238.90/195.91/355.77 · 2388961.71 · 439.36 · 6.34 | 0.9702 (-2.98%) [0.9152, 1.0285] | 1.5986 (+59.86%) [1.5021, 1.7013] | `aab4006c2b34cb2d` |
| mixed union | 173.46/151.30/213.44 · 1734572.88 · — · 5.04 | 165.09/130.10/211.32 · 1650911.21 · — · 5.04 | 221.17/205.07/258.19 · 2211710.68 · — · 5.31 | 1.0665 (+6.65%) [1.0342, 1.0998] | 1.3533 (+35.33%) [1.3041, 1.4043] | `13e68fc71e5d064d` |
| mixed intersection | 110.35/100.51/128.65 · 1103522.26 · — · 4.56 | 105.39/92.20/123.22 · 1053880.77 · — · 4.71 | 222.96/212.29/237.29 · 2229574.54 · — · 4.94 | 1.0588 (+5.88%) [1.0232, 1.0957] | 2.1188 (+111.88%) [2.0575, 2.1819] | `e08bb641e0361fcb` |
| mixed contains | 257.24/223.41/362.77 · 51.45 · — · 4.44 | 253.76/215.69/359.51 · 50.75 · — · 4.44 | 292.97/261.22/356.73 · 58.59 · — · 3.84 | 1.0079 (+0.79%) [0.9636, 1.0543] | 1.1289 (+12.89%) [1.0809, 1.1791] | `0c0cecc5b9187c02` |
| mixed serialize | 62.75/55.38/71.39 · 627468.81 · 1441.00 · 5.35 | 59.90/55.72/70.35 · 598989.68 · 1509.51 · 5.32 | 109.39/102.21/120.78 · 1093883.15 · 826.58 · 5.10 | 1.0194 (+1.94%) [1.0011, 1.0380] | 1.7826 (+78.26%) [1.7333, 1.8333] | `6aa304d29e5d4e22` |
| mixed deserialize | 67.91/63.13/79.73 · 679100.88 · 1331.44 · 5.62 | 68.26/63.33/74.06 · 682579.85 · 1324.65 · 5.62 | 110.59/102.87/123.48 · 1105856.56 · 817.63 · 5.68 | 1.0256 (+2.56%) [0.9965, 1.0554] | 1.6245 (+62.45%) [1.5903, 1.6594] | `7e11da183a2831b9` |

For the sparse phase measurements, separate builds added timers around both dataset constructors and the 100-operation loop. Deserialize setup includes one serialization. Each cell shows median setup ms (median share of wall time) / loop ms (share) / process ms over 22 rotations. Launch, printing and teardown are outside the two timers. The timed binaries above contain no instrumentation.

| Sparse | A | B | R |
|---|---|---|---|
| union | 94.5 (15.8%) / 484.5 (83.4%) / 572.2 | 82.0 (15.2%) / 446.0 (84.0%) / 535.0 | 56.0 (14.2%) / 327.0 (84.8%) / 387.1 |
| intersection | 167.5 (29.4%) / 381.5 (69.7%) / 556.2 | 134.0 (26.0%) / 369.0 (72.9%) / 537.7 | 83.5 (20.9%) / 309.0 (78.0%) / 419.2 |
| serialize | 168.0 (61.7%) / 96.0 (34.3%) / 275.4 | 158.0 (61.1%) / 87.5 (35.2%) / 287.5 | 88.0 (61.3%) / 50.5 (35.5%) / 141.1 |
| deserialize | 207.0 (72.8%) / 56.0 (23.3%) / 270.1 | 204.5 (74.8%) / 56.5 (20.8%) / 273.7 | 100.0 (47.6%) / 93.0 (47.1%) / 205.8 |

The separate instrumented run was much slower. Even the same two constructors in B
took 82.0 ms in the union run and 158.0 ms in the serialization run. The process
medians for intersection and deserialization favored Rust in that run, reversing
the uninstrumented result. Use the phase shares to locate costs within each run.
The rankings above apply to the original binaries under the measured conditions.

We also ran a predefined 66-triple repeat of sparse contains to check the previous regression. It uses the same protocol and t(0.95, 65) = 1.668636. Both samples are reported separately.

| Case | A | B | R | A/B | R/B | SHA-256 prefix |
|---|---|---|---|---|---|---|
| sparse contains | 168.34/148.73/230.18 · 33.67 · — · 5.10 | 170.60/146.17/249.36 · 34.12 · — · 5.10 | 234.61/212.25/298.03 · 46.92 · — · 3.73 | 0.9997 (-0.03%) [0.9678, 1.0327] | 1.3475 (+34.75%) [1.3102, 1.3859] | `1c68ebfa0d11cbe1` |

In a 22-round isolation run, reverting just the insertion changes gave 0.9220×
the old sparse membership throughput (0.8861–0.9595), despite similar construction
times. The previous candidate gave 0.9348× (0.9068–0.9636) in the same run.
The original and previous lookup functions had the same normalized instructions
at different addresses. This does not isolate a particular alignment effect.
B reuses the directory entry it just checked. On a direct hit the generated
x86-64 code skips the second bounds check and slot load. Keys with gaps
still use the existing lookup fallback.

Replaying the two sparse seeds gave 4,096 keys per input and 26–78 values per key.
Of 400,000 inserts, 330,265 hit the existing direct key index and three hit its offset variant.
The remaining 69,732 used binary search. Directory insertion moved 66.24 MB of pointers
and sorted array insertion shifted 9.76 MB of tails. Copying directly around the new slot on
8,323 growths saves 0.14 MB of redundant shifts. Temporary symmetric differences can exceed
4,096 entries before conversion, so a global capacity cap would break them.

A separate allocation profile counted 41,106 managed allocations and 800,133 retains
for construction in both versions. Two-ended union and direct array dispatch reduced
retains from 4,486,733 to 3,257,933 over the full sparse union case. The 1,679,706 managed
allocations remained. Only 144 of 4,096 intersections were nonempty, with 141 singletons
and three pairs. B uses one 81,922-byte workspace per eligible intersection call and copies
only live matches. Across 100 operations this raised cumulative backing allocation from
1.36 to 8.73 MB. These allocation totals are separate from peak RSS.
Serialization still computes the layout afresh and copies each packed payload.
Deserialization reads the validated descriptor as one word and retains all order,
offset, cardinality and truncation checks.

#### Roaring 0.1.1 on Pion `28ddda31`

B uses the unchanged package and R uses Rust 1.100.0 with `roaring` 0.11.5 and LTO.
The 22 pairs include construction of both bitmaps, then 5 million membership probes or 100 operations.
Codec throughput counts 100 copies of the verified wire payload (432,628 / 1,049,608 / 904,180 bytes for sparse / dense / mixed).
Eleven of 15 R/B lower bounds exceed one. Sparse union, intersection and serialization trail Rust.
Sparse deserialization remains inconclusive at 0.9984×.

See the [measurement method](#pion_rev-regression-checks-on-6812481b) for the paired log ratios and one-sided bounds.
Cells show median/min/p95 ms · ns/op · MB/s · peak RSS in MB. A dash means no byte denominator.

| Case | B | R | R/B | SHA-256 prefix |
|---|---|---|---|---|
| sparse-union | 525.248/443.471/588.805 · 5252482.64 · — · 6.93 | 375.028/355.955/410.237 · 3750284.82 · — · 4.80 | 0.7261 (-27.39%) [0.7073, 0.7453] | `7d0a5c571423ec9d` |
| sparse-intersection | 356.757/216.987/492.204 · 3567571.81 · — · 5.21 | 310.687/247.219/373.010 · 3106865.21 · — · 3.91 | 0.8646 (-13.54%) [0.7969, 0.9380] | `8254a20cee145fde` |
| sparse-contains | 336.761/166.039/801.899 · 67.35 · — · 5.09 | 374.059/246.841/1245.591 · 74.81 · — · 3.81 | 1.2080 (+20.80%) [1.1076, 1.3176] | `1c68ebfa0d11cbe1` |
| sparse-serialize | 147.389/76.176/214.116 · 1473890.29 · 293.53 · 5.62 | 92.524/55.528/139.916 · 925238.76 · 467.59 · 4.12 | 0.6786 (-32.14%) [0.6130, 0.7511] | `97fcf46eae20b2df` |
| sparse-deserialize | 156.290/117.187/189.228 · 1562902.66 · 276.81 · 6.93 | 149.042/122.123/196.108 · 1490422.17 · 290.27 · 4.72 | 0.9984 (-0.16%) [0.9341, 1.0673] | `119b672222302be9` |
| dense-union | 134.549/110.382/161.277 · 1345485.53 · — · 5.28 | 210.039/183.446/252.441 · 2100385.54 · — · 5.40 | 1.6142 (+61.42%) [1.5609, 1.6693] | `92110d7bee937846` |
| dense-intersection | 295.649/219.522/396.971 · 2956487.69 · — · 5.30 | 353.921/270.852/464.063 · 3539210.80 · — · 5.23 | 1.1939 (+19.39%) [1.1492, 1.2404] | `afbca8369a521f00` |
| dense-contains | 272.864/127.455/427.400 · 54.57 · — · 4.30 | 373.889/266.608/632.891 · 74.78 · — · 4.42 | 1.5761 (+57.61%) [1.4157, 1.7547] | `91d5bc37d71305af` |
| dense-serialize | 232.866/111.216/292.726 · 2328658.05 · 450.74 · 5.35 | 339.027/200.671/384.295 · 3390272.30 · 309.59 · 5.44 | 1.4364 (+43.64%) [1.3279, 1.5537] | `660769a4e734a09b` |
| dense-deserialize | 278.128/170.851/465.121 · 2781280.96 · 377.38 · 6.33 | 369.048/290.634/475.746 · 3690477.37 · 284.41 · 6.35 | 1.3430 (+34.30%) [1.2304, 1.4660] | `aab4006c2b34cb2d` |
| mixed-union | 222.798/193.334/286.941 · 2227981.64 · — · 5.09 | 273.144/244.139/352.436 · 2731438.21 · — · 5.31 | 1.2413 (+24.13%) [1.1676, 1.3197] | `13e68fc71e5d064d` |
| mixed-intersection | 145.318/122.284/178.079 · 1453183.34 · — · 4.57 | 267.511/235.840/292.804 · 2675110.60 · — · 5.03 | 1.8132 (+81.32%) [1.7440, 1.8851] | `e08bb641e0361fcb` |
| mixed-contains | 405.934/276.365/535.470 · 81.19 · — · 4.44 | 441.584/320.999/561.752 · 88.32 · — · 3.99 | 1.0795 (+7.95%) [1.0140, 1.1494] | `0c0cecc5b9187c02` |
| mixed-serialize | 64.206/54.761/85.175 · 642063.31 · 1408.24 · 5.35 | 122.050/105.139/143.400 · 1220499.02 · 740.83 · 4.92 | 1.8285 (+82.85%) [1.7466, 1.9142] | `6aa304d29e5d4e22` |
| mixed-deserialize | 89.211/71.353/119.638 · 892111.95 · 1013.53 · 5.62 | 132.351/112.686/158.155 · 1323507.73 · 683.17 · 5.76 | 1.4978 (+49.78%) [1.4315, 1.5672] | `7e11da183a2831b9` |

#### Previous run on Pion `1c9c44f7`

Native release on Linux x86-64, Intel Xeon 2.00 GHz (KVM), Pion
`1c9c44f7` and Rust 1.100.1 (`roaring 0.11.5`, LTO). We ran
`scripts/bench_compare.py` under `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 1`
with one warmup and strictly interleaved rounds. Every implementation and
round matched the stdout SHA-256 for its workload. Both codecs also read
each other's byte-identical payloads for the three datasets and both
upstream fixtures with and without runs.

The first table shows five rounds of all three implementations, including
construction of both datasets in each process. Times are median/min/p95
in ms. Savings use the 0.1.0 median at `9c33462e` as the denominator.

| Workload | 0.1.0 | 0.1.1 | Rust | Saved ms | Saved % | Rust / 0.1.1 |
|---|---:|---:|---:|---:|---:|---:|
| sparse union | 637.083/610.845/864.763 | 334.290/332.837/413.687 | 409.069/402.243/482.995 | 302.793 | 47.5% | 1.224× |
| sparse intersection | 481.632/471.164/663.467 | 223.023/202.010/305.774 | 386.340/374.988/456.902 | 258.608 | 53.7% | 1.732× |
| sparse contains | 1171.352/1165.145/1231.907 | 292.766/287.439/376.143 | 395.819/385.514/469.976 | 878.586 | 75.0% | 1.352× |
| sparse serialize | 202.240/169.391/249.881 | 121.334/80.349/127.187 | 114.995/76.578/127.626 | 80.906 | 40.0% | 0.948× |
| sparse deserialize | 246.931/244.753/257.566 | 109.432/106.643/113.086 | 121.067/120.353/126.295 | 137.498 | 55.7% | 1.106× |
| dense union | 1327.619/1224.294/1690.772 | 213.903/198.857/315.351 | 329.805/296.807/355.824 | 1113.716 | 83.9% | 1.542× |
| dense intersection | 1446.615/1421.671/2311.492 | 412.845/404.734/586.309 | 474.872/464.336/504.399 | 1033.771 | 71.5% | 1.150× |
| dense contains | 1531.948/1516.852/2062.031 | 214.685/212.306/227.626 | 346.161/329.486/415.878 | 1317.263 | 86.0% | 1.612× |
| dense serialize | 1192.114/1185.153/1643.954 | 161.520/160.690/167.108 | 256.945/251.232/321.086 | 1030.594 | 86.5% | 1.591× |
| dense deserialize | 1204.308/1201.493/1895.300 | 203.602/194.570/215.276 | 288.933/283.675/362.711 | 1000.706 | 83.1% | 1.419× |
| mixed union | 993.751/991.544/1602.799 | 280.365/272.292/420.467 | 354.329/348.584/357.571 | 713.386 | 71.8% | 1.264× |
| mixed intersection | 948.427/947.269/955.939 | 213.188/209.296/214.969 | 362.038/359.001/378.304 | 735.240 | 77.5% | 1.698× |
| mixed contains | 1399.139/1390.171/1415.458 | 378.976/372.238/495.800 | 397.775/384.847/527.331 | 1020.163 | 72.9% | 1.050× |
| mixed serialize | 752.540/751.160/765.866 | 123.299/121.530/125.396 | 184.531/183.196/222.715 | 629.241 | 83.6% | 1.497× |
| mixed deserialize | 814.274/790.544/1401.399 | 136.775/131.446/251.774 | 198.696/193.882/228.098 | 677.500 | 83.2% | 1.453× |

For all three serialize workloads and every other initial ratio at or
below 1.20× we ran a separate 21-round
comparison of Rust and 0.1.1. When the five- and 21-round medians fell
on opposite sides of parity, we added 42 rounds and pooled all 63 paired
samples for that workload. The second table uses the longer runs where
available. The 0.1.0 column always uses the original five rounds. Throughput
is effective decimal MB/s over the full process time. Set operations count
four bytes per input member across 100 operations, contains counts five
million four-byte queries, and codecs count 100 portable payloads (432,628 /
1,049,608 / 904,180 bytes respectively). Each throughput is paired with
peak RSS in decimal MB.

| Workload | Rounds | 0.1.1 ms (median/min/p95) | Rust ms (median/min/p95) | 0.1.0 MB/s / MB | 0.1.1 MB/s / MB | Rust MB/s / MB | Rust / 0.1.1 | stdout SHA-256 prefix |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| sparse union | 5 | 334.290/332.837/413.687 | 409.069/402.243/482.995 | 251.1 / 8.52 | 478.5 / 6.82 | 391.0 / 4.80 | 1.224× | `7d0a5c571423ec9d` |
| sparse intersection | 5 | 223.023/202.010/305.774 | 386.340/374.988/456.902 | 332.1 / 5.90 | 717.2 / 4.98 | 414.0 / 3.80 | 1.732× | `8254a20cee145fde` |
| sparse contains | 5 | 292.766/287.439/376.143 | 395.819/385.514/469.976 | 17.1 / 5.90 | 68.3 / 4.98 | 50.5 / 3.80 | 1.352× | `1c68ebfa0d11cbe1` |
| sparse serialize | 21 | 82.003/79.791/86.534 | 76.871/75.468/86.020 | 213.9 / 6.42 | 527.6 / 5.51 | 562.8 / 4.19 | 0.937× | `97fcf46eae20b2df` |
| sparse deserialize | 63 | 123.001/106.004/187.493 | 121.649/119.243/206.648 | 175.2 / 7.86 | 351.7 / 6.82 | 355.6 / 4.80 | 0.989× | `119b672222302be9` |
| dense union | 5 | 213.903/198.857/315.351 | 329.805/296.807/355.824 | 1072.4 / 6.29 | 6655.8 / 5.07 | 4316.8 / 5.37 | 1.542× | `92110d7bee937846` |
| dense intersection | 21 | 418.745/401.083/604.665 | 475.467/459.674/565.700 | 984.2 / 6.83 | 3399.9 / 5.09 | 2994.3 / 5.16 | 1.135× | `afbca8369a521f00` |
| dense contains | 5 | 214.685/212.306/227.626 | 346.161/329.486/415.878 | 13.1 / 6.16 | 93.2 / 4.19 | 57.8 / 4.46 | 1.612× | `91d5bc37d71305af` |
| dense serialize | 21 | 166.700/159.931/299.455 | 261.742/247.002/338.597 | 88.0 / 7.21 | 629.6 / 5.24 | 401.0 / 5.51 | 1.570× | `660769a4e734a09b` |
| dense deserialize | 5 | 203.602/194.570/215.276 | 288.933/283.675/362.711 | 87.2 / 7.34 | 515.5 / 6.13 | 363.3 / 6.43 | 1.419× | `aab4006c2b34cb2d` |
| mixed union | 5 | 280.365/272.292/420.467 | 354.329/348.584/357.571 | 2158.6 / 5.39 | 7651.1 / 4.87 | 6054.0 / 5.24 | 1.264× | `13e68fc71e5d064d` |
| mixed intersection | 5 | 213.188/209.296/214.969 | 362.038/359.001/378.304 | 2261.7 / 4.60 | 10062.0 / 4.33 | 5925.1 / 5.04 | 1.698× | `e08bb641e0361fcb` |
| mixed contains | 21 | 380.492/371.893/561.587 | 395.904/382.484/540.043 | 14.3 / 4.06 | 52.6 / 4.33 | 50.5 / 4.06 | 1.041× | `0c0cecc5b9187c02` |
| mixed serialize | 21 | 123.510/121.385/244.464 | 185.075/182.462/260.710 | 120.2 / 4.98 | 732.1 / 5.24 | 488.5 / 5.02 | 1.498× | `6aa304d29e5d4e22` |
| mixed deserialize | 5 | 136.775/131.446/251.774 | 198.696/193.882/228.098 | 111.0 / 5.90 | 661.1 / 5.51 | 455.1 / 5.77 | 1.453× | `7e11da183a2831b9` |

13 of 15 workloads reached a median ratio of at least 1.00× (0.937–1.732×).
For sparse serialize, the five-round before/after comparison was 202.240 → 121.334 ms (−40.0%). The separate 21-round comparison measured Pion at 82.003 ms and Rust at 76.871 ms (0.937×). Pion took 5.132 ms longer (+6.7%). Only the five-round samples enter the reduction calculation.
For sparse deserialize, Pion took 1.352 ms longer than Rust (1.1% more time over 63 rounds).

Each of the 100 serialize calls computes the layout and writes a fresh
portable buffer, including all descriptors, offsets and payloads. Both
sparse inputs have 4,096 containers, with 28–78 and 26–75 values per
container respectively. All stay in packed array form, far below the
512-entry threshold for early promotion on out-of-order inserts.

The separate 21-round `serialize sparse 0` control builds both inputs
and skips the encoding loop. Pion 0.1.1 took 58.562/56.212/65.772 ms and Rust took
49.206/48.149/52.215 ms (median/min/p95). For `serialize mixed 0` the corresponding
times were 97.070/94.363/109.833 and 163.802/161.141/171.302 ms. Explicit `run_optimize()` in
the mixed construction phase compacts small bitmap stores into arrays
when run encoding would not save space. These control times are included for
diagnosis only. All reported ratios use end-to-end measurements.
In a Callgrind profile of `serialize sparse 100`, insertion into the
bitmap, packed insertion and prefix lookup accounted for 20.76%, 8.03%
and 6.55% of instructions respectively (exclusive counts). Inserting new
keys still shifts the sorted container directory one slot at a time. Replaying the two sparse
key sequences gives 8,280,475 shifted slots (66.24 MB of pointers on x86-64).
In the separate sparse deserialize profile, the decoder itself accounted
for 29.36% of instructions. Reference release in `pion_rc_dec_mask` and
allocation in `pion_alloc_uninit` contributed another 9.53% and 8.05%.
Sparse deserialize varied across batches (0.74× for 21 rounds, 1.09× for
the added 42 rounds). The table retains all 63 samples.
The lookup metadata and earlier bitmap promotion can increase peak RSS.

## `ordered_collections` v0.3.0: `LruCache` vs Rust `lru`

Hash lookup is expected amortized O(1) under a well-distributed hash. Collisions can lengthen the bucket chain. These LRU results exclude the FIFO (0.69×), deque (0.77×) and FIFO map (0.62×) workloads introduced in #323 and reported separately for v0.4.0.

Version 0.3.0 marks all 14 storage fields of `LruCache` as `priv mut`. All 25 public method signatures are unchanged. Direct field access and struct literals from 0.2.0 require migration to the constructors and methods.

On a shared Linux x86-64 Ryzen 7 PRO 8845HS, CPU 2 under `flock ~/.cache/shelf/.bench-cpu.lock`, `pionc` 0.1.0 (ABI v0.44, `1c9c44f7`) and Rust 1.100.0 with `lru` 0.12.5 (default hashbrown + foldhash), both release. The workload and checksums are unchanged. Each LRU holds 4,096 entries. Hot hit runs 2M lookups, Zipf churn runs 1M lookups with insertion on misses, and put + evict runs 1M writes.

**Zipf remains near parity without a stable lead.** A separate two-way run at `ac5b45f5` used the same CPU lock, Pion `1c9c44f7`, Rust 1.100.1 and `lru` 0.12.5. After one warmup, 41 alternating pairs produced identical stdout in every run (SHA-256 below). Median/min/p95 in ms were 30.376/23.153/32.226 for Pion and 30.035/21.848/34.662 for Rust (30.38/30.03 ns per operation, peak RSS 1.77/2.60 MiB). The median ratio was 0.989×. The geometric mean of paired Rust/Pion ratios was 1.013× with a one-sided 95% Student t lower bound of 0.996× on exponentiating the log interval.

**Hot hits still trail Rust, Zipf churn is close to parity, and eviction is faster.** The five-round comparison gave 0.83×, 0.93× and 1.17× respectively. To control for changing host load, the following comparison interleaves Rust, the baseline at `2ae076cd` and the new build with `scripts/bench_compare.py` (one warmup, 15 rounds). Relative speeds use Rust for LRU and the previous Pion build for OrderedMap.

| Workload | Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Relative speed |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hot hit | Rust 0.12.5 | 14.340 | 12.306 | 15.743 | 7.17 | 2.32 MiB | 1.00x (baseline) |
| Hot hit | Pion 0.2.0 | 42.141 | 39.348 | 48.328 | 21.07 | 1.80 MiB | 0.34x |
| Hot hit | Pion 0.3.0 | 19.325 | 17.404 | 21.105 | 9.66 | 1.74 MiB | 0.74x |
| Zipf churn | Rust 0.12.5 | 26.959 | 22.050 | 37.870 | 26.96 | 2.61 MiB | 1.00x (baseline) |
| Zipf churn | Pion 0.2.0 | 76.182 | 70.185 | 84.004 | 76.18 | 1.81 MiB | 0.35x |
| Zipf churn | Pion 0.3.0 | 26.381 | 23.575 | 34.956 | 26.38 | 1.73 MiB | 1.02x |
| Put + evict | Rust 0.12.5 | 24.730 | 19.261 | 34.246 | 24.73 | 2.59 MiB | 1.00x (baseline) |
| Put + evict | Pion 0.2.0 | 65.160 | 60.360 | 79.302 | 65.16 | 1.80 MiB | 0.38x |
| Put + evict | Pion 0.3.0 | 18.911 | 16.519 | 27.534 | 18.91 | 1.74 MiB | 1.31x |
| OrderedMap | Pion 0.2.0 | 28.886 | 26.792 | 35.502 | 111.10 | 14.11 MiB | 1.00x (baseline) |
| OrderedMap | Pion 0.3.0 | 31.619 | 25.281 | 45.217 | 121.61 | 14.11 MiB | 0.91x |

The LRU medians fell by 54.1%, 65.4% and 71.0% from 0.2.0. OrderedMap's median rose by 9.5% and p95 rose by 27.4% in this shared-host run. The two OrderedMap-only release executables were byte-identical (SHA-256 `b9844e114e5d5d08cdbe5d980f4e9940d8273be4bd533c97120584e3ca4c0564`), with 38,864 bytes total, 17,521 bytes of `.text` (+0 B) and zero `LruCache` symbols.

The bucket chains avoid tombstone rebuilds. A full unit-weight cache reuses the LRU node. Each hit immediately splices its node to the front. The `bench --profile=alloc,rc` runs around the same workload functions showed 12 → 16, 248 → 16 and 339 → 16 managed allocations, including setup and checksum formatting. Cumulative array backing allocations fell from 327,536 / 8,060,784 / 11,042,672 bytes to 196,640 bytes each. The new integer workloads each recorded one retain and 17 releases. Profiling times are excluded.

The release SSA for `get[Int, Int]` still calls `Int::key_hash` and `Int::key_eq`. A first-bucket hit checks the bucket and tuple array bounds, tests the optional key and validates four link indices on promotion. No per-hit allocation or reference count change was observed.

<details>
<summary>Five-round two-way runs and full stdout checksums</summary>

Run `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 2 sh packages/ordered_collections/bench/run_lru_bench.sh` and `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 2 sh packages/ordered_collections/bench/run_bench.sh`. Both use one warmup and five interleaved rounds. The OrderedMap baseline here is Node.

| Workload | Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Relative speed |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hot hit | Rust 0.12.5 | 16.326 | 12.825 | 20.699 | 8.16 | 2.36 MiB | 1.00x (baseline) |
| Hot hit | Pion 0.3.0 | 19.780 | 18.557 | 20.567 | 9.89 | 1.72 MiB | 0.83x |
| Zipf churn | Rust 0.12.5 | 27.211 | 26.698 | 30.105 | 27.21 | 2.56 MiB | 1.00x (baseline) |
| Zipf churn | Pion 0.3.0 | 29.288 | 24.476 | 30.980 | 29.29 | 1.72 MiB | 0.93x |
| Put + evict | Rust 0.12.5 | 24.164 | 21.736 | 27.447 | 24.16 | 2.53 MiB | 1.00x (baseline) |
| Put + evict | Pion 0.3.0 | 20.632 | 18.481 | 24.432 | 20.63 | 1.73 MiB | 1.17x |
| OrderedMap | `node_map` | 94.253 | 87.803 | 103.126 | 362.51 | 81.96 MiB | 1.00x (baseline) |
| OrderedMap | `python_dict` | 82.531 | 78.863 | 89.022 | 317.43 | 23.44 MiB | 1.14x |
| OrderedMap | `pion_ordered_map` | 26.511 | 25.180 | 28.472 | 101.97 | 14.04 MiB | 3.56x |

- Hot hit SHA-256 `23564bbbf89946f52fcdcde460a8f29df70a542859b3055154f758b237087946`
- Zipf churn SHA-256 `728a85f39527b484d582427ce46ee5ab8f015f51bc9c4c9000f5c12b4ad0d040`
- Put + evict SHA-256 `4e7a19abb9f9eb2ad582b3956cc6a6db031259f2e0fa6072fbd9dbd07270767d`
- OrderedMap SHA-256 `7672f8f6c80e2db4276f103bc796007252ddd71558ebf3c20cb1eb86f4b665a1`

</details>

<details>
<summary>Integer key distribution and hash comparison</summary>

Both `Int` and `UInt` retain the 0.2.0 lowbias32 bucket hash. With 4,096 keys of the form `i * stride` and 16,384 buckets, the release test requires at least 3,200 occupied buckets at each stride. The folded Fibonacci candidate failed this check. The single-multiply candidate passed it but did not consistently improve aligned-key workloads.

| Stride | Retained lowbias32 | Folded Fibonacci | Single multiply |
| ---: | ---: | ---: | ---: |
| 1 | 3629 | 4096 | 3683 |
| 2 | 3645 | 4096 | 3636 |
| 4 | 3639 | 3191 | 3680 |
| 8 | 3609 | 2101 | 3751 |
| 16 | 3596 | 2752 | 3588 |
| 32 | 3620 | 2644 | 3348 |
| 64 | 3630 | 2425 | 3261 |
| 128 | 3642 | 2146 | 3391 |
| 256 | 3627 | 2691 | 3610 |
| 512 | 3622 | 2838 | 3619 |
| 1024 | 3624 | 3099 | 3705 |
| 2048 | 3619 | 3201 | 3689 |
| 4096 | 3634 | 4096 | 3676 |

With 131,072 slots at 75% load, simulated linear insertion averaged 2.48 and 2.50 probes at strides 32 and 64 with lowbias32, versus 16.43 and 15.98 with folded Fibonacci. The regression test measures actual OrderedMap displacement one entry below the growth threshold and requires fewer than four probes per entry on average.

The following 260k-operation OrderedMap runs use integer keys with the indicated strides instead of strings. Only the Int and UInt bucket mixers differ between builds. Each run uses one warmup and 21 interleaved rounds on CPU 2, reversing the starting implementation for run 2. The candidate drops lowbias32's second multiplication and final xor-shift. Both runs verified identical output SHA-256 across implementations.

| Stride | Run | lowbias32 median / p95 (ms) | Single multiply median / p95 (ms) | Candidate speed | SHA-256 |
| ---: | ---: | ---: | ---: | ---: | --- |
| 32 | 1 | 14.302 / 18.497 | 13.564 / 18.389 | 1.05x | `e9bae315fdbf9ffafac55bbadecd82d1cdafd10cc87af9e29546760fc2c776b9` |
| 64 | 1 | 13.689 / 19.616 | 13.271 / 18.892 | 1.03x | `b8a142702821c87c8b316560d1d6f3281aaa129885b2da9c60223b7fff254d43` |
| 32 | 2 | 13.978 / 16.160 | 15.050 / 17.803 | 0.93x | `e9bae315fdbf9ffafac55bbadecd82d1cdafd10cc87af9e29546760fc2c776b9` |
| 64 | 2 | 37.654 / 54.110 | 36.104 / 52.721 | 1.04x | `b8a142702821c87c8b316560d1d6f3281aaa129885b2da9c60223b7fff254d43` |

</details>

## pinyin v0.1.0

同机 Linux x86-64（Ryzen 7 PRO 8845HS），Pion `974cc451` 和 Rust `pinyin = 0.11.0` 均为 release。用上游三篇原文测试夹具重复 2,500 次，合计 1,760,000 个输入标量。`primary` 校验主读音的无调拼写，`all` 校验每个标量的所有读音及调号顺序。另逐一访问包含全部 41,923 个已收录码位的 Unicode 区间，两种模式的摘要均与 Rust 一致。

`sh packages/pinyin/bench/run_bench.sh`。下表的 ns/op 按输入标量计。

### pinyin primary (1760000 input scalars)

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `29 B` (`sha256:8e8d1fce7c433ee8...`) | Ops: `1760000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs rust) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 42.035 | 39.834 | 49.753 | 23.88 | 2.04 MiB | 0.25x |
| `rust` | 10.659 | 10.118 | 11.622 | 6.06 | 2.60 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `8e8d1fce7c433ee83bc0715e4ccf795377a926a14811e113a99b314002b55871`._

### pinyin all (1760000 input scalars)

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `28 B` (`sha256:23cb60bebdc2ab4d...`) | Ops: `1760000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs rust) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 149.547 | 120.345 | 161.368 | 84.97 | 2.01 MiB | 0.24x |
| `rust` | 36.155 | 33.344 | 39.067 | 20.54 | 2.73 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `23cb60bebdc2ab4d1ed019552f24dd780d2064a9c5af63a559ced81dd706153f`._


GNU ld 链接的 release 探针测得单字表 130,879 B。相同工具链的体积增量如下。

| Release 产物 | 基准 | 拼音探针 | 增量 |
| --- | ---: | ---: | ---: |
| ELF 文件 | 22,104 B | 158,504 B | 136,400 B |
| ELF `.rodata` | 832 B | 131,744 B | 130,912 B |
| Wasm32 | 4,364 B | 137,460 B | 133,096 B |
| gzip -9 Wasm32 | 1,969 B | 119,832 B | 117,863 B |

## pinyin v0.2.0

0.2.0 把单字表拆成基本区表 `pinyin_basic.bin`（U+4E00..U+9FFF，20,924 个码位，含全部 1,549 个读音的拼写，72,753 B）和扩展区表 `pinyin_ext.bin`（其余 20,999 个码位，59,948 B），两表各用一个 `include_bytes`。全量 API 结果与 0.1.0 一致：包内测试逐码点遍历 U+0000..U+10FFFF，41,923 个已收录码位的全部读音摘要与固定上游 `pinyin.txt` 和 0.1.0 构建算出的值相同（FNV-1a `11810593366983527979`）。

### 体积

同机 Linux x86-64，Pion `d73fd5ed`，GNU ld，`sh packages/pinyin/size_probe/measure.sh`。0.1.0 列用同一编译器重测 `2f1fc0bb` 上的探针。

| Release 产物 | hello | 0.1.0 全量 | 0.2.0 全量 | 0.2.0 只用基本区 | 基本区 vs 0.2.0 全量 |
| --- | ---: | ---: | ---: | ---: | ---: |
| ELF 文件 | 26,360 B | 158,728 B | 159,528 B | 101,904 B | −57,624 B（−36.1%） |
| strip 后 ELF | 22,952 B | 154,088 B | 154,184 B | 96,776 B | −57,408 B（−37.2%） |
| ELF `.rodata` | 864 B | 131,776 B | 133,600 B | 73,664 B | −59,936 B（−44.9%） |
| Wasm32 | 4,364 B | 137,486 B | 139,310 B | 82,961 B | −56,349 B（−40.4%） |
| gzip -9 Wasm32 | 1,969 B | 119,823 B | 122,237 B | 70,424 B | −51,813 B（−42.4%） |

只调用 `*_basic` 的程序不链接扩展区表：相对 hello 的 `.rodata` 增量 72,800 B，等于基本区表 72,753 B 加 47 B 代码常量。全量探针比 0.1.0 多 1,824 B `.rodata`，strip 后多 96 B。两表合计 132,701 B，比单表 130,879 B 多 1,822 B：表头 +36 B，页目录 +272 B，其余 +1,514 B（83.1%）来自两表各自去重备选读音序列，740 个序列在两表中各存一份。

### 查找微基准

口径同 0.1.0：上游三篇原文夹具（不含扩展区字，全部 533 个汉字在基本区）重复 2,500 次，共 1,760,000 个输入标量；`pion` 走全量 API，`pion_basic` 走 `*_basic`，`pion_baseline` 是同一编译器构建的 0.1.0（`PINYIN_BASELINE=<0.1.0 checkout>`）。四方 stdout 逐字节一致；全量 API 对 U+3000..U+323FF 区间的两种模式摘要仍与 Rust 一致。主机共享（load average 约 14–18），全部进程用 `taskset` 固定在同一核。`sh packages/pinyin/bench/run_bench.sh`，ns/op 按输入标量计。

#### pinyin primary (1760000 input scalars)

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `29 B` (`sha256:8e8d1fce7c433ee8...`) | Ops: `1760000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs rust) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 41.677 | 40.763 | 60.806 | 23.68 | 1.74 MiB | 0.26x |
| `pion_basic` | 45.640 | 37.899 | 55.313 | 25.93 | 1.72 MiB | 0.23x |
| `pion_baseline` | 37.496 | 35.957 | 54.594 | 21.30 | 1.70 MiB | 0.29x |
| `rust` | 10.707 | 9.908 | 12.619 | 6.08 | 2.64 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `8e8d1fce7c433ee83bc0715e4ccf795377a926a14811e113a99b314002b55871`._

#### pinyin all (1760000 input scalars)

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `28 B` (`sha256:23cb60bebdc2ab4d...`) | Ops: `1760000`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs rust) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 122.877 | 115.766 | 128.857 | 69.82 | 1.71 MiB | 0.27x |
| `pion_basic` | 111.363 | 108.956 | 118.597 | 63.27 | 1.74 MiB | 0.30x |
| `pion_baseline` | 124.046 | 117.727 | 142.454 | 70.48 | 1.72 MiB | 0.27x |
| `rust` | 33.110 | 32.037 | 34.256 | 18.81 | 2.70 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `23cb60bebdc2ab4d1ed019552f24dd780d2064a9c5af63a559ced81dd706153f`._

如实说明：两次完整实测都保留。第二次为 primary `pion` / `pion_basic` / `pion_baseline` 中位数 47.919 / 41.691 / 39.609 ms，all 142.839 / 131.736 / 115.444 ms。primary 全量 API 的中位数两次都高于 0.1.0（+11.2% / +21.0%），最小值高 8.4–13.4%；all 两次的排序不一致。可能的原因有两个：拆表后每次查找多一次表选择和页目录起点读取，以及新驱动在循环内按模式分支。共享主机负载使归因不确定。基本区 API 只省体积，不保证更快。Pion 仍为 Rust `pinyin 0.11.0` 的 0.21–0.30x。

## pinyin v0.2.1

Linux x86-64，Ryzen 7 PRO 8845HS，Pion `4dead7c2`、Rust `pinyin 0.11.0`，均为 release。对照 0.2.0（`22414992`）。两版使用相同的 `bench/run_bench.sh` 驱动和原有公开 API，三篇原文共 704 个标量，重复 2,500 遍。每项按 1,760,000 个输入标量计算。固定 CPU 3，`scripts/bench_compare.py` 预热 1 轮，旧版、新版、两个 basic 版本和 Rust 同机交替 31 轮。变化按相同入口的中位耗时计算，倍率为 Rust 中位耗时除以该行中位耗时。

| 路径 | 版本 | 中位 ms | 变化 | 最小 ms | P95 ms | ns/op | 峰值 RSS MiB | 相对 Rust |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `primary` | 0.2.0 | 37.929 | — | 36.647 | 48.826 | 21.55 | 3.65 | 0.2581× |
| `primary` | 0.2.1 | 14.583 | -61.6% | 13.904 | 19.151 | 8.29 | 3.71 | 0.6713× |
| `primary_basic` | 0.2.0 | 38.623 | — | 35.452 | 47.283 | 21.94 | 3.57 | 0.2535× |
| `primary_basic` | 0.2.1 | 14.499 | -62.5% | 13.615 | 18.052 | 8.24 | 3.73 | 0.6752× |
| `primary` | Rust | 9.790 | — | 8.946 | 12.514 | 5.56 | 2.68 | 1.0000× |
| `all` | 0.2.0 | 103.794 | — | 101.530 | 117.236 | 58.97 | 1.75 | 0.2833× |
| `all` | 0.2.1 | 29.253 | -71.8% | 27.970 | 36.342 | 16.62 | 3.80 | 1.0051× |
| `all_basic` | 0.2.0 | 99.747 | — | 97.780 | 108.590 | 56.67 | 3.64 | 0.2948× |
| `all_basic` | 0.2.1 | 29.388 | -70.5% | 28.165 | 33.572 | 16.70 | 1.86 | 1.0005× |
| `all` | Rust | 29.403 | — | 28.846 | 33.210 | 16.71 | 2.75 | 1.0000× |

`primary` 测 `to_pinyin` 和 `plain()`，速度约为 Rust 的 0.67×。`all` 测 `to_pinyin_multi` 后逐个调用 `with_tone_num_end()`，basic 版本仅将查找函数换成对应的 `*_basic`。两项全读音结果都约为 1.00×，差距小于 1%，处于测量噪声范围内。`with_tone()` 和 `with_tone_num()` 仍通过 `spelling_at` 每次分配一个 `String`，未单独测量这两种格式的速度。

在另一台同型号、高负载机器上直接运行原脚本（5 轮）时，`primary` 全量 / basic 为 28.166 / 27.265 ms，Rust 12.996 ms，`all` 为 51.621 / 52.997 ms，Rust 41.291 ms（全量 0.80×、basic 0.78×）。

用独立 `bench_loop` 在循环外准备同一份字符数组，`pionc bench --profile=alloc,rc --sample-rate 1` 每遍 704 个标量的结果如下。主读音的 533 次字符串分配（21,320 B）全部消除。全读音从 2,395 次（115,976 B，另有 63,776 B 后备存储）降至 533 次（35,680 B，无额外后备存储），全部来自独立可变的返回数组，其中 435 次短列表分配 27,840 B，98 次长列表分配 7,840 B。两条路径的 RC 递减次数分别从 533 和 2,395 降到 0 和 533。静态字符串仍有运行时 RC 检查。

### 体积与校验

`sh packages/pinyin/size_probe/measure.sh` 用相同的字符串转换程序分别链接 full 和 basic。两版的 hello 均为 ELF 26,360 B、stripped 22,952 B、`.rodata` 864 B、Wasm32 4,364 B、gzip 1,969 B。

| 产物（B） | full 0.2.0 → 0.2.1 | 变化 | basic 0.2.0 → 0.2.1 | 变化 |
| --- | ---: | ---: | ---: | ---: |
| ELF | 159,528 → 135,248 | -15.2% | 101,904 → 77,264 | -24.2% |
| Stripped ELF | 154,184 → 129,720 | -15.9% | 96,776 → 72,312 | -25.3% |
| ELF `.rodata` | 133,600 → 109,344 | -18.2% | 73,664 → 49,376 | -33.0% |
| Wasm32 | 139,310 → 114,213 | -18.0% | 82,961 → 57,314 | -30.9% |
| gzip -9 Wasm32 | 122,237 → 96,895 | -20.7% | 70,424 → 45,134 | -35.9% |

按 64 B 对齐切分扩展表，选择含 20 种以上不同字节的 751 段，full ELF 和 Wasm32 均命中 751 段，basic 均命中 0 段。

单格式 Wasm32 探针用参数个数加 U+4E00 得到输入码位，调用 `to_pinyin` 后只打印一种拼写。五个 release 产物均缩小。

| 格式 | 0.2.0 → 0.2.1（B） | 变化 |
| --- | ---: | ---: |
| `plain()` | 136,869 → 112,062 | −18.1% |
| `with_tone()` | 136,869 → 118,459 | −13.5% |
| `with_tone_num()` | 137,459 → 118,459 | −13.8% |
| `with_tone_num_end()` | 137,450 → 123,947 | −9.8% |
| `first_letter()` | 136,914 → 107,129 | −21.8% |

在这些探针中，只有同时链接五种格式的 `wasm_smoke` 变大。它同时保留静态字符串头、指针表和多种格式的原始数据。基本区改用稠密索引，标调和字母后数字两张表各用 1,549 条 8 B 定长行，所有 `.bin` 文件合计从 132,701 B 增至 156,954 B（+18.3%）。全格式 stripped ELF 从 158,344 增至 326,360 B（+106.1%），`.rodata` 从 133,984 增至 232,768 B（+73.7%），Wasm32 从 143,528 增至 193,323 B（+34.7%）。保留紧凑的标调和字母后数字格式，较全部静态化的 490,424 B stripped ELF 减少 164,064 B。

| SHA-256 | primary | all |
| --- | --- | --- |
| 原文 | `8e8d1fce7c433ee83bc0715e4ccf795377a926a14811e113a99b314002b55871` | `23cb60bebdc2ab4d1ed019552f24dd780d2064a9c5af63a559ced81dd706153f` |
| 全范围 | `c4466376cae4fc3ad7f798a45967a392433754aa2a9d40e2386d0a364fdd9ffd` | `3520ae133b74e37984ae05c0e06e3b9f54fe2689bae5b303b8117f12e09f0681` |

41,923 个码位的 FNV-1a 为 `11810593366983527979`，53,457 条读音的五种拼写与声调合并校验为 `6189062626395862639`。Native / Wasm32 各 dev 和 release 的 `wasm_smoke` 输出 SHA-256 均为 `8ad868d79d783b70f5586d22449d96950fd8c9764f89b2a6e77612a142bf61b3`。8 线程共 336,000 次查找，`wrong=0`。

### pinyin 0.2.1 on Pion `d599b924`

A and B use unchanged 0.2.1 sources at `9b3682a0` with Pion `28ddda31` and `d599b924`, respectively.
R uses Rust 1.100.0 and `pinyin` 0.11.0.
See the [compiler comparison](#pion_rev-regression-checks-on-9b3682a0) for the paired log ratios, LB95 and units.

Each process read the same three UTF-8 fixtures (2,008 bytes, 704 scalars) and traversed the decoded scalars 25,000 times (17.6 million scalar inputs, 50.2 MB equivalent).
The drivers hash every output token and print the count and rolling hash.
`primary` hashes the first reading in plain form. For `with_tone_num_end`, copies of both drivers used the same primary lookup with just `p.plain()` replaced by `p.with_tone_num_end()`.
`all` hashes every reading with its tone number at the end. Pion returns an array and Rust iterates the readings.
The two basic paths use Pion's basic-block lookup and the corresponding full Rust lookup. These texts contain no extension-block scalars.

| Case | Pairs | A | B | R | R/B | R/A | A/B | stdout SHA-256 |
|---|---|---|---|---|---|---|---|---|
| `primary` | 36 | 126.813/119.402/200.796 · 7.21 · 395.86 · 1.91 | 93.170/88.408/138.511 · 5.29 · 538.80 · 1.91 | 72.541/69.524/89.981 · 4.12 · 692.02 · 2.77 | 0.7500× (-25.00%) [0.7279, 0.7727] | 0.5511× (-44.89%) [0.5334, 0.5694] | 1.3609× (+36.09%) [1.3274, 1.3954] | `f4b2d211cf236e354d7936e16494f978b20703ee1d4143560ff5a7f8bf3ee738` |
| `primary_basic` | 36 | 146.764/122.231/171.404 · 8.34 · 342.04 · 1.92 | 103.783/87.863/124.346 · 5.90 · 483.70 · 1.91 | 77.782/70.838/86.327 · 4.42 · 645.39 · 2.79 | 0.7536× (-24.64%) [0.7310, 0.7769] | 0.5371× (-46.29%) [0.5225, 0.5520] | 1.4032× (+40.32%) [1.3548, 1.4534] | `f4b2d211cf236e354d7936e16494f978b20703ee1d4143560ff5a7f8bf3ee738` |
| `all` | 36 | 307.057/278.761/351.144 · 17.45 · 163.49 · 1.90 | 264.982/243.373/334.844 · 15.06 · 189.45 · 1.95 | 297.413/279.489/317.050 · 16.90 · 168.79 · 2.92 | 1.0997× (+9.97%) [1.0759, 1.1240] | 0.9564× (-4.36%) [0.9386, 0.9747] | 1.1498× (+14.98%) [1.1173, 1.1833] | `f5fbe59c910a7f35d3c3704dda8e853f7f091ff8a2f3302f11343d34516bb509` |
| `with_tone_num_end` | 36 | 221.465/135.658/323.223 · 12.58 · 226.67 · 1.82 | 147.138/92.598/188.289 · 8.36 · 341.18 · 1.83 | 111.615/85.503/151.822 · 6.34 · 449.76 · 2.79 | 0.7934× (-20.66%) [0.7702, 0.8173] | 0.5301× (-46.99%) [0.5071, 0.5542] | 1.4965× (+49.65%) [1.4283, 1.5680] | `f91c30c3de01bec1af28b5095d8aba16e56da72e292164c1d9e45734c0e709ff` |
| `all_basic` | 36 | 389.201/290.417/497.822 · 22.11 · 128.98 · 1.90 | 312.237/257.276/428.894 · 17.74 · 160.78 · 1.92 | 325.213/292.494/388.862 · 18.48 · 154.36 · 2.92 | 1.0297× (+2.97%) [0.9941, 1.0665] | 0.8581× (-14.19%) [0.8291, 0.8882] | 1.1999× (+19.99%) [1.1504, 1.2515] | `f5fbe59c910a7f35d3c3704dda8e853f7f091ff8a2f3302f11343d34516bb509` |

Throughput rose 14.98% to 49.65% over A across the four main paths. The three primary-reading paths still trail Rust.
For all readings, Pion moved from 0.9564× to 1.0997× Rust. The extra `all_basic` comparison with Rust remains inconclusive (LB95 0.9941×).

The release probes in `packages/pinyin/size_probe/measure.sh` have identical sizes on A and B (GNU ld 2.44).
Full and basic ELF `.rodata` measure 109,384 and 49,416 bytes, respectively. Wasm32 measures 114,213 and 57,314 bytes.
In each build, all 755 complete aligned 64-byte blocks of `pinyin_ext.bin` with at least 20 distinct byte values occurred in both full probes. Neither basic probe contained any of those blocks.

## pinyin v0.2.3

Both package versions use `PION_REV = eddb5a0e`, with old sources from `cb332355`. Linux x86-64, shared Ryzen 7 PRO 8845HS, Rust 1.100.0, release builds. CPU 13 under `flock ~/.cache/shelf/.bench-cpu.lock`, one warmup and 48 rotating rounds of `scripts/bench_compare.py`. The wait4 helper also records child user + system time. Every invocation matched stdout SHA-256 within its row. Cells give wall median/min/p95 ms · ns/op · peak MiB. Ratios use paired log times and separate one-sided 95% bounds exp(mean ± t(0.95,n−1) × SD/√n). Values above one favor the new build.

Pion 0.2.2 vs 0.2.3 and Rust `pinyin` 0.11.0. Both drivers decode the three fixtures before the hot loop (704 scalars × 25,000 repetitions). Basic rows compare against the full Rust API on these same fixtures. The suffix trial substitutes `with_tone_num_end()` for `plain()` in both drivers.

| Workload | Old | New | Rust | Old/new | Rust/new | Rust/new CPU |
|---|---|---|---|---|---|---|
| `primary` | 79.60/74.01/91.60 · 4.52 · 1.89 | 78.64/73.02/98.19 · 4.47 · 1.91 | 71.69/68.17/88.83 · 4.07 · 2.66 | 0.9891 [0.9679,1.0107] | 0.9088 [0.8944,0.9234] | 0.9048 [0.8887,0.9212] |
| `primary_basic` | 74.01/71.28/94.08 · 4.21 · 1.89 | 72.61/70.13/90.75 · 4.13 · 1.91 | 68.86/67.14/78.15 · 3.91 · 2.67 | 1.0234 [1.0033,1.0439] | 0.9392 [0.9257,0.9529] | 0.9390 [0.9257,0.9525] |
| `with_tone_num_end` | 89.31/83.18/116.89 · 5.07 · 1.84 | 88.24/82.43/136.00 · 5.01 · 1.86 | 82.72/78.66/96.80 · 4.70 · 2.67 | 0.9885 [0.9513,1.0271] | 0.8990 [0.8667,0.9325] | 0.9080 [0.8855,0.9310] |
| `all` | 262.43/236.99/341.83 · 14.91 · 1.89 | 248.16/231.35/340.34 · 14.10 · 1.92 | 293.70/275.31/340.63 · 16.69 · 2.72 | 1.0069 [0.9886,1.0256] | 1.1317 [1.1011,1.1632] | 1.1324 [1.1017,1.1639] |
| `all_basic` | 264.88/238.46/389.73 · 15.05 · 1.89 | 263.47/230.76/381.94 · 14.97 · 1.92 | 301.52/273.19/374.67 · 17.13 · 2.72 | 1.0449 [1.0139,1.0768] | 1.1307 [1.0979,1.1644] | 1.1219 [1.0929,1.1517] |

Both multi-reading rows clear parity against Rust on this run. The old build also cleared parity here, so the earlier variation between a lead and a near tie cannot be assigned to a code change. Of the two multi-reading rows, only the basic variant shows a reliable gain over the old build in this three-way run. All three primary-reading rows still trail Rust. The single-reading changes are small, with only basic primary clearing parity against the previous version.

A second 48-round run with only Rust and 0.2.3 at 25,000 repetitions gave Rust/Pion wall ratios of `all` 1.1350 [1.1094,1.1613] (290.67 vs 243.33 ms) and `all_basic` 1.1606 [1.1355,1.1863] (281.91 vs 242.09 ms).

A separate old/new check (48 rounds, 12,000 repetitions) gave 127.81 → 120.76 ms for all readings (1.0631 [1.0314,1.0958]) and 115.83 → 109.18 ms for basic all readings (1.0422 [1.0222,1.0625]). Full-range SHA-256 matches Rust across U+3000..U+D7FF and U+E000..U+323FF for both primary (41,923 hits) and all (53,457 readings).

### Lookup, allocation and hashing on `eddb5a0e`

The 0.2.2 release ELF inlines both primary entry points and both static name lookups. In the mixed driver, `0x461f6` checks the block, the checked 16-bit loads at `0x462a2` and `0x4630e` feed a mask and a register conditional move for the option. Plain and suffix string references are loaded via checked arrays at `0x4635f` and `0x463f8`, with no per-name RC call. The byte hash remains a call. The multi wrappers call `basic_multi`, which calls `pion_arr_new` even for a singleton. The caller releases the result at `0x46446`.

In 0.2.3 the primary word is already the ID or 2047. The load at `0x4cba2` goes directly to the sentinel comparison. Multi-reading lookup uses the same scalar offset in two tables, eliminating the dependency on a group base and rank. The loads remain checked and results remain independently mutable. The singleton and two-reading cases still allocate at `0x4c337` and `0x4c315` respectively.

The following 24-round probes use 12,000 repetitions. Count consumes hit counts or reading counts. Length replaces token hashing with summing spelling byte lengths. Hash resolves the plain tokens once, then hashes the stored sequence. The probes overlap and cannot be subtracted as independent costs.

| Probe | 0.2.2 | 0.2.3 | Rust | Rust/0.2.3 |
|---|---|---|---|---|
| Primary count | 18.68/18.14/20.17 · 2.21 · 1.75 | 18.04/17.64/20.75 · 2.14 · 1.71 | 16.24/15.72/19.28 · 1.92 · 2.67 | 0.9012 [0.8776,0.9254] |
| All count | 70.36/67.40/74.36 · 8.33 · 1.74 | 66.76/64.03/71.95 · 7.90 · 1.77 | 60.52/57.83/66.11 · 7.16 · 2.64 | 0.9078 [0.8893,0.9267] |
| Primary length | 20.57/20.09/22.18 · 2.44 · 1.89 | 20.25/19.46/22.13 · 2.40 · 1.86 | 15.84/15.33/17.02 · 1.88 · 2.65 | 0.7795 [0.7599,0.7995] |
| All length | 81.56/78.03/85.09 · 9.65 · 1.89 | 77.84/75.56/84.59 · 9.21 · 1.91 | 76.42/74.02/80.47 · 9.05 · 2.68 | 0.9769 [0.9614,0.9926] |
| Prepared hash | 33.50/32.95/34.42 · 3.97 · 1.77 | 33.60/33.01/36.46 · 3.98 · 1.78 | 33.67/33.33/34.33 · 3.99 · 2.45 | 0.9946 [0.9805,1.0089] |

Hashing prepared strings is close to parity. The primary count and spelling-length probes still lag. In a separate Pion control, wrapping each primary hit in a singleton array and iterating it preserved the output but raised the 0.2.2 median from 37.11 to 64.30 ms. This includes iteration and lifetime management. It does not price allocation alone.

A 24-round offset probe (25,000 repetitions) sums the masked 0.2.2 IDs under the same unsigned block guard. The checked 16-bit ImmBytes read took 18.97 ms, a checked 32-bit array copy 13.98 ms, and a pointer into that same prevalidated array 14.12 ms (checked/pointer 0.9917 [0.9554,1.0294]). The first comparison changes both storage and access width. The second gives no clear case for bypassing the check. This revision has no `imm_bytes_data_ptr` primitive.

An end-to-end 16-round check (6,000 repetitions) also tried immutable Int arrays. Packing two IDs per Int gave 19.41/20.12/56.71 ms for primary/basic primary/all, compared with 19.26/19.50/55.72 ms for the selected representation. One Int per ID gave 18.67/19.01/56.51 ms but added 41,896 B to the mixed driver. Neither established primary parity with Rust, so the package keeps the 16-bit table.

### Reachability and size

Each probe links one API family. Plain and multi use the benchmark with a fixed lookup, string uses the package size probes. The full binaries contain 755/755 high-diversity aligned 64-byte extension blocks and basic binaries contain 0/755 on both targets. Only multi clients pay for the larger side table (23,732 → 50,680 B).

| Probe | ELF B, old → new | Wasm32 B, old → new |
|---|---|---|
| plain | 229,376 → 229,376 (+0, +0.00%) | 127,517 → 127,513 (-4, -0.003%) |
| Plain basic | 167,904 → 167,904 (+0, +0.00%) | 70,628 → 70,624 (-4, -0.01%) |
| multi | 379,640 → 406,584 (+26,944, +7.10%) | 158,741 → 185,620 (+26,879, +16.93%) |
| Multi basic | 317,808 → 344,688 (+26,880, +8.46%) | 101,422 → 128,297 (+26,875, +26.50%) |
| string | 133,128 → 133,128 (+0, +0.00%) | 114,213 → 114,209 (-4, -0.004%) |
| String basic | 71,720 → 71,720 (+0, +0.00%) | 57,314 → 57,310 (-4, -0.01%) |

## pinyin v0.2.2

Linux x86-64, shared Ryzen 7 PRO 8845HS, Pion `d599b924` release, Rust 1.100.0 release. Baseline `7e066d49`.
`flock ~/.cache/shelf/.bench-cpu.lock taskset -c 6` ran `scripts/bench_compare.py` with one warmup and 48 measured rounds, rotating the starting implementation. Stdout SHA-256 matched in every invocation within each workload.
Ratios are geometric means of paired time ratios with one-sided bounds [LB95, UB95] computed as exp(mean(d) ± t(0.95, n−1) × sd(d)/√n) for log ratio d.
The 0.2.1 and 0.2.2 drivers use the three rust-pinyin fixtures, 704 decoded scalars × 25,000 repetitions. Rust uses `pinyin` 0.11.0. The suffix-only driver substitutes `p.with_tone_num_end()` for `p.plain()` in both languages. For each implementation the cells give median/min/p95 ms · ns per scalar · peak RSS in MiB.

| Workload | Old | Candidate | Rust | Old/new | Rust/new |
|---|---|---|---|---|---|
| `primary` | 155.592/109.522/185.358 · 8.84 · 1.83 | 136.726/94.123/181.371 · 7.77 · 1.86 | 100.266/81.741/122.669 · 5.70 · 2.64 | 1.1192 [1.0846,1.1549] | 0.7319 [0.7031,0.7618] |
| `primary_basic` | 153.954/121.703/255.690 · 8.75 · 1.78 | 135.656/108.193/183.032 · 7.71 · 1.86 | 105.162/84.736/177.938 · 5.98 · 2.66 | 1.2051 [1.1362,1.2783] | 0.7971 [0.7609,0.8351] |
| `all` | 355.546/279.950/505.448 · 20.20 · 1.82 | 355.875/271.599/412.257 · 20.22 · 1.90 | 350.016/304.893/429.287 · 19.89 · 2.77 | 1.0316 [1.0016,1.0626] | 1.0153 [0.9839,1.0477] |
| `with_tone_num_end` | 107.512/91.547/224.176 · 6.11 · 1.73 | 105.504/89.940/249.057 · 5.99 · 1.74 | 91.214/83.789/176.045 · 5.18 · 2.69 | 1.0004 [0.9755,1.0260] | 0.8252 [0.7912,0.8607] |
| `all_basic` | 317.876/259.858/573.630 · 18.06 · 1.83 | 333.113/259.114/593.080 · 18.93 · 1.86 | 336.368/293.731/523.040 · 19.11 · 2.77 | 0.9703 [0.9305,1.0117] | 1.0104 [0.9779,1.0439] |

Only the `plain()` lookup changes. The suffix-only executables are byte-identical across the two Pion builds. Primary and basic primary throughput rose 11.92% and 20.51% on paired log ratios. The mixed driver’s `all_basic` median increased 4.79%. Its paired ratio interval spans parity and cannot rule out a small slowdown. A separate driver fixed to basic multi-reading output, with no `plain()` call, produced byte-identical stripped ELFs (207,640 B, SHA-256 `74a95973532ec0b1075f44021817b82f2668f82a98693c250f25644ac88c3809`). Changes in all-reading times do not establish a faster multi-reading algorithm.
The full-range check against Rust covers U+3000..U+D7FF and U+E000..U+323FF. SHA-256 matched for both primary (`c4466376cae4fc3ad7f798a45967a392433754aa2a9d40e2386d0a364fdd9ffd`) and all readings (`3520ae133b74e37984ae05c0e06e3b9f54fe2689bae5b303b8117f12e09f0681`).

### Historical lookup and hashing probes for 0.2.1

The following 36-round diagnostics use 0.2.1. Both drivers decode the input once before the hot loop. For `length`, replace the token hash with addition of the spelling's UTF-8 byte length, retaining lookup, the hit count and newline mixing. For `hash`, resolve each primary spelling once before the repetitions, store `"-"` for misses and hash the stored sequence including commas and newlines in every repetition. Only compare equal modes. These timings overlap and cannot be subtracted as independent stages.

| Workload | Implementation | Median/min/p95 ms | ns/op | MB/s | Peak MiB | Baseline/time [LB95, UB95] |
|---|---|---:|---:|---:|---:|---:|
| primary-plain-full | pion | 112.637/95.674/177.120 | 6.40 | – | 1.82 | 1 |
|  | rust | 80.464/73.178/106.656 | 4.57 | – | 2.66 | 1.4474 [1.3804,1.5177] |
| primary_basic-plain-full | pion | 125.087/92.466/187.428 | 7.11 | – | 1.81 | 1 |
|  | rust | 90.376/73.541/134.475 | 5.13 | – | 2.62 | 1.3931 [1.3401,1.4482] |
| primary-plain-length | pion | 89.180/67.655/133.805 | 5.07 | – | 1.82 | 1 |
|  | rust | 48.870/38.010/63.927 | 2.78 | – | 2.68 | 1.9010 [1.8081,1.9986] |
| primary_basic-plain-length | pion | 78.726/66.772/108.355 | 4.47 | – | 1.81 | 1 |
|  | rust | 44.409/38.028/67.438 | 2.52 | – | 2.65 | 1.7302 [1.6659,1.7970] |
| primary-plain-hash | pion | 74.516/70.849/80.104 | 4.23 | – | 1.74 | 1 |
|  | rust | 75.053/70.733/79.446 | 4.26 | – | 2.49 | 1.0053 [0.9927,1.0181] |
| primary-with_tone_num_end-full | pion | 106.449/92.523/130.000 | 6.05 | – | 1.76 | 1 |
|  | rust | 89.703/84.695/97.523 | 5.10 | – | 2.65 | 1.1959 [1.1627,1.2301] |
| primary-with_tone_num_end-length | pion | 52.219/44.207/76.134 | 2.97 | – | 1.74 | 1 |
|  | rust | 36.115/32.265/56.934 | 2.05 | – | 2.66 | 1.3943 [1.3387,1.4521] |
| primary-with_tone_num_end-hash | pion | 81.090/79.226/83.371 | 4.61 | – | 1.74 | 1 |
|  | rust | 81.372/79.389/83.171 | 4.62 | – | 2.51 | 0.9983 [0.9965,1.0000] |

With the strings prepared, Pion/Rust time ratios are 1.0053 (plain) and 0.9983 (suffix). With lookup and lengths they are 1.9010 and 1.3943. The suffix path already indexes by pronunciation ID. In the 0.2.1 x86-64 `objdump -d` output, the basic lookup uses `movzwl` at 0xe2a2 or 0xe30e, masks the low 11 bits and uses a register conditional move for the optional result. The plain spelling then needs another checked 16-bit load at 0xe391, a nine-bit mask and an indexed string pointer. Rust loads the ID at 0xb75a6 and computes the row address at 0xb75bb–0xb75c6. The Pion 0.2.2 loop indexes the spelling pointers at 0x1535f–0x15380 without the metadata read. Both versions retain the out-of-line byte hash. An intermediate 32-bit metadata array retained the dependent read and gave a primary LB95 of 0.9942.

### Size and reachability

The generated table now has 1,549 references to 426 distinct unmarked spellings. The compact dictionary remains in use for bulk transliteration. The plain-only probe chooses 北 or 中 from the argument count, calls `to_pinyin` or `to_pinyin_basic`, and prints only `plain()`. The string probes use `size_probe` and `size_probe/basic`. Each full ELF and Wasm32 module contains all 755 aligned 64-byte blocks of `pinyin_ext.bin` with at least 20 distinct byte values. All basic modules contain 0/755.

| Probe | ELF bytes, old → new | Wasm32 bytes, old → new |
|---|---:|---:|
| Plain | 196,976 → 226,080 (+29,104, +14.78%) | 112,069 → 117,762 (+5,693, +5.08%) |
| Plain basic | 134,872 → 163,976 (+29,104, +21.58%) | 55,167 → 60,860 (+5,693, +10.32%) |
| String | 135,312 → 135,312 (0%) | 114,213 → 114,213 (0%) |
| String basic | 77,328 → 77,328 (0%) | 57,314 → 57,314 (0%) |

Benchmark SHA-256 digests follow. Each basic mode matches its full equivalent.

- `primary` — `f4b2d211cf236e354d7936e16494f978b20703ee1d4143560ff5a7f8bf3ee738`
- `all` — `f5fbe59c910a7f35d3c3704dda8e853f7f091ff8a2f3302f11343d34516bb509`
- `with_tone_num_end` — `f91c30c3de01bec1af28b5095d8aba16e56da72e292164c1d9e45734c0e709ff`

## fts v0.2.0 默认路径

同一 Linux x86-64 主机，固定单核，编译器 `974cc451`。两个 release 产物均使用 `Index::new()`，依次建索引和查询同一份 150,000 文档的多语言语料（9,509,991 B）。基线为 `ea04b588` 上的 FTS 0.1.1。建索引加 30 次查询中位数下降 4.3%，加 600 次查询中位数上升 1.9%，峰值 RSS 相近。

`sh packages/fts/bench/compare_default.sh <baseline-checkout>`。

### FTS default: 150,000 docs + 30 queries

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `3348 B` (`sha256:7852433a5dd5c767...`) | Input: `9509991 B`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs baseline) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `baseline` | 216.651 | 207.210 | 231.951 | 43.90 | 77.80 MiB | 1.00x (baseline) |
| `current` | 207.359 | 206.870 | 222.596 | 45.86 | 77.78 MiB | 1.04x |

_SHA-256 verified identical across all implementations and rounds: `7852433a5dd5c76730fbe43959600539a31f2cf7343bf010df79fd433bbc98a2`._

### FTS default: 150,000 docs + 600 queries

Platform: `Linux x86_64` | Warmup: `1` | Rounds: `5` (strictly interleaved) | Stdout: `3351 B` (`sha256:f17b750877fc45f9...`) | Input: `9509991 B`

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs baseline) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `baseline` | 617.940 | 605.023 | 689.496 | 15.39 | 77.75 MiB | 1.00x (baseline) |
| `current` | 629.500 | 617.146 | 636.205 | 15.11 | 77.80 MiB | 0.98x |

_SHA-256 verified identical across all implementations and rounds: `f17b750877fc45f934f7efc501dc50791f6252070cbc11e448aec9ca4d5cb425`._

### y_protocols (Sync & Awareness)

Head-to-head against official Node.js `y-protocols@1.0.7` + `yjs@13.6.33` + `lib0@0.2.121` (`Linux x86_64`, warmup 1, rounds 5, strictly interleaved). Timing values are median / minimum / p95 in ms. Rate and peak RSS pairs are Node.js / Pion. Speedup is Node.js median divided by Pion median.

*Scope note*: For Awareness, Node.js `y-protocols` parses/serializes JSON objects (`JSON.parse` / `JSON.stringify`) and performs deep object comparison (`equalityDeep`) per update, whereas Pion `y_protocols` stores raw UTF-8 JSON strings and performs canonical JSON value equality only when raw strings differ (fast-pathing identical strings). Baseline numbers were measured at `fcb5d32e` (`y-protocols@1.0.7`). In the Awareness benchmark stdout, `final_hex` reports the hex-encoded byte length (`last_all.length * 2`) confirming wire-size parity.

| Workload | Node.js `y-protocols` ms | Pion ms | Rate (ns/op) | Peak RSS (MiB) | Speedup | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Sync handshake + live Update (2,000 iters) | 593.052 / 455.101 / 960.315 | 18.568 / 14.501 / 20.234 | 296526.14 / 9284.10 | 92.05 / 2.12 | 31.94x | `f1930cf20d2d4d139c3e2f0219b248f8b3add93c787ba6d864bdf39b992ae3b3` |
| Awareness 50-peer × 500-round encode/apply (25,000 updates) | 420.709 / 365.836 / 437.563 | 21.828 / 20.591 / 24.219 | 16828.37 / 873.12 | 86.80 / 1.97 | 19.27x | `3f5a08a54b35cbb111341859ae2ba4c8d28bb9c64d125a7ee7350d6321a4f13b` |

## html_to_markdown

`html_to_markdown` 0.1.0（`2ae076cd`）、0.1.1 与 Rust [`htmd` 0.7.0](https://crates.io/crates/htmd/0.7.0)。
Linux x86_64，AMD Ryzen 7 PRO 8845HS，Pion `4dead7c2`，Rust 1.100.1。三个 release 程序每轮各转换 20 次。
同机互斥锁下绑定 CPU 4，`scripts/bench_compare.py` 预热 1 轮、交替测量 21 轮，逐轮核对完整 stdout。
采样前后 1/5/15 分钟负载分别为 37.61/25.04/14.77 和 37.34/25.58/15.11。

| 语料 | 实现 | 中位数 / 最小值 / p95（ms） | 吞吐（MB/s） | 峰值 RSS（MiB） | 相对 htmd 速度 |
| --- | --- | ---: | ---: | ---: | ---: |
| 正文 (186,589 B × 20) | htmd | 66.606 / 62.306 / 77.790 | 56.03 | 5.12 | 1.00× |
| 正文 (186,589 B × 20) | Pion 0.1.0 | 111.653 / 106.861 / 127.546 | 33.42 | 4.00 | 0.60× |
| 正文 (186,589 B × 20) | Pion 0.1.1 | 25.149 / 21.945 / 31.229 | 148.39 | 2.57 | 2.65× |
| 混合 (177,845 B × 20) | htmd | 148.345 / 119.610 / 186.396 | 23.98 | 5.95 | 1.00× |
| 混合 (177,845 B × 20) | Pion 0.1.0 | 264.497 / 227.999 / 290.705 | 13.45 | 5.76 | 0.56× |
| 混合 (177,845 B × 20) | Pion 0.1.1 | 25.643 / 18.389 / 28.568 | 138.71 | 4.36 | 5.79× |

正文中位耗时减少 86.504 ms（77.5%），混合减少 238.854 ms（90.3%）。两份手册都能单遍转换。
带链接、表格或需 HTML 纠错的文档会丢弃已写前缀，重新走 DOM 和 AST 路径，不能据此推算这类输入的提速。

另在 0.1.0 的 release 临时副本中用单调时钟分段计时，每份语料累加 20 次，百分比以四段总和为分母。
计时不含进程启动、文件读写和各轮结束后的对象释放，因此总和与上表不同。

| 语料 | HTML 解析（ms） | DOM 校验（ms） | 构建 Markdown AST（ms） | 序列化（ms） |
| --- | ---: | ---: | ---: | ---: |
| 正文 | 38.168 (42.14%) | 0.474 (0.52%) | 25.236 (27.86%) | 26.700 (29.48%) |
| 混合 | 129.184 (56.41%) | 1.124 (0.49%) | 59.180 (25.84%) | 39.514 (17.25%) |

独立运行 `--profile=alloc,rc`，正文托管分配由 1,177,527 次降至 112,367 次（−90.5%），混合由 2,773,527 次降至 287,367 次（−89.6%）。

- Prose SHA-256 `6367c19eb6469940e48f618e0705ebeb3390feac4c8fcb6a7c8e05a716acd73c`
- Mixed SHA-256 `0ad7512fb594e9ef810ff7464206d4a393a2a8f4e16c1571546adf8579e013e9`

[复现命令和覆盖范围](packages/html_to_markdown/README.md#benchmark)

## font_subset

Linux x86-64, AMD Ryzen 7 PRO 8845HS. Both Pion versions used native release
builds with compiler `1c9c44f7d3a92360c327e982129c0a49d164cedf`. The 0.2.0
baseline was built from `a00238af`. We pinned all processes to CPU 3 under
one exclusive benchmark lock. Load averages went from 7.20 / 11.31 / 12.69
to 7.22 / 11.05 / 12.57. Each input had one warmup followed by 45 interleaved
rounds for static fonts and nine for CFF2. Each round rotated the old Pion,
new Pion and reference implementations through `scripts/bench_compare.py`.

Each process read the font once, subset the same requested GIDs with cmap
disabled, and reported advances and side bearings from the result. Timing
includes startup, input, serialization and reporting. Throughput counts input
bytes times subsets per round. The ratio divides the reference median by
the Pion median. Rust used static `subsetter` 0.2.6. Its variation feature
produces static TrueType, so variable CFF2 uses FontTools 4.69.1 on Python
3.13.5 to preserve variation data.

| Input (size, GIDs, subsets/round) | Implementation | Median / min / P95 (ms) | Input MB/s | Peak RSS (MiB) | Output (bytes) | vs reference |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Noto Sans Regular TTF (512.67 KB, 98, 25) | Pion 0.2.0 | 5.170 / 3.949 / 5.944 | 2478.93 | 3.02 | 19,756 | 1.00× |
|  | Pion 0.2.1 | 4.665 / 3.645 / 6.166 | 2747.30 | 4.79 | 19,756 | 1.11× |
|  | Rust | 5.159 / 3.979 / 6.316 | 2484.24 | 3.56 | 19,888 | — |
| Nimbus Sans Regular Name-keyed CFF1 (82.26 KB, 98, 25) | Pion 0.2.0 | 6.075 / 4.529 / 7.353 | 338.55 | 4.14 | 15,300 | 1.12× |
|  | Pion 0.2.1 | 5.592 / 4.051 / 7.054 | 367.78 | 4.00 | 15,280 | 1.22× |
|  | Rust | 6.811 / 5.949 / 9.529 | 301.94 | 3.32 | 8,044 | — |
| Noto Sans CJK JP Regular CID-keyed CFF1 (16.47 MB, 102, 5) | Pion 0.2.0 | 15.578 / 14.744 / 21.515 | 5285.60 | 21.59 | 44,388 | 0.70× |
|  | Pion 0.2.1 | 9.345 / 8.923 / 12.692 | 8810.72 | 21.10 | 21,688 | 1.16× |
|  | Rust | 10.829 / 10.023 / 15.037 | 7603.30 | 19.63 | 11,264 | — |
| Source Serif 4 Variable Roman CFF2 (1.88 MB, 98, 3) | Pion 0.2.0 | 6.921 / 5.001 / 10.256 | 816.65 | 4.27 | 85,124 | 210.77× |
|  | Pion 0.2.1 | 6.615 / 4.967 / 9.291 | 854.54 | 6.07 | 85,124 | 220.54× |
|  | FontTools | 1458.816 / 1291.559 / 1841.599 | 3.87 | 58.82 | 80,908 | — |

CJK median time fell by 6.233 ms (40.0%). The CFF1 writer tracks live
subroutines per INDEX, emits empty interior slots, and trims trailing slots
within the same Type 2 bias band. This saved 22,700 bytes (51.1%) while
keeping call operands and CIDs stable. The output remains 10,424 bytes
larger than Rust's. All INDEX offsets are still checked. SFNT checksum
adjustment reuses each aligned table sum. TTF and CFF2 peak RSS rose by
1.77 and 1.80 MiB respectively. Their median RSS was 2.83 → 2.84 MiB
and 4.09 → 4.18 MiB.

SHA-256 matched across implementations and rounds for every metrics report.
Output fonts differ in retained tables and subroutine slots. The CJK input
was TTC face 0 saved as a standalone SFNT with timestamps retained.

| Input | Source SHA-256 | Metrics stdout SHA-256 |
| --- | --- | --- |
| Noto Sans Regular TTF | `89c3c497f618fdaa0b2d1e98fef93582f28c71debd2c4a8cdf41f190ced2909d` | `1a45be89fa4de30e1408989f57540405023dc1a8a2a6393fc0d92b6091eb6f10` |
| Nimbus Sans Regular Name-keyed CFF1 | `7c25be4d78155523080ab85b10277150657ff7dabbcad7037bdd536c9b6d0d08` | `cd8682be50f2cff25734a0294df3b39991ac47cd0886ccdeed8d8a18c877793c` |
| Noto Sans CJK JP Regular CID-keyed CFF1 | `828bf816295d2f293f5f25f09777b3be53ff981df1ec1d7a57cc66f12b50ab55` | `8f8e25b2d5c50711ba7dd732e7630ca1949ecee2b86995ddb11cd7b00f241699` |
| Source Serif 4 Variable Roman CFF2 | `867b73c6a954a4a64616906d179f94572a748790a1d022ebeeff07f56ea0221a` | `266496236f6ea7cf8fc522318e1171e19c42e9ebd5a78ecf21cace6ada8cace3` |

FontTools verified 258 static and 2,180 variable per-glyph comparisons of
outlines, bounds and horizontal metrics in both GID modes. The variable
checks covered five axis locations. Native and Wasm32 dev and release smoke
tests shared SHA-256 `86b35eb28435ec85dad76a2cfdabe2dba7a8e0fe4c53d50a3ea2e1b6ca44dbb4`.
Eight threads ran 50 rounds each with zero mismatches.
See the [benchmark guide](packages/font_subset/bench/README.md).

## Folio rendering 0.1.7 and sparse strip 0.1.6

[Measurements, controls and all 77 checksums](packages/folio/bench/reports/native-render-017.md)

The release source is `d5838631c67e447538b5bb6a8e6d8026dfd30c7a` (Folio 0.1.7 and sparse_strip 0.1.6). A is `cb332355`, B is `3bb26f8b`, C is the release source. The builds use Pion `eddb5a0ea176b6c93850fad48b804008354ca557`, Linux x86-64, Ryzen 7 PRO 8845HS. H is Hayro O3, V is Vello CPU 0.3.0 u8. The PDF comparison covers 11 priority pages with identical output. The separate verification compares 77 complete B and C records.

C led H on 8/11 by point estimate and 7/11 by lower bound. C led V on 7/9 by point estimate and 7/9 by lower bound among nine matching modes. The different curved stroke stays outside that count.

- 4 (B → C) 0.5597 → 0.5381 ms (-3.86%). Paired B/C 1.0369. H/C 0.7696.
- 7 (B → C) 8.9572 → 8.9104 ms (-0.52%). Paired B/C 1.0066. H/C 0.6595.
- cold (B → C) 72.4842 → 68.8075 ms (-5.07%). Paired B/C 1.0340. V/C 0.6347.
- affine (B → C) 101.7463 → 113.0299 ms (+11.09%). Paired B/C 0.9414. V/C 0.5896.
- long (B → C) 31.9136 → 24.7748 ms (-22.37%). Paired B/C 1.3462. V/C 4.4252.
- stroke (B → C) 36.6073 → 35.5381 ms (-2.92%). Paired B/C 1.0252. V/C 1.9042.
- stroke (A → C) 31.3212 → 34.0037 ms (+8.56%). Paired A/C 1.0042.
- 70 (A → C) 52.2516 → 51.2708 ms (-1.88%). Paired A/C 1.0729.
- 41 (A → C) 487.1005 → 416.0960 ms (-14.58%). Paired A/C 1.0899.
- 44 (A → C) 41.2540 → 39.1088 ms (-5.20%). Paired A/C 1.0206.

- Reverse lower bounds above one (guard, both clocks checked) — none.
- Reverse lower bounds above one (pdf, both clocks checked) — none.
- Reverse lower bounds above one (strip, both clocks checked) — affine steady, affine cpu.
- Reverse lower bounds above one (stress, both clocks checked) — none.

The first affine triplets showed a slowdown on both clocks. Two further 31-round checks gave wall B/C of 1.023 and 1.002 and process CPU B/C of 1.021 and 1.010. Neither repeated the slowdown. A small regression remains possible. Cold and affine still trail Vello. Pages 4 and 7 still trail Hayro. Only 4 showed a clear improvement against B on both the original and repeat runs.

All 77 complete Pion records matched. Each of the four native/Wasm32 debug/release configurations passed 774 tests across eight packages. Eight Wasm32 smoke programs passed. Three eight-thread programs reported `wrong=0`. The workspace passed 11,133 tests. Public declarations were unchanged. Library checks found zero World uses or mutable global annotations. Catalog and dependency checks passed. Index verification retained four known warnings.

## Folio rendering 0.1.6 and sparse strip 0.1.5

[All 77 checksums, profiles, measurements and experiments](packages/folio/bench/reports/native-render-016.md)

A is `cb3323559fadbb9134fa4853e7a4a8d87fe7b046`. B is the tested source commit `729fd618bfce2c881a3482d76583dfca0ee02e3b`. The following documentation commit changes no package code. Both release builds use `PION_REV = eddb5a0ea176b6c93850fad48b804008354ca557` with Folio → `folio_syntax 0.1.2` → `flate 0.1.11`. H is Hayro O3 and V is Vello CPU 0.3.0 with the u8 pipeline.

All 77 Pion page records matched on dimensions, status and RGBA SHA-256. Across eight packages, native and Wasm32 debug and release each passed 771/771 tests, including 199 in sparse_strip. All eight Wasm smoke tests passed. Three eight-thread smokes reported `wrong=0`. The workspace passed 11,127/11,127 tests. Public declarations were unchanged. Library checks found zero World uses or mutable global annotations. Catalog, dependency and index checks passed with four known index warnings.

### Results and limits

- Long fell from 112.355 to 21.420 ms per process. Paired A/B was 5.1819 (lower bound 5.0085), and V/B was 3.5560. Peak RSS rose from 3.36 to 3.48 MiB. Cold and affine improved by factors of 1.0581 and 1.0692, but V/B remained 0.6120 and 0.6162. Seven of nine equal-output modes beat Vello by the lower bound.
- In the 31-round triplets, seven of eleven equal-output rows had H/B above one. Six had lower bounds above one (18, 31, 33, 39, 66 and 68). On 4 the A/B ratio improved to 1.0634 (lower bound 1.0310), but H/B remained 0.7211. On 7 A/B was 1.0128 (lower bound 0.9997) and H/B was 0.6602. Timing differences on these two rows remain substantial.
- H/B on 32 and 67 changed from 0.9734 and 0.9986 to 1.0121 and 1.0256 in a separate 63-round check. Only 67 cleared one by the lower bound in that repeat. On 42 H/B varied from 1.0057 to 1.2935. Results near one are sensitive to the batch and do not demonstrate equivalence.
- On 39, steady wall and process CPU A/B were 0.9870 and 1.0009. On 68 the respective ratios were 1.0224 and 1.0107. Neither page reproduced a statistically clear slowdown. The initial stroke B/A lower bound of 1.0076 fell to 0.9904 on repeat. Fill A/B was 0.9774 and 1.0058, with no clear gain or slowdown.
- **Row 70 remains a regression risk.** Its first B/A steady wall lower bound was 1.0032. On repeat the bound fell to 0.9985, but both A/B estimates (0.9698 and 0.9660) favored A. Process CPU A/B was 0.9780 and 0.9722. The second run does not rule out a slowdown.
- **Row 41 still shows a process CPU regression.** In 24 triplets steady wall B/A was 1.0215 (lower bound 0.9776) and process CPU B/A was 1.0374 (lower bound 1.0025). The two 12-round blocks had markedly different baseline wall medians (448.2853 and 635.7703 ms). Their wall B/A ratios were 1.0327 and 1.0105, and CPU ratios were 1.0315 and 1.0434. Both blocks enter the table. The disassembly below does not establish the cause.

### Measurements

All runs used the shared benchmark lock and CPU 12 on a Linux x86-64 Ryzen 7 PRO 8845HS. Times are ms. Single times are medians, triples are min/median/nearest-rank p95 and Δ compares medians. Ratios show paired geometric means and one-sided 95% Student t lower bounds on log ratios transformed back to the original scale. The third value for A/B is the B/A lower bound. Values above one for that reverse bound signal a slowdown. Bounds are per comparison, without multiplicity adjustment.

PDF processes rotated through all six triplet orders or alternated pairs with one discarded round per batch. Steady samples are the mean after omitting the first render of 16 on 4, three on 41 and six elsewhere. Row 41 uses two 12-round blocks, each with a warm-up. The CLI hashes the first render. Row 41 produces different pixels in H and is excluded from parity counts. A/B-only rows are Pion guards.

| Row | Document, page and px | N | A | B min/med/p95 | Δ | A/B, LB, reverse LB | H | H/test, LB | Pixels |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | `vector_paths` p0 @1024 | 31 | 0.4486 | 0.4200/0.4446/0.5582 | -0.89% | 1.0020/0.9677/0.9639 | — | — | A/B |
| 4 | `path_rendering_16` p0 @256 | 31 | 0.5637 | 0.5231/0.5433/0.6904 | -3.61% | 1.0634/1.0310/0.9117 | 0.3808 | 0.7211/0.6975 | exact |
| 7 | `integration_coat_of_arms` p0 @256 | 31 | 8.3300 | 8.0692/8.3106/8.7548 | -0.23% | 1.0128/0.9997/0.9746 | 5.4215 | 0.6602/0.6494 | exact |
| 18 | `fonts_type1_latex` p0 @1024 | 31 | 8.1882 | 7.3742/8.1540/10.5202 | -0.42% | 0.9989/0.9654/0.9675 | 9.2653 | 1.1338/1.1102 | exact |
| 31 | `stream_jpx_1` p2 @1024 | 31 | 5.5330 | 5.1558/5.4462/6.5032 | -1.57% | 1.0024/0.9827/0.9780 | 6.0960 | 1.0996/1.0730 | exact |
| 32 | `image_ccit_3` p0 @1024 | 31 | 3.7668 | 3.6310/3.8216/4.5740 | +1.45% | 0.9894/0.9724/0.9934 | 3.7489 | 0.9734/0.9447 | exact |
| 33 | `pdfjs_ccitt_EndOfBlock_false` p0 @1024 | 31 | 0.6300 | 0.5904/0.6232/0.7034 | -1.08% | 1.0055/0.9854/0.9747 | 0.8850 | 1.4034/1.3564 | exact |
| 39 | `pdfjs_alphatrans` p0 @1024 | 31 | 1.3224 | 1.2568/1.3222/1.7446 | -0.02% | 0.9870/0.9613/0.9868 | 2.2756 | 1.7265/1.6468 | exact |
| 41 | `pattern_shading_type6_2` p0 @1024 | 24 | 469.0475 | 454.7990/491.3737/757.0125 | +4.76% | 0.9789/0.9368/0.9776 | 1697.4805 | 3.7825/3.4042 | diff |
| 42 | `pattern_tiling_nested` p0 @1024 | 31 | 3.7168 | 3.6196/3.7096/3.8278 | -0.19% | 1.0191/0.9954/0.9584 | 3.7566 | 1.0057/0.9899 | exact |
| 44 | `corpus_0004641` p43 @1024 | 31 | 33.6386 | 30.5102/33.6786/43.4848 | +0.12% | 1.0178/0.9838/0.9496 | — | — | A/B |
| 66 | `image_jbig2_2` p2 @1024 | 31 | 13.8392 | 13.5480/13.8272/14.2940 | -0.09% | 1.0072/1.0009/0.9867 | 14.0322 | 1.0239/1.0109 | exact |
| 67 | `image_jbig2_2` p3 @1024 | 31 | 14.3822 | 13.9922/14.3350/15.7542 | -0.33% | 0.9915/0.9809/0.9978 | 14.4276 | 0.9986/0.9857 | exact |
| 68 | `image_jbig2_2` p4 @1024 | 31 | 13.6550 | 13.1836/13.4848/14.9544 | -1.25% | 1.0224/1.0036/0.9602 | 14.2735 | 1.0571/1.0343 | exact |
| 70 | `pdfjs_freeculture` p0 @1024 | 31 | 35.5930 | 34.9890/36.8682/40.6230 | +3.58% | 0.9698/0.9434/1.0032 | — | — | A/B |

Process CPU in ms per invocation, including startup, hashing and copies.

| Row | A | B | A/B, LB, reverse LB | H | H/test, LB |
| --- | --- | --- | --- | --- | --- |
| 2 | 19.4100 | 19.3880 | 1.0009/0.9864/0.9845 | — | — |
| 4 | 11.7160 | 11.3120 | 1.0608/1.0294/0.9147 | 9.6670 | 0.8543/0.8280 |
| 7 | 55.5980 | 55.4470 | 1.0057/0.9938/0.9826 | 37.6490 | 0.6851/0.6740 |
| 18 | 71.7820 | 71.7780 | 0.9985/0.9746/0.9775 | 76.5840 | 1.0659/1.0484 |
| 31 | 53.7700 | 52.6430 | 1.0031/0.9877/0.9817 | 55.1020 | 1.0297/1.0118 |
| 32 | 36.8930 | 36.7040 | 1.0044/0.9902/0.9816 | 35.1440 | 0.9509/0.9308 |
| 33 | 18.3780 | 18.2800 | 1.0049/0.9936/0.9839 | 18.2690 | 1.0072/0.9885 |
| 39 | 22.9570 | 22.7380 | 1.0009/0.9837/0.9819 | 27.1690 | 1.1920/1.1600 |
| 41 | 1432.8550 | 1512.0980 | 0.9640/0.9315/1.0025 | 5035.6180 | 3.4734/3.3011 |
| 42 | 42.8270 | 42.7940 | 1.0074/0.9927/0.9781 | 39.6790 | 0.9201/0.9071 |
| 44 | 236.8360 | 239.9970 | 1.0163/0.9839/0.9526 | — | — |
| 66 | 105.1010 | 104.9480 | 1.0046/0.9995/0.9905 | 103.4790 | 0.9886/0.9788 |
| 67 | 108.2530 | 108.7730 | 0.9893/0.9773/0.9986 | 105.3260 | 0.9657/0.9532 |
| 68 | 104.1410 | 103.8100 | 1.0107/0.9943/0.9735 | 105.6130 | 1.0102/0.9918 |
| 70 | 253.7940 | 261.6390 | 0.9780/0.9548/0.9982 | — | — |

### Independent checks near parity

We selected 32, 42 and 67 for a follow-up because they had H/B point estimates within 3% of one. A second 63-round triplet run used the same builds, inputs and repeats. We repeated the 31 A/B pairs on 70 after a reverse bound above one. These observations do not replace the first samples.

| Row | Document, page and px | N | A | B min/med/p95 | Δ | A/B, LB, reverse LB | H | H/test, LB | Pixels |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 32 | `image_ccit_3` p0 @1024 | 63 | 4.0146 | 3.7958/4.0902/5.1940 | +1.88% | 0.9945/0.9637/0.9744 | 4.2099 | 1.0121/0.9898 | exact |
| 42 | `pattern_tiling_nested` p0 @1024 | 63 | 4.0228 | 3.7376/3.9876/5.6098 | -0.88% | 0.9968/0.9767/0.9829 | 5.3658 | 1.2935/1.2674 | exact |
| 67 | `image_jbig2_2` p3 @1024 | 63 | 15.1736 | 14.6676/15.0270/16.7592 | -0.97% | 0.9983/0.9887/0.9921 | 15.4271 | 1.0256/1.0132 | exact |
| 70 | `pdfjs_freeculture` p0 @1024 | 31 | 36.6306 | 35.1986/38.7688/55.9506 | +5.84% | 0.9660/0.9317/0.9985 | — | — | A/B |

Process CPU in ms per invocation, including startup, hashing and copies.

| Row | A | B | A/B, LB, reverse LB | H | H/test, LB |
| --- | --- | --- | --- | --- | --- |
| 32 | 39.2460 | 40.2490 | 0.9821/0.9604/0.9957 | 39.7060 | 0.9755/0.9608 |
| 42 | 48.6010 | 47.4110 | 1.0092/0.9928/0.9748 | 52.9760 | 1.0982/1.0800 |
| 67 | 114.5890 | 113.9340 | 0.9951/0.9857/0.9954 | 114.8650 | 1.0040/0.9940 |
| 70 | 261.9330 | 273.2170 | 0.9722/0.9424/0.9970 | — | — |

### Sparse strip

Each implementation ran 400 frames per process in two warm-ups and 31 measured rounds with rotating order. The runner checked the SHA-256 of the 65-byte stdout record on each run. One operation is 1/64 frame, except blend (1/128), raster and long (one frame). Long reuses one 4,097-element closed path across frames, including initial admission. It measures reuse, not new geometry each frame. For stroke-curves, a diagnostic copy of the runner required the distinct 015 Vello digest and identical A/B digests. Vello timing for this case is excluded from rankings.

| Mode | A | B | Δ | A/B, LB, reverse LB | V | V/B, LB | B ns/op | MiB A/B/V | A/B stdout SHA prefix |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill | 15.7400/16.8405/21.1510 | 15.8706/17.2034/22.6209 | +2.15% | 0.9774/0.9398/0.9837 | 38.0055/41.0060/46.9059 | 2.3326/2.2749 | 672 | 2.87/2.85/3.64 | 7778fa9fa378 |
| stroke | 20.5050/21.3309/23.9601 | 20.5708/21.9817/27.3851 | +3.05% | 0.9648/0.9379/1.0076 | 39.5927/42.1625/48.5520 | 1.9004/1.8466 | 859 | 2.96/2.99/3.70 | 86bbfa6ee36d |
| clip | 30.6920/32.6611/39.0082 | 31.1218/32.3725/43.5637 | -0.88% | 0.9933/0.9609/0.9739 | 51.4643/54.2166/58.6689 | 1.6329/1.5830 | 1265 | 2.95/2.97/3.64 | 0e8e822a1049 |
| raster | 8.4346/8.8253/10.8480 | 8.5321/8.8422/10.7942 | +0.19% | 0.9959/0.9601/0.9680 | 13.0813/13.9698/15.7598 | 1.5529/1.5070 | 22105 | 2.85/2.87/3.61 | 0e8e822a1049 |
| alias | 15.8378/16.6800/21.5243 | 15.9198/16.7236/18.6878 | +0.26% | 1.0097/0.9862/0.9673 | 38.0118/40.0847/45.4272 | 2.3842/2.3315 | 653 | 2.87/2.85/3.63 | e5a2ba036ea5 |
| blend | 43.7953/47.4359/73.3525 | 44.7114/49.8829/60.5264 | +5.16% | 0.9860/0.9438/0.9707 | 69.5462/75.0901/87.2601 | 1.5191/1.4717 | 974 | 3.07/3.09/3.67 | 2178d597144f |
| cold | 56.6936/58.4755/66.1559 | 52.8194/54.9316/59.8530 | -6.06% | 1.0581/1.0410/0.9298 | 31.9977/33.6934/40.3667 | 0.6120/0.5967 | 2146 | 2.87/2.84/3.58 | 65edbd3c40dc |
| affine | 66.4669/70.3948/85.0926 | 62.7777/66.4609/74.9931 | -5.59% | 1.0692/1.0394/0.9092 | 37.9399/40.4991/48.4794 | 0.6162/0.6014 | 2596 | 2.99/2.87/3.62 | f7d67d3db637 |
| long | 101.2432/112.3549/126.7131 | 19.5533/21.4204/26.6065 | -80.94% | 5.1819/5.0085/0.1865 | 72.4663/76.5164/87.8896 | 3.5560/3.4420 | 53551 | 3.36/3.48/3.91 | 19ddbf52854d |
| stroke-curves (diff) | 18.8357/20.0938/26.1942 | 18.4029/20.2010/25.9756 | +0.53% | 1.0051/0.9800/0.9701 | 86.8951/90.5697/98.7025 | diff | 789 | 2.84/2.87/3.89 | dcb965469a1e |

Independent 31-round repeats used the same builds and frame count on stroke and fill. Neither batch replaces the other.

| Mode | A | B | Δ | A/B, LB, reverse LB | V | V/B, LB |
| --- | --- | --- | --- | --- | --- | --- |
| stroke | 21.4064 | 21.5922 | +0.87% | 0.9927/0.9760/0.9904 | 41.0545 | 1.9234/1.8842 |
| fill | 16.2440 | 16.3651 | +0.75% | 1.0058/0.9802/0.9689 | 38.7056 | 2.3887/2.3447 |

### Row 41 attribution

Five processes with three renders each produced 1,758 SIGPROF samples on A. The top five functions accounted for 1,347 samples (76.62%). All five moved by +736 bytes. Their normalized instructions matched after removing instruction addresses, expressing branch destinations as symbol plus offset and masking package hashes and RIP-relative displacements. This does not establish that layout caused a timing change. The comparison leaves open effects from callers, memory placement and scheduling.

| Symbol | Ticks | Share | A | B | Instructions each |
| --- | --- | --- | --- | --- | --- |
| `folio_render.CalcProgram__run` | 784 | 44.6% | 0x1789c0 | 0x178ca0 | 1203 |
| `folio_render.pow_exp2_parts` | 169 | 9.61% | 0x17df51 | 0x17e231 | 104 |
| `folio_render.sample_mesh_triangle` | 166 | 9.44% | 0x18c0c0 | 0x18c3a0 | 797 |
| `folio_render.pow_log2_parts` | 117 | 6.66% | 0x17dc29 | 0x17df09 | 181 |
| `folio_render.calc_binary` | 111 | 6.31% | 0x178568 | 0x178848 | 309 |

## Folio rendering 0.1.5 and sparse strip 0.1.4

[Profiles, line4 probe, checksums, regression checks and all 77 rows](packages/folio/bench/reports/native-render-015.md)

A is `7e066d49` and B uses the new sparse strip renderer. Both use
Pion `d599b924` in release mode. H is Hayro O3 and V is Vello CPU
0.3.0. All batches share one lock on logical CPU 12 of a Linux Ryzen 7
PRO 8845HS. Single times are medians and triples are min/median/p95
in ms. Δ compares medians. Ratios use paired geometric means with
one-sided 95% Student t lower bounds on log ratios.

Skewed bilinear repeat uses an integer remainder for small coordinates.
Row 42 now beats Hayro with identical output. Rows 4 and 7 still trail.
Row 44 uses four fixed source columns for a rotated image. Its output
differs from Hayro. Direct checks for every row compare only A and B.
All 77 outputs match A in geometry, status and RGBA SHA-256. By median, A wins 49/54 (90.7%) exact rows and B wins 50/54 (92.6%). By the lower bound, wins change from 43/54 (79.6%) for A to 40/54 (74.1%) for B. B has a lower median on 17/23 (73.9%) different-output rows, excluded from wins.

| Row | Scene | px | Page | N | A | B | Δ | A/B | LB95 | B/A-LB95 | H | H/B | LB95 | Pixels |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 2 | `vector_paths` | 1024 | 0 | 7 | 0.5343 | 0.4878/0.6960/0.9667 | +30.3% | 0.7826 | 0.6198 | 1.0121 | 0.9962 | 1.3001 | 1.1371 | diff |
| 4 | `path_rendering_16` | 256 | 0 | 105 | 1.0675 | 0.6312/1.0290/1.3628 | -3.6% | 1.0005 | 0.9691 | 0.9682 | 0.8301 | 0.8014 | 0.7741 | exact |
| 7 | `integration_coat_of_arms` | 256 | 0 | 105 | 13.1665 | 10.8050/12.9162/23.7405 | -1.9% | 0.9606 | 0.9308 | 1.0088 | 8.5333 | 0.6466 | 0.6222 | exact |
| 39 | `pdfjs_alphatrans` | 1024 | 0 | 7 | 2.5350 | 1.7763/2.2957/2.7132 | -9.4% | 1.0996 | 0.9555 | 0.7902 | 4.2110 | 1.9079 | 1.6692 | exact |
| 41 | `pattern_shading_type6_2` | 1024 | 0 | 7 | 633.0765 | 633.9987/688.6242/990.3973 | +8.8% | 1.0302 | 0.8430 | 0.7944 | 1914.2663 | 2.5828 | 2.2021 | diff |
| 42 | `pattern_tiling_nested` | 1024 | 0 | 105 | 7.4185 | 3.9065/5.9350/6.8231 | -20.0% | 1.2405 | 1.2072 | 0.7845 | 7.3643 | 1.2403 | 1.2026 | exact |
| 44 | `corpus_0004641` | 1024 | 43 | 7 | 35.8780 | 31.6807/32.7585/48.2722 | -8.7% | 1.0070 | 0.8829 | 0.8706 | 41.9756 | 1.1691 | 1.0401 | diff |
| 67 | `image_jbig2_2` | 1024 | 3 | 7 | 16.9342 | 15.9767/16.4495/19.9143 | -2.9% | 1.0140 | 0.9279 | 0.9024 | 17.1978 | 1.0217 | 0.9949 | exact |
| 68 | `image_jbig2_2` | 1024 | 4 | 7 | 17.8370 | 14.0405/15.8283/20.7563 | -11.3% | 1.0143 | 0.9633 | 0.9362 | 15.7104 | 1.0381 | 0.9325 | exact |
| 70 | `pdfjs_freeculture` | 1024 | 0 | 7 | 37.2600 | 37.1365/37.5680/45.0390 | +0.8% | 0.9520 | 0.8901 | 0.9821 | 16.3140 | 0.4390 | 0.3935 | diff |
| 74 | `encrypted_rc4_rev2` | 1024 | 0 | 7 | 0.5643 | 0.4642/0.6843/1.1141 | +21.3% | 0.8686 | 0.7135 | 0.9456 | 2.3598 | 3.7969 | 2.9210 | exact |

Row 42 beats Hayro over 105 triplets (H/B 1.2403, LB95 1.2026).
On row 44 the 105 direct pairs drop from 59.4165 to 51.2533 ms
(−13.7%, B/A 0.8659, LB95 0.8431). On row 2 a fresh 420-pair
holdout gives B/A 0.9946, LB95 0.9668. Including the preceding 21
and 105 pairs gives 1.0104, LB95 0.9862.

**Wall-time caveat.** Rows 41 and 68 have direct B/A lower bounds
above one. Row 7 has a pooled signal (1.0150, LB95 1.0040) but its
315 independent pairs give 1.0064 with LB95 0.9965. On row 41,
the following wall times use the mean of renders 2–5 in each process.

| Row 41 batch | Pairs | A ms | B ms | B/A | LB95 |
|---|---:|---:|---:|---:|---:|
| Triplets | 7 | 633.0765 | 688.6242 | 0.9707 | 0.7944 |
| Direct screen | 21 | 478.9468 | 502.0785 | 1.0545 | 1.0163 |
| Extra 1 | 35 | 708.4110 | 719.3690 | 1.0204 | 0.9825 |
| Extra 2 | 35 | 666.2885 | 662.0225 | 1.0034 | 0.9807 |
| Extra 3 | 35 | 507.6513 | 536.7095 | 1.0484 | 1.0207 |
| Three extra blocks | 105 | 631.9808 | 628.9783 | 1.0239 | 1.0066 |
| All direct | 126 | 606.0335 | 609.5104 | 1.0289 | 1.0132 |

The extra blocks have a slightly lower combined B median (−0.5%)
despite a higher paired geometric mean. The A median varies by
200.76 ms across blocks on this shared machine. This variation
alone cannot establish the cause.

A second way to summarize the same three blocks takes the median of
all five renders per launch, including the first. The A/B block
medians are 703.808/721.222, 670.630/667.432 and 494.173/541.714 ms.
The corresponding B/A geometric means are 1.0078, 0.9949 and 1.0598.
The A median dropped 29.8% from the first to the third block.

Separate locked checks used one render per process, one warmup
pair and alternating launch order. CPU is child user plus system
time from getrusage, including startup, opening, rendering and
hashing. The complete output was checked on each invocation.

| Row | Pairs | A CPU ms | B CPU ms | CPU B/A | LB95 | A wall ms | B wall ms | Wall B/A | LB95 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 41 | 21 | 730.033 | 726.216 | 0.9907 | 0.9629 | 771.648 | 750.044 | 0.9759 | 0.9258 |
| 68 | 105 | 53.104 | 53.281 | 1.0159 | 0.9966 | 54.956 | 56.707 | 1.0244 | 0.9994 |

Neither CPU check confirms the steady-render slowdown. For each
page the top ten sampled executable functions by combined count
have identical disassembly after removing addresses and RIP-relative
displacements while preserving branch labels. Row 41 spends 1637/3648
and 994/2165 samples in `CalcProgram::run`. Row 68 spends 666 and
883 samples in the JBIG2 generic row decoder. Neither profile has
samples in the changed quarter-turn or repeating bilinear routines.
Sampling cannot rule out infrequent calls. Row 68's 126 direct
wall pairs still give 1.0347, LB95 1.0081. These whole-process checks
do not establish equivalence of steady render times.

The line4 pilot medians are 3.318 ns for a checked call and
29.646 ns for the full call including computation. The subsequent
50-block rotating probe estimates 2.893 ns for call and checks
above loop overhead, plus 26.165 ns for preparation and computation.

Each sparse process renders 400 frames. RSS is peak MB in A/B/V order.
The report includes independent A/B checks
for all ten modes. Vello still leads on cold, affine and long.
Stroke-curves differs from Vello at five pixels and is ranked only A/B.

| Mode | N | A | B | Δ | A/B | LB95 | V | V/B | LB95 | B-ns/op | RSS-MB |
|---|---|---|---|---|---|---|---|---|---|---|---|
| cold | 84 | 70.2506/97.2369/119.9586 | 75.4581/98.7605/116.8788 | +1.6% | 0.9896 | 0.9737 | 37.8058/55.3935/64.1750 | 0.5582 | 0.5470 | 3858 | 3.00/2.99/3.76 |
| affine | 84 | 81.4266/126.5005/154.3871 | 75.5428/124.1508/151.3207 | -1.9% | 1.0272 | 1.0074 | 50.7627/68.7649/81.0755 | 0.5610 | 0.5498 | 4850 | 3.13/3.13/3.78 |
| long | 84 | 113.8684/181.7840/202.0373 | 125.3959/181.1146/196.5118 | -0.4% | 0.9851 | 0.9653 | 81.3044/121.7601/140.6725 | 0.6686 | 0.6558 | 452786 | 3.52/3.51/4.10 |
| fill | 63 | 17.5022/26.5753/34.0039 | 17.0573/27.1189/34.4005 | +2.0% | 0.9988 | 0.9688 | 40.3056/61.3984/72.9792 | 2.3018 | 2.2105 | 1059 | 2.97/3.00/3.80 |
| stroke | 63 | 27.4375/36.0758/42.8009 | 27.0357/36.9881/42.5653 | +2.5% | 0.9802 | 0.9537 | 48.3194/67.4147/76.8226 | 1.8430 | 1.8001 | 1445 | 3.12/3.13/3.85 |
| clip | 35 | 39.7702/52.9136/58.4912 | 39.8975/53.5809/62.9427 | +1.3% | 0.9962 | 0.9530 | 69.7500/85.8727/97.2750 | 1.6289 | 1.5815 | 2093 | 3.12/3.12/3.78 |
| raster | 35 | 10.3397/15.0805/17.9522 | 11.2141/14.8148/16.7879 | -1.8% | 1.0312 | 0.9795 | 17.7658/25.1997/29.2142 | 1.7156 | 1.6421 | 37037 | 3.00/2.97/3.80 |
| stroke-curves | 63 | 21.8157/33.9299/39.4238 | 21.2283/32.9137/39.8853 | -3.0% | 1.0120 | 0.9857 | diff | — | — | 1286 | 3.00/3.00 |
| alias | 35 | 18.0890/27.9005/30.3163 | 20.5251/28.8852/30.9971 | +3.5% | 0.9677 | 0.9291 | 46.7882/64.4659/71.1324 | 2.2891 | 2.2127 | 1128 | 3.00/2.99/3.73 |
| blend | 35 | 49.6936/77.5956/86.1064 | 49.6283/74.6544/86.2752 | -3.8% | 1.0227 | 0.9836 | 78.2994/112.4400/121.8359 | 1.5085 | 1.4607 | 1458 | 3.18/3.24/3.84 |

## Folio rendering 0.1.4

[All 77 rows, direct checks and process timings](packages/folio/bench/reports/native-render-014.md)

On shared Linux x86-64 (Ryzen 7 PRO 8845HS), A is `e5f54e2e`, B is Folio
0.1.4, both built with Pion `ecd99e6d` in release mode. H is Hayro O3.
All timing runs hold the same advisory lock and use logical CPU 12.
Changes compare medians. Ratios are geometric means of paired times.
LB95 is the one-sided 95% Student t lower bound on the log scale,
transformed back to a ratio.

Short decimals now use integer byte operations to assemble the mantissa. The
binary64 division and sign bit are unchanged. Common move, line and cubic
operators take a shorter dispatch path. Pion reproduces all 77 baseline output
lines. The two 256 px rows below improve against the previous build and still
trail Hayro.

| Row | A ms | B ms | Change | A/B | LB95 | H ms | H/B | LB95 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 4 `path_rendering_16` | 0.8832 | 0.8472 | -4.1% | 1.0299 | 1.0151 | 0.6433 | 0.7618 | 0.7514 |
| 7 `integration_coat_of_arms` | 12.3652 | 11.8987 | -3.8% | 1.0341 | 1.0248 | 7.7294 | 0.6579 | 0.6524 |

By median time, A wins 50/54 (92.6%) exact rows and B wins 51/54 (94.4%).
H/B LB95 exceeds one on 47/54 (87.0%). B has a lower median on 18/23 (78.3%)
rows with different pixels, which are excluded from wins. Row 42 also trails Hayro
after 94 rounds (A 8.4086, B 8.2172, H 8.0420 ms). Its median fell 2.3%
against A, with A/B LB95 0.9900.

Of 46 direct 21-pair checks, only row 53 had B/A LB95 above one.
Independent 105-pair checks on all seven flagged rows did not confirm a
slowdown. Row 47 remains sensitive to pooling. B/A LB95 is 0.9933 for 336
direct pairs and 1.0003 when the 31 screening triplets are also included.

## Folio rendering and sparse strip 0.1.3

[All 77 measurements, methods and previous regression checks](packages/folio/bench/reports/native-render-013.md)

On shared Linux x86-64 (Ryzen 7 PRO 8845HS, CPU 12), paired runs compare
`bc3160e4` (A) and 0.1.3 (B), both compiled with Pion `1c9c44f7` in release mode.
H is native Hayro O3, V is Vello CPU 0.3.0. Changes compare medians. Ratios are
geometric means with one-sided Student t lower bounds on paired log ratios.
B/A LB95 above one flags a possible slowdown.

By median time, A wins 52/54 (96.3%) and B wins 52/54 (96.3%) exact rows. B has H/B LB95 > 1 on 45/54 (83.3%). Among 23 differing outputs B is faster on 18/23 (78.3%), for diagnosis only.
The two 256 px pages below still trail Hayro. Geometry and pixel digests match
between Pion builds on all 77 rows. Direct AB/BA checks of the four previously
flagged rows found no slowdown above 2% with LB95 above one in 21 pairs.

| # | Scene | Page | px | Rounds | A median | B min/median/p95 | Change | A/B | LB95 | B/A LB95 | H median | H/B | LB95 | Pixels |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| 4 | `path_rendering_16` | 0 | 256 | 63 | 1.149 | 0.713/1.131/2.037 | -1.6% | 1.090 | 1.012 | 0.852 | 0.801 | 0.704 | 0.660 | exact |
| 7 | `integration_coat_of_arms` | 0 | 256 | 63 | 14.077 | 12.330/13.649/20.006 | -3.0% | 1.040 | 1.007 | 0.931 | 8.666 | 0.630 | 0.608 | exact |

Sparse strip results cover 400 frames per process. The changing inputs and
long path have 63 samples, the others 21. The curved stroke has different
Vello pixels and is excluded from cross-engine comparison.

| Mode | A ms | B ms | Change | A/B | LB95 | V ms | V/B | LB95 | B ns/op | B RSS MB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| cold | 104.297/110.960/150.542 | 103.228/111.972/139.225 | +0.9% | 1.007 | 0.983 | 56.492/62.181/88.608 | 0.560 | 0.546 | 4373.9 | 3.00 |
| affine | 128.260/143.707/253.699 | 119.430/134.576/193.806 | -6.4% | 1.104 | 1.052 | 68.552/73.540/158.152 | 0.587 | 0.562 | 5256.9 | 4.73 |
| long | 202.332/237.812/348.380 | 181.622/217.708/365.176 | -8.5% | 1.079 | 1.042 | 121.424/134.632/199.267 | 0.625 | 0.599 | 544269.2 | 3.51 |
| fill | 32.612/35.491/43.854 | 32.538/35.258/38.287 | -0.7% | 1.033 | 0.985 | 68.761/73.442/78.390 | 2.094 | 2.045 | 1377.3 | 2.99 |
| stroke | 42.561/46.639/54.572 | 42.221/46.925/55.159 | +0.6% | 0.992 | 0.924 | 76.292/84.848/105.577 | 1.791 | 1.665 | 1833.0 | 3.13 |
| clip | 60.740/68.689/117.397 | 60.452/75.171/101.291 | +9.4% | 1.014 | 0.960 | 91.914/110.765/156.067 | 1.495 | 1.404 | 2936.4 | 3.10 |
| raster | 18.198/21.817/25.857 | 17.645/19.177/24.263 | -12.1% | 1.080 | 1.027 | 31.041/35.298/41.046 | 1.803 | 1.692 | 47941.5 | 2.92 |
| stroke-curves | 38.326/43.351/56.203 | 37.187/41.458/52.100 | -4.4% | 1.034 | 0.974 | — | — | — | 1619.4 | 3.01 |
| alias | 33.463/38.572/53.716 | 33.004/38.214/48.626 | -0.9% | 1.049 | 0.983 | 70.771/81.338/91.075 | 2.119 | 2.031 | 1492.7 | 4.83 |
| blend | 84.744/95.463/120.649 | 85.813/92.709/119.507 | -2.9% | 0.995 | 0.945 | 128.108/139.311/173.859 | 1.487 | 1.416 | 1810.7 | 3.24 |

## Folio rendering and sparse strip 0.1.2

Linux x86-64, AMD Ryzen 7 PRO 8845HS, logical CPU 7 under a shared benchmark lock.
Both native Pion builds used `1c9c44f7` in release mode. Before is `ac5b45f5`.
The machine was shared. Small differences can reflect scheduling and clock variation.
Ratios divide medians. LB95 is the one-sided 95% lower bound on the geometric
mean of paired ratios, using Student's t on log ratios as in `aa_stats.py`.

### Sparse strip controls

Run `ROUNDS_PER_SAMPLE=400 SAMPLES=21 packages/sparse_strip/bench/run_bench.sh BASELINE_WORKTREE RESULT_DIR`
under the lock and CPU affinity. The same driver runs on both Pion versions.
Each sample renders 400 frames, including setup and final RGBA hashing in process wall time.
After two warmups, `bench_compare.py` interleaves 21 samples and checks stdout SHA-256.
All Pion pairs match. Native Vello CPU 0.3.0 differs by 1 LSB at 5 of 65,536 pixels on
stroke-curves, so that row compares Pion versions only.

- Cold constructs 64 distinct cubic paths per frame, changing the starting point on every draw.
- Affine changes scale every frame for all 64 translated paths.
- Long fills one closed 4,096-point zigzag per frame, beyond the 16-command reuse limit.
- The other workloads use repeated frames. Raster renders a prepared scene.

| Workload | Before ms | Now ms | Time change | Before/now LB95 | Vello ms | Vello/now | Vello/now LB95 |
|---|---:|---:|---:|---:|---:|---:|---:|
| fill | 30.911 | 30.857 | -0.2% | 0.979 | 64.228 | 2.081× | 2.072 |
| stroke | 38.358 | 39.367 | +2.6% | 0.951 | 68.932 | 1.751× | 1.735 |
| clip | 41.693 | 39.379 | -5.6% | 1.012 | 63.597 | 1.615× | 1.576 |
| raster | 10.127 | 10.502 | +3.7% | 0.906 | 17.182 | 1.636× | 1.542 |
| stroke-curves | 25.113 | 23.594 | -6.0% | 0.946 | — | diff | — |
| alias | 21.780 | 21.757 | -0.1% | 0.949 | 50.616 | 2.326× | 2.167 |
| blend | 51.635 | 50.785 | -1.6% | 0.970 | 80.636 | 1.588× | 1.489 |
| cold | 64.907 | 62.440 | -3.8% | 1.031 | 36.075 | 0.578× | 0.572 |
| affine | 79.836 | 76.323 | -4.4% | 1.024 | 43.244 | 0.567× | 0.559 |
| long | 197.361 | 168.898 | -14.4% | 1.055 | 106.415 | 0.630× | 0.592 |

Pion trails Vello on all three new controls. Repeated short shapes benefit
from retained masks. Those timings do not predict throughput on changing geometry.

### Folio and Hayro 0.9.0

The exact set requires the same input, page, geometry, logical dimensions, RGBA SHA-256
and status. Only these rows count as wins (Hayro / Pion ≥ 1). The final column
gives faster timings among differing outputs for diagnosis only.

| Set | Exact wins before | Exact wins now | Exact LB95 > 1 | Diff faster now (diagnostic) |
|---|---:|---:|---:|---:|
| W4 | 30/34 (88.2%) | 32/34 (94.1%) | 29/34 (85.3%) | 9/12 (75.0%) |
| Expanded | 47/54 (87.0%) | 52/54 (96.3%) | 49/54 (90.7%) | 18/23 (78.3%) |

Six of the eight exact losses in the [previous study](packages/folio/bench/reports/native-render-011.md)
now reach parity by median time. This is a comparison with the historical loss list.
The before column above uses fresh measurements on this host. Row 31 is close
to parity (1.010× with LB95 0.973). The four scanned JBIG2 pages each have
LB95 above one. They use the template 0 context loop. Its packed MQ state
removes a dependent load on non-adapting pixels. Rows with white lookahead
can decode 32 white pixels together. In the 184 upstream JBIG2 cases,
183 match byte for byte (401,109 bytes) and one malformed input meets the tolerance rule.
All 77 Pion outputs match the prior build. The remaining exact losses are rows 4, 7.
On Free Culture page 0 the Pion median fell from 81.239 to 65.123 ms
(−19.8%). Hayro rendered different pixels in 33.567 ms. This row stays
outside the win count.

[All timings, paired bounds and method](packages/folio/bench/reports/native-render-012.md)

## Folio rendering and sparse strip 0.1.1

Linux x86-64, AMD Ryzen 7 PRO 8845HS, logical CPU 7 under a shared benchmark lock.
Both Pion builds used `1c9c44f7` in release mode. The prior package revision was `0ed0ffe1`.
The host was shared, so individual wall times can vary with load.

### Sparse strip on repeated frames

Run `ROUNDS_PER_SAMPLE=400 SAMPLES=21 packages/sparse_strip/bench/run_bench.sh BASELINE_WORKTREE RESULT_DIR`
under `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 7`. Two warmups precede 21 interleaved rounds.
Each 256 × 256 frame draws 64 shapes. Blend overlays a second pass of 64 half-opaque red shapes.
Alias uses a threshold of 128. Raster records the clipped scene once and renders it to a fresh buffer
400 times. The other workloads reset and record each frame. Identical paths in successive frames can
reuse coverage, so these results do not predict first-frame speed.

| Workload | Before ms | Now ms | Vello CPU 0.3 ms | Time saved | Vello / now | RGBA vs Vello |
|---|---:|---:|---:|---:|---:|---|
| fill | 134.151 | 32.062 | 66.861 | 76.1% | 2.085× | exact |
| stroke | 132.961 | 36.850 | 68.793 | 72.3% | 1.867× | exact |
| clip | 207.553 | 60.160 | 91.658 | 71.0% | 1.524× | exact |
| raster | 29.526 | 12.303 | 20.361 | 58.3% | 1.655× | exact |
| alias | 124.077 | 29.589 | 65.591 | 76.2% | 2.217× | exact |
| blend | 238.797 | 73.720 | 108.127 | 69.1% | 1.467× | exact |
| stroke-curves | 255.158 | 27.576 | 94.729† | 89.2% | — | 5 pixels, 1 LSB |

The before and after SHA-256 values match for all seven scenes. † The curved stroke differs
from native Vello on 5 of 65,536 pixels, unchanged from the baseline. Its separate 21-round
diagnostic measured 22.301 ms for Pion and 94.729 ms for Vello. It is excluded from the speed ranking.

### Folio against Hayro 0.9.0

The W4 set contains 46 page and resolution combinations. The expanded set adds CCIT4 and
all remaining renderable manifest pages at 1024 px. A password-protected input produced
the expected decryption error on both engines. All 77 output lines, including RGBA SHA-256,
matched the prior Pion build. Counts in the last two columns include known pixel differences
and serve only as timing diagnostics.

| Set | Exact wins before | Exact wins now | All timings before | All timings now |
|---|---:|---:|---:|---:|
| W4 | 27/34 (79.4%) | 30/34 (88.2%) | 35/46 (76.1%) | 39/46 (84.8%) |
| Expanded | 43/54 (79.6%) | 46/54 (85.2%) | 60/77 (77.9%) | 64/77 (83.1%) |

[All scenarios, hashes policy, sampling and remaining gaps](packages/folio/bench/reports/native-render-011.md)

## Folio Send Benchmarks

Native release builds on an AMD Ryzen 7 PRO 8845HS (Linux x86_64), with each
comparison pinned to one logical CPU. The Pion revision was
`974cc451558060e28affaa6d83adeececbb50a2f` and the before revision was
`06c155285f75905e2cbe36a70e3b88e9554b23b2`. Each workload used two warmup
rounds and interleaved measured rounds in `scripts/bench_compare.py`. Every
compared stdout matched by SHA-256.

### Sparse Strip

Run `ROUNDS_PER_SAMPLE=400 SAMPLES=21 packages/sparse_strip/bench/run_bench.sh BASELINE_WORKTREE RESULT_DIR`
with `PIONC` set to the pinned compiler. Each drawing round records and
rasterizes 64 shapes into a 256 × 256 RGBA8 buffer. The raster workload records
a clipped scene once, then rasterizes it 400 times per sample. Vello CPU 0.3.0
uses its single-threaded 8-bit pipeline. The drawing throughput denominator is
one shape, with one rasterization as the denominator for the raster workload.

| Workload | Build | Min / median / p95 (ms) | Median ns/op | Peak RSS (KB) | Speed vs before |
| --- | --- | ---: | ---: | ---: | ---: |
| Fill | Before | 75.00/77.46/81.09 | 3,026 | 3,199 | 1.000×  |
| Fill | After | 73.91/76.15/79.45 | 2,975 | 3,195 | 1.017× -1.68% time |
| Fill | Vello | 36.30/37.95/39.99 | 1,482 | 3,781 | 2.041× (reference) |
| Stroke lines | Before | 75.02/76.96/85.19 | 3,006 | 4,907 | 1.000×  |
| Stroke lines | After | 74.39/76.78/87.17 | 2,999 | 4,997 | 1.002× -0.24% time |
| Stroke lines | Vello | 38.91/40.94/45.40 | 1,599 | 3,895 | 1.880× (reference) |
| Clip and fill | Before | 108.29/112.50/123.45 | 4,395 | 4,948 | 1.000×  |
| Clip and fill | After | 106.55/109.78/136.28 | 4,288 | 3,191 | 1.025× -2.42% time |
| Clip and fill | Vello | 50.17/51.90/65.09 | 2,027 | 3,838 | 2.168× (reference) |
| Raster | Before | 21.62/22.41/31.08 | 56,024 | 5,001 | 1.000×  |
| Raster | After | 21.63/22.49/26.44 | 56,232 | 3,219 | 0.996× +0.37% time |
| Raster | Vello | 12.57/12.95/17.37 | 32,371 | 3,756 | 1.731× (reference) |
| Stroke curves | Before | 164.59/168.53/178.05 | 6,583 | 5,091 | 1.000×  |
| Stroke curves | After | 164.85/169.20/174.64 | 6,610 | 3,207 | 0.996× +0.40% time |

The curved stroke has identical pixels and stdout before and after the Send
fix. On that same scene the existing Pion port differs from Vello Native in
**5 of 65,536 pixels**, each by **1 LSB** at most. The driver reports the raw
RGBA difference for this scene. The other four scenes match all three
implementations byte for byte.

### PDF rendering and text

Twenty paired rounds. The render workload used `packages/folio/cli` at 1,024 px
with 90 passes per sample over the checked-in `vector_paths.pdf` and
`text_standard14.pdf` self-made fixtures. The text workload used
`packages/folio_text/bench/gate/native` for 3,500 passes of opening a document,
extracting each page and querying a 4 × 4 selection grid over
`text_standard14.pdf` and `cjk_unijis_utf16_h.pdf`.

| Workload | Build | Min / median / p95 (ms) | Median ns/op | Peak RSS (KB) | Speed vs before |
| --- | --- | ---: | ---: | ---: | ---: |
| Render vector paths | Before | 51.93/54.65/60.90 | 607,272 | 9,630 | 1.000×  |
| Render vector paths | After | 51.88/54.54/65.72 | 605,948 | 9,650 | 1.002× -0.22% time |
| Render standard-font text | Before | 235.01/246.27/272.71 | 2,736,351 | 9,228 | 1.000×  |
| Render standard-font text | After | 237.16/244.35/269.32 | 2,714,997 | 9,249 | 1.008× -0.78% time |
| Extract and select Helvetica text | Before | 291.91/301.68/346.87 | 86,195 | 2,908 | 1.000×  |
| Extract and select Helvetica text | After | 296.55/307.99/338.89 | 87,998 | 2,753 | 0.980× +2.09% time |
| Extract and select CJK text | Before | 66.38/70.82/72.80 | 20,234 | 2,793 | 1.000×  |
| Extract and select CJK text | After | 68.53/70.62/74.56 | 20,178 | 4,714 | 1.003× -0.28% time |

The first Helvetica run had a 4.3% higher after median. The implementation now
reuses one caller-owned empty resource dictionary for all missing resource
entries. In the repeated measurement the after median was 2.1% higher, while
paired log ratios averaged +0.02% (approximate 95% interval −1.97% to +2.05%).
All nine paired intervals span zero. The raster interval has the largest
uncertainty, with an upper estimate of +5.04%.

| Workload | Paired time change (approx. 95% interval) |
| --- | ---: |
| Fill | -2.22% [-4.88%, +0.51%] |
| Stroke lines | -0.10% [-2.63%, +2.49%] |
| Clip and fill | +0.25% [-2.41%, +2.99%] |
| Raster | -2.04% [-8.65%, +5.04%] |
| Stroke curves | -0.06% [-1.68%, +1.58%] |
| Render vector paths | -0.24% [-2.35%, +1.93%] |
| Render standard-font text | -1.23% [-3.09%, +0.67%] |
| Extract and select Helvetica text | +0.02% [-1.97%, +2.05%] |
| Extract and select CJK text | +1.03% [-0.76%, +2.84%] |

| Workload | Verified stdout SHA-256 |
| --- | --- |
| Fill | `7778fa9fa3785fa90dbb19685442e06f12ff7bdcabdf00a1ecc4e850cb548c3c` |
| Stroke lines | `86bbfa6ee36d01e03346876c7c09e751d0bee8407a27cf596d04f81370aa4edb` |
| Clip and fill | `0e8e822a104944457470ede4f62427a65a7f870f4535d1ae1039c38c6d130910` |
| Raster | `0e8e822a104944457470ede4f62427a65a7f870f4535d1ae1039c38c6d130910` |
| Stroke curves | `dcb965469a1ee447fe5c93bb3112512d3ba27a795aa82b0d9dbd5fdec2e88669` |
| Render vector paths | `0b03e7cb6e8d04ad449f2d8a2f4602efc0672d8aed69fe4f91caaac13b35679b` |
| Render standard-font text | `d563d9692fad7ab4088fd25413a06e9ca92a92f55d8e06ff4177680d2951c758` |
| Extract and select Helvetica text | `c6275cfd3cc407507c86a6b415f2aa9f4bf668b8106a6c4dde739f5ef096796b` |
| Extract and select CJK text | `bcbdc31b9d592d48303e776ab05c29dba6083846ff73870f07e1aa514104f9c6` |

### Embedded CMaps and standard fonts

Release-build probes compare the loader to a minimal `World` program. Native
sizes are ELF `.rodata`, and Wasm32 sizes are raw module sizes with wasm-opt
disabled. First lookup uses a fresh bundle or font provider. Warm lookup is
the median of nine processes, each making 200,000 calls against one provider
and summing the returned byte lengths.

| Package and lookup | First lookup | Warm lookup | Native .rodata increase | Wasm32 increase |
| --- | ---: | ---: | ---: | ---: |
| `folio_cmaps` / UniGB-UCS2-H, 33,216 bytes | 4.602 ms | 512.6 ns/op | 487.328 KB | 594.673 KB |
| `folio_std14` / Helvetica, 15,025 bytes | 0.020 ms | 9.4 ns/op | 355.744 KB | 369.529 KB |

The loader smoke checks verify matching hashes across Native and Wasm32 in dev
and release builds. The asset generator checks one Hayro CMap archive and all
14 Foxit fonts against their pinned upstream SHA-256 digests.

## docx

Native release build on Linux x86-64 (Ryzen 7 PRO 8845HS), with Pion `974cc451558060e28affaa6d83adeececbb50a2f` (`packages/docx` `v0.1.0`) against Rust `docx-rs 0.4.22` (`--release`, thin LTO, `codegen-units = 1`). Interleaved `--warmup 1 --rounds 5` via `sh packages/docx/bench/run_bench.sh` (`scripts/bench_compare.py`). Corpus: synthetic deterministic 80-section DOCX with 40 tables, styles, numbering, hyperlinks, CJK text, and placeholder PNG bytes (`6,637 B` compressed × 20 iterations = `132,740 B`); the cross-implementation stdout SHA-256 validates top-level block/paragraph/table counts, extracted plain-text byte length, and FNV-1a 64-bit plain-text digest.

_SHA-256 verified identical across all implementations and rounds: `5a86f0559cf03793b5c8d8909c69bc0f87142c5c7a50c2814804b22eb0472de6`._

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_docx_rs`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `rust_docx_rs` (`0.4.22`) | 56.571 | 54.372 | 83.916 | 2.35 | 8.39 MiB | 1.00x (baseline) |
| `pion` (`packages/docx`) | 31.593 | 30.006 | 39.485 | 4.20 | 4.09 MiB | **1.79x** |

## ogg

**Write retest at `ac5b45f5`.** On Linux x86-64 (Ryzen 7 PRO 8845HS), Pion `1c9c44f7` and Rust 1.100.1 (`ogg` 0.9.2), both release, ran the same 20,000-packet workload via `scripts/bench_compare.py` under `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 2`. One warmup and 41 alternating pairs matched the write SHA-256 below on every run. Median/min/p95 were 61.355/59.085/73.385 ms for Pion and 78.469/77.124/83.826 ms for Rust (3067.74/3923.46 ns per packet, peak RSS 15.64/8.83 MiB). Rust/Pion was 1.279× by medians and 1.252× by paired geometric mean, with a one-sided 95% Student t lower bound of 1.234× computed in log space. The original five-round results follow.

Native release builds on Linux x86-64, with Pion `974cc451558060e28affaa6d83adeececbb50a2f`
against Rust `ogg` `0.9.2` (`opt-level = 3`, `lto = "thin"`). Run via
`sh packages/ogg/bench/run_bench.sh` (`scripts/bench_compare.py`, 1 warmup, 5 strictly
interleaved rounds). Before timing, the harness verifies bidirectional wire interoperability
(Rust-written 3.8 MB 2-stream Ogg decoded by Pion and Pion-written Ogg decoded by Rust produce
identical per-stream packet counts, byte totals, and FNV-1a hashes). Timing values are
median / minimum / p95 in ms; rate and peak RSS pairs are Rust / Pion; ratio is Rust median
divided by Pion median.

| Workload | Rust ms | Pion ms | Rate (ns/op) | Peak RSS (MiB) | Ratio | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| write (2000 pkts, ~2.7 MB x10 = 27 MB) | 90.549 / 88.761 / 106.881 | 88.600 / 79.980 / 126.583 | 4527.43 / 4430.00 | 7.54 / 13.61 | 1.02x | `f55f76bd72d43e62365249c18356dba315b58c9c66f46e89d7db26e0dcee5ed3` |
| read (2000 pkts, 2 streams, 3.8 MB x10 = 38 MB) | 136.407 / 132.174 / 151.292 | 94.786 / 90.493 / 110.351 | 6820.33 / 4739.30 | 5.89 / 9.96 | 1.44x | `9e1010a6c371fea1ac0884f7f3a07bcc527bd9806f1536f043128094d5b8aaf6` |
| roundtrip (2000 pkts, 2 streams, 3.8 MB x5 = 19 MB) | 117.983 / 115.285 / 159.600 | 107.044 / 95.713 / 171.311 | 11798.29 / 10704.37 | 9.75 / 15.58 | 1.10x | `b58374f7e448c6e647a9cd34fb61c2e1dba3e13fde36516f3c3b56073cbc0319` |

## BMP, ICO and image_resize

Versions 0.1.1, Pion `4dead7c2` with its SIMD runtime, Rust `image` 0.25.10
with rustc 1.100.0, both release builds on Debian 13 x86-64 (Ryzen 7 PRO
8845HS). All ten **native** comparisons passed strict raw stdout SHA-256
verification on one warmup and 21 alternating rounds. To reproduce, run
`flock ~/.cache/shelf/.bench-cpu.lock taskset -c 3 python3 scripts/bench_images.py /path/to/results --rounds 21`.
The one-minute load average was 12.50 before sampling and 12.40 afterwards.
Each codec process handles 2,400 copies of an image-rs fixture or its decoded
RGB(A) input. Each resize process applies the same straight RGBA filter 800
times from 127×64 to 61×33. Throughput counts input bytes. Times are median /
minimum / p95. The ratio divides Rust median time by Pion median time.

| Operation | Pion ms | Rust ms | Pion / Rust MB/s | Pion / Rust peak RSS (MiB) | Ratio | SHA-256 prefix |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| BMP 24-bit decode | 29.86 / 28.76 / 31.09 | 73.91 / 72.08 / 77.46 | 1979.81 / 799.80 | 3.42 / 2.81 | 2.48× | `ac4dbaf6110c3f2c` |
| BMP RLE8 decode | 35.98 / 35.50 / 37.01 | 61.01 / 60.17 / 62.69 | 586.15 / 345.68 | 3.55 / 2.72 | 1.70× | `9f33d52c158d2859` |
| BMP 24-bit encode | 16.69 / 16.27 / 17.26 | 29.88 / 29.24 / 30.48 | 3506.51 / 1958.33 | 1.73 / 2.73 | 1.79× | `9f5923e7ac1e852c` |
| BMP 32-bit encode | 17.17 / 16.70 / 18.01 | 22.43 / 22.10 / 24.02 | 4543.87 / 3479.31 | 1.74 / 2.79 | 1.31× | `a41159e1400cca3b` |
| ICO DIB decode | 9.68 / 9.51 / 10.37 | 12.47 / 12.30 / 13.64 | 808.57 / 627.61 | 1.82 / 2.73 | 1.29× | `1c36e9d46fe44582` |
| ICO PNG decode | 66.17 / 65.25 / 68.22 | 21.96 / 21.58 / 24.42 | 23.87 / 71.90 | 1.82 / 2.80 | 0.33× | `1c36e9d46fe44582` |
| Nearest | 7.36 / 7.07 / 8.23 | 44.19 / 42.92 / 45.10 | 3531.90 / 588.64 | 2.03 / 2.86 | 6.00× | `b267af19cade1731` |
| Triangle | 49.25 / 48.80 / 49.82 | 66.43 / 64.86 / 67.53 | 528.07 / 391.55 | 2.03 / 2.86 | 1.35× | `d1ba5a566aba6282` |
| Lanczos3 | 54.42 / 53.12 / 81.51 | 68.55 / 67.31 / 76.70 | 477.94 / 379.42 | 4.04 / 2.93 | 1.26× | `6edfb519e5b71897` |
| Catmull–Rom | 40.62 / 39.72 / 44.53 | 51.67 / 50.63 / 70.69 | 640.26 / 503.34 | 2.03 / 2.93 | 1.27× | `1306ca4f40c58736` |

**Pion version comparison.** A separate run alternated the same release
drivers against `07ae3ea0` and 0.1.1 for nine measured rounds on the same
locked CPU. Medians include process startup. Negative changes mean less time.
Each version produced stable output. The three nonzero channel counts below
are corrections of 1 LSB each in the old Float/Double coordinate calculation.
Only the new outputs passed all ten strict comparisons with Rust.

| Operation | 0.1.0 ms | 0.1.1 ms | Time change | Changed bytes |
| --- | ---: | ---: | ---: | ---: |
| BMP 24-bit decode | 52.56 | 23.73 | -54.8% | 0 |
| BMP RLE8 decode | 141.92 | 32.08 | -77.4% | 0 |
| BMP 24-bit encode | 35.11 | 8.28 | -76.4% | 0 |
| BMP 32-bit encode | 46.40 | 8.96 | -80.7% | 0 |
| ICO DIB decode | 10.13 | 5.18 | -48.9% | 0 |
| ICO PNG decode | 42.85 | 44.17 | +3.1% | 0 |
| Nearest | 7.78 | 5.03 | -35.4% | 0 |
| Triangle | 57.24 | 30.28 | -47.1% | 11 |
| Lanczos3 | 137.57 | 57.59 | -58.1% | 8 |
| Catmull–Rom | 90.56 | 38.44 | -57.5% | 9 |

**Original ICO PNG diagnostic.** In an additional 31-round alternating diagnostic,
2,400 complete decodes took 43.80 ms (0.1.0 took 41.05 ms and Rust took
15.84 ms). Decoding the extracted 636-byte PNG directly with the same limits
took 46.18 ms. Inflating just its IDAT stream to 4,128 bytes took 28.50 ms.
Reading the directory and slicing the payload took 1.03 ms. These are
independent process medians and cannot be added. The best-frame path saves
one directory array per call (93,612 → 91,212 managed allocations per batch)
without a demonstrated end-to-end speedup. A dedicated 31-round SHA-checked
old/new rerun gave 41.85 → 41.68 ms (−0.4%). Inflation alone exceeds Rust's
whole-frame time. Neither PNG nor flate was changed.

**Pixel checks.** A separate 54-shape corpus contains 1,276,988 channel values
per filter per target. It uses the pixel pattern in `resize_test.pion`, the
four reference shapes there, 127×64 → 61×33, 1×1 → 11×34, and 48 tuples of
four consecutive `randint(1, 155)` draws from Python `random.Random(78245)`.
All five straight filters matched Rust byte for byte on Native. On Wasm32,
Nearest, Triangle and Catmull–Rom matched all 54 shapes. Lanczos3 and Gaussian
each differed in one channel by 1 LSB. These checks are independent of the
strict benchmark. The default alpha-aware path keeps Double coordinates.

### PNG 0.1.3 and flate 0.1.8

The unchanged ICO 0.1.1 driver reached parity with Rust on PNG frames.
The old 0.33× row above used a different compiler. On this run, using
Pion `1c9c44f7` for both builds, the ratio moved from 0.367× to 1.005×.
The 0.5% lead is within run-to-run noise. Each process decoded
`png-32bpp-alpha.ico` 2,400 times and wrote the final 4,096 RGBA bytes
(SHA-256 `1c36e9d46fe44582f94be4db7d79d58ea259b0b2a59c7f3328974d0222bfaa97`).
The IDAT diagnostic calls `zlib_decompress_sized` with both size arguments
set to 4,128, using the 579-byte IDAT payload from the same file.

Linux x86-64, Ryzen 7 PRO 8845HS, native release builds, CPU 9 under
`flock ~/.cache/shelf/.bench-cpu.lock`. One warmup per implementation,
then rotating execution order via `scripts/bench_compare.py` with identical
stdout SHA-256 required every round. Baseline `a711952a` used flate 0.1.7
and png 0.1.2. References were Rust 1.100.0 (`image 0.25.10`,
`flate2 1.1.11` with the Rust backend) and Go 1.24.4. All times include
process startup on a shared host. Compare within each row.

PNG uses the 512×512 fixtures from `packages/png/bench`, with FNV-64 of
the final RGBA buffer including a verification decode for encoding.
The gzip mixed, compression and checksum rows use `packages/flate/bench`
(2 MiB per iteration). Compression includes one verification decode and
CRC. The six additional gzip streams use `packages/flate/audit/gen_corpora.py`
and the audit drivers, which print output length and CRC. Throughput counts
ICO input bytes, RGBA bytes for PNG and uncompressed bytes otherwise.

| Workload | Rounds | Old ms | New ms | Time change | Rust ms | Go ms | Ref / new |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| ICO PNG ×2400 | 61 | 76.62 | 27.96 | -63.5% | 28.09 | — | 1.005× |
| IDAT ×2400 | 31 | 51.89 | 25.60 | -50.7% | — | — | — |
| PNG RGBA8 ×50 | 7 | 186.48 | 56.18 | -69.9% | — | 183.83 | 3.272× |
| PNG palette ×50 | 7 | 165.47 | 48.33 | -70.8% | — | 199.93 | 4.137× |
| PNG RGBA16 ×30 | 7 | 475.56 | 418.92 | -11.9% | — | 775.40 | 1.851× |
| PNG Adam7 ×30 | 7 | 512.40 | 259.88 | -49.3% | — | 594.26 | 2.287× |
| PNG gray ×50 | 7 | 213.21 | 74.35 | -65.1% | — | 201.12 | 2.705× |
| PNG encode ×10 | 7 | 294.38 | 166.95 | -43.3% | — | 292.89 | 1.754× |
| gzip mixed ×10 | 21 | 55.35 | 39.78 | -28.1% | 30.73 | 150.38 | 0.772× |
| gzip L1 ×6 | 21 | 38.28 | 33.41 | -12.7% | 26.45 | 55.43 | 0.792× |
| gzip L6 ×4 | 21 | 47.23 | 45.26 | -4.2% | 61.50 | 93.20 | 1.359× |
| CRC + Adler ×32 | 21 | 109.46 | 68.51 | -37.4% | 33.42 | 39.24 | 0.488× |
| gzip entropy ×8 | 21 | 63.64 | 48.51 | -23.8% | 32.97 | 148.91 | 0.680× |
| gzip html ×8 | 7 | 145.77 | 97.01 | -33.5% | 90.71 | 247.46 | 0.935× |
| gzip json ×8 | 21 | 173.28 | 107.81 | -37.8% | 108.32 | 295.96 | 1.005× |
| gzip source ×8 | 21 | 150.26 | 91.59 | -39.0% | 95.16 | 243.34 | 1.039× |
| gzip text ×8 | 7 | 99.38 | 70.58 | -29.0% | 85.10 | 210.31 | 1.206× |
| gzip big16 ×2 | 7 | 174.43 | 127.55 | -26.9% | 110.67 | 279.37 | 0.868× |

The reference column uses Rust when available, otherwise Go. The gzip
level 1 and 6 outputs stayed byte-identical to the baseline (102,743 and
77,754 bytes). PNG output stayed at 19,963 bytes, 29.1% larger than Go's
15,463 bytes. The checksum pair and gzip level 1 still trail Rust.

<details>
<summary>Median / minimum / p95 in ms, throughput and peak RSS for each implementation</summary>

| Workload | Implementation | ms | MB/s | RSS (MiB) | SHA-256 prefix |
| --- | --- | ---: | ---: | ---: | --- |
| ICO PNG ×2400 | base | 76.62 / 57.31 / 154.11 | 20.61 | 1.83 | `1c36e9d46fe44582` |
| ICO PNG ×2400 | pion | 27.96 / 18.99 / 54.06 | 56.49 | 1.84 | `1c36e9d46fe44582` |
| ICO PNG ×2400 | rust | 28.09 / 19.96 / 83.86 | 56.21 | 2.81 | `1c36e9d46fe44582` |
| IDAT ×2400 | base | 51.89 / 36.67 / 84.71 | 190.93 | 1.74 | `8f27495c31ceda39` |
| IDAT ×2400 | pion | 25.60 / 16.80 / 48.69 | 386.94 | 1.73 | `8f27495c31ceda39` |
| PNG RGBA8 ×50 | base | 186.48 / 181.62 / 203.41 | 281.15 | 4.73 | `8666524c93553050` |
| PNG RGBA8 ×50 | pion | 56.18 / 52.94 / 67.66 | 933.19 | 4.84 | `8666524c93553050` |
| PNG RGBA8 ×50 | go | 183.83 / 177.76 / 241.95 | 285.21 | 22.32 | `8666524c93553050` |
| PNG palette ×50 | base | 165.47 / 103.42 / 300.25 | 316.85 | 4.14 | `4d3c45976880ef2d` |
| PNG palette ×50 | pion | 48.33 / 47.55 / 138.93 | 1084.89 | 4.09 | `4d3c45976880ef2d` |
| PNG palette ×50 | go | 199.93 / 133.45 / 417.71 | 262.24 | 17.96 | `4d3c45976880ef2d` |
| PNG RGBA16 ×30 | base | 475.56 / 409.68 / 679.04 | 66.15 | 5.19 | `800c70899c312e2d` |
| PNG RGBA16 ×30 | pion | 418.92 / 206.01 / 460.32 | 75.09 | 5.23 | `800c70899c312e2d` |
| PNG RGBA16 ×30 | go | 775.40 / 487.06 / 975.50 | 40.57 | 28.18 | `800c70899c312e2d` |
| PNG Adam7 ×30 | base | 512.40 / 382.56 / 573.79 | 61.39 | 5.81 | `8666524c93553050` |
| PNG Adam7 ×30 | pion | 259.88 / 233.87 / 336.34 | 121.04 | 5.32 | `8666524c93553050` |
| PNG Adam7 ×30 | go | 594.26 / 518.66 / 851.01 | 52.94 | 16.09 | `8666524c93553050` |
| PNG gray ×50 | base | 213.21 / 102.24 / 275.01 | 245.91 | 3.97 | `4443c1ab08587854` |
| PNG gray ×50 | pion | 74.35 / 58.54 / 170.31 | 705.18 | 3.98 | `4443c1ab08587854` |
| PNG gray ×50 | go | 201.12 / 179.89 / 330.12 | 260.68 | 23.98 | `4443c1ab08587854` |
| PNG encode ×10 | base | 294.38 / 248.15 / 832.17 | 35.62 | 5.71 | `e1c837289c3a0ec5` |
| PNG encode ×10 | pion | 166.95 / 120.55 / 340.92 | 62.81 | 5.71 | `e1c837289c3a0ec5` |
| PNG encode ×10 | go | 292.89 / 223.02 / 553.77 | 35.80 | 8.40 | `e1c837289c3a0ec5` |
| gzip mixed ×10 | base | 55.35 / 45.04 / 85.94 | 378.88 | 5.82 | `6c4fcdae9eaa30bc` |
| gzip mixed ×10 | pion | 39.78 / 28.20 / 64.11 | 527.16 | 5.81 | `6c4fcdae9eaa30bc` |
| gzip mixed ×10 | go | 150.38 / 123.56 / 187.59 | 139.45 | 48.00 | `6c4fcdae9eaa30bc` |
| gzip mixed ×10 | rust | 30.73 / 25.15 / 49.20 | 682.48 | 6.41 | `6c4fcdae9eaa30bc` |
| gzip L1 ×6 | base | 38.28 / 32.73 / 51.65 | 328.71 | 6.82 | `943acce11c58562b` |
| gzip L1 ×6 | pion | 33.41 / 26.62 / 49.05 | 376.65 | 6.82 | `943acce11c58562b` |
| gzip L1 ×6 | go | 55.43 / 42.39 / 68.20 | 227.02 | 20.14 | `943acce11c58562b` |
| gzip L1 ×6 | rust | 26.45 / 22.38 / 44.41 | 475.68 | 6.96 | `943acce11c58562b` |
| gzip L6 ×4 | base | 47.23 / 43.45 / 79.17 | 177.60 | 7.03 | `850250c463598a4e` |
| gzip L6 ×4 | pion | 45.26 / 38.96 / 62.27 | 185.35 | 6.98 | `850250c463598a4e` |
| gzip L6 ×4 | go | 93.20 / 79.36 / 110.56 | 90.00 | 12.59 | `850250c463598a4e` |
| gzip L6 ×4 | rust | 61.50 / 50.84 / 99.58 | 136.39 | 6.98 | `850250c463598a4e` |
| CRC + Adler ×32 | base | 109.46 / 81.53 / 146.77 | 613.07 | 3.69 | `4b367f57c0b62d30` |
| CRC + Adler ×32 | pion | 68.51 / 51.93 / 105.63 | 979.54 | 3.69 | `4b367f57c0b62d30` |
| CRC + Adler ×32 | go | 39.24 / 29.94 / 79.94 | 1710.38 | 4.02 | `4b367f57c0b62d30` |
| CRC + Adler ×32 | rust | 33.42 / 26.02 / 54.90 | 2007.87 | 4.20 | `4b367f57c0b62d30` |
| gzip entropy ×8 | base | 63.64 / 53.52 / 104.32 | 527.26 | 18.70 | `e6b18684877bbbcd` |
| gzip entropy ×8 | pion | 48.51 / 43.02 / 58.07 | 691.70 | 13.69 | `e6b18684877bbbcd` |
| gzip entropy ×8 | go | 148.91 / 112.74 / 187.03 | 225.34 | 74.51 | `e6b18684877bbbcd` |
| gzip entropy ×8 | rust | 32.97 / 28.52 / 63.77 | 1017.86 | 14.48 | `e6b18684877bbbcd` |
| gzip html ×8 | base | 145.77 / 125.39 / 200.61 | 230.19 | 10.57 | `8ef9b90ade544cf4` |
| gzip html ×8 | pion | 97.01 / 73.80 / 147.65 | 345.90 | 10.57 | `8ef9b90ade544cf4` |
| gzip html ×8 | go | 247.46 / 224.40 / 285.34 | 135.59 | 37.86 | `8ef9b90ade544cf4` |
| gzip html ×8 | rust | 90.71 / 80.69 / 138.55 | 369.91 | 11.71 | `8ef9b90ade544cf4` |
| gzip json ×8 | base | 173.28 / 148.38 / 200.18 | 193.64 | 10.99 | `331e5031705d9ff5` |
| gzip json ×8 | pion | 107.81 / 94.08 / 135.15 | 311.25 | 10.94 | `331e5031705d9ff5` |
| gzip json ×8 | go | 295.96 / 261.87 / 353.70 | 113.37 | 36.11 | `331e5031705d9ff5` |
| gzip json ×8 | rust | 108.32 / 92.49 / 136.64 | 309.77 | 11.84 | `331e5031705d9ff5` |
| gzip source ×8 | base | 150.26 / 120.30 / 172.60 | 223.30 | 10.79 | `0a01a92305253675` |
| gzip source ×8 | pion | 91.59 / 74.58 / 112.71 | 366.35 | 10.82 | `0a01a92305253675` |
| gzip source ×8 | go | 243.34 / 196.52 / 293.79 | 137.89 | 44.64 | `0a01a92305253675` |
| gzip source ×8 | rust | 95.16 / 79.84 / 124.92 | 352.60 | 14.87 | `0a01a92305253675` |
| gzip text ×8 | base | 99.38 / 89.34 / 119.10 | 151.03 | 6.32 | `db0e69fd7d9670dc` |
| gzip text ×8 | pion | 70.58 / 64.71 / 81.24 | 212.65 | 6.35 | `db0e69fd7d9670dc` |
| gzip text ×8 | go | 210.31 / 173.20 / 282.23 | 71.37 | 27.59 | `db0e69fd7d9670dc` |
| gzip text ×8 | rust | 85.10 / 80.00 / 89.23 | 176.38 | 7.05 | `db0e69fd7d9670dc` |
| gzip big16 ×2 | base | 174.43 / 154.15 / 320.22 | 192.36 | 39.07 | `62336fe915607e76` |
| gzip big16 ×2 | pion | 127.55 / 107.28 / 131.83 | 263.07 | 39.06 | `62336fe915607e76` |
| gzip big16 ×2 | go | 279.37 / 247.37 / 336.31 | 120.11 | 97.77 | `62336fe915607e76` |
| gzip big16 ×2 | rust | 110.67 / 104.99 / 166.16 | 303.20 | 40.16 | `62336fe915607e76` |

</details>

### `texmath_outline`

Measured on Linux x86_64 with `pionc` (`974cc451`) and `rustc 1.100.0` (`--release`, LTO) via `scripts/bench_compare.py` (`--warmup 1 --rounds 5`, strictly interleaved, mandatory byte-for-byte full canonical SVG stdout SHA-256 match):

| Workload | Rust `ttf-parser 0.25.1` ms (med/min/p95) | Pion `texmath_outline` ms (med/min/p95) | Rate (ns/op, Rust / Pion) | Peak RSS (MiB, Rust / Pion) | Ratio | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| 10 math layouts × 500 → SVG (5,000 renders) | 51.385 / 36.226 / 59.356 | 41.563 / 39.818 / 47.898 | 10,276.95 / 8,312.61 | 2.19 / 2.12 | **1.24x** | `f962baa145ad3d55bda25d5e11e337a3ae8df9c13b3c07b47ad9c3dac84b2449` |
| End-to-end Pion `tex_to_svg` (10 formulas × 500) | — | 97.093 / 80.999 / 103.805 | — / 19,418.66 | — / 2.11 | — | `f244d43f89822768658ce39cd176119f30601485799bb299e07dbde96dc68a24` |

### `katex_fonts`

Linux x86-64 with Pion `d73fd5ed`, GCC 14.2.0 and Binaryen `wasm-opt` 123.
The release programs sum the byte lengths returned by their direct getters.
The probe checks all 20 original TTFs for exact presence or absence in ELF
`.rodata` and in initialized Wasm linear memory.

| Getters called | TTF bytes | Stripped ELF bytes | ELF `.rodata` bytes | `.rodata` Δ vs control | Wasm32 bytes | Wasm32 Δ vs control |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| None (control) | 0 | 18,840 | 960 | 0 | 5,005 | 0 |
| Main Regular | 68,880 | 88,536 | 69,856 | +68,896 | 75,687 | +70,682 |
| 13 `texmath` core faces | 428,700 | 453,752 | 429,728 | +428,768 | 435,659 | +430,654 |
| All 20 faces | 643,384 | 671,224 | 644,448 | +643,488 | 650,581 | +645,576 |

Calling one getter removes the other 19 fonts. Compared with the all-face
build, `.rodata` falls by 574,592 bytes (89.2%) and Wasm32 falls by
574,894 bytes (88.4%).

The Native release lookup microbenchmark runs one warmup and five measured
rounds of 2,100,000 lookups. Each cycle traverses the 20 exact names and one
miss, accumulating the returned font lengths plus one per miss. The checksum
was `64338500000` in every round.

| Workload | Min (ms) | Median (ms) | P95 (ms, nearest rank) | Median ns/lookup |
| --- | ---: | ---: | ---: | ---: |
| `face_by_name`, 20 hits + 1 miss | 37.146 | 37.795 | 38.037 | 18.00 |

Reproduce with [the size probe](packages/katex_fonts/tools/measure_sizes.py).
For lookup timings, build `packages/katex_fonts/bench` with
`pionc build --release` and run the executable.

## QUIC v0.3.14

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


## iroh_endpoint v0.3.7

A is `22414992` and B combines quic 0.3.14 with iroh_endpoint 0.3.7.
Both used Pion `4dead7c2` in release mode on one 12-vCPU Linux x86-64
Xeon. The driver used `scripts/bench_compare.py` with one warmup and
nine rounds, alternating A/B and B/A before the reference in each round.
All stdout SHA-256 hashes matched. The tables give hash prefixes.
Rust uses noq-proto 1.7.0, fat LTO and one codegen unit.
Each transfer starts on a relay, moves to UDP and sends the named MiB
in each direction plus 20,000 datagrams of 1000 bytes. Rust models
migration with an address change on one path. Pion enables multipath
except in the single-path rows. Compatibility runs substitute
`poll_output` and borrowed `handle_udp` for `drain_outputs` and
`ingest_udp_owned` with a receive batch flush.

Times are median / minimum / p95 in ms. Δ compares B with A.
Ref/B divides median times. Rates are MB/s except for handshakes
and varints (ns/op). Peak RSS is in MB.

| Workload | A ms | B ms | Δ ms (%) | Ref ms | Ref/B | Rate A/B/Ref | RSS A/B/Ref | SHA-256 |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| endpoint_64m | 428.285 / 423.656 / 433.120 | 412.091 / 406.683 / 429.616 | -16.195 (-3.78%) | 395.889 / 391.297 / 405.010 | 0.96068× | 360.08 / 374.23 / 389.55 | 6.18 / 6.07 / 16.36 | `e93724d73284` |
| endpoint_64m_compat | 614.617 / 611.046 / 620.542 | 603.978 / 600.730 / 609.576 | -10.639 (-1.73%) | 396.423 / 391.303 / 410.709 | 0.65635× | 250.92 / 255.34 / 389.02 | 5.73 / 5.73 / 16.71 | `e93724d73284` |
| endpoint_single_32m | 224.180 / 220.592 / 229.418 | 221.333 / 218.743 / 226.472 | -2.847 (-1.27%) | 224.383 / 221.800 / 227.734 | 1.01378× | 388.57 / 393.56 / 388.21 | 6.02 / 5.98 / 16.25 | `c363c976489e` |
| endpoint_single_32m_compat | 303.622 / 300.619 / 307.487 | 301.307 / 299.276 / 302.302 | -2.315 (-0.76%) | 222.863 / 219.528 / 226.006 | 0.73965× | 286.90 / 289.10 / 390.86 | 6.00 / 5.95 / 16.21 | `c363c976489e` |
| endpoint_single_64m | 387.440 / 382.510 / 400.663 | 385.903 / 382.216 / 392.826 | -1.536 (-0.40%) | 400.081 / 389.261 / 402.715 | 1.03674× | 398.04 / 399.63 / 385.47 | 5.98 / 6.11 / 16.54 | `e93724d73284` |
| endpoint_single_64m_compat | 527.232 / 523.420 / 530.611 | 521.439 / 518.994 / 542.965 | -5.794 (-1.10%) | 394.009 / 389.868 / 397.480 | 0.75562× | 292.50 / 295.75 / 391.41 | 5.90 / 5.90 / 16.55 | `e93724d73284` |

All six median times fell. The 64 MiB multipath transfer still took
16.202 ms longer than the single-path Rust reference. Both batched
single-path medians beat Rust. All three compatibility runs trailed it.
Peak RSS rose from 5.98 to 6.11 MB on the batched single-path 64 MiB run.

The paired ratios below use the median, minimum and p95 of nine
individual ratios. Wins count rounds in which B finished before A.

| Workload | Wins | Paired A/B | Paired Ref/B |
|---|---:|---:|---:|
| endpoint_64m | 8/9 | 1.03789 [0.97502, 1.05094] | 0.95684 [0.90713, 0.98362] |
| endpoint_64m_compat | 9/9 | 1.01496 [1.00926, 1.03185] | 0.65946 [0.63977, 0.67920] |
| endpoint_single_32m | 7/9 | 1.01225 [0.98033, 1.03672] | 1.01198 [0.98097, 1.03576] |
| endpoint_single_32m_compat | 7/9 | 1.00789 [0.99625, 1.01915] | 0.73965 [0.72569, 0.75119] |
| endpoint_single_64m | 4/9 | 0.99996 [0.97369, 1.04330] | 1.02269 [0.99088, 1.05295] |
| endpoint_single_64m_compat | 7/9 | 1.01174 [0.95249, 1.01956] | 0.75285 [0.72032, 0.75877] |

Separate release builds with profiling enabled ran each case once in
mode 2 and once in mode 4. Counts cover the entire process. RC sums
increments and decrements. All stdout hashes matched the timing runs.

| Workload | Allocations A → B (Δ) | Managed bytes A → B (Δ) | RC A → B (Δ) |
|---|---:|---:|---:|
|endpoint_64m|1089615 → 1089615 (+0, +0.00%)|69359000 → 69359000 (+0, +0.00%)|18361524 → 16210102 (-2151422, -11.72%)|
|endpoint_64m_compat|2065878 → 2065878 (+0, +0.00%)|124003680 → 124003680 (+0, +0.00%)|29152941 → 27633573 (-1519368, -5.21%)|
|endpoint_single_32m|682702 → 682702 (+0, +0.00%)|46209184 → 46209184 (+0, +0.00%)|9757231 → 9088075 (-669156, -6.86%)|
|endpoint_single_32m_compat|1188670 → 1188670 (+0, +0.00%)|73223528 → 73223528 (+0, +0.00%)|15069769 → 14188721 (-881048, -5.85%)|
|endpoint_single_64m|1132686 → 1132686 (+0, +0.00%)|75568400 → 75568400 (+0, +0.00%)|16807679 → 15670119 (-1137560, -6.77%)|
|endpoint_single_64m_compat|2053960 → 2053960 (+0, +0.00%)|126012184 → 126012184 (+0, +0.00%)|26159467 → 24636627 (-1522840, -5.82%)|

The 64 MiB multipath run kept allocation counts and managed bytes
unchanged. The following RC counts use the compiler's per-site map.

| Function | A | B | Δ |
|---|---:|---:|---:|
| `primary_path` | 426831 | 1599 | -425232 (-99.63%) |
| `mp_report_primary` | 142279 | 535 | -141744 (-99.62%) |
| `mp_after_events` | 63277 | 478 | -62799 (-99.24%) |
| `flush_path` | 993904 | 165634 | -828270 (-83.34%) |
| `receive_on` | 837157 | 522343 | -314814 (-37.61%) |
| `receive_packet` | 278121 | 278121 | +0 (+0.00%) |
| `mp_own` | 148196 | 148196 | +0 (+0.00%) |

## `ordered_collections` v0.4.0 FIFO and deque vs Rust

Run `sh packages/ordered_collections/bench/run_fifo_bench.sh`. Linux x86_64, pinned to one CPU, Pion `1c9c44f7` (ABI v0.44) and Rust 1.100.0, both release builds. Each workload uses one warmup and five interleaved rounds with byte-identical stdout verified by `scripts/bench_compare.py`.

The queue cases push and pop one million integers each with up to 4,096 live items. FIFO pops from the front. The deque alternates insertion ends and changes removal ends every two operations. Rust uses `VecDeque`. The map runs one million writes (25% updates) at a limit of 4,096 against Rust `HashMap` plus `VecDeque`. Checksums include all removals and the final contents in order.

| Workload | Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup vs Rust |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| fifo | `rust` | 7.023 | 5.393 | 7.142 | 3.51 | 2.18 MiB | 1.00x (baseline) |
| fifo | `pion` | 10.195 | 9.889 | 10.278 | 5.10 | 1.73 MiB | 0.69x |
| fifo | `compact` | 8.888 | 8.629 | 12.417 | 4.44 | 1.73 MiB | 0.79x |
| deque | `rust` | 7.667 | 5.798 | 7.771 | 3.83 | 2.12 MiB | 1.00x (baseline) |
| deque | `pion` | 9.946 | 9.811 | 10.222 | 4.97 | 1.72 MiB | 0.77x |
| map | `rust` | 25.793 | 25.458 | 27.920 | 25.79 | 2.32 MiB | 1.00x (baseline) |
| map | `pion` | 41.611 | 39.486 | 43.680 | 41.61 | 1.73 MiB | 0.62x |

`compact` is a benchmark-only Pion FIFO that copies live slots when the dead prefix reaches half the array. It took 12.8% less median time than the ring FIFO here. The public FIFO uses the deque ring to avoid periodic copies at steady capacity and share one implementation. Rust had lower medians across all three workloads. The Pion implementations used less peak RSS in this run.

Verified stdout SHA-256 digests

- fifo `692b9b329d2d11afb08af23ac05fba96d3a27b0c93613096184c32244cac6283`
- deque `f718b13e4df739d1385753638b45a0a3183fe9cf188bec40dde851167db6121e`
- map `03e6c57e6ab47463642b12c915b9ca16b40e06b9ad849910cdb1d21b4c1cbd33`

## ML-KEM-768 and endpoint benchmarks (crypto_accel 0.1.16, quic 0.3.15, iroh_endpoint 0.3.8)

A is `2ae076cd` and B is the updated package set. Linux x86-64, release builds with
Pion `1c9c44f7d3a9` and the locked Rust benchmarks. Each workload ran on one pinned
CPU with one warmup and nine rotating rounds using `scripts/bench_compare.py`.
All stdout hashes matched within each workload. Times are median / min / P95 in ms.
Ratios show the ratio of medians followed by the median of same-round ratios
[min, interpolated P95]. Values above 1 favor B.

The Ryzen 7 PRO 8845HS ran 20,000 keygen + encaps + decaps operations per sample
against aws-lc-rs 1.20.0. The Xeon 2.20 GHz VM ran 200 X25519 handshakes with one
reused server endpoint and two relay-to-direct workloads against noq-proto 1.7.
Both transfers use 64 MiB each way plus 20,000 1,000-byte datagrams. Rust uses
a single path in both comparisons. Pion keeps the relay as backup in the last row.

| Workload | Implementation | ms | ns/op or MB/s | Peak RSS (MiB) |
| --- | --- | ---: | ---: | ---: |
| ML-KEM-768 | A | 1404.925 / 1119.730 / 1651.028 | 70246.25 | 2.05 |
| ML-KEM-768 | B | 1076.546 / 983.274 / 1306.102 | 53827.31 | 2.01 |
| ML-KEM-768 | rust | 879.804 / 801.765 / 995.947 | 43990.18 | 3.26 |
| QUIC handshakes | A | 106.126 / 105.834 / 107.475 | 530632.60 | 2.62 |
| QUIC handshakes | B | 105.528 / 105.144 / 106.503 | 527639.32 | 2.62 |
| QUIC handshakes | rust | 130.348 / 129.743 / 132.280 | 651742.00 | 4.00 |
| Single path | A | 346.138 / 343.092 / 347.178 | 445.54 | 5.88 |
| Single path | B | 347.342 / 345.219 / 352.760 | 443.99 | 5.75 |
| Single path | rust | 388.876 / 387.092 / 392.553 | 396.57 | 15.50 |
| Multipath | A | 357.359 / 354.787 / 359.827 | 431.55 | 6.00 |
| Multipath | B | 356.808 / 353.046 / 361.958 | 432.21 | 6.00 |
| Multipath | rust | 388.263 / 384.583 / 394.278 | 397.20 | 15.59 |

| Workload | A / B | Rust / B |
| --- | ---: | ---: |
| ML-KEM-768 | 1.3050× / 1.2481 [0.9417, 1.4675] | 0.8172× / 0.8417 [0.6192, 0.9127] |
| QUIC handshakes | 1.0057× / 1.0048 [1.0010, 1.0152] | 1.2352× / 1.2312 [1.2269, 1.2524] |
| Single path | 0.9965× / 0.9993 [0.9784, 1.0016] | 1.1196× / 1.1192 [1.1065, 1.1345] |
| Multipath | 1.0015× / 1.0024 [0.9829, 1.0087] | 1.0882× / 1.0893 [1.0663, 1.1100] |

ML-KEM improved over A but still trails aws-lc-rs. A separate alternating AB/BA
run on the same shared Ryzen host measured 1,192.787 ms for A and 934.073 ms for B.
The handshake median improved by 0.56%. Single-path transfer took 0.35% longer
and multipath took 0.15% less time. Both transfers remained faster than Rust.
The handshake loop does not isolate endpoint construction or use ML-KEM.

## flate 0.1.9 and ico 0.1.2

The baseline is `ac5b45f5` (flate 0.1.8, ico 0.1.1). Both builds use
png 0.1.3 and Pion `1c9c44f7`, native release, on a shared Linux x86-64
Ryzen 7 PRO 8845HS. Rust 1.100.0 uses image 0.25.10, flate2 1.1.11
with the Rust backend, and adler2 2.0.1. Go is 1.24.4.

The workloads and byte counts follow [the previous comparison](#png-013-and-flate-018).
The ICO test decodes `png-32bpp-alpha.ico` and writes 4,096 RGBA bytes
(SHA-256 `1c36e9d46fe44582f94be4db7d79d58ea259b0b2a59c7f3328974d0222bfaa97`).
IDAT measures only the 579-byte zlib payload with a 4,128-byte limit and hint.
Gzip levels 1 and 6 produced byte-identical streams before and after
(102,743 and 77,754 bytes). Python gzip and Pion both decoded all six
Pion, Go and Rust streams back to the input.

Each row uses a single run of `scripts/bench_compare.py`, with one warmup,
rotating execution order and stdout SHA-256 checks every round. A file
lock serialized the runs on CPU 9. The table gives wall-clock medians
including startup. Δ is the change in Pion time. Ref/new divides the Rust
median (Go for PNG) by the new median. LB95 is a one-sided distribution-free
95% lower bound on the median of **paired per-round ratios**, using the
largest order statistic k with P[Binomial(n, 0.5) < k] ≤ 0.05. This can
differ from a ratio of medians. Values near one with LB95 below one do
not establish a lead.

| Workload | n | Old ms | New ms | Δ time | Rust ms | Go ms | Ref/new | LB95 | Old/new LB95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| ICO PNG ×2400 | 41 | 59.54 | 50.43 | -15.3% | 59.06 | — | 1.171× | 0.963 | 0.974 |
| IDAT ×2400 | 21 | 31.27 | 25.19 | -19.5% | — | — | — | — | 1.029 |
| PNG RGBA8 ×50 | 21 | 74.08 | 74.37 | +0.4% | — | 156.47 | 2.104× | 1.956 | 0.975 |
| PNG palette ×50 | 21 | 46.79 | 45.75 | -2.2% | — | 93.32 | 2.040× | 1.984 | 0.996 |
| PNG RGBA16 ×30 | 21 | 314.67 | 282.63 | -10.2% | — | 655.54 | 2.319× | 2.244 | 1.082 |
| PNG Adam7 ×30 | 21 | 190.40 | 183.98 | -3.4% | — | 354.97 | 1.929× | 1.830 | 0.991 |
| PNG gray ×50 | 21 | 60.03 | 59.71 | -0.5% | — | 93.39 | 1.564× | 1.509 | 1.002 |
| PNG encode ×10 | 21 | 119.18 | 115.32 | -3.2% | — | 186.25 | 1.615× | 1.582 | 0.963 |
| gzip mixed ×10 | 21 | 46.54 | 35.29 | -24.2% | 35.30 | 83.56 | 1.000× | 0.948 | 1.097 |
| gzip L1 ×6 | 21 | 56.81 | 47.51 | -16.4% | 42.16 | 74.25 | 0.887× | 0.872 | 1.076 |
| gzip L6 ×4 | 21 | 107.21 | 89.44 | -16.6% | 121.80 | 163.85 | 1.362× | 1.255 | 0.935 |
| CRC + Adler ×32 | 21 | 75.44 | 39.70 | -47.4% | 42.74 | 44.46 | 1.077× | 0.770 | 1.159 |
| gzip entropy ×8 | 21 | 59.24 | 38.45 | -35.1% | 34.50 | 88.40 | 0.897× | 0.877 | 1.205 |
| gzip html ×8 | 21 | 111.49 | 70.06 | -37.2% | 91.73 | 273.73 | 1.309× | 1.145 | 1.000 |
| gzip json ×8 | 21 | 152.91 | 132.49 | -13.4% | 138.98 | 373.34 | 1.049× | 0.962 | 0.896 |
| gzip source ×8 | 21 | 132.58 | 124.66 | -6.0% | 146.76 | 409.44 | 1.177× | 0.848 | 0.921 |
| gzip text ×8 | 21 | 78.36 | 80.80 | +3.1% | 94.63 | 207.71 | 1.171× | 1.079 | 0.948 |
| gzip big16 ×2 | 21 | 137.68 | 114.49 | -16.8% | 114.67 | 286.45 | 1.002× | 1.007 | 1.150 |

Level 1 and high-entropy gzip still trail Rust. The checksum wall-clock
ratio is particularly sensitive to scheduling. Across the same 21 rounds,
median child CPU time for CRC + Adler fell from 62.81 to 35.56 ms, versus
29.13 ms in Rust (0.819×). Rust's crc32fast binary includes vector
carry-less multiplication (`vpclmullqlqdq`, `vpclmulhqhqdq`). Pion uses
scalar loads into a private, lazily initialized per-thread slicing table.
The 16 KiB table has the same number of entries as before. The flate
benchmark's ELF `.rodata` stayed at 7,144 bytes.

The two higher wall medians were text (+3.1%) and PNG RGBA8 (+0.4%).
Their median child CPU times fell from 71.85 to 69.78 ms and 69.22 to
67.81 ms. Both comparisons include scheduler noise. The CPU times come
from child resource usage deltas taken around each timed invocation.

<details><summary>Wall-clock distribution, throughput and memory</summary>

Minimum ms / p95 ms / MB/s / peak RSS MiB in the same run. The reference is Rust where available, otherwise Go.

| Workload | Old | New | Reference | Additional Go |
| --- | --- | --- | --- | --- |
| ICO PNG ×2400 | 29.39 / 99.79 / 26.52 / 1.84 | 27.65 / 118.99 / 31.31 / 1.84 | 31.69 / 120.07 / 26.74 / 2.80 | — |
| IDAT ×2400 | 18.02 / 59.53 / 316.81 / 1.74 | 18.80 / 62.63 / 393.33 / 1.74 | — | — |
| PNG RGBA8 ×50 | 68.74 / 81.75 / 707.71 / 4.86 | 68.31 / 86.88 / 704.99 / 4.83 | 144.71 / 170.10 / 335.07 / 8.47 | — |
| PNG palette ×50 | 43.04 / 53.87 / 1120.62 / 4.11 | 42.03 / 50.43 / 1145.91 / 4.10 | 88.53 / 106.60 / 561.82 / 8.49 | — |
| PNG RGBA16 ×30 | 216.13 / 523.30 / 99.97 / 5.24 | 248.54 / 429.68 / 111.30 / 5.22 | 565.60 / 955.76 / 47.99 / 14.42 | — |
| PNG Adam7 ×30 | 159.64 / 214.25 / 165.22 / 5.32 | 165.69 / 205.58 / 170.99 / 5.36 | 296.02 / 393.55 / 88.62 / 10.26 | — |
| PNG gray ×50 | 55.42 / 71.48 / 873.32 / 3.99 | 54.63 / 66.29 / 878.06 / 3.98 | 84.07 / 105.02 / 561.40 / 7.90 | — |
| PNG encode ×10 | 92.99 / 160.54 / 87.98 / 5.78 | 95.63 / 135.16 / 90.93 / 5.71 | 160.10 / 238.17 / 56.30 / 7.89 | — |
| gzip mixed ×10 | 30.28 / 98.01 / 450.65 / 7.77 | 23.52 / 66.06 / 594.32 / 5.81 | 26.51 / 76.02 / 594.03 / 6.42 | 48.07 / 148.32 / 250.99 / 9.68 |
| gzip L1 ×6 | 39.05 / 117.54 / 221.49 / 6.82 | 27.82 / 90.10 / 264.82 / 6.81 | 29.10 / 74.01 / 298.46 / 7.00 | 39.87 / 117.19 / 169.46 / 14.04 |
| gzip L6 ×4 | 43.65 / 221.96 / 78.24 / 7.05 | 39.10 / 187.93 / 93.79 / 8.92 | 60.84 / 239.71 / 68.87 / 7.02 | 90.12 / 370.66 / 51.20 / 13.09 |
| CRC + Adler ×32 | 56.02 / 108.49 / 889.55 / 3.69 | 36.06 / 85.25 / 1690.55 / 5.64 | 28.71 / 79.52 / 1570.15 / 4.22 | 31.82 / 123.91 / 1509.54 / 5.71 |
| gzip entropy ×8 | 41.08 / 156.07 / 566.37 / 13.74 | 29.72 / 89.28 / 872.66 / 13.70 | 27.58 / 69.70 / 972.48 / 18.23 | 51.90 / 158.07 / 379.59 / 22.50 |
| gzip html ×8 | 68.29 / 237.23 / 300.97 / 12.39 | 59.93 / 315.54 / 478.94 / 12.32 | 72.25 / 282.10 / 365.81 / 15.28 | 205.80 / 519.02 / 122.58 / 19.00 |
| gzip json ×8 | 94.35 / 339.70 / 219.44 / 10.94 | 79.02 / 257.02 / 253.26 / 10.94 | 100.42 / 329.29 / 241.43 / 15.39 | 288.70 / 1006.78 / 89.88 / 19.40 |
| gzip source ×8 | 89.74 / 360.03 / 253.08 / 10.81 | 80.18 / 276.11 / 269.17 / 10.84 | 93.58 / 203.07 / 228.63 / 17.43 | 259.58 / 756.31 / 81.95 / 19.79 |
| gzip text ×8 | 73.31 / 105.45 / 191.55 / 6.32 | 67.56 / 154.88 / 185.75 / 6.35 | 82.92 / 134.36 / 158.62 / 7.96 | 178.31 / 278.38 / 72.26 / 12.14 |
| gzip big16 ×2 | 122.16 / 173.58 / 243.71 / 39.11 | 102.36 / 170.60 / 293.07 / 39.11 | 104.75 / 229.06 / 292.61 / 40.30 | 252.30 / 609.11 / 117.14 / 71.53 |

</details>

## Compiler comparison on Roaring and LRU (2026-12-16)

### PION_REV regression checks on `9b3682a0`

Only the compiler changed from A (`28ddda31`) to B (`d599b924`).
The three commits in this range cover a standard-library test gate, cross-package table inlining and immortal string reference counting, and flat tuple array copying and boxing.
The measurements capture their combined effect. They do not isolate individual pull requests.

All four tables for this revision use release builds on shared Linux x86-64 (Ryzen 7 PRO 8845HS), a shared file lock and logical CPU 6.
We used `scripts/bench_compare.py` for whole-process timing and peak RSS, rotating through all execution orders with one warmup per implementation per batch.
Within each case the stdout SHA-256 matched across all implementations, warmups and measured rounds.
Cells give median/min/p95 ms · ns/op · MB/s · peak RSS in decimal MB. A dash indicates no byte denominator.
For each pair let d be the log time ratio. Ratios show exp(mean(d)), the corresponding throughput change and [LB95, UB95].
The one-sided Student t bounds are exp(mean(d) ± t(0.95, n−1) × sample_sd(d) / √n).
Values above one favor the denominator. Bounds are per comparison, without adjustment for repeated checks.

Each pair covered one workload with ten Brotli decodes of the 2 MiB Web corpus at quality 6, six level-1 gzip encodes of the 2 MiB flate corpus, 260,000 OrderedMap operations plus iteration, or two million LruCache hits at capacity 4,096.
After 42 pairs the lower bounds for Web, OrderedMap and hot hits were 0.9791, 0.9580 and 0.9709.
We retained those samples and added 378 pairs for each of these three cases.
All four final lower bounds exceed 1/1.02. Each guard executable was byte-identical between A and B.

| Case | Pairs | A | B | A/B | stdout SHA-256 |
|---|---|---|---|---|---|
| `web-q6` | 420 | 10.651/9.130/14.168 · 1065142.65 · 1968.89 · 6.31 | 10.571/9.122/14.095 · 1057147.40 · 1983.78 · 6.28 | 0.9976× (-0.24%) [0.9910, 1.0043] | `12a60135140e4ce0523d49f6254ff98806c73d1ffea43f00d04bf024367fb22d` |
| `gzip-L1` | 42 | 15.547/14.249/18.335 · 2591247.50 · 809.32 · 7.14 | 15.653/14.087/18.098 · 2608775.50 · 803.88 · 7.18 | 1.0025× (+0.25%) [0.9872, 1.0180] | `943acce11c58562b66393947fe05cdfe42a23eb9d80f41dc8f13028a133158c1` |
| `OrderedMap` | 420 | 26.900/20.940/37.432 · 103.46 · — · 14.79 | 26.491/21.107/38.391 · 101.89 · — · 14.79 | 1.0015× (+0.15%) [0.9908, 1.0122] | `7672f8f6c80e2db4276f103bc796007252ddd71558ebf3c20cb1eb86f4b665a1` |
| `hot_hit` | 420 | 15.611/14.809/19.410 · 7.81 · — · 1.82 | 15.593/14.814/19.631 · 7.80 · — · 1.82 | 0.9959× (-0.41%) [0.9889, 1.0031] | `23564bbbf89946f52fcdcde460a8f29df70a542859b3055154f758b237087946` |

#### unicode_props 0.1.2 on Pion `d599b924`

Both builds used unchanged 0.1.2 sources and produced byte-identical benchmark executables.
R uses Rust 1.100.0 with `unicode-general-category` 1.1.0 and `unicode-script` 0.5.7 (LTO).
Each round used 600 passes over the UTF-32LE input from `scripts/bench_unicode.py`, counting three property queries per scalar.

| Case | Pairs | A | B | R | R/B | R/A | A/B | stdout SHA-256 |
|---|---|---|---|---|---|---|---|---|
| `ascii` | 24 | 98.427/83.836/115.726 · 8.41 · 158.49 · 2.08 | 98.001/79.299/116.957 · 8.38 · 159.18 · 2.08 | 216.640/186.392/248.818 · 18.52 · 72.01 · 2.29 | 2.2061× (+120.61%) [2.1208, 2.2948] | 2.2250× (+122.50%) [2.1321, 2.3219] | 0.9915× (-0.85%) [0.9550, 1.0294] | `f1c7ca9ad4b66e190080c32d6e069c9794b97b374faed8a844a49136f63b84b6` |
| `latin` | 24 | 94.387/79.241/119.305 · 8.32 · 160.19 · 2.22 | 93.209/80.075/113.420 · 8.22 · 162.22 · 2.22 | 184.626/168.753/215.744 · 16.28 · 81.90 · 2.27 | 2.0255× (+102.55%) [1.9561, 2.0974] | 2.0268× (+102.68%) [1.9509, 2.1058] | 0.9993× (-0.07%) [0.9571, 1.0435] | `22d3d6827347a1d100314cac480f417f3794bd0d85cfaf1caf092c601646eec6` |
| `cjk_hangul` | 24 | 60.147/51.148/84.557 · 8.15 · 163.60 · 2.08 | 60.908/53.690/83.382 · 8.25 · 161.56 · 2.08 | 119.103/107.272/157.674 · 16.14 · 82.62 · 2.29 | 1.9937× (+99.37%) [1.9170, 2.0734] | 1.9489× (+94.89%) [1.8209, 2.0859] | 1.0230× (+2.30%) [0.9675, 1.0817] | `17629cc84a7c5967dcab723ab0d364390864d16551d51f1dfbbb33d898a5bfeb` |
| `long_combining` | 24 | 168.010/154.849/241.781 · 11.39 · 117.05 · 3.00 | 173.674/155.755/247.341 · 11.78 · 113.23 · 3.00 | 229.465/204.389/304.661 · 15.56 · 85.70 · 2.28 | 1.2976× (+29.76%) [1.2362, 1.3620] | 1.3283× (+32.83%) [1.2773, 1.3814] | 0.9768× (-2.32%) [0.9417, 1.0133] | `10e84306314c6f1585c5814ef5905a1452752686a3167a6a274efedf3fdc0769` |

The initial 24 rounds left all four A/B lower bounds below 1/1.02. Long combining showed a 2.32% throughput deficit despite identical executable hashes.
The following A/B totals retain those 24 pairs and add alternating runs without Rust. The Rust comparisons above use only the original three-way rounds.
We checked at 240, 720 and 1,200 total pairs, stopping each workload when LB95 exceeded 1/1.02. All four passed.

| Case | Pairs | A | B | A/B | stdout SHA-256 |
|---|---|---|---|---|---|
| `ascii-AB` | 720 | 107.230/75.695/144.793 · 9.16 · 145.48 · 2.08 | 108.413/75.556/151.581 · 9.27 · 143.89 · 2.08 | 0.9932× (-0.68%) [0.9848, 1.0017] | `f1c7ca9ad4b66e190080c32d6e069c9794b97b374faed8a844a49136f63b84b6` |
| `latin-AB` | 1200 | 152.373/79.241/279.617 · 13.44 · 99.23 · 2.22 | 152.381/80.075/282.480 · 13.44 · 99.22 · 2.22 | 1.0007× (+0.07%) [0.9885, 1.0130] | `22d3d6827347a1d100314cac480f417f3794bd0d85cfaf1caf092c601646eec6` |
| `cjk_hangul-AB` | 720 | 110.595/51.148/206.085 · 14.99 · 88.97 · 2.08 | 110.579/53.690/194.271 · 14.98 · 88.99 · 2.08 | 1.0124× (+1.24%) [0.9952, 1.0300] | `17629cc84a7c5967dcab723ab0d364390864d16551d51f1dfbbb33d898a5bfeb` |
| `long_combining-AB` | 240 | 181.605/146.581/228.296 · 12.31 · 108.29 · 3.00 | 177.777/145.134/229.204 · 12.05 · 110.62 · 3.00 | 0.9995× (-0.05%) [0.9870, 1.0121] | `10e84306314c6f1585c5814ef5905a1452752686a3167a6a274efedf3fdc0769` |

### PION_REV regression checks on `6812481b`

A uses `ecd99e6d` and B uses `28ddda31` with identical package sources for these checks.
The range contains three commits covering boxed tuple specialization, slab allocation and constant lowering.
The ratios measure their combined effect. We cannot isolate any one pull request.
Each pair used ten decodes of the 2 MiB Brotli web corpus (quality 6), six level-1 gzip encodes of the 2 MiB flate corpus, or 260,000 OrderedMap operations plus iteration.
The initial 42 pairs gave an OrderedMap estimate of 0.9716×. We kept those pairs and added 378 for all three workloads.
All three 420-pair lower bounds exceed 1/1.02, ruling out a slowdown above 2% at the stated confidence level. None exceeds one.

These tables use Linux x86-64 on a shared Ryzen 7 PRO 8845HS, release builds, a shared file lock and CPU 6.
We used the whole-process timer and RSS helper in `scripts/bench_compare.py`, one warmup per implementation per batch and all permutations in rotation.
The stdout SHA-256 matched across every warmup and measured run for each workload.
Each implementation cell gives median/min/p95 ms · ns/op · MB/s · peak RSS in decimal MB.
A dash means the workload has no byte denominator.
Ratios are geometric means of paired times, followed by throughput change and [LB95, UB95].
Each bound is one-sided, computed as exp(mean(d) ± t(0.95, n−1) × sample_sd(d) / √n) for the log time ratio d.
R/B above one favors Pion B. A/B above one favors B over the previous build A.

| Case | A | B | A/B | SHA-256 prefix |
|---|---|---|---|---|
| web-q6 | 23.653/12.821/49.312 · 2365286.50 · 886.64 · 8.11 | 23.727/12.451/47.379 · 2372749.85 · 883.85 · 6.32 | 1.0151 (+1.51%) [0.9900, 1.0410] | `12a60135140e4ce0` |
| gzip-L1 | 28.276/17.348/55.533 · 4712735.16 · 445.00 · 9.18 | 27.832/16.926/56.137 · 4638618.17 · 452.11 · 7.19 | 1.0179 (+1.79%) [0.9925, 1.0438] | `943acce11c58562b` |
| OrderedMap | 83.542/36.430/150.432 · 321.32 · — · 15.56 | 83.273/38.713/140.268 · 320.28 · — · 14.79 | 1.0173 (+1.73%) [0.9958, 1.0393] | `7672f8f6c80e2db4` |

### Earlier compiler comparison (1c9c44f7 to ecd99e6d)

Only the Pion toolchain changed between A (`1c9c44f7`) and B (`ecd99e6d`, including AFK-surf/pion#918 and AFK-surf/pion#921).
This range spans 11 compiler commits, so the results reflect the combined toolchain delta and cannot be attributed to #918 or #921 individually.
Both built `pion-packages` at `bc3160e4` in release mode. The reference R used Rust 1.100.1 in release mode with `roaring` 0.11.5 and `lru` 0.12.5.
On a shared Linux x86-64 Ryzen 7 PRO 8845HS, each case ran under a file lock on one pinned logical CPU.
We used the timing and digest checks from `scripts/bench_compare.py` with a balanced schedule.
After one warmup per implementation, 24 rounds alternated A/B and B/A, rotating Rust through all three positions every two rounds.
All three stdout SHA-256 digests matched in every round, including warmup.

The three time columns give whole-process median/min/p95 in ms. Speedup is the geometric mean of paired A/B times.
LB95 is exp(mean(d) − t(0.95, n−1) × sample_sd(d) / √n) for d = ln(A/B), the one-sided Student t lower bound.
The last two speed columns use paired R/A and R/B times. Values above one favor Pion.
Ratios can differ from ratios of medians, especially on this busy host.

| Case | A ms | B ms | R ms | Speedup | LB95 | A vs R | B vs R | stdout SHA-256 prefix |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| build | 292.131/183.094/467.178 | 265.068/159.524/361.015 | 132.644/84.657/214.676 | 1.108× | 1.028× | 0.479× | 0.531× | `dc67cd9b131dcaa7` |
| sparse-serialize | 410.355/332.940/791.192 | 434.600/284.848/627.845 | 215.135/139.394/304.434 | 1.013× | 0.903× | 0.480× | 0.487× | `97fcf46eae20b2df` |
| sparse-deserialize | 281.227/202.878/348.724 | 280.029/208.917/357.795 | 228.179/181.345/258.299 | 0.991× | 0.933× | 0.815× | 0.808× | `119b672222302be9` |
| dense-union | 648.076/293.061/875.905 | 610.722/370.717/864.978 | 662.784/371.185/838.453 | 1.094× | 0.989× | 1.015× | 1.110× | `92110d7bee937846` |
| dense-intersection | 534.184/299.971/771.760 | 486.679/331.857/745.144 | 580.089/392.691/668.022 | 1.073× | 0.991× | 1.029× | 1.105× | `afbca8369a521f00` |
| mixed-serialize | 109.334/98.453/204.303 | 111.746/97.506/238.387 | 183.132/162.389/317.149 | 1.004× | 0.913× | 1.552× | 1.557× | `6aa304d29e5d4e22` |
| hot_hit | 38.612/30.110/51.053 | 35.225/25.977/44.123 | 31.616/19.384/51.270 | 1.138× | 1.062× | 0.828× | 0.942× | `23564bbbf89946f5` |
| zipf_churn | 48.734/40.460/106.539 | 48.255/40.827/84.233 | 76.507/52.808/98.395 | 1.024× | 0.884× | 1.389× | 1.423× | `728a85f39527b484` |
| put_evict | 32.073/22.869/71.511 | 31.957/21.339/51.546 | 54.993/31.533/83.864 | 1.067× | 0.955× | 1.495× | 1.594× | `4e7a19abb9f9eb2a` |

### Roaring 0.1.1

The build case runs `union sparse 0` to construct both seeded bitmaps (400,000 insert attempts) and report their sizes without performing a union.
The other cases each include construction plus 100 operations, including initial serialization for deserialize.
Build improved, but neither sparse codec showed a statistically clear improvement. Both still trailed Rust in this run.

### LruCache in ordered_collections 0.4.1

Both package versions use `PION_REV = eddb5a0e`, with old sources from `cb332355`. Linux x86-64, shared Ryzen 7 PRO 8845HS, Rust 1.100.0, release builds. CPU 13 under `flock ~/.cache/shelf/.bench-cpu.lock`, one warmup and 96 rotating rounds of `scripts/bench_compare.py`. The wait4 helper also records child user + system time. Every invocation matched stdout SHA-256 within its row. Cells give wall median/min/p95 ms · ns/op · peak MiB. Ratios use paired log times and separate one-sided 95% bounds exp(mean ± t(0.95,n−1) × SD/√n). Values above one favor the new build.

Rust `lru` 0.12.5 and both package drivers use capacity 4,096 and identical seeded operations. The first row performs two million gets, the others one million operations each.

| Workload | Old | New | Rust | Old/new | Rust/new | Rust/new CPU |
|---|---|---|---|---|---|---|
| `hot_hit` | 16.16/14.49/17.85 · 8.08 · 1.75 | 11.83/10.83/13.83 · 5.92 · 1.75 | 12.39/10.83/16.06 · 6.19 · 2.30 | 1.3513 [1.3368,1.3660] | 1.0669 [1.0443,1.0899] | 1.0714 [1.0476,1.0958] |
| `zipf_churn` | 22.65/20.57/31.22 · 22.65 · 1.75 | 19.66/17.71/24.05 · 19.66 · 1.75 | 21.08/18.68/27.36 · 21.08 · 2.55 | 1.1728 [1.1503,1.1957] | 1.0785 [1.0579,1.0996] | 1.0836 [1.0623,1.1054] |
| `put_evict` | 17.96/14.81/24.82 · 17.96 · 1.75 | 12.30/10.31/17.67 · 12.30 · 1.75 | 22.79/17.83/35.80 · 22.79 · 2.57 | 1.4301 [1.3893,1.4720] | 1.8558 [1.7868,1.9273] | 1.9517 [1.8786,2.0277] |

The only production change is integer bucket hashing. On the dense hot-hit keys, occupied buckets rose from 3,629 to 4,096 (+12.87%). XOR with the logical six-bit right shift mixes strided keys before a wrapping multiplication by `0xA0761D6478BD642F`. The upper word supplies bucket bits. This reduces the arithmetic and changes the bucket distribution together. Unlike lowbias32 the projected hash need not be bijective. Equality still checks the stored key. The separate xxHash32 API, link checks, storage and public signatures are unchanged.

#### Fixed lowbias32 controls

48 interleaved rounds on the same CPU. The reverse trial appends to each chain during prefill, preserving the key order, node indices and bucket count. Capacity variants change the initial and growth load targets together, so their working sets and probe counts both vary. The last two trials use the same concrete Int get helper, either calling the trait hash or spelling out the identical lowbias32 operations inside it.

| Trial | Wall ms · ns/get · MiB | Stock/trial |
|---|---|---|
| Stock 4× | 16.57/14.90/21.22 · 8.29 · 1.75 | 1.0000 [1.0000,1.0000] |
| Reversed chains | 16.46/15.23/20.84 · 8.23 · 1.75 | 1.0037 [0.9844,1.0233] |
| 2× | 19.60/18.27/23.05 · 9.80 · 1.75 | 0.8545 [0.8262,0.8839] |
| 8× | 14.91/13.50/19.31 · 7.45 · 1.88 | 1.0983 [1.0586,1.1396] |
| 16× | 15.08/13.26/19.86 · 7.54 · 2.00 | 1.0950 [1.0550,1.1366] |
| Concrete call | 16.68/14.88/21.22 · 8.34 · 1.75 | 1.0035 [0.9793,1.0283] |
| Concrete inline | 16.25/14.82/20.20 · 8.13 · 1.75 | 1.0209 [0.9939,1.0486] |

The concrete call/inline ratio was 1.0173 [0.9899,1.0455]. Reversing chains alone had no clear effect. The larger tables used 128 or 256 KiB of buckets instead of 64 KiB. These controls measure layout separately from the production hash change. The earlier shift-direction trial below cannot attribute the full gap to collisions.

In `eddb5a0e`, `compiler/src/core/pir_opt.pion` admits implementation methods as inline candidates only for call-free bodies of cost ≤8. The lowbias32 expression alone includes three shifts, three XORs and two multiplies before any bindings or conversions. Replacing mutable assignments with immutable bindings retained the call. A shorter multiply-high control inlined, ruling out a blanket trait restriction. Both shipping variants still call the hash at `0x307f` in this build. No speedup is credited to eliminating that call.

The 4,096-key test occupied 3,513–4,096 of 16,384 buckets across powers of two from 1 through 2²⁰ and ten additional strides. A plain golden-ratio multiply-high trial occupied only 266 buckets at stride 31 and was discarded. The following 24-round OrderedMap checks build and read 32 maps of 32,768 keys each, validating key order and values. Strides cycle through powers of two 1..65,536. Random keys use xorshift32 from `0x243F6A88`. One operation includes insertion, order verification and lookup.

| Keys | 0.4.0 | 0.4.1 | Old/new |
|---|---|---|---|
| seq | 76.40/63.70/103.37 · 72.86 · 3.53 | 47.66/36.03/68.02 · 45.45 · 3.53 | 1.5900 [1.4731,1.7160] |
| stride | 64.83/56.52/82.68 · 61.82 · 3.53 | 55.37/49.38/64.63 · 52.81 · 3.53 | 1.1833 [1.1362,1.2324] |
| rng | 62.09/57.49/71.17 · 59.21 · 3.47 | 61.99/56.45/71.61 · 59.12 · 3.53 | 0.9929 [0.9602,1.0266] |

Random-key throughput remains inconclusive. For the first 4,096 random keys the occupied bucket count changed from 3,628 to 3,607 (−0.58%), with maximum chain length 3 → 4. The OrderedMap-only string driver is 33,296 B ELF and 14,855 B Wasm32 in both builds (+0 B), with no LruCache symbols.

### LruCache in ordered_collections 0.4.0

The LRU implementation is byte-identical to 0.3.0. With capacity 4,096, hot_hit performs two million gets, zipf_churn one million mixed accesses, and put_evict one million puts.
Hot hits improved but still trailed Rust. Neither churn nor eviction showed a statistically clear speedup.

#### Hot-hit probes on Pion `d599b924` (0.4.0 unchanged)

Linux x86-64, shared Ryzen 7 PRO 8845HS, Pion `d599b924` release, Rust 1.100.0 release. Baseline `7e066d49`.
`flock ~/.cache/shelf/.bench-cpu.lock taskset -c 6` ran `scripts/bench_compare.py` with one warmup and 96 (hash) or 48 (layout) measured rounds, rotating the starting implementation. Stdout SHA-256 matched in every invocation within each workload.
Ratios are geometric means of paired time ratios with one-sided bounds [LB95, UB95] computed as exp(mean(d) ± t(0.95, n−1) × sd(d)/√n) for log ratio d.
The hot-hit driver inserts keys 0 through 4095, then uses the same two million seeded accesses in every run. Rust uses `lru` 0.12.5.
The three diagnostic drivers wrap the key in a single-Int value struct, with unchanged equality. `collision` repeats the production lowbias32 finalizer. `permutation` keeps both odd multipliers and replaces right XOR shifts 16/15/16 with left XOR shifts 16/5/7. `identity` returns the key directly. Both alternatives are collision-free for this dense input and can cluster badly on strided inputs.

| Workload | Implementation | Median/min/p95 ms | ns/op | MB/s | Peak MiB | Baseline/time [LB95, UB95] |
|---|---|---:|---:|---:|---:|---:|
| hash | old | 18.827/15.938/21.904 | 9.41 | – | 1.74 | 1 |
|  | collision | 18.838/16.089/23.621 | 9.42 | – | 1.74 | 0.9970 [0.9854,1.0089] |
|  | permutation | 15.306/12.770/18.604 | 7.65 | – | 1.74 | 1.2241 [1.2053,1.2432] |
|  | identity | 12.580/10.905/16.994 | 6.29 | – | 1.74 | 1.4805 [1.4499,1.5118] |
|  | rust | 15.200/12.893/19.084 | 7.60 | – | 2.36 | 1.2217 [1.1991,1.2447] |

The stock median gap to Rust was 1.81 ns/get. The permutation removed 1.76 ns/get versus stock while retaining two multiplies. It also changes shift direction and bucket locality, so this is a sensitivity test with two confounding factors.
Replaying the xorshift32 sequence from `0x243F6A88` against the final bucket chains gives 3,629 occupied buckets and 1,771,698 / 213,164 / 14,130 / 1,008 hits at depths 1–4. Thus 228,302 gets (11.42%) needed at least one extra probe, averaging 1.122224 probes/get.

In the stock ELF, `objdump -d` shows the call to `Int.key_hash` at 0x1edf, the bucket load at 0x1f02 and two inline 64-bit loads from a 16-byte slot at 0x1f2d/31. The key is tested for absence at 0x1f36 and compared at 0x1f3b. There is no tuple allocation or heap unboxing. A mismatch loads the next index at 0x1f50 and repeats the slot lookup. The promotion reads two links at 0x1f81/89, validates all three destination indices and writes four links at 0x1fa0–1fb3.

The split trial moved keys and values into separate optional arrays, loading the value only after equality. The bucket trials changed the initial and growth targets from four to eight or sixteen buckets per entry, increasing bucket storage from 64 to 128 or 256 KiB. All retain removal semantics. The OrderedMap-only driver produced a byte-identical ELF (+0 B) with zero LruCache symbols. Each block below uses its own stock baseline.

| Workload | Implementation | Median/min/p95 ms | ns/op | MB/s | Peak MiB | Baseline/time [LB95, UB95] |
|---|---|---:|---:|---:|---:|---:|
| isolate-hot_hit | old | 17.043/15.971/20.436 | 8.52 | – | 1.74 | 1 |
|  | split | 17.899/16.712/20.173 | 8.95 | – | 1.74 | 0.9684 [0.9506,0.9865] |
|  | lowbias | 17.771/16.521/19.415 | 8.89 | – | 1.74 | 0.9831 [0.9613,1.0053] |
|  | odd | 12.074/11.124/13.359 | 6.04 | – | 1.74 | 1.4406 [1.4068,1.4753] |
|  | identity | 11.475/10.752/13.752 | 5.74 | – | 1.74 | 1.4903 [1.4511,1.5305] |
|  | rust | 13.643/12.094/16.434 | 6.82 | – | 2.35 | 1.2597 [1.2265,1.2938] |
| isolate-zipf_churn | old | 23.134/22.069/26.734 | 23.13 | – | 1.74 | 1 |
|  | split | 24.038/22.515/27.358 | 24.04 | – | 1.74 | 0.9719 [0.9557,0.9884] |
|  | rust | 22.962/20.427/28.093 | 22.96 | – | 2.59 | 1.0098 [0.9782,1.0424] |
| isolate-put_evict | old | 18.334/16.700/23.920 | 18.33 | – | 1.74 | 1 |
|  | split | 19.781/17.240/24.251 | 19.78 | – | 1.74 | 0.9587 [0.9349,0.9832] |
|  | rust | 25.102/19.566/32.292 | 25.10 | – | 2.59 | 0.7787 [0.7470,0.8118] |
| hot_hit | old | 17.096/16.005/23.734 | 8.55 | – | 1.74 | 1 |
|  | eight | 16.334/14.652/23.856 | 8.17 | – | 1.81 | 1.0218 [0.9894,1.0552] |
|  | sixteen | 17.284/14.581/25.123 | 8.64 | – | 1.93 | 0.9800 [0.9365,1.0255] |
|  | rust | 14.078/12.311/20.637 | 7.04 | – | 2.37 | 1.2110 [1.1677,1.2559] |
| zipf_churn | old | 25.666/22.221/30.944 | 25.67 | – | 1.74 | 1 |
|  | eight | 22.581/19.258/29.106 | 22.58 | – | 1.87 | 1.1154 [1.0787,1.1533] |
|  | sixteen | 22.192/18.345/27.227 | 22.19 | – | 1.93 | 1.1574 [1.1155,1.2009] |
|  | rust | 24.959/21.364/31.944 | 24.96 | – | 2.60 | 1.0165 [0.9880,1.0459] |
| put_evict | old | 18.928/16.878/23.344 | 18.93 | – | 1.74 | 1 |
|  | eight | 16.148/14.575/21.218 | 16.15 | – | 1.81 | 1.1318 [1.0995,1.1650] |
|  | sixteen | 15.226/13.659/23.094 | 15.23 | – | 1.93 | 1.1714 [1.1315,1.2127] |
|  | rust | 22.509/19.448/37.035 | 22.51 | – | 2.61 | 0.7700 [0.7379,0.8034] |

Splitting hurt all three workloads. More buckets helped churn and eviction but did not establish a hot-hit gain. No library or hash changes shipped. Stdout SHA-256 by workload follows.

- `hot_hit` — `23564bbbf89946f52fcdcde460a8f29df70a542859b3055154f758b237087946`
- `zipf_churn` — `728a85f39527b484d582427ce46ee5ab8f015f51bc9c4c9000f5c12b4ad0d040`
- `put_evict` — `4e7a19abb9f9eb2ad582b3956cc6a6db031259f2e0fa6072fbd9dbd07270767d`

#### LruCache in ordered_collections 0.4.0 on Pion `28ddda31`

B uses unchanged `ordered_collections` 0.4.0. R uses Rust 1.100.0 with `lru` 0.12.5.
At capacity 4,096, each of 22 pairs ran two million hot gets or one million churn accesses or evicting puts.
Hot hits still trail Rust. Churn and eviction lead.
A separate 42-pair trial replacing the validated pointer updates in `get` with ordinary array indexing reduced hot-hit throughput by 12.72% (0.8728×, LB95 0.8074×), so we kept the existing code.

See the [measurement method](#pion_rev-regression-checks-on-6812481b) for the paired log ratios and one-sided bounds.
Cells show median/min/p95 ms · ns/op · MB/s · peak RSS in MB. A dash means no byte denominator.

| Case | B | R | R/B | SHA-256 prefix |
|---|---|---|---|---|
| hot_hit | 23.298/19.506/30.696 · 11.65 · — · 1.82 | 20.356/16.311/33.456 · 10.18 · — · 2.45 | 0.8704 (-12.96%) [0.8039, 0.9424] | `23564bbbf89946f5` |
| zipf_churn | 30.490/25.574/37.547 · 30.49 · — · 1.82 | 37.468/26.519/51.181 · 37.47 · — · 2.72 | 1.1927 (+19.27%) [1.1168, 1.2737] | `728a85f39527b484` |
| put_evict | 23.072/20.171/26.736 · 23.07 · — · 1.82 | 28.645/22.700/41.097 · 28.64 · — · 2.73 | 1.2847 (+28.47%) [1.1870, 1.3904] | `4e7a19abb9f9eb2a` |

### Effective cost and peak memory

Each cell gives ns/op over the entire process and peak RSS in decimal MB.
The denominator is insert attempts for build, operations for other Roaring cases and accesses for LRU.

| Case | A ns/op / MB | B ns/op / MB | R ns/op / MB |
|---|---:|---:|---:|
| build | 730.33 / 5.10 | 662.67 / 5.10 | 331.61 / 3.84 |
| sparse-serialize | 4103551.00 / 5.62 | 4345998.00 / 5.62 | 2151346.00 / 4.19 |
| sparse-deserialize | 2812270.00 / 6.93 | 2800293.00 / 6.93 | 2281787.00 / 4.73 |
| dense-union | 6480762.00 / 5.29 | 6107216.00 / 5.29 | 6627835.00 / 5.42 |
| dense-intersection | 5341838.00 / 6.69 | 4866789.00 / 5.22 | 5800892.00 / 5.23 |
| mixed-serialize | 1093337.00 / 5.35 | 1117460.00 / 5.35 | 1831320.00 / 5.09 |
| hot_hit | 19.31 / 1.81 | 17.61 / 1.82 | 15.81 / 2.47 |
| zipf_churn | 48.73 / 1.82 | 48.26 / 1.81 | 76.51 / 2.73 |
| put_evict | 32.07 / 1.81 | 31.96 / 1.82 | 54.99 / 2.62 |

### Regression checks

The same schedule covered OrderedMap, ICO PNG decoding, gzip level 1, Brotli web quality 6, long combining runs and CommonMark.
The initial 24 pairs showed drops above 2% for OrderedMap, gzip and Brotli. We retained all pairs and added 72 for OrderedMap and 24 each for gzip and Brotli.
The gzip and Brotli executables were byte-identical between compilers. Brotli's apparent slowdown is consistent with measurement noise.
No guard's one-sided 95% upper bound on A/B was below 1/1.02. The intervals remain too wide to rule out small effects.

| Guard | Pairs | A median ms | B median ms | Speedup | LB95 | UB95 |
|---|---:|---:|---:|---:|---:|---:|
| OrderedMap | 96 | 68.670 | 68.518 | 0.981× | 0.948× | 1.015× |
| ico | 24 | 23.550 | 23.754 | 0.999× | 0.960× | 1.040× |
| gzip | 48 | 23.306 | 23.005 | 0.999× | 0.969× | 1.029× |
| web | 48 | 18.564 | 18.926 | 0.975× | 0.939× | 1.012× |
| long | 24 | 324.209 | 328.423 | 1.029× | 0.974× | 1.088× |
| common | 24 | 30.275 | 28.943 | 1.045× | 0.998× | 1.094× |

## flate 0.1.10

Level 1 uses four-byte keys and indexes token starts. An overlapping
64-bit store commits complete bytes of each token. A partial byte
remains in the bit buffer. Gzip combines the stored prefix copy with
four independent CRC lanes and checks any remaining output at the
trailer. The CRC table still takes 16 KiB per active thread.

### Method

Old is `bc3160e4` (flate 0.1.9). Both native release builds use Pion
`1c9c44f7`, png 0.1.3 and ico 0.1.2 on a shared Linux x86-64 Ryzen 7
PRO 8845HS. The [workloads and byte counts](#png-013-and-flate-018)
are unchanged. Rust 1.100.0 uses flate2 1.1.11 with the Rust backend,
adler2 2.0.1 and image 0.25.10 for ICO. Go is 1.24.4. The IDAT
diagnostic uses only the two Pion builds. The image rows measure
the workspace dependency graph.

Each workload ran under `flock ~/.cache/shelf/.bench-cpu.lock taskset -c 9`
with one warmup and 31 rotating, strictly interleaved rounds of
`scripts/bench_compare.py`. Every stdout SHA-256 matched in every round.
Times include process startup. Δ compares the two Pion medians. Ref/new
divides the Rust median (Go for PNG) by the new median. Paired GM uses
the geometric mean of within-round ratios. For each pair let
`z = ln(reference time / new time)`. LB95 is the one-sided Student-t
lower bound `exp(mean(z) - 1.697260887 × sample_sd(z) / sqrt(31))`.
The last column uses old Pion as reference. A bound below one leaves a
lead unproven. These are per-workload bounds without a multiple-testing
adjustment.

### Wall-clock medians

| Workload | Old ms | New ms | Δ | Rust ms | Go ms | Ref/new | Paired GM | LB95 | Old/new LB95 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| gzip mixed ×10 | 22.68 | 21.88 | -3.5% | 27.84 | 45.65 | 1.272× | 1.245× | 1.190 | 0.963 |
| gzip L1 ×6 | 28.76 | 25.29 | -12.0% | 28.10 | 46.78 | 1.111× | 1.121× | 1.063 | 1.102 |
| gzip L6 ×4 | 36.58 | 38.12 | +4.2% | 52.70 | 77.20 | 1.382× | 1.386× | 1.335 | 0.939 |
| CRC + Adler ×32 | 34.50 | 34.72 | +0.7% | 27.90 | 30.13 | 0.803× | 0.796× | 0.774 | 0.965 |
| gzip entropy ×8 | 27.50 | 26.02 | -5.4% | 25.89 | 45.14 | 0.995× | 1.042× | 1.005 | 1.068 |
| gzip html ×8 | 46.37 | 45.86 | -1.1% | 58.90 | 136.40 | 1.284× | 1.298× | 1.273 | 0.989 |
| gzip json ×8 | 82.59 | 79.24 | -4.1% | 97.77 | 230.63 | 1.234× | 1.213× | 1.185 | 1.002 |
| gzip source ×8 | 73.50 | 69.78 | -5.1% | 83.22 | 197.48 | 1.192× | 1.229× | 1.198 | 1.029 |
| gzip text ×8 | 60.81 | 60.89 | +0.1% | 77.94 | 163.97 | 1.280× | 1.246× | 1.197 | 0.912 |
| gzip big16 ×2 | 82.28 | 79.81 | -3.0% | 96.16 | 201.18 | 1.205× | 1.158× | 1.125 | 0.988 |
| ICO PNG ×2400 | 28.18 | 27.32 | -3.1% | 30.48 | — | 1.116× | 1.130× | 1.060 | 1.011 |
| IDAT ×2400 | 19.46 | 19.57 | +0.6% | — | — | — | — | — | 0.978 |
| PNG RGBA8 ×50 | 57.83 | 57.48 | -0.6% | — | 108.65 | 1.890× | 1.860× | 1.811 | 0.962 |
| PNG palette ×50 | 31.77 | 31.84 | +0.2% | — | 64.24 | 2.017× | 2.039× | 1.994 | 0.995 |
| PNG RGBA16 ×30 | 218.52 | 236.90 | +8.4% | — | 521.71 | 2.202× | 2.207× | 2.100 | 0.908 |
| PNG Adam7 ×30 | 151.42 | 160.07 | +5.7% | — | 270.03 | 1.687× | 1.776× | 1.661 | 0.912 |
| PNG gray ×50 | 61.62 | 65.47 | +6.2% | — | 98.69 | 1.507× | 1.471× | 1.367 | 0.866 |
| PNG encode ×10 | 95.99 | 97.77 | +1.8% | — | 169.53 | 1.734× | 1.653× | 1.525 | 0.908 |

Level 1 took 12.0% less time and led Rust by both measures.
High-entropy decode improved by 5.4% over 0.1.9. Its paired estimate
cleared one narrowly, while its median was 0.13 ms slower than Rust.
CRC + Adler still trailed Rust on both wall and CPU time. Rust's
crc32fast can use carry-less multiplication on this host. The Pion
implementation uses scalar loads and table lookups.

The largest increases over the old wall medians were PNG RGBA16
(+8.4%), grayscale (+6.2%) and Adam7 (+5.7%). Grayscale CPU medians were
53.26 and 53.27 ms. A separate 31-round comparison with three variants
of the dynamic decoder gave the following old/new wall medians and
paired lower bounds. It used the same inputs, pinning and checks.
The main results above retain the original measurements.

| Workload | Old ms | New ms | Old/new LB95 |
|---|---:|---:|---:|
| gzip json | 79.97 | 74.36 | 1.007 |
| gzip source | 76.32 | 70.22 | 1.021 |
| gzip text | 67.78 | 67.10 | 0.963 |
| PNG RGBA16 | 208.61 | 209.65 | 0.952 |
| PNG Adam7 | 122.66 | 124.43 | 0.976 |

Disabling the second lookup reuse or the inline 9–16 byte copies
raised RGBA16 to 237.78 or 238.21 ms respectively. Disabling both
gave 232.31 ms. A separate 31-round level 6 comparison measured
49.89 ms old and 47.22 ms new (old/new LB95 1.013). These variations
on a shared host leave some regressions unresolved.

<details><summary>Child CPU medians and paired bounds</summary>

Child CPU time sums user and system time from resource usage deltas
around each invocation, including the measurement helper.

| Workload | Old ms | New ms | Δ | Rust ms | Go ms | Ref/new | Paired GM | LB95 | Old/new LB95 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| gzip mixed ×10 | 19.06 | 19.08 | +0.1% | 24.09 | 42.03 | 1.263× | 1.236× | 1.187 | 0.968 |
| gzip L1 ×6 | 26.04 | 23.09 | -11.4% | 25.98 | 41.77 | 1.125× | 1.124× | 1.091 | 1.110 |
| gzip L6 ×4 | 35.86 | 37.06 | +3.3% | 51.81 | 76.48 | 1.398× | 1.404× | 1.365 | 0.964 |
| CRC + Adler ×32 | 33.36 | 33.35 | -0.1% | 26.70 | 28.99 | 0.801× | 0.802× | 0.783 | 0.977 |
| gzip entropy ×8 | 26.91 | 25.44 | -5.4% | 25.22 | 44.43 | 0.991× | 1.041× | 1.003 | 1.069 |
| gzip html ×8 | 45.92 | 45.29 | -1.4% | 58.42 | 135.64 | 1.290× | 1.296× | 1.271 | 0.990 |
| gzip json ×8 | 80.15 | 78.07 | -2.6% | 96.89 | 229.41 | 1.241× | 1.215× | 1.191 | 1.007 |
| gzip source ×8 | 72.39 | 68.25 | -5.7% | 82.49 | 196.70 | 1.209× | 1.233× | 1.207 | 1.040 |
| gzip text ×8 | 60.01 | 60.38 | +0.6% | 76.92 | 163.40 | 1.274× | 1.239× | 1.191 | 0.913 |
| gzip big16 ×2 | 81.11 | 78.76 | -2.9% | 95.44 | 200.47 | 1.212× | 1.157× | 1.124 | 0.984 |
| ICO PNG ×2400 | 24.56 | 23.98 | -2.4% | 27.48 | — | 1.146× | 1.123× | 1.090 | 1.003 |
| IDAT ×2400 | 17.44 | 16.81 | -3.7% | — | — | — | — | — | 0.996 |
| PNG RGBA8 ×50 | 57.34 | 57.05 | -0.5% | — | 107.93 | 1.892× | 1.867× | 1.818 | 0.961 |
| PNG palette ×50 | 31.39 | 31.40 | +0.0% | — | 63.74 | 2.030× | 2.049× | 2.003 | 0.995 |
| PNG RGBA16 ×30 | 212.17 | 230.81 | +8.8% | — | 511.10 | 2.214× | 2.205× | 2.117 | 0.914 |
| PNG Adam7 ×30 | 142.86 | 147.63 | +3.3% | — | 256.58 | 1.738× | 1.779× | 1.719 | 0.949 |
| PNG gray ×50 | 53.26 | 53.27 | +0.0% | — | 82.80 | 1.554× | 1.579× | 1.547 | 0.980 |
| PNG encode ×10 | 88.32 | 87.21 | -1.3% | — | 153.50 | 1.760× | 1.731× | 1.700 | 0.975 |

</details>

<details><summary>Wall-clock distribution, throughput and memory</summary>

Each cell gives min ms / p95 ms / MB per second / peak RSS in MiB.

| Workload | Old | New | Rust | Go | SHA-256 prefix |
|---|---:|---:|---:|---:|---|
| gzip mixed ×10 | 16.09 / 27.57 / 924.5 / 5.81 | 16.93 / 27.32 / 958.3 / 5.81 | 20.17 / 32.37 / 753.4 / 7.65 | 26.21 / 55.45 / 459.4 / 10.51 | `6c4fcdae9eaa30bc` |
| gzip L1 ×6 | 21.83 / 40.39 / 437.6 / 6.81 | 18.21 / 33.27 / 497.5 / 6.81 | 20.18 / 35.96 / 447.8 / 6.99 | 34.23 / 62.11 / 269.0 / 12.52 | `943acce11c58562b` |
| gzip L6 ×4 | 26.66 / 49.51 / 229.3 / 7.07 | 29.37 / 54.99 / 220.1 / 6.99 | 39.92 / 70.26 / 159.2 / 7.04 | 48.32 / 105.34 / 108.7 / 12.32 | `850250c463598a4e` |
| CRC + Adler ×32 | 28.49 / 39.03 / 1945.3 / 3.69 | 30.87 / 38.15 / 1932.6 / 3.69 | 23.34 / 31.25 / 2405.6 / 4.21 | 26.14 / 36.10 / 2227.0 / 5.71 | `4b367f57c0b62d30` |
| gzip entropy ×8 | 19.91 / 33.64 / 1220.3 / 15.53 | 16.63 / 30.88 / 1289.4 / 15.53 | 17.63 / 34.13 / 1296.0 / 18.34 | 26.75 / 69.35 / 743.4 / 24.38 | `e6b18684877bbbcd` |
| gzip html ×8 | 40.28 / 58.54 / 723.6 / 12.31 | 40.26 / 59.42 / 731.6 / 12.46 | 52.85 / 70.33 / 569.7 / 21.04 | 114.24 / 166.25 / 246.0 / 20.05 | `8ef9b90ade544cf4` |
| gzip json ×8 | 71.14 / 92.85 / 406.3 / 10.95 | 68.16 / 91.71 / 423.4 / 10.95 | 83.63 / 105.05 / 343.2 / 15.64 | 194.38 / 259.51 / 145.5 / 20.05 | `331e5031705d9ff5` |
| gzip source ×8 | 64.74 / 82.28 / 456.5 / 10.82 | 57.76 / 80.53 / 480.8 / 12.67 | 70.91 / 95.01 / 403.2 / 17.58 | 168.93 / 245.45 / 169.9 / 20.16 | `0a01a92305253675` |
| gzip text ×8 | 53.94 / 68.63 / 246.8 / 8.29 | 55.56 / 93.79 / 246.5 / 6.35 | 65.11 / 102.48 / 192.6 / 7.07 | 140.13 / 217.40 / 91.5 / 12.22 | `db0e69fd7d9670dc` |
| gzip big16 ×2 | 69.58 / 114.40 / 407.8 / 40.95 | 63.79 / 119.02 / 420.4 / 39.09 | 77.53 / 121.08 / 348.9 / 43.98 | 156.88 / 273.50 / 166.8 / 68.45 | `62336fe915607e76` |
| ICO PNG ×2400 | 24.14 / 66.44 / 56.0 / 1.84 | 17.70 / 41.44 / 57.8 / 1.84 | 26.69 / 44.22 / 51.8 / 2.35 | — | `1c36e9d46fe44582` |
| IDAT ×2400 | 15.50 / 32.26 / 509.1 / 1.74 | 16.20 / 27.10 / 506.3 / 1.74 | — | — | `8f27495c31ceda39` |
| PNG RGBA8 ×50 | 52.40 / 65.44 / 906.6 / 6.60 | 53.74 / 70.53 / 912.1 / 6.56 | — | 96.14 / 127.52 / 482.6 / 8.55 | `8666524c93553050` |
| PNG palette ×50 | 30.58 / 37.55 / 1650.1 / 5.94 | 30.24 / 35.51 / 1646.6 / 5.93 | — | 60.17 / 77.59 / 816.2 / 8.57 | `4d3c45976880ef2d` |
| PNG RGBA16 ×30 | 167.72 / 285.12 / 144.0 / 5.24 | 162.30 / 313.93 / 132.8 / 5.23 | — | 384.85 / 709.22 / 60.3 / 16.51 | `800c70899c312e2d` |
| PNG Adam7 ×30 | 124.54 / 249.75 / 207.7 / 5.36 | 133.29 / 218.41 / 196.5 / 5.36 | — | 210.62 / 550.12 / 116.5 / 9.15 | `8666524c93553050` |
| PNG gray ×50 | 50.49 / 98.82 / 850.8 / 5.96 | 49.90 / 104.38 / 800.8 / 5.96 | — | 80.59 / 156.97 / 531.2 / 8.36 | `4443c1ab08587854` |
| PNG encode ×10 | 84.40 / 144.79 / 109.2 / 5.74 | 80.66 / 152.91 / 107.3 / 5.76 | — | 133.23 / 231.00 / 61.9 / 8.40 | `e1c837289c3a0ec5` |

</details>

### Level 1 gzip output bytes

All seven inputs were compressed at levels 1 and 6 by both Pion builds,
Rust and Go. Python, new Pion, Rust and Go decoded each stream back to
the original bytes. Level 6 output was byte-identical between Pion
builds on all seven inputs (77,754 bytes for mixed).

| Input | Old | New | Δ | Rust | Go |
|---|---:|---:|---:|---:|---:|
| mixed | 102,743 | 93,848 | -8.7% | 120,956 | 99,513 |
| big16 | 6,635,084 | 6,193,459 | -6.7% | 6,475,726 | 6,084,011 |
| entropy | 4,194,647 | 4,194,647 | +0.0% | 4,198,204 | 4,194,652 |
| html | 923,368 | 837,376 | -9.3% | 809,300 | 837,906 |
| json | 1,563,166 | 1,418,952 | -9.2% | 1,479,578 | 1,415,978 |
| source | 1,449,170 | 1,382,639 | -4.6% | 1,539,470 | 1,348,251 |
| text | 1,188,773 | 1,057,648 | -11.0% | 1,118,624 | 1,053,570 |
