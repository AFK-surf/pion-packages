#!/usr/bin/env node
// Folio W0 Rust oracle (wasm32 side). Runs the product worker wasm under Node
// through ABI v1 (the same calls as the browser worker: prepare / invoke /
// output_ptr) and prints the same lines as the native CLI in src/main.rs.
//
//   node run_wasm.mjs <pdf-worker.wasm> [--px N] [--pages A-B|A-|A] [--timing] [--repeat N] <file.pdf>
//
// Each page line is written to stdout as soon as the page is done, so a crash
// on a later page keeps the earlier lines. A wasm trap is reported as
// `error:trap` for that page; the module is then instantiated again and the
// document reopened so later pages still run, and the process exits with
// status 3 after the last page. Any other failure exits non-zero as well.
//
// `--timing` writes to stderr (wall time in ns unless noted):
//   timing <sha> compile      -    0    ns   new WebAssembly.Module (no code cache)
//   timing <sha> instantiate  -    0    ns   new WebAssembly.Instance
//   timing <sha> copy_in      -    0    ns   prepare + copying the document into wasm memory
//   timing <sha> open         -    0    ns   invoke of the open request
//   timing <sha> render       page iter ns   invoke of a render request
//   timing <sha> copy         page iter ns   copying the RGBA frame out of wasm memory (as the worker does)
//   timing <sha> memory_pages page iter N    wasm linear memory size in 64 KiB pages after that render
// Memory never shrinks, so the last `memory_pages` value is the high-water mark.
// `--repeat N` renders the page range N times in the one instance (iter 0 is cold).
// Every iteration is checked: a render whose outcome (status, size) differs from
// iteration 0 ends the run with a message naming the page and the iteration and
// exit status 4. Page phases are reported for successful renders only.
import { createHash } from "node:crypto";
import { readFileSync, writeSync } from "node:fs";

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

const wasmBytes = readFileSync(positional[0]);
const pdf = readFileSync(positional[1]);
const sha = (bytes) => createHash("sha256").update(bytes).digest("hex");
const fileSha = sha(pdf);
const now = () => process.hrtime.bigint();
const atLeast1 = (ns) => (ns > 0n ? ns : 1n);
const note = (kind, page, iter, value) => {
  if (timing) writeSync(2, `timing\t${fileSha}\t${kind}\t${page}\t${iter}\t${value}\n`);
};
// One line per page, written at once: a later crash cannot lose it.
const emit = (line) => writeSync(1, line + "\n");

let started = now();
const module = new WebAssembly.Module(wasmBytes);
note("compile", "-", 0, atLeast1(now() - started));

let exp = null;
function instantiate() {
  exp = new WebAssembly.Instance(module, {}).exports;
  if (exp.abi_version() >>> 0 !== 1) throw new Error("unexpected worker ABI version");
}

// Phase times of the most recent call, also when it ended in a worker error.
let lastCall = { copyIn: 1n, invoke: 1n };

// Returns { frame, copyIn, invoke }: the response view and the two phase times.
function call(opcode, payload) {
  const total = 1 + payload.byteLength;
  const t0 = now();
  const inPtr = exp.prepare(total >>> 0) >>> 0;
  if (!inPtr) throw new Error("request too large");
  const memIn = new Uint8Array(exp.memory.buffer, inPtr, total);
  memIn[0] = opcode;
  memIn.set(payload, 1);
  const t1 = now();
  const outLen = exp.invoke() >>> 0;
  const t2 = now();
  const outPtr = exp.output_ptr() >>> 0;
  const frame = new Uint8Array(exp.memory.buffer, outPtr, outLen);
  lastCall = { copyIn: atLeast1(t1 - t0), invoke: atLeast1(t2 - t1) };
  if (outLen < 1) throw new Error("empty pdf worker response");
  if (frame[0] !== 1) throw new Error(new TextDecoder().decode(frame.subarray(1)) || "pdf worker error");
  return { frame, ...lastCall };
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

function open(report) {
  const t0 = now();
  instantiate();
  if (report) note("instantiate", "-", 0, atLeast1(now() - t0));
  try {
    const { frame } = call(OPCODE_OPEN, pdf);
    return new DataView(frame.buffer, frame.byteOffset, frame.byteLength).getUint32(1, true);
  } finally {
    // The document phases are reported whether the open succeeded or not.
    if (report) {
      note("copy_in", "-", 0, lastCall.copyIn);
      note("open", "-", 0, lastCall.invoke);
    }
  }
}

const hex8 = (v) => v.toString(16).padStart(8, "0");
let count = 0;
let opened = true;
let trapped = false;
try {
  count = open(true);
} catch (err) {
  opened = false;
  emit(`${fileSha}\t-\t0\t0\t-\t-\t-\terror:${category(err)}`);
}

if (opened) {
  const end = count === 0 || first >= count ? first : Math.min(last, count - 1);
  // What iteration 0 produced for each page: every later iteration must produce the same.
  const cold = new Map();
  for (let iter = 0; iter < repeat; iter++) {
    for (let page = first; page <= end; page++) {
      const req = new Uint8Array(8);
      const dv = new DataView(req.buffer);
      dv.setUint32(0, page, true);
      dv.setUint32(4, px, true);
      let line = null;
      let outcome = null;
      try {
        const { frame, invoke } = call(OPCODE_RENDER, req);
        const fv = new DataView(frame.buffer, frame.byteOffset, frame.byteLength);
        const w = fv.getUint32(1, true);
        const h = fv.getUint32(5, true);
        outcome = `ok ${w}x${h} ${frame.byteLength} bytes`;
        if (iter === 0 || cold.get(page) === outcome) {
          // Page phases are reported for successful renders only.
          note("render", page, iter, invoke);
          const t0 = now();
          const rgba = frame.slice(17, 17 + w * h * 4);
          note("copy", page, iter, atLeast1(now() - t0));
          note("memory_pages", page, iter, exp.memory.buffer.byteLength / 65536);
          if (iter === 0) {
            line = `${fileSha}\t${page}\t${w}\t${h}\t${hex8(fv.getUint32(9, true))}\t${hex8(fv.getUint32(13, true))}\t${sha(rgba)}\tok`;
          }
        }
      } catch (err) {
        const cat = category(err);
        outcome = `error:${cat}`;
        if (iter === 0 || cold.get(page) === outcome) {
          note("memory_pages", page, iter, exp.memory.buffer.byteLength / 65536);
        }
        if (iter === 0) line = `${fileSha}\t${page}\t0\t0\t-\t-\t-\terror:${cat}`;
        if (cat === "trap") {
          trapped = true;
          // The instance may be poisoned: start over with a new one (not timed).
          try {
            open(false);
          } catch {
            // The next render reports the failure again.
          }
        }
      }
      if (iter === 0) {
        cold.set(page, outcome);
      } else if (cold.get(page) !== outcome) {
        writeSync(2, `run_wasm.mjs: page ${page} iteration ${iter}: ${outcome}, but iteration 0 was ${cold.get(page)}\n`);
        process.exit(4);
      }
      if (line !== null) emit(line);
    }
  }
}
process.exitCode = trapped ? 3 : 0;
