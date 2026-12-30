# unicode_norm

Unicode 16.0.0 normalization for Native and Wasm32. The package is pure Pion with no dependencies.

```pion
import "unicode_norm" as norm

let composed = norm::nfc("e\u{0301}")       // "é"
let decomposed = norm::nfd("é")            // "e\u{0301}"
let folded = norm::nfkc("ﬃ①Ａ")            // "ffi1A"
let cps = norm::nfkd_codepoints([0xFF21])  // [0x0041]
```

- `nfc`, `nfd`, `nfkc` and `nfkd` normalize UTF-8 strings. Malformed UTF-8 produces one U+FFFD per invalid byte.
- The corresponding `*_codepoints` functions accept `Array[Int]` and return a new array. Surrogate and out-of-range entries pass through and act like starters.
- `ccc(cp)` returns the canonical combining class, with zero for invalid codepoints.
- `is_nfc_quick`, `is_nfd_quick`, `is_nfkc_quick` and `is_nfkd_quick` return `QuickCheck::Yes`, `Maybe` or `No`. `Maybe` can occur for composed forms. The corresponding predicates without `_quick` return exact Boolean answers.

Normalization starts with the quick check. When every codepoint has a Yes quick check and the combining classes are in canonical order, the input is returned without allocating. Otherwise segments that pass are copied as bytes, and each segment with a Maybe or No result, or out of order, is rescanned from the stable starter before it (combining class 0 and a Yes quick check) to the next one, then decomposed, reordered and composed. Hangul syllables use algorithmic decomposition and composition. The canonical ordering pass uses insertion sort for short runs and stable counting sort for long unordered runs. NFC and NFD callers link canonical tables. NFKC and NFKD callers also link the compatibility tables.

## Verification

The tables and small test sample are generated from SHA-256-verified [Unicode 16.0.0 UCD inputs](https://www.unicode.org/Public/16.0.0/ucd/). The generator and offline oracle take the official `UCD.zip` or a directory of its extracted files. The normalization algorithm follows [UAX #15](https://www.unicode.org/reports/tr15/tr15-56.html).

```sh
python3 -B packages/unicode_norm/tools/gen_tables.py --ucd /path/to/UCD.zip --check
python3 -B scripts/verify_unicode_ucd.py --ucd /path/to/UCD.zip --package unicode_norm
pionc test --json packages/unicode_norm
pionc build --target wasm32 -o /tmp/unicode_norm_smoke.wasm packages/unicode_norm/wasm_smoke
node /path/to/pion_wasm_rt.mjs /tmp/unicode_norm_smoke.wasm
pionc run packages/unicode_norm/thread_smoke
sh scripts/check_unicode_table_sizes.sh
python3 -B scripts/bench_unicode.py unicode_norm --out /tmp/unicode_norm_bench
```

The offline check covers all 19,965 rows in Parts 0–5 of `NormalizationTest.txt` and the 1,094,979 singleton scalars omitted by Part 1. See [BENCHMARKS.md](../../BENCHMARKS.md#unicode-1600-normalization-and-properties) for the comparison with Rust.

Code is MIT. Derived data is [Unicode-3.0](../../LICENSES/Unicode-3.0.txt).
