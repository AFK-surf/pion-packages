#!/usr/bin/env python3
"""Generate / verify the machine-readable package catalog `catalog.json`.

Zero external dependencies (Python 3.8+ standard library only).

Usage:
  python3 scripts/gen_catalog.py             # (re)write catalog.json at repo root
  python3 scripts/gen_catalog.py --check     # exit 1 unless catalog.json is byte-identical
  python3 scripts/gen_catalog.py --skill-md  # print a grouped Markdown cheat sheet to stdout

Authoritative sources:
  index/<name>.toml          name / version / git / tag / subdir (published packages)
  <subdir>/pion.toml         must agree on name + version; [dependencies] -> deps (in-repo
                             packages only: a `{ std = true }` standard library dependency is
                             not a registry package and is left out)
  <subdir>/wasm_smoke/       presence of wasm_smoke/pion.toml -> wasm32
  <subdir>/src/*.pion        non-test sources, comments stripped: word `World` -> world_free = false
  PACKAGE_META (below)       hand-curated category / summary / keywords
New packages missing from PACKAGE_META fall back to their README.md first paragraph,
category "other" and derived keywords, with a hint on stderr.
"""

import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOG_PATH = os.path.join(ROOT, "catalog.json")
REGISTRY = "https://github.com/AFK-surf/pion-packages.git"
SCHEMA_VERSION = 1
SUMMARY_MAX = 110

CATEGORIES = [
    ("data-formats", "Data formats & serialization / 结构化数据与序列化"),
    ("compression-archive", "Compression & archives / 压缩与归档"),
    ("crypto-auth", "Crypto, encoding & auth / 密码学、编码与鉴权"),
    ("web-net", "Web, networking & realtime / 网络、HTTP、实时通信与代理"),
    ("markup-docs", "Markup, documents & typesetting / 文档、富文本与排版"),
    ("media-graphics", "Media, graphics, fonts & GPU / 图像、音视频、字体与 GPU"),
    ("query-lang", "Query, regex, scripting & expressions / 查询、正则、脚本与表达式"),
    ("core-utils", "Core algorithms, time, versions & tooling / 基础算法、时间、版本与工程工具"),
]
CATEGORY_KEYS = [c for c, _ in CATEGORIES]
OTHER = "other"

# name -> (category, summary, keywords). Keep sorted by name.
PACKAGE_META = {
    "argon2": ("crypto-auth", "RFC 9106 Argon2id/Argon2i/Argon2d password hashing, PHC string codec and DoS limits",
               ["argon2", "argon2id", "argon2i", "argon2d", "kdf", "phc", "password", "rfc9106", "密码哈希"]),
    "audio_dsp": ("media-graphics", "Radix-2 FFT, 48k/16k sinc resamplers, partitioned NLMS AEC, adaptive RTP jitter buffer and PCM16 helpers",
                  ["audio", "dsp", "fft", "aec", "nlms", "resampler", "jitter-buffer", "pcm16", "echo-cancellation", "音频"]),
    "argp": ("core-utils", "Split words: cli_lex; fixed options + 1 level of subcommands: argp; nesting/constraints/completion/docs: cli",
             ["cli", "args", "argv", "flags", "subcommand", "options", "help", "parser", "命令行"]),
    "asn1": ("data-formats", "Strict X.690 DER, PEM, X.509 v1/v3 certificates, hostname checks and PKCS#8 key encoding",
             ["asn1", "der", "pem", "x509", "certificate", "pkcs8", "oid", "证书"]),
    "avro": ("data-formats", "Apache Avro 1.11 schemas, canonical form + Rabin fingerprint, binary/JSON codec and object container files",
             ["avro", "schema", "serialization", "binary", "fingerprint", "container", "kafka", "序列化"]),
    "base64": ("crypto-auth", "RFC 4648 Base64, Base64URL, Base32, Base32hex and hex codecs with strict decoding",
               ["base64", "base64url", "base32", "hex", "base16", "encoding", "rfc4648", "编码"]),
    "bigint": ("core-utils", "Arbitrary-precision signed integers (Knuth Alg D, bitwise, gcd, pow, radix 2..36, BigIntBuf)",
               ["bigint", "bignum", "arbitrary-precision", "integer", "knuth", "gcd", "pidigits", "大整数"]),
    "bplist": ("data-formats", "Strict bounded Apple Binary Property List (bplist00) codec with cycle/DAG DoS limits and UTF-16BE validation",
               ["bplist", "bplist00", "plist", "apple", "airdrop", "binary", "serialization", "序列化"]),
    "brotli": ("compression-archive", "RFC 7932 Brotli decompressor with static dictionary and decompression-bomb limits",
               ["brotli", "decompress", "rfc7932", "compression", "br", "content-encoding", "解压"]),
    "bson": ("data-formats", "BSON 1.1 codec with ObjectId, Decimal128 and MongoDB Extended JSON v2",
             ["bson", "mongodb", "objectid", "decimal128", "extended-json", "binary", "序列化"]),
    "bzip2": ("compression-archive", "Pure-Pion bzip2 (BZh1-BZh9) compressor and decompressor with libbz2-rs-sys parity and output limits",
              ["bzip2", "bz2", "bwt", "huffman", "compression", "decompress", "压缩"]),
    "cbor": ("data-formats", "RFC 8949 CBOR codec with deterministic/CTAP2 canonical encoding, float16 and diagnostic notation",
             ["cbor", "rfc8949", "binary", "ctap2", "webauthn", "canonical", "float16", "序列化"]),
    "ccitt": ("media-graphics", "CCITT Group 3 (1-D / 2-D) and Group 4 fax decoder for PDF CCITTFaxDecode with damaged-row recovery",
              ["ccitt", "fax", "g3", "g4", "mmr", "t4", "t6", "bilevel", "pdf", "hayro", "传真"]),
    "cel": ("query-lang", "Google Common Expression Language: parser, macros, type checker and compiled program evaluator",
            ["cel", "expression", "policy", "type-check", "evaluator", "rules", "表达式"]),
    "cellbuf": ("core-utils", "2D terminal character grid with clipping, wide-glyph safety and minimal double-buffered ANSI diff renderer",
                ["cellbuf", "tui", "terminal", "ansi", "diff", "grid", "screen", "终端渲染"]),
    "chisel": ("media-graphics", "Pure-Pion 3D hard-surface CAD kernel: SoA mesh, CSG, bevel/shell, audit, GLB/OBJ/STL, DSL & CPU preview",
               ["chisel", "3d", "cad", "csg", "mesh", "bevel", "shell", "glb", "gltf", "stl", "obj", "hard-surface", "建模"]),
    "cli": ("core-utils", "clap-style CLI parser: typed keys, arg groups, wrapped help, 5-shell + dynamic completion, man/Markdown docs",
            ["cli", "args", "argv", "flags", "subcommand", "clap", "cobra", "completion", "powershell", "manpage", "命令行"]),
    "cli_lex": ("core-utils", "lexopt-style command-line lexer: Short / Long / Value one at a time; the token rules `cli` builds on",
                ["cli", "args", "argv", "lexopt", "getopt", "flags", "lexer", "命令行"]),
    "cookie": ("web-net", "RFC 6265bis HTTP cookie parser/jar, CHIPS partitioned cookies & embedded Mozilla Public Suffix List",
               ["cookie", "http", "rfc6265", "samesite", "chips", "psl", "public-suffix", "cookie-jar", "浏览器"]),
    "crdt": ("core-utils", "Yjs/YATA CRDT engine (YText, YArray, YMap) with Yjs Update v1 wire compatibility",
             ["crdt", "yjs", "yata", "collaboration", "sync", "ytext", "ymap", "协同编辑"]),
    "y_protocols": ("web-net", "Yjs y-protocols wire codecs: Sync Step1/Step2/Update, y-websocket framing, and Sans-IO Awareness",
                    ["yjs", "y-protocols", "sync", "awareness", "crdt", "lib0", "sans-io", "collaboration", "协同编辑"]),
    "cron": ("core-utils", "Cron expression parser and calendar scheduler with Quartz L/W/# extensions and macros",
             ["cron", "crontab", "schedule", "quartz", "timer", "next-run", "定时任务"]),
    "crypto": ("crypto-auth", "SHA-1/2, BLAKE2/3, HMAC/HKDF, PBKDF2/scrypt, AES-GCM/CBC, (X)ChaCha20, Ed/X25519/ristretto255, P-256/384, RSA",
               ["sha256", "sha512", "blake2s", "blake2b", "blake3", "aes", "aes-128", "aes-cbc", "gcm", "chacha20", "xchacha20", "xsalsa20", "nacl", "ed25519",
                "x25519", "ristretto255", "hash-to-curve", "expand-message-xmd", "p256", "p384", "ecdsa", "rsa", "rsa-pss", "pbkdf2", "scrypt", "hmac", "hkdf", "drbg", "密码学"]),
    "crypto_accel": ("crypto-auth", "Native AES-GCM, SIMD ChaCha20-Poly1305, ML-KEM-768, X25519, Ed25519, SHA-256, RSA-2048 keygen; Pion fallback",
                     ["aes-gcm", "aes-block", "aes-ni", "vaes", "pclmul", "pmull", "aead", "chacha20", "poly1305", "avx512", "neon", "ml-kem", "mlkem768", "fips203", "x25519", "ed25519", "sha256", "sha-ni", "streaming", "hmac", "rsa", "keygen", "加密"]),
    "csp": ("web-net", "W3C CSP Level 3 policy parsing/enforcement and WHATWG Fetch CORS checks",
            ["csp", "content-security-policy", "cors", "origin", "nonce", "preflight", "安全策略"]),
    "css": ("markup-docs", "CSS Syntax 3 tokenizer/parser, Selectors 4 specificity, Media Queries 4 and CSS Color 4",
            ["css", "stylesheet", "selector", "specificity", "media-query", "color", "oklch", "样式"]),
    "css_color": ("media-graphics", "W3C CSS Color 4 & 5 parser, 15 spaces (oklch/display-p3), color-mix(), relative from & gamut mapping",
                  ["css", "color", "oklch", "oklab", "display-p3", "color-mix", "gamut", "wcag", "srgb", "色彩"]),
    "csv": ("data-formats", "Streaming RFC 4180 CSV reader/writer with flexible dialects and DoS limits",
            ["csv", "tsv", "rfc4180", "table", "delimiter", "streaming", "表格"]),
    "dal": ("web-net", "World-free OpenDAL-style storage core: MemoryStore, Sans-IO WebDAV (seep_webdav) and Drive v3 appDataFolder",
            ["dal", "opendal", "storage", "memory", "webdav", "gdrive", "appdatafolder", "sans-io", "sync", "对象存储"]),
    "dash": ("media-graphics", "ISO/IEC 23009-1 MPEG-DASH (.mpd) manifest parser, BaseURL/SegmentTemplate expander, ABR selector & serializer",
             ["dash", "mpd", "mpeg-dash", "streaming", "manifest", "abr", "video", "segment-template", "流媒体"]),
    "decimal": ("core-utils", "128-bit exact decimal arithmetic with 7 rounding modes, rust_decimal compatible serialization",
                ["decimal", "money", "fixed-point", "rounding", "arithmetic", "rust_decimal", "金额"]),
    "diff": ("core-utils", "Myers/Histogram line diff, unified patch create/parse/apply and three-way merge",
             ["diff", "patch", "myers", "histogram", "unified", "merge", "三路合并"]),
    "djvu": ("markup-docs", "Clean-room DjVu v3 decoder: IFF/DIRM, Z'-Coder, BZZ, JB2 masks, IW44 wavelets, FGbz palette & 3-layer render",
             ["djvu", "iw44", "jb2", "bzz", "wavelet", "document", "bilevel", "color", "cleanroom", "文档"]),
    "mdns": ("web-net", "Sans-IO mDNS swarm discovery and iroh address lookup with per-interface IPv4/IPv6 multicast",
             ["mdns", "dns-sd", "multicast", "discovery", "swarm-discovery", "iroh", "local-network", "rfc6762", "局域网发现"]),
    "mainline_dht": ("web-net", "Sans-IO BitTorrent Mainline DHT: strict bencode, KRPC, BEP 42/44, Kademlia queries, socket backoff",
                     ["dht", "mainline", "kademlia", "bittorrent", "krpc", "bencode", "bep44", "bep5", "pkarr", "分布式哈希表"]),
    "disco": ("web-net", "Sans-IO Tailscale Disco envelope/message codec and verified NAT-traversal path selection",
              ["disco", "tailscale", "nat-traversal", "hole-punching", "derp", "magicsock", "wireguard", "打洞"]),
    "dmath": ("core-utils", "Deterministic IEEE-754 floating-point math (fdlibm trig/exp/log/pow, parse_double, shortest float fmt)",
              ["dmath", "math", "ieee754", "fdlibm", "deterministic", "float", "trig", "exp", "log", "pow", "数学"]),
    "dns": ("web-net", "Sans-IO DNS wire codec with name compression, 18 structured record types and HTTPS/SVCB service lookup",
            ["dns", "resolver", "rr", "rfc1035", "rfc9460", "https", "svcb", "ech", "domain", "srv", "txt", "域名"]),
    "docx": ("markup-docs", "Read-only OOXML/ECMA-376 DOCX extractor: metadata, headings, styles, lists, tables, links, media & ParseLimits",
             ["docx", "ooxml", "word", "ecma-376", "opc", "document", "table", "hyperlink", "文档提取"]),
    "effect": ("core-utils", "Deterministic structured-concurrency runtime: fibers, scopes, queues, semaphores, virtual clock",
               ["effect", "fiber", "concurrency", "scheduler", "async", "runtime", "simulation", "并发"]),
    "email": ("web-net", "RFC 5322 email headers, MIME tree build/extract, DKIM sign/verify and mbox",
              ["email", "rfc5322", "mime", "dkim", "mbox", "smtp", "mail", "邮件"]),
    "charset_sniff": ("data-formats", "Five-level charset detection & decoding (hint, BOM, HTTP header, validated HTML meta, UTF-8/CJK scoring)",
                      ["charset", "sniff", "detect", "encoding", "bom", "html-meta", "gb18030", "big5", "shift-jis", "编码探测"]),
    "encoding": ("data-formats", "WHATWG Encoding Standard codec (all 40 encodings: UTF-8/16, GB18030, Shift_JIS, Big5, EUC-KR, streaming)",
                 ["encoding", "charset", "whatwg", "textdecoder", "utf16", "gb18030", "shift-jis", "big5", "euc-kr", "字符编码"]),
    "exif": ("media-graphics", "TIFF/EXIF 2.32 metadata and orientation parser for JPEG, WebP, PNG and raw TIFF",
             ["exif", "tiff", "jpeg", "metadata", "orientation", "gps", "photo", "照片元数据"]),
    "flate": ("compression-archive", "DEFLATE, zlib and gzip one-shot and streaming compress/decompress with CRC-32/Adler-32 and zip-bomb limits",
              ["deflate", "zlib", "gzip", "inflate", "crc32", "adler32", "compression", "streaming", "压缩"]),
    "folio": ("markup-docs", "Folio PDF document API for page metadata, text extraction and RGBA rendering",
              ["pdf", "folio", "render", "text", "hayro", "文档"]),
    "folio_cmaps": ("markup-docs", "Folio PDF predefined Adobe CMaps packed for on-demand loading",
                    ["pdf", "cmap", "adobe", "cjk", "font"]),
    "folio_font": ("markup-docs", "Folio PDF font layer: simple/composite fonts, CMaps, Type 1/CFF/TrueType outlines (hayro-font 0.5 port)",
                   ["pdf", "font", "cmap", "cff", "type1", "truetype", "glyph", "hayro", "字体"]),
    "folio_interpret": ("markup-docs", "Folio PDF content stream interpreter: graphics/text state, resources and device events (hayro port)",
                        ["pdf", "content-stream", "interpreter", "graphics-state", "text", "device", "hayro", "解释器"]),
    "folio_render": ("markup-docs", "Folio PDF page rasterizer for paths, fonts, images, shading and compositing",
                     ["pdf", "raster", "renderer", "image", "font", "hayro"]),
    "folio_std14": ("markup-docs", "Folio PDF standard 14 substitute CFF font programs from Foxit",
                    ["pdf", "font", "standard-14", "cff", "foxit"]),
    "folio_syntax": ("markup-docs", "Folio PDF object layer: xref/object streams, repair, filters and decryption (hayro-syntax 0.9 port)",
                     ["pdf", "parser", "xref", "object-stream", "filter", "decrypt", "hayro", "解析"]),
    "folio_text": ("markup-docs", "Folio PDF text extraction: glyph boxes, lines, reading order, word hit-testing and selection rects",
                   ["pdf", "text", "extraction", "selection", "reading-order", "glyph", "pdftext", "文本提取"]),
    "frac_index": ("core-utils", "Excalidraw/Rocicorp-compatible Base-62 fractional indexing with batch generation, validation and sorting",
                   ["frac-index", "fractional-indexing", "base62", "ordering", "z-index", "crdt", "分数索引"]),
    "fts": ("query-lang", "Multilingual code-aware full-text search with CJK bigrams, analysis hooks and FTS5-compatible BM25 ranking",
            ["fts", "full-text", "search", "bm25", "inverted-index", "cjk", "tokenizer", "全文检索"]),
    "pinyin": ("query-lang", "Single-character Hanyu Pinyin, heteronyms, tone formats, initials; basic-block API skips the extension table",
               ["pinyin", "hanzi", "cjk", "transliteration", "heteronyms", "拼音", "多音字", "基本区"]),
    "geodata": ("web-net", "Zero-expansion GeoIP/GeoSite binary pack, Mihomo MRS v1 rule-set decoder and Clash provider parser",
                ["geodata", "geoip", "geosite", "mrs", "cidr", "ruleset", "clash", "mihomo", "routing", "分流"]),
    "gif": ("media-graphics", "GIF decoding, bounded-memory frame-by-frame playback, streaming GIF89a encoding and palette quantization",
            ["gif", "image", "animation", "lzw", "decoder", "encoder", "quantization", "frames", "动图"]),
    "git": ("core-utils", "Git plumbing: SHA-1/SHA-256 objects, trees, commits, packfiles, index and ref handling",
            ["git", "packfile", "oid", "commit", "tree", "blob", "plumbing", "版本控制"]),
    "glob": ("query-lang", "Glob patterns, multi-pattern GlobSet DFA and full .gitignore semantics",
             ["glob", "wildcard", "gitignore", "globset", "pattern", "path", "通配符"]),
    "glsl": ("media-graphics", "GLSL ES reflection, GL 4.10 translator, GLSL ES 3.00 + MSL + D3D11 HLSL + WebGPU WGSL compiler (std140)",
             ["glsl", "shader", "webgl", "opengl", "gpu", "transpile", "msl", "metal", "hlsl", "direct3d", "wgsl", "webgpu", "std140", "着色器"]),
    "graph": ("core-utils", "Directed/undirected/CSR graphs with traversal, SCC, dominators, shortest paths and flows",
              ["graph", "dijkstra", "bfs", "dfs", "scc", "toposort", "dominator", "petgraph", "图算法"]),
    "graphql": ("query-lang", "GraphQL lexer, AST parser (queries + SDL), formatter, minifier and validation rules",
                ["graphql", "query", "sdl", "schema", "parser", "minify", "查询"]),
    "h264": ("media-graphics", "ITU-T H.264 EPB codec, Annex-B/AVCC NAL parsing, insert_before_vcl, extended SEI & user_data_unregistered",
             ["h264", "avc", "annexb", "avcc", "nal", "epb", "sei", "video", "bitstream", "视频"]),
    "hcl": ("data-formats", "HashiCorp HCL2 parser, evaluator with built-in functions and hclwrite-style formatter",
            ["hcl", "hcl2", "terraform", "config", "hashicorp", "cty", "配置"]),
    "highlight": ("markup-docs", "Incremental line-state syntax highlighter for 35 languages with HTML/ANSI output",
                  ["highlight", "syntax", "code", "tokenizer", "shiki", "html", "语法高亮"]),
    "hls": ("media-graphics", "RFC 8216 / 8216bis LL-HLS (.m3u8) Master/Media playlist parser, validator, ABR selector and serializer",
            ["hls", "m3u8", "ll-hls", "rfc8216", "streaming", "playlist", "abr", "video", "流媒体"]),
    "hpke": ("crypto-auth", "RFC 9180 HPKE Base mode: X25519, X-Wing (MLKEM768-X25519), HKDF-SHA256, AES-GCM, ChaCha20-Poly1305",
             ["hpke", "rfc9180", "x25519", "xwing", "mlkem768", "pq", "kem", "aead", "hybrid-encryption", "ech", "sans-io", "混合加密"]),
    "html": ("markup-docs", "WHATWG HTML5 parser, CSS selector queries, XSS sanitizer and srcset/picture selection",
             ["html", "html5", "dom", "selector", "sanitize", "xss", "parser", "网页解析"]),
    "html_to_markdown": ("markup-docs", "Bounded HTML5 document and fragment conversion to CommonMark and GFM Markdown via the markdown AST",
                         ["html", "markdown", "gfm", "commonmark", "converter", "html2md", "转换"]),
    "http1": ("web-net", "Sans-IO HTTP/1.1 parser (owned or zero-copy spans) and encoder with chunked coding and smuggling guards",
              ["http", "http1", "rfc9112", "request", "response", "chunked", "parser", "协议"]),
    "http2": ("web-net", "Sans-IO HTTP/2 frame codec, HPACK compression and stream/flow-control state machine",
              ["http2", "h2", "hpack", "frame", "rfc9113", "stream", "flow-control", "协议"]),
    "http3": ("web-net", "Sans-IO HTTP/3 client, static QPACK, Extended CONNECT and RFC 9297 Capsule core (RFC 9114/9204/9220/9297)",
              ["http3", "h3", "qpack", "capsule", "rfc9114", "rfc9204", "rfc9220", "rfc9297", "sans-io", "协议"]),
    "http_client": ("web-net", "Sans-IO HTTP client: per-origin pool, HTTP/1.1 keep-alive, HTTP/2 multiplexing with GOAWAY/RST, redirects",
                    ["http-client", "connection-pool", "keep-alive", "http2", "multiplexing", "redirect", "goaway", "sans-io", "客户端"]),
    "http_cache": ("web-net", "RFC 9111 HTTP cache policy engine, conditional requests and bounded LRU store",
                   ["http-cache", "cache-control", "etag", "vary", "lru", "rfc9111", "缓存"]),
    "huffman": ("web-net", "RFC 7541 static Huffman codec (pure static table) shared by http2 and http3",
                ["huffman", "rfc7541", "hpack", "qpack", "http2", "http3", "codec", "哈夫曼"]),
    "hyphenation": ("markup-docs", "Knuth-Liang hyphenation engine with en-US patterns and pluggable TeX dictionaries",
                    ["hyphenation", "hyphenate", "knuth-liang", "tex", "typesetting", "line-break", "断字"]),
    "ical": ("markup-docs", "RFC 5545 iCalendar/iTIP parser and serializer with VTIMEZONE and RRULE expansion",
             ["ical", "icalendar", "ics", "rrule", "calendar", "event", "timezone", "日历"]),
    "icc": ("media-graphics", "ICC v2/v4 color profile parser, JPEG/WebP profile extraction and ICC to sRGB transforms",
            ["icc", "color-profile", "srgb", "color-management", "jpeg", "gamma", "色彩管理"]),
    "idna": ("web-net", "Unicode 16.0 UTS #46 / IDNA2008 / Punycode & UTS #39 confusable / omnibox anti-spoofing",
             ["idna", "uts46", "punycode", "uts39", "confusable", "spoofing", "bidi", "domain", "unicode", "国际化域名"]),
    "iroh_relay": ("web-net", "Sans-IO iroh-relay 1.3.0: frames, Ed25519 handshake, UDP relay, upgrade, client/server state machines",
                   ["iroh", "relay", "derp", "nat-traversal", "websocket", "ed25519", "p2p", "中继"]),
    "iroh_endpoint": ("web-net", "Sans-IO iroh-style P2P endpoint: raw keys or certs, multipath QUIC over relay/direct/custom paths, Disco, mesh",
                      ["iroh", "p2p", "rfc7250", "raw-public-key", "endpoint", "magicsock", "disco", "quic", "multipath", "qad", "custom-transport", "nat-traversal", "mesh", "relay", "demux", "recvmmsg", "点对点"]),
    "jbig2": ("media-graphics", "ITU-T T.88 JBIG2 bilevel decoder: generic/refinement/text/halftone regions, symbol dicts, PDF globals",
              ["jbig2", "t88", "bilevel", "mq", "huffman", "mmr", "symbol", "pdf", "hayro", "二值图像"]),
    "jpeg": ("media-graphics", "ITU-T T.81 JPEG: baseline/extended/progressive decoder for PDF color transforms and Annex K baseline encoder",
             ["jpeg", "jpg", "t81", "baseline", "progressive", "encoder", "decoder", "dct", "huffman", "图像"]),
    "jpeg2000": ("media-graphics", "JPEG 2000 J2K/JP2 decoder: EBCOT/MQ, 5/3 and 9/7 wavelets, RCT/ICT, palettes, reduced resolution",
                 ["jpeg2000", "j2k", "jp2", "jpx", "ebcot", "wavelet", "mq", "pdf", "hayro", "图像"]),
    "jq": ("query-lang", "jq 1.7 / gojq JSON query and transformation language engine",
           ["jq", "json", "query", "filter", "transform", "gojq", "查询"]),
    "json": ("data-formats", "Strict RFC 8259 JSON parser with lossless numbers, JSON Pointer and RFC 8785 canonical output",
             ["json", "rfc8259", "parser", "serialize", "jcs", "canonical", "json-pointer", "序列化"]),
    "json5": ("data-formats", "JSON5, JSONC and strict JSON parse/serialize with JSON Pointer and JSON Patch",
              ["json5", "jsonc", "json", "json-patch", "json-pointer", "comments", "配置"]),
    "jsonpath": ("query-lang", "RFC 9535 JSONPath with JSON Pointer, JSON Patch and JSON Merge Patch",
                 ["jsonpath", "json", "query", "json-pointer", "json-patch", "merge-patch", "查询"]),
    "jsonschema": ("query-lang", "JSON Schema 2020-12/2019-09/07/04 compiler and validator with format checks",
                   ["jsonschema", "json-schema", "validation", "schema", "draft2020-12", "format", "校验"]),
    "jwt": ("crypto-auth", "JWS/JWT/JWK with HS256/384/512, strict claim validation and alg:none rejection",
            ["jwt", "jws", "jwk", "hs256", "hmac", "token", "auth", "鉴权"]),
    "kdl": ("data-formats", "KDL v2.0 (and v1 compat) document parser and canonical/compact serializer",
            ["kdl", "config", "document", "parser", "serializer", "配置"]),
    "lepton": ("media-graphics", "Lossless JPEG recompression for 8-bit sequential (SOF0/SOF1) and progressive (SOF2) with exact restoration",
               ["lepton", "jpeg", "lossless", "recompression", "range-coding", "progressive", "image", "无损压缩"]),
    "lua": ("query-lang", "Lua 5.4 bytecode compiler and sandboxed register VM with GC and resource limits",
            ["lua", "script", "vm", "interpreter", "sandbox", "bytecode", "脚本"]),
    "lww": ("core-utils", "Last-Write-Wins CRDT primitives (Revision, LwwRegister, LwwMap) with deterministic tie-break & conflict merge",
            ["lww", "crdt", "register", "map", "tombstone", "lamport", "协同"]),
    "dstate_sync": ("core-utils", "Delta-State CRDT sync core: clocks, birth_ver guards, causal frontiers, rosters, reconcile & BLAKE3 manifests",
                    ["crdt", "sync", "delta-state", "hlc", "frontier", "reconcile", "roster", "blake3", "manifest", "同步"]),
    "seep": ("web-net", "Sans-IO encrypted mesh synchronization, invitations, rendezvous relay, and passive object-store replication",
             ["mesh", "sync", "crdt", "tls", "relay", "rendezvous", "offline", "synchronization"]),
    "ansi": ("core-utils", "Terminal styles, color-level detection (NO_COLOR/FORCE_COLOR), escape-aware strip/width/wrap, OSC 8, sanitize",
             ["ansi", "color", "colour", "terminal", "style", "chalk", "strip-ansi", "string-width", "wrap", "truncate", "hyperlink", "sanitize", "颜色", "终端"]),
    "maps": ("core-utils", "Go maps-style helpers for the built-in Map: sorted keys and entries, get_or, merge, filter, invert",
             ["map", "maps", "hashmap", "dictionary", "entries", "merge", "invert", "go-maps", "映射"]),
    "portmapper": ("web-net", "Sans-IO NAT-PMP (RFC 6886), PCP (RFC 6887), UPnP IGD codecs and a renewing port mapper state machine",
                   ["portmapper", "nat-pmp", "pcp", "upnp", "igd", "ssdp", "soap", "port-forwarding", "端口映射"]),
    "sctp": ("web-net", "Sans-IO SCTP (RFC 9260) for WebRTC data channels with DCEP, partial reliability, stream reset and interleaving",
             ["sctp", "webrtc", "datachannel", "data-channel", "dcep", "dtls", "sans-io", "rfc9260", "rfc8831", "crc32c", "数据通道"]),
    "par": ("core-utils", "Data parallelism on scoped threads: ordered map, fallible map with stable errors, bounded producer pipeline",
            ["parallel", "threads", "map", "pipeline", "workers", "backpressure", "concurrency", "scope"]),
    "progress": ("core-utils", "Sans-IO progress bars and spinners: indicatif templates, rate/ETA, human bytes/durations, redraw and log mode",
                 ["progress", "progress-bar", "bar", "spinner", "indicatif", "eta", "bytes", "duration", "throttle", "terminal", "进度条"]),
    "markdown": ("markup-docs", "CommonMark + GFM Markdown parser, stream parser, AST serializer, HTML renderer, plain-text preview and math",
                 ["markdown", "commonmark", "gfm", "html", "ast", "md", "math", "streaming", "渲染"]),
    "masque": ("web-net", "Sans-IO RFC 9297/9298/9484 HTTP Datagrams, CONNECT-UDP and CONNECT-IP codecs",
              ["masque", "connect-udp", "connect-ip", "capsule", "http-datagram", "rfc9298", "quic", "proxy", "sans-io"]),
    "mermaid": ("markup-docs", "Mermaid parser, layout and themed SVG for 21 diagram kinds",
                ["mermaid", "diagram", "flowchart", "sequence", "svg", "layout", "dagre", "theme", "uml", "gantt", "pie", "chart", "图表"]),
    "mldsa65": ("crypto-auth", "FIPS 204 ML-DSA-65 key generation, deterministic and hedged signing, and strict verification",
                ["ml-dsa", "mldsa65", "dilithium", "fips204", "post-quantum", "signature", "pqc", "后量子签名"]),
    "mldsa87": ("crypto-auth", "FIPS 204 ML-DSA-87 key generation, deterministic and hedged signing, and strict verification",
                ["ml-dsa", "mldsa87", "dilithium", "fips204", "post-quantum", "signature", "pqc", "后量子签名"]),
    "mlkem_core": ("crypto-auth", "Shared FIPS 203 ML-KEM-768 and ML-KEM-1024 arithmetic and key encapsulation core",
                   ["mlkem", "ml-kem", "fips203", "post-quantum", "kem"]),
    "mlkem1024": ("crypto-auth", "FIPS 203 ML-KEM-1024 key encapsulation with constant-time implicit rejection",
                  ["mlkem", "ml-kem", "ml-kem-1024", "fips203", "post-quantum", "pqc", "kem", "后量子"]),
    "mlkem768": ("crypto-auth", "FIPS 203 ML-KEM-768 key encapsulation and X25519MLKEM768 hybrid key agreement",
                 ["mlkem", "ml-kem", "kyber", "fips203", "post-quantum", "pqc", "x25519mlkem768", "kem", "后量子"]),
    "mime": ("web-net", "MIME headers, multipart, quoted-printable, and structured file signature detection",
             ["mime", "content-type", "multipart", "form-data", "accept", "quoted-printable", "file-signature", "文件类型"]),
    "mp4": ("media-graphics", "ISO BMFF / MP4 / fMP4 zero-copy demuxer with MSE segment parsing and codec strings",
            ["mp4", "isobmff", "fmp4", "demux", "mse", "h264", "aac", "视频"]),
    "mqtt": ("web-net", "Sans-IO MQTT 3.1.1/5.0 packet codec, streaming decoder and topic matching",
             ["mqtt", "iot", "pubsub", "broker", "topic", "packet", "消息队列"]),
    "msgpack": ("data-formats", "MessagePack codec with timestamp ext, canonical encoding and streaming decode",
                ["msgpack", "messagepack", "binary", "serialization", "timestamp", "序列化"]),
    "netaddr": ("web-net", "IPv4/IPv6 addresses, normalized CIDR, numeric endpoints and longest-prefix routing",
                ["ip", "ipv4", "ipv6", "cidr", "socket", "lpm", "routing"]),
    "noise": ("crypto-auth", "Sans-IO Noise IK, IKpsk2 and hybrid post-quantum IKhfs+psk2 (X25519 + ML-KEM-768), ChaChaPoly, BLAKE2s",
              ["noise", "ik", "ikpsk2", "ikhfs", "handshake", "blake2s", "chacha20", "x25519", "ml-kem", "post-quantum"]),
    "openapi": ("core-utils", "OpenAPI 3.0/3.1 JSON+YAML loader, $ref resolution, validation and request routing",
                ["openapi", "swagger", "api", "ref", "schema", "routing", "接口文档"]),
    "font_subset": ("media-graphics", "TrueType, CFF1 and CFF2 subsetting, HVAR mappings, embedding permissions and bare CFF1 CID export",
                    ["font", "subset", "opentype", "truetype", "cff", "cff2", "hvar", "cidfont", "pdf", "cmap", "字体"]),
    "katex_fonts": ("media-graphics", "Twenty original KaTeX TrueType math fonts with per-face link-time stripping",
                    ["katex", "fonts", "truetype", "ttf", "math", "ofl", "字体"]),
    "opencc": ("markup-docs", "OpenCC dictionary packs and staged longest-prefix Chinese text conversion with UTF-8 byte edits",
               ["opencc", "chinese", "simplified", "traditional", "简繁转换"]),
    "opentype": ("media-graphics", "OpenType/TrueType (SFNT + TTC) binary font parser: cmap, hmtx/vmtx, kern, fvar/avar & glyf outlines",
                 ["opentype", "truetype", "font", "sfnt", "ttc", "cmap", "glyf", "fvar", "variable-font", "字体"]),
    "ordered_collections": ("core-utils", "OrderedMap/OrderedSet, LruCache (entry/weight), Deque, FifoQueue, BoundedFifoMap, Iter & seq",
                            ["ordered-map", "ordered-set", "deque", "fifo", "queue", "bounded-fifo-map", "lru", "lru-cache", "cache", "collections", "iterator", "seq", "hashmap", "fnv1a", "集合"]),
    "path": ("core-utils", "Pure-string cross-platform POSIX and Windows path manipulation (join, resolve, normalize, relative, parse)",
             ["path", "posix", "win32", "filepath", "normalize", "resolve", "relative", "unc", "路径"]),
    "pdf": ("markup-docs", "PDF 1.4 builder with TrueType and CFF CIDFonts, caller-shaped glyph runs, vectors and images",
            ["pdf", "document", "export", "vector", "font", "cidfont", "tounicode", "glyph-run", "flate", "文档生成"]),
    "rgbe": ("media-graphics", "Radiance RGBE .hdr/.pic codec: flat/old/adaptive RLE, XYZE, 8 orientations, three.js-exact f32/f16, encoder",
             ["rgbe", "hdr", "radiance", "pic", "xyze", "rle", "half-float", "float16", "ibl", "image", "高动态范围"]),
    "bmp": ("media-graphics", "BMP/DIB decoder with bitfields and RLE, and RGB8/RGBA8 BMP encoder",
            ["bmp", "dib", "rle", "image", "bitmap", "rgba"]),
    "ico": ("media-graphics", "ICO and CUR directories, PNG/DIB and AND mask decoding by index or target size, multi-frame PNG encoding",
            ["ico", "cur", "icon", "cursor", "png", "dib"]),
    "tiff": ("media-graphics", "Baseline TIFF 6.0 first-image decoder to RGBA8: raw/PackBits/LZW/Deflate strips, predictor, 8/16-bit, palette",
             ["tiff", "tif", "image", "decoder", "lzw", "packbits", "deflate", "predictor", "rgba", "图片解码"]),
    "image_resize": ("media-graphics", "Separable RGBA8 resizing with nearest, triangle, cubic, Gaussian and Lanczos filters",
                     ["image", "resize", "resampling", "lanczos", "catmull-rom", "alpha"]),
    "png": ("media-graphics", "RFC 2083 PNG codec: full decode (all color types/depths/Adam7/PLTE/tRNS/iCCP/pHYs) + 8-bit & indexed encode",
            ["png", "image", "codec", "rfc2083", "adam7", "plte", "trns", "iccp", "flate", "图像"]),
    "preflate": ("compression-archive", "Bit-exact RFC 1951 DEFLATE stream analyzer and reconstructor with compact PF corrections and bomb limits",
                 ["preflate", "deflate", "zlib", "rfc1951", "recompress", "bit-exact", "compression", "重压缩"]),
    "promql": ("query-lang", "Prometheus PromQL parser, formatter and in-memory instant/range evaluator",
               ["promql", "prometheus", "metrics", "query", "timeseries", "监控"]),
    "prompt": ("core-utils", "Sans-IO terminal prompts: grapheme line editor, input, password, confirm, fuzzy (multi-)select, non-TTY parse",
               ["prompt", "input", "select", "multiselect", "confirm", "password", "readline", "line-editor", "interactive", "dialoguer", "inquire", "huh", "交互提示"]),
    "prop": ("core-utils", "Property testing, strict tape replay, pt1 tokens, same-cause shrinking, mutation gate, coverage and BFS",
             ["prop", "property-testing", "quickcheck", "shrinking", "ddmin", "model-checking", "bfs", "mutation", "coverage", "性质测试"]),
    "protobuf": ("data-formats", "Protocol Buffers wire codec, .proto schema parser and dynamic messages with JSON mapping",
                 ["protobuf", "proto", "grpc", "varint", "schema", "serialization", "序列化"]),
    "netstack": ("web-net", "Sans-IO IPv4/IPv6 TCP and UDP stack for transparent capture and virtual endpoints",
                 ["tcp", "udp", "icmp", "ipv4", "ipv6", "tun", "sans-io"]),
    "proxy": ("web-net", "Sans-IO SOCKS5 and HTTP CONNECT/forward proxy codecs with proxy URL parsing",
              ["proxy", "socks5", "connect", "http-proxy", "tunnel", "no_proxy", "代理"]),
    "webpki_roots": ("web-net", "Mozilla WebPKI root CAs (CCADB, Websites trust bit) as embedded DER with Mozilla-applied name constraints",
                     ["webpki", "roots", "ca", "trust-anchor", "mozilla", "ccadb", "x509", "tls", "根证书"]),
    "psl": ("web-net", "Mozilla Public Suffix List (ICANN/Private, wildcards, exceptions, UTS #46, same-site) with O(log N) lookup",
            ["psl", "public-suffix", "etld", "domain", "registrable-domain", "same-site", "uts46", "punycode", "域名"]),
    "qrcode": ("media-graphics", "ISO/IEC 18004 QR code encoder, Reed-Solomon matrix & grayscale luma decoder, and SVG/RGBA/PGM/ASCII renderers",
               ["qrcode", "qr", "barcode", "reed-solomon", "svg", "encoder", "二维码"]),
    "regex": ("query-lang", "Linear-time regex engine (RE2/Rust syntax): Unicode, captures, RegexSet, SIMD prefilters, Bytes ranges",
              ["regex", "regexp", "re2", "pattern", "match", "unicode", "simd", "bytes", "grep", "正则"]),
    "dtls": ("web-net", "Sans-IO DTLS 1.2 client and server for WebRTC: SDP fingerprints, use_srtp key export, cookies",
             ["dtls", "dtls12", "webrtc", "rfc6347", "rfc5764", "use_srtp", "srtp", "fingerprint", "handshake", "sans-io", "加密传输"]),
    "ecma_regex": ("query-lang", "ECMA-262 backtracking regex engine: lookaround, backreferences, named groups, Unicode properties, fuel",
                   ["regex", "regexp", "ecma", "ecmascript", "lookbehind", "lookahead", "backreference", "unicode", "utf16", "正则"]),
    "js": ("query-lang", "Sandboxed ES5+ES6 bytecode JS VM: NaN-boxing, Arena GC, JSShape IC, fuel and memory quotas",
           ["javascript", "ecmascript", "vm", "bytecode", "sandbox", "js"]),
    "quic": ("web-net", "Sans-IO QUIC v1 client, server, endpoint: Retry, migration, ECN, PMTUD, DATAGRAM, multipath (RFC 9000/9221)",
             ["quic", "rfc9000", "rfc9001", "rfc9002", "rfc9221", "rfc8899", "udp", "datagram", "transport", "server", "endpoint", "migration", "nat-rebinding", "ecn", "pmtud", "key-update", "retry", "multipath", "address-discovery", "nat-traversal", "sans-io", "传输协议"]),
    "resp": ("web-net", "Sans-IO Redis RESP2/RESP3 codec, streaming decoder, pipelines and cluster slot hashing",
             ["resp", "redis", "resp3", "pipeline", "cluster", "protocol", "缓存"]),
    "rough": ("media-graphics", "Deterministic hand-drawn sketch geometry generator (Rough.js-style fills, strokes, arrows, arcs, freedraw)",
              ["rough", "sketch", "hachure", "geometry", "vector", "hand-drawn", "canvas", "手绘"]),
    "seep_fs": ("core-utils", "Pure-Pion Seep filesystem sync core: causal deltas, conflict projection, .seepignore and local archives",
                ["seep", "filesystem", "sync", "crdt", "ignore", "conflict", "projection", "archive", "文件同步"]),
    "seep_lan": ("web-net", "Pure Sans-IO local discovery and dial planning for seep peers: DNS-SD descriptors and 128-byte UDP beacons",
                 ["seep", "lan", "discovery", "dns-sd", "mdns", "beacon", "dial", "p2p", "sans-io", "局域网发现"]),
    "seep_mailbox": ("web-net", "Pure Sans-IO bounded store-and-forward HTTP mailbox for sealed seep objects implementing seep::BlindStore",
                     ["seep", "mailbox", "blind-store", "store-and-forward", "http", "relay", "sans-io", "邮箱"]),
    "seep_quic": ("web-net", "Sans-IO P2P QUIC endpoint: raw keys, X25519MLKEM768, multipath over relay and direct, NAT traversal, relay",
                  ["p2p", "quic", "multipath", "nat-traversal", "relay", "endpoint", "raw-public-key", "rfc7250", "mlkem768", "peer-to-peer"]),
    "seep_s3": ("web-net", "Pure Sans-IO AWS S3 SigV4 request signer and strict ListObjectsV2/GetObject/PutObject/DeleteObject XML codec",
                ["s3", "sigv4", "aws", "object-storage", "sans-io", "xml", "http", "对象存储"]),
    "seep_webdav": ("web-net", "Pure Sans-IO RFC 4918 WebDAV codec: PROPFIND XML, MKCOL planner, atomic PUT->MOVE and redirect guard",
                    ["webdav", "rfc4918", "propfind", "mkcol", "sans-io", "xml", "http", "网盘"]),
    "strsim": ("core-utils", "Unicode scalar edit distances and string similarity, including unrestricted Damerau-Levenshtein",
               ["fuzzy", "string-similarity", "levenshtein", "damerau", "jaro-winkler", "hamming", "dice"]),
    "roaring": ("core-utils", "Compressed 32-bit Roaring bitmap with array, bitmap and run containers and portable serialization",
                ["bitmap", "roaring", "compressed-set", "rank", "select", "inverted-index"]),
    "rtree": ("core-utils", "Dynamic height-balanced 2D R-tree spatial index with STR bulk loading, range queries, hit-test and k-NN",
              ["rtree", "spatial-index", "bbox", "str", "knn", "nearest-neighbor", "geometry", "空间索引"]),
    "rtp": ("web-net", "RTP/RTCP, header extensions, feedback and SRTP/SRTCP (AES-CM, AES-GCM) for WebRTC",
            ["rtp", "rtcp", "srtp", "webrtc", "media", "aes-gcm", "音视频传输"]),
    "sdp": ("web-net", "WebRTC SDP/JSEP parser and lossless serializer with BUNDLE, ICE and simulcast",
            ["sdp", "webrtc", "jsep", "ice", "simulcast", "offer-answer", "音视频"]),
    "semver": ("core-utils", "SemVer 2.0.0 parsing, precedence comparison and Cargo-style version requirements",
               ["semver", "version", "versionreq", "cargo", "compare", "版本号"]),
    "sha3": ("crypto-auth", "FIPS 202 SHA3-224/256/384/512, SHAKE128/256 XOFs and the Keccak-f[1600] permutation",
             ["sha3", "keccak", "shake", "shake128", "shake256", "fips202", "xof", "hash", "哈希"]),
    "slices": ("core-utils", "Go slices / Rust iterator helpers for Array: map, filter, fold, stable sort_by, binary_search, dedup, chunks",
               ["slice", "slices", "array", "sort", "binary-search", "dedup", "map", "filter", "iterator", "数组"]),
    "sql": ("query-lang", "SQLite/PostgreSQL SQL lexer, AST parser, canonical formatter and static analyzer",
            ["sql", "sqlite", "postgresql", "parser", "ast", "formatter", "数据库"]),
    "sqlite": ("query-lang", "Pure Pion SQLite database engine with SQLite 3 file interoperability, WAL and rollback journaling",
               ["sqlite", "sql", "database", "wal", "storage", "数据库"]),
    "sqlite_crypto": ("crypto-auth", "Authenticated page codecs for SQLite main files and WAL frames",
                      ["sqlite", "page-codec", "encryption", "wal"]),
    "sqlite_ext": ("query-lang", "SQLite extension registry and SQL functions including JSON, FTS5 and R-Tree",
                   ["sqlite", "extensions", "json", "fts5", "rtree"]),
    "sqlite_sql": ("query-lang", "SQLite SQL parser, planner and executor with an in-memory catalog",
                   ["sqlite", "sql", "query", "planner", "executor"]),
    "sqlite_storage": ("data-formats", "SQLite file storage with a pager, B-trees, rollback journals, WAL and OPFS support",
                       ["sqlite", "pager", "btree", "journal", "wal", "opfs"]),
    "sqlite_verify_core": ("data-formats", "Verified SQLite file-format primitives for pages, records and WAL frames",
                           ["sqlite", "file-format", "lean", "verification"]),
    "sse": ("web-net", "WHATWG Server-Sent Events (EventSource) streaming parser and encoder",
            ["sse", "eventsource", "server-sent-events", "streaming", "llm", "推送"]),
    "ssh": ("crypto-auth", "OpenSSH wire format, keys, fingerprints, certificates, SSHSIG and authorized_keys",
            ["ssh", "openssh", "ed25519", "certificate", "fingerprint", "authorized_keys", "sshsig", "密钥"]),
    "ecma_string": ("core-utils", "ECMA-262 default lowercase and whitespace trimming with Unicode 17",
                    ["ecmascript", "javascript", "lowercase", "strings", "trim", "unicode"]),
    "strs": ("core-utils", "Go strings / Rust str helpers: Unicode case, trim, UTF-8 byte truncation, split, fields, lines, pad, parse_int",
             ["string", "strings", "str", "text", "split", "trim", "case", "utf8", "parse-int", "字符串"]),
    "table": ("core-utils", "Terminal tables: comfy-table column fitting, ASCII/Unicode/Markdown/kubectl borders, CJK and styled cells",
              ["table", "tables", "column", "columns", "tabwriter", "comfy-table", "markdown", "terminal", "cli", "表格"]),
    "structured_fields": ("web-net", "RFC 9651 (ex-8941) HTTP Structured Field Values parser, serializer & browser header helpers",
                          ["http", "structured-fields", "sfv", "rfc9651", "rfc8941", "headers", "priority", "permissions-policy", "结构化字段"]),
    "sparse_strip": ("media-graphics", "Antialiased sparse-strip path rasterizer with fills, strokes, clips and layers",
                     ["graphics", "rasterizer", "vello", "kurbo", "path", "clip"]),
    "turn": ("web-net", "Sans-IO TURN client, ChannelData framing, and long-term authentication",
             ["turn", "stun", "relay", "nat", "webrtc", "rfc8656"]),
    "stun": ("web-net", "RFC 8489 STUN codec with integrity/fingerprint and Sans-IO ICE state machine",
             ["stun", "ice", "webrtc", "nat", "turn", "fingerprint", "穿透"]),
    "svg": ("markup-docs", "SVG path parsing, transforms, exact geometry, DOM, shape-to-path and SVGO-style optimizer",
            ["svg", "path", "bezier", "transform", "vector", "optimize", "矢量图"]),
    "cpio": ("compression-archive", "Streaming POSIX ODC writer and bounded ODC, newc, and crc archive reader",
             ["cpio", "archive", "odc", "newc", "crc", "streaming", "归档"]),
    "tar": ("compression-archive", "USTAR/PAX/GNU tar streaming reader/writer with sparse files and path-traversal guards",
            ["tar", "archive", "ustar", "pax", "gnu", "sparse", "归档"]),
    "template": ("markup-docs", "Jinja2/MiniJinja-compatible template engine with inheritance, macros and auto-escaping",
                 ["template", "jinja2", "minijinja", "render", "macro", "escape", "模板"]),
    "texmath": ("markup-docs", "TeX math parser, KaTeX-compatible MathML serializer and box layout IR",
                ["tex", "latex", "math", "katex", "mathml", "formula", "数学公式"]),
    "texmath_outline": ("markup-docs", "Pure-outline vector DisplayList and standalone SVG renderer for texmath using caller-supplied OpenType fonts",
                        ["tex", "latex", "math", "svg", "outline", "opentype", "vector", "数学公式", "轮廓"]),
    "threep": ("media-graphics", "Three.js r187-style pure-Pion 3D engine facade re-exporting math, scene, shaders, loaders and renderer",
               ["threep", "threejs", "3d", "scene", "mesh", "webgl", "webgpu", "renderer", "facade", "三维引擎"]),
    "threep_animation": ("media-graphics", "Keyframes, AnimationClip, AnimationMixer and skeletal/node animation tracks for ThreeP",
               ["threep", "threejs", "3d", "animation", "keyframe", "mixer", "clip", "skeletal", "动画"]),
    "threep_controls": ("media-graphics", "Pure-Pion Spherical coordinates and OrbitControls camera controller for ThreeP",
               ["threep", "threejs", "3d", "controls", "orbit", "camera", "spherical", "相机控制"]),
    "threep_core": ("media-graphics", "Scene graph, Object3D, BufferGeometry, cameras, Raycaster, instancing and skinning for ThreeP",
               ["threep", "threejs", "3d", "scene-graph", "object3d", "camera", "raycaster", "geometry", "场景图"]),
    "threep_geometries": ("media-graphics", "Procedural 3D geometries, curves, Shape/Path, earcut triangulation and RoundedBoxGeometry for ThreeP",
               ["threep", "threejs", "3d", "geometry", "mesh", "extrude", "tube", "earcut", "curve", "几何体"]),
    "threep_lights": ("media-graphics", "Ambient, hemisphere, directional, point and spot light builders for ThreeP scenes",
               ["threep", "threejs", "3d", "lights", "directional", "point-light", "spot-light", "lighting", "光照"]),
    "threep_loaders": ("media-graphics", "glTF 2.0/GLB, Wavefront OBJ/MTL and STL scene loaders built on pure-Pion parsers",
               ["threep", "threejs", "3d", "loader", "gltf", "glb", "obj", "mtl", "stl", "模型加载"]),
    "threep_materials": ("media-graphics", "PBR, basic, lambert, phong, line, points, sprite and ShaderMaterial definitions for ThreeP",
               ["threep", "threejs", "3d", "material", "pbr", "shader-material", "uniform", "blending", "材质"]),
    "threep_math": ("media-graphics", "Pure-Pion 3D math: vectors, matrices, quaternions, Euler, colors, bounds, planes, frustum and rays",
               ["threep", "threejs", "3d", "math", "vector", "matrix4", "quaternion", "color", "frustum", "ray", "数学"]),
    "threep_postprocessing": ("media-graphics", "EffectComposer, RenderPass, ShaderPass, OutputPass and UnrealBloomPass for ThreeP",
               ["threep", "threejs", "3d", "postprocessing", "bloom", "composer", "shader-pass", "后处理"]),
    "threep_renderer": ("media-graphics", "Pure-Pion WebGLRenderer state machine, shader pipeline, PMREM and pluggable GpuBackend interface",
               ["threep", "threejs", "3d", "renderer", "gpu-backend", "pmrem", "shadow-map", "webgl", "webgpu", "渲染器"]),
    "threep_shaders": ("media-graphics", "Three.js r187 shader chunk generator, GLSL/MSL/HLSL/WGSL compilation and DFG LUT for ThreeP",
               ["threep", "threejs", "3d", "shaders", "glsl", "msl", "hlsl", "wgsl", "dfg", "着色器"]),
    "threep_textures": ("media-graphics", "Textures, DataTexture, DepthTexture, RenderTarget and PNG/JPEG/WebP/BMP/GIF/HDR loaders for ThreeP",
               ["threep", "threejs", "3d", "texture", "render-target", "depth-texture", "hdr", "rgbe", "纹理"]),
    "thumbhash": ("media-graphics", "Compact image placeholder encoder and decoder (evanw/thumbhash): RGBA, average color and aspect ratio",
                  ["thumbhash", "placeholder", "image", "blurhash", "dct", "rgba", "缩略图"]),
    "time": ("core-utils", "Civil date/time/timestamp/duration types with RFC 3339, RFC 2822, HTTP-date and ISO 8601",
             ["time", "date", "datetime", "timestamp", "rfc3339", "duration", "iso8601", "时间"]),
    "tls13": ("web-net", "Sans-IO TLS 1.3 client and server for TCP (RFC 8446) and QUIC v1 (RFC 9001), RFC 7250 raw public keys",
              ["tls", "tls13", "rfc8446", "quic", "rfc9001", "handshake", "server", "mtls", "rfc7250", "raw-public-key", "x25519", "x25519mlkem768", "post-quantum", "ech", "rfc9849", "aes-gcm", "chacha20", "p384", "pinning", "webpki", "sans-io", "加密传输"]),
    "toml": ("data-formats", "TOML v1.0.0 parser and order-preserving serializer with toml-test JSON encoding",
             ["toml", "config", "parser", "serializer", "cargo", "配置"]),
    "totp": ("crypto-auth", "RFC 4226 HOTP, RFC 6238 TOTP (SHA-1/256/512, replay window) and otpauth:// URI codec",
             ["totp", "hotp", "otp", "otpauth", "2fa", "mfa", "rfc4226", "rfc6238", "动态口令"]),
    "tzdb": ("core-utils", "Embedded IANA time zone database with TZif lookup and canonical aliases",
             ["tzdb", "tzdata", "timezone", "time-zone", "iana", "tzif", "zoneinfo", "dst", "时区"]),
    "unicode_bidi": ("markup-docs", "Unicode 16 UAX #9 bidirectional algorithm: levels, reordering and mirroring",
                     ["bidi", "uax9", "rtl", "arabic", "hebrew", "unicode", "双向文本"]),
    "unicode_linebreak": ("markup-docs", "Unicode 16.0 UAX #14 line breaking with O(n) LineBreakIter and backward-anchored cursor",
                          ["unicode", "uax14", "line-break", "word-wrap", "cjk", "typography", "layout", "断行"]),
    "unicode_norm": ("markup-docs", "Unicode 16.0 NFC, NFD, NFKC and NFKD normalization, combining classes and quick checks",
                     ["unicode", "uax15", "normalization", "nfc", "nfd", "nfkc", "nfkd"]),
    "unicode_props": ("markup-docs", "Unicode 16.0 General_Category, Script and Script_Extensions lookups",
                      ["unicode", "ucd", "uax24", "general-category", "script", "script-extensions"]),
    "unicode_segment": ("markup-docs", "Unicode 16.0 UAX #29 extended grapheme, word and sentence segmentation with O(n) cursors",
                        ["unicode", "uax29", "grapheme", "word-break", "sentence-break", "emoji", "cursor", "segmentation", "分词"]),
    "cjk_typeset": ("markup-docs", "CLREQ Chinese paragraph layout: punctuation squeeze ledger, kinsoku, look-ahead line breaking, justification",
                    ["cjk", "chinese", "typesetting", "clreq", "kinsoku", "line-breaking", "justification", "punctuation", "排版", "标点挤压"]),
    "unicode_width": ("markup-docs", "Unicode 16.0 East Asian Width and terminal display width for scalar values, graphemes and strings",
                      ["unicode", "east-asian-width", "uax11", "terminal", "width", "cjk", "emoji", "字符宽度"]),
    "updater": ("core-utils", "Sans-IO signed release manifests, SemVer rollback guard, bsdiff binary delta (SA-IS) & state machine",
                ["updater", "auto-update", "ed25519", "manifest", "delta", "bspatch", "bsdiff", "suffix-array", "semver", "rollback", "state-machine", "自更新"]),
    "url": ("web-net", "WHATWG URL parser with IDNA/Punycode, IPv4/IPv6, percent-encoding, query params and data: URIs",
            ["url", "uri", "whatwg", "idna", "punycode", "querystring", "percent-encoding", "网址"]),
    "utf16": ("core-utils", "UTF-8/UTF-16 code-unit indexing, surrogate pairs, offset mapping, slicing and string utilities",
              ["utf16", "utf8", "unicode", "surrogate", "code-unit", "offset", "string", "编码"]),
    "uuid": ("crypto-auth", "RFC 9562 UUID v1-v8 and ULID generation/parsing as zero-allocation 128-bit values",
             ["uuid", "ulid", "guid", "uuidv7", "uuidv4", "id", "唯一标识"]),
    "vt100": ("core-utils", "Streaming VT100/xterm emulator with scrollback, dirty rows, DSR/DA1/OSC query replies and input decoder",
              ["vt100", "ansi", "xterm", "terminal", "emulator", "tui", "kitty", "sgr", "dsr", "osc", "终端仿真"]),
    "wasm": ("query-lang", "WebAssembly 1.0/2.0 binary decoder, streaming parser, validator and WAT disassembler",
             ["wasm", "webassembly", "binary", "validator", "wat", "module", "字节码"]),
    "wasm_vm": ("query-lang", "WebAssembly 1.0 sandbox interpreter VM with register IR, fuel metering, memory/stack caps and host linker",
                ["wasm", "wasm_vm", "webassembly", "vm", "interpreter", "sandbox", "fuel", "plugin", "虚拟机"]),
    "webm": ("media-graphics", "EBML/Matroska/WebM zero-copy demuxer with lacing, cues and MSE byte stream support",
             ["webm", "matroska", "mkv", "ebml", "demux", "mse", "视频"]),
    "ogg": ("media-graphics", "RFC 3533 Ogg container page/packet reader and writer with CRC-32 resync, multi-stream and chained streams",
            ["ogg", "rfc3533", "container", "demux", "mux", "crc32", "audio", "音频"]),
    "mp3": ("media-graphics", "MPEG-1/2/2.5 Layer III audio decoder: streaming frames, PCM16/f32 output, ID3 skip, LAME gapless trim",
            ["mp3", "mpeg", "layer3", "audio", "decoder", "pcm", "gapless", "id3", "音频解码"]),
    "gltf": ("media-graphics", "glTF 2.0 / GLB reader: core model, validated indices, typed accessor decoding (stride, normalized, sparse)",
             ["gltf", "glb", "khronos", "3d", "mesh", "accessor", "pbr", "skin", "animation", "三维模型"]),
    "obj": ("media-graphics", "Wavefront OBJ and MTL reader: v/vt/vn/f/l, negative indices, N-gon triangulation, non-indexed mesh export",
            ["obj", "mtl", "wavefront", "3d", "mesh", "geometry", "material", "三维模型"]),
    "image_probe": ("media-graphics", "Image header probe: format, size, orientation of PNG/JPEG/GIF/WebP/HEIF/AVIF/BMP/ICO/TIFF; pixel limit",
                    ["image", "probe", "dimensions", "size", "exif", "orientation", "heic", "avif", "bmp", "ico", "tiff", "pixel-bomb", "图片尺寸"]),
    "stl": ("media-graphics", "Binary and ASCII STL reader/writer: solid-header auto-detect, 64-bit checks, multi-solid ASCII, buffers",
            ["stl", "3d", "mesh", "cad", "binary", "ascii", "triangle", "三维模型"]),
    "webp": ("media-graphics", "WebP static image codec: VP8L lossless encode/decode, VP8 lossy and VP8X alpha",
             ["webp", "image", "vp8", "vp8l", "alpha", "decoder", "encoder", "lossless", "rgba", "图片编解码"]),
    "adb_proto": ("web-net", "Sans-IO ADB: packet codec, AUTH/STLS handshake, stream mux, shell v2, sync, SPAKE2 wireless pairing",
                  ["adb", "android", "debug-bridge", "shell", "sync", "pairing", "spake2", "multiplexer", "安卓调试"]),
    "websocket": ("web-net", "Sans-IO RFC 6455 WebSocket handshake, frame codec, fragmentation, close handling and allocation-free receive",
                  ["websocket", "ws", "rfc6455", "frame", "handshake", "realtime", "实时通信"]),
    "webvtt": ("markup-docs", "W3C WebVTT subtitle parser, cue rich-text payloads and timeline queries",
               ["webvtt", "vtt", "subtitle", "caption", "cue", "video", "字幕"]),
    "wgsl": ("media-graphics", "WGSL frontend (parse, validate, reflect) and WGSL to MSL/GLSL/D3D11 HLSL transpiler",
             ["wgsl", "webgpu", "shader", "msl", "metal", "glsl", "hlsl", "direct3d", "gpu", "着色器"]),
    "tailscale": ("web-net", "Sans-IO Tailscale control, DERP, MagicDNS, WireGuard routing, and Taildrop PeerAPI",
                  ["tailscale", "tailnet", "derp", "wireguard", "magicdns", "taildrop", "sans-io"]),
    "wireguard": ("web-net", "Sans-IO WireGuard: optional hybrid post-quantum handshake, cookies, in-place transport, timers, AllowedIPs",
                  ["wireguard", "vpn", "replay", "cookie", "allowedips", "tunnel", "transport", "ml-kem", "post-quantum"]),
    "woff2": ("media-graphics", "WOFF 2.0 and WOFF 1.0 web font decoders to TrueType/OpenType SFNT",
              ["woff2", "woff", "font", "ttf", "otf", "sfnt", "字体"]),
    "xlsx": ("markup-docs", "Read-only OOXML/ECMA-376 XLSX/XLSM parser: sheets, styles, dates, merges, freeze panes, CSV & ParseLimits",
             ["xlsx", "xlsm", "excel", "spreadsheet", "ooxml", "ecma-376", "opc", "worksheet", "csv", "表格"]),
    "xml": ("data-formats", "XML 1.0 + Namespaces streaming pull parser, read-only DOM and strict writer (XXE-safe)",
            ["xml", "namespace", "dom", "sax", "pull-parser", "writer", "解析"]),
    "xpath": ("query-lang", "W3C XPath 1.0 query engine with all axes and core functions over xml documents",
              ["xpath", "xml", "query", "axes", "selector", "查询"]),
    "yaml": ("data-formats", "YAML 1.2 Core Schema multi-document parser, anchors/merge keys, emitter and JSON output",
             ["yaml", "yml", "config", "parser", "emitter", "anchors", "配置"]),
    "zip": ("compression-archive", "ZIP read/write (store/deflate), ZIP64, data descriptors, SFX, constant-memory streaming reader and writer",
            ["zip", "archive", "zip64", "deflate", "unzip", "compression", "streaming", "压缩包"]),
    "zstd": ("compression-archive", "RFC 8878 Zstandard one-shot and streaming decompressor and compressor, xxHash64, strict Zip Bomb DoS limits",
             ["zstd", "zstandard", "rfc8878", "compression", "decompress", "streaming", "fse", "huffman", "xxhash64", "压缩"]),
}

STOPWORDS = {
    "a", "an", "and", "the", "of", "for", "with", "to", "in", "on", "by", "from", "as", "is", "it", "its",
    "or", "via", "pure", "pion", "zero", "dependency", "dependencies", "world", "free", "native", "wasm32",
    "implementation", "library", "package", "based", "built", "full", "fully", "compatible", "support",
    "supports", "including", "external", "extern", "100",
}


STD_DEP_RE = re.compile(r"^\{\s*std\s*=\s*true\s*\}$")


def is_std_dep(spec):
    """`{ std = true }`: the compiler's standard library package, not one of this registry."""
    return isinstance(spec, str) and STD_DEP_RE.match(spec.strip()) is not None


def fail(msg):
    sys.stderr.write("gen_catalog: error: %s\n" % msg)
    sys.exit(1)


def warn(msg):
    sys.stderr.write("gen_catalog: hint: %s\n" % msg)


def parse_toml_subset(path):
    """Minimal TOML reader for the flat manifests used here.

    Returns {section: {key: value}} where top-level keys live under "".
    Basic strings are unquoted; other values (inline tables, numbers) are kept raw.
    """
    data = {"": {}}
    section = ""
    with open(path, encoding="utf-8") as f:
        for lineno, raw in enumerate(f, 1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            m = re.match(r"^\[\s*([A-Za-z0-9_.\-]+)\s*\]\s*(#.*)?$", line)
            if m:
                section = m.group(1)
                data.setdefault(section, {})
                continue
            m = re.match(r'^("?)([A-Za-z0-9_\-]+)\1\s*=\s*(.*)$', line)
            if not m:
                continue
            key, val = m.group(2), m.group(3).strip()
            sm = re.match(r'^"((?:\\.|[^"\\])*)"\s*(#.*)?$', val)
            if sm:
                val = sm.group(1).encode("utf-8").decode("unicode_escape").encode("latin-1").decode("utf-8")
            data[section][key] = val
    return data


def strip_markdown(text):
    text = re.sub(r"!\[[^\]]*\]\([^)]*\)", "", text)
    text = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = text.replace("**", "").replace("__", "").replace("`", "")
    return re.sub(r"\s+", " ", text).strip()


def truncate(text, limit):
    if len(text) <= limit:
        return text
    cut = text[: limit - 1]
    if " " in cut:
        cut = cut[: cut.rindex(" ")]
    return cut.rstrip(" ,;:-(") + "…"


def readme_summary(subdir):
    path = os.path.join(ROOT, subdir, "README.md")
    if not os.path.isfile(path):
        return ""
    para = []
    with open(path, encoding="utf-8") as f:
        for raw in f:
            line = raw.strip()
            if not line:
                if para:
                    break
                continue
            if line.startswith(("#", "|", "```", ">", "<!--", "- ", "* ")) and not para:
                continue
            para.append(line)
    text = strip_markdown(" ".join(para))
    m = re.match(r"^(.+?[.!?])(\s|$)", text)
    if m:
        text = m.group(1)
    return truncate(text, SUMMARY_MAX)


def derive_keywords(name, summary):
    words = [name] + [p for p in name.split("_") if p and p != name]
    for tok in re.findall(r"[A-Za-z][A-Za-z0-9.+#\-]{2,}", summary):
        t = tok.lower().strip(".-")
        if t and t not in STOPWORDS and not t.isdigit():
            words.append(t)
    out = []
    for w in words:
        if w not in out:
            out.append(w)
        if len(out) >= 8:
            break
    return out


def is_world_free(subdir):
    for path in sorted(glob.glob(os.path.join(ROOT, subdir, "src", "*.pion"))):
        if path.endswith("_test.pion"):
            continue
        with open(path, encoding="utf-8") as f:
            for raw in f:
                code = re.sub(r'"(?:\\.|[^"\\\n])*"', '""', raw)
                code = code.split("//", 1)[0]
                if re.search(r"\bWorld\b", code):
                    return False
    return True


def build_catalog():
    index_files = sorted(glob.glob(os.path.join(ROOT, "index", "*.toml")))
    if not index_files:
        fail("no index/*.toml entries found")
    packages = []
    seen = set()
    for idx in index_files:
        rel = os.path.relpath(idx, ROOT)
        entry = parse_toml_subset(idx)[""]
        for key in ("name", "version", "git", "subdir"):
            if not entry.get(key):
                fail("%s: missing `%s`" % (rel, key))
        name = entry["name"]
        if name != os.path.splitext(os.path.basename(idx))[0]:
            fail("%s: name `%s` does not match file name" % (rel, name))
        if name in seen:
            fail("%s: duplicate package `%s`" % (rel, name))
        seen.add(name)
        if entry["git"] != REGISTRY:
            fail("%s: git `%s` is not the registry `%s`" % (rel, entry["git"], REGISTRY))
        subdir = entry["subdir"]
        manifest_path = os.path.join(ROOT, subdir, "pion.toml")
        if not os.path.isfile(manifest_path):
            fail("%s: %s/pion.toml does not exist" % (rel, subdir))
        manifest = parse_toml_subset(manifest_path)
        pkg = manifest.get("package", {})
        if pkg.get("name") != name:
            fail("%s/pion.toml: name `%s` != index `%s`" % (subdir, pkg.get("name"), name))
        if pkg.get("version") != entry["version"]:
            fail("%s/pion.toml: version `%s` != index `%s` (%s)" % (subdir, pkg.get("version"), entry["version"], rel))
        deps = sorted(d for d, spec in manifest.get("dependencies", {}).items() if not is_std_dep(spec))

        meta = PACKAGE_META.get(name)
        if meta is None:
            summary = readme_summary(subdir) or ("Pion package %s" % name)
            category, keywords = OTHER, derive_keywords(name, summary)
            warn("package `%s` is not in PACKAGE_META; using README summary and category `other` "
                 "-- add a curated entry to scripts/gen_catalog.py" % name)
        else:
            category, summary, keywords = meta
            if category not in CATEGORY_KEYS:
                fail("PACKAGE_META[%s]: unknown category `%s`" % (name, category))
            if not summary or len(summary) > SUMMARY_MAX:
                fail("PACKAGE_META[%s]: summary must be 1..%d chars (got %d)" % (name, SUMMARY_MAX, len(summary)))
            if not keywords or len(set(keywords)) != len(keywords):
                fail("PACKAGE_META[%s]: keywords must be non-empty and unique" % name)

        pkg_entry = {
            "name": name,
            "version": entry["version"],
            "subdir": subdir,
            "category": category,
            "summary": summary,
            "keywords": list(keywords),
            "deps": deps,
            "wasm32": os.path.isfile(os.path.join(ROOT, subdir, "wasm_smoke", "pion.toml")),
            "world_free": is_world_free(subdir),
        }
        # pion SPEC §6: an explicit `null` is a catalog type error, so a `rev` / `branch` pinned
        # entry (no tag) omits `tag` instead of emitting `"tag": null`.
        if entry.get("tag"):
            pkg_entry = {"name": name, "version": entry["version"], "tag": entry["tag"],
                         **{k: v for k, v in pkg_entry.items() if k not in ("name", "version")}}
        packages.append(pkg_entry)

    names = {p["name"] for p in packages}
    for p in packages:
        missing = [d for d in p["deps"] if d not in names]
        if missing:
            fail("package `%s` depends on unpublished package(s): %s" % (p["name"], ", ".join(missing)))
    for stale in sorted(set(PACKAGE_META) - names):
        warn("PACKAGE_META has `%s` but index/%s.toml does not exist" % (stale, stale))

    packages.sort(key=lambda p: p["name"])
    return {
        "schema_version": SCHEMA_VERSION,
        "registry": REGISTRY,
        "package_count": len(packages),
        "packages": packages,
    }


def render_json(catalog):
    return (json.dumps(catalog, indent=2, ensure_ascii=False) + "\n").encode("utf-8")


def render_skill_md(catalog):
    groups = [(key, title) for key, title in CATEGORIES]
    if any(p["category"] == OTHER for p in catalog["packages"]):
        groups.append((OTHER, "Uncategorized / 未分类"))
    out = [
        "<!-- generated by `python3 scripts/gen_catalog.py --skill-md`; do not edit by hand -->",
        "%d packages · registry `%s` · install: `pionc add <name> --registry %s`"
        % (catalog["package_count"], catalog["registry"], catalog["registry"]),
        "Packages support Pion and may use target-specific native acceleration. ✗wasm / ✗world-free flags mark exceptions. "
        "`← a, b` lists in-repo deps.",
    ]
    for key, title in groups:
        pkgs = [p for p in catalog["packages"] if p["category"] == key]
        if not pkgs:
            continue
        out.append("")
        out.append("### %s · `%s` (%d)" % (title, key, len(pkgs)))
        for p in pkgs:
            line = "- `%s` %s — %s" % (p["name"], p["version"], p["summary"])
            flags = []
            if not p["wasm32"]:
                flags.append("✗wasm")
            if not p["world_free"]:
                flags.append("✗world-free")
            if flags:
                line += " [%s]" % " ".join(flags)
            if p["deps"]:
                line += " ← %s" % ", ".join(p["deps"])
            out.append(line)
    return "\n".join(out) + "\n"


def main(argv):
    mode = "write"
    for arg in argv:
        if arg == "--check":
            mode = "check"
        elif arg == "--skill-md":
            mode = "skill-md"
        elif arg in ("-h", "--help"):
            print(__doc__.strip())
            return 0
        else:
            fail("unknown argument `%s` (expected --check, --skill-md or nothing)" % arg)

    catalog = build_catalog()
    if mode == "skill-md":
        sys.stdout.write(render_skill_md(catalog))
        return 0

    data = render_json(catalog)
    if mode == "check":
        try:
            with open(CATALOG_PATH, "rb") as f:
                current = f.read()
        except OSError:
            fail("catalog.json is missing; run `python3 scripts/gen_catalog.py`")
        if current != data:
            fail("catalog.json is stale; run `python3 scripts/gen_catalog.py` and commit the result")
        print("catalog.json is up to date (%d packages)" % catalog["package_count"])
        return 0

    with open(CATALOG_PATH, "wb") as f:
        f.write(data)
    print("wrote catalog.json (%d packages)" % catalog["package_count"])
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
