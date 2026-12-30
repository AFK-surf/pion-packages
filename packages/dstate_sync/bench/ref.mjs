// Same-algorithm JS reference baseline for `dstate_sync` 5,000-entity Causal DotStore merge + live projection.

function cmpClock(a, b) {
  if (a.origin !== b.origin) return a.origin < b.origin ? -1 : 1;
  if (a.hlc !== b.hlc) return a.hlc < b.hlc ? -1 : 1;
  if (a.seq !== b.seq) return a.seq < b.seq ? -1 : 1;
  if (a.actor !== b.actor) return a.actor < b.actor ? -1 : 1;
  return 0;
}

function dotKey(d) {
  return d.actor + ":" + d.seq;
}

class SyncStore {
  constructor() {
    this.entries = new Map();
    this.ctx = new Set();
  }
  applyLive(k, b) {
    const dk = dotKey(b);
    if (this.ctx.has(dk)) return;
    this.ctx.add(dk);
    let e = this.entries.get(k);
    if (!e) {
      e = { births: [], cells: new Map() };
      this.entries.set(k, e);
    }
    e.births.push(b);
  }
  applyDead(k, b, tomb) {
    this.ctx.add(dotKey(b));
    this.ctx.add(dotKey(tomb));
    const e = this.entries.get(k);
    if (!e) return;
    const dk = dotKey(b);
    e.births = e.births.filter((x) => dotKey(x) !== dk);
    if (e.births.length === 0) this.entries.delete(k);
  }
  applyCell(k, fk, b, c, val) {
    const cd = dotKey(c);
    if (cd === dotKey(b) || this.ctx.has(cd)) return;
    const e = this.entries.get(k);
    if (!e || !e.births.some((x) => dotKey(x) === dotKey(b))) return;
    this.ctx.add(cd);
    let arr = e.cells.get(fk);
    if (!arr) {
      arr = [];
      e.cells.set(fk, arr);
    }
    arr.push({ birth: b, clock: c, val });
  }
  merge(other) {
    const c1 = new Set(this.ctx);
    const c2 = other.ctx;
    const allKeys = new Set([...this.entries.keys(), ...other.entries.keys()]);
    const next = new Map();
    for (const k of allKeys) {
      const e1 = this.entries.get(k);
      const e2 = other.entries.get(k);
      const births = [];
      const seenB = new Set();
      if (e1) {
        for (const b of e1.births) {
          const dk = dotKey(b);
          if ((e2 && e2.births.some((x) => dotKey(x) === dk)) || !c2.has(dk)) {
            if (!seenB.has(dk)) { seenB.add(dk); births.push(b); }
          }
        }
      }
      if (e2) {
        for (const b of e2.births) {
          const dk = dotKey(b);
          if ((e1 && e1.births.some((x) => dotKey(x) === dk)) || !c1.has(dk)) {
            if (!seenB.has(dk)) { seenB.add(dk); births.push(b); }
          }
        }
      }
      if (births.length > 0) {
        const cells = new Map();
        const fks = new Set([...(e1 ? e1.cells.keys() : []), ...(e2 ? e2.cells.keys() : [])]);
        for (const fk of fks) {
          const a1 = e1?.cells.get(fk);
          const a2 = e2?.cells.get(fk);
          const kept = [];
          const seenC = new Set();
          if (a1) {
            for (const c of a1) {
              const cd = dotKey(c.clock);
              if (seenB.has(dotKey(c.birth)) && ((a2 && a2.some((x) => dotKey(x.clock) === cd)) || !c2.has(cd))) {
                if (!seenC.has(cd)) { seenC.add(cd); kept.push(c); }
              }
            }
          }
          if (a2) {
            for (const c of a2) {
              const cd = dotKey(c.clock);
              if (seenB.has(dotKey(c.birth)) && ((a1 && a1.some((x) => dotKey(x.clock) === cd)) || !c1.has(cd))) {
                if (!seenC.has(cd)) { seenC.add(cd); kept.push(c); }
              }
            }
          }
          if (kept.length > 0) cells.set(fk, kept);
        }
        next.set(k, { births, cells });
      }
    }
    this.entries = next;
    for (const d of c2) this.ctx.add(d);
  }
}

const n = 5000;
const s1 = new SyncStore();
const s2 = new SyncStore();
for (let i = 0; i < n; i++) {
  const k = "e_" + i;
  const b1 = { origin: 2, hlc: 1000 + (i % 7), seq: i * 2 + 1, actor: "node-a" };
  const c1 = { origin: 2, hlc: 1001 + (i % 7), seq: i * 2 + 2, actor: "node-a" };
  s1.applyLive(k, b1);
  s1.applyCell(k, "v", b1, c1, i);
  if (i % 3 === 0) {
    const d2 = { origin: 2, hlc: 1010 + (i % 5), seq: i + 1, actor: "node-b" };
    s2.applyDead(k, b1, d2);
  } else {
    const c2 = { origin: 2, hlc: 1005 + (i % 5), seq: i + 1, actor: "node-b" };
    s2.applyLive(k, b1);
    s2.applyCell(k, "v", b1, c2, i * 2);
  }
}
s1.merge(s2);
let sum = 0n;
for (let i = 0; i < n; i++) {
  const e = s1.entries.get("e_" + i);
  if (e && e.births.length > 0) {
    let wb = e.births[0];
    for (const b of e.births) if (cmpClock(b, wb) > 0) wb = b;
    const arr = e.cells.get("v");
    if (arr) {
      let best = null;
      for (const c of arr) {
        if (dotKey(c.birth) === dotKey(wb)) {
          if (!best || cmpClock(best.clock, c.clock) < 0) best = c;
        }
      }
      if (best) sum += BigInt(best.val);
    }
  }
}
console.log(`dstate_sync_bench:live=${s1.entries.size} sum=${sum}`);
