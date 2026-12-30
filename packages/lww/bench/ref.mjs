// Reference Node.js implementation of the same LwwMap merge + authority conflict workload.
function compareBytes(a, b) {
  const len = a.length < b.length ? a.length : b.length;
  for (let i = 0; i < len; i++) {
    if (a[i] < b[i]) return -1;
    if (a[i] > b[i]) return 1;
  }
  return a.length < b.length ? -1 : a.length > b.length ? 1 : 0;
}

function compareRev(a, b) {
  if (a.v < b.v) return -1;
  if (a.v > b.v) return 1;
  if (a.n < b.n) return -1;
  if (a.n > b.n) return 1;
  return compareBytes(a.ab, b.ab);
}

const enc = new TextEncoder();
const abA = enc.encode("node-a");
const abB = enc.encode("node-b");
const ab1 = enc.encode("actor-1");

const n = 10000;
const m1 = new Map();
const m2 = new Map();
for (let i = 0; i < n; i++) {
  const k = "k_" + i;
  m1.set(k, { r: { v: i % 5, n: (i * 7) >>> 0, ab: abA }, val: i, live: true });
  if (i % 3 === 0) {
    m2.set(k, { r: { v: (i + 2) % 6, n: (i * 11) >>> 0, ab: abB }, val: 0, live: false });
  } else {
    m2.set(k, { r: { v: (i + 1) % 6, n: (i * 11) >>> 0, ab: abB }, val: i * 2, live: true });
  }
}

let changed = 0;
for (const [k, e] of m2) {
  const cur = m1.get(k);
  if (!cur || compareRev(cur.r, e.r) < 0) {
    m1.set(k, e);
    changed++;
  }
}
let live = 0;
for (const e of m1.values()) if (e.live) live++;

let conflicts = 0, writes = 0;
const pa = enc.encode("payload-alpha");
const pb = enc.encode("payload-beta");
for (let i = 0; i < 50000; i++) {
  const ra = { v: i % 4, n: (i % 3) >>> 0, ab: ab1 };
  const rb = { v: (i + 1) % 4, n: (i % 3) >>> 0, ab: ab1 };
  const c = compareRev(ra, rb);
  if (c < 0) writes++;
  else if (c === 0 && compareBytes(pa, pb) !== 0) conflicts++;
  if (compareBytes(pa, pb) !== 0) conflicts++;
}
process.stdout.write(`lww_bench:changed=${changed} live=${live} writes=${writes} conflicts=${conflicts}\n`);
