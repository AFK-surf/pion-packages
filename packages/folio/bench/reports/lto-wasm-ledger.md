# Folio W0 Fat-LTO Wasm Size Ledger (the archived Rust reference)

## Artifact Bytes & Checksums

| Artifact | Raw Bytes | GNU `gzip -9` | `brotli -11` | SHA-256 | Notes |
|---|---:|---:|---:|---|---|
| **CI `pdf-worker.wasm` (`pdf-wasm-wasm32-f180a8c53d01190fef3ef59e`)** | **3,101,793** | **1,489,246** | **1,243,890** | `2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80` | Authoritative stripped release (`wasm-opt -Oz`), Rust `1.95.0` |
| Local `pdf-worker.wasm` (Linux `binaryen v125`, stripped) | 3,103,342 | - | - | `2aec7848fb0e2198382beee299b552d346ec8e62ee9c3369d4ba00099aa07872` | 0 pixel diffs vs CI across 201 golden lines (`Code` `1,916,951 B`) |
| Local `pdf-worker.opt-named.wasm` (DWARF stripped, `wasm-opt -Oz -g --strip-producers`) | 3,500,728 | - | - | `07ec741617f19ce541d48e0118d310b698a48fe651fe1f54acd4fd68d034c0ce` | Preserves `name` (`3,994` / `4,084` funcs); **exact `Code` byte count `1,916,695 B` & 4,084/4,084 function length match vs CI** |
| Local `pdf-worker.cargo.wasm` (pre-`wasm-opt`) | 3,781,045 | - | - | - | Identical `code`/`data` payloads to `pdf-worker.named.wasm` after stripping `.debug_*` |
| Local `pdf-worker.named.wasm` (pre-`wasm-opt` unstripped ELF/DWARF + names) | 4,207,993 | - | - | - | Pre-`wasm-opt` reference (`Code` `2,151,294 B`, `4,607` funcs, `Data` `1,190,407 B`) |

---

## 1. Authoritative CI Release Closure (`ci-pdf-worker.wasm`, `3,101,793` bytes)

### 1.1 Closed Section Breakdown & Section SHA-256 vs Named/Stripped Local Siblings

| part | header bytes | payload bytes | total | % of file | SHA-256 (section payload) | vs `pdf-worker.opt-named.wasm` | vs Local stripped `pdf-worker.wasm` |
|---|---:|---:|---:|---:|---|---|---|
| file header (magic + version) | 8 | 0 | 8 | 0.00% | - | identical | identical |
| `type` | 3 | 1,126 | 1,129 | 0.04% | `2de445085a4fe6e4be102c6987a3f9d182563d2a4a815c28f0c74c3c2ed47a25` | **EXACT** (`1,126 B`) | `1,126 B` (diff SHA) |
| `function` | 3 | 4,091 | 4,094 | 0.13% | `dc3b7283d4ef270346c53312d946ab99d63a8835386e2ed599907d88a079830d` | **EXACT** (`4,084` funcs) | `4,097 B` (diff SHA) |
| `table` | 2 | 7 | 9 | 0.00% | `e59f7dff47ea89e2d5c61797177428a1afe4ab39534eb9b463f0a23e15a82244` | **EXACT** | **EXACT** |
| `memory` | 2 | 3 | 5 | 0.00% | `86398ce5e8e8dda4ccbba23b654766b01ce29d26131cf639bb248348e4d57f5f` | **EXACT** | **EXACT** |
| `global` | 2 | 25 | 27 | 0.00% | `f5cc36818c43bb08f4c0546d29be450e1e1e4b052b4e0396cfb88932aec8a86d` | `25 B` (diff init) | `25 B` (diff init) |
| `export` | 2 | 83 | 85 | 0.00% | `de39b528400aae4a221b4c5134bac846faabd7445c6bb9c37af4a2a83a43ef0f` | **EXACT** | **EXACT** |
| `elem` | 3 | 1,533 | 1,536 | 0.05% | `7af0f51536075a28ccfe6ece65d8295fb9a1557c159a98f7335fc8aba9da2a0d` | **EXACT** | `1,533 B` (diff SHA) |
| `datacount` | 2 | 2 | 4 | 0.00% | `15f07157f2adab5540b809d19f160783b1ae2c2777ae8da9205765925b13c611` | **EXACT** | **EXACT** |
| `code` | 4 | 1,916,695 | 1,916,699 | 61.79% | `eaa597d5ba17f7ef2704272a838bb4a97fe8f84e54a1dfa7dc4f89b5f44b2ac8` | **`1,916,695 B`** (`4,084/4,084` exact func lengths; `2,793` exact func bodies) | `1,916,951 B` (+256 B diff) |
| `data` | 4 | 1,178,033 | 1,178,037 | 37.98% | `60e561665156c39cfe5c7dc8a88cf59988f3974c99890c221103abdb02a999d6` | `1,179,344 B` (-1,311 B path-string shift) | `1,179,344 B` |
| `custom:target_features` | 3 | 157 | 160 | 0.01% | `26d0d4873506ba74a18d1d097537ae2381619ddca0641a8826d7d86830889320` | **EXACT** | `133 B` |
| **sum** | | | **3,101,793** | **100.00%** | — | `3,500,728 B` (incl. `custom:name`) | `3,103,342 B` |

### 1.2 CI `Code` Section Exact Body-Match Attribution vs `pdf-worker.opt-named.wasm` (`1,916,695` B, `4,084` functions)

Comparing each of CI's `4,084` function bodies byte-for-byte against the local `wasm-opt -Oz -g --strip-producers` named sibling (`pdf-worker.opt-named.wasm`):
- **`2,793 / 4,084` functions (`465,377 B`)** match **byte-for-byte in instruction sequence and index**, naming their crates directly without guessing.
- **`1,291 / 4,084` functions (`1,451,316 B`)** match **every function's exact encoded length** (`4,084 / 4,084` function lengths identical at the same index `[0..4083]`) and sum to exact **`1,916,695 B`**, differing in-body solely because CI's `Data` section is `1,311 B` smaller (`1,178,033` vs `1,179,344 B`, shifted workspace/cargo path constants in `.rodata` changing `i32.const` literal addresses).

Closed table attribution for CI `pdf-worker.wasm` (`Code` payload = **`1,916,695 B`**):

| Crate (exact byte-identical CI functions) / Unmatched Remainder | Functions | Bytes | % of Code | % of File |
|---|---:|---:|---:|---:|
| `(unattributed: post-wasm-opt .rodata offset / codegen diff)` | 1,291 | 1,451,316 | 75.72% | 46.79% |
| `std (core/alloc/std)` | 867 | 96,039 | 5.01% | 3.10% |
| `read_fonts` | 408 | 84,257 | 4.40% | 2.72% |
| `skrifa` | 91 | 36,174 | 1.89% | 1.17% |
| `hayro_syntax` | 120 | 25,225 | 1.32% | 0.81% |
| `vello_cpu` | 38 | 25,038 | 1.31% | 0.81% |
| `(runtime / exports / compiler-builtins)` | 122 | 23,372 | 1.22% | 0.75% |
| `hayro_interpret` | 108 | 22,906 | 1.20% | 0.74% |
| `hayro_jbig2` | 41 | 16,540 | 0.86% | 0.53% |
| `kurbo` | 55 | 14,217 | 0.74% | 0.46% |
| `pic_scale` | 101 | 11,450 | 0.60% | 0.37% |
| `hayro_cmap` | 28 | 10,637 | 0.55% | 0.34% |
| `hashbrown` | 63 | 10,474 | 0.55% | 0.34% |
| `moxcms` | 50 | 10,337 | 0.54% | 0.33% |
| `vello_common` | 38 | 8,407 | 0.44% | 0.27% |
| `smallvec` | 84 | 7,692 | 0.40% | 0.25% |
| `hayro_jpeg2000` | 39 | 6,623 | 0.35% | 0.21% |
| `(unnamed post-opt helper)` | 68 | 6,605 | 0.34% | 0.21% |
| `peniko` | 2 | 5,211 | 0.27% | 0.17% |
| `hayro` | 17 | 4,337 | 0.23% | 0.14% |
| `pxfm` | 25 | 4,074 | 0.21% | 0.13% |
| `hayro_font` | 22 | 3,510 | 0.18% | 0.11% |
| `std generics for hayro_interpret` | 57 | 3,320 | 0.17% | 0.11% |
| Remaining matched crates (`zune_jpeg`, `color`, `hayro_ccitt`, `brotli_decompressor`, `hayro_postscript`, `ab_glyph_rasterizer`, `memchr`, `siphasher`, `zlib_rs`, `fearless_simd`, `font_types`, `alloc_stdlib`, `phf_shared`, `bytemuck`, `zune_core`, `foldhash`, `arrayvec`, std generics for dep crates) | 389 | 28,932 | 1.51% | 0.93% |
| `(function count field)` | - | 2 | 0.00% | 0.00% |
| **sum** | **4,084** | **1,916,695** | **100.00%** | **61.79%** |

### 1.3 Post-`wasm-opt -Oz` Crate Totals via Indexed Named Sibling (`pdf-worker.opt-named.wasm`, `4,084` funcs, `1,916,695` B `Code`)

Because all `4,084 / 4,084` function indices in `pdf-worker.opt-named.wasm` match CI `pdf-worker.wasm` in exact per-function byte length (and share `type`, `function`, `table`, `memory`, `export`, `elem`, `datacount`, `target_features` SHA-256), assigning names by matching function index (`3,994` preserved names + `90` unnamed `wasm-opt` helpers) gives the complete post-`wasm-opt -Oz` crate distribution summing to **`1,916,695 B`** (subject to the `1,291`-function `.rodata` pointer-offset caveat above):

| Crate (`pdf-worker.opt-named.wasm` post-`wasm-opt -Oz`) | Functions | Bytes | % of Code |
|---|---:|---:|---:|
| `hayro_syntax` | 275 | 248,797 | 12.98% |
| `std (core/alloc/std)` | 1,151 | 204,168 | 10.65% |
| `hayro_jbig2` | 61 | 188,032 | 9.81% |
| `read_fonts` | 496 | 185,323 | 9.67% |
| `hayro_interpret` | 185 | 149,359 | 7.79% |
| `vello_cpu` | 89 | 122,127 | 6.37% |
| `skrifa` | 127 | 121,435 | 6.34% |
| `moxcms` | 101 | 97,809 | 5.10% |
| `(runtime / exports / compiler-builtins)` | 242 | 89,813 | 4.69% |
| `zune_jpeg` | 45 | 77,667 | 4.05% |
| `hayro_jpeg2000` | 81 | 58,976 | 3.08% |
| `hayro` | 35 | 52,853 | 2.76% |
| `pic_scale` | 154 | 46,456 | 2.42% |
| `vello_common` | 90 | 39,913 | 2.08% |
| `hayro_cmap` | 37 | 37,408 | 1.95% |
| `kurbo` | 72 | 25,067 | 1.31% |
| `brotli_decompressor` | 31 | 19,772 | 1.03% |
| `pxfm` | 31 | 19,348 | 1.01% |
| `hayro_font` | 43 | 18,536 | 0.97% |
| `smallvec` | 121 | 18,000 | 0.94% |
| `flate2` | 2 | 14,926 | 0.78% |
| `(unnamed post-opt helper)` | 90 | 11,735 | 0.61% |
| `hashbrown` | 63 | 10,474 | 0.55% |
| `hayro_postscript` | 19 | 8,228 | 0.43% |
| `zlib_rs` | 18 | 7,391 | 0.39% |
| `color` | 29 | 6,376 | 0.33% |
| `peniko` | 10 | 5,625 | 0.29% |
| Other crates (`hayro_ccitt`, `zune_core`, `fearless_simd`, `memchr`, `foldhash`, `ab_glyph_rasterizer`, `siphasher`, `font_types`, `alloc_stdlib`, `phf`, `bytemuck`, `phf_shared`, `arrayvec`) + std generics | 366 | 30,529 | 1.59% |
| `(function count field)` | - | 2 | 0.00% |
| **sum** | **4,084** | **1,916,695** | **100.00%** |

- **CI Data Section (`1,178,033 B`, `37.98%` of CI file)**: Closed pre-`wasm-opt` ELF linker attribution (`Data 1,190,407 B` in §2 below) shows `75.53%` anonymous constants (`.rodata` CFF/encoding/ICC/JBIG2/decode tables from `folio_oracle_worker`), `21.34%` named statics, and `3.01%` linker merged constant pool; `wasm-opt -Oz` trims `12,374 B` (`1,190,407` -> `1,178,033 B`, including `1,311 B` path-string reduction vs local `1,179,344 B`).

---

## 2. Pre-`wasm-opt` Reference Ledger (`pdf-worker.named.wasm`, `4,207,993` bytes)

> Note: This pre-`wasm-opt` section preserves full `custom:name` + `.debug_*` + ELF linker `.map` (`wasm_ledger.py`) output prior to `wasm-opt -Oz` (`2,151,294 B` Code / `4,607` functions, `1,190,407 B` Data) and is retained solely as the unoptimized compiler/linker baseline against the closed CI `3,101,793 B` artifact in §1.

### 2.1 Sections (closed: rows sum to the pre-opt file size)

| part | header bytes | payload bytes | total | % of file |
|---|---:|---:|---:|---:|
| file header (magic + version) | 8 | 0 | 8 | 0.00% |
| type | 3 | 1129 | 1132 | 0.03% |
| function | 3 | 4621 | 4624 | 0.11% |
| table | 2 | 7 | 9 | 0.00% |
| memory | 2 | 3 | 5 | 0.00% |
| global | 2 | 25 | 27 | 0.00% |
| export | 2 | 83 | 85 | 0.00% |
| elem | 3 | 1536 | 1539 | 0.04% |
| code | 5 | 2151294 | 2151299 | 51.12% |
| data | 4 | 1190407 | 1190411 | 28.29% |
| custom:.debug_abbrev | 3 | 12155 | 12158 | 0.29% |
| custom:.debug_info | 4 | 114217 | 114221 | 2.71% |
| custom:.debug_ranges | 4 | 19446 | 19450 | 0.46% |
| custom:.debug_str | 4 | 152292 | 152296 | 3.62% |
| custom:.debug_line | 4 | 128819 | 128823 | 3.06% |
| custom:name | 4 | 431663 | 431667 | 10.26% |
| custom:producers | 2 | 77 | 79 | 0.00% |
| custom:target_features | 3 | 157 | 160 | 0.00% |
| **sum** | | | **4207993** | 100.00% |

Compared with `pdf-worker.cargo.wasm` (`3,781,045` bytes):
- `type`: identical (`1,129` vs `1,129` bytes)
- `function`: identical (`4,621` vs `4,621` bytes)
- `table`: identical (`7` vs `7` bytes)
- `memory`: identical (`3` vs `3` bytes)
- `global`: identical (`25` vs `25` bytes)
- `export`: identical (`83` vs `83` bytes)
- `elem`: identical (`1,536` vs `1,536` bytes)
- `code`: identical (`2,151,294` vs `2,151,294` bytes)
- `data`: identical (`1,190,407` vs `1,190,407` bytes)
- sections present in only one of the two: `['custom:.debug_abbrev', 'custom:.debug_info', 'custom:.debug_line', 'custom:.debug_ranges', 'custom:.debug_str']`

### 2.2 Pre-`wasm-opt` Code section by crate (`2,151,294` payload bytes, `4,607` functions)

| crate | functions | bytes | % of code | % of file |
|---|---:|---:|---:|---:|
| std (core/alloc/std) | 1492 | 268550 | 12.48% | 6.38% |
| hayro_syntax | 282 | 210756 | 9.80% | 5.01% |
| read_fonts | 533 | 208759 | 9.70% | 4.96% |
| hayro_jbig2 | 70 | 205307 | 9.54% | 4.88% |
| hayro_interpret | 191 | 149800 | 6.96% | 3.56% |
| skrifa | 129 | 131741 | 6.12% | 3.13% |
| vello_cpu | 93 | 115129 | 5.35% | 2.74% |
| moxcms | 108 | 109563 | 5.09% | 2.60% |
| (runtime / exports / compiler-builtins) | 324 | 108811 | 5.06% | 2.59% |
| zune_jpeg | 48 | 96447 | 4.48% | 2.29% |
| hayro_jpeg2000 | 86 | 93007 | 4.32% | 2.21% |
| hayro | 36 | 57220 | 2.66% | 1.36% |
| pic_scale | 156 | 55435 | 2.58% | 1.32% |
| vello_common | 90 | 43014 | 2.00% | 1.02% |
| hayro_cmap | 38 | 40169 | 1.87% | 0.95% |
| hayro_font | 46 | 34340 | 1.60% | 0.82% |
| fearless_simd | 7 | 32118 | 1.49% | 0.76% |
| kurbo | 74 | 25866 | 1.20% | 0.61% |
| pxfm | 40 | 24419 | 1.14% | 0.58% |
| smallvec | 137 | 22896 | 1.06% | 0.54% |
| brotli_decompressor | 31 | 22061 | 1.03% | 0.52% |
| hashbrown | 98 | 20499 | 0.95% | 0.49% |
| flate2 | 3 | 15460 | 0.72% | 0.37% |
| hayro_postscript | 19 | 9254 | 0.43% | 0.22% |
| zlib_rs | 19 | 8031 | 0.37% | 0.19% |
| color | 29 | 7390 | 0.34% | 0.18% |
| std generics for hayro_interpret | 67 | 4162 | 0.19% | 0.10% |
| zune_core | 8 | 2313 | 0.11% | 0.05% |
| hayro_ccitt | 6 | 2252 | 0.10% | 0.05% |
| std generics for hayro_jpeg2000 | 24 | 2218 | 0.10% | 0.05% |
| std generics for moxcms | 38 | 1914 | 0.09% | 0.05% |
| std generics for hayro_syntax | 44 | 1852 | 0.09% | 0.04% |
| std generics for vello_common | 44 | 1777 | 0.08% | 0.04% |
| memchr | 5 | 1500 | 0.07% | 0.04% |
| std generics for hayro_jbig2 | 19 | 1450 | 0.07% | 0.03% |
| foldhash | 3 | 1386 | 0.06% | 0.03% |
| std generics for read_fonts | 16 | 1288 | 0.06% | 0.03% |
| ab_glyph_rasterizer | 2 | 1145 | 0.05% | 0.03% |
| std generics for skrifa | 12 | 1115 | 0.05% | 0.03% |
| siphasher | 6 | 1108 | 0.05% | 0.03% |
| std generics for zune_jpeg | 8 | 1102 | 0.05% | 0.03% |
| peniko | 11 | 987 | 0.05% | 0.02% |
| std generics for vello_cpu | 12 | 879 | 0.04% | 0.02% |
| font_types | 7 | 722 | 0.03% | 0.02% |
| phf | 3 | 690 | 0.03% | 0.02% |
| alloc_stdlib | 5 | 653 | 0.03% | 0.02% |
| arrayvec | 7 | 633 | 0.03% | 0.02% |
| std generics for brotli_decompressor | 3 | 584 | 0.03% | 0.01% |
| bytemuck | 5 | 435 | 0.02% | 0.01% |
| std generics for hayro_font | 12 | 432 | 0.02% | 0.01% |
| std generics for hayro_cmap | 9 | 409 | 0.02% | 0.01% |
| std generics for kurbo | 11 | 401 | 0.02% | 0.01% |
| std generics for pic_scale | 12 | 359 | 0.02% | 0.01% |
| std generics for smallvec | 8 | 273 | 0.01% | 0.01% |
| phf_shared | 2 | 269 | 0.01% | 0.01% |
| std generics for font_types | 3 | 244 | 0.01% | 0.01% |
| std generics for hashbrown | 2 | 198 | 0.01% | 0.00% |
| std generics for zune_core | 2 | 103 | 0.00% | 0.00% |
| std generics for alloc_stdlib | 4 | 101 | 0.00% | 0.00% |
| std generics for peniko | 2 | 93 | 0.00% | 0.00% |
| std generics for hayro | 2 | 68 | 0.00% | 0.00% |
| std generics for yoke | 1 | 51 | 0.00% | 0.00% |
| std generics for hayro_ccitt | 1 | 35 | 0.00% | 0.00% |
| std generics for memchr | 1 | 30 | 0.00% | 0.00% |
| std generics for color | 1 | 19 | 0.00% | 0.00% |
| (function count field) | | 2 | 0.00% | |
| **sum** | 4607 | **2151294** | | |

### Code bytes by linker input object (which compilation unit emitted the machine code)

| input object | bytes | % of code |
|---|---:|---:|
| folio_oracle_worker (root crate codegen unit) | 2123612 | 98.71% |
| compiler_builtins (rlib object, compiled without LTO) | 27638 | 1.28% |
| (function size fields, count field, bytes outside every chunk) | 44 | 0.00% |

### Largest 40 functions (pre-`wasm-opt` `pdf-worker.named.wasm`)

| bytes | crate | function |
|---:|---|---|
| 53257 | hayro_syntax | `hayro_syntax::object::stream::Stream::decoded_image::h48bd2f30707d3816` |
| 41146 | vello_cpu | `vello_cpu::fine::Fine<S,T>::indexed_fill::h1ecf7bfd25ce7c81` |
| 36179 | hayro_jbig2 | `hayro_jbig2::decode::text::decode_symbol_instance_bitmap::h629fa40f3da39637` |
| 33318 | hayro_jbig2 | `hayro_jbig2::decode::symbol::decode::hbbdb7ec89a9ea8c2` |
| 30536 | skrifa | `skrifa::outline::glyf::hint::engine::dispatch::_<impl skrifa::outline::glyf::hint::engine::Engine>::dispatch_inner::h66b921c2f5a0a839` |
| 26222 | skrifa | `skrifa::scaler::ScalerOutline::draw_dyn::hdecf2d1360ecbc5d` |
| 22842 | fearless_simd | `<fearless_simd::generated::wasm::WasmSimd128 as fearless_simd::generated::simd_trait::Simd>::vectorize::vectorize_inner::h1e61f69fd917c841` |
| 19056 | hayro_jpeg2000 | `hayro_jpeg2000::j2c::bitplane::fast_path::cleanup_pass::hb241c122a0a542b0` |
| 17921 | hayro_jbig2 | `hayro_jbig2::decode::generic::decode_bitmap_arithmetic_coding::h79c3a27e505be276` |
| 17249 | moxcms | `moxcms::conversions::lut_transforms::make_lut_transform::h3124d59f5765bebb` |
| 16781 | hayro_jpeg2000 | `hayro_jpeg2000::Image::decode::h5b19ffb305e07c90` |
| 15822 | hayro_jbig2 | `hayro_jbig2::decode::text::decode_with::hbaee072da0dc7baf` |
| 15640 | hayro_jpeg2000 | `hayro_jpeg2000::j2c::bitplane::decode_inner::hfaff5b5dd1c6b541` |
| 15607 | hayro_jbig2 | `hayro_jbig2::decode::symbol::decode_refinement_bitmap::hf6823ff9baa8396e` |
| 14630 | flate2 | `flate2::zio::read::haae0c4759085f4ee` |
| 14030 | hayro_font | `hayro_font::FontCache::font::ha8a1432de1b9613e` |
| 13934 | hayro_syntax | `hayro_syntax::content::TypedIter::next::hd1a9b6c4efb66268` |
| 13912 | hayro_jbig2 | `hayro_jbig2::decode::generic::decode_bitmap_mmr::h28bb55fd16588bba` |
| 13406 | hayro_interpret | `hayro_interpret::shading::Shading::new::hada36bfea2bd93ca` |
| 13088 | hayro_interpret | `hayro_interpret::interpret::interpret::h2de6cefc16ebb2ba` |
| 13043 | read_fonts | `read_fonts::ps::type1::Type1Font::new_impl::h28379860a63ae82c` |
| 12543 | skrifa | `skrifa::outline::autohint::shape::GsubHandler::process_lookup::h4cdc7000d32fe449` |
| 12463 | hayro_interpret | `hayro_interpret::interpret::interpret::h3e1aba809b779472` |
| 12222 | zune_jpeg | `zune_jpeg::bitstream::BitStream::decode_mcu_ac_refine::haa99e4e23c7c63a3` |
| 12163 | hayro | `hayro::image::_<impl hayro::Renderer>::draw_pdf_image::hea44b98ae017b6d7` |
| 10920 | zune_jpeg | `zune_jpeg::decoder::JpegDecoder<T>::parse_marker_inner::h4bc5ae819ed630d8` |
| 10774 | (runtime / exports / compiler-builtins) | `invoke` |
| 10040 | std (core/alloc/std) | `core::ops::function::FnOnce::call_once::hf44a7983e78a8187` |
| 9984 | moxcms | `moxcms::profile::ColorProfile::new_from_slice::haf5aa987f6a6168e` |
| 9273 | hayro_jpeg2000 | `hayro_jpeg2000::j2c::bitplane::handle_coding_passes::h2f0e4705aa1885e6` |
| 9181 | hayro_jbig2 | `hayro_jbig2::decode::generic_refinement::decode_bitmap::h3b5c3baf323ba734` |
| 8987 | zune_jpeg | `zune_jpeg::mcu::_<impl zune_jpeg::decoder::JpegDecoder<T>>::decode_mcu_ycbcr_baseline::h238419d532d40bf8` |
| 8943 | read_fonts | `read_fonts::ps::charstring::Evaluator::evaluate_operator::h7e3bbe8e94b13316` |
| 8691 | hayro_syntax | `hayro_syntax::filter::png::unfilter::h65797832d7d5364d` |
| 8647 | skrifa | `skrifa::scaler::ScalerFont::configure::h2df9e2d68674425f` |
| 8074 | hayro_syntax | `hayro_syntax::xref::XRef::new::he57ad3dbbe72a27c` |
| 7928 | hayro_jpeg2000 | `hayro_jpeg2000::j2c::parse_raw::h15338fcb5d85a4cd` |
| 7264 | read_fonts | `read_fonts::tables::glyf::outline::load::Pass<S>::load_simple::h54594596663c1932` |
| 7258 | vello_common | `vello_common::clip::ClipContext::push_clip_path::h148eac187b658672` |
| 7241 | read_fonts | `read_fonts::model::font::Font::new::h7c208b68d3715495` |

### 2.3 Pre-`wasm-opt` Data section (`1,190,407` payload bytes, 2 segments, `1,190,388` bytes of segment contents)

| segment | memory address | file offset | bytes |
|---:|---:|---:|---:|
| 0 | 1048576 | 2158743 | 1190288 |
| 1 | 2238864 | 3349039 | 100 |

#### Data bytes by origin (closed: rows sum to the data payload)

| origin | bytes | % of data | % of file |
|---|---:|---:|---:|
| anonymous constants: folio_oracle_worker | 899088 | 75.53% | 21.37% |
| named statics: folio_oracle_worker | 253979 | 21.34% | 6.04% |
| merged string and constant pool (linker) | 35798 | 3.01% | 0.85% |
| segment headers, padding and bytes outside every map chunk | 782 | 0.07% | 0.02% |
| anonymous constants: compiler_builtins | 536 | 0.05% | 0.01% |
| named statics: compiler_builtins | 224 | 0.02% | 0.01% |
| **sum** | **1190407** | | |

#### Largest 40 unidentified constants (pre-`wasm-opt`)

| bytes | file offset | section | first bytes |
|---:|---:|---|---|
| 250740 | 2350675 | folio_oracle_worker .rodata..Lanon.53e36fd82d0eca27fb46f4c5f7 | 160000005b2221f714aba777 |
| 70528 | 2940463 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | a9000000f0091b0015000000 |
| 44352 | 3016911 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | f90800002a060000136d1b00 |
| 35798 | 2158755 | <internal> .rodata | a70000001d696e76616c6964 |
| 29513 | 2822583 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 15cbbd0b0100040200010101 |
| 21227 | 2780623 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 83ad060b0100040200010101 |
| 20733 | 2801850 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 1b83850b0100040200010101 |
| 19469 | 2741759 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | fb56050b0100040200010101 |
| 19395 | 2761228 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | f706030b0100040200010101 |
| 19151 | 2722608 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 053b060b0100040200010101 |
| 18746 | 2703862 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | e9f78f0b0100040200010101 |
| 18055 | 2685807 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | f733c30b0100040200010101 |
| 17597 | 2668210 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | f722060b0100040200010101 |
| 16729 | 2852096 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 0589070b0100040200010101 |
| 16418 | 2651792 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | f71f050b0100040200010101 |
| 16344 | 2619109 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 0b33060e0100040200010101 |
| 16339 | 2635453 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 425a7f0b0100040200010101 |
| 15025 | 2604084 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 6772616d0100040200010101 |
| 8464 | 3108131 | folio_oracle_worker .rodata..Lanon.5a245321a3282257227f059365 | 210000000000211041444245 |
| 7056 | 2875123 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e20000000002000000 |
| 5920 | 3010991 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 03000000000000007e000000 |
| 5632 | 2318659 | folio_oracle_worker .rodata..Lanon.d38346330fe5af286c8d325e2a | 190000000000020000000000 |
| 5196 | 3307531 | folio_oracle_worker .rodata..Lanon.b8441074bd0d859ead5d832839 | da010000200000005d000000 |
| 4096 | 3329263 | folio_oracle_worker .rodata..Lanon.f87c73afe832ffac93089e0a45 | 72726f7200000000463b6765 |
| 3780 | 3090515 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e2970f210006000000 |
| 3780 | 3086707 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e2970f210006000000 |
| 3780 | 3080099 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e2970f210006000000 |
| 3780 | 3076291 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e2970f210006000000 |
| 3780 | 3072483 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e2970f210006000000 |
| 3780 | 3068675 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e2970f210006000000 |
| 3780 | 3064867 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | a6000000970f210006000000 |
| 3128 | 3279139 | folio_oracle_worker .rodata..Lanon.abe5cefb1f7e6c4e379e772d19 | 6c640000790c210007000000 |
| 2616 | 3099443 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 0200000040000000800d2100 |
| 2496 | 3105275 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 2200000044000000850d2100 |
| 2496 | 3102419 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 03000000b00d21000c000000 |
| 2424 | 3084235 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 6c000000a2e21a0004000000 |
| 2424 | 2872671 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 04000000bd00000048e21a00 |
| 2280 | 3094675 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | a9000000890f1b0003000000 |
| 2268 | 3062067 | folio_oracle_worker .rodata..Lanon.8aae1548199460777345d5993a | 000000002b000000180d2100 |
| 2184 | 3305327 | folio_oracle_worker .rodata..Lanon.b8441074bd0d859ead5d832839 | 670000004050210005000000 |
