import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const Y = require(process.env.YJS_MODULE || 'yjs');

function replay(batch) {
  const doc = new Y.Doc({ gc: false });
  const text = doc.getText('text');
  text.insert(0, 'start:');
  const manager = new Y.UndoManager(text, {
    trackedOrigins: new Set(['typing']),
    captureTimeout: 0,
  });
  let updateCount = 0;
  doc.on('update', (update) => {
    if (update.length <= 2) throw new Error('empty update');
    updateCount++;
  });
  for (let i = 0; i < batch; i++) {
    doc.transact(() => text.insert(text.length, i % 2 === 0 ? 'a' : 'β'), 'typing');
  }
  const expected = text.toString();
  for (let i = 0; i < batch; i++) {
    if (!manager.undo()) throw new Error('missing undo entry');
  }
  if (text.toString() !== 'start:') throw new Error('undo did not restore base text');
  for (let i = 0; i < batch; i++) {
    if (!manager.redo()) throw new Error('missing redo entry');
  }
  const actual = text.toString();
  if (actual !== expected) throw new Error('redo did not restore text');
  if (updateCount !== batch * 3) throw new Error('missing update');
  return actual;
}

const rounds = 256;
const batch = 64;
let result = '';
for (let i = 0; i < rounds; i++) result = replay(batch);
console.log(`rounds=${rounds} batch=${batch} replay_ops=${rounds * batch * 2}\n${result}`);
