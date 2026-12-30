use std::cell::RefCell;
use std::sync::Arc;

use hayro::hayro_interpret::{
    BlendMode, ClipPath, Context, Device, DrawMode, DrawProps, Image, ImageData, ImageDrawProps,
    InterpreterCache, InterpreterSettings, RectExt, SoftMask, TransformExt, font::GlyphRun,
    interpret_page,
};
use hayro::hayro_syntax::Pdf;
use hayro::kurbo::BezPath;

#[derive(Default)]
struct Images {
    count: u32,
    output: Vec<u8>,
}

impl Images {
    fn word(&mut self, value: u32) {
        self.output.extend_from_slice(&value.to_le_bytes());
    }

    fn plane(&mut self, w: u32, h: u32, channels: u32, data: &[u8]) {
        self.word(w);
        self.word(h);
        self.word(channels);
        self.word(data.len() as u32);
        self.output.extend_from_slice(data);
    }
}

impl<'a> Device<'a> for Images {
    fn draw_path(&mut self, _: &BezPath, _: DrawProps<'a>, _: &DrawMode) {}
    fn push_clip_path(&mut self, _: &ClipPath) {}
    fn push_transparency_group(&mut self, _: f32, _: Option<SoftMask<'a>>, _: BlendMode) {}
    fn draw_glyph_run(&mut self, _: &GlyphRun<'_, 'a>, _: DrawProps<'a>, _: &DrawMode) {}
    fn pop_clip(&mut self) {}
    fn pop_transparency_group(&mut self) {}

    fn draw_image(&mut self, image: Image<'a, '_>, _: ImageDrawProps<'a>) {
        let start = self.output.len();
        self.count += 1;
        match image {
            Image::Stencil(image) => {
                image.with_stencil(|alpha, _| {
                    self.word(1);
                    self.plane(alpha.width, alpha.height, 1, &alpha.data);
                }, None);
            }
            Image::Raster(image) => {
                image.with_rgba(|color, alpha| {
                    self.word(2);
                    match color {
                        ImageData::Rgb(p) => self.plane(p.width, p.height, 3, &p.data),
                        ImageData::Luma(p) => self.plane(p.width, p.height, 1, &p.data),
                    }
                    match alpha {
                        Some(p) => self.plane(p.width, p.height, 1, &p.data),
                        None => self.plane(0, 0, 0, &[]),
                    }
                }, None);
            }
        }
        if self.output.len() == start {
            self.word(0);
        }
    }
}

thread_local! {
    static INPUT: RefCell<Vec<u8>> = const { RefCell::new(Vec::new()) };
    static OUTPUT: RefCell<Vec<u8>> = const { RefCell::new(Vec::new()) };
}

#[unsafe(no_mangle)]
pub extern "C" fn alloc_pdf(len: usize) -> *mut u8 {
    INPUT.with_borrow_mut(|input| {
        input.resize(len, 0);
        input.as_mut_ptr()
    })
}

#[unsafe(no_mangle)]
pub extern "C" fn capture_images(page_index: usize) -> usize {
    OUTPUT.with_borrow_mut(|output| output.clear());
    let bytes = INPUT.with_borrow(|input| input.clone());
    let Ok(pdf) = Pdf::new(Arc::new(bytes)) else { return 0 };
    let Some(page) = pdf.pages().get(page_index) else { return 0 };
    let transform = page.initial_transform(true).to_kurbo();
    let bbox = transform.transform_rect_bbox(page.intersected_crop_box().to_kurbo());
    let cache = InterpreterCache::new();
    let mut context = Context::new(transform, bbox, &cache, page.xref(), InterpreterSettings::default());
    let mut device = Images { count: 0, output: vec![0; 4] };
    interpret_page(page, &mut context, &mut device);
    device.output[..4].copy_from_slice(&device.count.to_le_bytes());
    let bytes = device.output.len();
    OUTPUT.with_borrow_mut(|output| *output = device.output);
    bytes
}

#[unsafe(no_mangle)]
pub extern "C" fn samples_ptr() -> *const u8 {
    OUTPUT.with_borrow(|output| output.as_ptr())
}
