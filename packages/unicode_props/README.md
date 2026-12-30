# unicode_props

Unicode 16.0.0 General_Category, Script and Script_Extensions for Native and Wasm32. The package is pure Pion with no dependencies.

```pion
import "unicode_props" as props

let category = props::general_category(0x00E9) // GeneralCategory::Lowercase_Letter
let letter = props::is_letter(category)        // true
let name = props::script(0x00E9).short_name()   // "Latn"
let ext = props::script_extensions(0x30FC)     // [Script::Hiragana, Script::Katakana]
let set = props::script_extension_set(0x30FC)  // set.length() == 2, set.get(0) == Script::Hiragana
```

- `GeneralCategory` has the 30 Unicode values. `to_string()` returns the two-letter UCD alias such as `Ll`. The seven `is_letter`, `is_mark`, `is_number`, `is_punctuation`, `is_symbol`, `is_separator` and `is_other` functions take a category.
- `Script` covers every value in `Scripts.txt` plus its default `Unknown`. `short_name()` returns the ISO 15924 alias and `to_string()` returns the UCD long alias.
- `script_extensions(cp)` returns the UCD list in file order. With no explicit entry it returns `[script(cp)]`. `script_extension_set(cp)` returns the same list as a `ScriptExtensions` value (`length()`, `get(i)`, `contains(script)`) without allocating. `has_script_extension(cp, script)` tests membership without allocating an array.
- Out-of-range codepoints return `Unassigned` and `Unknown`. In-range surrogate codepoints have category `Surrogate` and script `Unknown`.

The General_Category, Script and Script_Extensions tables link independently. A caller using only `general_category` links only that property's table.

## Verification

The generator accepts the official [Unicode 16.0.0 UCD](https://www.unicode.org/Public/16.0.0/ucd/) zip file or an extracted directory and checks the SHA-256 of each input.

```sh
python3 -B packages/unicode_props/tools/gen_tables.py --ucd /path/to/UCD.zip --check
python3 -B scripts/verify_unicode_ucd.py --ucd /path/to/UCD.zip --package unicode_props
pionc test --json packages/unicode_props
pionc build --target wasm32 -o /tmp/unicode_props_smoke.wasm packages/unicode_props/wasm_smoke
node /path/to/pion_wasm_rt.mjs /tmp/unicode_props_smoke.wasm
pionc run packages/unicode_props/thread_smoke
sh scripts/check_unicode_table_sizes.sh
python3 -B scripts/bench_unicode.py unicode_props --out /tmp/unicode_props_bench
```

The offline check compares all 1,114,112 codepoints with the three UCD property files. See [BENCHMARKS.md](../../BENCHMARKS.md#unicode-1600-normalization-and-properties) for the comparison with Rust.

Code is MIT. Derived data is [Unicode-3.0](../../LICENSES/Unicode-3.0.txt).
