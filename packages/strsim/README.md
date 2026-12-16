# strsim

Pure Pion string similarity and edit distances, with Native and Wasm32 support.
The library has no package dependencies and needs no `World`.

```pion
import "strsim"

let unrestricted = strsim::damerau_levenshtein("ca", "abc") // 2
let restricted = strsim::osa_distance("ca", "abc") // 3
let similarity = strsim::jaro_winkler("martha", "marhta")
```

- `levenshtein` counts insertions, deletions and substitutions.
- `osa_distance` also counts adjacent transpositions, with each substring editable once.
- `damerau_levenshtein` permits successive edits of the same substring.
- The two `normalized_*` edit scores are `1 - distance / max(scalar lengths)`, with score 1 for two empty strings.
- `hamming` counts unequal positions and returns `Err(DifferentLengthArgs)` for unequal scalar counts.
- `jaro`, `jaro_winkler` and `sorensen_dice` return similarity scores in [0, 1]. Sørensen–Dice counts bigrams after removing Unicode whitespace.

Metrics compare Unicode scalar values with no normalization or case folding.
If a Pion string contains malformed UTF-8, each invalid byte is a distinct
comparison unit outside the scalar range.

The edit distances skip the common prefix and suffix. If the shorter
remaining input has at most 64 scalars, they use 64-bit bit-parallel
algorithms:

- Levenshtein uses Myers' algorithm.
- OSA uses Hyyrö's transposition extension.
- Unrestricted Damerau–Levenshtein runs one Myers step per row. It then
  adds Zhao and Sahni's transposition terms only at the cells where they
  can apply.

Jaro and Jaro–Winkler use match bit vectors for inputs of up to 64 scalars.
Longer inputs use multi-word Myers for Levenshtein. It switches to one
rolling row when the bit-vector table would no longer fit in linear space,
for example when there are many distinct non-ASCII scalars. The other
metrics use rolling rows. Auxiliary space is always linear. Long dissimilar inputs can
still take quadratic time, so applications can bound the input length
before calling these APIs.

The tests include Rust strsim 0.11.1 vectors and a 10,000-pair differential
check against the 0.1.0 rolling-row implementation. Run the Native comparison with
`sh packages/strsim/bench/run_bench.sh` from the repository root.
