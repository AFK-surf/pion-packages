// Run with YJS_MODULE pointing to the directory for yjs@13.6.33.
import assert from 'node:assert/strict'
import { createRequire } from 'node:module'

const require = createRequire(import.meta.url)
const modulePath = process.env.YJS_MODULE ?? 'yjs'
const Y = require(modulePath)
assert.equal(require(modulePath + '/package.json').version, '13.6.33')

const fixture = {}
const doc = (clientID, gc = true) => Object.assign(new Y.Doc({ gc }), { clientID })
const hex = bytes => Buffer.from(bytes).toString('hex')

{
  const d = doc(1)
  const text = d.getText('t')
  const array = d.getArray('a')
  const map = d.getMap('m')
  text.insert(0, 'A😀Z')
  array.push([1, 2, 3])
  map.set('updated', 'first')
  map.set('deleted', 9)
  text.observe(event => { fixture.textEvent = event.delta })
  array.observe(event => { fixture.arrayEvent = event.changes.delta })
  map.observe(event => { fixture.mapEvent = Object.fromEntries(event.changes.keys) })
  d.transact(() => {
    d.transact(() => {
      text.applyDelta([{ retain: 1 }, { delete: 2 }, { insert: 'é' }, { insert: '!' }])
      array.delete(1)
      array.insert(1, ['x', 'y'])
      map.set('updated', 'second')
      map.set('added', true)
    }, 'inner')
    text.format(0, 1, { bold: true })
    array.push(['temporary'])
    array.delete(array.length - 1)
    map.delete('deleted')
    map.set('temporary', 1)
    map.delete('temporary')
  }, 'outer')
  fixture.textState = text.toDelta()
}

{
  const d = doc(1)
  const t = d.getText('t')
  t.applyDelta([
    { insert: 'ab', attributes: { bold: true } },
    { insert: { image: 'url' }, attributes: { width: 4 } },
    { insert: 'c\n' }
  ])
  t.applyDelta([
    { retain: 1 },
    { retain: 1, attributes: { bold: null, italic: false } },
    { retain: 1 },
    { insert: 'D' }
  ])
  fixture.embeds = t.toDelta()
  t.applyDelta([{ retain: 8 }])
  fixture.overflowRetain = t.toDelta()
}

{
  const src = doc(1, false)
  const text = src.getText('t')
  const dst = doc(2, false)
  const target = dst.getText('t')
  const updates = []
  src.on('update', update => updates.push(update))
  text.insert(0, 'abc')
  const rp = Y.createRelativePositionFromTypeIndex(text, 1)
  text.delete(1, 1)
  target.observe((event, tx) => { fixture.remote = { delta: event.delta, origin: tx.origin, local: tx.local } })
  Y.applyUpdate(dst, updates[1], 'pending')
  Y.applyUpdate(dst, updates[0], 'remote')
  fixture.insert = hex(updates[0])
  fixture.delete = hex(updates[1])
  fixture.gcFalse = hex(Y.encodeStateAsUpdate(src))
  fixture.relative = hex(Y.encodeRelativePosition(rp))
  fixture.relativeIndex = Y.createAbsolutePositionFromRelativePosition(rp, dst).index
}

{
  const first = doc(1)
  const second = doc(2)
  const a = first.getText('t')
  const b = second.getText('t')
  a.insert(0, 'abc')
  Y.applyUpdate(second, Y.encodeStateAsUpdate(first))
  a.format(0, 2, { bold: true })
  b.insert(1, 'X')
  a.observe(event => { fixture.concurrent = event.delta })
  Y.applyUpdate(first, Y.encodeStateAsUpdate(second))
  fixture.concurrentState = a.toDelta()
}

{
  const d = doc(1)
  const text = d.getText('t')
  text.insert(0, 'abc')
  text.delete(0, 1)
  fixture.tombstoneRoot = hex(Y.encodeStateAsUpdate(d))
}

console.log(JSON.stringify(fixture, null, 2))
