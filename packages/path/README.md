# `path` — Pure-String Cross-Platform POSIX & Windows Path Manipulation

Zero-dependency, 100% pure-Pion, `World`-free cross-platform path manipulation package modeled on Node.js `path.posix` (`PathStyle::Posix`) and `path.win32` (`PathStyle::Win32`).

## License

`MIT`

## Public API

- `pub enum PathStyle { Posix, Win32 }` (`PathStyle::sep(self) -> String`)
- `join(style : PathStyle, parts : Array[String]) -> String`
- `resolve(style : PathStyle, parts : Array[String]) -> String` (pure-string right-to-left resolution, no ambient `cwd`)
- `normalize(style : PathStyle, path : String) -> String`
- `relative(style : PathStyle, from : String, to : String) -> String` (pure-string; for relative inputs, both `from` and `to` are interpreted against the same implicit base directory without an ambient `cwd` name)
- `dirname(style : PathStyle, path : String) -> String`
- `basename(style : PathStyle, path : String) -> String`
- `extname(style : PathStyle, path : String) -> String`
- `parse(style : PathStyle, path : String) -> ParsedPath` (`{ root, dir, base, ext, name }`)
- `format(style : PathStyle, parsed : ParsedPath) -> String`
- `is_absolute(style : PathStyle, path : String) -> Bool`
- `with_extension(style : PathStyle, path : String, ext : String) -> String`
- `relative_parts(style : PathStyle, path : String) -> Option[Array[String]]`

## Known Platform Edge Cases

- **Pure-string `resolve` / `relative` (no ambient `cwd`)**: Unlike `node:path`, `path` has zero `World` / filesystem dependencies. When all inputs to `resolve` are relative, it returns a normalized relative path rather than prepending `process.cwd()`; for `relative`, both relative arguments are interpreted against the same implicit base directory.
- **Win32 reserved device names (`CON:`, `COM1:`, `NUL:`, etc.) & `\\.\` / `\\?\` device namespaces**: `normalize` and `resolve` align with `node:path.win32` on bare reserved names (`CON:` → `.\CON:.`, `.\CON:` → `.\CON:`) and device namespace roots (`\\.\COM1`, `\\?\C:\foo\`), while exotic nested/stream combinations (e.g., `.\CON:foo` vs `CON:foo`) may differ subtly from Node's internal Windows kernel heuristics.

## Verification

- **Unit tests**: 7 / 7 test groups pass (`pionc test --only-pkg packages/path`), porting Node.js official `test/parallel/test-path-*.js` vectors (`join`, `normalize`, `resolve`, `relative`, `dirname`, `basename`, `extname`, `parse`/`format`, `isAbsolute`) plus edge cases for `..` overflow, UNC shares (including multi-separator server/share roots), `\\.\` & `\\?\` device namespaces, Windows reserved device names (`CON:`, `NUL:`, `COM1:`), drive letters, empty paths, repeated separators, and 4096+ byte paths with 250+ segments.
- **4-Mode `wasm_smoke`**: Native debug, Native release, Wasm32 debug (Node + `pion_wasm_rt.mjs`), and Wasm32 release produce byte-identical stdout (`211 B`, `sha256: ddb38a9381f504ebec1389d098cf9837fefa8db956df2002e4729f339e852427`).

## Benchmarks

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41, self-hosted)` (`--release`, `AFK-surf/pion@7a164387`) and Node.js (`node:path`) via `sh packages/path/bench/run_bench.sh` (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved, 32-bit unsigned FNV-1a checksum with zero JS `BigInt` and zero `Buffer.from`, mandatory stdout SHA-256 verification).

### Workload: Mixed POSIX + Windows path ops (`join`, `normalize`, `resolve`, `relative`, `dirname`, `basename`, `extname`, `parse`, `format`, 960,000 ops)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `node_path`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `node_path` (`node:path`) | 2688.426 | 2235.381 | 4688.544 | 2800.44 | 64.03 MiB | 1.00x (baseline) |
| `pion_path` | 1592.227 | 1362.267 | 1929.208 | 1658.57 | 1.64 MiB | **1.69x** |

- Verified stdout SHA-256 (`30 B`): `cc3aa20cd291114bfa85fbbb5fb7fdf1dc705ab1418ff40580868dbe58b4b604`
