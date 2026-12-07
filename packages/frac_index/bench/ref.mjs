// Head-to-head benchmark reference using upstream npm `fractional-indexing`.
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { generateNKeysBetween } = require('fractional-indexing');

const PRIME = 1099511628211n;
function fnvStr(h, s) {
  for (let i = 0; i < s.length; i++) {
    h = BigInt.asIntN(64, (h ^ BigInt(s.charCodeAt(i))) * PRIME);
  }
  return BigInt.asIntN(64, (h ^ 10n) * PRIME);
}

let totalLen = 0;
let count = 0;
let hash = -3750763034362895579n; // 0xcbf29ce484222325
for (let round = 0; round < 5; round++) {
  for (const ks of [
    generateNKeysBetween(null, null, 5000),
    generateNKeysBetween(null, 'a0', 2000),
    generateNKeysBetween('a0', 'a1', 3000),
  ]) {
    for (let i = 0; i < ks.length; i++) {
      const k = ks[i];
      count++;
      totalLen += k.length;
      hash = fnvStr(hash, k);
    }
  }
}
process.stdout.write(`frac_index_bench:count=${count} bytes=${totalLen} fnv=${hash}\n`);
