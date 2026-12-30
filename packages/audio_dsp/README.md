# audio_dsp

Pure Pion real-time audio DSP and RTP jitter-buffer primitives. Zero external dependencies,
zero `World`, zero `extern "C"`, zero mutable globals, Native and Wasm32 compatible.
All timing is passed explicitly via monotonic `now_us : Int64` timestamps.

## Modules

- **`fft.pion`** — In-place radix-2 Cooley-Tukey complex FFT / IFFT (`FftPlan`, `Complex`).
  Twiddle tables and bit-reversal indices are owned by each `FftPlan` instance. Supports
  both interleaved `FixedArray[Complex]` and split `FixedArray[Float]` buffers (including
  in-place offset transforms via `transform_split_at`).
- **`resample.pion`** — Symmetric 37-tap Hann-windowed sinc resamplers (7 kHz cutoff at
  48 kHz) with plan-owned taps:
  - `Decimator3` (48 kHz → 16 kHz, first-order DC high-pass `0.01042`, outputs on phase 2)
  - `Interpolator3` (16 kHz → 48 kHz, 3-phase polyphase with ×3 unity-gain scaling)
  - `MIC_DELAY = 34` (48 kHz full-band microphone alignment delay)
- **`aec.pion`** — Uniform partitioned overlap-save NLMS acoustic echo canceller
  (`EchoCanceller`): `B = 64`, `N = 128`, `P = 40` (160 ms tail at 16 kHz), foreground /
  shadow dual weight banks, 8192-point GCC-PHAT delay search with top-8 broadband
  verification and vote locking, 3-point parabolic fractional delay drift tracking,
  double-talk freeze and recovery, residual suppression, 490 ms reference timeout, and
  underrun silence padding.
- **`jitter.pion`** — Codec-agnostic adaptive RTP audio jitter buffer (`JitterBuffer`):
  16-bit sequence wrap-around reordering, duplicate/late drop, bounded window (`12 + extra`),
  RFC 3550 interarrival jitter estimation, adaptive extra headroom (`0..=4`), DTX timestamp
  jump reset (preserving jitter and frame history), and explicit `PullAction` decisions:
  `Wait`, `Decode(Bytes)`, `Fec(Bytes)` (keeps successor queued for its own slot), `Plc`.
  Call `commit_decoded(samples, now_us)` to advance `due_us` for 480 / 960 / other frame sizes.
- **`pcm.pion`** — `clamp_i16`, `f32_to_i16`, `rms_i16`, `peak_i16`, and Hann-enveloped
  `synth_tone_pcm16` / `synth_dual_tone_pcm16`.
- **`types.pion`** — `AudioDspError` with `#into to_string`.

## Verification

- `sh scripts/verify.sh packages/audio_dsp`: 24 / 24 tests passing, including all 12 room
  simulation scenarios (headphones, recovery, room_echo, louder_reflections, louder_delay,
  route_jump, double_talk, volume_drop -6/-8 dB, voiced_fractional_delay, device_delays
  720/912/16320/20160, clock_skew 30/100 ppm, high_gain), jitter/DTX/wrap/FEC/PLC tests,
  FFT round-trip, resampling, and PCM helpers.
- `packages/audio_dsp/wasm_smoke`: builds and prints byte-identical stdout across Native
  debug/release and Wasm32 debug/release.

## Benchmark

`sh packages/audio_dsp/bench/run_bench.sh` runs 300 frames (6 s at 48 kHz) of NLMS AEC
plus adaptive RTP jitter buffering against a standalone Rust `--release` baseline on
Linux x86_64 (`pionc 062d379d`). Both implementations produce byte-identical stdout
(`sha256:bee78baf61d401f79bcdeb8bf4ccd11323fe0f7d117a5c60f2a27ab4139e1ecb`):

| Implementation | Median (ms) | ns/op (20 ms frame) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: |
| `rust` (`--release`) | 42.149 | 140495.85 | 3.58 MiB | 1.00x |
| `pion` (`--release`) | 69.652 | 232172.87 | 6.03 MiB | 0.61x |

See [`BENCHMARKS.md`](../../BENCHMARKS.md#audio_dsp) for full numbers.
