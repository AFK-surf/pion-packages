// Reference Node.js implementation matching packages/prop/bench/pion_bench.
const MASK = 0xffffffffn;

function initState(seed) {
  const u = BigInt(seed) & MASK;
  const mixed = ((u * 2654435761n) & MASK) ^ 2654435769n;
  return mixed === 0n ? 1n : mixed;
}

function stepU32(s) {
  const x1 = (s ^ ((s << 13n) & MASK)) & MASK;
  const x2 = (x1 ^ ((x1 >> 17n) & MASK)) & MASK;
  return (x2 ^ ((x2 << 5n) & MASK)) & MASK;
}

let s = initState(2026);
let sum = 0n;
const nDraws = 100000;
for (let i = 0; i < nDraws; i++) {
  s = stepU32(s);
  sum += s % 1000n;
}

function runCmds(xs) {
  let acc = 0;
  for (let i = 0; i < xs.length; i++) {
    acc += xs[i];
    if (acc >= 100) return { propertyId: "sum_100", stepIndex: i };
  }
  return null;
}

const steps = [];
for (let i = 0; i < 256; i++) steps.push(i === 41 || i === 199 ? 60 : 0);
let best = steps;
let fail = runCmds(steps);
let attempts = 0;
const budget = 400;
let changed = true;
while (changed && attempts < budget) {
  changed = false;
  if (fail.stepIndex >= 0 && fail.stepIndex + 1 < best.length) {
    const cut = best.slice(0, fail.stepIndex + 1);
    attempts++;
    const f = runCmds(cut);
    if (f && f.propertyId === "sum_100") {
      best = cut;
      fail = f;
      changed = true;
    }
  }
  let n = 2;
  while (best.length >= 1 && attempts < budget) {
    const len = best.length;
    const size = Math.floor((len + n - 1) / n);
    let start = 0;
    let removed = false;
    while (start < len && attempts < budget) {
      const end = Math.min(start + size, len);
      const cand = best.slice(0, start).concat(best.slice(end));
      attempts++;
      const f = runCmds(cand);
      if (f && f.propertyId === "sum_100") {
        best = cand;
        fail = f;
        removed = true;
        break;
      }
      start = end;
    }
    if (removed) {
      changed = true;
      n = n > 2 ? n - 1 : 2;
    } else if (n >= best.length) {
      break;
    } else {
      n = Math.min(n * 2, best.length);
    }
  }
}

const seen = new Set(["0"]);
const queue = [0];
let head = 0;
while (head < queue.length) {
  const cur = queue[head++];
  if (cur < 500) {
    for (const d of [1, 2, 3]) {
      const nxt = Math.min(cur + d, 500);
      const k = String(nxt);
      if (!seen.has(k)) {
        seen.add(k);
        queue.push(nxt);
      }
    }
  }
}

process.stdout.write(`prop_bench:sum=${sum} shrunk=${best.length} attempts=${attempts} states=${queue.length}\n`);
