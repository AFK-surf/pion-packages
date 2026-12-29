# Working on `AFK-surf/pion-packages` (for agents)

`pion-packages` 是 Pion 生态标准外包与社区包的统一 Monorepo 及内置 Git-Index Registry。所有在本仓库中移植、开发、验收和发布包的 agent 必须严格遵守以下铁律。

## 1. 生态移植铁律（Non-Negotiable）

### 1.1 先写测试（Red → Green）
每个包必须分两阶段验证（推荐拆分为独立提交或明确的两阶段日志证据）。
1. **Red 阶段**：先按下述来源规则准备测试与公开 API 桩代码（占位实现），运行 `pionc check --json` 确认**编译通过**，再运行 `pionc test --json` 确认未实现前测试明确 **FAIL**。严禁先写实现再补测，严禁删减或弱化已选定的测试用例。
2. **Green 阶段**：按下述来源规则用最适合 Pion 的方式实现，直至所有测试 100% 通过。
   - **许可兼容的宽松上游**（如 MIT / Apache-2.0 / BSD / ISC / Zlib / CC0）：Red 阶段完整移植许可兼容的上游官方 spec / compliance / unit 测试套件和测试向量，Green 阶段通读上游参考源码后实现。
   - **协议或许可证冲突的上游**（如 GPL / AGPL / 强 Copyleft、私有专有实现、许可来源不明或含不兼容来源的二次移植）：严禁查阅、复制或移植其原始实现源码及测试代码。优先严格依据无协议冲突的公开标准与规范文档从零实现（如 RFC、ISO / ITU / W3C 公开规范，以及可使用的公开论文或已过期专利文档），用公开标准一致性向量或自制合成夹具完成 Red → Green。缺少完整公开规范、相关行为仅见于私有或协议冲突实现时，必须执行双室 Cleanroom（洁净室）：
     - **规格室**：在独立会话中整理公开规范与公开勘误，按需通过外部独立参考二进制黑盒观察输入输出。仅交付原创语义规格、合成夹具及其期望输出 SHA-256，严禁向实现室传递上游源码、注释或实现标识符片段。
     - **实现室**：使用全新隔离会话，不接触协议冲突上游的源码、测试、原始变更记录或衍生移植实现。仅依据公开标准和规格室交付物完成纯 Pion 实现，先用公开标准向量或合成夹具验证 Red（FAIL），再验证 Green（100% PASS）。
   - 零分配热路径优先；
   - 合理使用 `val struct`、`FixedArray[T]`、`Bytes`、`StringBuilder` 与 `mut` 参数；
   - 显式 `Result[T, E]` / `Option[T]` 错误处理，不滥用 `panic`；
   - 纯算法/数据结构/协议解析包**不依赖 `World`**，对外暴露的类型尽可能为不可变 `Send` 值。

**公开标准与双室 Cleanroom 验收**要求在 PR 与包内提供以下证据：

- **来源声明（Provenance）**列出依据的公开标准与文档，确认规格与实现过程均未接触协议冲突的源码和测试。采用双室 Cleanroom 时，说明两室的会话隔离边界及交付物。
- **许可与声明**写入包内 `pion.toml` 的 `license` 和包内 `THIRD_PARTY_NOTICES.md`，并在 PR 中引用。
- **相似度静态巡检**由独立于实现室的审查方检查源码、注释与标识符。巡检在隔离环境执行，仅报告结果，严禁向开发会话回传冲突来源的片段。

### 1.2 双端验证（Native + Wasm32）
每个纯 Pion 包在验收前必须同时通过：
- **Native**：
  - `pionc fmt --check <pkg>`
  - `pionc check --json <pkg>`
  - `pionc test --json <pkg>`
- **WebAssembly**：
  - `pionc build --target wasm32` 编译检查通过（零错误；纯库包应提供可编译的 wasm32 入口或烟雾检查入口）。

### 1.3 客观头对头 Benchmark
- 每个包在 `packages/<name>/bench/` 下提供与上游参考实现（Rust `--release` / Go / C `-O2`/`-O3` / Node.js 等）**同机、同真实输入**的基准对比。
- 统一通过根目录 `scripts/bench_compare.py` 运行（至少 `--warmup 1 --rounds 5`，严格交替轮转顺序）。
- **强制 stdout SHA-256 逐字节一致校验**：所有参与对比的实现必须输出完全一致的 stdout 字节流；任何哈希不一致视为基准无效，必须立即修到一致，禁止输出伪造或跳过校验的榜单。
- **协议或许可证冲突的参考实现**：同机头对头基准及 stdout SHA-256 一致性校验仅允许由基准脚本黑盒调用系统或容器中已安装的外部独立命令行二进制。严禁为对比读取参考源码、链接参考库、提交或随包分发参考二进制。
- 报告中位数（ms）、min、p95、吞吐（MB/s 或 ns/op）、峰值 RSS 与相对基线倍率。**如实记录领先与落后项**，禁止挑拣有利输入或隐瞒弱项，并将汇总同步到根目录 `BENCHMARKS.md`。
- **纯数据包**（如 `folio_cmaps`/`folio_std14`/`tzdb`/`unicode_*`/`pinyin`）以下列四项替代跨语言吞吐头对头基准：查找微基准、`.rodata` 与 Wasm32 体积增量探针、可复现生成器 `--check`（接入 CI）、数据再分发许可核验（写入 `pion.toml` `license` 与 `THIRD_PARTY_NOTICES.md`）。超过 256 KiB 的 `.pion` 文件须登记到 `scripts/check_data_packages.py`（数据表或上游测试向量，带体积上限），禁止把测试语料写成 `.pion` 绕过夹具预算。

### 1.4 内置 Git-Index Registry
- 每个通过验收的包必须在 `index/<name>.toml` 注册，格式严格遵循 `AFK-surf/pion` `SPEC.md` §6：
  ```toml
  name = "<name>"
  version = "0.1.0"
  git = "https://github.com/AFK-surf/pion-packages.git"
  rev = "<commit-sha>" # 或 tag = "<name>-v0.1.0"（tag / rev / branch 至多选其一）
  subdir = "packages/<name>"
  ```
- 注册后必须实测下游项目可通过：
  ```sh
  pionc add <name> --registry https://github.com/AFK-surf/pion-packages.git
  ```
  正常解析、写入 `pion.lock` 并通过 `pionc check`。
- 升级 `PION_REV` 时须对现行标签跑 `python3 scripts/check_released_tags.py`：包从自己的发版提交取依赖，依赖修好后，没改源码的下游包也可能要重新发版。提 PR 前和打完标签后各跑一次。
- 升钉 `PION_REV` 提 PR 前须先在 `main` 触发 `ci.yml` `workflow_dispatch` 预热新编译器 CAS：`gh workflow run ci.yml -R AFK-surf/pion-packages --ref main -f pion_rev=<40-hex-SHA> -f toolchain_sha256='linux-x86_64 <64-hex-sha256>'`；若 `main` 尚无法用新编译器编译任何包，可给 PR 加 `ci:allow-cold-cas` 标签逃生。
- 发版集成（新增 / 升级 `index/<name>.toml`）时同一提交内必须执行 `python3 scripts/gen_catalog.py` 重新生成根目录 `catalog.json`（新包请同时在脚本 `PACKAGE_META` 中补齐 `category` / `summary` / `keywords`），并以 `python3 scripts/gen_catalog.py --check` 确认一致。

### 1.5 零 worktree 污染
- 遵循 Pion 全局内容寻址缓存（`$PION_CACHE_DIR`，默认 `~/.cache/pion/cas`），严禁在仓库树内生成或提交 `target/`、`_build/`、临时二进制或基准缓存文件。
- 所有验证步骤结束后，`git status --ignored` 与 `git status --porcelain` 必须保持完全干净。

### 1.6 原生代码边界
- `packages/crypto_accel` 是唯一允许链接 C 源码的包。无状态 SIMD 内核只能列在具体受支持的原生 `[link.<target>]` 节中。通用链接节和 Wasm32 使用纯 Pion 路径。
- Publicly exported protocols and modules (`share-2`, `BlindReplica`, `seep_mailbox`, etc.) have external consumers outside this repository; never delete them solely because they have no in-repo callers.

### 1.7 Folio 包组（`packages/folio*` 及 `jpeg` / `jpeg2000` / `ccitt` / `jbig2` / `sparse_strip`）
- **`red/` 目录**：`packages/<name>/red/` 是不属于根 workspace 的独立包（依赖 `..`），存放实现前必须 **FAIL** 的 Red 测试；根目录 `pionc test` 不运行它，`pionc fmt --check .` 仍覆盖它。
- **门禁**：`sh scripts/check_folio_red.sh` 要求每个 red 包可编译、每条 red 测试 `ok` 为 `false`，且实际运行的测试 ID 与 `scripts/folio_red_expected.txt` 完全一致（改名、增删都会被拦下）。
- **毕业**：实现让某条 red 测试通过后，同一提交内把它移入包内 `*_test.pion`、删除 `scripts/folio_red_expected.txt` 中对应行；`red/` 清空后删除该目录。严禁为了保持 Red 而弱化断言，也严禁让已通过的测试留在 `red/`。
- **浮点常量写位模式**：Folio 包组中的浮点常量一律写成 IEEE 754 位模式（`Double::from_bits(0x3FF0000000000000L)`，注释写出数值），不写十进制字面量；测试比较用 `to_bits()`。
- **依赖只向外流**：Folio 包组及其 `red/`、`wasm_smoke/` 只允许依赖本仓 `packages/` 内的包，严禁依赖 `AFK-surf/invar` 或任何仓外来源；包间方向以 `scripts/check_folio_deps.py` 的白名单为准（如 `folio_syntax` 仅依赖 `flate` + `crypto`，`folio_text` 的依赖闭包不含图像解码、光栅与 ICC 包）。改依赖方向须同步改该脚本。

### 1.8 Lean 证明
- 有证明的函数在 `proofs/Models/<Pkg>.lean` 有一份手写模型。改这类函数时同一提交内同步改模型，`proofs/Ref/<Pkg>.lean` 证明两者一致，`proofs.yml` 会检查。不得为了证明在 Pion 源码里加标注或改写程序。细则见 `proofs/README.md`。

## 2. 仓库结构

```text
pion.toml               # 根 [workspace] 与 [registry] 清单
AGENTS.md               # 本文件（生态移植与验收铁律）
CLAUDE.md               # @AGENTS.md
README.md               # 项目说明、使用方式与包清单
BENCHMARKS.md           # 跨语言头对头基准总榜
catalog.json            # 机器可读包目录（由 scripts/gen_catalog.py 生成，勿手改）
index/<name>.toml       # Git-Index Registry 条目（遵循 pion SPEC.md §6）
packages/<name>/        # 独立 Pion 包（含 pion.toml, src/, *_test.pion, bench/）
scripts/verify.sh       # 统一快检脚本（fmt / check / test / git status）
scripts/bench_compare.py# 零依赖 Python 3 头对头基准与 SHA-256 校验框架
scripts/gen_catalog.py  # 零依赖 Python 3 catalog.json 生成 / 校验与 skill 速查表输出
scripts/check_fixture_budget.py # 包内测试夹具体积预算门禁
scripts/check_data_packages.py  # 超过 256 KiB 的 `.pion` 文件须登记为受审数据表或测试向量（`--self-test` 自测）
scripts/check_path_deps.py      # 包清单依赖一律 `{ path = "../<pkg>" }` 或标准库 `{ std = true }`，禁 `workspace = true`/`git`/`package =`（否则下游根 pin 统一失效；`--self-test` 自测）
scripts/check_folio_deps.py     # Folio 包组依赖方向与零 invar / 零仓外依赖门禁
scripts/check_index_compat.py   # 注册表一致性：各包发版时所依赖的版本与 index 现行版本须兼容（既有不一致见只减不增的 `scripts/index_compat_baseline.txt`）、共享大依赖的一族包须同一提交发版（`--self-test` 自测）
scripts/check_released_tags.py   # 用 `PIONC` 检查索引里每个包的现行标签（连同其依赖）能否编译；标签尚未创建的读 HEAD（需先 `git fetch origin --tags`；CI 不跑）
scripts/check_release_asserts.py # `--release` 会整句剥离 `debug_assert`：`quic`/`iroh_endpoint`/`iroh_relay`/`tls13` 的测试禁用它，改写 `if !(cond) { panic("msg") }`（CI 另跑这四包的 `pionc test --release`）；其余包禁在其中写可见副作用（存量见只减不增的 `scripts/release_asserts_baseline.txt`；`--self-test` 自测）
scripts/check_folio_red.sh      # Folio red 测试门禁（判定逻辑 scripts/folio_red_verdict.py，ID 清单 scripts/folio_red_expected.txt）
```

## 3. 常用验证命令

```sh
sh scripts/verify.sh                     # 全仓快检（fmt / check / test / clean worktree）
sh scripts/verify.sh packages/<name>     # 单包快检
bash proofs/run_proofs.sh <name>         # Lean 证明（环境见 proofs/README.md）
python3 scripts/bench_compare.py --help  # 查看头对头基准框架参数
python3 scripts/gen_catalog.py           # 重新生成 catalog.json（--check 校验一致，--skill-md 输出分组速查表）
python3 scripts/check_folio_deps.py      # Folio 包组依赖方向检查
sh scripts/check_folio_red.sh            # Folio red 测试门禁（需 PIONC 或 PATH 中的 pionc）
python3 scripts/test_folio_checks.py     # 上述两个门禁判定逻辑的回归测试
```

## 4. 文档与数据化维护约束

- 需要新增的结构化文档数据统一放在 `docs/data/`。已有目录和原始报告直接引用，同一事实只录入一次。
- 各域在 `scripts/doc_views/<scope>.py` 声明数据源、校验、渲染及独占输出。用 `python3 -B scripts/docs.py --write --scope <scope>` 更新生成区，再运行 `python3 -B scripts/docs.py --check` 离线快检。
- 基准、验证和审计更新写入数据源，禁止手写追加 Wave、Track 或按日期排列的跑分流水。保留复现入口、失败项和原始证据。
