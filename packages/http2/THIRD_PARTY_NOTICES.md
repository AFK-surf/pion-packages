# Third-Party Notices and Provenance (`packages/http2`)

- **License**: `MIT`
- **Provenance**: Clean-room pure-Pion implementation written from scratch with zero `World` dependency. No third-party, GPL, LGPL, AGPL, MPL, or copyleft protocol implementation source code was consulted or copied.

## Public Specifications Referenced

- **RFC 9113** — HTTP/2 (framing, stream state machine, flow control, SETTINGS, PUSH_PROMISE, header semantics)
- **RFC 7541** — HPACK: Header Compression for HTTP/2 (static table, Huffman coding, dynamic table size updates, never-indexed literals)
- **RFC 9218** — Extensible Prioritization Scheme for HTTP (`SETTINGS_NO_RFC7540_PRIORITIES = 0x9`)
- **RFC 8441** — Bootstrapping WebSockets with HTTP/2 (Extended `CONNECT` with `:protocol`)

## Browser HTTP/2 Wire-Fingerprint Presets (`src/browser_profile.pion`)

The wire-level presets in `BrowserProfile` are derived from publicly documented HTTP/2 client handshake observations (Akamai HTTP/2 fingerprint format `SETTINGS|WINDOW_UPDATE|PRIORITY|PSEUDO_HEADER_ORDER`):

| Profile | Target Versions | Initial `SETTINGS` (ID:Value, ordered) | Initial Conn `WINDOW_UPDATE` (Stream 0) | Pseudo-Header Order |
| --- | --- | --- | --- | --- |
| `Chromium` | Chrome / Chromium 131–136+ | `1:65536, 2:0, 4:6291456, 6:262144` | `15663105` (total 15 MiB = `15728640`) | `:method, :authority, :scheme, :path` (`m,a,s,p`) |
| `Firefox` | Firefox 133+ / 153+ | `1:65536, 2:0, 4:131072, 5:16384` | `12517377` (total 12 MiB = `12582912`) | `:method, :path, :authority, :scheme` (`m,p,a,s`) |
| `Safari` | Safari 18 / 26 | `2:0, 3:100, 4:2097152, 9:1` | `10420225` (total 10 MiB = `10485760`) | `:method, :scheme, :authority, :path` (`m,s,a,p`) |
