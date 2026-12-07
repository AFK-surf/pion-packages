use std::{env, fs};
use zune_jpeg::{
    JpegDecoder,
    zune_core::{bytestream::ZCursor, colorspace::ColorSpace, options::DecoderOptions},
};

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let args: Vec<_> = env::args().collect();
    let input = fs::read(&args[1])?;
    let mode = args[3].as_str();
    let requested = match mode {
        "bgr" => ColorSpace::BGR,
        "luma" => ColorSpace::Luma,
        "ycbcr" => ColorSpace::YCbCr,
        _ => ColorSpace::RGB,
    };
    let options = DecoderOptions::default()
        .jpeg_set_out_colorspace(requested)
        .set_max_width(u16::MAX as usize)
        .set_max_height(u16::MAX as usize);
    let mut decoder = JpegDecoder::new_with_options(ZCursor::new(&input), options);
    decoder.decode_headers()?;
    let input_space = decoder.input_colorspace().ok_or("unknown color space")?;
    let output_space = match mode {
        "rgb" => ColorSpace::RGB,
        "bgr" => ColorSpace::BGR,
        "luma" => ColorSpace::Luma,
        "ycbcr" => ColorSpace::YCbCr,
        "raw" => input_space,
        "pdf" if input_space == ColorSpace::YCbCr => ColorSpace::RGB,
        "pdf" => input_space,
        _ => return Err("unknown color space argument".into()),
    };
    decoder.set_options(options.jpeg_set_out_colorspace(output_space));
    let mut decoded = decoder.decode()?;
    if args[3] == "pdf" && output_space == ColorSpace::YCCK {
        for pixel in decoded.chunks_exact_mut(4) {
            let y = f32::from(pixel[0]);
            let cb = f32::from(pixel[1]);
            let cr = f32::from(pixel[2]);
            pixel[0] = (434.456 - y - 1.402 * cr) as u8;
            pixel[1] = (119.541 - y + 0.344 * cb + 0.714 * cr) as u8;
            pixel[2] = (481.816 - y - 1.772 * cb) as u8;
        }
    }
    fs::write(&args[2], decoded)?;
    Ok(())
}
