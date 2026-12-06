# Folio Rust oracle

The frozen Rust reference that Folio (a pure Pion port of `hayro 0.9.0`) is
compared against. It is a reference, not a framework: one native CLI, one Node
runner, one build script.

| Path | What it is |
|---|---|
| `monoid-pdf-wasm/` | The product PDF worker crate, copied unmodified (see `monoid-pdf-wasm/PROVENANCE.md`). Its `Cargo.lock` pins every dependency. |
| `Cargo.toml`, `Cargo.lock`, `src/main.rs` | Native CLI. It compiles `monoid-pdf-wasm/src/lib.rs` as a module and calls the same ABI v1 entry points the browser worker calls (`prepare` / `invoke` / `output_ptr`). `Cargo.lock` is the product lock with only the root package renamed, so `cargo tree --locked` resolves the same 77 packages at the same versions. |
| `run_wasm.mjs` | Node runner for the product wasm (`wasm32-unknown-unknown`, `+simd128`), same ABI v1 calls as the browser worker, same output lines as the CLI. |
| `build.sh` | Builds everything into a directory outside the repository. |

Both sides therefore render exactly like the product worker: `hayro` default
features (`embed-fonts`, `embed-cmaps`), white background, a fresh
`RenderCache` per render, default long edge 1024 px, maximum 4096 px, and the
product profile (`opt-level = "z"`, fat LTO, one codegen unit, `panic = "abort"`).

## Build

```sh
# Rust 1.95.0 (the toolchain the product CI pins) with the wasm32-unknown-unknown target,
# and binaryen version_125 (the product pin). wasm-opt is mandatory, as in the product script.
WASM_OPT=/path/to/binaryen-version_125/bin/wasm-opt sh build.sh /tmp/folio-rust-oracle
```

Nothing is written into the repository (`CARGO_TARGET_DIR` is under the output
directory).

| Output | What it is |
|---|---|
| `wasm/pdf-worker.wasm` | **The product artifact**: produced by running the pinned `monoid-pdf-wasm/build.sh` itself (cargo with fat LTO and `+simd128`, then `wasm-opt -Oz`). The wasm reference for hashes, size and timing. |
| `wasm/pdf-worker.cargo.wasm` | The same build before `wasm-opt`. |
| `wasm/pdf-worker.named.wasm`, `.map` | The cargo build again, not stripped, with a linker map: input of `../wasm_ledger.py`. |
| `bin/folio-rust-oracle` | Native CLI, **product-equivalent** profile `oracle` (`opt-level = "z"`, fat LTO, one codegen unit, `panic = "abort"`). Native hashes (`../goldens/native-x86_64.tsv`) and product-equivalent native timings come from this one. |
| `bin/folio-rust-oracle-o3` | Native CLI, **native-throughput reference**, profile `oracle-speed` (the same with `opt-level = 3`): what a native user of the Rust engine would ship. Use it when Folio's native throughput is compared; it is not the product configuration. |
| `bin/folio-rust-oracle-prof` | The product-equivalent build with symbols, line tables and frame pointers, for profilers. |

## Output

```sh
folio-rust-oracle [--px N] [--pages A-B|A-|A] [--timing] [--repeat N] file.pdf
node run_wasm.mjs pdf-worker.wasm [same options] file.pdf
```

stdout, one tab-separated line per page (pages are 0-based):

```text
file_sha256  page  width  height  logical_w_bits  logical_h_bits  rgba_sha256  status
```

- `rgba_sha256` is the SHA-256 of the premultiplied RGBA8 bytes the worker
  returns (row-major from the top-left); `logical_*_bits` are the page size in
  points as IEEE-754 `f32` bit patterns.
- `status` is `ok` or `error:<category>`; an error line has `0 0 - - -` in the
  size and hash columns. Categories from the worker: `open_failed:<LoadPdfError
  variant>`, `page_out_of_range`, `invalid_dimensions`, `empty_input`,
  `request_too_large`, `other`. The Node runner adds `trap`; the driver
  `../oracle_run.py` adds `crash:signal<N>`, `crash:exit<N>`, `timeout`,
  `missing_file` and `missing_page`. An open failure is one document line with
  `-` in the page column; it stands for every page of the document. The ABI has no password field, so a document that needs a
  password is an `open_failed` reference result.
- `--px 0` (the default) means the worker's default long edge (1024).

stdout is byte-stable, and each page line is written as soon as the page is
done, so a crash on a later page keeps the earlier lines and ends in a non-zero
exit status. The Node runner exits with status 3 after the last page if any
page trapped.

`--timing` writes monotonic times in nanoseconds to stderr as
`timing <file_sha256> <phase> <page> <iteration> <value>`:

| Phase | Native CLI | Node runner |
|---|---|---|
| `compile` | not applicable | `new WebAssembly.Module` (no code cache) |
| `instantiate` | not applicable | `new WebAssembly.Instance` |
| `copy_in` | `prepare` + copying the document into the worker | the same, into wasm memory |
| `open` | `invoke` of the open request | the same |
| `render` (per page, iteration) | `invoke` of a render request, including building the response frame | the same |
| `copy` (per page, iteration) | copying the frame out of the worker's buffer | copying the RGBA out of wasm memory, as the browser worker does |
| `memory_pages` (per page, iteration) | not applicable | wasm linear memory in 64 KiB pages after that render; memory never shrinks, so the last value is the high-water mark |

File reading and hashing are never timed. `--repeat N` renders the page range
N times in the one process / wasm instance, still with a fresh `RenderCache`
per render: iteration 0 is the cold render, later iterations are steady state.
Only the first iteration prints page lines.
Every iteration is checked: a render whose outcome (status and size) differs
from iteration 0 ends the run with a message naming the page and the iteration
and exit status 4. Page phases are reported for successful renders only, and a
reported duration is at least 1 ns.

Goldens (in `../goldens/`) are per target: the native x86-64 build and the wasm32 `+simd128`
build are separate references and are not expected to agree on every page
(different SIMD code paths in the dependencies).

## Drivers (in `..`)

- `expected.py` is the one validation path of all drivers: it builds the exact
  expected key set from manifest x sizes x repeat x phases (and expected
  statuses), parses output into a table keyed by the full key (a repeated key
  is rejected at insertion) and compares exactly. Missing, extra, duplicate,
  malformed or wrongly valued items make every driver exit non-zero.
- `oracle_run.py` runs an engine over `corpus/manifest.json` and prints
  `px id <line>`. The manifest is the expected key set: the exit status is 0
  only for a complete listing with the expected statuses (see its header).
- `aa_timing.py` / `aa_stats.py` paired, order-balanced timing of two engines
  and the summary (A/A noise floor when both are the same build); cold start
  and steady state (`--repeat`) are separate; runs that did not do the same
  work are rejected.
- `wasm_ledger.py` closed byte ledger of the named wasm (sections, code by
  crate, data by origin).
- `profile_buckets.py` buckets a callgrind or V8 CPU profile by crate and stage.
- `tests/` regression tests of the drivers:
  `python3 -B -m unittest discover -s packages/folio/bench/tests`.
