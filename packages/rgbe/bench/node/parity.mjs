// Regenerates the three.js r187 expectations hard-coded in rgbe_test.pion:
// conversion spot values and FNV-1a-64 digests of HDRLoader output for the
// generated flat and adaptive-RLE files (same LCG generators as the tests).
// Run with three@0.187.0 installed: node parity.mjs [out_dir]
import { HDRLoader } from 'three/addons/loaders/HDRLoader.js';
import { DataUtils, FloatType, HalfFloatType } from 'three';
import fs from 'fs';

function lcg(seed) {
  let s = seed >>> 0;
  return () => { s = (Math.imul(s, 1103515245) + 12345) >>> 0; return (s >>> 16) & 255; };
}
function header(w, h) {
  return Buffer.from(`#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y ${h} +X ${w}\n`, 'latin1');
}
function genFlat(w, h, seed) {
  const next = lcg(seed); const px = [];
  for (let i = 0; i < w * h; i++) {
    let r = next(), g = next(), b = next(); const e = next();
    if (r === 1 && g === 1 && b === 1) r = 0;
    if (i === 0 && r === 2) r = 3;
    px.push(r, g, b, e);
  }
  return Buffer.concat([header(w, h), Buffer.from(px)]);
}
function genRle(w, h, seed) {
  const next = lcg(seed); const out = [];
  for (let y = 0; y < h; y++) {
    out.push(2, 2, w >> 8, w & 255);
    for (let c = 0; c < 4; c++) {
      let j = 0;
      while (j < w) {
        const k = next();
        const val = () => c === 3 ? 96 + (next() % 64) : next();
        if (k & 1) {
          const n = 1 + (next() % Math.min(127, w - j));
          out.push(128 + n, val()); j += n;
        } else {
          const n = 1 + (next() % Math.min(128, w - j));
          out.push(n); for (let i = 0; i < n; i++) out.push(val()); j += n;
        }
      }
    }
  }
  return Buffer.concat([header(w, h), Buffer.from(out)]);
}
function fnv(u8) {
  let h = 0xcbf29ce484222325n; const p = 0x100000001b3n, m = (1n << 64n) - 1n;
  for (const b of u8) h = ((h ^ BigInt(b)) * p) & m;
  return h.toString(16).padStart(16, '0');
}
function parse(buf, type) {
  const l = new HDRLoader(); l.setDataType(type);
  const ab = buf.buffer.slice(buf.byteOffset, buf.byteOffset + buf.length);
  return l.parse(ab);
}
const files = { flat: genFlat(37, 11, 7), rle: genRle(300, 9, 42) };
for (const [k, f] of Object.entries(files)) {
  if (process.argv[2]) fs.writeFileSync(`${process.argv[2]}/${k}.hdr`, f);
  const a = parse(f, FloatType), b = parse(f, HalfFloatType);
  console.log(k, 'len', f.length, 'file', fnv(f), 'f32', fnv(new Uint8Array(a.data.buffer)), 'f16', fnv(new Uint8Array(b.data.buffer)));
}
// spot values
const spots = [[0,0],[1,0],[255,0],[128,128],[1,128],[255,128],[200,136],[255,255],[1,255],[77,100],[129,1],[255,143],[255,144],[128,145]];
for (const [m, e] of spots) {
  const px = Buffer.concat([header(1,1), Buffer.from([m, m, m, e])]);
  const a = parse(px, FloatType), b = parse(px, HalfFloatType);
  const bits = new Uint32Array(a.data.buffer)[0];
  console.log('spot', m, e, '0x' + bits.toString(16).padStart(8, '0'), '0x' + b.data[0].toString(16).padStart(4, '0'));
}
const hs = [0, -0, 1, 65504, 65519, 65520, 1e9, Infinity, -Infinity, NaN, 2 ** -24, 2 ** -25, 2 ** -14, 2 ** -15 * 1.5, 1.0009765625, 1 + 2 ** -11, 1 + 3 * 2 ** -12, -2.5, 3.0e-5, 6.1e-5];
for (const v of hs) {
  const f = new Float32Array([v]);
  console.log('half', '0x' + new Uint32Array(f.buffer)[0].toString(16).padStart(8, '0'), '0x' + DataUtils.toHalfFloat(v).toString(16).padStart(4, '0'));
}
