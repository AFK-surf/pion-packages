# pinyin

Single-character Hanyu Pinyin for Native and Wasm32. The embedded single-character tables cover 41,923 Unicode scalars, including supplementary CJK ideographs. Pronunciations follow the table's priority order, with duplicate readings removed and distinct tones retained.

```pion
import "pinyin"

let primary = pinyin::to_pinyin('中')        // Some(Pinyin), plain spelling "zhong"
let readings = pinyin::to_pinyin_multi('行') // xíng, háng, héng, xìng, hàng
let text = pinyin::to_pinyin_string("重庆", separator=" ") // "zhong qing"
let parts = pinyin::to_pinyin_vec("中A", keep_unmapped=false) // ["zhong"]
let initials = pinyin::to_initials("中国A") // "zgA"

// Basic block only (U+4E00..U+9FFF): the extension table is not linked.
let basic = pinyin::to_pinyin_string_basic("一𠀀", separator=" ") // "yi 𠀀"
```

- `to_pinyin` and `to_pinyin_multi` return `None` for an unlisted scalar.
- `Pinyin` exposes `plain()`, `ascii()`, `with_tone()`, `with_tone_num()`, `with_tone_num_end()`, `first_letter()` and `tone()`. For `zhōng`, the numeric forms are `zho1ng` and `zhong1`. Neutral readings have tone 0 and no suffix. `plain()` preserves `ü` and `ê`.
- The string helpers use the primary reading per scalar. They keep unlisted scalars by default, or skip them with `keep_unmapped=false`. `to_pinyin_string` joins the resulting pieces with `separator` (default `""`). This package performs no phrase disambiguation.

## CLDR Han-Latin readings

`to_pinyin_han_latin_basic` selects the CLDR 48 Han-Latin reading for an individual
character in U+4E00..U+9FFF. It returns `None` for unlisted characters and scalars
outside that block. CLDR supplies a preferred reading for context-free
romanization. The CLDR reading for `埔` is `bù`, giving it the initial `b`. The
default table reads it as `pǔ`. The lookup uses only the single-character rules. Phrase
rules and contextual surname readings require application-level disambiguation.

`Pinyin::ascii()` returns the unmarked spelling with `ü` as `v` and `ê` as `e`.
For example, the reading for `女` yields `nv`. Use `plain()` to keep `nü`.

## Plain readings in 0.2.2

`plain()` uses the pronunciation ID to index a table of 1,549 references to 426 distinct strings. This avoids the extra lookup through the spelling metadata. The [0.2.2 measurements](../../BENCHMARKS.md#pinyin-v022) include the size cost for clients that use `plain()`. The bulk string helpers still use their compact byte dictionary, and basic-only clients still omit the extension table.

## Basic block and extension tables

Version 0.2.3 stores one primary ID per scalar in U+4E00..U+9FFF in `pinyin_basic.bin` (41,984 B, 20,924 listed scalars). Only multi-reading lookups use `pinyin_alt.bin` (50,680 B). At the same offset it holds a second ID, the sentinel 2047 for no alternate, or a word offset to a longer list. This removes the group and rank lookup at a cost of 26,948 B in the side table. See the [0.2.3 measurements](../../BENCHMARKS.md#pinyin-v023). `data/pinyin_ext.bin` (59,948 B) covers the other 20,999 listed scalars: CJK Extensions A–H, the two listed compatibility ideographs, U+3007 and the private-use readings of the upstream table. The pinned source has no Extension I readings.

`to_pinyin`, `to_pinyin_multi`, `to_pinyin_vec`, `to_pinyin_string` and `to_initials` read both tables and return the same results as 0.1.0 for every scalar. `to_pinyin_basic`, `to_pinyin_multi_basic`, `to_pinyin_vec_basic`, `to_pinyin_string_basic` and `to_initials_basic` take the same arguments but read only the basic table: other scalars return `None` or count as unmapped. A program that calls only the `*_basic` functions does not link `pinyin_ext.bin`.

Release builds from `size_probe/measure.sh` on Linux x86-64 with Pion `4dead7c2` use the same string helpers as 0.2.0.

| Artifact (B) | full 0.2.0 → 0.2.1 | Change | basic 0.2.0 → 0.2.1 | Change |
| --- | ---: | ---: | ---: | ---: |
| ELF | 159,528 → 135,248 | -15.2% | 101,904 → 77,264 | -24.2% |
| Stripped ELF | 154,184 → 129,720 | -15.9% | 96,776 → 72,312 | -25.3% |
| ELF `.rodata` | 133,600 → 109,344 | -18.2% | 73,664 → 49,376 | -33.0% |
| Wasm32 | 139,310 → 114,213 | -18.0% | 82,961 → 57,314 | -30.9% |
| gzip -9 Wasm32 | 122,237 → 96,895 | -20.7% | 70,424 → 45,134 | -35.9% |

All five single-format Wasm32 probes shrink. Each calls `to_pinyin` and prints just one spelling. The reductions are 18.1% for `plain()`, 13.5% for `with_tone()`, 13.8% for `with_tone_num()`, 9.8% for `with_tone_num_end()` and 21.8% for `first_letter()`.

Among these probes, only `wasm_smoke`, which links all five formats, grows. Its stripped ELF grows from 158,344 to 326,360 B and its Wasm32 module from 143,528 to 193,323 B. It includes static string headers and pointer tables alongside the binary data. With the dense basic index and 8-byte rows for marked and inline-numbered readings, the binary tables total 156,954 B, up from 132,701 B.

In 0.2.1 the `primary` benchmark calls `to_pinyin` and `plain()` and reaches about 0.67× Rust throughput. The `all` benchmark calls `to_pinyin_multi` and formats each reading with `with_tone_num_end()`. The basic variants use the corresponding `*_basic` lookups. Both all-reading measurements are within noise of 1.00× Rust over 31 rounds. Under high load, five rounds gave 0.80× for full and 0.78× for basic. Both `with_tone()` and `with_tone_num()` still allocate a `String` through `spelling_at` on every call. Their speed was not measured separately. See [performance and size measurements](../../BENCHMARKS.md#pinyin-v021).

`integration_test.pion` shows how to combine the library with optional FTS token expansion and Unicode NFKC normalization. The runtime library has no dependencies.

## Data and validation

The extension table retains its bitmap-ranked 64-scalar blocks. All 1,549 readings share the same IDs. The generator emits separate immutable arrays for 426 plain spellings, 24 initials and 1,549 tone suffix spellings. The two other formats use compact length-prefixed UTF-8 rows. String conversion reads plain bytes directly so it can omit the literal arrays. The generator verifies the pinned upstream SHA-256 before reading data. See the [third-party notices](../../THIRD_PARTY_NOTICES.md) for sources and licenses.

```sh
python3 -I -B packages/pinyin/tools/gen_pinyin.py --check
pionc test --only-pkg packages/pinyin
pionc test --only-pkg --target wasm32 packages/pinyin
pionc run --release packages/pinyin/thread_smoke
sh packages/pinyin/size_probe/measure.sh
sh packages/pinyin/bench/run_bench.sh
```
