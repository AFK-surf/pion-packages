// Head-to-head benchmark reference using upstream npm `rbush`.
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const RBushMod = require('rbush');
const RBush = RBushMod.default || RBushMod;

function nextU32(s) {
  return (Math.imul(s, 1664525) + 1013904223) >>> 0;
}

function makeRect(seed) {
  const x = ((seed >>> 3) & 1023) - 512;
  const y = ((seed >>> 13) & 1023) - 512;
  const w = (seed & 31) + 1;
  const h = ((seed >>> 23) & 31) + 1;
  return { minX: x, minY: y, maxX: x + w, maxY: y + h };
}

const PRIME = 1099511628211n;
function fnvStr(h, s) {
  for (let i = 0; i < s.length; i++) {
    h = BigInt.asIntN(64, (h ^ BigInt(s.charCodeAt(i))) * PRIME);
  }
  return BigInt.asIntN(64, (h ^ 10n) * PRIME);
}

const n = 10000;
const items = new Array(n);
let seed = 42;
for (let i = 0; i < n; i++) {
  seed = nextU32(seed);
  const r = makeRect(seed);
  r.id = String(i);
  items[i] = r;
}
const tree = new RBush();
tree.load(items);

let totalHits = 0;
let hash = -3750763034362895579n;
for (let q = 0; q < 2000; q++) {
  seed = nextU32(seed);
  const hits = tree.search(makeRect(seed));
  const ids = hits.map((h) => h.id).sort();
  totalHits += ids.length;
  for (let i = 0; i < ids.length; i++) {
    hash = fnvStr(hash, ids[i]);
  }
}
process.stdout.write(`rtree_bench:len=${n} hits=${totalHits} fnv=${hash}\n`);
