// The wasm32 side of the oracle: node run_oracle.mjs <oracle.wasm> <out-dir> <max> <font>...
// writes `<out-dir>/<name>.txt` per font, the text of `dump` in hint-oracle/src/lib.rs.
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { basename } from "node:path";

const [wasm, out, max, ...fonts] = process.argv.slice(2);
const module = new WebAssembly.Module(readFileSync(wasm));
mkdirSync(out, { recursive: true });
for (const font of fonts) {
  // A fresh instance per font, so that a trap cannot affect the next one.
  const { alloc, run, memory } = new WebAssembly.Instance(module, {}).exports;
  const data = readFileSync(font);
  let text;
  try {
    const ptr = alloc(data.length) >>> 0;
    new Uint8Array(memory.buffer, ptr, data.length).set(data);
    const packed = BigInt.asUintN(64, run(ptr, data.length, 0, Number(max), -1));
    text = Buffer.from(memory.buffer, Number(packed >> 32n), Number(packed & 0xffffffffn));
  } catch (error) {
    if (!(error instanceof WebAssembly.RuntimeError)) throw error;
    text = `trap ${error.message}\n`;
  }
  writeFileSync(`${out}/${basename(font)}.txt`, text);
}
