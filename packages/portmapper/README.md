# `portmapper` — Sans-IO NAT-PMP, PCP and UPnP IGD port mapping

A pure Pion, I/O-free port mapping client modeled on the Rust [`portmapper`](https://crates.io/crates/portmapper) crate 0.19 (the one iroh 1.3.0 uses) and [`igd-next`](https://crates.io/crates/igd-next) 0.17 for UPnP. No `World`, no sockets, no clocks: the caller sends what `poll_transmit` returns, feeds answers back, and passes a millisecond clock. Works identically on Native and Wasm32.

## What is in it

- **NAT-PMP (RFC 6886)**: external address request/response (opcode 0 / 128), UDP and TCP mapping request/response (1, 2 / 129, 130), every result code (`Success`, `UnsupportedVersion`, `NotAuthorizedOrRefused`, `NetworkFailure`, `OutOfResources`, `UnsupportedOpcode`), strict lengths (12–16 bytes, mappings exactly 16), and the RFC 6886 §3.6 epoch check that detects a gateway reboot.
- **PCP (RFC 6887)**: 24-byte request header and 60-byte MAP request/response with the 96-bit nonce and IPv4-mapped IPv6 addresses, ANNOUNCE, the `THIRD_PARTY`, `PREFER_FAILURE` and `FILTER` options (length and prefix checks, unknown mandatory options rejected, unknown optional ones kept), every result code with its lifetime, and the RFC 6887 §9 fallback: a NAT-PMP `UnsupportedVersion` answer to a PCP request is reported as `NatPmpOnly`. (The upstream decoder panics on a MAP response that carries options; this one parses them.)
- **UPnP IGD**: the SSDP `M-SEARCH` (byte-identical to `igd-next`), search answers (`LOCATION`, `ST`, `USN`), device descriptions (the first `WANIPConnection:1/2` or `WANPPPConnection:1` service, depth-first like `igd-next`), service descriptions (`in` arguments per action), `GetExternalIPAddress`, `AddPortMapping`, `AddAnyPortMapping` and `DeletePortMapping` SOAP requests (byte-identical to `igd-next`, descriptions XML-escaped) with their HTTP framing, and SOAP answers and faults mapped to the `igd-next` error codes (605, 606, 714, 718, 724, 725, 728). XML is read by the `xml` package: DTDs are refused, so external entities (XXE) and entity expansion bombs never get in, and depth and node limits bound hostile documents.
- **`PortMapper`**: probes PCP (ANNOUNCE), NAT-PMP (external address) and UPnP (SSDP, description, service description) at once; trusts an answer for 10 minutes and a silence for 5 s; maps with PCP, else NAT-PMP, else UPnP (preferring the previous external port); falls back from PCP to NAT-PMP on a NAT-PMP-only gateway; checks answers (nonce, protocol, internal port, non-zero external port, IPv4); renews at half the lifetime (UPnP: 2 h lease, renewed after 1 h) and drops the mapping when the renewal does not come; retries failures with exponential backoff (1 s doubling up to 5 min); reports every external address change (including NAT-PMP announcements) as an event; releases mappings (lifetime 0, `DeletePortMapping`) on `deactivate` and on a local port change; retries UPnP port conflicts with new random ports.

## Quick start

```pion
import "portmapper"

let m = portmapper::PortMapper::new(portmapper::MapperConfig::default(), local_ip, gateway_ip, seed)
m.update_local_port(now, 41641)
while true {
  match m.poll_transmit() {
    Some(portmapper::Transmit::Udp(ip, port, bytes)) => udp_send(ip, port, bytes)
    Some(portmapper::Transmit::Http(id, ip, port, request)) => http_send(id, ip, port, request)
    None => break
  }
}
// m.handle_udp(now, from_ip, from_port, bytes) / m.handle_http(now, id, response)
// m.handle_timeout(now) at m.poll_timeout()
match m.poll_event() {
  Some(portmapper::MapperEvent::ExternalAddress(Some((ip, port)))) => announce(ip, port)
  _ => ()
}
```

## Tests

45 tests (`pionc test packages/portmapper`):

- `codec_test.pion`: the upstream request/response round trips (`test_encode_decode_*`, `test_decode_*`), the Tailscale PCP vector (`test_decode_known_response_vector`), RFC 6886 / RFC 6887 wire layouts, every result code, truncated, oversized and malformed packets, options (including a `0xffff` length), IPv4-mapped addresses.
- `upnp_test.pion` (+ `upnp_docs_test.pion`): the `igd-next` parsing tests (`test_parse_search_result_*`, `test_parse_device1..3`), service descriptions, SOAP requests byte-for-byte, SOAP answers and faults, XXE, entity bombs, malformed and 5,000-deep documents.
- `mapper_test.pion`: the state machine against simulated gateways: probing, priority, PCP → NAT-PMP fallback, renewal and expiry, backoff, stale and spoofed answers, external address changes, releases, UPnP conflicts.

`security_test.pion` covers the review findings: SSDP answers pointing at loopback, link-local, other hosts, `https://` or port 0 are ignored, `controlURL` / `SCPDURL` resolve to the same origin only, SOAP names the gateway's service type, NAT-PMP-only gateways switch PCP to NAT-PMP at once, failed renewals are retried, lifetime 0 is refused and tiny lifetimes renew after 1 s, NAT-PMP epoch resets trigger a new mapping.

`wasm_smoke` maps through simulated PCP, NAT-PMP and UPnP gateways and prints the SHA-256 of everything sent; `sh wasm_smoke/four_modes.sh` checks native/wasm32 × debug/release print the same bytes. `thread_smoke` shares decoded answers (immutable `Send` values) with 8 threads.

## Benchmark

`python3 bench/bench_compare.py` (Pion `--release` vs Rust `--release`, 1 warmup + 9 alternating rounds, identical stdout SHA-256): 100,000 rounds of a PCP MAP exchange (request, gateway decode, response, client decode and the checks of `pcp::Mapping::new`) and a NAT-PMP mapping exchange, and every 4th round an SSDP answer parse, an `AddPortMapping` SOAP request and a `GetExternalIPAddress` answer parse. The Rust side is the portmapper 0.19.3 protocol code and the igd-next 0.17.1 message and parsing code (`xmltree`, `url`), copied in `bench/rust/src/proto.rs` because those modules are private (with the test-only NAT-PMP encoder fixed to write TCP mappings as TCP).

Linux x86_64 (Intel Xeon @ 2.20 GHz, idle VM), `rustc 1.100.0`, `pionc` at `AFK-surf/pion@835e38ca`:

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Pion | 335.946 | 335.068 | 337.021 | 3359.46 | 2.12 MiB | 1.79x |
| Rust | 602.780 | 598.382 | 608.897 | 6027.80 | 2.25 MiB | 1.00x |

The workload mixes binary and XML work; the per-part split was not measured.

## Hardening

- The UPnP description is only fetched from the host that answered the search, never from unspecified, loopback, link-local, multicast or broadcast addresses; only `http://`; `controlURL` / `SCPDURL` must resolve to an origin-form path on that same host and port (relative URLs relative to the description); paths with spaces or control characters are refused.
- SOAP requests name the service type the gateway has (`WANIPConnection:1/2`, `WANPPPConnection:1`).
- PCP answers are matched with a constant-time nonce comparison; a lifetime of 0 is a refusal; renewals happen no sooner than 1 s; a failed renewal of a live mapping is retried with backoff until the mapping expires; the NAT-PMP epoch (RFC 6886 §3.6) is tracked and a reset triggers a new mapping.

## Scope

- No sockets, no gateway discovery from the routing table (the caller passes the local IP and the gateway), no IPv6 mappings, no PCP `PEER` opcode.
- PCP nonces and UPnP random ports come from a caller-seeded generator.
