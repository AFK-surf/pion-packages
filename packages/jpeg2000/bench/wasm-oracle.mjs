import { readFile } from "node:fs/promises";
import { WASI } from "node:wasi";
import { dirname } from "node:path";

const [wasm, ...args] = process.argv.slice(2);
const wasi = new WASI({
  version: "preview1",
  args: [wasm, ...args],
  preopens: { [dirname(args[0])]: dirname(args[0]), [dirname(args[1])]: dirname(args[1]) },
  returnOnExit: true,
});
const module = await WebAssembly.compile(await readFile(wasm));
const instance = await WebAssembly.instantiate(module, wasi.getImportObject());
process.exitCode = wasi.start(instance);
