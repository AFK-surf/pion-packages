# netstack

A pure Pion user-space IPv4/IPv6 stack. It terminates TCP and UDP captured by a TUN adapter while preserving the original destination, and originates connections or datagrams from a caller-selected virtual source address. The driver supplies IP packets, a monotonic millisecond clock and an unpredictable key. The library uses no I/O capabilities.

## Driving the stack

- Construct a `NetStack` with `Config::default()` or explicit limits and a per-instance 16–64 byte secret from the host's secure random source.
- Deliver each complete incoming IP packet with `input_packet(packet, now_ms)`. Call `poll(now_ms)` after input, connection or write requests, after reading frees receive space, and periodically while idle to drive timeouts. Inject every returned `NetEffect::Transmit(packet)` into the appropriate link. A poll emits at most 64 packets.
- For passive TCP, use `accept()` after the handshake. `AcceptedStream.flow.local` is the original destination and `flow.remote` is the original sender. For active TCP, `connect(flow, now_ms)` starts the handshake with the supplied source port. `tcp_info(handle)` reports state and recovery counters.
- `write` reports the byte count copied into the send ring, including zero for temporary backpressure. `read` distinguishes available data, pending data, orderly EOF, reset, and an expired handle. `shutdown_write` queues FIN behind existing writes while allowing incoming data. `abort` queues RST and releases the tuple, or returns backpressure if the control queue is full.
- `open_udp` provides an active datagram handle. `receive_udp` returns a packet's endpoints and session handle for replies. `send_udp` queues one complete datagram. Both queues pause at the high-water mark and resume at or below the low-water mark. `udp_stats` exposes their pressure and drop counters.

A stack belongs to one driver. Pass raw L3 packets with completed checksums, without a link-layer header or offload metadata. TCP and UDP have separate bounded tables with generation-checked handles. TCP allocates its byte rings only after the handshake. Config validation caps the aggregate TCP buffer/state budget at 24 MiB. UDP queues hold at most 256 datagrams each, with a maximum configured packet size of 9,000 bytes. Reassembly and SACK metadata have fixed per-flow caps. Callers own any `Bytes` they retain from reads and poll batches.

## Supported wire behavior

- The header codecs accept IPv4 options, IPv6 Hop-by-Hop and Destination Options, and IPv6 atomic fragments. They reject non-atomic fragments, IPv6 Routing headers, IPsec headers and jumbograms. The packet stack handles unicast.
- `parse_ip_view` decodes a byte range into reusable offsets without constructing address or payload objects. `write_ip_header_into` writes into existing storage. These functions, the checksum kernels and wrap-safe TCP sequence subtraction are marked `#verify`.
- ICMPv4 and ICMPv6 Echo Replies, plus IPv4 Fragmentation Needed and IPv6 Packet Too Big validation against outstanding TCP data. Accepted PMTU decreases resegment outstanding data. PMTU increases are left to the driver to handle by reopening the connection.
- TCP tracks the RFC 9293 connection states, including simultaneous opens and closes. It negotiates MSS, Window Scale and SACK, with bounded receive reassembly and selective retransmission. Recovery includes the RFC 6298 retransmission estimator and backoff, NewReno partial ACK handling, and zero-window probes. TCP timestamps and IP fragment reassembly are outside the supported wire behavior.

## Verification

Run the package's unit suite with `pionc test --only-pkg --json packages/netstack`. The virtual-clock test suite transfers 256 KiB through loss, duplication, reordering and latency and checks SHA-256 at both ends. It also covers control packet handling, half-close and the transport limits. `wasm_smoke` exercises a TCP exchange and a UDP datagram on the real Wasm32 runtime. `bench/run_bench.sh` compares loss-free raw IPv4 TCP transfer with smoltcp 0.12.0 using the repository README as application data.
