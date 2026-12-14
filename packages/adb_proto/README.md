# adb_proto

A pure Pion, Sans-IO implementation of the **Android Debug Bridge (ADB) wire protocol**: the
24-byte packet codec, the `CNXN` / `AUTH` / `STLS` handshake and stream table, a stream
multiplexer that lets many clients share one device connection, the `shell,v2` and `sync:`
service framings, and Android 11+ wireless pairing (BoringSSL SPAKE2 on edwards25519 +
AES-128-GCM). No IO, no `World`, no C: the caller moves the bytes. Native and Wasm32.

Ported from [`libadb`](https://github.com/tarigo/libadb) `0.7.0` (Rust, MIT) — its unit tests are
ported 1:1 where they are not about async cancellation — and checked against AOSP's
`adb` sources for the wire formats.

## Install

```sh
pionc add adb_proto --registry https://github.com/AFK-surf/pion-packages.git
```

Depends on `crypto` (SHA-512, HKDF-SHA256, AES-128-GCM, wide scalar reduction, Ref10 field).

## What is in it

| Area | API | Notes |
| --- | --- | --- |
| Packets | `AdbPacket`, `encode` / `encode_into`, `encode_header_into`, `decode_header`, `decode_packet`, `packet_missing`, `PacketDecoder` (`feed`, `next`, zero-copy `next_ref`) | 24-byte little-endian header, `magic = command ^ 0xFFFFFFFF`, payload ≤ 1 MiB checked from the header alone, non-zero `data_check` verified, any fragmentation / coalescing. |
| Checksum | `payload_checksum`, `Checksum` (`Compute` / `Skip`), `checksum_for_version` | Wrapping byte sum, 8 bytes per step; peers ≥ `0x01000001` get `data_check = 0`. |
| Banner | `DeviceBanner`, `parse_device_banner`, `Feature`, `has_feature`, `build_host_banner`, `default_host_features` | `state:serial:k=v;...;features=a,b`, limits on properties / features, unknown features skipped. |
| Mux banner | `mux_host_features`, `mux_device_banner`, `build_host_banner_names` | The feature allow-list a multiplexing host advertises: adb's host features **minus `delayed_ack`** (its windows are a session's, not a stream's). |
| Connection | `AdbConnection` (`start`, `feed` / `handle`, `poll_transmit[_bytes]`, `poll_event`, `provide_signature`, `provide_public_key`, `withhold_public_key`, `tls_established`, `open_channel`, `write_channel`, `read_channel`, `close_channel`, `accept_incoming` / `accept` / `reject` / `requeue`), `ConnectionConfig` | RSA AUTH (token → signature → key), STLS upgrade (the caller runs TLS, e.g. with `tls13`), stale-packet draining, classic one-WRTE-per-OKAY and `delayed_ack` credit windows, acknowledgement of *consumed* bytes, receive caps, device-opened streams queue. |
| Multiplexer | `StreamMux` (`add_session`, `of_session`, `route_device` / `of_device`, `end`), `session_hello`, `is_session_handshake` | Stream ids unique across clients (never 0, wrap-around skips ids in use), both directions rewritten in place, unknown streams closed back. Isolation: a client names only its own streams, with the device id the stream has (locked once known); device-opened streams go to the registered client that set up `reverse:forward:` and only that client can take them up (OKAY) or turn them down (`CLSE(0, id)`); a client going away closes only its streams and turns down offers it left waiting. Steady-state routing allocates nothing. |
| Shell v2 | `shell_encode_frame[_into]`, `shell_parse_header`, `encode_window_size`, `FrameDecoder` (caller-owned buffer, libadb semantics incl. oversized frames in chunks), `ShellDecoder` (streaming), `ShellFrame` | Ids `STDIN`…`WINDOW_SIZE_CHANGE`. |
| Sync | `sync_*_request`, `sync_data[_chunks]`, `sync_done`, `sync_quit`, `SyncDecoder` + `SyncExpect` / `SyncResponse`, `parse_stat_v2_body`, `StatV1` / `StatV2` / `DirEntry` / `DirEntryV2` | `STAT`/`STA2`/`LIST`/`LIS2`/`SEND`/`SND2`/`RECV`/`RCV2`/`DATA`/`DONE`/`OKAY`/`FAIL`/`QUIT`; listings end on a whole `DONE` record; `DATA` ≤ 64 KiB. |
| Pairing | `PairingClient`, `Spake2` (strict point decoding: canonical `y`, no negative zero; secrets wiped on every exit), `PairingCipher` (`wipe`), `pairing_encode_frame` / `pairing_decode_header`, `peer_info_encode` / `peer_info_decode` | 6-byte big-endian frame header, 8192-byte `PeerInfo`, password = code ‖ 64 bytes of TLS exporter output (`adb-label\0`), SPAKE2 names with their NUL, mask points used unreduced (they have torsion), HKDF info `adb pairing_auth aes-128-gcm key`, counter nonces. |

### Differences from libadb

- **Sans-IO.** libadb drives a transport with async calls; here every step is a call that
  returns what to send. The upstream tests about cancelled writes / reads (desynchronisation,
  `select_channel` races, zeroing counts of the read loop) have no counterpart: nothing is ever
  half-written.
- **`SND2` / `RCV2` setup.** libadb sends the path request followed by `mode, flags` (8 bytes) /
  `flags` (4 bytes). AOSP's `file_sync_protocol.h` defines `sync_send_v2 { id, mode, flags }` and
  `sync_recv_v2 { id, flags }`, and adbd rejects a setup whose `id` is not `SND2` / `RCV2`; this
  package sends the AOSP structs.
- **Wireless pairing is not P-256.** The pairing key exchange is BoringSSL's SPAKE2 over
  edwards25519 (what adbd speaks); the fixed vectors from libadb (both messages, the password
  scalar, the private scalar, the 64-byte key) are reproduced byte for byte.

## Example

```pion
import "adb_proto"

fn hello() -> Result[Unit, adb_proto::AdbError] {
  let conn = adb_proto::AdbConnection::new_tls(
    adb_proto::build_host_banner(adb_proto::default_host_features()),
    adb_proto::ConnectionConfig::new(),
  )
  conn.start()?
  // write every conn.poll_transmit_bytes() to the socket; conn.feed(bytes) what comes back;
  // answer conn.poll_event(): SignToken -> provide_signature, StartTls -> run TLS, then
  // tls_established(); Connected -> open_channel("shell,v2,raw:ls\u{0}".to_bytes()).
  Ok(())
}
```

### Bounds and limits

Every public function that takes a buffer and an offset or range checks it (without `Int`
overflow) before touching memory and answers `BufferLimit` (or `-1` / `InvalidInput` where
documented) instead. Streaming decoders (`PacketDecoder`, `ShellDecoder`, `SyncDecoder`) return
`Result` from `feed` and hold at most `MAX_STREAM_BUFFER` (64 MiB); buffers grow without
overflow; a channel holds at most its receive cap, and with delayed acks never more
unacknowledged bytes than the credit granted; at most 64 packets are kept while the caller
signs.

## Verification

- `pionc test --json packages/adb_proto`: **229 / 229** (also `--release`, and `--target wasm32`
  debug and `--release`): libadb's command / checksum / packet / features / device banner /
  handshake banner / config / connection / shell v2 / sync / pairing frame / peer info / SPAKE2 /
  AEAD tests, the reference multiplexer's routing tests, plus fragmentation at every chunk size,
  sticky packets, oversized and huge announcements, bad magic mid-stream, truncation, 1 MiB
  payloads, concurrent closes, id wrap-around, the id table against `Map` under churn, and a full
  pairing run against a simulated device (right and wrong code), and the regression tests of
  the independent review (`review_regression_test.pion`: out-of-range offsets near `Int` max,
  cross-session injection / takeover / `reverse:` hijack attempts, non-canonical points, secret
  wiping, frame-limit clamping, buffer limits, id reuse after wrap, closed-channel acks, feature
  lookup).
- Red phase: against API stubs, 187 of the 206 tests then ported failed (the rest are constants
  and negative cases the stubs satisfy).
- `wasm_smoke`: native / wasm32 × debug / release print the same bytes
  (`sha256:c699a5b9d18bdb3e295a8163bcb2fc5759c460975d1eac3a30413e00ae286a19`).
- `thread_smoke`: 8 threads × 20 rounds, 0 mismatches; top-level data is immutable.

## Benchmarks

See [`BENCHMARKS.md`](../../BENCHMARKS.md#adb_proto) and `bench/run_bench.sh` (Pion `--release`
vs Rust `--release` with libadb 0.7.0's `Packet::decode`, `Checksum` and shell v2
`FrameDecoder`, and the reference multiplexer's `HashMap` routing).

Colab VM (Intel Xeon @ 2.20 GHz, 12 vCPU, idle), Pion `--release` vs Rust 1.100 `--release` (LTO,
`codegen-units = 1`), `scripts/bench_compare.py`, 1 warmup + 9 strictly interleaved rounds, stdout
SHA-256 identical across both sides and all rounds:

| Workload | Pion median | Rust median | Pion / Rust | Peak RSS (Pion / Rust) |
| --- | ---: | ---: | ---: | ---: |
| ADB packets: 100,000 × (64 B / 4 KiB) encode + decode from 16 KiB reads, ×3 (329 MB) | 223.4 ms (1,472 MB/s) | 212.9 ms (1,545 MB/s) | **0.95×** | 106.1 / 107.5 MiB |
| StreamMux: 100,000 frames, 8 sessions × 64 streams, fresh 64 B payload per frame, ×20 | 131.2 ms (65.6 ns/frame) | 95.4 ms (47.7 ns/frame) | **0.73×** | 1.75 / 2.00 MiB |
| StreamMux: same, payload a shared refcounted buffer (routing alone), ×20 | 82.3 ms (41.1 ns/frame) | 89.2 ms (44.6 ns/frame) | **1.08×** | 1.75 / 2.00 MiB |
| Shell v2: 50,000 frames (16 B – 4 KiB) encode + decode via 64 KiB buffer, ×3 (311 MB) | 189.9 ms (1,639 MB/s) | 183.0 ms (1,701 MB/s) | **0.96×** | 100.9 / 101.0 MiB |

The multiplexer's routing itself (id tables, in-place rewrite) is faster than the `HashMap`
reference; the fresh-payload row is behind because a Pion `Bytes` is two allocations (object +
buffer) where a Rust `Vec`/`Bytes` copy is one `malloc`: allocating and freeing a 64-byte payload
costs about 24 ns more per frame.

## License

MIT. Protocol constants and test vectors from libadb (MIT) and AOSP (Apache-2.0).
