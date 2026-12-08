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
- **Compact 32-Bit Register IR & Threaded Dispatch (`exec.pion`, `exec_cold.pion`)**:
  - Single-word 32-bit compact instructions (`[op8, a8, b8, c8]`, with 2-word 32-bit immediate / branch forms) cut post-lowering IR footprint to ~1.0–1.25× input `.wasm` size (`bench.wasm` 1.225×, `sched_vn_affinity` 0.898×, `view_counter_demo` 1.053×).
  - Exhaustive 0..255 `u8` jump-table dispatch (`exec.pion`) with hot `f64`/`f32` ops (canonical NaN), cold-path split (`OP_COLD`), dedicated threaded `OP_WIDE` (`exec_wide`) for rare `frame > 255` functions, and a geometrically growing 512-slot (4 KiB initial) register stack.
- **Production Sandbox & DoS Defenses (`WasmConfig`, `HostLinker`)**:
  - **Fuel metering**: charges instructions, local zeroing at function entry (`ENTER`), `memory.grow`, and bulk memory/table operations *before* acting. Cross-instance calls share the caller's fuel budget and metered code can never call unmetered code.
  - **Memory & table caps**: `WasmConfig::sandbox_4mib()` (4 MiB memory, 4096 table elements, 10M fuel), `WasmConfig::sandbox_16mib()` (16 MiB memory, 16384 table elements, 50M fuel), and `WasmConfig::default()`. `memory.grow` past `max_pages` returns `-1` cleanly.
  - **Call-depth & re-entry limits**: `max_call_depth` bounds Wasm frames and host re-entries alike; nested host re-entries are bounded across cross-instance call chains.
  - **Import allow-list**: `HostLinker` refuses instantiation unless every import matches an explicitly registered function, memory, table, or global with a compatible type.
  - **Trap recovery & reuse**: `WasmInstance::release_memory()` frees guest memory buffers; `WasmInstance::reset()` / `reset_with_fuel()` resets an instance cleanly for reuse.

## Toolchain Requirements

- **Minimum recommended Pion toolchain (`wasm_vm >= 0.1.4`)**: `AFK-surf/pion >= ce0d4edd` (`#483`, which marks zero-call `Pion.Ptr.*` and `math_sqrt` builtins as call-free leaves so `ld`/`st` inline into the interpreter loop). Older toolchains (such as pre-`#483` `0f842dc133`) still compile and pass all spec/unit tests with identical semantics, but emit out-of-line/runtime calls on register/memory accesses and regress 1.7–5.7×; downstream consumers upgrading to `0.1.4+` should bump their pinned Pion toolchain to `>= ce0d4edd` in the same change.
- **Peak dispatch throughput (`wasm_vm >= 0.1.6`)**: `AFK-surf/pion >= bec1de0f` (`#502`, shared-table threaded `Jjtbl` dispatch across all 4 QBE emitters) is recommended; `AFK-surf/pion >= efbb3783` (`#529`, proven `u8` `Jjtbl` bounds-check elimination + redundant `Oextuw` removal) further eliminates per-arm `cmp`/`jae`/`bhs` bounds checks across the exhaustive 0..255 dispatch tables.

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
- **Safety boundaries**: All internal buffer/pointer/index/signature fields of `Memory`, `GlobalRef`, `Table`, `FuncType`, `HostFunc`, `HostLinker`, `WasmInstance`, and `WasmModule` are `priv` (with defensive-copy accessors and runtime arity/type checks against the module's validated `FuncType` table); `compile` makes an owned copy of the input `Bytes`, eagerly validates every function (enforcing per-function `50,000` and whole-module `1,000,000` local budgets plus compile-time `br_table` IR budget checks), and lowers each defined function lazily on first invocation while caching per-function IR and a reusable lowering scratch state on `WasmModule` under the `8,388,608`-word (32 MiB of 32-bit IR words) module IR budget (trapping with `TRAP_HOST` if exceeded during lazy lowering).

## Verification

- **143 tests** (`pionc test --only-pkg packages/wasm_vm`, native and `--target wasm32`):
  - 79 official WebAssembly 1.0 spec test suites (`tests/spec/*.bin.gz`, 25,508 assertions covering arithmetic, control flow, memory, tables, bulk memory, conversions, floats/NaN, linking, traps, UTF-8, and invalid/malformed modules, with every validated function force-lowered to check validator/lowering parity)
  - 25 unit & sandbox DoS tests (`src/units_test.pion`)
  - 21 host API, lazy-lowering, dynamic-stack, raw-host (including nested re-entry & memory-grow cache refresh), v0.1.4/v0.1.5/v0.1.6 compact 32-bit IR, threaded `OP_WIDE` (`frame > 255`) immediate/retarget/lazy-shadowing/cold-op, fusion (`OP_BR_F`, `OP_I32_ADD_SHL1..3`, `OP_I64_ANDNOT`, `OP_MEMCPY_64`, `OP_BR_LD_U8_ADD_Z`, `OP_CALL_C1`, `OP_ENTER_CONST`, `OP_LD_I32_ABS`/`OP_ST_32_ABS` non-wrapping OOB), `decode_module` buffer isolation, f64/f32 & fuel/memory-cap tests (`src/api_test.pion`)
  - 9 adversarial security regression tests (`src/security_test.pion`: public API encapsulation & negative/overflow guards including `stack_slots` cap, whole-module local bomb budget, 32-bit `table.init` production codec & segment indexing, shared-table owner cleanup on overwrite, re-exported host ABI validation, mutable host signature array aliasing isolation, `br_table` IR compile-budget exhaustion, preserved `Table` declared max limits, and multi-function `malformed` precedence over earlier `invalid`)
  - End-to-end `--wasm-plugin` transcript parity test against `wasmi` 0.45 (`src/e2e_test.pion`)
  - Deterministic mutation fuzz test (`src/fuzz_test.pion`)
  - Jump-table opcode consistency test (`src/ir_test.pion`)
- **4-mode `wasm_smoke` parity** (`packages/wasm_vm/wasm_smoke`): Native Debug, Native Release, Wasm32 Debug, and Wasm32 Release all produce byte-for-byte identical stdout.

## Benchmarks

Same-machine, strictly interleaved comparison (byte-for-byte identical checksums across all modes) of `wasm_vm 0.1.6` (with `AFK-surf/pion#529` QBE `efbb3783`) against Rust `wasmi 2.0.5` (`--release`, `lto = "fat"`, `codegen-units = 1`, lazy-translation, fuel metering enabled):

### Linux `x86_64` (AMD Ryzen 7 PRO 8845HS)

| Workload | `wasm_vm 0.1.6` fuel (ms) | `wasmi 2.0.5` fuel (ms) | vs `wasmi 2.0.5` | Checksum |
| --- | ---: | ---: | ---: | --- |
| `fib_rec` | 12.045 | 20.855 | **1.73x** | `e2b42a7082126ffa` |
| `sieve_100k` | 2.956 | 3.025 | **1.02x** | `1e3ee134d5f4e204` |
| `sha256_64kb` | 7.394 | 9.139 | **1.24x** | `01b147d6bbac01a1` |
| `json_filter_1k` | 4.699 | 5.990 | **1.27x** | `6e7bf0f0115a7569` |
| `sched_score_100` | 0.421 | 0.449 | **1.07x** | `a2a5d6393c8468c7` |
| `cold_instantiate` | 0.116 | 0.174 | **1.50x** | `07ee7e07b4b19223` |
| `warm_instantiate` | 0.0131 | 0.0147 | **1.13x** | `07ee7e07b4b19223` |
| **Geomean (6 workloads)** | | | **1.28x** | all equal |
| `coremark_1_0` | 27.359 | 25.928 | 0.95x | `0000000040a00000` |

- Linux `x86_64` real-world cold start, host calls & memory: 4 MB `spidermonkey.wasm` compile **13.14 ms**; `hostcall_noop_raw` **13.7 ns/call**; 20-instance incremental RSS **23.4 KiB/instance**; `bench.wasm` post-lowering IR **26,836 B / 21,913 B (1.225×)**; extended 14-case suite (`execute` fuel): 9-Int geomean **0.95x**, 4-FP geomean **0.88x** (`matrix_mul_200` **1.32x**, `argon2_3000` **1.15x**, `rev_complement` **1.39x**, `regex_redux` **1.35x**, `mandelbrot_150` 0.67x).

### macOS `arm64` (Apple M5 Pro, idle load ~1.4)

- `bench.wasm` (interleaved fuel vs `wasmi 2.0.5` lazy-translation): `fib_rec` **1.44–1.72x**, `sieve_100k` 0.86–0.95x, `sha256_64kb` **1.04x**, `json_filter_1k` **1.11x**, `sched_score_100` 0.98x, `cold_instantiate` **1.44x** (`warm_instantiate` 6.4–7.5 µs).
- `coremark_1_0`: **15.84 ms** vs `12.23 ms` (**0.77x**); extended 14-case suite (`execute` fuel): 9-Int geomean **0.79x** (10-Int incl. `regex_redux` **0.81x**), 4-FP geomean **0.72x**.
- macOS `arm64` real-world cold start & host calls: 4 MB `spidermonkey.wasm` compile **8.50 ms**; `hostcall_noop_raw` **6.3 ns/call** (beats `wasmi 2.0.5`'s `6.8 ns/call`).

See [`bench/README.md`](bench/README.md) for reproduction commands (`wasmi 2.0.5` lazy-translation, `--release`, `lto = "fat"`, `codegen-units = 1`).
