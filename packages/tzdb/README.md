# `tzdb` — the IANA Time Zone Database, embedded

The package embeds the default IANA time zone database as TZif files. It supports Native
and Wasm32 with zero runtime dependencies, no `World` and no mutable globals. Feed the
bytes to `time::TimeZone::from_tzif` on systems without `/usr/share/zoneinfo`, including
Wasm, containers and Windows. [IANA time zone database](https://www.iana.org/time-zones)
· [TZif specification (RFC 9636)](https://www.rfc-editor.org/rfc/rfc9636.html)

| | |
| --- | --- |
| Release | tzdata `2026f` (`version()`) |
| Names | 598 (345 Zones including `Factory`, and 253 Links including `backward`) |
| Data | 345 distinct `zic -b slim` TZif files, 207,069 bytes; with index and names 225,845 bytes |
| Lookup | static hash table, 1.34 probes per hit on average, no initialisation |

```pion
import "time"
import "tzdb"

let bytes = tzdb::get("Asia/Calcutta").unwrap()          // a Link: Asia/Kolkata's file
let zone = time::TimeZone::from_tzif("Asia/Calcutta", bytes).unwrap()
let z = zone.to_zoned(time::Timestamp::from_second(1767225600L).unwrap())
// z.to_string() == "2026-01-01T05:30:00+05:30[Asia/Calcutta]"
```

- `get(name) -> Option[Bytes]`: the TZif file of a Zone or Link, exact and case-sensitive,
  as a fresh copy (the caller may change it).
- `get_ignore_ascii_case(name) -> Option[(String, Bytes)]`: the same ignoring ASCII case,
  with the name as the database spells it (`"us/eastern"` gives `"US/Eastern"`).
- `canonical_name(name) -> Option[String]`: the Zone a Link points to (`"US/Eastern"` gives
  `"America/New_York"`, `"UTC"` gives `"Etc/UTC"`); a Zone gives itself.
- `available() -> Array[String]` (sorted by bytes), `count() -> Int`, `version() -> String`.

## Lookup in 0.1.1

Both lookup modes use the same 2,048-slot linear-probing table. The hash samples
four bytes and the length. Each candidate must match the entire input, with only
ASCII letters allowed to differ in case for `get_ignore_ascii_case`. Across the
598 names the longest successful search takes six probes. The table replaces
the old sorted case-insensitive index and adds 2,900 bytes to `tzdb.bin`.

## Data

`tools/gen_tzdb.py` downloads `tzdata2026f.tar.gz` and `tzcode2026f.tar.gz` from
data.iana.org (pinned SHA-256), builds that release's `zic`, and compiles `make`'s default
data set (`africa` … `southamerica`, `etcetera`, `factory`, `backward`; *main* form, no
`backzone`) with `zic -b slim`. Identical files are stored once; a Link shares its Zone's
file. `python3 packages/tzdb/tools/gen_tzdb.py --check` regenerates everything in a
temporary directory and fails if a committed file differs. Only `data/tzdb.bin`,
`src/table.pion` and `ref_data_test.pion` are committed, never the tarballs or zic's
output tree.

- *Main* form keeps negative DST (`Europe/Dublin` winter is `GMT` with `isdst=1`),
  as Debian, CPython `zoneinfo` and the reference `zic` install do. jiff-tzdb 1.0.0
  embeds the *rearguard* form, so 7 of its 598 files differ (`Europe/Dublin`, `Eire`,
  `Africa/Windhoek`, `Africa/Casablanca`, `Africa/El_Aaiun`, `Europe/Prague`,
  `Europe/Bratislava`); at three-day samples from 1800 to 2100, offsets and abbreviations
  agree and DST flags differ.
- Slim files carry transitions until the POSIX TZ footer takes over (for example 2007 for
  `America/New_York`); a reader must evaluate the footer for later instants, as
  `time::TimeZone` does.
- Compression was measured and not used: `data/tzdb.bin` gzips to about 50 KB, but
  decoding needs `flate`, either on every `get` or into a cache (a mutable global).
  Wasm32 modules are usually served compressed anyway (see sizes below).

## Tests

- `tzdb_test.pion`: names sorted and unique, every Link resolves to its Zone's bytes,
  `backward` aliases (`Asia/Calcutta`, `US/Eastern`, `UTC`, `Zulu`, `GB`, …), ASCII case
  folding, 27 malformed or unknown names, copies are independent.
- `zones_test.pion`: all 598 names parse with `time::TimeZone::from_tzif`; 106 transition
  points from `zdump -v` (`America/New_York` 1883–2100, `Asia/Tokyo`, `Australia/Lord_Howe`
  half-hour DST, `Europe/London` British Standard Time, `Pacific/Apia` skipping 2011-12-30,
  `Europe/Dublin` negative DST, `America/Nuuk`, `Antarctica/Troll`, …); gaps and folds with
  each `Disambiguation`; the footer past 2037 up to 2200.
- `reference_test.pion`: every name against CPython `zoneinfo` reading `zic -b fat` of the
  same release. Both sides sample `(utoff, isdst, abbrev)` weekly from 1800 to 2100 and at
  every slim transition, bisect each change to the second, and hash the 63,913 transitions
  they find. All 598 digests match.
- `wasm_smoke/` (Native and Wasm32 print the same checksum line), `thread_smoke/` (8 threads
  looking up every name at once), `size_probe/`.

## Size

Run `sh packages/tzdb/size_probe/measure.sh` to compare one `get` of a name from argv
with a hello world that reads the same argument. These figures use `--release` on
Linux x86_64 with pion `4dead7c2`.

| | hello | size_probe | added |
| --- | ---: | ---: | ---: |
| Native binary | 26,472 B | 252,904 B | +226,432 B |
| Native `.rodata` | 928 B | 227,456 B | +226,528 B |
| Wasm32 | 7,200 B | 218,793 B | +211,593 B |
| Wasm32, `gzip -9n` | 3,137 B | 67,444 B | +64,307 B |

Linking a lookup function includes the whole data blob.

## Benchmark

`sh packages/tzdb/bench/run_bench.sh 2000` compares against Rust jiff-tzdb 1.0.0 with
the same tzdata release. [Benchmark results](../../BENCHMARKS.md#tzdb-v011-vs-jiff-tzdb-100)
