// Same ABI v1 host for Folio and the Rust reference. Folio rejects partial renders.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const args = process.argv.slice(2);
const rustReference = args.includes("--rust-reference");
const [wasm, pdf = new URL("../bench/corpus/selfmade/cropbox_rotate_2page.pdf", import.meta.url)] =
  args.filter((arg) => arg !== "--rust-reference");
const module = new WebAssembly.Module(readFileSync(wasm));
assert.deepEqual(WebAssembly.Module.imports(module), []);

function newWorker() {
  const exp = new WebAssembly.Instance(module, {}).exports;
  assert.equal(exp.abi_version(), 1);
  function call(request) {
    const ptr = exp.prepare(request.length) >>> 0;
    assert.notEqual(ptr, 0);
    new Uint8Array(exp.memory.buffer, ptr, request.length).set(request);
    const length = exp.invoke() >>> 0;
    assert(length > 0);
    const response = new Uint8Array(exp.memory.buffer, exp.output_ptr() >>> 0, length).slice();
    return new DataView(response.buffer);
  }
  return { exp, call };
}

function renderRequest(page, maxPx) {
  const req = new Uint8Array(9);
  req[0] = 2;
  const view = new DataView(req.buffer);
  view.setUint32(1, page, true);
  view.setUint32(5, maxPx, true);
  return req;
}

function checkError(worker, req, pattern) {
  const reply = worker.call(req);
  assert.equal(reply.getUint8(0), 0);
  assert.match(new TextDecoder().decode(new Uint8Array(reply.buffer, 1)), pattern);
}

const worker = newWorker();
assert.equal(worker.exp.prepare(256 * 1024 * 1024 + 65), 0);
assert.equal(worker.exp.prepare(-1), 0);
checkError(worker, [], /^empty pdf worker request$/);
checkError(worker, [255], /^unknown pdf worker opcode: 255$/);
checkError(worker, [2], /^pdf render request needs page_index and max_px$/);
checkError(worker, renderRequest(0, 0), /^no pdf document is open$/);
checkError(worker, [1], /^empty pdf input$/);
const pdfBytes = readFileSync(pdf);
const openRequest = (bytes) => Buffer.concat([Buffer.from([1]), bytes]);
const input = openRequest(pdfBytes);
const opened = worker.call(input);
assert.equal(opened.getUint8(0), 1);
assert.equal(opened.getUint32(1, true), 2);
assert.equal(opened.byteLength, 21);
const sizes = Array.from({ length: 4 }, (_, n) => opened.getFloat32(5 + 4 * n, true));
assert.deepEqual(sizes, [200, 100, 80, 180]);

// Remove painting operators without moving any xref offsets or changing stream lengths.
const blankPdf = Buffer.from(pdfBytes.toString("latin1").replace(
  /(\nstream\n)([\s\S]*?)(\nendstream)/g,
  (_, begin, body, end) => begin + " ".repeat(body.length) + end,
), "latin1");
const blankWorker = newWorker();
assert.equal(blankWorker.call(openRequest(blankPdf)).getUint8(0), 1);
const blank = blankWorker.call(renderRequest(0, 400));
assert.equal(blank.getUint8(0), 1);
assert.equal(blank.byteLength, 17 + 400 * 200 * 4);
assert(new Uint8Array(blank.buffer, 17).every((byte) => byte === 255));

const vectorRequest = renderRequest(1, 360);
const vector = worker.call(vectorRequest);
assert.equal(vector.getUint8(0), 1);
assert.deepEqual([vector.getUint32(1, true), vector.getUint32(5, true)], [160, 360]);
assert.deepEqual([vector.getFloat32(9, true), vector.getFloat32(13, true)], sizes.slice(2, 4));
assert.equal(vector.byteLength, 17 + 160 * 360 * 4);
assert(new Uint8Array(vector.buffer, 17).some((byte) => byte !== 255));

const textRequest = renderRequest(0, 400);
if (rustReference) {
  assert.equal(worker.call(textRequest).getUint8(0), 1);
} else {
  checkError(worker, textRequest, /^partial:unsupported:.*\btext\b/);
}
assert.deepEqual(worker.call(vectorRequest).buffer, vector.buffer);
for (const [page, w, h] of [[0, 1, 0], [1, 0, 1]]) {
  const emptyRaster = worker.call(renderRequest(page, 1));
  assert.equal(emptyRaster.getUint8(0), 1);
  assert.deepEqual([emptyRaster.getUint32(1, true), emptyRaster.getUint32(5, true)], [w, h]);
  assert.equal(emptyRaster.byteLength, 17);
}

checkError(worker, [1, 110, 111], /^pdf open failed: /);
checkError(worker, renderRequest(2, 400), /^pdf page 2 out of range \(2\)$/);
checkError(worker, renderRequest(0xffffffff, 1), /^pdf page 4294967295 out of range \(2\)$/);
assert.deepEqual(worker.call(vectorRequest).buffer, vector.buffer);
assert.deepEqual(worker.call(renderRequest(1, 0)).buffer, worker.call(renderRequest(1, 1024)).buffer);
assert.deepEqual(worker.call(renderRequest(1, 4096)).buffer, worker.call(renderRequest(1, 0xffffffff)).buffer);
checkError(newWorker(), renderRequest(0, 400), /^no pdf document is open$/);
assert.deepEqual(worker.call(input).buffer, opened.buffer);

console.log("pdf-worker ABI v1 contract passed");
