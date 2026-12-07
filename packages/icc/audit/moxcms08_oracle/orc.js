// node orc.js <oracle.wasm> <jobs.json>: one fresh instance per job; prints one status per line.
const fs = require('fs');
const mod = new WebAssembly.Module(fs.readFileSync(process.argv[2]));
const jobs = JSON.parse(fs.readFileSync(process.argv[3]));
const cache = new Map();
const rd = p => { if (!cache.has(p)) cache.set(p, fs.readFileSync(p)); return cache.get(p); };
const out = [];
for (const j of jobs) {
  let status;
  try {
    const inst = new WebAssembly.Instance(mod, {});
    const e = inst.exports;
    const prof = fs.readFileSync(j.profile), inp = rd(j.inputs);
    const pp = e.alloc(prof.length), ip = e.alloc(inp.length), op = e.alloc(inp.length * 3 + 16);
    new Uint8Array(e.memory.buffer).set(prof, pp);
    new Uint8Array(e.memory.buffer).set(inp, ip);
    const t0 = process.hrtime.bigint();
    const r = e.run(pp, prof.length, j.n, j.mode, ip, inp.length, op);
    const ms = Number(process.hrtime.bigint() - t0) / 1e6;
    if (r >= 0) { fs.writeFileSync(j.out, Buffer.from(new Uint8Array(e.memory.buffer, op, r))); status = 'ok ' + ms.toFixed(1); }
    else status = 'err:' + ({ '-1': 'parse', '-2': 'layout', '-3': 'transform', '-4': 'run' }[String(r)] || r);
  } catch (err) { status = 'trap:' + String(err.message).slice(0, 60); }
  out.push(status);
}
process.stdout.write(out.join('\n') + '\n');
