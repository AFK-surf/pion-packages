// Generates official-yjs RelativePosition golden vectors for packages/crdt/relpos_test.pion.
// usage: YJS_MODULE=<path to node_modules/yjs> node gen_relpos_fixtures.mjs
//
// Output: one line per vector, `|`-separated:
//   U|<case>|<update hex>      the state every later R / A line of <case> runs against.
//   R|<case>|<type path>|<index>|<assoc>|<rpos hex>|<abs index or ->
//       createRelativePositionFromTypeIndex(type, index, assoc) on a doc rebuilt from the update,
//       encodeRelativePosition(..) = <rpos hex>; createAbsolutePositionFromRelativePosition = <abs>.
//   A|<case>|<rpos hex>|<type path or ->|<abs index or ->
//       decode <rpos hex> (created on an earlier state) and resolve it against the update.
//   W|<case>|<rpos hex>|<kind>|<client or tname>|<clock>|<assoc>
//       raw wire vector: encodeRelativePosition of a hand-built RelativePosition.
// Type paths: `t:<name>` root text, `a:<name>` root array, `m:<name>` root map,
// `mt:<map>/<key>` text nested in a root map, `aa:<array>/<index>` array nested in a root array,
// `at:<array>/<index>` text nested in a root array.
import { createRequire } from 'module';
const require = createRequire(import.meta.url);
const Y = require(process.env.YJS_MODULE || 'yjs');
const H = (u) => Buffer.from(u).toString('hex');
const doc = (id) => { const d = new Y.Doc(); d.clientID = id; return d; };
const out = [];

const resolve = (d, path) => {
  const [kind, rest] = [path.slice(0, path.indexOf(':')), path.slice(path.indexOf(':') + 1)];
  switch (kind) {
    case 't': return d.getText(rest);
    case 'a': return d.getArray(rest);
    case 'm': return d.getMap(rest);
    case 'mt': { const [m, k] = rest.split('/'); return d.getMap(m).get(k); }
    case 'aa': case 'at': { const [a, i] = rest.split('/'); return d.getArray(a).get(Number(i)); }
  }
  throw new Error('bad path ' + path);
};
// Same doc as Pion sees: rebuilt from the update.
const clone = (src) => { const d = new Y.Doc(); d.clientID = 999; Y.applyUpdate(d, Y.encodeStateAsUpdate(src)); return d; };
const absOf = (rpos, d) => {
  const a = Y.createAbsolutePositionFromRelativePosition(rpos, d, false);
  return a === null ? '-' : String(a.index);
};

// R vectors: every index 0..len+1 with assoc -1, 0, 1 on `path` in `src`.
const sweep = (name, src, path) => {
  const d = clone(src);
  out.push(['U', name, H(Y.encodeStateAsUpdate(src))].join('|'));
  const ty = resolve(d, path);
  // Y.Map has no `length` (its `_start` is always null): sweep indices 0..1 only.
  const len = ty instanceof Y.Map ? 0 : ty.length;
  for (let i = 0; i <= len + 1; i++) {
    for (const assoc of [-1, 0, 1]) {
      const rpos = Y.createRelativePositionFromTypeIndex(ty, i, assoc);
      const bytes = Y.encodeRelativePosition(rpos);
      const back = Y.decodeRelativePosition(bytes);
      out.push(['R', name, path, i, assoc, H(bytes), absOf(back, d)].join('|'));
    }
  }
};
// A vectors: rpos created on `before`, resolved after `after` (a later state).
const anchor = (name, before, path, idxs, after) => {
  const b = clone(before);
  const ty = resolve(b, path);
  const rps = [];
  for (const i of idxs) for (const assoc of [-1, 0]) rps.push(Y.createRelativePositionFromTypeIndex(ty, i, assoc));
  const s = after();
  const d = clone(s);
  out.push(['U', name, H(Y.encodeStateAsUpdate(s))].join('|'));
  let target = null;
  try { target = resolve(d, path); } catch { target = null; }
  for (const r of rps) {
    const bytes = Y.encodeRelativePosition(r);
    const a = Y.createAbsolutePositionFromRelativePosition(Y.decodeRelativePosition(bytes), d, false);
    let tpath = '-';
    if (a !== null) tpath = a.type === target ? path : '?';
    out.push(['A', name, H(bytes), tpath, a === null ? '-' : String(a.index)].join('|'));
  }
};

// --- relativePositions.tests.js cases 1..6 (client ids fixed) ---
{ const d = doc(1); const t = d.getText('text'); t.insert(0, '1'); t.insert(0, 'abc'); t.insert(0, 'z'); t.insert(0, 'y'); t.insert(0, 'x'); sweep('case1', d, 't:text'); }
{ const d = doc(2); d.getText('text').insert(0, 'abc'); sweep('case2', d, 't:text'); }
{ const d = doc(3); const t = d.getText('text'); t.insert(0, 'abc'); t.insert(0, '1'); t.insert(0, 'xyz'); sweep('case3', d, 't:text'); }
{ const d = doc(4); d.getText('text').insert(0, '1'); sweep('case4', d, 't:text'); }
{ const d = doc(5); const t = d.getText('text'); t.insert(0, '2'); t.insert(0, '1'); sweep('case5', d, 't:text'); }
{ const d = doc(6); d.getText('text'); sweep('case6_empty', d, 't:text'); }
// --- CJK + surrogate pairs (UTF-16 offsets, incl. the middle of a pair) ---
{ const d = doc(7); const t = d.getText('text'); t.insert(0, '你好😀世界'); t.insert(3, '🎉x'); sweep('utf16', d, 't:text'); }
// --- deleted neighbours inside text and at both ends ---
{ const d = doc(8); const t = d.getText('text'); t.insert(0, 'hello world'); t.delete(0, 2); t.delete(4, 3); t.delete(t.length - 1, 1); sweep('deleted_neighbours', d, 't:text'); }
// --- array with deletions, nested types count as one element ---
{ const d = doc(9); const a = d.getArray('arr'); a.insert(0, [1, 2, 3, 'x', true]); a.insert(2, [new Y.Text('n')]); a.delete(0, 1); a.delete(3, 1); sweep('array', d, 'a:arr'); }
// --- nested text in a map (tag 2 at the end) and nested array in an array ---
{ const d = doc(10); const m = d.getMap('m'); const nt = new Y.Text(); m.set('k', nt); nt.insert(0, 'ab😀'); sweep('nested_map_text', d, 'mt:m/k'); }
{ const d = doc(11); const a = d.getArray('outer'); const inner = new Y.Array(); a.insert(0, ['p', inner]); inner.insert(0, [10, 20, 30]); inner.delete(1, 1); sweep('nested_array', d, 'aa:outer/1'); }
{ const d = doc(12); const a = d.getArray('outer'); const nt = new Y.Text(); a.insert(0, [nt]); sweep('nested_empty_text', d, 'at:outer/0'); }
// --- non-ASCII root name, large client id and clocks ---
{ const d = doc(0x1fffffffffffff); const t = d.getText('名前✓'); t.insert(0, 'x'.repeat(130)); t.insert(129, 'yz'); sweep('big_ids', d, 't:名前✓'); }
// --- root map: _start is null, always the type itself ---
{ const d = doc(13); d.getMap('mm').set('a', 1); sweep('root_map', d, 'm:mm'); }

// --- A: concurrent inserts around the anchor, deleted anchor, synced replicas ---
{
  const a = doc(20); a.getText('t').insert(0, 'abcdef');
  const b = doc(21); Y.applyUpdate(b, Y.encodeStateAsUpdate(a));
  anchor('concurrent', a, 't:t', [0, 1, 3, 5, 6], () => {
    a.getText('t').insert(3, 'XX'); // local insert at the anchor
    b.getText('t').insert(1, 'YYY'); // concurrent remote insert before it
    b.getText('t').insert(6, 'Z');
    Y.applyUpdate(a, Y.encodeStateAsUpdate(b)); Y.applyUpdate(b, Y.encodeStateAsUpdate(a));
    return b;
  });
}
{
  const a = doc(22); a.getText('t').insert(0, 'hello world');
  anchor('deleted_anchor', a, 't:t', [0, 1, 4, 6, 11], () => { a.getText('t').delete(0, 6); a.getText('t').insert(0, '>'); return a; });
}
{
  const a = doc(23); a.getText('t').insert(0, '😀a😀');
  const b = doc(24); Y.applyUpdate(b, Y.encodeStateAsUpdate(a));
  anchor('surrogate_concurrent', a, 't:t', [0, 1, 2, 3, 4, 5], () => {
    b.getText('t').insert(2, '中'); a.getText('t').insert(5, '文');
    Y.applyUpdate(a, Y.encodeStateAsUpdate(b)); Y.applyUpdate(b, Y.encodeStateAsUpdate(a));
    return a;
  });
}
{
  const a = doc(25); const arr = a.getArray('arr'); arr.insert(0, [1, 2, 3, 4]);
  const b = doc(26); Y.applyUpdate(b, Y.encodeStateAsUpdate(a));
  anchor('array_concurrent', a, 'a:arr', [0, 2, 4], () => {
    a.getArray('arr').delete(1, 2); b.getArray('arr').insert(2, ['q', 'r']);
    Y.applyUpdate(a, Y.encodeStateAsUpdate(b)); Y.applyUpdate(b, Y.encodeStateAsUpdate(a));
    return b;
  });
}
{
  // nested type deleted afterwards: anchors inside it resolve to index 0 or null (GC)
  const a = doc(27); const m = a.getMap('m'); const nt = new Y.Text(); m.set('k', nt); nt.insert(0, 'xyz');
  anchor('deleted_parent', a, 'mt:m/k', [0, 2, 3], () => { a.getMap('m').delete('k'); return a; });
}
{
  // anchor on an item the receiver never saw -> null
  const a = doc(28); a.getText('t').insert(0, 'abc');
  anchor('unknown_item', a, 't:t', [1], () => doc(29));
}

// --- W: hand-built wire vectors (assoc range, absent assoc, every tag) ---
const W = (name, rp, kind, a, b) => out.push(['W', name, H(Y.encodeRelativePosition(rp)), kind, a, b, rp.assoc].join('|'));
for (const assoc of [0, 1, -1, 63, -63, 64, -64, 1000, -1000, 2147483647, -2147483647]) {
  W('item_' + assoc, new Y.RelativePosition(null, null, Y.createID(5, 300), assoc), 'item', 5, 300);
}
W('item_big', new Y.RelativePosition(null, null, Y.createID(0x1fffffffffffff, 0xffffffff), 0), 'item', 0x1fffffffffffff, 0xffffffff);
W('tname', new Y.RelativePosition(null, 'text', null, 0), 'tname', 'text', 0);
W('tname_neg', new Y.RelativePosition(null, '名前✓', null, -1), 'tname', '名前✓', 0);
W('tname_empty', new Y.RelativePosition(null, '', null, 0), 'tname', '', 0);
W('type', new Y.RelativePosition(Y.createID(7, 12), null, null, 0), 'type', 7, 12);
W('type_neg', new Y.RelativePosition(Y.createID(128, 16384), null, null, -1), 'type', 128, 16384);
// item takes precedence over tname/type on the wire
W('item_over_type', new Y.RelativePosition(Y.createID(1, 1), 'x', Y.createID(2, 3), 1), 'item', 2, 3);
// decoding without a trailing assoc yields assoc 0 (yjs hasContent check)
{
  const noAssoc = Uint8Array.from([0, 5, 7]);
  const r = Y.decodeRelativePosition(noAssoc);
  out.push(['D', 'no_assoc', H(noAssoc), 'item', r.item.client, r.item.clock, r.assoc].join('|'));
}
// FUZZ=<n>: n extra random multi-client documents (text + array, inserts/deletes, partial syncs)
// with full R sweeps, for ad-hoc differential runs (not part of the committed vectors).
const FUZZ = Number(process.env.FUZZ || 0);
let seed = Number(process.env.SEED || 1);
const rnd = (n) => { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return (seed >>> 8) % n; };
const ALPHA = ['a', 'b', '中', '😀', 'xyz', '🎉!'];
for (let f = 0; f < FUZZ; f++) {
  const docs = [doc(100 + f * 4), doc(101 + f * 4), doc(102 + f * 4)];
  for (let step = 0; step < 40; step++) {
    const d = docs[rnd(3)];
    const t = d.getText('t'); const a = d.getArray('a');
    const k = rnd(10);
    if (k < 4) t.insert(rnd(t.length + 1), ALPHA[rnd(ALPHA.length)]);
    else if (k < 6 && t.length > 0) { const p = rnd(t.length); t.delete(p, Math.min(1 + rnd(3), t.length - p)); }
    else if (k < 8) a.insert(rnd(a.length + 1), [rnd(100)]);
    else if (k < 9 && a.length > 0) a.delete(rnd(a.length), 1);
    else { const x = docs[rnd(3)]; Y.applyUpdate(x, Y.encodeStateAsUpdate(d)); }
  }
  for (const x of docs) for (const y of docs) Y.applyUpdate(x, Y.encodeStateAsUpdate(y));
  sweep('fuzz' + f + '_t', docs[0], 't:t');
  sweep('fuzz' + f + '_a', docs[0], 'a:a');
}
process.stdout.write(out.join('\n') + '\n');
