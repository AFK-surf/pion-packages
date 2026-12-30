# `ecma_regex`

Pure Pion ECMA-262 regular expression bytecode compiler and non-recursive backtracking VM, with zero `World` / OS dependencies and full Native + Wasm32 support.

## Features

- **Stateless ECMA-262 RegExp engine**:
  - Four-way lookaround: positive/negative lookahead `(?=...)`/`(?!...)` and variable-length positive/negative lookbehind `(?<=...)`/`(?<!...)`
  - Numbered backreferences `\1..\N`, forward backreferences, named capturing groups `(?<name>...)`, named backreferences `\k<name>`, and ES2025 duplicate named groups in disjoint alternatives (rejecting co-participating duplicates)
  - Greedy & lazy quantifiers (`*`, `+`, `?`, `{n}`, `{n,}`, `{n,m}`), loop capture resets (`REOP_save_reset`), and zero-width advance guards (`REOP_check_advance`)
  - Flags `g`, `i`, `m`, `s`, `u`, `y`, `d` and inline modifiers `(?ims-ims:...)`
  - Unicode property escapes `\p{...}` / `\P{...}` (`General_Category`, `Script`, `Script_Extensions`, and ECMA-262 binary properties) powered by `unicode_props`
  - ECMA-262 `Canonicalize` case folding for both Unicode (`/iu`) and legacy (`/i`) modes
- **Scope boundaries**:
  - `CompiledRegex` is immutable and stateless (no mutable JS `lastIndex` property): callers pass `start_byte` / `start_unit` explicitly, or use `find_all` / `replace_all` / `split` for global iteration.
  - `replace` / `replace_all` expand ECMA-262 string replacement templates (`$$`, `$&`, `` $` ``, `$'`, `$n`, `$<name>`); JS callback replacement functions are left to host JS VMs.
  - The ES2024 `v` (`unicodeSets`) flag is not yet implemented and is explicitly rejected with `RegexErrorKind::InvalidFlags`.
  - UTF-8 `String` spans project surrogate-pair sub-matches to their enclosing UTF-8 scalar range; callers needing exact lone-surrogate code-unit spans should use `exec_utf16`.
- **Dual-buffer execution**:
  - Latin-1 (`Bytes`) fast path and UTF-16 (`Array[Int]`) execution supporting lone surrogates and surrogate pairs
  - High-level UTF-8 `String` APIs (`is_match`, `exec`, `find_all`, `replace`, `replace_all`, `split`)
- **Deterministic sandboxing**:
  - Step-based `max_fuel` budget to cut off catastrophic backtracking (ReDoS) deterministically
  - Explicit backtracking stack cap (`max_stack_elems`), nesting depth cap (`max_nesting_depth`), and bytecode size cap (`max_bytecode_bytes`)
  - Periodic external interrupt hook (`exec_with_interrupt`)

## Usage

```pion
import "ecma_regex"

let re = ecma_regex::compile("(?<word>[a-z]+)\\s+\\k<word>(?=\\b)", "i")?
match re.exec("hello HELLO world", 0)? {
  Some(m) => {
    let w = m.named_text("hello HELLO world", "word") // Some("hello")
  }
  None => ()
}
```

## License

Dual-licensed under `MIT AND Unicode-3.0`:
- Bytecode VM and compiler design follows QuickJS `libregexp` (MIT License, Copyright (c) 2017-2018 Fabrice Bellard, and QuickJS-ng contributors).
- Unicode case-folding and binary property tables are derived from the Unicode Character Database under `Unicode-3.0` (see `LICENSES/Unicode-3.0.txt`).
