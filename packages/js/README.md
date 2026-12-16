# `js`

Pure Pion sandboxed ECMAScript (ES5 + ES6 core) bytecode compiler and virtual machine, with zero `World` / OS dependencies and full Native + Wasm32 support.

## Architecture

- **64-bit NaN-boxed `JsVal` (`UInt64`)**: zero heap allocation for primitives (`Undefined`, `Null`, `Bool`, `Int32`, `Float64`, `Uninit`, `Symbol`).
- **Arena Mark-and-Sweep GC**: typed `JsObject` / `JsString` arenas with explicit iterative gray worklist, safepoint-triggered collection, and pre-allocation `Int64` memory accounting (`charge_mem`) to prevent 32-bit overflow and OOM crashes.
- **Iterative Pratt / precedence-climbing parser**: handles arbitrarily long left-associative expression chains in O(1) host stack depth, with configurable `max_ast_depth` guard (default 250).
- **Explicit heap `CallFrame` & `TryHandler` stacks**: zero host recursion for JS-to-JS calls, exhaustive `match op` (`0..255`) single-byte opcode dispatch, and monomorphic `JSShape` hidden-class inline caches (`OP_GET_FIELD` / `OP_PUT_FIELD`, transitioning to dictionary mode above 32 properties or 4,096 total shapes).
- **Dual-encoding `JsString`**: Latin-1 (`Bytes`) fast path + UTF-16 (`Array[Int]`) code-unit storage preserving ECMAScript surrogate semantics (`'😀'.length === 2`).
- **Deterministic sandboxing**: uncatchable `FuelLimit`, `MemoryLimit`, `StackLimit`, and `Interrupted` errors (cannot be intercepted by JS `try/catch`).

## v0.1.0 Scope

- **Language**: arithmetic/bitwise/logical/comparison/assignment operators, `typeof`/`void`/`delete`/`in`/`instanceof`, `?.` and `??`, `if`/`else`/`switch`/`for`/`while`/`do..while`/`for..in`/`for..of` (including destructuring), labeled `break`/`continue`, `try`/`catch`/`finally`, closures, `var`/`function` hoisting, `let`/`const` block scope with per-iteration loop bindings, arrow functions, default/rest/spread parameters, `class`/`extends`/`super`, object/array destructuring, template literals, getters/setters.
- **Builtins**: `Object`, `Function` (`call`/`apply`/`bind`, `new Function`), `Array` (dense unboxed fast path + stable iterative merge sort + HOFs including `flat`/`flatMap`), `String` (including `match`/`matchAll`/`search`/`replace(re, str|fn)`/`replaceAll`/`split(re)`), `RegExp` (backed by `ecma_regex`, sharing VM fuel), `ArrayBuffer`, `DataView`, & `TypedArray` (`Int8`/`Uint8`/`Uint8Clamped`/`Int16`/`Uint16`/`Int32`/`Uint32`/`Float32`/`Float64`), `Map` & `Set` (O(1) hash-indexed SameValueZero, insertion order, `.next()` iterators, live `for..of`), `Date` (host-injected clock `set_now_ms`, `Date.UTC`, `Date.parse`, ISO-8601/RFC 2822, getters & setters), `Number`, `Boolean`, `Math` (via `dmath`), `Error` + 6 subclasses, `JSON.parse`/`stringify` (with `reviver` and cycle detection), `encodeURI`/`decodeURI`/`encodeURIComponent`/`decodeURIComponent`, `parseInt`/`parseFloat`/`isNaN`/`isFinite`, dynamic `eval` (sharing VM fuel & limits), `console.log`.
- **Out of scope for v0.1.0**: `Promise`/`async`/`await`, `Proxy`/`Reflect`, `BigInt` literals, ES module loader, DOM/Web APIs.

## Known Limitations (v0.1.0)

- **Dense arrays**: sparse array holes are normalized to `undefined` rather than distinct elisions (`0 in [,]` is `true`).
- **Primitive wrappers**: `new Number()` / `new String()` / `new Boolean()` return primitive values rather than wrapper objects.
- **Parameter & property semantics**: destructuring in function parameters (`function f({a}) {}`), `writable: false` enforcement on `Object.defineProperty`, strict-mode runtime errors (e.g. assigning to undeclared globals or frozen objects), and Temporal Dead Zone (TDZ) `ReferenceError` on `let`/`const` before initialization are not yet enforced.
- **Function source & formatting**: `Function.prototype.toString()` returns a placeholder string; `String.prototype.toLowerCase`/`toUpperCase` are ASCII-only (no full Unicode case folding or `localeCompare`); `Number.prototype.toPrecision`/`toExponential` are not yet implemented.
- **Global-only `eval` scope**: `eval(code)` executes in global scope (indirect-eval semantics) and does not capture enclosing function local variables or `arguments`; `eval` shares the VM's cumulative compile/execution fuel, memory quota, and call-depth limits.
- **Permanent atom table & host stack bounds**: distinct property names written to objects are interned permanently (`~128 B + key length` charged against `max_memory_bytes`, capping a single VM at ~240k unique written property names under the default 32 MiB limit; reading non-existent keys does not intern). Class methods are currently enumerable; `get_global` returns `JsValue::Null` if materializing the value exceeds `max_memory_bytes`; default `max_host_reentry = 64` uses ~320 KiB of native stack.

## Usage

```pion
import "js"

let vm = js::JsVm::new()
let res = vm.eval("let xs = [3, 1, 4, 1, 5]; xs.sort((a, b) => a - b).join(',')")?
// Ok(JsValue::Str("1,1,3,4,5"))
```

## License

MIT License. Clean-room pure Pion implementation whose VM architecture and test coverage reference QuickJS-ng (MIT License, Copyright (c) 2017-2021 Fabrice Bellard, Charlie Gordon, and QuickJS-ng contributors).
