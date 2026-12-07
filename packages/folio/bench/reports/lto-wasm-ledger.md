# Folio W0 Fat-LTO Wasm Size Ledger (`monoid@428e35b8d211`)

## Artifact Bytes & Checksums

| Artifact | Raw Bytes | GNU `gzip -9` | `brotli -11` | SHA-256 | Notes |
|---|---:|---:|---:|---|---|
| CI `pdf-worker.wasm` (`pdf-wasm-wasm32-f180a8c53d01190fef3ef59e`) | 3,101,793 | 1,489,246 | 1,243,890 | `2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80` | Stripped (`wasm-opt -Oz`), Rust `1.95.0` |
| Local `pdf-worker.wasm` (local Linux build host, `binaryen v125`) | 3,103,342 | - | - | - | 0 pixel diffs vs CI across 201 golden lines |
| Local `pdf-worker.opt-named.wasm` (`wasm-opt -Oz -g`) | 3,500,807 | - | - | - | Preserves `name` section (`Code` 1,916,695 vs 1,916,951 B) |
| Local `pdf-worker.cargo.wasm` (pre-`wasm-opt`) | 3,781,045 | - | - | - | Identical `code`/`data` payloads to `pdf-worker.named.wasm` |
| Local `pdf-worker.named.wasm` (unstripped debug + names) | 4,207,993 | - | - | - | Closed section + crate ledger below (`wasm_ledger.py`) |

---

# pdf-worker.named.wasm: 4207993 bytes

## 1. Sections (closed: rows sum to the file size)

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

Compared with pdf-worker.cargo.wasm (3781045 bytes):
- type: identical (1129 vs 1129 bytes)
- function: identical (4621 vs 4621 bytes)
- table: identical (7 vs 7 bytes)
- memory: identical (3 vs 3 bytes)
- global: identical (25 vs 25 bytes)
- export: identical (83 vs 83 bytes)
- elem: identical (1536 vs 1536 bytes)
- code: identical (2151294 vs 2151294 bytes)
- data: identical (1190407 vs 1190407 bytes)
- sections present in only one of the two: ['custom:.debug_abbrev', 'custom:.debug_info', 'custom:.debug_line', 'custom:.debug_ranges', 'custom:.debug_str']

## 2. Code section by crate (2151294 payload bytes, 4607 functions, 4607 names in the name section)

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
| stillfail_pdf_wasm (root crate codegen unit) | 2123612 | 98.71% |
| compiler_builtins (rlib object, compiled without LTO) | 27638 | 1.28% |
| (function size fields, count field, bytes outside every chunk) | 44 | 0.00% |

### Largest 40 functions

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

## 3. Data section (1190407 payload bytes, 2 segments, 1190388 bytes of segment contents)

| segment | memory address | file offset | bytes |
|---:|---:|---:|---:|
| 0 | 1048576 | 2158743 | 1190288 |
| 1 | 2238864 | 3349039 | 100 |

### Data bytes by origin (closed: rows sum to the data payload)

| origin | bytes | % of data | % of file |
|---|---:|---:|---:|
| anonymous constants: stillfail_pdf_wasm | 899088 | 75.53% | 21.37% |
| named statics: stillfail_pdf_wasm | 253979 | 21.34% | 6.04% |
| merged string and constant pool (linker) | 35798 | 3.01% | 0.85% |
| segment headers, padding and bytes outside every map chunk | 782 | 0.07% | 0.02% |
| anonymous constants: compiler_builtins | 536 | 0.05% | 0.01% |
| named statics: compiler_builtins | 224 | 0.02% | 0.01% |
| **sum** | **1190407** | | |

### Largest 40 unidentified constants

| bytes | file offset | section | first bytes |
|---:|---:|---|---|
| 250740 | 2350675 | stillfail_pdf_wasm .rodata..Lanon.53e36fd82d0eca27fb46f4c5f7 | 160000005b2221f714aba777 |
| 70528 | 2940463 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | a9000000f0091b0015000000 |
| 44352 | 3016911 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | f90800002a060000136d1b00 |
| 35798 | 2158755 | <internal> .rodata | a70000001d696e76616c6964 |
| 29513 | 2822583 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 15cbbd0b0100040200010101 |
| 21227 | 2780623 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 83ad060b0100040200010101 |
| 20733 | 2801850 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 1b83850b0100040200010101 |
| 19469 | 2741759 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | fb56050b0100040200010101 |
| 19395 | 2761228 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | f706030b0100040200010101 |
| 19151 | 2722608 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 053b060b0100040200010101 |
| 18746 | 2703862 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | e9f78f0b0100040200010101 |
| 18055 | 2685807 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | f733c30b0100040200010101 |
| 17597 | 2668210 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | f722060b0100040200010101 |
| 16729 | 2852096 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 0589070b0100040200010101 |
| 16418 | 2651792 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | f71f050b0100040200010101 |
| 16344 | 2619109 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 0b33060e0100040200010101 |
| 16339 | 2635453 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 425a7f0b0100040200010101 |
| 15025 | 2604084 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 6772616d0100040200010101 |
| 8464 | 3108131 | stillfail_pdf_wasm .rodata..Lanon.5a245321a3282257227f059365 | 210000000000211041444245 |
| 7056 | 2875123 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e20000000002000000 |
| 5920 | 3010991 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 03000000000000007e000000 |
| 5632 | 2318659 | stillfail_pdf_wasm .rodata..Lanon.d38346330fe5af286c8d325e2a | 190000000000020000000000 |
| 5196 | 3307531 | stillfail_pdf_wasm .rodata..Lanon.b8441074bd0d859ead5d832839 | da010000200000005d000000 |
| 4096 | 3329263 | stillfail_pdf_wasm .rodata..Lanon.f87c73afe832ffac93089e0a45 | 72726f7200000000463b6765 |
| 3780 | 3090515 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e2970f210006000000 |
| 3780 | 3086707 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e2970f210006000000 |
| 3780 | 3080099 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e2970f210006000000 |
| 3780 | 3076291 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e2970f210006000000 |
| 3780 | 3072483 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e2970f210006000000 |
| 3780 | 3068675 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 9ede07e2970f210006000000 |
| 3780 | 3064867 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | a6000000970f210006000000 |
| 3128 | 3279139 | stillfail_pdf_wasm .rodata..Lanon.abe5cefb1f7e6c4e379e772d19 | 6c640000790c210007000000 |
| 2616 | 3099443 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 0200000040000000800d2100 |
| 2496 | 3105275 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 2200000044000000850d2100 |
| 2496 | 3102419 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 03000000b00d21000c000000 |
| 2424 | 3084235 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 6c000000a2e21a0004000000 |
| 2424 | 2872671 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 04000000bd00000048e21a00 |
| 2280 | 3094675 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | a9000000890f1b0003000000 |
| 2268 | 3062067 | stillfail_pdf_wasm .rodata..Lanon.8aae1548199460777345d5993a | 000000002b000000180d2100 |
| 2184 | 3305327 | stillfail_pdf_wasm .rodata..Lanon.b8441074bd0d859ead5d832839 | 670000004050210005000000 |
