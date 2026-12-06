use hayro_jpeg2000::{DecodeSettings, DecoderContext, Image};
use std::{env, fs};

fn main() {
    if let Err(error) = run() {
        eprintln!("{error}");
        std::process::exit(3);
    }
}

fn run() -> Result<(), Box<dyn std::error::Error>> {
    let args: Vec<_> = env::args().collect();
    let bytes = fs::read(&args[1])?;
    let settings = DecodeSettings {
        resolve_palette_indices: args[3] != "raw",
        strict: args[3] == "strict",
        target_resolution: if args.len() == 6 {
            Some((args[4].parse()?, args[5].parse()?))
        } else {
            None
        },
    };
    let image = Image::new(&bytes, &settings)?;
    let mut context = DecoderContext::default();
    let decoded = image.decode(&mut context)?;
    println!(
        "{} {} {} {}",
        image.width(),
        image.height(),
        decoded.components().len(),
        u8::from(image.has_alpha())
    );
    fs::write(&args[2], decoded.data_u8())?;
    Ok(())
}
