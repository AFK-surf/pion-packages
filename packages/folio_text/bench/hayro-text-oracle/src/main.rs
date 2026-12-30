//! Dumps every glyph hayro 0.9.0 hands to `Device::draw_glyph_run`, one line per glyph:
//!
//! page  run  mode  render  code  unicode  glyph_transform(6 x f64 bits)  ctm(6 x f64 bits)
//!
//! `mode` is the draw mode of the call (`fill`, `stroke`, `invisible`); `unicode` is the scalars of
//! `Glyph::as_unicode` in hex joined by `+`, `-` when there is none. `render` is always `-` (hayro does not expose
//! the text rendering mode to devices). `open\tok` comes first and `page\tN\tok` after each page's glyphs. The
//! output of `folio_text`'s dump must match byte for byte.
use hayro_cmap::BfString;
use hayro_interpret::font::{Glyph, GlyphRun};
use hayro_interpret::{
    BlendMode, ClipPath, Context, Device, DrawMode, DrawProps, Image, ImageDrawProps,
    InterpreterCache, InterpreterSettings, SoftMask, interpret_page,
};
use hayro_syntax::Pdf;
use kurbo::{Affine, BezPath, Rect};
use std::fmt::Write;

struct Dump {
    page: usize,
    run: usize,
    out: String,
}

fn bits(a: Affine) -> String {
    a.as_coeffs().iter().map(|c| format!("{:016x}", c.to_bits())).collect::<Vec<_>>().join(" ")
}

impl Device<'_> for Dump {
    fn draw_path(&mut self, _: &BezPath, _: DrawProps<'_>, _: &DrawMode) {}
    fn push_clip_path(&mut self, _: &ClipPath) {}
    fn push_transparency_group(&mut self, _: f32, _: Option<SoftMask<'_>>, _: BlendMode) {}
    fn draw_glyph_run(&mut self, run: &GlyphRun<'_, '_>, props: DrawProps<'_>, mode: &DrawMode) {
        let m = match mode {
            DrawMode::Fill(_) => "fill",
            DrawMode::Stroke(_) => "stroke",
            DrawMode::Invisible => "invisible",
            DrawMode::FillAndStroke(_, _) => "fill_and_stroke",
        };
        for g in run.glyphs() {
            let u = match g.as_unicode() {
                None => "-".to_string(),
                Some(BfString::Char(c)) => format!("{:X}", c as u32),
                Some(BfString::String(s)) => s.chars().map(|c| format!("{:X}", c as u32)).collect::<Vec<_>>().join("+"),
            };
            let code = match &**g {
                Glyph::Outline(o) => o.char_code(),
                Glyph::Type3(t) => t.char_code(),
            };
            writeln!(
                self.out,
                "{}\t{}\t{}\t{}\t{}\t{}\t{}",
                self.page, self.run, m, code, u, bits(g.transform()), bits(props.transform)
            )
            .unwrap();
        }
        self.run += 1;
    }
    fn draw_image(&mut self, _: Image<'_, '_>, _: ImageDrawProps<'_>) {}
    fn pop_clip(&mut self) {}
    fn pop_transparency_group(&mut self) {}
}

fn main() {
    let path = std::env::args().nth(1).expect("usage: hayro-text-oracle file.pdf");
    let data = std::fs::read(&path).unwrap();
    let pdf = match Pdf::new(data) {
        Ok(p) => p,
        Err(_) => {
            println!("open_failed");
            return;
        }
    };
    let cache = InterpreterCache::new();
    let mut dump = Dump { page: 0, run: 0, out: String::new() };
    dump.out.push_str("open\tok\n");
    for (i, page) in pdf.pages().iter().enumerate() {
        let mut ctx = Context::new(Affine::IDENTITY, Rect::new(0.0, 0.0, 1.0, 1.0), &cache, pdf.xref(), InterpreterSettings::default());
        dump.page = i;
        dump.run = 0;
        interpret_page(page, &mut ctx, &mut dump);
        // hayro has no failure for a page: every page completes.
        writeln!(dump.out, "page\t{}\tok", i).unwrap();
    }
    print!("{}", dump.out);
}
