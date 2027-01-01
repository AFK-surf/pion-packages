# `http_client` (`v0.1.0`)

Pure Pion, `World`-free, Sans-IO HTTP client core: a per-origin **connection pool** with
**HTTP/1.1 keep-alive** reuse and **HTTP/2 multiplexing**, built in layers on the
[`http1`](../http1) and [`http2`](../http2) codecs (the role `hyper`'s pool, `hyper-util`'s legacy
`Client` and `h2` play under `reqwest`). Redirects, timeouts, retries and backpressure are part of
the state machine; sockets, TLS and clocks are not. The same code runs on Native and Wasm32, and
an `HttpClient` can live on any thread (no shared mutable module state, `thread_smoke` 8 threads).

## Model

The driver owns transports and time. It pushes events in and pulls actions out:

| Driver → client | Meaning |
| --- | --- |
| `request(req, now_ms) -> Result[Int, ClientError]` | Admit a buffered request; validation errors and backpressure come back synchronously, otherwise the id ends with exactly one `Response` or `Error` action |
| `request_stream(req, now_ms) -> Result[Int, ClientError]` | Admit a streaming response request (default receive window 65,535 B); delivers `ResponseHead` → `ResponseData*` → `ResponseEnd` without buffering into `max_body_bytes` |
| `request_stream_with_window(req, recv_window, now_ms)` | Same as `request_stream` with an explicit HTTP/1.1 receive-window high-water mark |
| `request_streaming_body(req, streaming_response, now_ms)` | Admit a request whose body is fed incrementally via `send_body_chunk` (HTTP/1.1 chunked / HTTP/2 DATA) |
| `send_body_chunk(req_id, chunk, end_stream)` | Feed an incremental request body chunk (respects HTTP/2 send flow control); check `can_send_body` / `pending_upload_bytes` for send-side backpressure |
| `consume_window(req_id, bytes) -> Bool` | Return receive-window credit after consuming `ResponseData` (emits HTTP/2 stream + connection `WINDOW_UPDATE`, restores HTTP/1.1 `wants_recv`; also credits ended HTTP/2 streams' connection window) |
| `wants_recv(conn_id) -> Bool` | Whether the driver should keep reading from `conn_id` (`false` when an HTTP/1.1 streaming response hits its unconsumed high-water mark) |
| `cancel(req_id, now_ms) -> Bool` | Abort a queued or in-flight request (`Error(id, Canceled)`) |
| `on_connected(conn_id, alpn, now_ms)` | Transport up; `alpn == "h2"` selects HTTP/2, anything else HTTP/1.1 |
| `on_connect_failed(conn_id, err, now_ms)` | Connect failed; queued requests of that origin fail with `ConnectFailed(err)` when no other connection is left |
| `on_recv(conn_id, bytes, now_ms)` | Bytes read |
| `on_closed(conn_id, now_ms)` | Clean peer EOF (completes close-delimited HTTP/1.1 bodies) |
| `on_transport_error(conn_id, now_ms)` | Transport I/O error (always fails in-flight requests, including close-delimited HTTP/1.1 bodies) |
| `on_timeout(now_ms)` | Fire due timers; `next_timeout_ms()` is the exact next wake-up (idle expiry or request deadline) |

| Client → driver (`poll_action()` / `poll_stream_action()`) | Meaning |
| --- | --- |
| `Action::Connect(conn_id, Origin)` | Open a transport to `origin` (`Origin::is_tls()`: TLS with ALPN `h2`, `http/1.1`) |
| `Action::Send(conn_id, Bytes)` | Write bytes (one coalesced buffer per connection per call) |
| `Action::Close(conn_id)` | Close the transport (buffered bytes, e.g. a `GOAWAY`, are sent first) |
| `Action::Response(req_id, ClientResponse)` | Final buffered response after redirects |
| `Action::Error(req_id, ClientError)` | Buffered request failed |
| `StreamAction::ResponseHead(req_id, status, headers, content_length)` | Final response headers for a streaming request (after redirects) |
| `StreamAction::ResponseData(req_id, chunk)` | Incremental response body chunk for a streaming request |
| `StreamAction::ResponseEnd(req_id, trailers)` | Normal completion of a streaming response (truncation/reset always emits `StreamAction::Error`) |
| `StreamAction::Error(req_id, ClientError)` | Streaming request failed |

`PoolConfig` (`PoolConfig::default()` in parentheses): `max_idle_per_host` (32),
`max_conns_per_host` (8), `max_total_conns` (256), `idle_timeout_ms` (90 s),
`max_concurrent_h2_streams` (100), `max_redirects` (10), `max_header_bytes` (64 KiB),
`max_body_bytes` (16 MiB), `request_timeout_ms` (0 = off), `max_pending_requests` (65,536),
`max_retries` (1).

```pion
import "http_client"

let c = http_client::HttpClient::new(http_client::PoolConfig::default())
let id = match c.request(http_client::ClientRequest::get("https://api.example.com/v1/items"), now) {
  Ok(id) => id
  Err(e) => return fail(http_client::client_error_string(e))
}
while true {
  match c.poll_action() {
    Some(http_client::Action::Connect(conn, origin)) => start_connect(conn, origin)
    Some(http_client::Action::Send(conn, bytes)) => write_all(conn, bytes)
    Some(http_client::Action::Close(conn)) => close(conn)
    Some(http_client::Action::Response(req, resp)) => deliver(req, resp)
    Some(http_client::Action::Error(req, err)) => report(req, err)
    None => break
  }
}
// Then wait for socket readiness or c.next_timeout_ms(), and call on_recv / on_timeout ...
```

### Driving it with the standard library

Connection establishment is not re-implemented here. A thin `World` driver maps the actions onto
the Pion standard library:

- `Connect` → `std/dial::tcp_connect_timeout` (DNS, IPv4/IPv6 and RFC 8305 Happy Eyeballs are
  already in `std/dial`) for `http:`; for `https:` → `std/tls::tls_connect_with(w, host, port,
  TlsConfig::{ ..tls_config_default(), alpn: ["h2", "http/1.1"] })`, then
  `on_connected(conn, tls_alpn(tls), now)`.
- `Send` → `tcp_write_bytes_nb_result` / `tls_write_bytes`; readable sockets →
  `on_recv`; clean peer EOF → `on_closed`; transport I/O errors → `on_transport_error`.
- One `std/net::Poller` multiplexes every connection; its wait timeout is
  `next_timeout_ms() - now`.

## Behaviour

**Pool.** Connections are keyed by `Origin { scheme, host, port }` (WHATWG URL parsing via
[`url`](../url), IDNA hosts in ASCII form). Requests queue per origin and are dispatched FIFO: an
HTTP/2 connection with a free stream slot first, else the most recently used idle HTTP/1.1
connection, else a new connection within `max_conns_per_host` and `max_total_conns` (the
longest-idle connection of another origin is evicted to make room). Until ALPN has told the pool
whether an `https:` origin speaks HTTP/2 it opens one connection at a time; known HTTP/1.1
origins open up to one connection per queued request. A full pool means requests wait; more
than `max_pending_requests` admitted requests is `Err(Backpressure)`.

**HTTP/1.1.** One exchange per connection at a time (no pipelining). A connection returns to the
idle pool only when the response was completely and exactly framed: `Connection: close`,
HTTP/1.0, close-delimited bodies (no `Content-Length`, not chunked: completed by `on_closed`),
any byte beyond the framed response, unsolicited bytes on an idle connection, protocol errors,
cancellation and timeouts all close the connection instead. `HEAD`, 1xx (skipped), 204 and 304
carry no body; `101` is refused. Header and body limits are enforced while reading. A request
whose reused connection dies before the first response byte is retried once on a fresh
connection when its method is idempotent (RFC 9110 §9.2.2); a fresh connection is never retried.

**HTTP/2.** Requests become streams on the same connection up to
`min(max_concurrent_h2_streams, peer SETTINGS_MAX_CONCURRENT_STREAMS)` (100 before the peer's
SETTINGS arrive); the rest wait for a slot or a new connection within `max_conns_per_host`.
Request bodies respect connection and stream send windows (resumed on `WINDOW_UPDATE` and
`SETTINGS`); received DATA is credited back in batches and checked against the windows this
client advertised (a peer overrunning them gets `GOAWAY(FLOW_CONTROL_ERROR)`). Headers are
lower-cased, connection-specific fields are dropped, and `authorization`, `proxy-authorization`
and `cookie` are sent HPACK never-indexed. `PING` is answered, `SETTINGS` acknowledged,
push is disabled.

- `GOAWAY(last_stream_id)`: streams `<= last_stream_id` keep running; streams above it were not
  processed: idempotent requests move to a new connection (within `max_retries`), the others end
  with `Error(GoAway(code))`. The connection takes no new streams and closes once drained.
- `RST_STREAM` fails only its own request (`StreamReset(code)`); `REFUSED_STREAM` is retried
  (RFC 9113 §8.7). `cancel` sends `RST_STREAM(CANCEL)` and frames still arriving for that stream
  are ignored (HPACK state stays in sync; DATA credit is returned to the connection window).
- A connection error sends `GOAWAY` with the RFC 9113 §7 code and fails every stream on it.

**Redirects.** 301 / 302 / 303 / 307 / 308 with a `Location` are followed up to `max_redirects`
(`0` returns the 3xx). 303 turns any method but `HEAD` into `GET`; 301 and 302 turn `POST` into
`GET`; then the body and `Content-Type` / `-Encoding` / `-Language` / `-Location` are dropped.
307 / 308 keep method and body. A cross-origin hop (scheme, host or port changes, including
`https` → `http`) strips `Authorization`, `Proxy-Authorization` and `Cookie`. Revisiting the
same method and URL is `RedirectLoop(url)`; a non-`http(s)` or unparseable `Location` is
`InvalidRedirect`. The final URL and hop count are in `ClientResponse`.

**Validation.** Methods and header names must be RFC 9110 tokens; header values must not contain
CR, LF, NUL or other controls (HTAB excepted) or leading / trailing whitespace: header injection
is rejected before anything is queued. URLs must be absolute `http:` / `https:` URLs with a host
and without credentials. `Host`, `Content-Length` and `Transfer-Encoding` are owned by the client
(derived from the URL and body) and caller copies are ignored.

## Verification

- `pionc test packages/http_client`: **63 / 63** (`h1_test` 21 keep-alive / dirty-connection /
  idle / limit tests, `h2_test` 12 multiplexing / GOAWAY / RST / cancel / flow-control tests,
  `redirect_test` 10 redirect and validation tests, `adversarial_test` 20 hostile-peer tests:
  smuggled second response, duplicate `Content-Length`, obs-fold, truncated bodies, endless or
  fragmented `1xx` streams, server-initiated streams, flow-control overrun (also through DATA
  for canceled streams), DATA before response HEADERS, `REFUSED_STREAM` after a response began,
  split header blocks for canceled streams, oversized header blocks, retry budget).
  Red phase: the first 42 tests against API stubs failed 42 / 42 before the implementation
  landed; the 8 tests added in review failed against the previous implementation.
- HTTP/2 input is processed frame by frame (`decode_frame` + `Connection::receive_frame`), so
  every error is attributed to the exact frame that caused it, a header block is never decoded
  twice, and DATA is charged at its wire length (padding included) against the windows this
  client advertised.
- Native + Wasm32: `pionc test --target wasm32`, `wasm_smoke` (in-memory HTTP/1.1 + HTTP/2
  loopback session, 212 requests) prints the same line in all 4 modes (native / wasm32 ×
  debug / release; stdout SHA-256
  `65a5d353b22f2be6e0ffa4f399216c47ea7fc51d9a5061138a5797fc908970de`); `thread_smoke`: 8 threads ×
  6 rounds of independent sessions, `wrong=0`.

## Benchmarks

`sh packages/http_client/bench/run_bench.sh` (`N=100000` for the ≥ 100 ms runs) against Rust
`hyper 1.13.1` + `hyper-util 0.1.22` (legacy pooled `Client`; `h2 0.4.21` for HTTP/2) on a
single-threaded `tokio 1.54.2` runtime, `--release`. Both sides run client plus in-process server
over memory (Pion: `http_client` against `http1` / `http2` servers; Rust: hyper client against a
hyper server over `tokio::io::duplex`); every body is `ok:<path>` and stdout (count, bytes,
completion-order-independent digest) is byte-identical. Idle 12-vCPU Intel Xeon @ 2.20GHz Linux
x86_64 VM, `warmup=1`, `rounds=9`, strictly interleaved:

| Workload | `http_client` | `hyper` | Speedup | Peak RSS (Pion / Rust) |
| --- | ---: | ---: | ---: | ---: |
| HTTP/1.1 keep-alive pooled round trips, 10,000 sequential | 39.2 ms (3,924 ns/op) | 65.1 ms (6,514 ns/op) | **1.66x** | 2.88 / 3.25 MiB |
| same, 100,000 | 358.2 ms (3,582 ns/op) | 622.9 ms (6,229 ns/op) | **1.74x** | 4.88 / 3.38 MiB |
| HTTP/2, 100 concurrent streams on one connection, 10,000 | 63.5 ms (6,348 ns/op) | 114.4 ms (11,443 ns/op) | **1.80x** | 2.88 / 4.50 MiB |
| same, 100,000 | 593.7 ms (5,937 ns/op) | 1111.4 ms (11,114 ns/op) | **1.87x** | 3.00 / 4.50 MiB |

The 10,000-request runs are under 100 ms and are listed because they are the specified workload;
the 100,000 runs give the same ratios. The Rust time includes tokio task wake-ups and the
`duplex` pipe, the Pion driver loop calls the state machine directly: that scheduling cost is part
of what a Rust application pays through `reqwest` / `hyper`, so these ratios compare client stacks,
not protocol codecs (see `http1` / `http2` for those). Pion's peak RSS stays flat from 10,000 to
300,000 requests. Details: [`BENCHMARKS.md`](../../BENCHMARKS.md#http_client).
