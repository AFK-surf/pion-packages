use hayro_jbig2::{DecodeSettings, Decoder, File, Globals, Page};
use std::{env, fs};

struct Packed {
    stride: usize,
    x: usize,
    y: usize,
    bytes: Vec<u8>,
}

impl Decoder for Packed {
    fn push_pixel(&mut self, black: bool) {
        if black && self.x / 8 < self.stride {
            self.bytes[self.y * self.stride + self.x / 8] |= 0x80 >> (self.x % 8);
        }
        self.x += 1;
    }

    fn push_pixel_chunk(&mut self, black: bool, chunk_count: u32) {
        for _ in 0..chunk_count {
            for _ in 0..8 {
                self.push_pixel(black);
            }
        }
    }

    fn next_line(&mut self) {
        self.x = 0;
        self.y += 1;
    }
}

fn main() {
    match run() {
        Ok(()) => {}
        Err((code, error)) => {
            eprintln!("{error}");
            std::process::exit(code);
        }
    }
}

fn run() -> Result<(), (i32, String)> {
    let args: Vec<_> = env::args().collect();
    if !(5..=6).contains(&args.len()) {
        return Err((70, "expected input, output, page, mode and optional globals".into()));
    }
    let settings = DecodeSettings {
        strict: args[4] == "strict",
    };
    let tool = |e: std::io::Error| (70, e.to_string());
    fn decoder(e: hayro_jbig2::DecodeError) -> (i32, String) { (3, e.to_string()) }
    let data = fs::read(&args[1]).map_err(tool)?;
    let packed = |page: Page<'_>| {
        let w = page.width() as usize;
        let h = page.height() as usize;
        let stride = w.div_ceil(8);
        let mut out = Packed {
            stride,
            x: 0,
            y: 0,
            bytes: vec![0; stride * h],
        };
        page.decode(&mut out).map_err(decoder)?;
        if w % 8 != 0 {
            for row in out.bytes.chunks_exact_mut(stride) {
                row[stride - 1] &= 0xff << (8 - w % 8);
            }
        }
        fs::write(&args[2], out.bytes).map_err(tool)?;
        println!("{w} {h}");
        Ok(())
    };
    if args.len() > 5 {
        let bytes = fs::read(&args[5]).map_err(tool)?;
        let globals = Globals::new(&bytes, &settings).map_err(decoder)?;
        packed(Page::new_embedded(&data, Some(&globals), &settings).map_err(decoder)?)
    } else {
        let index = args[3].parse().map_err(|_| (70, "invalid page index".into()))?;
        let file = File::new(&data, &settings).map_err(decoder)?;
        packed(file.page(index).ok_or((3, "missing page".into()))?)
    }
}
