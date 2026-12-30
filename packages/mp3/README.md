# mp3

Pure Pion MPEG-1 / MPEG-2 / MPEG-2.5 Layer III (MP3) audio decoder: no native code, no
`World`, zero mutable globals, Native and Wasm32 with byte-identical output. Checked against FFmpeg's decoder on 13
fixtures plus a 51 s reference stream: maximum error 1 LSB, RMS 1.76e-6 to 3.03e-6 of full
scale (not checked against the ISO/IEC 11172-4 compliance bitstreams).

```pion
import "mp3"

// Whole file, gapless-trimmed, interleaved little-endian s16:
let audio = mp3::decode_all_pcm16_le(bytes)?   // audio.sample_rate, audio.channels, audio.pcm

// Frame by frame (e.g. 20 ms real-time playback):
let dec = mp3::Decoder::new()
let out = Bytes::new(mp3::max_frame_pcm16_bytes)
let mut off = 0
while true {
  match dec.decode_frame_pcm16_le(bytes, off, out)? {
    Some(info) => {
      // out[0 .. info.samples_per_channel * info.channels * 2] holds this frame's PCM
      off = info.next_offset
    }
    None => break
  }
}
```

## API

- `decode_all_pcm16_le(data, trim_gapless~ = true) -> Result[Pcm16Audio, Mp3Error]`: whole
  stream to interleaved s16le. With a LAME/Lavc tag the encoder delay plus the 529-sample
  decoder delay and the encoder padding are cut, so the output has exactly the encoder's input
  length. `decode_pcm16_le(data)` returns the same as `(sample_rate, channels, pcm)`.
- `Decoder::new()`, `decode_frame_pcm16_le(data, offset, out)`, `decode_frame_f32(data,
  offset, out)`, `reset()`: streaming decoder. Each call finds the next frame at or after
  `offset` (skipping ID3v2 tags, garbage and the Xing/Info/VBRI frame), decodes it and returns
  `FrameInfo` (`sample_rate`, `channels`, `bitrate_kbps`, `samples_per_channel`,
  `frame_bytes`, `frame_offset`, `next_offset`), or `None` at the end. Call `reset()` after a
  seek. `encoder_delay()`, `encoder_padding()`, `total_frames()` and `has_gapless_info()`
  expose the Xing/LAME header after the first frame.
- `probe(data) -> Result[StreamInfo, Mp3Error]`: format, first-frame offset, frame count and
  gapless sample count without decoding.
- `Mp3Error`: `InvalidOffset`, `OutputTooSmall` (retryable with a larger buffer),
  `UnsupportedLayer` (Layer I/II streams), `NoFrames`, `OutputTooLarge`. Damaged audio inside a
  frame is concealed (silence for that granule), never an error; no input panics or loops.

## Coverage

- MPEG-1 (32 / 44.1 / 48 kHz), MPEG-2 (16 / 22.05 / 24 kHz) and MPEG-2.5 (8 / 11.025 /
  12 kHz); mono, stereo, joint stereo (mid/side and intensity, both MPEG-1 and MPEG-2
  intensity scales) and dual channel; CBR, VBR and free format; CRC-protected frames.
- Bit reservoir (up to 511 bytes back), long / start / short / stop / mixed blocks, all 32
  Huffman tables (with linbits) and both count1 tables.
- ID3v2 (any number, footer aware), ID3v1 and APEv2 tags; Xing / Info / VBRI headers; LAME
  gapless delay and padding.
- Decoder: requantisation by `x^(4/3)` table, reordering, anti-aliasing, 36/12-point IMDCT with
  overlap-add, 32-band polyphase synthesis (Lee DCT-II + 512-tap window), all in `Double`.

## Tests

`testdata/` holds 13 short MP3 files made by `tools/gen_fixtures.sh` (FFmpeg + libmp3lame,
tones + chirps + clicks that force short blocks) and FFmpeg's own decode of each (`.pcm`).
`src/parity_test.pion` requires RMS error < 1e-4 of full scale, correlation > 0.99999 and
equal length; measured: max error 1 LSB, RMS 1.76e-6 .. 3.03e-6 on every fixture.
`src/stereo_test.pion` checks the MPEG-2 intensity-stereo factors, the per-window intensity
bounds of mixed blocks and gapless trimming without a Xing frame count (LAME does not use
intensity stereo, so no fixture covers it).
`src/robust_test.pion` covers truncation at every 61st byte, byte-flip corruption, random
noise with sync words, all-zero / all-0xFF / empty input, oversized and repeated ID3v2 tags,
Layer II rejection and streaming vs one-shot equality.

## Benchmark

`sh bench/run_bench.sh`: 51 s of 48 kHz stereo at 224 kbit/s, against Symphonia 0.5.5 (Rust,
`--release`); see [BENCHMARKS.md](../../BENCHMARKS.md#mp3).
