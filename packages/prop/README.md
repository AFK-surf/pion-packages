# prop

Pure Pion property-based testing, strict choice-tape replay, mutation gating, coverage watermarks, and finite-state BFS model checking. Zero dependencies, no `World`, Native and Wasm32 compatible.

## Features

- **Deterministic PRNG (`Rng`)**: Seeded xorshift32 with exact masked 32-bit arithmetic and overflow-safe full-range `between(lo, hi)` across Native and Wasm32.
- **Bounded choice tape (`Tape`)**:
  - `Tape::fresh(rng, max_choices = 4096, boundary_bias = true)` with 1/8 probability bias toward boundary values (`0`, `1`, `bound - 1`).
  - `Tape::zeros(max_choices = 4096)` to probe all-zero choices while recording draw widths.
  - `Tape::replay(choices)` for loose replay (zero-fills past end).
  - `Tape::replay_strict(choices, widths)` and `replay_tape_strict(...)`, returning `ReplayStatus::Drifted(detail)` on length mismatch, invalid width, out-of-range choice, tape exhaustion, bound mismatch, or unconsumed trailing choices.
  - Built-in generators: `int_range` (full `Int` span), `bool`, `pick`, `one_of`, `array`, `bytes`, `ascii_string`, and `utf16_edge_string`.
- **Portable witness tokens**: `encode_token(seed, choices, widths)` / `decode_token(token)` using checksummed Base64url `pt1_...` strings (FNV-1a 32-bit integrity check, strict canonical LEB128/Base64url validation).
- **Same-cause shrinking & secondary failure collection**:
  - `find_commands` / `check_commands` / `shrink_commands` / `replay_commands`: ddmin block deletion, tail truncation after `step_index`, and optional per-step simplification.
  - `find_tape` / `check_tape` / `shrink_tape` / `replay_tape`: round 0 probes the all-zero tape by default; shrinks via ddmin block deletion, boundary probing (`0`, `1`), and binary search toward `0`; canonicalizes the final witness so emitted `pt1_...` tokens always pass strict replay.
  - Candidates breaking a different `property_id` are never accepted; their IDs are deduplicated into `secondary : Array[String]` and emitted in `PROP-FAIL` JSON reports.
- **Verification combinators**:
  - `Proof[S]`: strict five-state verdict (`Proved`, `Bounded`, `Sampled`, `Violated`, `Unknown`). `from_prop_report` maps passing random runs to `Sampled`, never `Proved`.
  - Failure-first mutation gate: `breaks(name, verdict, expected_property_id)`, `check_all_break(checks)`, `assert_all_break(checks)`. Only `Violated` matching `expected_property_id` counts as killed; empty suites fail.
  - Coverage watermarks (`ReachTracker`): `expect_always` / `expect_sometimes` / `expect_reachable`, `always` / `sometimes` / `reachable`, `failures`, `check_all`, and `assert_all` to catch vacuous passes and kind conflicts.
  - Finite-state BFS model checker (`explore_bfs`): explores reachable states up to `max_states` and `max_depth`, returning `Proved` only when exhausted, `Bounded` when unseen transitions are cut off, `Violated` with a shortest action path on invariant failure, and `Unknown` on empty initial states or invalid limits.

## Quick Verification

```sh
sh scripts/verify.sh packages/prop
sh packages/prop/wasm_smoke/four_modes.sh
sh packages/prop/bench/run_bench.sh
```
