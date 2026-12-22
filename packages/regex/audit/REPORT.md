# `packages/regex` 红队审计报告

<!-- docs:begin:audit_reports -->
**Historical audit** · [Report at the source commit](https://github.com/AFK-surf/pion-packages/blob/8bcc1542de1d596eb613f1315722947586a76b39/packages/regex/audit/REPORT.md) · Audited revision: `434b412`

- Findings by severity: p0: 3, p1: 12, p2: 7. Recorded status: unspecified: 22.
- Disposition: no later disposition recorded for 22 findings at the audited revision (see body)
- Recorded review rounds: 0
<!-- docs:end:audit_reports -->

- 被审版本：`origin/feat/pkg-regex` `434b412`（只读，未改 `src/`、测试、`bench/`）
- 对照：Rust `regex =1.11.1`（`--release`；`Cargo.lock` 锁定 `regex-automata 0.4.19` / `regex-syntax 0.8.12`）
- 一键复现：`sh packages/regex/audit/run_audit.sh`（全量约 8 分钟；`--quick` 约 2 分钟）。产物全部写到 `$AUDIT_OUT`（默认 `/private/tmp/pion-regex-audit`），工作树保持干净
- 单跑红队测试：`pionc test -p regex_audit packages/regex/audit`（16 个红测试当前全部 FAIL，5 个对照测试全部 PASS）

## 结论

**不能宣称与 Rust `regex` 语义等价，也不能宣称 `--release` 可用、对任意输入线性且接近 Rust 速度。**

1. `--release` 构建下 `captures()` / `captures_at()` 对不匹配的输入返回 `Some(垃圾)`，原生直接 SIGSEGV（差分用例 43% 崩溃）。根因是 `pionc` 的发布版误编译，触发条件是本包 `Prefilter::None` 这个变体名。包自带的测试和基准都只跑 debug 或绕开了这个 API，所以没发现。
2. Unicode `\b` / `\B` 会在多字节字符**中间**报告空匹配，`replace_all` / `split` 因此输出非法 UTF-8。
3. 与 Rust 的语义分歧覆盖迭代、锚点、优先级、字符类、Unicode 表与大小写折叠，差分 51,805 例中 18,276 例不一致（大头是可归因的少数几个根因，见 §1）。
4. 编译期 DoS：一个 80 KB 的 `[aaaa…]` 要编译 **30 s**（Rust 20 ms）；`[` 嵌套绕过 `nest_limit`。
5. 运行期性能断崖：只要模式含 `\b`/`\B`、Unicode `\w` 或需要非 One-Pass 捕获，Pion 就落到 PikeVM，比 Rust 慢 **86–637 倍**；含 `\b` 的 200 条 `RegexSet` 超时（>60 s，Rust 2.0 s）。自带 `bench/` 四项负载全是纯 ASCII、无 `\b`、One-Pass 友好的日志，恰好避开了这些断崖。

| 级别 | 编号 | 铁证 | 关键数字 |
|---|---|---|---|
| **P0** | P0-1 | `--release` 下 `captures`/`captures_at` 把 `None` 返回成 `Some(垃圾)`，原生取值即 SIGSEGV | curated 8,783 例中 3,799 例崩溃（原生）/ 输出错误（wasm32）；fuzz 20,000 例中 7,585 例 |
| **P0** | P0-2 | Unicode `\b`/`\B` 在码点中间报空匹配，替换后产出非法 UTF-8 | `\B` 替换 `"k🚀1x"` → `k\xF0[]\x9F\x9A[]\x801[]x`；差分中 320 例 `find_iter` 切在码点中间（含 P1-8） |
| **P0** | B1 | 字符类项数二次方编译（迭代快排遇重复键退化）| `[a×80000]` **30.7 s** vs Rust 0.02 s；`[` 嵌套 2 万层 1.8 s，20 万层超时 |
| **P1** | P1-1 | 紧贴上一个匹配的空匹配没有跳过（`find_iter`/`captures_iter`/`replace_all`/`split`） | 差分 3,383 例；`a*` 替换 `baaac` 得 `-b--c-`，Rust `-b-c-` |
| **P1** | P1-2 | `(?m)$` 在 `\n` 之前的空匹配永远找不到（DFA 路径） | `(?m)$` 替换 `"ab\ncd"` 得 `ab\ncd;`，Rust `ab;\ncd;` |
| **P1** | P1-3 | 可空循环体的 leftmost-first 优先级与空迭代捕获与 Rust 不同 | `(\|a)*` on `aa`：Rust `0-0`，Pion `0-2`；`(a*)*` on `""` 组 1：Rust `0-0`，Pion `None` |
| **P1** | P1-4 | 字符类集合运算 `&&` `--` `~~` 与嵌套类 `[[a]]` 被静默当成字面量 | `[a-c&&b]` 匹配 `a`；`[[a]]` 不匹配 `a` |
| **P1** | P1-5 | `[` 嵌套不计入 `nest_limit` | 300 层 `[` 编译通过（Rust 报嵌套超限） |
| **P1** | P1-6 | `(?i)` 大小写折叠缺 Unicode 等价类 | `(?i)k` 不匹配 `K`（开尔文）、`(?i)s` 不匹配 `ſ`、`(?i)σ` 不匹配 `ς`、`ǅ` 系列 |
| **P1** | P1-7 | Unicode 属性/Perl 类表不完整 | `\w` 不含 `ﬀ`/`K`，`\pN` 不含 `①`，`\p{Lu}` 不含 `İ`，`\p{Ll}` 不含 `ſ`/`ı` |
| **P1** | P1-8 | `(?-u)` 可匹配非法 UTF-8 的类在 `String` 上被接受，匹配切开码点 | `(?-u).` on `中` → `0-1,1-2,2-3`；Rust 编译期拒绝 |
| **P1** | B2 | Unicode `\b` 每次判定都重建并快排整张 `\w` 表 | `\bword\b` **637×**，`\b\w+\b` **220×**，带 `\b` 的捕获 **166×** |
| **P1** | B3 | 非 One-Pass 捕获每次调用都按 NFA 状态数初始化 PikeVM | `(\w+?)(o\|ox)( ?)` **86×**（Unicode `\w`）/ 12×（ASCII 类） |
| **P1** | B4 | 含 `\b` 的 `RegexSet` 整体退到 PikeVM | 16 条规则 **140×**；200/500 条 **超时 >60 s**（Rust 2.0 s / 6.8 s） |
| P1 | B5 | `$` 结尾的模式没有反向/后缀优化，DFA 缓存反复抖动 | `(?:0\|1)*1(?:0\|1){30}$` on 2 MB：1.42 s vs Rust ≈0 |
| P2 | P2-1 | Rust 拒绝、Pion 接受的模式 | `\Q`、`[\w-a]`、`(?x)[ ]` |
| P2 | P2-2 | 重复空表达式/纯断言被拒（Rust 接受） | `^*`、`\b{2}`、`(?:$)+`、`(?:)*`；差分 13,191 例 |
| P2 | P2-3 | 替换模板 `${}` 原样输出（Rust 展开为空） | 145 例 |
| P2 | P2-4 | 编译期内存放大：拒绝重复炸弹前先展开 | `((a{100}){100}){100}` 94 MiB vs 14.6 MiB；`[\s\S]{20000}` 编译通过占 126 MiB（Rust 拒绝） |
| P2 | P2-5 | 递归下降解析/编译：Wasm32 嵌套约 500 层即栈溢出 | `nest_limit` 调到 1e6 时 600 层 `(` 在 wasm32 `RangeError`；Rust 2 万层正常 |
| P2 | P2-6 | `(a){0}` 捕获组计数 | Rust 1.11.1 报 1 组（丢掉 `{0}` 里的组），Pion 报 2 组；属 Rust 怪癖，记录不判错 |
| P2 | B6 | 自带 `bench/` 不具代表性 | 4 项全是 ASCII 日志、无 `\b`、One-Pass 捕获、ReDoS 项被进程启动与编译主导；且只调 `captures_slots_at`，绕开了 P0-1 |

## 需要指挥官决定的事

- **P0-1 根因在编译器，不在本包算法。** 最小复现 `audit/compiler_repro/`（两个 30 行的包）：一个包里只要声明了名为 `None` 的枚举变体，下游包在 `--release` 下收到的 `Option[堆结构体]` 的 `None` 就变成 `Some`。本包可以立刻绕过（把 `Prefilter::None` 改名，例如 `Prefilter::NoPrefilter`），但 `pionc` 本身的缺陷需要交给维护编译器的会话修。
- 是否要求 `(?-u)` 与 Rust 一样在 `String` 上编译期拒绝（P1-8），还是把 Pion 的 `String` 明确定义为字节串并在 README 声明偏离——这是 API 语义选择，本报告按 Rust 行为断言。
- `README.md` 的「Full Rust `regex` / RE2 syntax」「Unicode simple case folding」「100% O(N)」三处表述需要改：前两项被 P1-4/P1-6/P1-7/P2-2 推翻；O(N) 在匹配期成立（未发现指数回溯），但编译期有二次方（B1）。

## 1. 正确性铁证

差分规模（`run_audit.sh` 第 4 步，`regex::compile` 默认选项 vs `Regex::new`）：

| 用例集 | 例数 | 不一致 | 说明 |
|---|---:|---:|---|
| `curated`（214 个攻击模式 × 41 个对抗输入 + 22 种替换模板）| 8,783 | 1,089 | 空匹配、UTF-8 边界、左优先、锚点、flags、Unicode、类、替换模板 |
| `fuzz`（seed 1，随机组合原子/量词/组/flag）| 20,000 | 3,721 | 去掉了 `(?-u)` 与重复断言两类已知噪声后的结果 |
| `capfuzz`（seed 3，捕获组密集、小字母表）| 20,000 | 13,448 | 12,197 例是 P2-2（`(?:)*` 一类被拒）|
| `sets`（`RegexSet`，seed 7）| 3,022 | 18 | 全部是 P2-2 的编译接受度差异；**匹配结果零分歧** |

每个用例比较 `is_match`、`find`、`find_iter`、每个码点边界上的 `find_at`/`is_match_at`、`captures`、`captures_iter`、`replace`、`replace_all`、`replacen(2)`、`split`、`splitn(2/3)`；`RegexSet` 比 `is_match` 与 `matches`。明细在 `$AUDIT_OUT/<集>.mismatch.txt`，`diff/classify.py` 按根因分桶：

| 根因桶 | curated | fuzz | capfuzz | 对应编号 |
|---|---:|---:|---:|---|
| 紧贴上一匹配的空匹配未跳过 | 478 | 1,965 | 940 | P1-1 |
| Pion 拒绝 Rust 接受的模式 | – | 976 | 12,197 | P2-2 |
| Pion 接受 Rust 拒绝的模式 | 164 | – | – | P2-1、P1-8 |
| `find()` 区间不同 | 91 | 273 | 108 | P0-2、P1-2、P1-3 |
| `find_at()` 区间不同 | 76 | 373 | 40 | P0-2、P1-3 |
| 捕获组区间不同 | 64 | 114 | 158 | P1-3 |
| `captures_iter` 后续匹配的组不同 | – | 19 | 5 | P1-3 |
| `is_match` 不同 | 30 | 1 | – | P1-4、P1-7、P0-2 |
| 只有 `replace*` 不同 | 145 | – | – | P2-3 |
| 捕获组计数不同 | 41 | – | – | P2-6 |

崩溃/挂起：debug 原生与 wasm32 均为 **0**。

### P0-1 `--release` 下 `Option[Captures]` 的 `None` 变成 `Some`
`audit/release_probe` 在四种构建下的结果（`run_audit.sh` 第 3 步）：

```text
[debug native]            release_probe_failures=0
[debug wasm32]            release_probe_failures=0
[--release native]        FAIL captures(no match) is None  FAIL captures_at(no match) is None
[--release wasm32]        FAIL captures(no match) is None  FAIL captures_at(no match) is None
```

后果：任何人 `match re.captures(s) { Some(c) => c.get(0) … }` 在 `--release` 原生下对不匹配输入直接 SIGSEGV（`rc=-11`），wasm32 下拿到 `len()==0` 的假捕获。差分驱动在原生 `--release` 下，curated 3,799/8,783、fuzz 7,585/20,000 个用例崩溃；没崩的用例与 debug 输出逐字节一致（`diff/cmp_builds.py`），说明包内部逻辑一致，问题只在跨包返回的 `None`。

根因定位：`src/nfa.pion:23` 的 `pub enum Prefilter { None … }`。最小复现 `audit/compiler_repro/minilib` + `app`：删掉 `Pf::None` 变体即恢复正常；debug `a=false b=false`，`--release` `a=true b=true`。`find`（`Option[Match]`，`val struct`）、`Captures::get`、`capture_names` 不受影响。

### P0-2 Unicode `\b` / `\B` 在码点中间报告空匹配
`src/pikevm.pion` 的 `eval_look` 在每个**字节**位置判定 `WordBoundaryUnicode`/`NotWordBoundaryUnicode`，没有要求位置是字符边界；`decode_utf8_before` 在码点中间解出垃圾值。Rust 在 UTF-8 模式下只在字符边界报告空匹配。

```text
\B on "k🚀1x"   Rust find=6-6           Pion find=2-2, find_iter=2-2,4-4,6-6
               replace_all("[]")  Rust "k🚀1[]x"   Pion "k\xF0[]\x9F\x9A[]\x801[]x"（非法 UTF-8）
\b on "中文"     Rust 0-0,6-6            Pion 0-0,4-4,6-6
\b on "aé"      Rust 0-0,3-3            Pion 0-0,2-2,3-3
```

修复方向：Unicode 断言在非字符边界一律为假；迭代/`find_at` 的空匹配也要落在字符边界。

### P1-1 紧贴上一匹配的空匹配没有跳过
Rust 与 Go 的规则：迭代时若空匹配的位置等于上一个匹配的终点，就丢弃它并从下一个字符继续。`src/regex.pion` 的 `find_spans_into`、`captures_iter`、`replacen`、`splitn` 都没有这条规则。

```text
a*   on "baaac"   Rust 0-0,1-4,5-5      Pion 0-0,1-4,4-4,5-5
     replace_all("-")  Rust "-b-c-"      Pion "-b--c-"
     split             Rust ["","b","c",""]   Pion ["","b","","c",""]
(a)? on "ba"      replace_all("[$0]")  Rust "[]b[a]"   Pion "[]b[a][]"
```

### P1-2 `(?m)$` 在 `\n` 前的空匹配找不到
`src/dfa.pion:755` 用 `match_at_nl` 记录「下一个字节是 `\n` 才成立」的条件匹配，但记录之后没有按 leftmost-first 截断非锚定前缀线程，扫描继续，末尾的 EOI 匹配覆盖了它。PikeVM 路径是对的（`(?m)(?:$|\bZ)` 强制 PikeVM 时得 `1-1`）。

```text
(?m)$   on "a\n"      Rust 1-1   Pion 2-2
(?m)^$  on "\n"       Rust 0-0   Pion 1-1
(?m)$   replace_all(";") on "ab\ncd"   Rust "ab;\ncd;"   Pion "ab\ncd;"
```

### P1-3 可空循环体与空迭代
循环体能匹配空串时（`(|a)*`、`(?:\b|a)+`、`(b*|a)+`、`^(a{0,2}?)*`），Rust 的 PikeVM 在同一位置不会重入已访问状态，所以优先的空分支一旦走过，循环就退出；Pion 继续用低优先级分支吃字符。另一面，Rust 会把最后一次空迭代记进捕获组。

```text
(|a)*        on "aa"      Rust 0-0          Pion 0-2
(?:\b|a)+    on "a"       Rust 0-0          Pion 0-1
(b*|a)+      on "acabac"  Rust 0-0          Pion 0-1
(a*)*        on ""        Rust 组1=0-0      Pion 组1=None
(?U)(a|((中?a)|(?:a+?a*?[ab]*|ab*[ab])?)*?b+) on "aaab"  第 4 个匹配 Rust 组2=3-3，Pion None
```

### P1-4 字符类集合运算与嵌套类被静默误解
解析器不认识 `&&`、`--`、`~~` 与类中的 `[`，把它们当字面量，不报错：

```text
[a-c&&b]  on "a"   Rust 不匹配   Pion 0-1
[a-z--b]  on "b"   Rust 不匹配   Pion 0-1
[[a]]     on "a"   Rust 0-1      Pion 不匹配（被解析成 `[\[a]` 后接字面量 `]`）
[^[a]]    on "中"  Rust 0-3      Pion 不匹配
```

### P1-5 / B1 字符类编译二次方、`[` 不计嵌套
`[` 在类里被当字面量，所以 `[[[[…a]]]]` 不计 `nest_limit`。更严重的是类里的项越多编译越慢：`src/unicode.pion:125` `normalize_ranges` 用迭代快排，键全相同时退化为 O(n²)。

| 模式 | Pion | Rust |
|---|---:|---:|
| `[` + `a`×20,000 + `]` | 2.48 s | 0.21 s |
| `[` + `a`×40,000 + `]` | 9.57 s | 0.02 s |
| `[` + `a`×80,000 + `]` | **30.74 s** | 0.02 s |
| `[`×20,000 + `a]` | 1.97 s | 拒绝（嵌套超限）|
| `[`×200,000 … | **>60 s 超时** | 0.05 s 拒绝 |

不可信模式输入时这是 DoS。

### P1-6 / P1-7 Unicode 大小写折叠与属性表不全
```text
(?i)k     on "K"(U+212A)  Rust 匹配   Pion 不匹配     (?i)[k] 同
(?i)s     on "ſ"           Rust 匹配   Pion 不匹配
(?i)σ     on "ς"           Rust 匹配   Pion 不匹配
(?i)ǅ     on "ǄǅǆDž"        Rust 0-2,2-4,4-6   Pion 2-4
\w        on "ﬀ" / "K"     Rust 匹配   Pion 不匹配     （连带 `\b` on "ﬀ ﬃ" 整句不匹配）
\pN       on "①"           Rust 匹配   Pion 不匹配
\p{Lu}    on "İ"           Rust 匹配   Pion 不匹配
\p{Ll}    on "ſ" / "ı"      Rust 匹配   Pion 不匹配
```
`src/unicode.pion` 的表是手写的区间子集，大小写折叠只有简单一对一映射。应从 Unicode 数据生成完整表（Rust 用 UCD 15 生成）。

### P1-8 `(?-u)` 在 `String` 上被接受
Rust 对 `&str` 拒绝任何可能匹配非法 UTF-8 的模式（`(?-u).`、`(?-u)[^a]`、`(?-u)\W`、`(?-u:\xFF)`）。Pion 接受，结果切开码点：`(?-u).` on `中` → `0-1,1-2,2-3`，`Match.text` 是非法 UTF-8。

### P2-1 / P2-2 / P2-3 语法接受度与替换模板
- Pion 接受、Rust 拒绝：`\Q`、`[\w-a]`（Rust：类作区间端点非法）、`(?x)[ ]`（x 模式下类里的空格被忽略，类为空）。
- Pion 拒绝（`repetition operator missing expression`）、Rust 接受：`^*`、`\b{2}`、`(?:$)+`、`(?m:^)+`、`(?:)*`、`(?:\A){2,}`。
- `${}`：Rust 展开为空串，Pion 原样输出 `${}`。
- 其余模板（`$0`、`$1`、`${1}`、`$10`、`$name`、`${name}`、`$name_x`、`$$`、尾随 `$`、`$99`、`${`、`${1`、`$-1`、`$ {1}`、未参与匹配的组）全部与 Rust 一致。

### 已验证无问题（对照测试，`control_test.pion`）
左优先交替与非贪婪、`(?U)`、One-Pass 多字节捕获、`""` 按码点前进、`RegexSet` 匹配（3,022 例零分歧）、重复计数炸弹立即 `CompiledTooBig`、`(` 嵌套 20 万层立即 `NestLimitExceeded`、ReDoS 经典模式线性。

## 4. 性能弱项与基准公平性

### 断崖（同机、同输入、stdout 一致）
| 负载 | Pion | Rust | 倍率 | 根因 |
|---|---:|---:|---:|---|
| `\bword\b`，2.8 MB 混合中英文 | 14.1 s | 22.2 ms | **637×** | B2：`src/unicode.pion:460` `is_unicode_word_cp` 每次调用 `unicode_word_ranges()`，重新拼接并快排整张表 |
| `\bword\b`，`中文 `×20000（无 ASCII）| 1.12 s | ≈0 | – | 同上；纯 ASCII 同长度只要 0.02 s |
| `\b\w+\b`，2.8 MB | 14.4 s | 65.5 ms | 220× | B2 + B3 |
| 捕获 `\b(\w+)@?(\d*)\b` | 17.2 s | 104 ms | 166× | B2 + B3 |
| 非 One-Pass 捕获 `(\w+?)(o\|ox)( ?)` | 2.19 s | 25.4 ms | 86× | B3：`pikevm_search` 每次调用 `visited.push(0)` × 状态数；Unicode `\w` 有上千状态 |
| 同上换 `[a-z]` | 0.38 s | 0.03 s | 12× | 同上 + 无有界回溯器 |
| `RegexSet` 16 条含 `\b` × 4 万行 | 15.3 s | 110 ms | 140× | B4：任一规则含 `\b` 整个集合退到 PikeVM |
| `RegexSet` 200 / 500 条含 `\b` | **>60 s 超时** | 2.0 s / 6.8 s | – | 同上 |
| `RegexSet` 400 条无 `\b` | 5.05 s | 2.49 s | 2.0× | – |
| `(?:0\|1)*1(?:0\|1){30}$`，2 MB | 1.42 s | ≈0 | – | B5：无反向后缀/锚定末尾优化，DFA 缓存抖动 |
| `(?s).*1[01]{12}$` 逐行 | 98 ms | 5.6 ms | 17× | B5 |
| 高熵字面量未命中 `zqxjk`，4 MB×5 | 17.5 ms | 6.2 ms | 2.8× | 标量逐字节比较 vs `memchr` |
| `\p{L}+` / `\w+` on Unicode | 61 / 58 ms | 43 / 44 ms | 1.4× | – |

### 可落地的纯 Pion 提速
1. **B2**：`unicode_word_ranges()` 等表在模块级只构建一次（或生成成常量数组），`is_unicode_word_cp` 先查 ASCII 再二分。预期 `\b` 场景回到线性 ~100 ns/B 以内。
2. **B3**：`pikevm_search` 的 `visited`、线程表、槽位缓冲放进 `Regex` 持有的可复用缓存（或用稀疏集，免 O(状态数) 清零）；对短区间加有界回溯器（Rust 的 `BoundedBacktracker`）。
3. **B4/B2**：Lazy DFA 支持 ASCII `\b`，遇非 ASCII 字节退出交给 PikeVM（Rust 的做法）；`RegexSet` 至少把不含 `\b` 的规则留在 DFA。
4. **B1**：`normalize_ranges` 换成三路快排或归并排序。
5. **B5**：模式以 `$`/`\z` 结尾时先反向 DFA 找起点（Rust 的 reverse-suffix / reverse-anchored 策略）。
6. 字面量预过滤：`find_bytes_at` 用 8 字节 SWAR 或首字节表跳跃，接近 `memchr`。

### `bench/` 公平性
- 四项负载全是纯 ASCII 合成日志，模式都不含 `\b`/`\B`、Unicode 类或非 One-Pass 捕获，恰好全走 Pion 最快路径；README 的「0.54×–0.95× of Rust」不能外推。
- ReDoS 项 250 次 × 4 KB，总耗时约 10 ms，基本是进程启动加编译 `a?^40a^40`，测不出匹配器差异。
- `captures_iter` 基准只用 `captures_slots_at`（返回 `Bool`），从未走 `Option[Captures]`，所以 `--release` 基准测不出 P0-1。
- 建议把 §4 的对抗负载（`stress/run_stress.py`）并入 `bench/`，按 AGENTS.md §1.3 如实报落后项。

## 5. 文件清单

| 路径 | 作用 |
|---|---|
| `run_audit.sh` | 一键跑全部 7 步 |
| `redteam_test.pion` / `control_test.pion` | 16 个红测试（期望 Rust 行为，当前 FAIL）+ 5 个对照测试（PASS） |
| `diff/rust_oracle/` | Rust `regex =1.11.1` 差分 oracle（`Cargo.lock` 锁定） |
| `diff/pion_driver/` | Pion 端同格式驱动（十六进制用例，逐字节可比） |
| `diff/run_diff.py` | 崩溃/挂起容忍的差分执行器（崩溃用例记录后从下一行续跑） |
| `diff/classify.py` / `diff/triage.py` | 按根因分桶 / 按模式压缩分歧 |
| `diff/cmp_builds.py` | native/wasm32 × debug/release 输出一致性 |
| `cases/gen_cases.py` | curated、fuzz、capfuzz、sets 用例生成（固定种子） |
| `stress/` | 编译炸弹、嵌套、DFA 抖动、性能断崖、大 `RegexSet` 的 Pion/Rust 双端驱动与执行器 |
| `release_probe/` | P0-1 的四构建模式探针 |
| `compiler_repro/` | P0-1 的 `pionc` 最小复现（与 regex 无关） |
