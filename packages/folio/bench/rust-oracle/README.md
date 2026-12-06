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
# Rust 1.95.0 (the toolchain the product CI pins) with the wasm32-unknown-unknown target.
WASM_OPT=/path/to/binaryen-version_125/bin/wasm-opt sh build.sh /tmp/folio-rust-oracle
```

Nothing is written into the repository (`CARGO_TARGET_DIR` is under the output
directory). Outputs: `bin/folio-rust-oracle`, `bin/folio-rust-oracle-prof`
(symbols, line tables and frame pointers for profilers), `wasm/pdf-worker.raw.wasm`
(the product build before `wasm-opt`), `wasm/pdf-worker.named.wasm` + `.map`
(same flags, nothing stripped, for size attribution) and, when `WASM_OPT` is
set, `wasm/pdf-worker.opt.wasm` (the product's `wasm-opt -Oz` line).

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
  `../oracle_run.py` adds `crash:signal<N>`, `crash:exit<N>`, `timeout` and
  `missing_file`. The ABI has no password field, so a document that needs a
  password is an `open_failed` reference result.
- `--px 0` (the default) means the worker's default long edge (1024).

stdout is byte-stable. `--timing` writes monotonic wall times in nanoseconds
to stderr (`timing <file_sha256> open - 0 <ns>` and
`timing <file_sha256> render <page> <iteration> <ns>`); the times cover the
ABI call only (request copy, parse or render, response frame), not file reading
or hashing. `--repeat N` renders the page range N times in one process, still
with a fresh `RenderCache` per render; only the first iteration prints page lines.

The pinned product crate predates the fix that makes fat LTO effective for
the wasm (see `monoid-pdf-wasm/PROVENANCE.md`): the wasm built from it is the
product artifact of that commit, without LTO, while the native CLI (a `bin`)
does get fat LTO. Hashes are unaffected; re-pin before freezing size or
timing baselines.

Goldens (in `../goldens/`) are per target: the native x86-64 build and the wasm32 `+simd128`
build are separate references and are not expected to agree on every page
(different SIMD code paths in the dependencies).

## Drivers (in `..`)

- `oracle_run.py` runs an engine over `corpus/manifest.json` and prints
  `px id <line>`; crashes, timeouts and missing files become error lines.
- `aa_timing.py` / `aa_stats.py` paired, order-balanced timing of two engines
  and the summary (A/A noise floor when both are the same build).
- `wasm_ledger.py` closed byte ledger of the named wasm (sections, code by
  crate, data by origin).
- `profile_buckets.py` buckets a callgrind or V8 CPU profile by crate and stage.
