# ogg

A pure Pion RFC 3533 Ogg container encoder and decoder (pages and logical packets, codec-agnostic). The library has zero runtime dependencies, needs no `World`, has zero mutable globals (`0 @pion-mut-global`), and supports Native and Wasm32.

```pion
import "ogg"

let writer = ogg::PacketWriter::new()
let _ = writer.write_packet(payload, 0x1001U, ogg::EndStream, 960L)
let wire = match writer.into_bytes() {
  Ok(b) => b
  Err(_) => Bytes::new(0)
}

let reader = ogg::PacketReader::from_bytes(wire)
match reader.next_packet() {
  Ok(Some(pkt)) => {
    // pkt.data, pkt.serial, pkt.granule_position, pkt.absgp_page,
    // pkt.is_first_in_stream, pkt.is_last_in_stream
  }
  Ok(None) => ()
  Err(e) => {
    let _ = e.to_string()
  }
}
```

## Features

- **Ogg CRC-32** (`ogg_crc32`, `ogg_crc32_update`, `ogg_crc32_update_slice`): polynomial `0x04C11DB7`, MSB-first, no reflection, no final XOR, initial value `0`, implemented with an immutable `ImmArray[UInt]` slicing-by-8 lookup table.
- **Page codec** (`OggPage`, `parse_page`, `parse_page_at`, `encode_page`, `PageReader`): full RFC 3533 27-byte header + segment table + body; streaming `PageReader` resynchronizes across garbage prefixes and bad CRCs by advancing 1 byte per RFC 3533 without stalling or panicking. When EOF is signalled (`finish()` or `from_bytes*`) and only truncated/invalid trailing bytes remain with no complete valid page, `next_page()` / `next_packet()` leniently returns `Ok(None)`.
- **Logical packet codec** (`PacketReader`, `PacketWriter`, `OggPacket`, `PacketWriteEndInfo`):
  - Complete RFC 3533 lacing support (`0`, `254`, `255`, `256`, `510`, `65025`, and multi-page >100 KB packets with `continued` flag and `-1L` intermediate granule positions).
  - Interleaved multi-stream routing by `serial_number` and chained streams (BOS/EOS; standard RFC 3533 chained logical bitstreams should assign a fresh `serial_number` per chain link, while same-serial reuse is accepted leniently for robustness).
  - Explicit `NormalPacket` / `EndPage` / `EndStream` flush control and incremental `take_bytes()` / `flush_stream()`.
- **Safety limits** (`OggLimits`): `max_packet_bytes` (prevents unbounded 255-lacing OOM bombs), `max_streams` (prevents serial hash-map flooding), and `max_resync_bytes` (bounds resync scanning).

## Benchmarks & Interoperability

Run `sh packages/ogg/bench/run_bench.sh` from the repository root to verify bidirectional wire interoperability with the Rust `ogg` crate (`0.9.2`) and run the head-to-head write / read / roundtrip benchmarks via `scripts/bench_compare.py`. Pass `--wire-only` to run only the cross-implementation wire check.
