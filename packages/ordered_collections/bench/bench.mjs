const n = 100000;
const keys = new Array(n);
for (let i = 0; i < n; i++) keys[i] = "key_" + i;

const m = new Map();
for (let i = 0; i < n; i++) m.set(keys[i], i * 3 + 1);

let lookupSum = 0;
for (let i = 0; i < n; i++) {
  const v = m.get(keys[i]);
  if (v !== undefined) lookupSum = (lookupSum + v) >>> 0;
}
for (let i = 0; i < 25000; i++) m.set(keys[i * 2], i * 7);
for (let i = 0; i < 25000; i++) m.delete(keys[i * 4 + 1]);
for (let i = 0; i < 10000; i++) m.set("extra_" + i, i * 11 + 5);

let iterHash = 0;
let idx = 0;
let firstK = "";
let lastK = "";
for (const [k, v] of m.entries()) {
  if (idx === 0) firstK = k;
  lastK = k;
  iterHash = (iterHash + Math.imul(idx + 1, v)) >>> 0;
  idx = (idx + 1) >>> 0;
}
process.stdout.write(
  `len=${m.size} lookup=${lookupSum} iter=${iterHash} first=${firstK} last=${lastK}\n`
);
