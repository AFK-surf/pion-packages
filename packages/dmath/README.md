# `dmath` — Deterministic Cross-Platform IEEE-754 Floating-Point Math

Zero-dependency, 100% pure-Pion, `World`-free deterministic IEEE-754 floating-point math package (`fdlibm`-derived transcendental functions, exact `parse_double`, shortest roundtrip float/double formatting, and IEEE-754 helpers), producing bit-identical results across **Native** and **WebAssembly (`wasm32`)** targets.

## License

`MIT AND Apache-2.0 AND SunPro` (see root `THIRD_PARTY_NOTICES.md`).

## Public API

- **Transcendental (fdlibm-deterministic)**: `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `atan2`, `exp`, `expm1`, `ln`, `ln_1p`, `log2`, `log10`, `pow`, `scalbn`
- **Rounding & IEEE-754 helpers**: `round_half_up`, `sqrt`, `floor`, `ceil`, `round`, `min`, `max`, `clamp`, `inf`, `neg_inf`, `nan`, `is_nan`, `is_inf`, `pi_over_2_const`
- **Parsing & Shortest Formatting**: `parse_double`, `parse_double_result`, `format_double_shortest`, `format_float_shortest`

## Verification

- **Unit tests**: 13 / 13 test groups pass (`pionc test --only-pkg packages/dmath`), covering bit-exact fdlibm vectors, inverse trig & special values, `exp`/`expm1`/`ln`/`ln_1p`/`log2`/`log10`/`pow`/`scalbn`, `round_half_up`, `parse_double` parity, `float_fmt`, and canonical quiet NaN / signed-zero semantics.
- **4-Mode `wasm_smoke`**: Native debug, Native release, Wasm32 debug (Node + `pion_wasm_rt.mjs`), and Wasm32 release produce byte-identical stdout (`476 B`, `sha256: 815a967a31609cd4bc7be960c787c63ff747ae823b1233fe62ef16e3d187e1e0`).

## Benchmarks

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41, self-hosted)` (`--release`, `AFK-surf/pion@7a164387`) and `cc -O2` (`glibc libm`) via `sh packages/dmath/bench/run_bench.sh` (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved, mandatory stdout SHA-256 verification).

### Bench 1: `parse_double` (50,000 ops)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `c_strtod`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `c_strtod` (`cc -O2`) | 44.357 | 26.375 | 79.462 | 887.14 | 1.64 MiB | 1.00x (baseline) |
| `pion_dmath` | 1065.913 | 990.479 | 1463.239 | 21318.26 | 1.74 MiB | 0.04x |

- Verified stdout SHA-256 (`16 B`): `fcc45fbf40a1e29528717531735e8e84307ebe7ad7437c2b8b3d4f54010958a2`
- Note: `dmath::parse_double` uses an exact big-integer fallback path in pure Pion and trails glibc `strtod` (`0.04x`); adding an Eisel-Lemire fast path is a clear future optimization.

### Bench 2: Transcendental `sin`/`cos`/`exp`/`ln`/`pow` (5,000,000 ops vs C `libm -O2`)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `c_libm`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `c_libm` (`cc -O2 -lm`) | 189.944 | 138.314 | 516.259 | 37.99 | 1.98 MiB | 1.00x (baseline) |
| `pion_dmath` | 507.030 | 424.056 | 580.518 | 101.41 | 1.70 MiB | 0.37x |

- Verified stdout SHA-256 (`33 B`): `13eae843a7f6543cb33725296134406c5fb204a8ece564b0c6ebd2d9e98064f6`
- Note: Pure-Pion `dmath` trades ~2.7x throughput vs platform-tuned C `libm` (`0.37x`) in exchange for 100% cross-platform bit-exact IEEE-754 determinism across Native and Wasm32.
