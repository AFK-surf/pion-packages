//! Symphonia reference driver for `packages/mp3`: `decode <file.mp3> [iters]` decodes the file
//! `iters` times with gapless trimming into interleaved i16 and prints
//! `sample_rate channels samples_per_channel`, the line the Pion driver prints.
use std::io::Cursor;

use symphonia::core::audio::SampleBuffer;
use symphonia::core::codecs::DecoderOptions;
use symphonia::core::formats::FormatOptions;
use symphonia::core::io::MediaSourceStream;
use symphonia::core::meta::MetadataOptions;
use symphonia::core::probe::Hint;

fn decode(data: &[u8]) -> (u32, usize, usize) {
    let mss = MediaSourceStream::new(Box::new(Cursor::new(data.to_vec())), Default::default());
    let mut hint = Hint::new();
    hint.with_extension("mp3");
    let fmt_opts = FormatOptions { enable_gapless: true, ..Default::default() };
    let probed = symphonia::default::get_probe()
        .format(&hint, mss, &fmt_opts, &MetadataOptions::default())
        .expect("probe");
    let mut format = probed.format;
    let track = format.default_track().expect("track").clone();
    let mut dec = symphonia::default::get_codecs()
        .make(&track.codec_params, &DecoderOptions::default())
        .expect("codec");
    let mut rate = 0;
    let mut chans = 0;
    let mut pcm: Vec<i16> = Vec::new();
    let mut buf: Option<SampleBuffer<i16>> = None;
    while let Ok(packet) = format.next_packet() {
        let decoded = match dec.decode(&packet) {
            Ok(d) => d,
            Err(_) => continue,
        };
        let spec = *decoded.spec();
        rate = spec.rate;
        chans = spec.channels.count();
        if buf.as_ref().map_or(true, |b| b.capacity() < decoded.capacity() * chans) {
            buf = Some(SampleBuffer::new(decoded.capacity() as u64, spec));
        }
        let b = buf.as_mut().unwrap();
        b.copy_interleaved_ref(decoded);
        pcm.extend_from_slice(b.samples());
    }
    (rate, chans, if chans > 0 { pcm.len() / chans } else { 0 })
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let data = std::fs::read(&args[2]).expect("read");
    let iters: usize = args.get(3).map_or(1, |s| s.parse().unwrap());
    let mut line = String::new();
    for _ in 0..iters {
        let (r, c, n) = decode(&data);
        line = format!("{} {} {}", r, c, n);
    }
    println!("{}", line);
}
