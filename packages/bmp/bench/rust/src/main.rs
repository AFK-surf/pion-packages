use image::{
    codecs::bmp::BmpEncoder,
    imageops::{resize, FilterType},
    ExtendedColorType, ImageFormat, RgbaImage,
};
use std::{
    env, fs,
    hint::black_box,
    io::{self, Write},
};

fn prepare(input: &[u8], format: ImageFormat, rgb: bool) -> Vec<u8> {
    let image = image::load_from_memory_with_format(input, format).unwrap();
    if rgb {
        image.to_rgb8().into_raw()
    } else {
        image.to_rgba8().into_raw()
    }
}

fn benchmark_codec(mode: &str, input: &[u8]) -> Vec<u8> {
    let mut result = Vec::new();
    for _ in 0..2400 {
        let input = black_box(input);
        result = match mode {
            "decode-bmp" => prepare(input, ImageFormat::Bmp, false),
            "decode-ico" => prepare(input, ImageFormat::Ico, false),
            "rgb" | "rgba" => {
                let mut encoded = Vec::new();
                let color = if mode == "rgb" {
                    ExtendedColorType::Rgb8
                } else {
                    ExtendedColorType::Rgba8
                };
                BmpEncoder::new(&mut encoded)
                    .encode(input, 127, 64, color)
                    .unwrap();
                encoded
            }
            _ => unreachable!(),
        };
        black_box(&result);
    }
    result
}

fn benchmark_resize(input: Vec<u8>, mode: &str) -> Vec<u8> {
    let source = RgbaImage::from_raw(127, 64, input).unwrap();
    let filter = match mode {
        "nearest" => FilterType::Nearest,
        "triangle" => FilterType::Triangle,
        "lanczos3" => FilterType::Lanczos3,
        "catmullrom" => FilterType::CatmullRom,
        _ => unreachable!(),
    };
    let mut result = Vec::new();
    for _ in 0..800 {
        result = resize(black_box(&source), 61, 33, filter).into_raw();
        black_box(&result);
    }
    result
}

fn main() {
    let args: Vec<_> = env::args().collect();
    let mode = args[1].as_str();
    let input = fs::read(&args[2]).unwrap();
    let result = match mode {
        "prepare-rgb" | "prepare-rgba" => prepare(&input, ImageFormat::Bmp, mode == "prepare-rgb"),
        "nearest" | "triangle" | "lanczos3" | "catmullrom" => benchmark_resize(input, mode),
        _ => benchmark_codec(mode, &input),
    };
    io::stdout().lock().write_all(&result).unwrap();
}
