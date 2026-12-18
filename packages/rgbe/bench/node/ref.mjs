// three.js r187 HDRLoader reference: decode an .hdr file `iters` times as
// FloatType (f32) or HalfFloatType (f16) and print `WxH <fnv1a32>` of the last
// output, byte-for-byte like bench/pion.
import { readFileSync } from 'node:fs';
import { FloatType, HalfFloatType } from 'three';
import { HDRLoader } from 'three/addons/loaders/HDRLoader.js';

const [mode, path, itersArg] = process.argv.slice(2);
const iters = Number(itersArg ?? 1);
const file = readFileSync(path);
const buffer = file.buffer.slice(file.byteOffset, file.byteOffset + file.length);
const loader = new HDRLoader();
loader.setDataType(mode === 'f32' ? FloatType : HalfFloatType);
let tex;
for (let i = 0; i < iters; i++) tex = loader.parse(buffer);
const bytes = new Uint8Array(tex.data.buffer, tex.data.byteOffset, tex.data.byteLength);
let h = 0x811c9dc5;
for (let i = 0; i < bytes.length; i++) h = Math.imul(h ^ bytes[i], 16777619) >>> 0;
process.stdout.write(`${tex.width}x${tex.height} ${h.toString(16)}\n`);
