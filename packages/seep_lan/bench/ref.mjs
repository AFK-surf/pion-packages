// Node.js reference of the public beacon and TXT layouts.
import assert from "node:assert";
import crypto from "node:crypto";

const counted = (size, n) => {
  const out = Buffer.alloc(size);
  for (let i = 0; i < size; i++) out[i] = n >> (8 * (i & 3));
  return out;
};
const zeroFrom = (buf, start, end) => {
  for (let i = start; i < end; i++) if (buf[i]) return false;
  return true;
};

function encode(f) {
  const out = Buffer.alloc(128);
  const name = Buffer.from(f.name);
  out.write("SPL1", 0, "latin1");
  out[4] = 4;
  out[5] = 2;
  out[6] = f.needsKey ? 1 : 0;
  out[7] = name.length;
  f.tag.copy(out, 8);
  out.writeUInt16BE(f.port, 12);
  f.handle.copy(out, 16);
  f.echo.copy(out, 32);
  f.nonce.copy(out, 48);
  name.copy(out, 64);
  return out;
}

const utf8 = new TextDecoder("utf-8", { fatal: true });
function decode(b) {
  const size = b[7];
  assert(b.length === 128 && b.toString("latin1", 0, 4) === "SPL1" && b[4] === 4 && b[5] === 2 && b[6] <= 1 && size <= 64);
  assert(zeroFrom(b, 14, 16) && zeroFrom(b, 64 + size, 128));
  const name = utf8.decode(b.subarray(64, 64 + size));
  assert(!/[\x00-\x1f\x7f]/.test(name));
  const part = (start, end) => Buffer.from(b.subarray(start, end));
  return {
    needsKey: b[6] === 1, tag: part(8, 12), port: b.readUInt16BE(12), handle: part(16, 32), echo: part(32, 48), nonce: part(48, 64), name,
  };
}

function encodeTxt(items) {
  return Buffer.concat(items.map(([k, v]) => {
    const item = Buffer.from(`${k}=${v}`);
    return Buffer.concat([Buffer.from([item.length]), item]);
  }));
}

function parseTxt(wire) {
  const seen = {};
  for (let at = 0; at < wire.length;) {
    const end = at + 1 + wire[at];
    const item = wire.toString("utf8", at + 1, end);
    const split = item.indexOf("=");
    const key = item.slice(0, split);
    assert("tak".includes(key) && !(key in seen));
    seen[key] = item.slice(split + 1);
    at = end;
  }
  assert(/^[0-9a-f]{32}$/.test(seen.t) && /^[0-9a-f]{8}$/.test(seen.a) && /^[01]$/.test(seen.k));
  return { handle: Buffer.from(seen.t, "hex"), tag: Buffer.from(seen.a, "hex"), needsKey: seen.k === "1" };
}

const tag = counted(4, 77);
const frames = crypto.createHash("sha256");
let ports = 0;
for (let i = 0; i < 200000; i++) {
  const name = `relay ${i}`;
  const wire = encode({
    needsKey: i % 2 === 1, tag, port: 1 + (i % 65535), handle: counted(16, i), echo: counted(16, i + 1), nonce: counted(16, i + 2), name,
  });
  const back = decode(wire);
  assert(back.name === name);
  ports += back.port;
  if (i % 16 === 0) frames.update(wire);
}
console.log(`beacons ${ports} ${frames.digest("hex")}`);
const records = crypto.createHash("sha256");
for (let i = 0; i < 50000; i++) {
  const wire = encodeTxt([["t", counted(16, i).toString("hex")], ["a", tag.toString("hex")], ["k", i % 2 === 1 ? "1" : "0"]]);
  assert(parseTxt(wire).needsKey === (i % 2 === 1));
  if (i % 16 === 0) records.update(wire);
}
console.log(`records ${records.digest("hex")}`);
