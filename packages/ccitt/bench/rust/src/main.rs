use hayro_ccitt::{DecodeSettings, Decoder, DecoderContext, EncodingMode};
use std::fmt::Write;
use std::hint::black_box;
use std::{env, fs};

struct Bitmap {
    width: u32,
    rows: usize,
    data: Vec<u8>,
}

impl Decoder for Bitmap {
    fn push_row(&mut self, changes: &[u32]) {
        let stride = self.width.div_ceil(8) as usize;
        let start = self.data.len();
        self.data.resize(start + stride, 0xff);
        let row = &mut self.data[start..];
        for span in changes.chunks(2) {
            let first = span[0];
            let end = span.get(1).copied().unwrap_or(self.width);
            let lo = (first / 8) as usize;
            let hi = ((end - 1) / 8) as usize;
            let first_mask = 0xff_u8 >> (first % 8);
            let last_mask = 0xff_u8 << (7 - (end - 1) % 8);
            if lo == hi {
                row[lo] ^= first_mask & last_mask;
            } else {
                row[lo] ^= first_mask;
                row[lo + 1..hi].fill(0);
                row[hi] ^= last_mask;
            }
        }
        row[stride - 1] &= 0xff_u8 << ((8 - self.width % 8) % 8);
        self.rows += 1;
    }
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let args: Vec<_> = env::args().collect();
    let data = fs::read(&args[1])?;
    let width = args[2].parse()?;
    let settings = DecodeSettings {
        columns: width,
        rows: args[3].parse()?,
        encoding: match args[4].parse::<i32>()? {
            n if n < 0 => EncodingMode::Group4,
            0 => EncodingMode::Group3_1D,
            _ => EncodingMode::Group3_2D,
        },
        rows_are_byte_aligned: args[5] == "1",
        end_of_line: args[6] == "1",
        end_of_block: args[7] == "1",
        strict: false,
    };
    let iterations = args[8].parse::<usize>()?;
    let mut bitmap = Bitmap {
        width,
        rows: 0,
        data: Vec::new(),
    };
    let mut consumed = 0;
    for _ in 0..iterations {
        bitmap = Bitmap {
            width,
            rows: 0,
            data: Vec::new(),
        };
        let mut ctx = DecoderContext::new(settings);
        match hayro_ccitt::decode(black_box(&data), &mut bitmap, &mut ctx) {
            Ok(read) => consumed = read,
            Err(_) => {
                println!("malformed");
                return Ok(());
            }
        }
        black_box(&bitmap);
    }
    let mut line = String::with_capacity(2 * bitmap.data.len());
    for byte in bitmap.data {
        write!(line, "{byte:02x}")?;
    }
    println!("{} {consumed}\n{line}", bitmap.rows);
    Ok(())
}
