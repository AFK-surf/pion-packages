# geodata

Pure-Pion, zero-`World`, Wasm32-compatible GeoIP/GeoSite binary pack (`.tgeo` v2), Mihomo MRS v1 rule-set decoder, and Clash rule/proxy provider parser.

## Features

- **Zero-expansion GeoPack (`.tgeo` v2)**:
  - `GeoPack::open(input)` copies `input` into an owned immutable `Bytes` snapshot before validating bounds, UTF-8 (deduplicated per `(off, len)` span under a `data_end + 1 MiB` cumulative UTF-8 scan budget), interval sortedness, and whole-pack SHA3-384 digest — safe even if the caller mutates `input` afterward.
  - `GeoPack::open_borrowed(data)` runs the identical validation zero-copy without copying `data`, for memory-constrained environments (such as read-only `mmap` buffers in iOS `NEPacketTunnelProvider`). Callers using `open_borrowed` must guarantee `data` remains immutable for the lifetime of the `GeoPack`.
  - `GeoPack::open_geoip_borrowed(data, verify_digest~ : Bool = true)` validates only the 32-byte header and GeoIP tables zero-copy (skipping GeoSite string-table validation and `checked_spans` allocation; `is_geoip_only()` returns `true` and GeoSite queries safely return empty / `Err(GeoError::UnknownCategory(_))`). Setting `verify_digest=false` skips the trailing 48-byte SHA3-384 digest scan and **must only be used for code-signed, integrity-protected read-only app bundles** (never for untrusted or user-downloaded packs).
  - Binary-search `lookup_v4` / `lookup_v6`, zero-allocation `reverse_lookup_v4(ip, alpha2_only~ : Bool = false)` / `reverse_lookup_v6(hi, lo, alpha2_only~ : Bool = false)` (returns the first sorted matching code `Option[String]`; set `alpha2_only=true` to pre-filter to 2-byte ASCII uppercase ISO alpha-2 country codes before scanning interval slices so buckets like `"CLOUDFLARE"` / `"GOOGLE"` / `"PRIVATE"` cannot shadow country codes), lossless CIDR export, exact literal `@attr` GeoSite extraction (`extract_geosite`, `extract_geosite_spec`) that filters attributes zero-copy before applying the `16 MiB` matched output byte cap, pack construction (`build_geopack`), and minimal subset slicing (`slice_geopack`).
- **Zero-expansion AsnPack (`.tasn` v1)**:
  - Compact self-proving transition-point table (`8 B/rec` IPv4 `(start_u32, asn_u32)`, `20 B/rec` IPv6 `(start_hi, start_lo, asn_u32)`, `asn = 0U` for unassigned holes, `<= 1024 B` UTF-8 provenance, trailing 48B SHA3-384 digest, `<= 24 MiB` total size).
  - `AsnPack::open(input, verify_digest~ : Bool = true)` copies `input` into an owned immutable snapshot; `AsnPack::open_borrowed(data, verify_digest~ : Bool = true)` opens zero-copy over an immutable buffer (e.g. read-only `mmap`). Both always validate strict gapless canonical section layout (`v4_off == 32`, `v4_end == v6_off`, `v6_end == prov_off`, `prov_end == data_end`) with `Int64` offset arithmetic, zero-heap `O(N)` strict monotonic transition order, and provenance UTF-8; `verify_digest=false` skips only the trailing SHA3-384 digest scan (for code-signed, integrity-protected read-only bundles).
  - `build_asnpack(provenance, v4, v6)` validates non-overlapping `start <= end` non-zero ASN ranges, merges adjacent same-ASN ranges, inserts `asn = 0U` hole/tail transition points, and signs with SHA3-384.
  - Zero-allocation `O(log N)` `upper_bound` lookups (`lookup_v4`, `lookup_v6`, returning `0U` on miss), plus `provenance()`, `v4_count()`, `v6_count()`.
- **Mihomo MRS v1 decoder**: `decode_mrs` decodes Zstandard-compressed MRS v1 domain and IP-CIDR rule-sets with bounded expansion limits.
- **Clash providers**: `parse_rule_provider` (delegating IPv4/IPv6/CIDR validation including RFC 4291 §2.2 mixed IPv6 notation to `netaddr`), `parse_proxy_provider`, and `scan_external_providers` for `yaml`, `text`, and `mrs` rule/proxy providers.
- **Zero-`World` & Wasm32**: Pure Sans-IO core, compatible with native targets and `wasm32`.

## Installation

```sh
pionc add geodata --registry https://github.com/AFK-surf/pion-packages.git
```

## Benchmark

Measured on `Linux x86_64` via `sh packages/geodata/bench/run_bench.sh` (`--warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 `8fa960ac74472825...` verified identical across all rounds) on a 244,856 B (239.1 KiB) `.tgeo` v2 pack (4,096 IPv4 intervals + 4,096 GeoSite entries; 25× `GeoPack::open` + 400,000 `lookup_v4` + 40× `extract_geosite_spec`):

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs Go) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` (`--release`) | 129.639 | 117.490 | 164.168 | 324.04 | 3.25 MiB | 0.60× |
| `go` (`go1.24.4`, `crypto/sha3`) | 77.543 | 68.430 | 86.812 | 193.83 | 6.91 MiB | 1.00× |

## License

MIT
