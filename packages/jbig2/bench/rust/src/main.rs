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

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let args: Vec<_> = env::args().collect();
    let settings = DecodeSettings {
        strict: args[4] == "strict",
    };
    let data = fs::read(&args[1])?;
    let packed = |page: Page<'_>| -> Result<_, Box<dyn std::error::Error>> {
        let w = page.width() as usize;
        let h = page.height() as usize;
        let stride = w.div_ceil(8);
        let mut out = Packed {
            stride,
            x: 0,
            y: 0,
            bytes: vec![0; stride * h],
        };
        page.decode(&mut out)?;
        if w % 8 != 0 {
            for row in out.bytes.chunks_exact_mut(stride) {
                row[stride - 1] &= 0xff << (8 - w % 8);
            }
        }
        println!("{w} {h}");
        fs::write(&args[2], out.bytes)?;
        Ok(())
    };
    if args.len() > 5 {
        let bytes = fs::read(&args[5])?;
        let globals = Globals::new(&bytes, &settings)?;
        packed(Page::new_embedded(&data, Some(&globals), &settings)?)
    } else {
        let file = File::new(&data, &settings)?;
        packed(file.page(args[3].parse()?).ok_or("missing page")?)
    }
}
