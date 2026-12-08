# `wasm_vm` — Pure Pion WebAssembly 1.0 Sandbox Interpreter VM

A pure Pion, zero-dependency, `World`-free, Native + Wasm32 compatible **WebAssembly 1.0 interpreter VM** (Core 1.0 + sign-extension + saturating float-to-int + bulk-memory) with a single-pass decode/validate/lower pipeline to a compact register IR, deterministic fuel metering, linear memory and table caps, bounded call depth, and an explicit allow-list `HostLinker`.

Because it executes purely in safe register-IR interpretation without `PROT_EXEC` or JIT compilation, it runs anywhere Pion runs—including iOS and nested inside Wasm32 hosts.

## Features

- **Pure Pion, Zero Dependencies, `World`-Free**:
  - Zero `[dependencies]`, zero `extern "C"`, zero `World` references in `src/`.
  - Compiles and executes identically on Native (Debug / Release) and Wasm32 (Debug / Release).
- **Eager Validation + Lazy Per-Function IR Lowering (`decode.pion`, `validate.pion`, `compile_ir.pion`, `ir.pion`)**:
  - Full WebAssembly 1.0 binary decoding and eager validation at `compile()` time (preserving exact spec error stages `malformed:`, `invalid:`, `unlinkable:`, `uninstantiable:` and compile-time local/frame/IR budgets), followed by lazy per-function register-IR lowering on first call with PC-relative branches and self-patching direct `OP_CALL` pointers.
  - Zero per-instruction heap allocation on compile paths; malformed or invalid modules always return `Err`, never panic.
  - Compact register IR with jump-table dispatch (`exec.pion`, including hot `f64`/`f32` ops with canonical NaN) and cold-path split (`exec_cold.pion`), plus a geometrically growing 512-slot (4 KiB initial) register stack.
- **Production Sandbox & DoS Defenses (`WasmConfig`, `HostLinker`)**:
  - **Fuel metering**: charges instructions, local zeroing at function entry (`ENTER`), `memory.grow`, and bulk memory/table operations *before* acting. Cross-instance calls share the caller's fuel budget and metered code can never call unmetered code.
  - **Memory & table caps**: `WasmConfig::sandbox_4mib()` (4 MiB memory, 4096 table elements, 10M fuel), `WasmConfig::sandbox_16mib()` (16 MiB memory, 16384 table elements, 50M fuel), and `WasmConfig::default()`. `memory.grow` past `max_pages` returns `-1` cleanly.
  - **Call-depth & re-entry limits**: `max_call_depth` bounds Wasm frames and host re-entries alike; nested host re-entries are bounded across cross-instance call chains.
  - **Import allow-list**: `HostLinker` refuses instantiation unless every import matches an explicitly registered function, memory, table, or global with a compatible type.
  - **Trap recovery & reuse**: `WasmInstance::release_memory()` frees guest memory buffers; `WasmInstance::reset()` / `reset_with_fuel()` resets an instance cleanly for reuse.

## Toolchain Requirements

- **Minimum recommended Pion toolchain (`wasm_vm >= 0.1.4`)**: `AFK-surf/pion >= 0102195` (`#447`, which lowers `ptr_read/write_{u8,i32,i64}` directly to QBE SSA). Older toolchains (such as pre-`#447` `0f842dc133`) still compile and pass all spec/unit tests with identical semantics, but fall back to C runtime calls on every register/memory access and regress 1.7–5.7×; downstream consumers upgrading to `0.1.4` should bump their pinned Pion toolchain to `>= 0102195` in the same change.
- **Peak dispatch throughput**: `AFK-surf/pion >= bec1de0f` (`#502`, shared-table threaded `Jjtbl` dispatch across all 4 QBE emitters) is recommended.

## Quick Start

```pion
import "wasm_vm"

let cfg = wasm_vm::WasmConfig::sandbox_4mib()
let module = match wasm_vm::compile(wasm_bytes, cfg) {
  Ok(m) => m
  Err(e) => panic("compile failed: " + e)
}

let linker = wasm_vm::HostLinker::new()
linker.define_func(
  "env",
  "add_bias",
  [wasm_vm::T_I32],
  [wasm_vm::T_I32],
  fn(_inst : wasm_vm::WasmInstance, args : Array[Int64]) -> Result[Array[Int64], wasm_vm::WasmTrap] {
    Ok([(args[0].to_int() + 7).to_int64()])
  },
)

let inst = match wasm_vm::instantiate(module, linker, cfg) {
  Ok(i) => i
  Err(e) => panic("instantiate failed: " + e)
}

match inst.call("run", [15L]) {
  Ok(results) => {
    let v = results[0].to_int()
    // ...
  }
  Err(trap) => {
    // e.g. trap.code == wasm_vm::TRAP_OUT_OF_FUEL
  }
}
```

## Public API Overview

- **Configuration & Compilation**: `WasmConfig::{default, sandbox_4mib, sandbox_16mib}`, `compile(bytes, cfg) -> Result[WasmModule, String]`
- **Module Introspection (read-only; `imports` shares each signature's `FuncType` instead of copying it per import)**: `WasmModule::{imports, func_type, num_funcs, num_globals, num_tables, num_mems, export_idx, compiled_ir_bytes}`, `WasmImport::{module, name, ty, kind}`, `ImportType::{FuncImport(FuncType), TableImport(Limits), MemoryImport(Limits), GlobalImport(type, mutable)}`, `WasmInstance::module`
- **Linking & Instantiation**: `HostLinker::{new, define_func, define_func_raw, define, get, define_instance}`, `Extern`, `HostFunc::{new, new_raw, params, results, param_count, result_count}`, `Memory::{try_new, new, pages, byte_len, max_pages, grow}`, `Table::{try_new, new, size, max_size, clear}` (`clear` nulls every entry and drops the instances a table holds, breaking table <-> instance cycles; calls through cleared entries trap with `TRAP_UNINIT_ELEM`), `GlobalRef::{new, val_type, is_mutable, get, set, try_set}`, `instantiate(module, linker, cfg) -> Result[WasmInstance, String]` (prefer `Memory::try_new` and `Table::try_new` over the clamping `new` constructors for untrusted limits)
- **Execution, Raw Host Callbacks & Fuel**: `WasmInstance::{call, invoke_index, host_arg, host_set_result, set_host_trap, fuel_remaining, set_fuel, last_trap, has_export, export_extern, global}`
- **Linear Memory & Plugin ABI Helpers**: `WasmInstance::{memory_size, read_mem, write_mem, alloc_bytes, free_ptr, put_bytes, read_len_prefixed}`
- **Lifecycle**: `WasmInstance::{release_memory, reset, reset_with_fuel}`
- **Traps**: `WasmTrap`, `trap_name(code)`, `TRAP_NONE`, `TRAP_UNREACHABLE`, `TRAP_MEM_OOB`, `TRAP_DIV_ZERO`, `TRAP_INT_OVERFLOW`, `TRAP_INVALID_CONV`, `TRAP_TABLE_OOB`, `TRAP_UNINIT_ELEM`, `TRAP_SIG_MISMATCH`, `TRAP_STACK_OVERFLOW`, `TRAP_OUT_OF_FUEL`, `TRAP_HOST`, `TRAP_TABLE_ACCESS_OOB`

## Implementation Invariants & Provenance

- **Provenance**: Extracted from `AFK-surf/monoid@14afa08` (`pion/wasm_vm`) and hardened with encapsulated public API types, whole-module compile budgets, wide 32-bit `table.init`/`table.copy` immediate encoding, and exact shared-table owner reference counting.
- **Fixture toolchain**: `tests/e2e/plugin.wasm` and `bench/bench.wasm` are built from their Pion sources with `pionc build --release --target wasm32 --wasm-plugin` through binaryen `version_125`'s `wasm-opt` (`PION_WASM_OPT`).
- **Register & i32/f32 representation**: Registers are 8-byte slots; `i32`/`f32` values live in the low 32 bits with upper 32 bits unspecified. Every `i32` reader inspects the low 32 bits only, `i64.extend_i32_s` emits `EXT32_S`, and host boundaries (`call`, `invoke_index`, `GlobalRef::get`) zero-extend `i32`/`f32` to the low 32 bits.
- **Lazy operands**: `local.get` and constant operands never cross control-flow boundaries; entering any `block`, `loop`, or `if` materializes pending lazy local reads.
- **Fuel accounting**: Basic-block fuel is charged at `ENTER` (including local zeroing) and `FUEL`; `memory.grow` and bulk memory/table ops charge *before* allocating or writing; cross-instance calls run on the caller's fuel and depth budget, and metered code never enters unmetered code.
- **Safety boundaries**: All internal buffer/pointer/index/signature fields of `Memory`, `GlobalRef`, `Table`, `FuncType`, `HostFunc`, `HostLinker`, `WasmInstance`, and `WasmModule` are `priv` (with defensive-copy accessors and runtime arity/type checks against the module's validated `FuncType` table); `compile` makes an owned copy of the input `Bytes`, eagerly validates every function (enforcing per-function `50,000` and whole-module `1,000,000` local budgets plus compile-time `br_table` IR budget checks), and lowers each defined function lazily on first invocation while caching per-function IR and a reusable lowering scratch state on `WasmModule` under the `8,388,608`-word (64 MiB) module IR budget (trapping with `TRAP_HOST` if exceeded during lazy lowering).

## Verification

- **138 tests** (`pionc test --only-pkg packages/wasm_vm`):
  - 79 official WebAssembly 1.0 spec test suites (`tests/spec/*.bin.gz`, covering arithmetic, control flow, memory, tables, bulk memory, conversions, floats/NaN, linking, traps, UTF-8, and invalid/malformed modules, with every validated function force-lowered to check validator/lowering parity)
  - 25 unit & sandbox DoS tests (`src/units_test.pion`)
  - 16 host API, lazy-lowering, dynamic-stack, raw-host, Wave 2 fusion/dirty-upper-32/fuel, f64/f32 & fuel/memory-cap tests (`src/api_test.pion`)
  - 9 adversarial security regression tests (`src/security_test.pion`: public API encapsulation & negative/overflow guards including `stack_slots` cap, whole-module local bomb budget, 32-bit `table.init` production codec & segment indexing, shared-table owner cleanup on overwrite, re-exported host ABI validation, mutable host signature array aliasing isolation, `br_table` IR compile-budget exhaustion, preserved `Table` declared max limits, and multi-function `malformed` precedence over earlier `invalid`)
  - End-to-end `--wasm-plugin` transcript parity test against `wasmi` 0.45 (`src/e2e_test.pion`)
  - Deterministic mutation fuzz test (`src/fuzz_test.pion`)
  - Jump-table opcode consistency test (`src/ir_test.pion`)
- **4-mode `wasm_smoke` parity** (`packages/wasm_vm/wasm_smoke`): Native Debug, Native Release, Wasm32 Debug, and Wasm32 Release all produce byte-for-byte identical stdout.

## Benchmarks

Same-machine comparison against Rust `wasmi 0.45.0` (`--release`, `lto = "fat"`, `codegen-units = 1`, `rustc 1.96.0`) on Linux `x86_64` (`Intel Xeon Platinum 8581C`, `pionc` `7a164387`, shared host under concurrent load; strictly interleaved rounds, byte-for-byte identical stdout SHA-256).

> **Note on `pionc 7a164387` inlining regression**: Disassembly shows that `pionc 7a164387` does not inline `ld`/`st` (`src/exec.pion`) into `run` (emitting 382 calls to `ld` and 140 calls to `st` inside the interpreter dispatch loop, costing roughly 1.8×–3× compared to earlier compiler revisions such as `ce7ca6a`). The `0.45x` geomean below reflects this known `pionc 7a164387` inlining regression (tracked with the Pion compiler team), not merely QBE vs LLVM fat LTO.

### Whole-Suite (`scripts/bench_compare.py`, `--warmup 1 --rounds 5`)

Stdout SHA-256 verified identical across all implementations and rounds:
`043eebc0e985834fbda29b41fe2f315b8731028e5f9f42372f69aa3c6553311d`

| Mode | Implementation | Median (ms) | Min (ms) | P95 (ms) | Peak RSS | Speedup (vs `wasmi`) |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Fuel on | `wasm_vm` (Pion) | 4438.740 | 2775.764 | 4935.800 | **4.88 MiB** | 0.51x |
| Fuel on | `wasmi 0.45` (Rust) | 2251.958 | 2031.131 | 2379.110 | 8.84 MiB | 1.00x (baseline) |
| Fuel off | `wasm_vm` (Pion) | 3518.402 | 3177.378 | 4057.952 | **4.83 MiB** | 0.42x |
| Fuel off | `wasmi 0.45` (Rust) | 1461.006 | 1160.933 | 2000.281 | 8.60 MiB | 1.00x (baseline) |

### Per-Workload (`bench/compare.py`, 5 interleaved rounds)

| Workload | `wasm_vm` fuel (ms) | `wasm_vm` no-fuel (ms) | `wasmi` fuel (ms) | `wasmi` no-fuel (ms) | vs `wasmi` (fuel) | vs `wasmi` (no fuel) | Checksum |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `fib_rec` | 123.236 | 120.084 | 75.279 | 75.489 | 0.61x | 0.63x | `e2b42a7082126ffa` same ×4 |
| `sieve_100k` | 19.258 | 17.078 | 5.611 | 5.413 | 0.29x | 0.32x | `1e3ee134d5f4e204` same ×4 |
| `sha256_64kb` | 51.727 | 58.866 | 18.588 | 18.721 | 0.36x | 0.32x | `01b147d6bbac01a1` same ×4 |
| `json_filter_1k` | 55.430 | 54.560 | 21.668 | 22.134 | 0.39x | 0.41x | `6e7bf0f0115a7569` same ×4 |
| `sched_score_100` | 4.100 | 3.745 | 1.291 | 1.364 | 0.31x | 0.36x | `a2a5d6393c8468c7` same ×4 |
| `cold_instantiate` | 1.152 | 0.997 | 1.250 | 0.950 | **1.09x** | 0.95x | `07ee7e07b4b19223` same ×4 |
| `warm_instantiate` | 0.045 | 0.044 | 0.044 | 0.043 | 0.98x | 0.96x | `07ee7e07b4b19223` same ×4 |
| **Geomean (6 workloads)** | | | | | **0.45x** | **0.46x** | all equal |

- **Strengths**: ~45% lower peak RSS (`4.88 MiB` vs `8.84 MiB`), faster `cold_instantiate` with fuel on (`1.09x`), parity on `warm_instantiate` (`0.98x`), zero dependencies, and full Wasm32 host portability.
- **Weaknesses**: tight integer/memory compute loops (`sieve_100k`, `sched_score_100`, `sha256_64kb`) currently run at `0.29x–0.39x` of Rust `wasmi 0.45`, primarily due to the `pionc 7a164387` `ld`/`st` non-inlining regression noted above.

See [`bench/README.md`](bench/README.md) for reproduction commands.
