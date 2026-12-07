// Reference Node.js implementation of the same deterministic rough sketch workload.
function nextRng(rng, range) {
  rng.s = (Math.imul(rng.s, 1664525) + 1013904223) >>> 0;
  return (((rng.s >>> 8) / 8388608.0) - 1.0) * range;
}

function distSq(a, b) {
  const dx = a.x - b.x, dy = a.y - b.y;
  return dx * dx + dy * dy;
}

function ellipsePoints(cx, cy, rx, ry) {
  const cosine = 0.9807852804032304, sine = 0.19509032201612825;
  const out = new Array(32);
  let x = 1.0, y = 0.0;
  for (let i = 0; i < 32; i++) {
    out[i] = { x: cx + rx * x, y: cy + ry * y };
    const nx = cosine * x - sine * y;
    y = sine * x + cosine * y;
    x = nx;
  }
  return out;
}

function catmull(a, b, c, d, t) {
  return 0.5 * ((2 * b) + ((c - a) + ((2 * a - 5 * b + 4 * c - d) + (3 * b - a - 3 * c + d) * t) * t) * t);
}

function smoothPolyline(points, steps) {
  const n = points.length;
  const out = [];
  for (let i = 0; i < n - 1; i++) {
    out.push(points[i]);
    const a = points[i > 0 ? i - 1 : 0];
    const b = points[i];
    const c = points[i + 1];
    const d = points[i + 2 < n ? i + 2 : n - 1];
    for (let j = 1; j < steps; j++) {
      const t = j / steps;
      out.push({ x: catmull(a.x, b.x, c.x, d.x, t), y: catmull(a.y, b.y, c.y, d.y, t) });
    }
  }
  out.push(points[n - 1]);
  return out;
}

function jitteredPath(points, closed, rng, amp) {
  const n = points.length;
  const verts = new Array(n);
  for (let i = 0; i < n; i++) {
    const p = points[i];
    const prev = i === 0 ? (closed ? n - 1 : 1) : i - 1;
    const next = i + 1 === n ? (closed ? 0 : n - 2) : i + 1;
    const shortest = Math.sqrt(Math.min(distSq(p, points[prev]), distSq(p, points[next])));
    const range = !closed && (i === 0 || i === n - 1) ? 0.0 : Math.min(amp, shortest * 0.16);
    verts[i] = { x: p.x + nextRng(rng, range), y: p.y + nextRng(rng, range) };
  }
  const out = [];
  for (let i = 0; i < n; i++) {
    const a = verts[i];
    out.push(a.x, a.y);
    if (i + 1 < n || closed) {
      const b = verts[(i + 1) % n];
      const len = Math.sqrt(distSq(a, b));
      if (len > 0) {
        const bend = nextRng(rng, Math.min(amp, len * 0.1)) / len;
        out.push((a.x + b.x) * 0.5 + (a.y - b.y) * bend, (a.y + b.y) * 0.5 + (b.x - a.x) * bend);
      }
    }
  }
  return out;
}

function sketchStroke(out, points, closed, rng, amp) {
  out.push(jitteredPath(points, closed, rng, amp));
  if (amp > 0) out.push(jitteredPath(points, closed, rng, amp * 0.7));
}

function hachure(out, poly, slope, gap) {
  const diag = 0.7071067811865476;
  const proj = new Array(poly.length);
  let minV = 1e101, maxV = -1e101;
  for (let i = 0; i < poly.length; i++) {
    const p = poly[i];
    const q = { x: (p.x + slope * p.y) * diag, y: (p.y - slope * p.x) * diag };
    proj[i] = q;
    if (q.y < minV) minV = q.y;
    if (q.y > maxV) maxV = q.y;
  }
  const span = maxV - minV;
  const stride = Math.max(gap, span / 512.0);
  const count = Math.max(1, Math.ceil(span / stride));
  const xs = [];
  for (let row = 0; row < count; row++) {
    const v = minV + (row + 0.5) * span / count;
    xs.length = 0;
    for (let i = 0; i < proj.length; i++) {
      const a = proj[i], b = proj[(i + 1) % proj.length];
      if ((a.y <= v && v < b.y) || (b.y <= v && v < a.y)) {
        xs.push(a.x + (b.x - a.x) * ((v - a.y) / (b.y - a.y)));
      }
    }
    if (xs.length >= 2) {
      xs.sort((a, b) => a - b);
      for (let idx = 0; idx + 1 < xs.length; idx += 2) {
        const l = xs[idx], r = xs[idx + 1];
        if (l < r) {
          out.push([(l - slope * v) * diag, (slope * l + v) * diag, (r - slope * v) * diag, (slope * r + v) * diag]);
        }
      }
    }
  }
}

const arrowPts = [{ x: 0, y: 0 }, { x: 60, y: 45 }, { x: 140, y: 10 }];
const amp = 0.6 + 2.5 * 0.15;
const gap = Math.max(4.0, 2.5 * 2.3);
let contours = 0, coords = 0;

for (let i = 0; i < 1000; i++) {
  const seed = (i + 1) >>> 0;
  // rect CrossHatch
  {
    const fills = [], strokes = [];
    const rect = [{ x: 0, y: 0 }, { x: 120, y: 0 }, { x: 120, y: 80 }, { x: 0, y: 80 }];
    hachure(fills, rect, -1.0, gap);
    hachure(fills, rect, 1.0, gap);
    sketchStroke(strokes, rect, true, { s: seed }, amp);
    for (const c of fills) { contours++; coords += c.length; }
    for (const c of strokes) { contours++; coords += c.length; }
  }
  // ellipse Hachure
  {
    const fills = [], strokes = [];
    const ell = ellipsePoints(60, 40, 50, 30);
    hachure(fills, ell, -1.0, gap);
    sketchStroke(strokes, ell, true, { s: seed }, amp);
    for (const c of fills) { contours++; coords += c.length; }
    for (const c of strokes) { contours++; coords += c.length; }
  }
  // curved arrow
  {
    const strokes = [];
    const rng = { s: seed };
    const path = smoothPolyline(arrowPts, 8);
    sketchStroke(strokes, path, false, rng, amp);
    const n = path.length;
    const tip = path[n - 1], adj = path[n - 2];
    const len = Math.sqrt(distSq(tip, adj));
    const ux = (tip.x - adj.x) / len, uy = (tip.y - adj.y) / len;
    const shoulder = path[n - 9];
    const avail = Math.max(len, Math.sqrt(distSq(tip, shoulder)));
    const depth = Math.min(8.0 + 2.5 * 4.0, avail * 0.6);
    const half = depth * 0.45;
    const base = { x: tip.x - ux * depth, y: tip.y - uy * depth };
    const left = { x: base.x - uy * half, y: base.y + ux * half };
    const right = { x: base.x + uy * half, y: base.y - ux * half };
    sketchStroke(strokes, [left, tip, right], false, rng, amp);
    for (const c of strokes) { contours++; coords += c.length; }
  }
}
process.stdout.write(`rough_bench:contours=${contours} coords=${coords}\n`);
