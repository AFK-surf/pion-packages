#!/usr/bin/env node
// Folio W0 Rust oracle (wasm32 side). Runs the product worker wasm under Node
// through ABI v1 (the same calls as the browser worker: prepare / invoke /
// output_ptr) and prints the same lines as the native CLI in src/main.rs.
//
//   node run_wasm.mjs <pdf-worker.wasm> [--px N] [--pages A-B|A-|A] [--timing] [--repeat N] <file.pdf>
//
// A wasm trap is reported as `error:trap` for that page; the module is then
// instantiated again and the document reopened so later pages still run.
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";

const OPCODE_OPEN = 1;
const OPCODE_RENDER = 2;

function usage() {
  process.stderr.write(
    "usage: run_wasm.mjs <pdf-worker.wasm> [--px N] [--pages A-B|A-|A] [--timing] [--repeat N] <file.pdf>\n",
  );
  process.exit(2);
}

const argv = process.argv.slice(2);
let px = 0;
let first = 0;
let last = Infinity;
let timing = false;
let repeat = 1;
const positional = [];
for (let i = 0; i < argv.length; i++) {
  const arg = argv[i];
  if (arg === "--px") px = Number(argv[++i]);
  else if (arg === "--repeat") repeat = Number(argv[++i]);
  else if (arg === "--timing") timing = true;
  else if (arg === "--pages") {
    const spec = String(argv[++i]);
    const dash = spec.indexOf("-");
    if (dash < 0) first = last = Number(spec);
    else {
      first = Number(spec.slice(0, dash));
      last = spec.slice(dash + 1) === "" ? Infinity : Number(spec.slice(dash + 1));
    }
  } else if (arg.startsWith("--")) usage();
  else positional.push(arg);
}
if (positional.length !== 2 || ![px, first, repeat].every(Number.isInteger) || !(first <= last)) usage();

const module = new WebAssembly.Module(readFileSync(positional[0]));
const pdf = readFileSync(positional[1]);
const sha = (bytes) => createHash("sha256").update(bytes).digest("hex");
const fileSha = sha(pdf);

let exp = null;
function instantiate() {
  exp = new WebAssembly.Instance(module, {}).exports;
  if (exp.abi_version() >>> 0 !== 1) throw new Error("unexpected worker ABI version");
}

function call(opcode, payload) {
  const total = 1 + payload.byteLength;
  const inPtr = exp.prepare(total >>> 0) >>> 0;
  if (!inPtr) throw new Error("request too large");
  const memIn = new Uint8Array(exp.memory.buffer, inPtr, total);
  memIn[0] = opcode;
  memIn.set(payload, 1);
  const outLen = exp.invoke() >>> 0;
  const outPtr = exp.output_ptr() >>> 0;
  const frame = new Uint8Array(exp.memory.buffer, outPtr, outLen);
  if (outLen < 1) throw new Error("empty pdf worker response");
  if (frame[0] !== 1) throw new Error(new TextDecoder().decode(frame.subarray(1)) || "pdf worker error");
  return frame;
}

function category(err) {
  if (err instanceof WebAssembly.RuntimeError || err instanceof RangeError) return "trap";
  const msg = err instanceof Error ? err.message : String(err);
  if (msg.startsWith("pdf open failed: ")) {
    return "open_failed:" + /^[A-Za-z0-9_]*/.exec(msg.slice("pdf open failed: ".length))[0];
  }
  if (msg.includes("out of range")) return "page_out_of_range";
  if (msg.includes("invalid pdf page dimensions")) return "invalid_dimensions";
  if (msg.includes("empty pdf input")) return "empty_input";
  if (msg.includes("request too large")) return "request_too_large";
  return "other";
}

function open() {
  instantiate();
  const frame = call(OPCODE_OPEN, pdf);
  return new DataView(frame.buffer, frame.byteOffset, frame.byteLength).getUint32(1, true);
}

const hex8 = (v) => v.toString(16).padStart(8, "0");
const lines = [];
const emit = (line) => {
  lines.push(line);
};

let count = 0;
let opened = true;
{
  const started = process.hrtime.bigint();
  try {
    count = open();
  } catch (err) {
    opened = false;
    emit(`${fileSha}\t-\t0\t0\t-\t-\t-\terror:${category(err)}`);
  }
  const ns = process.hrtime.bigint() - started;
  if (timing) process.stderr.write(`timing\t${fileSha}\topen\t-\t0\t${ns}\n`);
}

if (opened) {
  const end = count === 0 || first >= count ? first : Math.min(last, count - 1);
  for (let iter = 0; iter < repeat; iter++) {
    for (let page = first; page <= end; page++) {
      const req = new Uint8Array(8);
      const dv = new DataView(req.buffer);
      dv.setUint32(0, page, true);
      dv.setUint32(4, px, true);
      let frame = null;
      let failure = null;
      const started = process.hrtime.bigint();
      try {
        frame = call(OPCODE_RENDER, req);
      } catch (err) {
        failure = err;
      }
      const ns = process.hrtime.bigint() - started;
      if (timing) process.stderr.write(`timing\t${fileSha}\trender\t${page}\t${iter}\t${ns}\n`);
      if (failure && category(failure) === "trap") {
        // The instance may be poisoned: start over with a new one (not timed).
        try {
          open();
        } catch {
          // The next render reports the failure again.
        }
      }
      if (iter > 0) continue;
      if (failure) {
        emit(`${fileSha}\t${page}\t0\t0\t-\t-\t-\terror:${category(failure)}`);
        continue;
      }
      const fv = new DataView(frame.buffer, frame.byteOffset, frame.byteLength);
      const w = fv.getUint32(1, true);
      const h = fv.getUint32(5, true);
      const rgba = sha(frame.subarray(17, 17 + w * h * 4));
      emit(`${fileSha}\t${page}\t${w}\t${h}\t${hex8(fv.getUint32(9, true))}\t${hex8(fv.getUint32(13, true))}\t${rgba}\tok`);
    }
  }
}
process.stdout.write(lines.length ? lines.join("\n") + "\n" : "");
