> Note: Stripped `ci-pdf-worker.wasm` (`2a1daba9...`, `3,101,793 B`, `Code` `1,916,695 B`) omits the wasm `name` custom section, causing V8 `--cpu-prof` to emit opaque `wasm-function[N]` symbols. To obtain demangled crate/stage/function attributions on `-Oz` codegen, profiling below was executed against the local `wasm-opt -Oz -g` named sibling (`pdf-worker.opt-named.wasm`, `3,500,807 B`, `Code` `1,916,695 B`, matching CI's `4,084` functions and `1,916,695 B` `Code` payload; local stripped `pdf-worker.wasm` is `3,103,342 B` / `Code` `1,916,951 B`) on Linux x86_64 (AMD Ryzen 7 PRO 8845HS, Node `v24.22.1`).

# Named V8 CPU Profile (pdf-worker.opt-named.wasm, wasm-opt -Oz -g, --px 1024, interval=200us)

## Aggregate (all 12 representative bucket runs)

## cjk-vertical.cpuprofile (147703 us self time; host code excluded: 63098, 29.9 % of the run)

| stage | cost | % |
|---|---:|---:|
| vello: tile / strip generation | 34553 | 23.39 |
| std (containers, fmt, sort, hashing) | 24204 | 16.39 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 21545 | 14.59 |
| parse / xref / objects | 15747 | 10.66 |
| vello: fine (compositing kernels) | 10728 | 7.26 |
| allocation / memcpy / memset | 5419 | 3.67 |
| vello: clip | 5407 | 3.66 |
| content interpretation | 4322 | 2.93 |
| stream filters (flate, lzw, predictors) | 4246 | 2.87 |
| SIMD wrappers (fearless_simd) | 4207 | 2.85 |
| vello: coarse | 3274 | 2.22 |
| vello: flatten | 3272 | 2.22 |
| font / glyph outline | 3228 | 2.19 |
| vello: other (render, layers, pixmap, encode) | 2186 | 1.48 |
| color / ICC | 1119 | 0.76 |
| image pipeline (interpret) | 1076 | 0.73 |
| other: siphasher | 1066 | 0.72 |
| flatten / stroke / geometry (kurbo) | 1061 | 0.72 |
| content stream tokenizing | 1043 | 0.71 |

| crate | cost | % |
|---|---:|---:|
| vello_common | 44348 | 30.03 |
| vello_cpu | 36617 | 24.79 |
| std (core/alloc/std) | 23040 | 15.60 |
| hayro_syntax | 16790 | 11.37 |
| hayro_interpret | 6517 | 4.41 |
| (runtime / exports / compiler-builtins) | 5419 | 3.67 |
| fearless_simd | 4207 | 2.85 |
| zlib_rs | 3216 | 2.18 |
| hashbrown | 1164 | 0.79 |
| read_fonts | 1137 | 0.77 |
| siphasher | 1066 | 0.72 |
| kurbo | 1061 | 0.72 |
| hayro_font | 1046 | 0.71 |
| hayro_postscript | 1045 | 0.71 |
| flate2 | 1030 | 0.70 |

| top 25 functions | crate | % |
|---|---|---:|
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 14.59 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 14.00 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip` | vello_common | 8.57 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 5.48 |
| `core::slice::sort::unstable::quicksort::quicksort` | std (core/alloc/std) | 5.26 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 5.19 |
| `vello_common::clip::intersect` | vello_common | 3.66 |
| `vello_cpu::fine::Fine<S,T>::paint_fill` | vello_cpu | 3.65 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 2.89 |
| `<fearless_simd::generated::wasm::WasmSimd128 as fearless_simd::generated::simd_trait::Simd>::vectorize::vector` | fearless_simd | 2.85 |
| `vello_common::flatten::fill` | vello_common | 2.22 |
| `zlib_rs::inflate::inflate_fast_help` | zlib_rs | 2.18 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 2.17 |
| `hayro_interpret::interpret::interpret` | hayro_interpret | 1.51 |
| `invoke` | (runtime / exports / compiler-builtins) | 1.46 |
| `vello_cpu::fine::Fine<S,T>::run_cmd::_{{closure}}` | vello_cpu | 1.44 |
| `<hayro_syntax::object::name::Name as core::cmp::PartialEq>::eq` | hayro_syntax | 0.83 |
| `vello_common::strip_generator::StripGenerator::generate_filled_rect_fast` | vello_common | 0.83 |
| `hashbrown::raw::RawTable<T,A>::reserve_rehash::_{{closure}}` | hashbrown | 0.79 |
| `core::slice::_<impl [T]>::partition_point` | std (core/alloc/std) | 0.78 |
| `read_fonts::model::font::SharedFont::metrics` | read_fonts | 0.77 |
| `vello_cpu::coarse::depth::DepthBuffer::range` | vello_cpu | 0.76 |
| `hayro_interpret::color::AlphaColor::from_rgba8` | hayro_interpret | 0.76 |
| `vello_common::pixmap::Pixmap::new` | vello_common | 0.76 |
| `alloc::raw_vec::RawVec<T,A>::grow_one` | std (core/alloc/std) | 0.75 |

## gradient.cpuprofile (429799 us self time; host code excluded: 43932, 9.3 % of the run)

| stage | cost | % |
|---|---:|---:|
| parse / xref / objects | 210570 | 48.99 |
| color / ICC | 54227 | 12.62 |
| std (containers, fmt, sort, hashing) | 31687 | 7.37 |
| allocation / memcpy / memset | 31158 | 7.25 |
| shading / pattern / function evaluation | 28833 | 6.71 |
| vello: fine (compositing kernels) | 23184 | 5.39 |
| font / glyph outline | 15881 | 3.69 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 9515 | 2.21 |
| content interpretation | 5369 | 1.25 |
| vello: other (render, layers, pixmap, encode) | 4282 | 1.00 |
| flatten / stroke / geometry (kurbo) | 3337 | 0.78 |
| SIMD wrappers (fearless_simd) | 3254 | 0.76 |
| vello: coarse | 3236 | 0.75 |
| other: ab_glyph_rasterizer | 3184 | 0.74 |
| content stream tokenizing | 1061 | 0.25 |
| vello: clip | 1021 | 0.24 |

| crate | cost | % |
|---|---:|---:|
| hayro_syntax | 211631 | 49.24 |
| hayro_interpret | 49163 | 11.44 |
| vello_cpu | 39178 | 9.12 |
| (runtime / exports / compiler-builtins) | 31158 | 7.25 |
| pxfm | 30749 | 7.15 |
| std (core/alloc/std) | 29582 | 6.88 |
| hayro | 8474 | 1.97 |
| moxcms | 7469 | 1.74 |
| kurbo | 3337 | 0.78 |
| fearless_simd | 3254 | 0.76 |
| read_fonts | 3231 | 0.75 |
| ab_glyph_rasterizer | 3184 | 0.74 |
| hashbrown | 2105 | 0.49 |
| skrifa | 2105 | 0.49 |
| hayro_cmap | 2071 | 0.48 |
| vello_common | 2060 | 0.48 |
| color | 1048 | 0.24 |

| top 25 functions | crate | % |
|---|---|---:|
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::skip_with_depth` | hayro_syntax | 11.85 |
| `<hayro_syntax::object::number::Number as hayro_syntax::reader::Readable>::read` | hayro_syntax | 11.60 |
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::read` | hayro_syntax | 8.58 |
| `pxfm::double_double::DoubleDouble::dd_f64_mul_add` | pxfm | 4.92 |
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::skip` | hayro_syntax | 3.70 |
| `hayro_interpret::function::Function::eval` | hayro_interpret | 2.99 |
| `<vello_cpu::fine::lowp::gradient::GradientPainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 2.47 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 2.21 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 1.98 |
| `pxfm::pow::f_pow` | pxfm | 1.97 |
| `hayro_syntax::object::dict::read_inner` | hayro_syntax | 1.95 |
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::skip_white_spaces` | hayro_syntax | 1.71 |
| `<hayro_syntax::object::ref::MaybeRef<T> as hayro_syntax::reader::Readable>::read` | hayro_syntax | 1.48 |
| `hayro_interpret::color::ColorSpace::encode_values` | hayro_interpret | 1.28 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE4freeCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 1.22 |
| `_ZN85_$LT$hayro_syntax..byte_reader..Reader$u20$as$u20$hayro_syntax..reader..ReaderExt$GT$30skip_white_spaces_` | (runtime / exports / compiler-builtins) | 1.22 |
| `hayro::glyph::_<impl hayro::Renderer>::fill_outline_run` | hayro | 1.22 |
| `wasm-function[4015]` | (runtime / exports / compiler-builtins) | 1.00 |
| `hayro_syntax::object::dict::Dict::get` | hayro_syntax | 0.99 |
| `<moxcms::conversions::rgbxyz_fixed::TransformMatrixShaperQ2_13Optimized<T,_,_,_,_> as moxcms::transform::Trans` | moxcms | 0.99 |
| `hayro_interpret::function::Function::new` | hayro_interpret | 0.99 |
| `alloc::raw_vec::RawVecInner<A>::deallocate` | std (core/alloc/std) | 0.98 |
| `<hayro_syntax::object::name::Name as hayro_syntax::reader::Readable>::read` | hayro_syntax | 0.98 |
| `std::collections::hash::map::HashMap<K,V,S,A>::get` | std (core/alloc/std) | 0.97 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::gradient_painter` | vello_cpu | 0.96 |

## image-ccitt.cpuprofile (336858 us self time; host code excluded: 66802, 16.5 % of the run)

| stage | cost | % |
|---|---:|---:|
| image scaling (pic-scale) | 114602 | 34.02 |
| image scaling and conversion (hayro) | 56181 | 16.68 |
| parse / xref / objects | 33992 | 10.09 |
| vello: fine (compositing kernels) | 33315 | 9.89 |
| image pipeline (interpret) | 27922 | 8.29 |
| std (containers, fmt, sort, hashing) | 23667 | 7.03 |
| image decode: CCITT | 21339 | 6.33 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 17039 | 5.06 |
| vello: tile / strip generation | 3504 | 1.04 |
| vello: coarse | 3143 | 0.93 |
| vello: other (render, layers, pixmap, encode) | 1105 | 0.33 |
| flatten / stroke / geometry (kurbo) | 1049 | 0.31 |

| crate | cost | % |
|---|---:|---:|
| pic_scale | 114602 | 34.02 |
| hayro | 56181 | 16.68 |
| vello_cpu | 55659 | 16.52 |
| hayro_syntax | 53247 | 15.81 |
| hayro_interpret | 27922 | 8.29 |
| std (core/alloc/std) | 23667 | 7.03 |
| vello_common | 2447 | 0.73 |
| hayro_ccitt | 2084 | 0.62 |
| kurbo | 1049 | 0.31 |

| top 25 functions | crate | % |
|---|---|---:|
| `pic_scale::handler_provider::handle_fixed_rows_4_u8` | pic_scale | 19.50 |
| `hayro::image::_<impl hayro::Renderer>::draw_image` | hayro | 14.17 |
| `pic_scale::wasm32::vertical_u8::wasm_vertical_neon_row` | pic_scale | 12.38 |
| `hayro_interpret::x_object::decode::mask::decode_mask` | hayro_interpret | 8.29 |
| `hayro_syntax::object::stream::Stream::decoded_image` | hayro_syntax | 6.91 |
| `<hayro_syntax::filter::ccitt::decode::Luma8Decoder as hayro_ccitt::Decoder>::push_row` | hayro_syntax | 5.72 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 5.06 |
| `<vello_cpu::fine::common::image::PlainNNImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 4.43 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 3.14 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 2.56 |
| `hayro::image::premultiply_rgba` | hayro | 2.51 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 2.00 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 1.91 |
| `alloc::vec::from_elem` | std (core/alloc/std) | 1.65 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 1.58 |
| `pic_scale::filter_weights::FilterWeights<f32>::numerical_approximation::_{{closure}}` | pic_scale | 1.20 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 0.73 |
| `pic_scale::math::weights::generate_weights` | pic_scale | 0.64 |
| `hayro_ccitt::codes::_<impl hayro_ccitt::bit_reader::BitReader>::zero_run` | hayro_ccitt | 0.62 |
| `vello_cpu::render::RenderContext::new_with` | vello_cpu | 0.33 |
| `vello_cpu::fine::Fine<S,T>::run_cmd::_{{closure}}` | vello_cpu | 0.33 |
| `alloc::vec::Vec<T,A>::reserve` | std (core/alloc/std) | 0.32 |
| `alloc::vec::Vec<T,A>::push` | std (core/alloc/std) | 0.32 |
| `alloc::raw_vec::RawVecInner<A>::try_allocate_in` | std (core/alloc/std) | 0.32 |
| `<vello_cpu::span::TileAlignedSpan as core::convert::TryFrom<vello_cpu::span::Span>>::try_from` | vello_cpu | 0.31 |

## image-dct.cpuprofile (528426 us self time; host code excluded: 68386, 11.5 % of the run)

| stage | cost | % |
|---|---:|---:|
| color / ICC | 149866 | 28.36 |
| stream filters (flate, lzw, predictors) | 140424 | 26.57 |
| parse / xref / objects | 90278 | 17.08 |
| std (containers, fmt, sort, hashing) | 70362 | 13.32 |
| vello: fine (compositing kernels) | 28984 | 5.48 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 19982 | 3.78 |
| allocation / memcpy / memset | 16820 | 3.18 |
| image decode: DCT | 5323 | 1.01 |
| image pipeline (interpret) | 2158 | 0.41 |
| vello: coarse | 2109 | 0.40 |
| content interpretation | 1072 | 0.20 |
| image scaling and conversion (hayro) | 1048 | 0.20 |

| crate | cost | % |
|---|---:|---:|
| hayro_syntax | 230702 | 43.66 |
| moxcms | 122632 | 23.21 |
| std (core/alloc/std) | 70362 | 13.32 |
| vello_cpu | 51075 | 9.67 |
| pxfm | 27234 | 5.15 |
| (runtime / exports / compiler-builtins) | 16820 | 3.18 |
| zune_jpeg | 4272 | 0.81 |
| hayro_interpret | 3230 | 0.61 |
| zune_core | 1051 | 0.20 |
| hayro | 1048 | 0.20 |

| top 25 functions | crate | % |
|---|---|---:|
| `hayro_syntax::filter::ascii_hex::decode_into::_{{closure}}` | hayro_syntax | 26.57 |
| `hayro_syntax::object::stream::Stream::decoded_image` | hayro_syntax | 15.07 |
| `moxcms::nd_array::Hypercube::quadlinear_vec3` | moxcms | 9.96 |
| `alloc::vec::Vec<T,A>::push` | std (core/alloc/std) | 7.91 |
| `<moxcms::conversions::lut4::Lut4x3 as moxcms::transform::Stage>::transform` | moxcms | 4.77 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 3.78 |
| `<vello_cpu::fine::common::image::PlainNNImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 3.10 |
| `moxcms::conversions::prelude_lut_xyz_rgb::prepare_inverse_lut_rgb_xyz` | moxcms | 2.87 |
| `pxfm::pow::f_pow` | pxfm | 2.79 |
| `wasm-function[4010]` | (runtime / exports / compiler-builtins) | 2.39 |
| `pxfm::double_double::DoubleDouble::dd_f64_mul_add` | pxfm | 2.17 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 1.99 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 1.81 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 1.61 |
| `moxcms::reader::_<impl moxcms::profile::ColorProfile>::read_lut_table_f32` | moxcms | 1.42 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 1.25 |
| `<moxcms::conversions::transform_lut4_to_3::TransformLut4To3<T,U,_,_,_,_,_> as moxcms::transform::TransformExec` | moxcms | 1.19 |
| `<moxcms::conversions::xyz_lab::StageLabToXyz as moxcms::transform::InPlaceStage>::transform` | moxcms | 1.19 |
| `alloc::vec::Vec<T,A>::resize` | std (core/alloc/std) | 1.15 |
| `moxcms::conversions::lut4::create_lut4_norm_samples` | moxcms | 0.81 |
| `fmaxf` | (runtime / exports / compiler-builtins) | 0.40 |
| `moxcms::gamma::_<impl moxcms::cicp::TransferCharacteristics>::make_gamma_table` | moxcms | 0.40 |
| `moxcms::transform::_<impl moxcms::profile::ColorProfile>::create_transform_8bit` | moxcms | 0.40 |
| `fminf` | (runtime / exports / compiler-builtins) | 0.39 |
| `zune_jpeg::idct::scalar::idct4x4` | zune_jpeg | 0.22 |

## image-jbig2.cpuprofile (340202 us self time; host code excluded: 47224, 12.2 % of the run)

| stage | cost | % |
|---|---:|---:|
| image scaling (pic-scale) | 76631 | 22.53 |
| image decode: JBIG2 | 73427 | 21.58 |
| parse / xref / objects | 71502 | 21.02 |
| std (containers, fmt, sort, hashing) | 43786 | 12.87 |
| vello: fine (compositing kernels) | 24691 | 7.26 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 11628 | 3.42 |
| image scaling and conversion (hayro) | 9625 | 2.83 |
| allocation / memcpy / memset | 7529 | 2.21 |
| image pipeline (interpret) | 4255 | 1.25 |
| content interpretation | 4241 | 1.25 |
| stream filters (flate, lzw, predictors) | 3244 | 0.95 |
| font / glyph outline | 3175 | 0.93 |
| vello: tile / strip generation | 2130 | 0.63 |
| vello: coarse | 1114 | 0.33 |
| other: siphasher | 1109 | 0.33 |
| vello: other (render, layers, pixmap, encode) | 1073 | 0.32 |
| color / ICC | 1042 | 0.31 |

| crate | cost | % |
|---|---:|---:|
| pic_scale | 76631 | 22.53 |
| hayro_syntax | 74746 | 21.97 |
| hayro_jbig2 | 73427 | 21.58 |
| std (core/alloc/std) | 43786 | 12.87 |
| vello_cpu | 38506 | 11.32 |
| hayro | 9625 | 2.83 |
| hayro_interpret | 9538 | 2.80 |
| (runtime / exports / compiler-builtins) | 7529 | 2.21 |
| vello_common | 2130 | 0.63 |
| hayro_font | 2104 | 0.62 |
| siphasher | 1109 | 0.33 |
| read_fonts | 1071 | 0.31 |

| top 25 functions | crate | % |
|---|---|---:|
| `hayro_syntax::object::stream::Stream::decoded_image` | hayro_syntax | 18.14 |
| `pic_scale::handler_provider::handle_fixed_rows_4_u8` | pic_scale | 13.44 |
| `hayro_jbig2::decode::generic::decode_bitmap_mmr` | hayro_jbig2 | 11.26 |
| `pic_scale::wasm32::vertical_u8::wasm_vertical_neon_row` | pic_scale | 7.83 |
| `core::iter::adapters::flatten::and_then_or_clear` | std (core/alloc/std) | 5.94 |
| `<vello_cpu::fine::common::image::PlainNNImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 3.43 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 3.42 |
| `hayro_jbig2::bitmap::Bitmap::combine` | hayro_jbig2 | 2.83 |
| `hayro_jbig2::decode_dictionary_segment` | hayro_jbig2 | 2.78 |
| `hayro::image::_<impl hayro::Renderer>::draw_image` | hayro | 2.52 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 2.26 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 2.21 |
| `<hayro_jbig2::decode::generic::decode_bitmap_mmr::BitmapDecoder as hayro_ccitt::Decoder>::push_row` | hayro_jbig2 | 2.18 |
| `alloc::vec::from_elem` | std (core/alloc/std) | 1.57 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 1.57 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 1.28 |
| `hayro_interpret::x_object::decode::decode_context` | hayro_interpret | 1.25 |
| `hayro_syntax::filter::ascii_hex::decode_into::_{{closure}}` | hayro_syntax | 0.95 |
| `hayro_jbig2::bitmap::Bitmap::new_with` | hayro_jbig2 | 0.95 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 0.65 |
| `alloc::vec::Vec<T,A>::push` | std (core/alloc/std) | 0.63 |
| `hayro_interpret::interpret::text::append_text_string` | hayro_interpret | 0.63 |
| `pic_scale::filter_weights::FilterWeights<f32>::numerical_approximation` | pic_scale | 0.63 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 0.63 |
| `alloc::vec::Vec<T,A>::resize` | std (core/alloc/std) | 0.62 |

## image-jpx.cpuprofile (661055 us self time; host code excluded: 59333, 8.2 % of the run)

| stage | cost | % |
|---|---:|---:|
| parse / xref / objects | 458563 | 69.37 |
| std (containers, fmt, sort, hashing) | 85164 | 12.88 |
| image decode: JPX | 25495 | 3.86 |
| vello: fine (compositing kernels) | 25313 | 3.83 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 23370 | 3.54 |
| stream filters (flate, lzw, predictors) | 14805 | 2.24 |
| image pipeline (interpret) | 12742 | 1.93 |
| allocation / memcpy / memset | 10731 | 1.62 |
| image scaling and conversion (hayro) | 2116 | 0.32 |
| vello: other (render, layers, pixmap, encode) | 2111 | 0.32 |
| content interpretation | 645 | 0.10 |

| crate | cost | % |
|---|---:|---:|
| hayro_syntax | 473368 | 71.61 |
| std (core/alloc/std) | 85164 | 12.88 |
| vello_cpu | 50794 | 7.68 |
| hayro_jpeg2000 | 25495 | 3.86 |
| hayro_interpret | 13387 | 2.03 |
| (runtime / exports / compiler-builtins) | 10731 | 1.62 |
| hayro | 2116 | 0.32 |

| top 25 functions | crate | % |
|---|---|---:|
| `hayro_syntax::object::stream::Stream::decoded_image` | hayro_syntax | 67.05 |
| `<alloc::vec::Vec<T,A> as core::ops::index::Index<I>>::index` | std (core/alloc/std) | 7.72 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 3.54 |
| `hayro_jpeg2000::j2c::idwt::filter_2d` | hayro_jpeg2000 | 2.74 |
| `hayro_syntax::filter::ascii_hex::decode_into::_{{closure}}` | hayro_syntax | 2.24 |
| `<vello_cpu::fine::common::image::PlainNNImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 2.07 |
| `hayro_interpret::x_object::decode::decode_context` | hayro_interpret | 1.93 |
| `<core::ops::range::RangeTo<usize> as core::slice::index::SliceIndex<[T]>>::index_mut` | std (core/alloc/std) | 1.45 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 1.35 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 1.28 |
| `alloc::vec::Vec<T,A>::push` | std (core/alloc/std) | 1.13 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 0.81 |
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::skip_with_depth` | hayro_syntax | 0.81 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 0.81 |
| `wasm-function[4003]` | (runtime / exports / compiler-builtins) | 0.64 |
| `hayro_jpeg2000::math::inner::to_u8::_{{closure}}` | hayro_jpeg2000 | 0.64 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE6mallocCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 0.33 |
| `_RNvCsfLfy6EI15iL_7___rustc19___rust_alloc_zeroed` | (runtime / exports / compiler-builtins) | 0.33 |
| `hayro_jpeg2000::j2c::idwt::VerticalFilter::lift_rows::_{{closure}}` | hayro_jpeg2000 | 0.32 |
| `hayro::image::_<impl hayro::Renderer>::draw_image` | hayro | 0.32 |
| `<core::iter::adapters::flatten::FlatMap<I,U,F> as core::iter::traits::iterator::Iterator>::next` | std (core/alloc/std) | 0.16 |
| `core::ptr::drop_in_place<hayro_jpeg2000::j2c::decode::DecoderContext>` | std (core/alloc/std) | 0.16 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 0.16 |
| `_RNvCsfLfy6EI15iL_7___rustc14___rust_realloc` | (runtime / exports / compiler-builtins) | 0.16 |
| `<vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher as vello_cpu::dispatch::Dispatcher>::pop_layer` | vello_cpu | 0.16 |

## long-doc.cpuprofile (1110095 us self time; host code excluded: 44540, 3.9 % of the run)

| stage | cost | % |
|---|---:|---:|
| image decode: DCT | 432899 | 39.00 |
| color / ICC | 303534 | 27.34 |
| image scaling (pic-scale) | 161021 | 14.51 |
| std (containers, fmt, sort, hashing) | 55541 | 5.00 |
| allocation / memcpy / memset | 34805 | 3.14 |
| image scaling and conversion (hayro) | 30489 | 2.75 |
| vello: fine (compositing kernels) | 27857 | 2.51 |
| parse / xref / objects | 26995 | 2.43 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 19608 | 1.77 |
| stream filters (flate, lzw, predictors) | 14197 | 1.28 |
| vello: tile / strip generation | 2093 | 0.19 |
| vello: coarse | 1056 | 0.10 |

| crate | cost | % |
|---|---:|---:|
| zune_jpeg | 409377 | 36.88 |
| moxcms | 293013 | 26.40 |
| pic_scale | 161021 | 14.51 |
| std (core/alloc/std) | 55541 | 5.00 |
| vello_cpu | 48521 | 4.37 |
| (runtime / exports / compiler-builtins) | 34805 | 3.14 |
| hayro | 30489 | 2.75 |
| hayro_syntax | 26995 | 2.43 |
| zune_core | 23522 | 2.12 |
| zlib_rs | 10875 | 0.98 |
| pxfm | 10521 | 0.95 |
| flate2 | 3322 | 0.30 |
| vello_common | 2093 | 0.19 |

| top 25 functions | crate | % |
|---|---|---:|
| `<moxcms::conversions::rgbxyz::TransformMatrixShaperOptScalar<T,_,_,_> as moxcms::transform::InPlaceTransformEx` | moxcms | 26.20 |
| `zune_jpeg::color_convert::scalar::ycbcr_to_rgb_inner_16_scalar` | zune_jpeg | 19.79 |
| `pic_scale::wasm32::vertical_u8::wasm_vertical_neon_row` | pic_scale | 5.78 |
| `pic_scale::wasm32::rgb_u8::convolve_horizontal_rgb_wasm_rows_4` | pic_scale | 5.26 |
| `zune_jpeg::upsampler::scalar::upsample_horizontal` | zune_jpeg | 4.88 |
| `zune_jpeg::idct::scalar::idct_int` | zune_jpeg | 3.94 |
| `<core::iter::adapters::flatten::FlattenCompat<I,U> as core::iter::traits::iterator::Iterator>::fold::flatten::` | std (core/alloc/std) | 3.36 |
| `zune_jpeg::bitstream::BitStream::decode_mcu_block` | zune_jpeg | 3.20 |
| `pic_scale::handler_provider::handle_fixed_rows_4_u8` | pic_scale | 2.89 |
| `hayro::image::downscale_with_alpha` | hayro | 2.75 |
| `zune_jpeg::upsampler::scalar::upsample_vertical` | zune_jpeg | 2.53 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 1.67 |
| `zune_core::bytestream::reader::std_readers::_<impl std::io::Read for zune_core::bytestream::reader::no_std_rea` | zune_core | 1.55 |
| `hayro_syntax::object::stream::Stream::decoded_image` | hayro_syntax | 1.27 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 1.26 |
| `zune_jpeg::worker::color_convert_ycbcr` | zune_jpeg | 1.16 |
| `zune_jpeg::idct::scalar::idct_int_1x1` | zune_jpeg | 1.10 |
| `fmaxf` | (runtime / exports / compiler-builtins) | 0.77 |
| `<vello_cpu::fine::common::image::PlainNNImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 0.76 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 0.68 |
| `zlib_rs::inflate::inflate_fast_help` | zlib_rs | 0.68 |
| `pic_scale::math::weights::generate_weights` | pic_scale | 0.57 |
| `zune_core::bytestream::reader::std_readers::_<impl std::io::BufRead for zune_core::bytestream::reader::no_std_` | zune_core | 0.57 |
| `_RNvMs3_NtNtCsgXGp5Oqx2Ny_4core2io12borrowed_bufNtB5_14BorrowedCursor11ensure_init` | (runtime / exports / compiler-builtins) | 0.49 |
| `_ZN85_$LT$hayro_syntax..byte_reader..Reader$u20$as$u20$hayro_syntax..reader..ReaderExt$GT$30skip_white_spaces_` | (runtime / exports / compiler-builtins) | 0.40 |

## text-type1.cpuprofile (245190 us self time; host code excluded: 104586, 29.9 % of the run)

| stage | cost | % |
|---|---:|---:|
| vello: rasterize dispatch (fine and pack kernels inlined) | 46972 | 19.16 |
| font / glyph outline | 35892 | 14.64 |
| std (containers, fmt, sort, hashing) | 33006 | 13.46 |
| vello: fine (compositing kernels) | 25720 | 10.49 |
| flatten / stroke / geometry (kurbo) | 22966 | 9.37 |
| allocation / memcpy / memset | 14788 | 6.03 |
| vello: tile / strip generation | 13968 | 5.70 |
| vello: other (render, layers, pixmap, encode) | 10624 | 4.33 |
| other: ab_glyph_rasterizer | 10583 | 4.32 |
| parse / xref / objects | 8422 | 3.43 |
| other: siphasher | 5320 | 2.17 |
| SIMD wrappers (fearless_simd) | 5307 | 2.16 |
| vello: flatten | 3131 | 1.28 |
| content interpretation | 2122 | 0.87 |
| other: phf | 2094 | 0.85 |
| content stream tokenizing | 1094 | 0.45 |
| vello: coarse | 1090 | 0.44 |
| other: smallvec | 1069 | 0.44 |
| other: arrayvec | 1022 | 0.42 |

| crate | cost | % |
|---|---:|---:|
| vello_cpu | 84406 | 34.42 |
| std (core/alloc/std) | 33006 | 13.46 |
| kurbo | 22966 | 9.37 |
| vello_common | 17099 | 6.97 |
| (runtime / exports / compiler-builtins) | 14788 | 6.03 |
| read_fonts | 14777 | 6.03 |
| ab_glyph_rasterizer | 10583 | 4.32 |
| hayro | 9601 | 3.92 |
| hayro_syntax | 9516 | 3.88 |
| hayro_font | 7408 | 3.02 |
| siphasher | 5320 | 2.17 |
| fearless_simd | 5307 | 2.16 |
| skrifa | 4106 | 1.67 |
| hayro_interpret | 2122 | 0.87 |
| phf | 2094 | 0.85 |
| smallvec | 1069 | 0.44 |
| arrayvec | 1022 | 0.42 |

| top 25 functions | crate | % |
|---|---|---:|
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 19.16 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 5.20 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 4.37 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 3.46 |
| `kurbo::offset::CubicOffset::eval_err` | kurbo | 3.05 |
| `ab_glyph_rasterizer::raster::Rasterizer::draw_line_scalar` | ab_glyph_rasterizer | 3.01 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 2.98 |
| `<vello_cpu::fine::common::image::PlainNNImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 2.65 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 2.63 |
| `vello_cpu::render::RenderContext::encode_current_paint` | vello_cpu | 2.60 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip` | vello_common | 2.24 |
| `hayro::glyph::_<impl hayro::Renderer>::fill_outline_run` | hayro | 2.19 |
| `<fearless_simd::generated::wasm::WasmSimd128 as fearless_simd::generated::simd_trait::Simd>::vectorize::vector` | fearless_simd | 2.16 |
| `read_fonts::ps::charstring::Evaluator::emit_curves` | read_fonts | 1.77 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE6mallocCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 1.75 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 1.34 |
| `ab_glyph_rasterizer::raster::Rasterizer::tessellate_cubic` | ab_glyph_rasterizer | 1.31 |
| `hayro_font::program::FontProgram::glyph_by_name` | hayro_font | 1.29 |
| `hayro::glyph::_<impl hayro::Renderer>::fill_outline` | hayro | 1.29 |
| `vello_common::flatten::fill` | vello_common | 1.28 |
| `kurbo::common::solve_quadratic` | kurbo | 1.26 |
| `<kurbo::bezpath::BezPath as kurbo::shape::Shape>::bounding_box` | kurbo | 1.26 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE4freeCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 0.87 |
| `<siphasher::sip128::SipHasher13 as core::hash::Hasher>::write` | siphasher | 0.87 |
| `invoke` | (runtime / exports / compiler-builtins) | 0.85 |

## text-type3.cpuprofile (487836 us self time; host code excluded: 41182, 7.8 % of the run)

| stage | cost | % |
|---|---:|---:|
| shading / pattern / function evaluation | 360271 | 73.85 |
| std (containers, fmt, sort, hashing) | 23662 | 4.85 |
| parse / xref / objects | 21532 | 4.41 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 14499 | 2.97 |
| vello: fine (compositing kernels) | 12574 | 2.58 |
| content stream tokenizing | 11247 | 2.31 |
| allocation / memcpy / memset | 9591 | 1.97 |
| vello: tile / strip generation | 7388 | 1.51 |
| font / glyph outline | 6616 | 1.36 |
| content interpretation | 6397 | 1.31 |
| render device (hayro) | 4180 | 0.86 |
| color / ICC | 2425 | 0.50 |
| SIMD wrappers (fearless_simd) | 2132 | 0.44 |
| flatten / stroke / geometry (kurbo) | 2102 | 0.43 |
| other: smallvec | 1090 | 0.22 |
| vello: clip | 1065 | 0.22 |
| vello: flatten | 1065 | 0.22 |

| crate | cost | % |
|---|---:|---:|
| hayro_interpret | 373357 | 76.53 |
| hayro_syntax | 32779 | 6.72 |
| vello_cpu | 27073 | 5.55 |
| std (core/alloc/std) | 22611 | 4.63 |
| (runtime / exports / compiler-builtins) | 9591 | 1.97 |
| vello_common | 9518 | 1.95 |
| hayro | 4180 | 0.86 |
| hayro_postscript | 2352 | 0.48 |
| fearless_simd | 2132 | 0.44 |
| kurbo | 2102 | 0.43 |
| smallvec | 1090 | 0.22 |
| hashbrown | 1051 | 0.22 |

| top 25 functions | crate | % |
|---|---|---:|
| `hayro_interpret::function::type4::eval_inner` | hayro_interpret | 47.57 |
| `hayro_interpret::function::type4::ArgumentsStack<T,_>::pop` | hayro_interpret | 11.51 |
| `hayro_interpret::function::Function::eval` | hayro_interpret | 8.94 |
| `hayro_interpret::function::type4::ArgumentsStack<T,_>::push` | hayro_interpret | 3.22 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 2.97 |
| `hayro_syntax::content::TypedIter::next` | hayro_syntax | 2.31 |
| `hayro_interpret::encode::EncodedShadingPattern::sample` | hayro_interpret | 1.95 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 1.76 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 1.51 |
| `core::slice::rotate::ptr_rotate` | std (core/alloc/std) | 1.27 |
| `<vello_cpu::fine::lowp::image::PlainBilinearImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 1.07 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 0.99 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::gradient_painter` | vello_cpu | 0.87 |
| `hayro_interpret::interpret::interpret` | hayro_interpret | 0.86 |
| `hayro::path::_<impl hayro::Renderer>::fill_path` | hayro | 0.86 |
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::skip_with_depth` | hayro_syntax | 0.66 |
| `hayro_postscript::Scanner::parse_name` | hayro_postscript | 0.48 |
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::read` | hayro_syntax | 0.46 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE6mallocCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 0.45 |
| `hayro_interpret::font::type3::render_glyph` | hayro_interpret | 0.44 |
| `<fearless_simd::generated::wasm::WasmSimd128 as fearless_simd::generated::simd_trait::Simd>::vectorize::vector` | fearless_simd | 0.44 |
| `hayro_syntax::xref::XRef::get_with` | hayro_syntax | 0.44 |
| `hayro_interpret::context::Context::resolve_font` | hayro_interpret | 0.43 |
| `core::array::_<impl [T; N]>::try_map` | std (core/alloc/std) | 0.43 |
| `_RNvNtNtNtCs5zM4GgcuceN_17compiler_builtins4math9libm_math4fmod5fmodf` | (runtime / exports / compiler-builtins) | 0.43 |

## transparency.cpuprofile (297829 us self time; host code excluded: 80578, 21.3 % of the run)

| stage | cost | % |
|---|---:|---:|
| vello: other (render, layers, pixmap, encode) | 93041 | 31.24 |
| vello: fine (compositing kernels) | 79183 | 26.59 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 63742 | 21.40 |
| std (containers, fmt, sort, hashing) | 33318 | 11.19 |
| parse / xref / objects | 10674 | 3.58 |
| vello: tile / strip generation | 6329 | 2.13 |
| allocation / memcpy / memset | 5248 | 1.76 |
| vello: coarse | 2110 | 0.71 |
| render device (hayro) | 2078 | 0.70 |
| content interpretation | 1066 | 0.36 |
| SIMD wrappers (fearless_simd) | 1040 | 0.35 |

| crate | cost | % |
|---|---:|---:|
| vello_cpu | 146080 | 49.05 |
| vello_common | 98325 | 33.01 |
| std (core/alloc/std) | 33318 | 11.19 |
| hayro_syntax | 10674 | 3.58 |
| (runtime / exports / compiler-builtins) | 5248 | 1.76 |
| hayro | 2078 | 0.70 |
| hayro_interpret | 1066 | 0.36 |
| fearless_simd | 1040 | 0.35 |

| top 25 functions | crate | % |
|---|---|---:|
| `vello_common::mask::Mask::new_with` | vello_common | 30.89 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 21.40 |
| `vello_cpu::fine::Fine<S,T>::layer_fill` | vello_cpu | 11.04 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 8.70 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 5.07 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 4.04 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 3.25 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 2.88 |
| `vello_cpu::fine::Fine<S,T>::paint_fill` | vello_cpu | 2.09 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 1.07 |
| `<core::ops::range::Range<usize> as core::slice::index::SliceIndex<[T]>>::index_mut` | std (core/alloc/std) | 0.72 |
| `vello_cpu::fine::Fine<S,T>::init_uncovered_range` | vello_cpu | 0.71 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE6mallocCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 0.71 |
| `vello_common::clip::flush_strip` | vello_common | 0.70 |
| `hayro_syntax::xref::populate_xref_impl_inner` | hayro_syntax | 0.37 |
| `alloc::vec::Vec<T,A>::push` | std (core/alloc/std) | 0.36 |
| `core::ptr::drop_in_place<vello_common::clip::ClipState>` | std (core/alloc/std) | 0.36 |
| `vello_cpu::coarse::bucketer::CommandBucketer::push_fill` | vello_cpu | 0.36 |
| `alloc::vec::Vec<T,A>::resize_with` | std (core/alloc/std) | 0.36 |
| `alloc::sync::Arc<T>::new` | std (core/alloc/std) | 0.36 |
| `hayro_interpret::interpret::interpret` | hayro_interpret | 0.36 |
| `_RNvCsfLfy6EI15iL_7___rustc14___rust_realloc` | (runtime / exports / compiler-builtins) | 0.36 |
| `vello_common::util::strip_bbox` | vello_common | 0.36 |
| `hayro::mask::_<impl hayro::Renderer>::push_transparency_group` | hayro | 0.35 |
| `<core::ops::range::RangeTo<usize> as core::slice::index::SliceIndex<[T]>>::index_mut` | std (core/alloc/std) | 0.35 |

## vector-clip.cpuprofile (88929 us self time; host code excluded: 89801, 50.2 % of the run)

| stage | cost | % |
|---|---:|---:|
| vello: rasterize dispatch (fine and pack kernels inlined) | 32743 | 36.82 |
| std (containers, fmt, sort, hashing) | 23361 | 26.27 |
| parse / xref / objects | 9507 | 10.69 |
| vello: tile / strip generation | 8582 | 9.65 |
| vello: fine (compositing kernels) | 8510 | 9.57 |
| SIMD wrappers (fearless_simd) | 2096 | 2.36 |
| allocation / memcpy / memset | 2003 | 2.25 |
| content interpretation | 1072 | 1.21 |
| flatten / stroke / geometry (kurbo) | 1055 | 1.19 |

| crate | cost | % |
|---|---:|---:|
| vello_cpu | 41253 | 46.39 |
| std (core/alloc/std) | 23361 | 26.27 |
| hayro_syntax | 9507 | 10.69 |
| vello_common | 8582 | 9.65 |
| fearless_simd | 2096 | 2.36 |
| (runtime / exports / compiler-builtins) | 2003 | 2.25 |
| hayro_interpret | 1072 | 1.21 |
| kurbo | 1055 | 1.19 |

| top 25 functions | crate | % |
|---|---|---:|
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 35.65 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 11.80 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 9.70 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 9.51 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 7.25 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 3.52 |
| `vello_cpu::fine::Fine<S,T>::run_cmd::_{{closure}}` | vello_cpu | 2.50 |
| `vello_common::strip_generator::StripGenerator::generate_filled_rect_fast` | vello_common | 2.40 |
| `core::slice::sort::unstable::quicksort::quicksort` | std (core/alloc/std) | 2.36 |
| `<fearless_simd::generated::wasm::WasmSimd128 as fearless_simd::generated::simd_trait::Simd>::vectorize::vector` | fearless_simd | 2.36 |
| `vello_cpu::fine::Fine<S,T>::init_uncovered_range` | vello_cpu | 2.34 |
| `vello_cpu::fine::Fine<S,T>::paint_fill` | vello_cpu | 1.21 |
| `std::io::default_read_to_end::small_probe_read` | std (core/alloc/std) | 1.21 |
| `hayro_interpret::interpret::interpret` | hayro_interpret | 1.21 |
| `core::ptr::drop_in_place<vello_common::clip::ClipState>` | std (core/alloc/std) | 1.20 |
| `<kurbo::bezpath::BezPath as kurbo::shape::Shape>::bounding_box` | kurbo | 1.19 |
| `<hayro_syntax::object::name::Name as hayro_syntax::reader::Readable>::read` | hayro_syntax | 1.18 |
| `<vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher as vello_cpu::dispatch::Dispatcher>::rasterize` | vello_cpu | 1.17 |
| `wasm-function[4052]` | (runtime / exports / compiler-builtins) | 1.17 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE4freeCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 1.08 |

## vector.cpuprofile (373932 us self time; host code excluded: 69556, 15.7 % of the run)

| stage | cost | % |
|---|---:|---:|
| vello: tile / strip generation | 94249 | 25.20 |
| content stream tokenizing | 57587 | 15.40 |
| std (containers, fmt, sort, hashing) | 46780 | 12.51 |
| flatten / stroke / geometry (kurbo) | 36984 | 9.89 |
| vello: flatten | 35283 | 9.44 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 31087 | 8.31 |
| SIMD wrappers (fearless_simd) | 14852 | 3.97 |
| parse / xref / objects | 13844 | 3.70 |
| vello: fine (compositing kernels) | 12837 | 3.43 |
| content interpretation | 8419 | 2.25 |
| allocation / memcpy / memset | 7336 | 1.96 |
| vello: other (render, layers, pixmap, encode) | 6268 | 1.68 |
| vello: coarse | 5260 | 1.41 |
| other: smallvec | 1087 | 0.29 |
| stream filters (flate, lzw, predictors) | 1030 | 0.28 |
| render device (hayro) | 1029 | 0.28 |

| crate | cost | % |
|---|---:|---:|
| vello_common | 129532 | 34.64 |
| hayro_syntax | 71431 | 19.10 |
| vello_cpu | 55452 | 14.83 |
| std (core/alloc/std) | 46780 | 12.51 |
| kurbo | 36984 | 9.89 |
| fearless_simd | 14852 | 3.97 |
| hayro_interpret | 8419 | 2.25 |
| (runtime / exports / compiler-builtins) | 7336 | 1.96 |
| smallvec | 1087 | 0.29 |
| zlib_rs | 1030 | 0.28 |
| hayro | 1029 | 0.28 |

| top 25 functions | crate | % |
|---|---|---:|
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 19.90 |
| `hayro_syntax::content::TypedIter::next` | hayro_syntax | 15.40 |
| `vello_common::flatten::fill` | vello_common | 9.44 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 8.31 |
| `kurbo::offset::CubicOffset::eval_err` | kurbo | 5.35 |
| `core::slice::sort::unstable::quicksort::quicksort` | std (core/alloc/std) | 5.27 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip` | vello_common | 5.02 |
| `<fearless_simd::generated::wasm::WasmSimd128 as fearless_simd::generated::simd_trait::Simd>::vectorize::vector` | fearless_simd | 3.97 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 2.87 |
| `kurbo::offset::offset_cubic` | kurbo | 1.46 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 1.42 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 1.16 |
| `vello_cpu::fine::Fine<S,T>::paint_fill` | vello_cpu | 1.13 |
| `vello_cpu::coarse::bucketer::CommandBucketer::bucket_commands` | vello_cpu | 1.13 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 0.88 |
| `vello_cpu::fine::Fine<S,T>::run_cmd::_{{closure}}` | vello_cpu | 0.87 |
| `alloc::vec::Vec<T,A>::push` | std (core/alloc/std) | 0.85 |
| `kurbo::stroke::StrokeCtx::do_join` | kurbo | 0.85 |
| `hayro_interpret::interpret::interpret` | hayro_interpret | 0.84 |
| `<core::ops::range::RangeTo<usize> as core::slice::index::SliceIndex<[T]>>::index_mut` | std (core/alloc/std) | 0.84 |
| `core::array::_<impl core::ops::index::IndexMut<I> for [T; N]>::index_mut` | std (core/alloc/std) | 0.84 |
| `<vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher as vello_cpu::dispatch::Dispatcher>::stroke_pa` | vello_cpu | 0.57 |
| `_RNvNtNtNtCs5zM4GgcuceN_17compiler_builtins4math9libm_math4atan4atan` | (runtime / exports / compiler-builtins) | 0.56 |
| `_RNvMs3_NtNtCsgXGp5Oqx2Ny_4core2io12borrowed_bufNtB5_14BorrowedCursor11ensure_init` | (runtime / exports / compiler-builtins) | 0.56 |
| `hayro_interpret::context::Context::pre_concat_affine` | hayro_interpret | 0.56 |

## Bucket: cjk-vertical

## cjk-vertical.cpuprofile (147703 us self time; host code excluded: 63098, 29.9 % of the run)

| stage | cost | % |
|---|---:|---:|
| vello: tile / strip generation | 34553 | 23.39 |
| std (containers, fmt, sort, hashing) | 24204 | 16.39 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 21545 | 14.59 |
| parse / xref / objects | 15747 | 10.66 |
| vello: fine (compositing kernels) | 10728 | 7.26 |
| allocation / memcpy / memset | 5419 | 3.67 |
| vello: clip | 5407 | 3.66 |
| content interpretation | 4322 | 2.93 |
| stream filters (flate, lzw, predictors) | 4246 | 2.87 |
| SIMD wrappers (fearless_simd) | 4207 | 2.85 |
| vello: coarse | 3274 | 2.22 |
| vello: flatten | 3272 | 2.22 |
| font / glyph outline | 3228 | 2.19 |
| vello: other (render, layers, pixmap, encode) | 2186 | 1.48 |
| color / ICC | 1119 | 0.76 |
| image pipeline (interpret) | 1076 | 0.73 |
| other: siphasher | 1066 | 0.72 |
| flatten / stroke / geometry (kurbo) | 1061 | 0.72 |
| content stream tokenizing | 1043 | 0.71 |

| crate | cost | % |
|---|---:|---:|
| vello_common | 44348 | 30.03 |
| vello_cpu | 36617 | 24.79 |
| std (core/alloc/std) | 23040 | 15.60 |
| hayro_syntax | 16790 | 11.37 |
| hayro_interpret | 6517 | 4.41 |
| (runtime / exports / compiler-builtins) | 5419 | 3.67 |
| fearless_simd | 4207 | 2.85 |
| zlib_rs | 3216 | 2.18 |
| hashbrown | 1164 | 0.79 |
| read_fonts | 1137 | 0.77 |
| siphasher | 1066 | 0.72 |
| kurbo | 1061 | 0.72 |
| hayro_font | 1046 | 0.71 |
| hayro_postscript | 1045 | 0.71 |
| flate2 | 1030 | 0.70 |

| top 25 functions | crate | % |
|---|---|---:|
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 14.59 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 14.00 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip` | vello_common | 8.57 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 5.48 |
| `core::slice::sort::unstable::quicksort::quicksort` | std (core/alloc/std) | 5.26 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 5.19 |
| `vello_common::clip::intersect` | vello_common | 3.66 |
| `vello_cpu::fine::Fine<S,T>::paint_fill` | vello_cpu | 3.65 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 2.89 |
| `<fearless_simd::generated::wasm::WasmSimd128 as fearless_simd::generated::simd_trait::Simd>::vectorize::vector` | fearless_simd | 2.85 |
| `vello_common::flatten::fill` | vello_common | 2.22 |
| `zlib_rs::inflate::inflate_fast_help` | zlib_rs | 2.18 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 2.17 |
| `hayro_interpret::interpret::interpret` | hayro_interpret | 1.51 |
| `invoke` | (runtime / exports / compiler-builtins) | 1.46 |
| `vello_cpu::fine::Fine<S,T>::run_cmd::_{{closure}}` | vello_cpu | 1.44 |
| `<hayro_syntax::object::name::Name as core::cmp::PartialEq>::eq` | hayro_syntax | 0.83 |
| `vello_common::strip_generator::StripGenerator::generate_filled_rect_fast` | vello_common | 0.83 |
| `hashbrown::raw::RawTable<T,A>::reserve_rehash::_{{closure}}` | hashbrown | 0.79 |
| `core::slice::_<impl [T]>::partition_point` | std (core/alloc/std) | 0.78 |
| `read_fonts::model::font::SharedFont::metrics` | read_fonts | 0.77 |
| `vello_cpu::coarse::depth::DepthBuffer::range` | vello_cpu | 0.76 |
| `hayro_interpret::color::AlphaColor::from_rgba8` | hayro_interpret | 0.76 |
| `vello_common::pixmap::Pixmap::new` | vello_common | 0.76 |
| `alloc::raw_vec::RawVec<T,A>::grow_one` | std (core/alloc/std) | 0.75 |

## Bucket: gradient

## gradient.cpuprofile (429799 us self time; host code excluded: 43932, 9.3 % of the run)

| stage | cost | % |
|---|---:|---:|
| parse / xref / objects | 210570 | 48.99 |
| color / ICC | 54227 | 12.62 |
| std (containers, fmt, sort, hashing) | 31687 | 7.37 |
| allocation / memcpy / memset | 31158 | 7.25 |
| shading / pattern / function evaluation | 28833 | 6.71 |
| vello: fine (compositing kernels) | 23184 | 5.39 |
| font / glyph outline | 15881 | 3.69 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 9515 | 2.21 |
| content interpretation | 5369 | 1.25 |
| vello: other (render, layers, pixmap, encode) | 4282 | 1.00 |
| flatten / stroke / geometry (kurbo) | 3337 | 0.78 |
| SIMD wrappers (fearless_simd) | 3254 | 0.76 |
| vello: coarse | 3236 | 0.75 |
| other: ab_glyph_rasterizer | 3184 | 0.74 |
| content stream tokenizing | 1061 | 0.25 |
| vello: clip | 1021 | 0.24 |

| crate | cost | % |
|---|---:|---:|
| hayro_syntax | 211631 | 49.24 |
| hayro_interpret | 49163 | 11.44 |
| vello_cpu | 39178 | 9.12 |
| (runtime / exports / compiler-builtins) | 31158 | 7.25 |
| pxfm | 30749 | 7.15 |
| std (core/alloc/std) | 29582 | 6.88 |
| hayro | 8474 | 1.97 |
| moxcms | 7469 | 1.74 |
| kurbo | 3337 | 0.78 |
| fearless_simd | 3254 | 0.76 |
| read_fonts | 3231 | 0.75 |
| ab_glyph_rasterizer | 3184 | 0.74 |
| hashbrown | 2105 | 0.49 |
| skrifa | 2105 | 0.49 |
| hayro_cmap | 2071 | 0.48 |
| vello_common | 2060 | 0.48 |
| color | 1048 | 0.24 |

| top 25 functions | crate | % |
|---|---|---:|
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::skip_with_depth` | hayro_syntax | 11.85 |
| `<hayro_syntax::object::number::Number as hayro_syntax::reader::Readable>::read` | hayro_syntax | 11.60 |
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::read` | hayro_syntax | 8.58 |
| `pxfm::double_double::DoubleDouble::dd_f64_mul_add` | pxfm | 4.92 |
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::skip` | hayro_syntax | 3.70 |
| `hayro_interpret::function::Function::eval` | hayro_interpret | 2.99 |
| `<vello_cpu::fine::lowp::gradient::GradientPainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 2.47 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 2.21 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 1.98 |
| `pxfm::pow::f_pow` | pxfm | 1.97 |
| `hayro_syntax::object::dict::read_inner` | hayro_syntax | 1.95 |
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::skip_white_spaces` | hayro_syntax | 1.71 |
| `<hayro_syntax::object::ref::MaybeRef<T> as hayro_syntax::reader::Readable>::read` | hayro_syntax | 1.48 |
| `hayro_interpret::color::ColorSpace::encode_values` | hayro_interpret | 1.28 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE4freeCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 1.22 |
| `_ZN85_$LT$hayro_syntax..byte_reader..Reader$u20$as$u20$hayro_syntax..reader..ReaderExt$GT$30skip_white_spaces_` | (runtime / exports / compiler-builtins) | 1.22 |
| `hayro::glyph::_<impl hayro::Renderer>::fill_outline_run` | hayro | 1.22 |
| `wasm-function[4015]` | (runtime / exports / compiler-builtins) | 1.00 |
| `hayro_syntax::object::dict::Dict::get` | hayro_syntax | 0.99 |
| `<moxcms::conversions::rgbxyz_fixed::TransformMatrixShaperQ2_13Optimized<T,_,_,_,_> as moxcms::transform::Trans` | moxcms | 0.99 |
| `hayro_interpret::function::Function::new` | hayro_interpret | 0.99 |
| `alloc::raw_vec::RawVecInner<A>::deallocate` | std (core/alloc/std) | 0.98 |
| `<hayro_syntax::object::name::Name as hayro_syntax::reader::Readable>::read` | hayro_syntax | 0.98 |
| `std::collections::hash::map::HashMap<K,V,S,A>::get` | std (core/alloc/std) | 0.97 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::gradient_painter` | vello_cpu | 0.96 |

## Bucket: image-ccitt

## image-ccitt.cpuprofile (336858 us self time; host code excluded: 66802, 16.5 % of the run)

| stage | cost | % |
|---|---:|---:|
| image scaling (pic-scale) | 114602 | 34.02 |
| image scaling and conversion (hayro) | 56181 | 16.68 |
| parse / xref / objects | 33992 | 10.09 |
| vello: fine (compositing kernels) | 33315 | 9.89 |
| image pipeline (interpret) | 27922 | 8.29 |
| std (containers, fmt, sort, hashing) | 23667 | 7.03 |
| image decode: CCITT | 21339 | 6.33 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 17039 | 5.06 |
| vello: tile / strip generation | 3504 | 1.04 |
| vello: coarse | 3143 | 0.93 |
| vello: other (render, layers, pixmap, encode) | 1105 | 0.33 |
| flatten / stroke / geometry (kurbo) | 1049 | 0.31 |

| crate | cost | % |
|---|---:|---:|
| pic_scale | 114602 | 34.02 |
| hayro | 56181 | 16.68 |
| vello_cpu | 55659 | 16.52 |
| hayro_syntax | 53247 | 15.81 |
| hayro_interpret | 27922 | 8.29 |
| std (core/alloc/std) | 23667 | 7.03 |
| vello_common | 2447 | 0.73 |
| hayro_ccitt | 2084 | 0.62 |
| kurbo | 1049 | 0.31 |

| top 25 functions | crate | % |
|---|---|---:|
| `pic_scale::handler_provider::handle_fixed_rows_4_u8` | pic_scale | 19.50 |
| `hayro::image::_<impl hayro::Renderer>::draw_image` | hayro | 14.17 |
| `pic_scale::wasm32::vertical_u8::wasm_vertical_neon_row` | pic_scale | 12.38 |
| `hayro_interpret::x_object::decode::mask::decode_mask` | hayro_interpret | 8.29 |
| `hayro_syntax::object::stream::Stream::decoded_image` | hayro_syntax | 6.91 |
| `<hayro_syntax::filter::ccitt::decode::Luma8Decoder as hayro_ccitt::Decoder>::push_row` | hayro_syntax | 5.72 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 5.06 |
| `<vello_cpu::fine::common::image::PlainNNImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 4.43 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 3.14 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 2.56 |
| `hayro::image::premultiply_rgba` | hayro | 2.51 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 2.00 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 1.91 |
| `alloc::vec::from_elem` | std (core/alloc/std) | 1.65 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 1.58 |
| `pic_scale::filter_weights::FilterWeights<f32>::numerical_approximation::_{{closure}}` | pic_scale | 1.20 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 0.73 |
| `pic_scale::math::weights::generate_weights` | pic_scale | 0.64 |
| `hayro_ccitt::codes::_<impl hayro_ccitt::bit_reader::BitReader>::zero_run` | hayro_ccitt | 0.62 |
| `vello_cpu::render::RenderContext::new_with` | vello_cpu | 0.33 |
| `vello_cpu::fine::Fine<S,T>::run_cmd::_{{closure}}` | vello_cpu | 0.33 |
| `alloc::vec::Vec<T,A>::reserve` | std (core/alloc/std) | 0.32 |
| `alloc::vec::Vec<T,A>::push` | std (core/alloc/std) | 0.32 |
| `alloc::raw_vec::RawVecInner<A>::try_allocate_in` | std (core/alloc/std) | 0.32 |
| `<vello_cpu::span::TileAlignedSpan as core::convert::TryFrom<vello_cpu::span::Span>>::try_from` | vello_cpu | 0.31 |

## Bucket: image-dct

## image-dct.cpuprofile (528426 us self time; host code excluded: 68386, 11.5 % of the run)

| stage | cost | % |
|---|---:|---:|
| color / ICC | 149866 | 28.36 |
| stream filters (flate, lzw, predictors) | 140424 | 26.57 |
| parse / xref / objects | 90278 | 17.08 |
| std (containers, fmt, sort, hashing) | 70362 | 13.32 |
| vello: fine (compositing kernels) | 28984 | 5.48 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 19982 | 3.78 |
| allocation / memcpy / memset | 16820 | 3.18 |
| image decode: DCT | 5323 | 1.01 |
| image pipeline (interpret) | 2158 | 0.41 |
| vello: coarse | 2109 | 0.40 |
| content interpretation | 1072 | 0.20 |
| image scaling and conversion (hayro) | 1048 | 0.20 |

| crate | cost | % |
|---|---:|---:|
| hayro_syntax | 230702 | 43.66 |
| moxcms | 122632 | 23.21 |
| std (core/alloc/std) | 70362 | 13.32 |
| vello_cpu | 51075 | 9.67 |
| pxfm | 27234 | 5.15 |
| (runtime / exports / compiler-builtins) | 16820 | 3.18 |
| zune_jpeg | 4272 | 0.81 |
| hayro_interpret | 3230 | 0.61 |
| zune_core | 1051 | 0.20 |
| hayro | 1048 | 0.20 |

| top 25 functions | crate | % |
|---|---|---:|
| `hayro_syntax::filter::ascii_hex::decode_into::_{{closure}}` | hayro_syntax | 26.57 |
| `hayro_syntax::object::stream::Stream::decoded_image` | hayro_syntax | 15.07 |
| `moxcms::nd_array::Hypercube::quadlinear_vec3` | moxcms | 9.96 |
| `alloc::vec::Vec<T,A>::push` | std (core/alloc/std) | 7.91 |
| `<moxcms::conversions::lut4::Lut4x3 as moxcms::transform::Stage>::transform` | moxcms | 4.77 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 3.78 |
| `<vello_cpu::fine::common::image::PlainNNImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 3.10 |
| `moxcms::conversions::prelude_lut_xyz_rgb::prepare_inverse_lut_rgb_xyz` | moxcms | 2.87 |
| `pxfm::pow::f_pow` | pxfm | 2.79 |
| `wasm-function[4010]` | (runtime / exports / compiler-builtins) | 2.39 |
| `pxfm::double_double::DoubleDouble::dd_f64_mul_add` | pxfm | 2.17 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 1.99 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 1.81 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 1.61 |
| `moxcms::reader::_<impl moxcms::profile::ColorProfile>::read_lut_table_f32` | moxcms | 1.42 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 1.25 |
| `<moxcms::conversions::transform_lut4_to_3::TransformLut4To3<T,U,_,_,_,_,_> as moxcms::transform::TransformExec` | moxcms | 1.19 |
| `<moxcms::conversions::xyz_lab::StageLabToXyz as moxcms::transform::InPlaceStage>::transform` | moxcms | 1.19 |
| `alloc::vec::Vec<T,A>::resize` | std (core/alloc/std) | 1.15 |
| `moxcms::conversions::lut4::create_lut4_norm_samples` | moxcms | 0.81 |
| `fmaxf` | (runtime / exports / compiler-builtins) | 0.40 |
| `moxcms::gamma::_<impl moxcms::cicp::TransferCharacteristics>::make_gamma_table` | moxcms | 0.40 |
| `moxcms::transform::_<impl moxcms::profile::ColorProfile>::create_transform_8bit` | moxcms | 0.40 |
| `fminf` | (runtime / exports / compiler-builtins) | 0.39 |
| `zune_jpeg::idct::scalar::idct4x4` | zune_jpeg | 0.22 |

## Bucket: image-jbig2

## image-jbig2.cpuprofile (340202 us self time; host code excluded: 47224, 12.2 % of the run)

| stage | cost | % |
|---|---:|---:|
| image scaling (pic-scale) | 76631 | 22.53 |
| image decode: JBIG2 | 73427 | 21.58 |
| parse / xref / objects | 71502 | 21.02 |
| std (containers, fmt, sort, hashing) | 43786 | 12.87 |
| vello: fine (compositing kernels) | 24691 | 7.26 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 11628 | 3.42 |
| image scaling and conversion (hayro) | 9625 | 2.83 |
| allocation / memcpy / memset | 7529 | 2.21 |
| image pipeline (interpret) | 4255 | 1.25 |
| content interpretation | 4241 | 1.25 |
| stream filters (flate, lzw, predictors) | 3244 | 0.95 |
| font / glyph outline | 3175 | 0.93 |
| vello: tile / strip generation | 2130 | 0.63 |
| vello: coarse | 1114 | 0.33 |
| other: siphasher | 1109 | 0.33 |
| vello: other (render, layers, pixmap, encode) | 1073 | 0.32 |
| color / ICC | 1042 | 0.31 |

| crate | cost | % |
|---|---:|---:|
| pic_scale | 76631 | 22.53 |
| hayro_syntax | 74746 | 21.97 |
| hayro_jbig2 | 73427 | 21.58 |
| std (core/alloc/std) | 43786 | 12.87 |
| vello_cpu | 38506 | 11.32 |
| hayro | 9625 | 2.83 |
| hayro_interpret | 9538 | 2.80 |
| (runtime / exports / compiler-builtins) | 7529 | 2.21 |
| vello_common | 2130 | 0.63 |
| hayro_font | 2104 | 0.62 |
| siphasher | 1109 | 0.33 |
| read_fonts | 1071 | 0.31 |

| top 25 functions | crate | % |
|---|---|---:|
| `hayro_syntax::object::stream::Stream::decoded_image` | hayro_syntax | 18.14 |
| `pic_scale::handler_provider::handle_fixed_rows_4_u8` | pic_scale | 13.44 |
| `hayro_jbig2::decode::generic::decode_bitmap_mmr` | hayro_jbig2 | 11.26 |
| `pic_scale::wasm32::vertical_u8::wasm_vertical_neon_row` | pic_scale | 7.83 |
| `core::iter::adapters::flatten::and_then_or_clear` | std (core/alloc/std) | 5.94 |
| `<vello_cpu::fine::common::image::PlainNNImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 3.43 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 3.42 |
| `hayro_jbig2::bitmap::Bitmap::combine` | hayro_jbig2 | 2.83 |
| `hayro_jbig2::decode_dictionary_segment` | hayro_jbig2 | 2.78 |
| `hayro::image::_<impl hayro::Renderer>::draw_image` | hayro | 2.52 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 2.26 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 2.21 |
| `<hayro_jbig2::decode::generic::decode_bitmap_mmr::BitmapDecoder as hayro_ccitt::Decoder>::push_row` | hayro_jbig2 | 2.18 |
| `alloc::vec::from_elem` | std (core/alloc/std) | 1.57 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 1.57 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 1.28 |
| `hayro_interpret::x_object::decode::decode_context` | hayro_interpret | 1.25 |
| `hayro_syntax::filter::ascii_hex::decode_into::_{{closure}}` | hayro_syntax | 0.95 |
| `hayro_jbig2::bitmap::Bitmap::new_with` | hayro_jbig2 | 0.95 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 0.65 |
| `alloc::vec::Vec<T,A>::push` | std (core/alloc/std) | 0.63 |
| `hayro_interpret::interpret::text::append_text_string` | hayro_interpret | 0.63 |
| `pic_scale::filter_weights::FilterWeights<f32>::numerical_approximation` | pic_scale | 0.63 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 0.63 |
| `alloc::vec::Vec<T,A>::resize` | std (core/alloc/std) | 0.62 |

## Bucket: image-jpx

## image-jpx.cpuprofile (661055 us self time; host code excluded: 59333, 8.2 % of the run)

| stage | cost | % |
|---|---:|---:|
| parse / xref / objects | 458563 | 69.37 |
| std (containers, fmt, sort, hashing) | 85164 | 12.88 |
| image decode: JPX | 25495 | 3.86 |
| vello: fine (compositing kernels) | 25313 | 3.83 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 23370 | 3.54 |
| stream filters (flate, lzw, predictors) | 14805 | 2.24 |
| image pipeline (interpret) | 12742 | 1.93 |
| allocation / memcpy / memset | 10731 | 1.62 |
| image scaling and conversion (hayro) | 2116 | 0.32 |
| vello: other (render, layers, pixmap, encode) | 2111 | 0.32 |
| content interpretation | 645 | 0.10 |

| crate | cost | % |
|---|---:|---:|
| hayro_syntax | 473368 | 71.61 |
| std (core/alloc/std) | 85164 | 12.88 |
| vello_cpu | 50794 | 7.68 |
| hayro_jpeg2000 | 25495 | 3.86 |
| hayro_interpret | 13387 | 2.03 |
| (runtime / exports / compiler-builtins) | 10731 | 1.62 |
| hayro | 2116 | 0.32 |

| top 25 functions | crate | % |
|---|---|---:|
| `hayro_syntax::object::stream::Stream::decoded_image` | hayro_syntax | 67.05 |
| `<alloc::vec::Vec<T,A> as core::ops::index::Index<I>>::index` | std (core/alloc/std) | 7.72 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 3.54 |
| `hayro_jpeg2000::j2c::idwt::filter_2d` | hayro_jpeg2000 | 2.74 |
| `hayro_syntax::filter::ascii_hex::decode_into::_{{closure}}` | hayro_syntax | 2.24 |
| `<vello_cpu::fine::common::image::PlainNNImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 2.07 |
| `hayro_interpret::x_object::decode::decode_context` | hayro_interpret | 1.93 |
| `<core::ops::range::RangeTo<usize> as core::slice::index::SliceIndex<[T]>>::index_mut` | std (core/alloc/std) | 1.45 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 1.35 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 1.28 |
| `alloc::vec::Vec<T,A>::push` | std (core/alloc/std) | 1.13 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 0.81 |
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::skip_with_depth` | hayro_syntax | 0.81 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 0.81 |
| `wasm-function[4003]` | (runtime / exports / compiler-builtins) | 0.64 |
| `hayro_jpeg2000::math::inner::to_u8::_{{closure}}` | hayro_jpeg2000 | 0.64 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE6mallocCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 0.33 |
| `_RNvCsfLfy6EI15iL_7___rustc19___rust_alloc_zeroed` | (runtime / exports / compiler-builtins) | 0.33 |
| `hayro_jpeg2000::j2c::idwt::VerticalFilter::lift_rows::_{{closure}}` | hayro_jpeg2000 | 0.32 |
| `hayro::image::_<impl hayro::Renderer>::draw_image` | hayro | 0.32 |
| `<core::iter::adapters::flatten::FlatMap<I,U,F> as core::iter::traits::iterator::Iterator>::next` | std (core/alloc/std) | 0.16 |
| `core::ptr::drop_in_place<hayro_jpeg2000::j2c::decode::DecoderContext>` | std (core/alloc/std) | 0.16 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 0.16 |
| `_RNvCsfLfy6EI15iL_7___rustc14___rust_realloc` | (runtime / exports / compiler-builtins) | 0.16 |
| `<vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher as vello_cpu::dispatch::Dispatcher>::pop_layer` | vello_cpu | 0.16 |

## Bucket: long-doc

## long-doc.cpuprofile (1110095 us self time; host code excluded: 44540, 3.9 % of the run)

| stage | cost | % |
|---|---:|---:|
| image decode: DCT | 432899 | 39.00 |
| color / ICC | 303534 | 27.34 |
| image scaling (pic-scale) | 161021 | 14.51 |
| std (containers, fmt, sort, hashing) | 55541 | 5.00 |
| allocation / memcpy / memset | 34805 | 3.14 |
| image scaling and conversion (hayro) | 30489 | 2.75 |
| vello: fine (compositing kernels) | 27857 | 2.51 |
| parse / xref / objects | 26995 | 2.43 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 19608 | 1.77 |
| stream filters (flate, lzw, predictors) | 14197 | 1.28 |
| vello: tile / strip generation | 2093 | 0.19 |
| vello: coarse | 1056 | 0.10 |

| crate | cost | % |
|---|---:|---:|
| zune_jpeg | 409377 | 36.88 |
| moxcms | 293013 | 26.40 |
| pic_scale | 161021 | 14.51 |
| std (core/alloc/std) | 55541 | 5.00 |
| vello_cpu | 48521 | 4.37 |
| (runtime / exports / compiler-builtins) | 34805 | 3.14 |
| hayro | 30489 | 2.75 |
| hayro_syntax | 26995 | 2.43 |
| zune_core | 23522 | 2.12 |
| zlib_rs | 10875 | 0.98 |
| pxfm | 10521 | 0.95 |
| flate2 | 3322 | 0.30 |
| vello_common | 2093 | 0.19 |

| top 25 functions | crate | % |
|---|---|---:|
| `<moxcms::conversions::rgbxyz::TransformMatrixShaperOptScalar<T,_,_,_> as moxcms::transform::InPlaceTransformEx` | moxcms | 26.20 |
| `zune_jpeg::color_convert::scalar::ycbcr_to_rgb_inner_16_scalar` | zune_jpeg | 19.79 |
| `pic_scale::wasm32::vertical_u8::wasm_vertical_neon_row` | pic_scale | 5.78 |
| `pic_scale::wasm32::rgb_u8::convolve_horizontal_rgb_wasm_rows_4` | pic_scale | 5.26 |
| `zune_jpeg::upsampler::scalar::upsample_horizontal` | zune_jpeg | 4.88 |
| `zune_jpeg::idct::scalar::idct_int` | zune_jpeg | 3.94 |
| `<core::iter::adapters::flatten::FlattenCompat<I,U> as core::iter::traits::iterator::Iterator>::fold::flatten::` | std (core/alloc/std) | 3.36 |
| `zune_jpeg::bitstream::BitStream::decode_mcu_block` | zune_jpeg | 3.20 |
| `pic_scale::handler_provider::handle_fixed_rows_4_u8` | pic_scale | 2.89 |
| `hayro::image::downscale_with_alpha` | hayro | 2.75 |
| `zune_jpeg::upsampler::scalar::upsample_vertical` | zune_jpeg | 2.53 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 1.67 |
| `zune_core::bytestream::reader::std_readers::_<impl std::io::Read for zune_core::bytestream::reader::no_std_rea` | zune_core | 1.55 |
| `hayro_syntax::object::stream::Stream::decoded_image` | hayro_syntax | 1.27 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 1.26 |
| `zune_jpeg::worker::color_convert_ycbcr` | zune_jpeg | 1.16 |
| `zune_jpeg::idct::scalar::idct_int_1x1` | zune_jpeg | 1.10 |
| `fmaxf` | (runtime / exports / compiler-builtins) | 0.77 |
| `<vello_cpu::fine::common::image::PlainNNImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 0.76 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 0.68 |
| `zlib_rs::inflate::inflate_fast_help` | zlib_rs | 0.68 |
| `pic_scale::math::weights::generate_weights` | pic_scale | 0.57 |
| `zune_core::bytestream::reader::std_readers::_<impl std::io::BufRead for zune_core::bytestream::reader::no_std_` | zune_core | 0.57 |
| `_RNvMs3_NtNtCsgXGp5Oqx2Ny_4core2io12borrowed_bufNtB5_14BorrowedCursor11ensure_init` | (runtime / exports / compiler-builtins) | 0.49 |
| `_ZN85_$LT$hayro_syntax..byte_reader..Reader$u20$as$u20$hayro_syntax..reader..ReaderExt$GT$30skip_white_spaces_` | (runtime / exports / compiler-builtins) | 0.40 |

## Bucket: text-type1

## text-type1.cpuprofile (245190 us self time; host code excluded: 104586, 29.9 % of the run)

| stage | cost | % |
|---|---:|---:|
| vello: rasterize dispatch (fine and pack kernels inlined) | 46972 | 19.16 |
| font / glyph outline | 35892 | 14.64 |
| std (containers, fmt, sort, hashing) | 33006 | 13.46 |
| vello: fine (compositing kernels) | 25720 | 10.49 |
| flatten / stroke / geometry (kurbo) | 22966 | 9.37 |
| allocation / memcpy / memset | 14788 | 6.03 |
| vello: tile / strip generation | 13968 | 5.70 |
| vello: other (render, layers, pixmap, encode) | 10624 | 4.33 |
| other: ab_glyph_rasterizer | 10583 | 4.32 |
| parse / xref / objects | 8422 | 3.43 |
| other: siphasher | 5320 | 2.17 |
| SIMD wrappers (fearless_simd) | 5307 | 2.16 |
| vello: flatten | 3131 | 1.28 |
| content interpretation | 2122 | 0.87 |
| other: phf | 2094 | 0.85 |
| content stream tokenizing | 1094 | 0.45 |
| vello: coarse | 1090 | 0.44 |
| other: smallvec | 1069 | 0.44 |
| other: arrayvec | 1022 | 0.42 |

| crate | cost | % |
|---|---:|---:|
| vello_cpu | 84406 | 34.42 |
| std (core/alloc/std) | 33006 | 13.46 |
| kurbo | 22966 | 9.37 |
| vello_common | 17099 | 6.97 |
| (runtime / exports / compiler-builtins) | 14788 | 6.03 |
| read_fonts | 14777 | 6.03 |
| ab_glyph_rasterizer | 10583 | 4.32 |
| hayro | 9601 | 3.92 |
| hayro_syntax | 9516 | 3.88 |
| hayro_font | 7408 | 3.02 |
| siphasher | 5320 | 2.17 |
| fearless_simd | 5307 | 2.16 |
| skrifa | 4106 | 1.67 |
| hayro_interpret | 2122 | 0.87 |
| phf | 2094 | 0.85 |
| smallvec | 1069 | 0.44 |
| arrayvec | 1022 | 0.42 |

| top 25 functions | crate | % |
|---|---|---:|
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 19.16 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 5.20 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 4.37 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 3.46 |
| `kurbo::offset::CubicOffset::eval_err` | kurbo | 3.05 |
| `ab_glyph_rasterizer::raster::Rasterizer::draw_line_scalar` | ab_glyph_rasterizer | 3.01 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 2.98 |
| `<vello_cpu::fine::common::image::PlainNNImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 2.65 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 2.63 |
| `vello_cpu::render::RenderContext::encode_current_paint` | vello_cpu | 2.60 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip` | vello_common | 2.24 |
| `hayro::glyph::_<impl hayro::Renderer>::fill_outline_run` | hayro | 2.19 |
| `<fearless_simd::generated::wasm::WasmSimd128 as fearless_simd::generated::simd_trait::Simd>::vectorize::vector` | fearless_simd | 2.16 |
| `read_fonts::ps::charstring::Evaluator::emit_curves` | read_fonts | 1.77 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE6mallocCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 1.75 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 1.34 |
| `ab_glyph_rasterizer::raster::Rasterizer::tessellate_cubic` | ab_glyph_rasterizer | 1.31 |
| `hayro_font::program::FontProgram::glyph_by_name` | hayro_font | 1.29 |
| `hayro::glyph::_<impl hayro::Renderer>::fill_outline` | hayro | 1.29 |
| `vello_common::flatten::fill` | vello_common | 1.28 |
| `kurbo::common::solve_quadratic` | kurbo | 1.26 |
| `<kurbo::bezpath::BezPath as kurbo::shape::Shape>::bounding_box` | kurbo | 1.26 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE4freeCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 0.87 |
| `<siphasher::sip128::SipHasher13 as core::hash::Hasher>::write` | siphasher | 0.87 |
| `invoke` | (runtime / exports / compiler-builtins) | 0.85 |

## Bucket: text-type3

## text-type3.cpuprofile (487836 us self time; host code excluded: 41182, 7.8 % of the run)

| stage | cost | % |
|---|---:|---:|
| shading / pattern / function evaluation | 360271 | 73.85 |
| std (containers, fmt, sort, hashing) | 23662 | 4.85 |
| parse / xref / objects | 21532 | 4.41 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 14499 | 2.97 |
| vello: fine (compositing kernels) | 12574 | 2.58 |
| content stream tokenizing | 11247 | 2.31 |
| allocation / memcpy / memset | 9591 | 1.97 |
| vello: tile / strip generation | 7388 | 1.51 |
| font / glyph outline | 6616 | 1.36 |
| content interpretation | 6397 | 1.31 |
| render device (hayro) | 4180 | 0.86 |
| color / ICC | 2425 | 0.50 |
| SIMD wrappers (fearless_simd) | 2132 | 0.44 |
| flatten / stroke / geometry (kurbo) | 2102 | 0.43 |
| other: smallvec | 1090 | 0.22 |
| vello: clip | 1065 | 0.22 |
| vello: flatten | 1065 | 0.22 |

| crate | cost | % |
|---|---:|---:|
| hayro_interpret | 373357 | 76.53 |
| hayro_syntax | 32779 | 6.72 |
| vello_cpu | 27073 | 5.55 |
| std (core/alloc/std) | 22611 | 4.63 |
| (runtime / exports / compiler-builtins) | 9591 | 1.97 |
| vello_common | 9518 | 1.95 |
| hayro | 4180 | 0.86 |
| hayro_postscript | 2352 | 0.48 |
| fearless_simd | 2132 | 0.44 |
| kurbo | 2102 | 0.43 |
| smallvec | 1090 | 0.22 |
| hashbrown | 1051 | 0.22 |

| top 25 functions | crate | % |
|---|---|---:|
| `hayro_interpret::function::type4::eval_inner` | hayro_interpret | 47.57 |
| `hayro_interpret::function::type4::ArgumentsStack<T,_>::pop` | hayro_interpret | 11.51 |
| `hayro_interpret::function::Function::eval` | hayro_interpret | 8.94 |
| `hayro_interpret::function::type4::ArgumentsStack<T,_>::push` | hayro_interpret | 3.22 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 2.97 |
| `hayro_syntax::content::TypedIter::next` | hayro_syntax | 2.31 |
| `hayro_interpret::encode::EncodedShadingPattern::sample` | hayro_interpret | 1.95 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 1.76 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 1.51 |
| `core::slice::rotate::ptr_rotate` | std (core/alloc/std) | 1.27 |
| `<vello_cpu::fine::lowp::image::PlainBilinearImagePainter<S> as vello_cpu::fine::Painter>::paint_u8` | vello_cpu | 1.07 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 0.99 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::gradient_painter` | vello_cpu | 0.87 |
| `hayro_interpret::interpret::interpret` | hayro_interpret | 0.86 |
| `hayro::path::_<impl hayro::Renderer>::fill_path` | hayro | 0.86 |
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::skip_with_depth` | hayro_syntax | 0.66 |
| `hayro_postscript::Scanner::parse_name` | hayro_postscript | 0.48 |
| `<hayro_syntax::byte_reader::Reader as hayro_syntax::reader::ReaderExt>::read` | hayro_syntax | 0.46 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE6mallocCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 0.45 |
| `hayro_interpret::font::type3::render_glyph` | hayro_interpret | 0.44 |
| `<fearless_simd::generated::wasm::WasmSimd128 as fearless_simd::generated::simd_trait::Simd>::vectorize::vector` | fearless_simd | 0.44 |
| `hayro_syntax::xref::XRef::get_with` | hayro_syntax | 0.44 |
| `hayro_interpret::context::Context::resolve_font` | hayro_interpret | 0.43 |
| `core::array::_<impl [T; N]>::try_map` | std (core/alloc/std) | 0.43 |
| `_RNvNtNtNtCs5zM4GgcuceN_17compiler_builtins4math9libm_math4fmod5fmodf` | (runtime / exports / compiler-builtins) | 0.43 |

## Bucket: transparency

## transparency.cpuprofile (297829 us self time; host code excluded: 80578, 21.3 % of the run)

| stage | cost | % |
|---|---:|---:|
| vello: other (render, layers, pixmap, encode) | 93041 | 31.24 |
| vello: fine (compositing kernels) | 79183 | 26.59 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 63742 | 21.40 |
| std (containers, fmt, sort, hashing) | 33318 | 11.19 |
| parse / xref / objects | 10674 | 3.58 |
| vello: tile / strip generation | 6329 | 2.13 |
| allocation / memcpy / memset | 5248 | 1.76 |
| vello: coarse | 2110 | 0.71 |
| render device (hayro) | 2078 | 0.70 |
| content interpretation | 1066 | 0.36 |
| SIMD wrappers (fearless_simd) | 1040 | 0.35 |

| crate | cost | % |
|---|---:|---:|
| vello_cpu | 146080 | 49.05 |
| vello_common | 98325 | 33.01 |
| std (core/alloc/std) | 33318 | 11.19 |
| hayro_syntax | 10674 | 3.58 |
| (runtime / exports / compiler-builtins) | 5248 | 1.76 |
| hayro | 2078 | 0.70 |
| hayro_interpret | 1066 | 0.36 |
| fearless_simd | 1040 | 0.35 |

| top 25 functions | crate | % |
|---|---|---:|
| `vello_common::mask::Mask::new_with` | vello_common | 30.89 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 21.40 |
| `vello_cpu::fine::Fine<S,T>::layer_fill` | vello_cpu | 11.04 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::alpha_composite_buffer` | vello_cpu | 8.70 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 5.07 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 4.04 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 3.25 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 2.88 |
| `vello_cpu::fine::Fine<S,T>::paint_fill` | vello_cpu | 2.09 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 1.07 |
| `<core::ops::range::Range<usize> as core::slice::index::SliceIndex<[T]>>::index_mut` | std (core/alloc/std) | 0.72 |
| `vello_cpu::fine::Fine<S,T>::init_uncovered_range` | vello_cpu | 0.71 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE6mallocCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 0.71 |
| `vello_common::clip::flush_strip` | vello_common | 0.70 |
| `hayro_syntax::xref::populate_xref_impl_inner` | hayro_syntax | 0.37 |
| `alloc::vec::Vec<T,A>::push` | std (core/alloc/std) | 0.36 |
| `core::ptr::drop_in_place<vello_common::clip::ClipState>` | std (core/alloc/std) | 0.36 |
| `vello_cpu::coarse::bucketer::CommandBucketer::push_fill` | vello_cpu | 0.36 |
| `alloc::vec::Vec<T,A>::resize_with` | std (core/alloc/std) | 0.36 |
| `alloc::sync::Arc<T>::new` | std (core/alloc/std) | 0.36 |
| `hayro_interpret::interpret::interpret` | hayro_interpret | 0.36 |
| `_RNvCsfLfy6EI15iL_7___rustc14___rust_realloc` | (runtime / exports / compiler-builtins) | 0.36 |
| `vello_common::util::strip_bbox` | vello_common | 0.36 |
| `hayro::mask::_<impl hayro::Renderer>::push_transparency_group` | hayro | 0.35 |
| `<core::ops::range::RangeTo<usize> as core::slice::index::SliceIndex<[T]>>::index_mut` | std (core/alloc/std) | 0.35 |

## Bucket: vector-clip

## vector-clip.cpuprofile (88929 us self time; host code excluded: 89801, 50.2 % of the run)

| stage | cost | % |
|---|---:|---:|
| vello: rasterize dispatch (fine and pack kernels inlined) | 32743 | 36.82 |
| std (containers, fmt, sort, hashing) | 23361 | 26.27 |
| parse / xref / objects | 9507 | 10.69 |
| vello: tile / strip generation | 8582 | 9.65 |
| vello: fine (compositing kernels) | 8510 | 9.57 |
| SIMD wrappers (fearless_simd) | 2096 | 2.36 |
| allocation / memcpy / memset | 2003 | 2.25 |
| content interpretation | 1072 | 1.21 |
| flatten / stroke / geometry (kurbo) | 1055 | 1.19 |

| crate | cost | % |
|---|---:|---:|
| vello_cpu | 41253 | 46.39 |
| std (core/alloc/std) | 23361 | 26.27 |
| hayro_syntax | 9507 | 10.69 |
| vello_common | 8582 | 9.65 |
| fearless_simd | 2096 | 2.36 |
| (runtime / exports / compiler-builtins) | 2003 | 2.25 |
| hayro_interpret | 1072 | 1.21 |
| kurbo | 1055 | 1.19 |

| top 25 functions | crate | % |
|---|---|---:|
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 35.65 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 11.80 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 9.70 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 9.51 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 7.25 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 3.52 |
| `vello_cpu::fine::Fine<S,T>::run_cmd::_{{closure}}` | vello_cpu | 2.50 |
| `vello_common::strip_generator::StripGenerator::generate_filled_rect_fast` | vello_common | 2.40 |
| `core::slice::sort::unstable::quicksort::quicksort` | std (core/alloc/std) | 2.36 |
| `<fearless_simd::generated::wasm::WasmSimd128 as fearless_simd::generated::simd_trait::Simd>::vectorize::vector` | fearless_simd | 2.36 |
| `vello_cpu::fine::Fine<S,T>::init_uncovered_range` | vello_cpu | 2.34 |
| `vello_cpu::fine::Fine<S,T>::paint_fill` | vello_cpu | 1.21 |
| `std::io::default_read_to_end::small_probe_read` | std (core/alloc/std) | 1.21 |
| `hayro_interpret::interpret::interpret` | hayro_interpret | 1.21 |
| `core::ptr::drop_in_place<vello_common::clip::ClipState>` | std (core/alloc/std) | 1.20 |
| `<kurbo::bezpath::BezPath as kurbo::shape::Shape>::bounding_box` | kurbo | 1.19 |
| `<hayro_syntax::object::name::Name as hayro_syntax::reader::Readable>::read` | hayro_syntax | 1.18 |
| `<vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher as vello_cpu::dispatch::Dispatcher>::rasterize` | vello_cpu | 1.17 |
| `wasm-function[4052]` | (runtime / exports / compiler-builtins) | 1.17 |
| `_RNvMs0_NtCsjqx8TIyZbP9_8dlmalloc8dlmallocINtB5_8DlmallocNtNtB7_3sys6SystemE4freeCsebHcaeoSrxy_3std` | (runtime / exports / compiler-builtins) | 1.08 |

## Bucket: vector

## vector.cpuprofile (373932 us self time; host code excluded: 69556, 15.7 % of the run)

| stage | cost | % |
|---|---:|---:|
| vello: tile / strip generation | 94249 | 25.20 |
| content stream tokenizing | 57587 | 15.40 |
| std (containers, fmt, sort, hashing) | 46780 | 12.51 |
| flatten / stroke / geometry (kurbo) | 36984 | 9.89 |
| vello: flatten | 35283 | 9.44 |
| vello: rasterize dispatch (fine and pack kernels inlined) | 31087 | 8.31 |
| SIMD wrappers (fearless_simd) | 14852 | 3.97 |
| parse / xref / objects | 13844 | 3.70 |
| vello: fine (compositing kernels) | 12837 | 3.43 |
| content interpretation | 8419 | 2.25 |
| allocation / memcpy / memset | 7336 | 1.96 |
| vello: other (render, layers, pixmap, encode) | 6268 | 1.68 |
| vello: coarse | 5260 | 1.41 |
| other: smallvec | 1087 | 0.29 |
| stream filters (flate, lzw, predictors) | 1030 | 0.28 |
| render device (hayro) | 1029 | 0.28 |

| crate | cost | % |
|---|---:|---:|
| vello_common | 129532 | 34.64 |
| hayro_syntax | 71431 | 19.10 |
| vello_cpu | 55452 | 14.83 |
| std (core/alloc/std) | 46780 | 12.51 |
| kurbo | 36984 | 9.89 |
| fearless_simd | 14852 | 3.97 |
| hayro_interpret | 8419 | 2.25 |
| (runtime / exports / compiler-builtins) | 7336 | 1.96 |
| smallvec | 1087 | 0.29 |
| zlib_rs | 1030 | 0.28 |
| hayro | 1029 | 0.28 |

| top 25 functions | crate | % |
|---|---|---:|
| `vello_common::strip_generator::StripGenerator::generate_with_clip::_{{closure}}` | vello_common | 19.90 |
| `hayro_syntax::content::TypedIter::next` | hayro_syntax | 15.40 |
| `vello_common::flatten::fill` | vello_common | 9.44 |
| `vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher::bucket_and_rasterize` | vello_cpu | 8.31 |
| `kurbo::offset::CubicOffset::eval_err` | kurbo | 5.35 |
| `core::slice::sort::unstable::quicksort::quicksort` | std (core/alloc/std) | 5.27 |
| `vello_common::strip_generator::StripGenerator::generate_with_clip` | vello_common | 5.02 |
| `<fearless_simd::generated::wasm::WasmSimd128 as fearless_simd::generated::simd_trait::Simd>::vectorize::vector` | fearless_simd | 3.97 |
| `hayro_syntax::object::stream::Stream::decoded_data` | hayro_syntax | 2.87 |
| `kurbo::offset::offset_cubic` | kurbo | 1.46 |
| `alloc::vec::Vec<T,A>::extend_with` | std (core/alloc/std) | 1.42 |
| `<vello_cpu::fine::lowp::U8Kernel as vello_cpu::fine::FineKernel<S>>::copy_solid` | vello_cpu | 1.16 |
| `vello_cpu::fine::Fine<S,T>::paint_fill` | vello_cpu | 1.13 |
| `vello_cpu::coarse::bucketer::CommandBucketer::bucket_commands` | vello_cpu | 1.13 |
| `<alloc::vec::Vec<T,A> as alloc::vec::spec_extend::SpecExtend<&T,core::slice::iter::Iter<T>>>::spec_extend` | std (core/alloc/std) | 0.88 |
| `vello_cpu::fine::Fine<S,T>::run_cmd::_{{closure}}` | vello_cpu | 0.87 |
| `alloc::vec::Vec<T,A>::push` | std (core/alloc/std) | 0.85 |
| `kurbo::stroke::StrokeCtx::do_join` | kurbo | 0.85 |
| `hayro_interpret::interpret::interpret` | hayro_interpret | 0.84 |
| `<core::ops::range::RangeTo<usize> as core::slice::index::SliceIndex<[T]>>::index_mut` | std (core/alloc/std) | 0.84 |
| `core::array::_<impl core::ops::index::IndexMut<I> for [T; N]>::index_mut` | std (core/alloc/std) | 0.84 |
| `<vello_cpu::dispatch::single_threaded::SingleThreadedDispatcher as vello_cpu::dispatch::Dispatcher>::stroke_pa` | vello_cpu | 0.57 |
| `_RNvNtNtNtCs5zM4GgcuceN_17compiler_builtins4math9libm_math4atan4atan` | (runtime / exports / compiler-builtins) | 0.56 |
| `_RNvMs3_NtNtCsgXGp5Oqx2Ny_4core2io12borrowed_bufNtB5_14BorrowedCursor11ensure_init` | (runtime / exports / compiler-builtins) | 0.56 |
| `hayro_interpret::context::Context::pre_concat_affine` | hayro_interpret | 0.56 |

