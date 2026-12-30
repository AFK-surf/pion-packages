import { readFileSync } from "node:fs";
import { createHash } from "node:crypto";

const [wasm, pdfPath, page] = process.argv.slice(2);
const { instance: { exports: e } } = await WebAssembly.instantiate(readFileSync(wasm), {});
const pdf = readFileSync(pdfPath);
const ptr = e.alloc_pdf(pdf.length);
new Uint8Array(e.memory.buffer, ptr, pdf.length).set(pdf);
const len = e.capture_images(Number(page));
if (!len) throw Error("Hayro failed to open PDF or resolve page");
const buf = Buffer.from(e.memory.buffer, e.samples_ptr(), len);
let offset = 0;
function word() {
  const n = buf.readUInt32LE(offset);
  offset += 4;
  return n;
}
function plane(asRgb = false) {
  const width = word(), height = word(), channels = word(), len = word();
  const data = buf.subarray(offset, offset + len);
  offset += len;
  if (channels === 0) return "-";
  let pixels = data;
  if (asRgb && channels === 1) {
    pixels = Buffer.alloc(data.length * 3);
    for (let i = 0; i < data.length; i++) pixels.fill(data[i], i * 3, i * 3 + 3);
  }
  return [width, height, createHash("sha256").update(pixels).digest("hex")].join(":");
}
const count = word();
for (let i = 0; i < count; i++) {
  const kind = word();
  const rgb = kind === 2 ? plane(true) : "-";
  const alpha = kind ? plane() : "-";
  console.log(i, kind, rgb, alpha);
}
if (offset !== len) throw Error("Bad Hayro sample frame");
