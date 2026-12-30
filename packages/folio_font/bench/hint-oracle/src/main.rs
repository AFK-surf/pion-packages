//! Native side of the oracle.
//!
//!   folio-hint-oracle dump <out-dir> <max> <font>...     `<out-dir>/<name>.txt` per font (see lib.rs), or all
//!                                                        to stdout for `-`
//!   folio-hint-oracle glyph <font> <gid>                 one glyph in full, one size per line
//!   folio-hint-oracle extract <out-dir> <pdf>...         every `FontFile*` stream, decoded, as `<fnv64>.font`
//!   folio-hint-oracle pdf <pdf>                          the outlines hayro's public API gives for the first use
//!                                                        of each glyph of a page: page, code, then as in `dump`
#[cfg(target_arch = "wasm32")]
fn main() {}

#[cfg(not(target_arch = "wasm32"))]
fn main() {
    native::main();
}

#[cfg(not(target_arch = "wasm32"))]
mod native {
    use folio_hint_oracle::{PPEMS, dump, show};
    use hayro_interpret::font::{Glyph, GlyphRun, HintingCache};
    use hayro_interpret::{
        BlendMode, ClipPath, Context, Device, DrawMode, DrawProps, Image, ImageDrawProps, InterpreterCache,
        InterpreterSettings, SoftMask, interpret_page,
    };
    use hayro_syntax::Pdf;
    use hayro_syntax::object::{Dict, Object, Stream};
    use kurbo::{Affine, BezPath, Rect};
    use std::collections::HashSet;
    use std::fs;
    use std::path::Path;

    pub fn main() {
        let args: Vec<String> = std::env::args().skip(1).collect();
        match args.iter().map(String::as_str).collect::<Vec<_>>()[..] {
            ["dump", out, max, ref fonts @ ..] => {
                for font in fonts {
                    let text = dump(fs::read(font).unwrap(), 0, max.parse().unwrap(), None);
                    if out == "-" {
                        print!("{text}");
                        continue;
                    }
                    fs::create_dir_all(out).unwrap();
                    let name = Path::new(font).file_name().unwrap().to_str().unwrap();
                    fs::write(format!("{out}/{name}.txt"), text).unwrap();
                }
            }
            ["glyph", font, gid] => print!("{}", dump(fs::read(font).unwrap(), 0, 0, Some(gid.parse().unwrap()))),
            ["extract", out, ref pdfs @ ..] => {
                fs::create_dir_all(out).unwrap();
                pdfs.iter().for_each(|pdf| extract(out, pdf));
            }
            ["pdf", pdf] => outlines(pdf),
            _ => {
                eprintln!("usage: see src/main.rs");
                std::process::exit(2);
            }
        }
    }

    fn extract(out: &str, path: &str) {
        let Ok(pdf) = Pdf::new(fs::read(path).unwrap()) else { return };
        for object in pdf.objects() {
            let dict: Dict<'_> = match object {
                Object::Dict(dict) => dict,
                _ => continue,
            };
            for key in [&b"FontFile"[..], b"FontFile2", b"FontFile3"] {
                let Some(data) = dict.get::<Stream<'_>>(key).and_then(|s| s.decoded_data().ok().map(|d| d.into_owned())) else {
                    continue;
                };
                let hash = data.iter().fold(0xcbf29ce484222325u64, |h, b| (h ^ u64::from(*b)).wrapping_mul(0x100000001b3));
                fs::write(format!("{out}/{hash:016x}.font"), data).unwrap();
            }
        }
    }

    struct Outlines {
        page: usize,
        seen: HashSet<u128>,
        cache: HintingCache,
    }

    impl Device<'_> for Outlines {
        fn draw_path(&mut self, _: &BezPath, _: DrawProps<'_>, _: &DrawMode) {}
        fn push_clip_path(&mut self, _: &ClipPath) {}
        fn push_transparency_group(&mut self, _: f32, _: Option<SoftMask<'_>>, _: BlendMode) {}
        fn draw_glyph_run(&mut self, run: &GlyphRun<'_, '_>, _: DrawProps<'_>, _: &DrawMode) {
            for glyph in run.glyphs() {
                let Glyph::Outline(glyph) = &**glyph else { continue };
                if !self.seen.insert(glyph.identifier().cache_key()) {
                    continue;
                }
                print!("{}\t{}", self.page, glyph.char_code());
                for ppem in PPEMS {
                    let path = (4.0..=128.0).contains(&ppem).then(|| glyph.hinted_outline(ppem as f32, &self.cache)).flatten();
                    print!("\t{}", path.map_or("-".into(), |path| show(&path, false)));
                }
                println!("\t{}", show(&glyph.outline(), false));
            }
        }
        fn draw_image(&mut self, _: Image<'_, '_>, _: ImageDrawProps<'_>) {}
        fn pop_clip(&mut self) {}
        fn pop_transparency_group(&mut self) {}
    }

    fn outlines(path: &str) {
        let Ok(pdf) = Pdf::new(fs::read(path).unwrap()) else {
            println!("open_failed");
            return;
        };
        let cache = InterpreterCache::new();
        for (page, content) in pdf.pages().iter().enumerate() {
            let mut context =
                Context::new(Affine::IDENTITY, Rect::new(0.0, 0.0, 1.0, 1.0), &cache, pdf.xref(), InterpreterSettings::default());
            let mut device = Outlines { page, seen: HashSet::new(), cache: HintingCache::new() };
            interpret_page(content, &mut context, &mut device);
        }
    }
}
