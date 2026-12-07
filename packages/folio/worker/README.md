# Folio PDF Worker

Build the standalone `pdf-worker.wasm` with Pion and Binaryen 125, then run the ABI v1 contract tests.

```sh
sh packages/folio/worker/build.sh /tmp/folio-worker
node packages/folio/worker/test_abi.mjs /tmp/folio-worker/pdf-worker.wasm
```

`PIONC` and `PION_WASM_OPT` can select the toolchain binaries. The artifact has zero imports. The same Node host runs the locked Rust reference and Folio.

```sh
node packages/folio/bench/rust-oracle/run_wasm.mjs /tmp/folio-worker/pdf-worker.wasm \
  --px 1024 packages/folio/bench/corpus/selfmade/vector_paths.pdf
```

Each instance holds one document. `abi_version()` returns 1. The host calls `prepare(len)`, writes
the opcode and payload to the returned linear-memory address, then calls `invoke()` for the response length
and `output_ptr()` for its address. A successful `prepare` invalidates the previous response. Read the response
before preparing the next request.

| Request | Payload | Success response, after byte `1` |
|---|---|---|
| Open, opcode `1` | PDF bytes | Page count (`u32`), then width and height in points (`f32` each) per page |
| Render, opcode `2` | Zero-based page index and requested maximum edge (`u32` each) | Width and height in pixels (`u32` each), width and height in points (`f32` each), then row-major premultiplied RGBA8 |

Numeric fields are little-endian. Error responses start with byte `0`, followed by UTF-8 text. A rejected oversized
request returns 0 from `prepare`. Rejected opens leave the prior document available. The Folio renderer
writes RGBA directly after the 17-byte render header in a single allocation. The host's transfer copy
lives in JavaScript memory.

`bench_w1.py` runs the 15 frozen W1 cases against the Rust worker, the Folio worker, and both CLI builds.
It checks all samples against the existing Wasm32 goldens, rotates engine order, and records the timing and
linear-memory page counts. Use `--help` for the four Wasm paths, Pion runtime, and fixture cache.
The CLI's `--timing` phase still takes an in-Wasm proxy copy for the timing driver. Regular CLI calls hash the raster directly.
