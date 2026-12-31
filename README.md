# pion-packages

Pion 生态包仓库与内置 Git-Index Registry（`AFK-surf/pion-packages`）。

各包的可移植路径以 Pion 实现，测试依据许可兼容的上游套件、公开标准或洁净室规格编写，并与参考实现做同机对比。[`crypto_accel`](packages/crypto_accel) 在支持的原生目标调用 AES-GCM 硬件指令，其余目标由纯 Pion `crypto` 提供同一套 AEAD 行为。

## 安装

在目标项目的 `pion.toml` 目录下执行：

```sh
pionc add <package-name> --registry https://github.com/AFK-surf/pion-packages.git
```

也可以先在 `pion.toml` 中配置默认 Registry，之后省略 `--registry` 参数：

```toml
[registry]
url = "https://github.com/AFK-surf/pion-packages.git"
```

## 选包

以下按用途分组。API、示例、适用边界和上游来源见各包目录中的 `README.md`。当前版本、一句话简介、关键词、仓内依赖和 Wasm32 入口见机器可读目录 [`catalog.json`](catalog.json)。

处理 PDF 时，安装 `folio` 可使用打开、查询、文本提取和渲染的完整接口。只提取文本的项目可以直接安装 `folio_text`。

<!-- docs:begin:readme -->
共 238 个注册包。

### 结构化数据与序列化（19）

[`asn1`](packages/asn1) · [`avro`](packages/avro) · [`bplist`](packages/bplist) · [`bson`](packages/bson) · [`cbor`](packages/cbor) · [`charset_sniff`](packages/charset_sniff) · [`csv`](packages/csv) · [`encoding`](packages/encoding) · [`hcl`](packages/hcl) · [`json`](packages/json) · [`json5`](packages/json5) · [`kdl`](packages/kdl) · [`msgpack`](packages/msgpack) · [`protobuf`](packages/protobuf) · [`sqlite_storage`](packages/sqlite_storage) · [`sqlite_verify_core`](packages/sqlite_verify_core) · [`toml`](packages/toml) · [`xml`](packages/xml) · [`yaml`](packages/yaml)

### 压缩与归档（8）

[`brotli`](packages/brotli) · [`bzip2`](packages/bzip2) · [`cpio`](packages/cpio) · [`flate`](packages/flate) · [`preflate`](packages/preflate) · [`tar`](packages/tar) · [`zip`](packages/zip) · [`zstd`](packages/zstd)

### 密码学、编码与鉴权（17）

[`argon2`](packages/argon2) · [`base64`](packages/base64) · [`crypto`](packages/crypto) · [`crypto_accel`](packages/crypto_accel) · [`hpke`](packages/hpke) · [`jwt`](packages/jwt) · [`mldsa65`](packages/mldsa65) · [`mldsa87`](packages/mldsa87) · [`mlkem1024`](packages/mlkem1024) · [`mlkem768`](packages/mlkem768) · [`mlkem_core`](packages/mlkem_core) · [`noise`](packages/noise) · [`sha3`](packages/sha3) · [`sqlite_crypto`](packages/sqlite_crypto) · [`ssh`](packages/ssh) · [`totp`](packages/totp) · [`uuid`](packages/uuid)

### 网络、HTTP、实时通信与代理（50）

[`adb_proto`](packages/adb_proto) · [`cookie`](packages/cookie) · [`csp`](packages/csp) · [`dal`](packages/dal) · [`disco`](packages/disco) · [`dns`](packages/dns) · [`dtls`](packages/dtls) · [`email`](packages/email) · [`geodata`](packages/geodata) · [`http1`](packages/http1) · [`http2`](packages/http2) · [`http3`](packages/http3) · [`http_cache`](packages/http_cache) · [`http_client`](packages/http_client) · [`huffman`](packages/huffman) · [`idna`](packages/idna) · [`iroh_endpoint`](packages/iroh_endpoint) · [`iroh_relay`](packages/iroh_relay) · [`mainline_dht`](packages/mainline_dht) · [`masque`](packages/masque) · [`mdns`](packages/mdns) · [`mime`](packages/mime) · [`mqtt`](packages/mqtt) · [`netaddr`](packages/netaddr) · [`netstack`](packages/netstack) · [`portmapper`](packages/portmapper) · [`proxy`](packages/proxy) · [`psl`](packages/psl) · [`quic`](packages/quic) · [`resp`](packages/resp) · [`rtp`](packages/rtp) · [`sctp`](packages/sctp) · [`sdp`](packages/sdp) · [`seep`](packages/seep) · [`seep_lan`](packages/seep_lan) · [`seep_mailbox`](packages/seep_mailbox) · [`seep_quic`](packages/seep_quic) · [`seep_s3`](packages/seep_s3) · [`seep_webdav`](packages/seep_webdav) · [`sse`](packages/sse) · [`structured_fields`](packages/structured_fields) · [`stun`](packages/stun) · [`tailscale`](packages/tailscale) · [`tls13`](packages/tls13) · [`turn`](packages/turn) · [`url`](packages/url) · [`webpki_roots`](packages/webpki_roots) · [`websocket`](packages/websocket) · [`wireguard`](packages/wireguard) · [`y_protocols`](packages/y_protocols)

### 文档、富文本与排版（33）

[`cjk_typeset`](packages/cjk_typeset) · [`css`](packages/css) · [`djvu`](packages/djvu) · [`docx`](packages/docx) · [`folio`](packages/folio) · [`folio_cmaps`](packages/folio_cmaps) · [`folio_font`](packages/folio_font) · [`folio_interpret`](packages/folio_interpret) · [`folio_render`](packages/folio_render) · [`folio_std14`](packages/folio_std14) · [`folio_syntax`](packages/folio_syntax) · [`folio_text`](packages/folio_text) · [`highlight`](packages/highlight) · [`html`](packages/html) · [`html_to_markdown`](packages/html_to_markdown) · [`hyphenation`](packages/hyphenation) · [`ical`](packages/ical) · [`markdown`](packages/markdown) · [`mermaid`](packages/mermaid) · [`opencc`](packages/opencc) · [`pdf`](packages/pdf) · [`svg`](packages/svg) · [`template`](packages/template) · [`texmath`](packages/texmath) · [`texmath_outline`](packages/texmath_outline) · [`unicode_bidi`](packages/unicode_bidi) · [`unicode_linebreak`](packages/unicode_linebreak) · [`unicode_norm`](packages/unicode_norm) · [`unicode_props`](packages/unicode_props) · [`unicode_segment`](packages/unicode_segment) · [`unicode_width`](packages/unicode_width) · [`webvtt`](packages/webvtt) · [`xlsx`](packages/xlsx)

### 图像、音视频、字体与 GPU（52）

[`audio_dsp`](packages/audio_dsp) · [`bmp`](packages/bmp) · [`ccitt`](packages/ccitt) · [`chisel`](packages/chisel) · [`css_color`](packages/css_color) · [`dash`](packages/dash) · [`exif`](packages/exif) · [`font_subset`](packages/font_subset) · [`gif`](packages/gif) · [`glsl`](packages/glsl) · [`gltf`](packages/gltf) · [`h264`](packages/h264) · [`hls`](packages/hls) · [`icc`](packages/icc) · [`ico`](packages/ico) · [`image_probe`](packages/image_probe) · [`image_resize`](packages/image_resize) · [`jbig2`](packages/jbig2) · [`jpeg`](packages/jpeg) · [`jpeg2000`](packages/jpeg2000) · [`katex_fonts`](packages/katex_fonts) · [`lepton`](packages/lepton) · [`mp3`](packages/mp3) · [`mp4`](packages/mp4) · [`obj`](packages/obj) · [`ogg`](packages/ogg) · [`opentype`](packages/opentype) · [`png`](packages/png) · [`qrcode`](packages/qrcode) · [`rgbe`](packages/rgbe) · [`rough`](packages/rough) · [`sparse_strip`](packages/sparse_strip) · [`stl`](packages/stl) · [`threep`](packages/threep) · [`threep_animation`](packages/threep_animation) · [`threep_controls`](packages/threep_controls) · [`threep_core`](packages/threep_core) · [`threep_geometries`](packages/threep_geometries) · [`threep_lights`](packages/threep_lights) · [`threep_loaders`](packages/threep_loaders) · [`threep_materials`](packages/threep_materials) · [`threep_math`](packages/threep_math) · [`threep_postprocessing`](packages/threep_postprocessing) · [`threep_renderer`](packages/threep_renderer) · [`threep_shaders`](packages/threep_shaders) · [`threep_textures`](packages/threep_textures) · [`thumbhash`](packages/thumbhash) · [`tiff`](packages/tiff) · [`webm`](packages/webm) · [`webp`](packages/webp) · [`wgsl`](packages/wgsl) · [`woff2`](packages/woff2)

### 查询、正则、脚本与表达式（20）

[`cel`](packages/cel) · [`ecma_regex`](packages/ecma_regex) · [`fts`](packages/fts) · [`glob`](packages/glob) · [`graphql`](packages/graphql) · [`jq`](packages/jq) · [`js`](packages/js) · [`jsonpath`](packages/jsonpath) · [`jsonschema`](packages/jsonschema) · [`lua`](packages/lua) · [`pinyin`](packages/pinyin) · [`promql`](packages/promql) · [`regex`](packages/regex) · [`sql`](packages/sql) · [`sqlite`](packages/sqlite) · [`sqlite_ext`](packages/sqlite_ext) · [`sqlite_sql`](packages/sqlite_sql) · [`wasm`](packages/wasm) · [`wasm_vm`](packages/wasm_vm) · [`xpath`](packages/xpath)

### 基础算法、时间、版本与工程工具（39）

[`ansi`](packages/ansi) · [`argp`](packages/argp) · [`bigint`](packages/bigint) · [`cellbuf`](packages/cellbuf) · [`cli`](packages/cli) · [`cli_lex`](packages/cli_lex) · [`crdt`](packages/crdt) · [`cron`](packages/cron) · [`decimal`](packages/decimal) · [`diff`](packages/diff) · [`dmath`](packages/dmath) · [`dstate_sync`](packages/dstate_sync) · [`ecma_string`](packages/ecma_string) · [`effect`](packages/effect) · [`frac_index`](packages/frac_index) · [`git`](packages/git) · [`graph`](packages/graph) · [`lww`](packages/lww) · [`maps`](packages/maps) · [`openapi`](packages/openapi) · [`ordered_collections`](packages/ordered_collections) · [`par`](packages/par) · [`path`](packages/path) · [`progress`](packages/progress) · [`prompt`](packages/prompt) · [`prop`](packages/prop) · [`roaring`](packages/roaring) · [`rtree`](packages/rtree) · [`seep_fs`](packages/seep_fs) · [`semver`](packages/semver) · [`slices`](packages/slices) · [`strs`](packages/strs) · [`strsim`](packages/strsim) · [`table`](packages/table) · [`time`](packages/time) · [`tzdb`](packages/tzdb) · [`updater`](packages/updater) · [`utf16`](packages/utf16) · [`vt100`](packages/vt100)
<!-- docs:end:readme -->

## 基准

- [`BENCHMARKS.md`](BENCHMARKS.md) 汇总各包与上游参考实现的对比，包括落后项和测量条件。
- [Folio 报告索引](packages/folio/bench/reports/README.md) 汇总 PDF 渲染的基线与门禁结论。逐页像素校验见 [固定提交中的 `native-render` 系列报告](https://github.com/AFK-surf/pion-packages/tree/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio/bench/reports)。
- 各包的复现入口在 `packages/<name>/bench/`，统一由 [`scripts/bench_compare.py`](scripts/bench_compare.py) 交替采样并核对 stdout SHA-256。

## 形式化验证

部分包附带 Lean 4 证明，定理范围见各包说明，做法、环境要求和跨包的协议证明见 [`proofs/`](proofs/README.md)。用下面的命令验证，省略包名则验证全部：

```sh
bash proofs/run_proofs.sh <package-name>
```

## 贡献

移植、验收和发布规则见 [`AGENTS.md`](AGENTS.md)。主要步骤：

1. **Red**：按仓规准备许可兼容的上游测试、公开标准向量或合成夹具，加上 API 桩代码，确认编译通过且测试失败。
2. **Green**：完成实现，通过 Native 格式化、检查和测试，以及 Wasm32 编译。
3. **基准**：在 `packages/<name>/bench/` 与参考实现做同输入对比。存在协议或许可证冲突时仅调用外部独立二进制做黑盒对比。结果同步到 `BENCHMARKS.md`。
4. **注册**：添加 `index/<name>.toml` 并更新 `pion.toml`，在 `scripts/gen_catalog.py` 补齐元数据，然后重新生成目录与本页：

   ```sh
   python3 scripts/gen_catalog.py
   python3 -B scripts/docs.py --write --scope readme
   ```

5. **快检**：运行 `sh scripts/verify.sh`，确认全仓检查通过且工作树干净。

各版本的发布与审计记录保存在 [精简前的首页](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/README.md) 和各包的 `audit/` 目录。

## License

Original code is licensed under the [MIT License](LICENSE). Individual package manifests list the licenses that apply to their bundled components.

Third-party data tables, ported algorithms, and specification test suites (including CC BY-SA 4.0 test-only CommonMark/GFM examples, Unicode UCD, WPT, WHATWG, Apache-2.0, and BSD-licensed components) are documented in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
