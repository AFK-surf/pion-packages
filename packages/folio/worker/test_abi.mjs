// ABI v1 contract tests. Both the Rust reference and Folio accept this host.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const [wasm, pdf = new URL("../bench/corpus/selfmade/cropbox_rotate_2page.pdf", import.meta.url)] =
  process.argv.slice(2);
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
const input = Buffer.concat([Buffer.from([1]), readFileSync(pdf)]);
const opened = worker.call(input);
assert.equal(opened.getUint8(0), 1);
assert.equal(opened.getUint32(1, true), 2);
assert.equal(opened.byteLength, 21);
const sizes = Array.from({ length: 4 }, (_, n) => opened.getFloat32(5 + 4 * n, true));
assert.deepEqual(sizes, [200, 100, 80, 180]);

const page0 = worker.call(renderRequest(0, 400));
assert.equal(page0.getUint8(0), 1);
assert.deepEqual([page0.getUint32(1, true), page0.getUint32(5, true)], [400, 200]);
assert.deepEqual([page0.getFloat32(9, true), page0.getFloat32(13, true)], sizes.slice(0, 2));
assert.equal(page0.byteLength, 17 + 400 * 200 * 4);
for (const [page, w, h] of [[0, 1, 0], [1, 0, 1]]) {
  const emptyRaster = worker.call(renderRequest(page, 1));
  assert.equal(emptyRaster.getUint8(0), 1);
  assert.deepEqual([emptyRaster.getUint32(1, true), emptyRaster.getUint32(5, true)], [w, h]);
  assert.equal(emptyRaster.byteLength, 17);
}
assert(new Uint8Array(page0.buffer, 17).some((byte) => byte !== 255));

checkError(worker, [1, 110, 111], /^pdf open failed: /);
checkError(worker, renderRequest(2, 400), /^pdf page 2 out of range \(2\)$/);
checkError(worker, renderRequest(0xffffffff, 1), /^pdf page 4294967295 out of range \(2\)$/);
assert.deepEqual(worker.call(renderRequest(0, 400)).buffer, page0.buffer);
assert.deepEqual(worker.call(renderRequest(1, 0)).buffer, worker.call(renderRequest(1, 1024)).buffer);
assert.deepEqual(worker.call(renderRequest(1, 4096)).buffer, worker.call(renderRequest(1, 0xffffffff)).buffer);
checkError(newWorker(), renderRequest(0, 400), /^no pdf document is open$/);
assert.deepEqual(worker.call(input).buffer, opened.buffer);

console.log("pdf-worker ABI v1 contract passed");
