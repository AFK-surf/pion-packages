import { readFileSync, writeFileSync } from "node:fs";
import { createHash } from "node:crypto";

const [wasmPath, pdfPath, pageStr, pxStr, outRgba] = process.argv.slice(2);
const page = Number(pageStr);
const px = Number(pxStr);
const wasmBytes = readFileSync(wasmPath);
const pdf = readFileSync(pdfPath);
const mod = new WebAssembly.Module(wasmBytes);
const exp = new WebAssembly.Instance(mod, {}).exports;

function call(opcode, payload) {
  const total = 1 + payload.byteLength;
  const inPtr = exp.prepare(total >>> 0) >>> 0;
  const memIn = new Uint8Array(exp.memory.buffer, inPtr, total);
  memIn[0] = opcode;
  memIn.set(payload, 1);
  const outLen = exp.invoke() >>> 0;
  const outPtr = exp.output_ptr() >>> 0;
  const frame = new Uint8Array(exp.memory.buffer, outPtr, outLen);
  if (frame[0] !== 1) throw new Error(new TextDecoder().decode(frame.subarray(1)));
  return frame;
}

call(1, pdf);
exp.probe_reset();
const req = new Uint8Array(8);
const dv = new DataView(req.buffer);
dv.setUint32(0, page, true);
dv.setUint32(4, px, true);
const frame = call(2, req);
const fv = new DataView(frame.buffer, frame.byteOffset, frame.byteLength);
const w = fv.getUint32(1, true);
const h = fv.getUint32(5, true);
const rgba = frame.slice(17, 17 + w * h * 4);
writeFileSync(outRgba, rgba);
const sha = createHash("sha256").update(rgba).digest("hex");
const slots = [];
for (let i = 0; i < 5; i++) {
  const hlo = BigInt(exp.probe_slot_lo(i * 2) >>> 0);
  const hhi = BigInt(exp.probe_slot_hi(i * 2) >>> 0);
  const hash = ((hhi << 32n) | hlo).toString(16).padStart(16, "0");
  const nlo = BigInt(exp.probe_slot_lo(i * 2 + 1) >>> 0);
  const nhi = BigInt(exp.probe_slot_hi(i * 2 + 1) >>> 0);
  const cnt = ((nhi << 32n) | nlo).toString();
  slots.push(`${hash}:${cnt}`);
}
process.stdout.write(`${w}\t${h}\t${sha}\t${slots.join("\t")}\n`);
