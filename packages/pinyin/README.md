# pinyin

Single-character Hanyu Pinyin for Native and Wasm32. The embedded single-character table covers 41,923 Unicode scalars, including supplementary CJK ideographs. Pronunciations follow the table's priority order, with duplicate readings removed and distinct tones retained.

```pion
import "pinyin"

let primary = pinyin::to_pinyin('中')        // Some(Pinyin), plain spelling "zhong"
let readings = pinyin::to_pinyin_multi('行') // xíng, háng, héng, xìng, hàng
let text = pinyin::to_pinyin_string("重庆", separator=" ") // "zhong qing"
let parts = pinyin::to_pinyin_vec("中A", keep_unmapped=false) // ["zhong"]
let initials = pinyin::to_initials("中国A") // "zgA"
```

- `to_pinyin` and `to_pinyin_multi` return `None` for an unlisted scalar.
- `Pinyin` exposes `plain()`, `with_tone()`, `with_tone_num()`, `with_tone_num_end()`, `first_letter()` and `tone()`. For `zhōng`, the numeric forms are `zho1ng` and `zhong1`. Neutral readings have tone 0 and no suffix. Unmarked spellings preserve `ü` and `ê`. Applications that accept ASCII `v` for `ü` can apply that convention at the input boundary.
- The string helpers use the primary reading per scalar. They keep unlisted scalars by default, or skip them with `keep_unmapped=false`. `to_pinyin_string` joins the resulting pieces with `separator` (default `""`). This package performs no phrase disambiguation.

`integration_test.pion` shows how to combine the library with optional FTS token expansion and Unicode NFKC normalization. The runtime library has no dependencies.

## Data and validation

The compact table uses bitmap-ranked 64-scalar blocks, 11-bit primary reading IDs, 13-bit offsets into shared alternate lists, and deduplicated plain and marked spellings. `tools/gen_pinyin.py` verifies the pinned upstream SHA-256 before reading data. See the [third-party notices](../../THIRD_PARTY_NOTICES.md) for sources and licenses.

```sh
python3 -I -B packages/pinyin/tools/gen_pinyin.py --check
pionc test --only-pkg packages/pinyin
pionc test --only-pkg --target wasm32 packages/pinyin
sh packages/pinyin/size_probe/measure.sh
sh packages/pinyin/bench/run_bench.sh
```
