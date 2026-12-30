//! Glyph outlines as hayro-font 0.5.0 draws them, as text that `../hint_dump` must reproduce byte for byte.
//!
//! One line per glyph: the glyph id, then for every size of [`PPEMS`] the number of path elements and a 64-bit
//! FNV-1a hash of the element kinds and the IEEE 754 bits of the `f64` coordinates of
//! `FontProgram::hinted_outline`, `-` when it returns `None` or the size is outside the range in which hayro's
//! renderer hints (4 to 128 ppem); then the same for the unhinted `FontProgram::outline`.
//!
//! The binaries draw face 0 only: the other fonts of a collection (`.ttc`) are not compared.
//!
//! `Program` is `FontProgram` of hayro-font 0.5.0 `src/program/mod.rs` (Copyright The Hayro Authors, Apache-2.0
//! OR MIT), reduced to what draws outlines, because that type is private to its crate. The `pdf` mode of the
//! native binary prints the outlines hayro's public API gives, so that this copy is checked as well.
use kurbo::{Affine, BezPath, PathEl};
use read_fonts::{FontRef, TableProvider};
use skrifa::font::Kind;
use skrifa::{DrawMemory, Font, GlyphId, HintOptions, OutlineSource, PathSink, RasterTarget, ScalerFont, Tag};
use std::fmt::Write;
use std::sync::Arc;

/// Sizes in pixels per em, as hayro computes them (`f64`, cast to `f32` after the range check).
pub const PPEMS: [f64; 17] = [
    3.0, 3.9999999, 4.0, 6.0, 9.0, 9.96264, 11.5, 12.0, 16.0, 21.3333333, 24.0, 33.4, 48.0, 96.0, 128.0, 128.0000001, 129.0,
];

const UNITS_PER_EM: f32 = 1000.0;

#[derive(Default)]
struct Path(BezPath);

impl PathSink for Path {
    fn move_to(&mut self, x: f32, y: f32) {
        self.0.move_to((x, y));
    }
    fn line_to(&mut self, x: f32, y: f32) {
        if !self.0.elements().is_empty() {
            self.0.line_to((x, y));
        }
    }
    fn quad_to(&mut self, cx: f32, cy: f32, x: f32, y: f32) {
        if !self.0.elements().is_empty() {
            self.0.quad_to((cx, cy), (x, y));
        }
    }
    fn curve_to(&mut self, cx0: f32, cy0: f32, cx1: f32, cy1: f32, x: f32, y: f32) {
        if !self.0.elements().is_empty() {
            self.0.curve_to((cx0, cy0), (cx1, cy1), (x, y));
        }
    }
    fn close(&mut self) {
        if !self.0.elements().is_empty() {
            self.0.close_path();
        }
    }
}

struct Program {
    font: Font,
    scaler: ScalerFont,
}

impl Program {
    fn new(data: Arc<dyn AsRef<[u8]> + Send + Sync>, index: u32) -> Option<Self> {
        let mut font = Font::new(data.clone(), index)?;
        if matches!(font.kind(), Kind::Sfnt(..))
            && font.num_glyphs() == 0
            && let Some(cff) = cff_table_font(&data, index)
        {
            font = cff;
        }
        if matches!(font.kind(), Kind::Sfnt(..))
            && font
                .tables()
                .post()
                .is_ok_and(|p| !matches!(p.version().to_major_minor(), (1, 0) | (2, 0) | (2, 5) | (3, 0)))
        {
            return None;
        }
        let scaler = ScalerFont::unhinted(font.clone(), Some(UNITS_PER_EM));
        Some(Self { font, scaler })
    }

    fn hinted_scaler(&self, ppem: f32) -> Option<ScalerFont> {
        if self.font.is_hint_reliant() {
            return None;
        }
        let options = match self.font.outline_glyphs().source() {
            Some(OutlineSource::Glyf) => HintOptions::auto(),
            _ => HintOptions::interpreter(),
        };
        let scaler = ScalerFont::hinted(self.font.clone(), ppem, options.with_target(RasterTarget::Light));
        scaler.is_hinted().then_some(scaler)
    }

    fn outline(&self, glyph: GlyphId) -> BezPath {
        let mut path = Path::default();
        if let Some(outline) = self.scaler.outline(glyph) {
            let _ = outline.draw(DrawMemory::Scratch, &mut path);
        }
        path.0
    }
}

fn hinted_outline(scaler: &ScalerFont, glyph: GlyphId, ppem: f32) -> Option<BezPath> {
    let mut path = Path::default();
    scaler.outline(glyph)?.draw(DrawMemory::Scratch, &mut path).ok()?;
    Some(Affine::scale(f64::from(UNITS_PER_EM / ppem)) * path.0)
}

fn cff_table_font(data: &Arc<dyn AsRef<[u8]> + Send + Sync>, index: u32) -> Option<Font> {
    let bytes = data.as_ref().as_ref();
    let record = *FontRef::from_index(bytes, index)
        .ok()?
        .table_directory()
        .table_records()
        .iter()
        .find(|record| record.tag() == Tag::new(b"CFF "))?;
    let start = record.offset() as usize;
    let range = start..start.checked_add(record.length() as usize)?;
    let table: Arc<dyn AsRef<[u8]> + Send + Sync> = Arc::new(bytes.get(range)?.to_vec());
    Font::new(table, 0)
}

/// `elements:hash`, and the elements themselves when `full`.
pub fn show(path: &BezPath, full: bool) -> String {
    let mut hash = 0xcbf29ce484222325u64;
    let mut text = String::new();
    let mut mix = |v: u64| {
        for byte in v.to_le_bytes() {
            hash = (hash ^ u64::from(byte)).wrapping_mul(0x100000001b3);
        }
    };
    for el in path.elements() {
        let (kind, points) = match *el {
            PathEl::MoveTo(p) => (0u64, vec![p]),
            PathEl::LineTo(p) => (1, vec![p]),
            PathEl::QuadTo(a, b) => (2, vec![a, b]),
            PathEl::CurveTo(a, b, c) => (3, vec![a, b, c]),
            PathEl::ClosePath => (4, vec![]),
        };
        mix(kind);
        if full {
            write!(text, " {}", ["M", "L", "Q", "C", "Z"][kind as usize]).unwrap();
        }
        for p in points {
            mix(p.x.to_bits());
            mix(p.y.to_bits());
            if full {
                write!(text, " {:016x} {:016x}", p.x.to_bits(), p.y.to_bits()).unwrap();
            }
        }
    }
    format!("{}:{hash:016x}{text}", path.elements().len())
}

/// Dumps at most `max` glyphs, spread evenly over the font (0: all); with `only`, that glyph alone in full.
pub fn dump(data: Vec<u8>, index: u32, max: u32, only: Option<u32>) -> String {
    let Some(program) = Program::new(Arc::new(data), index) else {
        return "no font\n".into();
    };
    let count = program.font.num_glyphs();
    let mut out = format!("glyphs {count}\n");
    let scalers = PPEMS.map(|ppem| {
        (4.0..=128.0).contains(&ppem).then(|| program.hinted_scaler(ppem as f32)).flatten().map(|s| (s, ppem as f32))
    });
    let shown = if max == 0 { count } else { count.min(max) };
    for i in 0..shown {
        let gid = (u64::from(i) * u64::from(count) / u64::from(shown)) as u32;
        if only.is_some_and(|only| only != gid) {
            continue;
        }
        let sep = if only.is_some() { '\n' } else { '\t' };
        write!(out, "{gid}").unwrap();
        for scaler in &scalers {
            let shown = scaler
                .as_ref()
                .and_then(|(scaler, ppem)| hinted_outline(scaler, GlyphId::new(gid), *ppem))
                .map_or("-".into(), |path| show(&path, only.is_some()));
            write!(out, "{sep}{shown}").unwrap();
        }
        writeln!(out, "{sep}{}", show(&program.outline(GlyphId::new(gid)), only.is_some())).unwrap();
    }
    out
}

/// wasm32 ABI: `alloc(len)` gives a buffer for the font, `run` consumes it and returns `ptr << 32 | len` of the
/// UTF-8 output, valid until the next call. `only` is a glyph id or -1.
#[cfg(target_arch = "wasm32")]
mod abi {
    static mut OUTPUT: String = String::new();

    #[unsafe(no_mangle)]
    pub extern "C" fn alloc(len: usize) -> *mut u8 {
        Box::leak(vec![0u8; len].into_boxed_slice()).as_mut_ptr()
    }

    /// # Safety
    /// `ptr` and `len` come from `alloc`.
    #[unsafe(no_mangle)]
    pub unsafe extern "C" fn run(ptr: *mut u8, len: usize, index: u32, max: u32, only: i32) -> u64 {
        let data = unsafe { Vec::from_raw_parts(ptr, len, len) };
        let text = super::dump(data, index, max, u32::try_from(only).ok());
        let out = (text.as_ptr() as u64) << 32 | text.len() as u64;
        unsafe { OUTPUT = text };
        out
    }
}
