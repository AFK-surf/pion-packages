# Benchmarks

Six workloads in one plugin (`plugin/src/lib.pion`, built to `bench.wasm`), run by
two runners on the same machine with the same inner repeats and FNV-1a checksums:

| runner | what |
|---|---|
| `runner` (`wasm_vm_bench`) | `packages/wasm_vm`, fuel on or off |
| `wasmi_ref` | Rust `wasmi` 2.0.5 (`lazy-translation`, `lto = "fat"`, `codegen-units = 1`) (`--release`), fuel on or off |

Workloads: `fib_rec` (`fib(30)`), `sieve_100k`, `sha256_64kb`, `json_filter_1k`
(parse 1000 records, filter, aggregate, buffers through `pion_plugin_alloc/free`),
`sched_score_100` (100 candidates, tag match and weighted ranking),
`cold_instantiate` (compile + validate + instantiate + first call). `warm_instantiate`
(instantiate + first call from a `WasmModule` compiled once, as a host that caches
modules by hash does) is reported beside them and stays out of the geometric means.

## Running

```sh
pionc build --release -o /tmp/wasm_vm_bench packages/wasm_vm/bench/runner
CARGO_TARGET_DIR=/tmp/wasmi_ref_target cargo build --release --manifest-path packages/wasm_vm/bench/wasmi_ref/Cargo.toml

# Per-workload interleaved comparison (fuel on + fuel off)
python3 packages/wasm_vm/bench/compare.py packages/wasm_vm/bench/bench.wasm /tmp/wasm_vm_bench /tmp/wasmi_ref_target/release/wasm_vm_wasmi_ref 5

# Whole-suite SHA-256-verified comparison via scripts/bench_compare.py
python3 scripts/bench_compare.py \
  --title "wasm_vm vs wasmi 2.0.5 (6-workload suite, fuel on)" \
  --impl pion="/tmp/wasm_vm_bench packages/wasm_vm/bench/bench.wasm suite-fuel 1" \
  --impl wasmi="/tmp/wasmi_ref_target/release/wasm_vm_wasmi_ref packages/wasm_vm/bench/bench.wasm suite-fuel 1" \
  --warmup 1 --rounds 5
```

`compare.py` interleaves the runners round by round (so machine load hits all of
them), reports per-workload medians, the speedups (geometric means) and checks every
checksum equals `wasmi`'s. `scripts/bench_compare.py` additionally verifies exact
byte-for-byte stdout SHA-256 equality and measures peak RSS.
