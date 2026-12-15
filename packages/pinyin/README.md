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
- `Pinyin` exposes `plain()`, `with_tone()`, `with_tone_num()`, `with_tone_num_end()`, `first_letter()` and `tone()`. For `zhōng`, the numeric forms are `zho1ng` and `zhong1`. Neutral readings have tone 0 and no suffix. Unmarked spellings preserve `ü` and `ê`. Applications that accept ASCII `v` for `ü` can apply that convention at the input boundary.
- The string helpers use the primary reading per scalar. They keep unlisted scalars by default, or skip them with `keep_unmapped=false`. `to_pinyin_string` joins the resulting pieces with `separator` (default `""`). This package performs no phrase disambiguation.

## Basic block and extension tables

The data ships as two tables, each loaded by its own `include_bytes`. `data/pinyin_basic.bin` (72,753 B) covers the CJK Unified Ideographs block U+4E00..U+9FFF (20,924 listed scalars) and holds the spellings of all 1,549 readings. `data/pinyin_ext.bin` (59,948 B) covers the other 20,999 listed scalars: CJK Extensions A–H, the two listed compatibility ideographs, U+3007 and the private-use readings of the upstream table. The pinned source has no Extension I readings.

`to_pinyin`, `to_pinyin_multi`, `to_pinyin_vec`, `to_pinyin_string` and `to_initials` read both tables and return the same results as 0.1.0 for every scalar. `to_pinyin_basic`, `to_pinyin_multi_basic`, `to_pinyin_vec_basic`, `to_pinyin_string_basic` and `to_initials_basic` take the same arguments but read only the basic table: other scalars return `None` or count as unmapped. A program that calls only the `*_basic` functions does not link `pinyin_ext.bin`.

Release builds from `size_probe/measure.sh` (Linux x86-64, GNU ld, Pion `d73fd5ed`):

| Release build | hello | full (`to_pinyin_string`) | basic (`to_pinyin_string_basic`) | basic vs full |
| --- | ---: | ---: | ---: | ---: |
| ELF file | 26,360 B | 159,528 B | 101,904 B | −57,624 B (−36.1%) |
| Stripped ELF | 22,952 B | 154,184 B | 96,776 B | −57,408 B (−37.2%) |
| ELF `.rodata` | 864 B | 133,600 B | 73,664 B | −59,936 B (−44.9%) |
| Wasm32 | 4,364 B | 139,310 B | 82,961 B | −56,349 B (−40.4%) |
| gzip -9 Wasm32 | 1,969 B | 122,237 B | 70,424 B | −51,813 B (−42.4%) |

The two tables add 1,822 B over the single 0.1.0 table (130,879 B): 36 B of headers, 272 B of page directory, and 1,514 B (83.1%) because each table deduplicates its alternate-reading lists separately, so 740 lists appear in both. The full-API probe grows by 1,824 B of `.rodata` and 96 B stripped. Lookup speed is in [BENCHMARKS.md](../../BENCHMARKS.md#pinyin-v020).

`integration_test.pion` shows how to combine the library with optional FTS token expansion and Unicode NFKC normalization. The runtime library has no dependencies.

## Data and validation

Each table uses bitmap-ranked 64-scalar blocks, 11-bit primary reading IDs, 13-bit offsets into shared alternate lists, and deduplicated plain and marked spellings. Reading IDs are shared, so the spelling rows live only in the basic table. `tools/gen_pinyin.py` writes both tables and verifies the pinned upstream SHA-256 before reading data. See the [third-party notices](../../THIRD_PARTY_NOTICES.md) for sources and licenses.

```sh
python3 -I -B packages/pinyin/tools/gen_pinyin.py --check
pionc test --only-pkg packages/pinyin
pionc test --only-pkg --target wasm32 packages/pinyin
pionc run --release packages/pinyin/thread_smoke
sh packages/pinyin/size_probe/measure.sh
sh packages/pinyin/bench/run_bench.sh
```
