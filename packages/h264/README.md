# h264

Pure Pion ITU-T H.264 bitstream utilities: emulation prevention byte (EPB) coding,
Annex-B / AVCC NAL unit parsing and conversion, SEI RBSP coding with multi-byte `0xFF`
extended lengths, and generic `user_data_unregistered` (`payloadType = 5`) helpers.
Zero external dependencies, zero `World`, zero `extern "C"`, zero mutable globals,
Native and Wasm32 compatible. No UUIDs are hardcoded.

## API

- **`epb.pion`** — `add_epb(payload)`, `strip_epb(data)`, `strip_epb_slice(data, start, end)`.
- **`annexb.pion`** — `nal_unit_type(header)`, `nal_ref_idc(header)`, `is_vcl(nal_type)`,
  `scan_annexb(buf) -> Array[NalUnit]`, `split_annexb(buf) -> Array[Bytes]`, `is_idr(buf)`,
  `extract_sps_pps(buf) -> (Option[Bytes], Option[Bytes])`,
  `insert_before_vcl(annexb, prefix_nal) -> Bytes`,
  `avcc_to_annexb(avcc, length_size) -> Result[Bytes, H264Error]`,
  `annexb_to_avcc(annexb, length_size) -> Result[Bytes, H264Error]` (`length_size` ∈ `{1, 2, 4}`).
- **`sei.pion`** — `parse_sei_messages(rbsp) -> Result[Array[SeiMessage], H264Error]`,
  `build_sei_nal(payload_type, payload) -> Bytes` (full Annex-B NAL with `00 00 00 01 06`,
  EPB, and `0x80` RBSP trailing bits),
  `build_user_data_unregistered_nal(uuid16, user_data) -> Result[Bytes, H264Error]`,
  `find_user_data_unregistered(annexb_or_raw_nal, uuid16) -> Option[Bytes]`.
- **`types.pion`** — `NalUnit`, `SeiMessage`, and `H264Error` with `#into to_string`.

## Verification

- `sh scripts/verify.sh packages/h264`: 7 / 7 tests covering EPB boundaries and round-trips,
  mixed 3/4-byte start codes, SPS/PPS/IDR detection, `insert_before_vcl` placement,
  AVCC ↔ Annex-B round-trips and overflow/truncation errors, multi-message and `>= 255`-byte
  extended SEI lengths, `user_data_unregistered` build/lookup with RFC 4122 documentation UUIDs,
  and trailing zero padding / slice clamping.
- `packages/h264/wasm_smoke`: builds and prints byte-identical stdout across Native
  debug/release and Wasm32 debug/release.

## Benchmark

`sh packages/h264/bench/run_bench.sh` runs 20,000 iterations of Annex-B scanning, EPB
encode/strip, `user_data_unregistered` SEI build/insert/find, and AVCC round-tripping
against a standalone Rust `--release` baseline on Linux x86_64 (`pionc 062d379d`). Both
implementations produce byte-identical stdout
(`sha256:b6ede5ae420ee4552b76af369d3e213c6515020ca6bde43059543e04b87a26a2`):

| Implementation | Median (ms) | ns/op | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: |
| `rust` (`--release`) | 80.163 | 4008.15 | 2.09 MiB | 1.00x |
| `pion` (`--release`) | 119.615 | 5980.75 | 1.65 MiB | 0.67x |

See [`BENCHMARKS.md`](../../BENCHMARKS.md#h264) for full numbers.
