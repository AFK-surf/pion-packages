import { readFile } from "node:fs/promises";
import path from "node:path";
import { WASI } from "node:wasi";

const [binary, corpus, passes] = process.argv.slice(2);
if (!binary || !corpus || !passes) {
  console.error("usage: rust_wasm_bench.mjs <wasm> <corpus> <passes>");
  process.exit(1);
}

const fixture = path.resolve(corpus);
const wasi = new WASI({
  version: "preview1",
  args: ["texmath-rust-bench", "/corpus/" + path.basename(fixture), passes],
  preopens: { "/corpus": path.dirname(fixture) },
  returnOnExit: true,
});
const { instance } = await WebAssembly.instantiate(await readFile(binary), wasi.getImportObject());
process.exitCode = wasi.start(instance);
