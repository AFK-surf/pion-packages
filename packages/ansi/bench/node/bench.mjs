// ansi head-to-head workloads in Node: strip-ansi, string-width, cli-truncate, wrap-ansi.
import fs from 'node:fs';
import stripAnsi from 'strip-ansi';
import stringWidth from 'string-width';
import cliTruncate from 'cli-truncate';
import wrapAnsi from 'wrap-ansi';

const [work, corpus, itersArg] = process.argv.slice(2);
const iters = Number(itersArg);
const lines = fs.readFileSync(corpus, 'utf8').split('\n');
let sum = 0n;
let h = 14695981039346656037n;
const M = (1n << 64n) - 1n;
const fnv = s => { for (const b of Buffer.from(s, 'utf8')) { h = ((h ^ BigInt(b)) * 1099511628211n) & M; } };
for (let it = 0; it < iters; it++) {
  for (const l of lines) {
    if (work === 'strip') { const o = stripAnsi(l); sum += BigInt(Buffer.byteLength(o)); if (it === 0) fnv(o); }
    else if (work === 'width') { sum += BigInt(stringWidth(l)); }
    else if (work === 'truncate') { const o = cliTruncate(l, 40); sum += BigInt(stringWidth(o)); if (it === 0) fnv(stripAnsi(o)); }
    else if (work === 'wrap') { const o = wrapAnsi(l, 32, {hard: true}); sum += BigInt(stringWidth(o)); if (it === 0) fnv(stripAnsi(o)); }
  }
}
console.log(`${work} lines=${lines.length} sum=${sum} fnv=${h}`);
