import ansiRegex from './ansi-regex/index.js';
import fs from 'node:fs';
const all = JSON.parse(fs.readFileSync('out/regex.json', 'utf8'));
const strip = s => s.replace(ansiRegex(), '');
const consumption = String.raw`abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ!@#$%^&*()_+1234567890-=[]{};':"./>?,<\|`;
const multi = all.filter(s => [...s].length > 1);
const set = new Set(multi);
const prefixes = new Set();
for (const s of multi) {
  const p = s.slice(0, -1);
  if (prefixes.has(p)) continue;
  if (!consumption.includes(s.at(-1))) continue;
  let ok = true;
  for (const c of consumption) { if (!set.has(p + c) || strip(p + c) !== strip(p) + c) { ok = false; break; } }
  if (ok) prefixes.add(p);
}
const covered = new Set();
for (const p of prefixes) for (const c of consumption) covered.add(p + c);
const rest = multi.filter(s => !covered.has(s) && !/[\uD800-\uDFFF]/.test(s.replace(/[\uD800-\uDBFF][\uDC00-\uDFFF]/g, '')));
console.error('prefixes', prefixes.size, 'covered', covered.size, 'rest', rest.length);
fs.writeFileSync('out/strip_vectors.json', JSON.stringify({consumption, prefixes: [...prefixes].map(p => [p, strip(p)]), cases: rest.map(s => [s, strip(s)])}));
