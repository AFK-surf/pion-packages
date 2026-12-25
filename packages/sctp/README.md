# `sctp` — Sans-IO SCTP and WebRTC data channels

**Pion 语言实现，与 Go 社区的 `pion/sctp` / Pion WebRTC 项目无关。** Written in the Pion language; not related to the Go
project `pion/sctp` or Pion WebRTC.

SCTP as WebRTC uses it, inside DTLS, and the data channel protocol on top. Pure Pion on [`crypto`](../crypto), without
`World`, sockets, clocks or a random source: the caller passes decrypted packets, milliseconds and 32 bytes of entropy.
Native and Wasm32 produce the same packets.

```pion
import "sctp"

// After the DTLS handshake. The DTLS client opens even stream IDs, the server odd ones.
let peer = sctp::DataChannels::new(sctp::SctpConfig::default(), entropy, dtls_client)?
if dtls_client { peer.connect(now)? } // both sides may do so
let chat = peer.open(sctp::ChannelConfig::new("chat"))?
peer.send_text(now, chat, "hello")?

// On every packet, on every timeout and after every call: events first, then packets.
peer.handle_packet(now, dtls_plaintext) // or peer.handle_timeout(now) at peer.next_timeout()
while true {
  match peer.poll_event() {
    Some(sctp::ChannelEvent::Opened(channel)) => announce(channel.id, channel.config.label)
    Some(sctp::ChannelEvent::Message(m)) => receive(m.id, m.text, m.data)
    Some(_) => ()
    None => break
  }
}
while true {
  match peer.poll_transmit(now) {
    Some(packet) => dtls_write(packet)
    None => break
  }
}
```

`Association` is the layer below, for SCTP messages and streams without DCEP. Events are immutable `Send` values.

## What is in it

| | |
| --- | --- |
| Association (RFC 9260, which replaces RFC 4960) | four-way handshake, crossed handshakes, restart, SHUTDOWN, ABORT, ERROR, HEARTBEAT, verification tags, out-of-the-blue packets |
| Cookie | HMAC-SHA256 over state that is not kept: an INIT costs the receiver no memory. Limited lifetime, stale cookies are reported |
| Checksum | CRC-32C from the compiler's `simd_crc32c_bytes` |
| Sending | bundling, fragmentation, T1, T2 and T3 timers, fast retransmit and recovery, congestion window, receiver window with zero-window probes, `max_burst` |
| Receiving | reassembly in any order, delayed and immediate SACK, gap and duplicate reports, 32-bit TSN and 16-bit SSN wrap |
| Partial reliability (RFC 3758) | FORWARD-TSN by number of retransmissions or by lifetime |
| Interleaving (RFC 8260) | I-DATA and I-FORWARD-TSN, off by default as in browsers |
| Stream reset (RFC 6525) | outgoing and incoming resets, "in progress", refusal; a closed channel's ID can be used again |
| Data channels (RFC 8831, RFC 8832) | DATA_CHANNEL_OPEN and ACK, all channel types, label, protocol and priority, negotiated channels, PPID 50, 51, 53, 56 and 57, close from either side |

## Limits against a hostile peer

- `receive_buffer` (1 MiB) bounds everything held for the caller or for reassembly, with 64 bytes added for each fragment.
  New data beyond it is dropped, data that fills a hole is still taken. The number of gaps is bounded as well.
- A message above `max_receive_message_size` (256 KiB) aborts the association. `max_message_size` is the limit for
  sending: set it from the `a=max-message-size` of the peer's SDP.
- One FORWARD-TSN is taken from a packet, and it searches only streams with unfinished unordered messages. A peer that
  fills `receive_buffer` with these, one byte in each of 16,000 streams, still makes such a packet cost about 2 ms.
- `send` answers `WouldBlock` above `send_buffer` (2 MiB) and `Writable` follows. `buffered_amount` and its low threshold
  work as in browsers.

## Not included

- DTLS, ICE and SDP.
- RFC 9653 (zero checksum). It is not offered, so peers keep sending checksums.
- Multihoming, ECN, AUTH, ASCONF and path MTU discovery: one path with a fixed `mtu`.
- Priorities are told to the peer; streams are sent round robin.
- Incoming text is not checked to be UTF-8.
- A peer without RE-CONFIG cannot close channels; `close` answers `Unsupported`.
- Messages on a stream without a channel are dropped. Open negotiated channels before the peer sends on them.

## Tests

`pionc test packages/sctp`: 130 tests on a virtual clock and a simulated link.

- `codec_test.pion`: CRC-32C check values and packets of the test suites of Go `pion/sctp` and `sctp-proto`, among them
  handshakes captured from Chrome and mediasoup, every truncation of them and random bytes.
- `handshake_test.pion`, `transfer_test.pion`, `reassembly_test.pion`, `reset_test.pion`: the state machine, timers,
  windows, retransmission, reassembly, partial reliability and stream resets.
- `data_channel_test.pion`: DCEP, PPIDs, IDs by DTLS role, closing and backpressure.
- `wasm_smoke/four_modes.sh` compares events and the SHA-256 of all packets in Native and Wasm32, debug and release.
  `thread_smoke` shares events with 8 threads.

`interop/run.sh` runs this package against the SCTP implementations of the browsers on one virtual clock: dcSCTP 0.1.18
(Chromium) and, with `USRSCTP_DIR` set to its sources at `c8aebc95`, usrsctp (Firefox). Each goes through 18 scenarios:
handshakes from either side and crossed, with and without interleaving, 0, 3 and 10% loss. A scenario opens channels
from both sides, sends messages up to 256 KiB and unreliable ones, closes the channels, opens them again, stays idle
and shuts down.

## Benchmark

`python3 -B packages/sctp/bench/bench_compare.py --out-dir <dir>` compares with
[`sctp-proto`](https://crates.io/crates/sctp-proto), the Sans-IO descendant of `webrtc-rs/sctp`. Two associations in one
process exchange messages over a link of 10 virtual milliseconds, and every message is compared with what was sent.
`crc` is the checksum alone.

<!-- docs:begin:sctp -->
Linux x86_64, AMD Ryzen 7 7745HX, pinned to one logical CPU of a shared machine. Pion is `pionc build --release` at `ad7ef8e3`, Rust 1.100.1 with LTO, sctp-proto 0.11.0. 1 warmup and 11 interleaved rounds; medians with 95% bootstrap intervals. Both programs print the same counters and checksum of the received data.

| Workload | | Median (ms) | 95% CI | MB/s | Peak RSS (MiB) | Time vs Pion | 95% CI |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `crc` | pion | 625.5 | 592.7–647.7 | 3837 | 1.96 | 1.00x |  |
| `crc` | sctp-proto | 491.9 | 469.3–544.9 | 4879 | 2.14 | 0.79x | 0.77–0.86 |
| `bulk` | pion | 918.1 | 884.9–1101.3 | 1142 | 2.82 | 1.00x |  |
| `bulk` | sctp-proto | 1389.1 | 1161.7–1557.5 | 755 | 6.45 | 1.51x | 1.26–1.58 |
| `small` | pion | 815.6 | 799.7–908.5 | 368 | 1.91 | 1.00x |  |
| `small` | sctp-proto | 3124.7 | 3049.5–3940.7 | 96 | 3.67 | 3.83x | 3.66–4.34 |
| `lossy` | pion | 247.0 | 234.1–255.1 | 1061 | 2.82 | 1.00x |  |
| `lossy` | sctp-proto | 362.0 | 342.4–390.5 | 724 | 7.69 | 1.47x | 1.39–1.58 |

- `crc`: CRC-32C of 2,000,000 packets of 1200 bytes. Output `sha256:9497996832c6e548c035476c9b88e9cebc39797cf91b250e8147fb88bec3c095`.
- `bulk`: 16,000 messages of 64 KiB. Output `sha256:149138bda41a0487556343c5a5494a835faad26ad892b29ba870d66e02d61084`.
- `small`: 3,000,000 messages of 100 bytes. Output `sha256:e648a9d2e272ba0686693323d2366b7536942165e0e335fc2625e5bc97f68309`.
- `lossy`: 4,000 messages of 64 KiB, every 50th packet lost. Output `sha256:36f78d48001144ee85d80e6daa97c8c885e709bd70e4f8c03046fdb2779fe605`.
<!-- docs:end:sctp -->
