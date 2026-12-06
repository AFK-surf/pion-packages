// Runs a Pion wasm32 program (folio-cli.wasm) like `node pion_wasm_rt.mjs prog.wasm args...`, and records the
// compile and instantiate times and the final linear memory size in FOLIO_WASM_STATS (one line appended).
import fs from "node:fs";
const rtPath = process.env.PION_WASM_RT;
const { createPionRuntime } = await import(rtPath);
const wasmPath = process.argv[2];
const args = process.argv.slice(2);
const bytes = fs.readFileSync(wasmPath);
const t0 = process.hrtime.bigint();
const mod = new WebAssembly.Module(bytes);
const t1 = process.hrtime.bigint();
const rt = createPionRuntime({ args, wasmBytes: bytes, fs });
const inst = new WebAssembly.Instance(mod, rt.imports);
const t2 = process.hrtime.bigint();
rt.bindExports(inst.exports);
const main = inst.exports.main || inst.exports._start || inst.exports.pion_main;
let rc = 0;
try {
  rc = main(args.length | 0, 0n);
} finally {
  rt.flushProfile();
}
const t3 = process.hrtime.bigint();
if (process.env.FOLIO_WASM_STATS) {
  const pages = inst.exports.memory.buffer.byteLength / 65536;
  fs.appendFileSync(process.env.FOLIO_WASM_STATS,
    `compile_ns ${t1 - t0} instantiate_ns ${t2 - t1} run_ns ${t3 - t2} memory_pages ${pages} args ${args.slice(1).join(" ")}\n`);
}
process.exitCode = typeof rc === "number" ? rc : 0;
