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
comparison unit outside the scalar range. Edit distances use rolling rows and
linear auxiliary space, including unrestricted Damerau–Levenshtein.
Computing a distance between long dissimilar inputs can still take quadratic
time, so applications can bound the input length before calling these APIs.

The tests include Rust strsim 0.11.1 vectors. Run the Native comparison with
`sh packages/strsim/bench/run_bench.sh` from the repository root.
