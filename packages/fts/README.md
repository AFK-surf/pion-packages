# `fts` — Pure Pion Multilingual & Code-Aware Full-Text Search (BM25 / SQLite FTS5 Parity)

Zero-dependency, `World`-free full-text search engine for **Native** and **Wasm32**: multilingual + code-aware tokenizer, in-memory Okapi BM25 inverted index with exact SQLite FTS5 ranking parity, structured tag filtering, and UTF-8-safe snippet extraction with highlight byte spans.

## API

### Tokenizer (`src/tokenizer.pion`)

- `tokenize(text : String) -> Array[String]`
  - **CJK** (Han, Hiragana, Katakana, Hangul): adjacent bigrams plus `u_<char>` unigrams for single-character search.
  - **Unicode case folding**: ASCII, Latin-1 Supplement, Latin Extended-A, Greek, and Cyrillic, folded exactly as SQLite FTS5 `unicode61` does with its default `remove_diacritics 1` (`Café` → `cafe`, `Ÿ` → `y`, `ς` → `σ`). Kana voicing marks, `゠` and `・` are separators.
  - **Code identifiers**: whole lowercased identifier plus `CamelCase` (`GroupSurface` → `group`, `surface`; `HTTPServer` → `http`, `server`) and `snake_case` (`nc_follow` → `nc`, `follow`) parts; all-underscore words are skipped.
  - **References & hashes**: `#1234` → `pr1234`, `1234`; lowercase hex SHAs (length ≥ 7 with at least one digit) emit 6/7/8/10-char prefix tokens.
- `tokenize_query(query : String) -> Array[QueryTerm]`
  - Parses exact terms (`QueryTerm::Exact`), prefix terms `foo*` (`QueryTerm::Prefix`), quoted phrases `"foo bar"` (`QueryTerm::Phrase`), and `NOT` exclusions (`QueryTerm::Not`).
- `fts5_index_text(text : String) -> String`
  - Emits a space-separated normalized token string ready for SQLite FTS5 (`tokenize="unicode61 tokenchars '_'"`), guaranteeing 100% same-source tokenization between in-memory search and SQLite FTS5.
- `fts5_match_expr(query : String) -> String`
  - Formats a query as an SQLite FTS5 `MATCH` expression.

### Inverted Index (`src/index.pion`)

- `Index::new() -> Index` — Okapi BM25 with SQLite FTS5 defaults (`k1 = 1.2`, `b = 0.75`).
- `Index::with_bm25(k1 : Double, b : Double) -> Index` — custom BM25 parameters, clamped to `k1 ∈ [0, 100]`, `b ∈ [0, 1]` (`NaN` falls back to `1.2` / `0.75`; `bm25_score` applies the same clamp).
- `Index::upsert(self, doc_id : Int64, text : String, order_key~ : Int64 = 0L, tags~ : Array[(String, String)] = []) -> Unit`
- `Index::remove(self, doc_id : Int64) -> Bool`
- `Index::len(self) -> Int`
- `Index::search(self, query : String, limit~ : Int = 50, filters~ : Array[(String, String)] = []) -> Array[Hit]`
  - Returns `Hit { doc_id, score, order_key }` sorted by `score` descending (positive Okapi BM25 equal to `-fts5_bm25()`), then `order_key` descending, then `doc_id` ascending.
- `bm25_score(tf, df, doc_len, doc_count, total_tokens, k1~, b~) -> Double`

### Custom analysis

`Index::with_hooks(hooks)` uses default BM25 settings. `Index::with_bm25_and_hooks(k1, b, hooks)` also accepts custom settings.

- `TokenizerHooks.normalizer : Option[(String) -> String]` transforms whole document text and queries before tokenization. The transformed query supplies the operators and terms that search parses.
- `TokenizerHooks.token_expander : Option[(String) -> Array[String]]` receives each base document token. Its output is indexed verbatim. Return lowercase terms matching the `unicode61` folding used by `tokenize_query`, which folds `ü` to `u` and `ê` to `e`. Search uses these postings for exact terms, prefixes and exclusions. Empty terms and duplicates for a single token occurrence are skipped. BM25 document length and quoted phrase positions use the base token sequence.
- Set both fields to `None` to use the default tokenizer. Call the standalone `snippet` with the original text and literal terms to obtain highlight ranges in its UTF-8 output.

### Snippet & Highlights (`src/snippet.pion`)

- `snippet(text : String, query : String, max_chars~ : Int = 120) -> Snippet`
  - Returns `Snippet { text, highlights }` where `text` is truncated to at most `max_chars` Unicode codepoints (never splitting multi-byte UTF-8 characters) with `…` markers when trimmed, and `highlights` are sorted, non-overlapping UTF-8 byte ranges `(start, end)` aligned to codepoint boundaries so `sn.text.slice(start, end)` is always valid UTF-8.

```pion
import "fts"

let idx = fts::Index::new()
idx.upsert(1L, "Hello 中文全文检索 GroupSurface #1234", order_key=100L, tags=[("lang", "zh")])
let hits = idx.search("全文检索 surface", limit=10, filters=[("lang", "zh")])
let sn = fts::snippet("Hello 中文全文检索 GroupSurface #1234", "全文检索", max_chars=40)
```

## Verification

```sh
sh scripts/verify.sh packages/fts
```

### Native + Wasm32 (debug and release)

`wasm_smoke` exercises tokenization, FTS5 expression formatting, indexing, removal, BM25 ranking, tag filtering, and UTF-8 snippet extraction. All four builds produce byte-identical stdout:

```sh
W=$(mktemp -d)
RT="$HOME/.pion/share/pion/pion_wasm_rt.mjs"
pionc build -o "$W/native_debug" packages/fts/wasm_smoke
pionc build --release -o "$W/native_release" packages/fts/wasm_smoke
pionc build --target wasm32 -o "$W/debug.wasm" packages/fts/wasm_smoke
pionc build --release --target wasm32 -o "$W/release.wasm" packages/fts/wasm_smoke
"$W/native_debug" > "$W/nd.out"
"$W/native_release" > "$W/nr.out"
node "$RT" "$W/debug.wasm" > "$W/wd.out"
node "$RT" "$W/release.wasm" > "$W/wr.out"
shasum -a 256 "$W"/*.out
```

## Head-to-Head Benchmark

`sh packages/fts/bench/run_bench.sh 10000` compares Pion Native (`--release`) against SQLite FTS5 in C (`-O3 -lsqlite3`, `:memory:`) and Python `sqlite3` (`:memory:`) on a deterministic 10,000-document multilingual + code corpus (English, Chinese, Japanese, Korean, CamelCase, snake_case, `#PR`, hex SHAs) across 30 diverse queries (exact, CJK, code, phrases, prefixes, `NOT`). Pion tokenizes raw text on the fly during indexing while SQLite FTS5 ingests the same-source `fts5_index_text` tokens; all three produce byte-identical query results verified by `scripts/bench_compare.py` (`--warmup 1 --rounds 5`).

### Index 10,000 docs + 30 queries (620,254 B raw, `sha256:1d044d63afdb2ecb...`)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `sqlite_fts5_c`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 62.901 | 36.785 | 99.725 | 9.86 | 7.18 MiB | 1.84x |
| `sqlite_fts5_c` | 115.457 | 84.150 | 330.889 | 5.37 | 7.16 MiB | 1.00x (baseline) |
| `sqlite_fts5_py` | 196.164 | 154.719 | 281.531 | 3.16 | 17.59 MiB | 0.59x |

### Index 10,000 docs + 600 queries (30 queries × 20 reps, `sha256:742eb42a94d684ec...`)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `sqlite_fts5_c`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 151.629 | 97.858 | 174.389 | 252714.22 | 7.20 MiB | 6.07x |
| `sqlite_fts5_c` | 920.315 | 669.158 | 1380.952 | 1533858.54 | 7.17 MiB | 1.00x (baseline) |
| `sqlite_fts5_py` | 1162.060 | 894.990 | 1215.492 | 1936765.98 | 17.55 MiB | 0.79x |

## Formal Verification (Lean 4)

**12** machine-checked, `0-sorry` Lean 4 theorems (strict standard-axiom whitelist `[propext, Classical.choice, Quot.sound]`, verified via `pionc extract-lean` + Aeneas) cover 11 production `#verify` kernels in `packages/fts/src/`:
- **UTF-8 & Tokenizer (`proofs/FtsProofs/Utf8AndTokenizer.lean`, 5 theorems)**: Unicode scalar sanitization validity, surrogate replacement to 3 UTF-8 bytes, ASCII & Cyrillic case-folding idempotence, and ASCII-word vs CJK disjointness.
- **Snippet & Ranking (`proofs/FtsProofs/SnippetAndRanking.lean`, 7 theorems)**: whitespace normalization idempotence, leading context bounds, RT-3 overflow-proof window end (`snippet_win_end` safe even for `max_chars = Int::MAX`), highlight range strict partial order (irreflexive, transitive), and deterministic `hit_tiebreak_cmp` antisymmetry & zero-iff invariants.
- **Differential Cross-Check**: `proofs/EvalDiff.lean` + native Pion value-comparing harness (`diff -u`, including `INT32_MIN`/`INT32_MAX`/`INT64_MIN`/`INT64_MAX` extremes and out-of-precondition cases).

```sh
LEAN_NUM_THREADS=2 LEAN_MEM_LIMIT=8192 bash packages/fts/proofs/run_proofs.sh
```
