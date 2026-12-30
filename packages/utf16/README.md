# `utf16` — UTF-8 / UTF-16 Code-Unit Indexing, Surrogate Pairs & Offset Mapping

Zero-dependency, 100% pure-Pion, `World`-free package for UTF-16 code-unit indexing over UTF-8 strings, surrogate-pair handling, UTF-8 ↔ UTF-16 ↔ Unicode scalar offset mapping, UTF-16 slicing, UTF-8 strict/lossy encoding/decoding, and string utilities.

## License

`MIT`

## Public API

- **UTF-16 Code Units & Surrogates**: `len`, `code_unit_at`, `utf16_units`, `compare_utf16`, `slice`, `utf16_slice_from`, `utf16_exact_view`, `utf16_get_view`, `sb_write_substring`
- **Offset Mapping**: `to_utf8_off`, `from_utf8_off`, `utf8_to_scalar_off`, `scalar_to_utf8_off`, `utf16_to_scalar_off`, `scalar_to_utf16_off`, `scalar_len`, `scalars`, `cursor_step`
- **UTF-8 Codec & String Utilities**: `encode_utf8`, `decode_utf8_strict`, `decode_utf8_lossy`, `find`, `find_from`, `rev_find`, `trim`, `trim_start`, `trim_end`, `to_lower`, `to_upper`, `str_replace_all`, `replace_first`, `parse_int`, `escape`, `debug_quote`

## Verification

- **Unit tests**: 4 / 4 test groups pass (`pionc test --only-pkg packages/utf16`), covering ASCII, CJK, astral emoji surrogate pairs, `Send` `ImmArray`-backed `U16Index` cache roundtrips via `U16_CACHE.with_lock`, offset caching, and strict/lossy UTF-8 roundtrips.
- **Native thread safety**: `packages/utf16/thread_smoke` runs 8 native threads concurrently across ASCII, direct-table (`<= 4 KiB`), checkpoint (`> 4 KiB`), ring-eviction (`> 16` strings), and `> 1 MiB` single-slot MRU cache paths in CI (`wrong=0`).
- **4-Mode `wasm_smoke`**: Native debug, Native release, Wasm32 debug (Node + `pion_wasm_rt.mjs`), and Wasm32 release produce byte-identical stdout (`89 B`, `sha256: de7fe5f104d8486f68cccec34aa1bc0918e9ea209e0421c9369a10162ea2941b`).

## Benchmarks

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41, self-hosted)` (`--release`, `AFK-surf/pion@7a164387`) and Node.js via `sh packages/utf16/bench/run_bench.sh` (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved, 32-bit unsigned checksum with zero JS `BigInt`, mandatory stdout SHA-256 verification).

### Workload: UTF-16 code-unit decode + bidirectional UTF-8/UTF-16 offset mapping (2,000 rounds × mixed ASCII/CJK/Emoji, 5,824,000 B)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `node_utf16`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `node_utf16` | 2178.259 | 1967.164 | 2891.867 | 2.67 | 58.12 MiB | 1.00x (baseline) |
| `pion_utf16` | 664.831 | 499.800 | 1049.940 | 8.76 | 1.74 MiB | **3.28x** |

- Verified stdout SHA-256 (`51 B`): `05b2a7e27557b81abc44e6ad30b81b7d2ae68673f17095469802eacdc2ccc50c`
