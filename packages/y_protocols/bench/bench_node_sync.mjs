import { createRequire } from 'node:module'
import path from 'node:path'

const nodeDir = process.env.YPROTO_NODE_DIR
const yjsMod = await import(path.join(nodeDir, 'yjs/dist/yjs.mjs'))
const syncMod = await import(path.join(nodeDir, 'y-protocols/sync.js'))
const encMod = await import(path.join(nodeDir, 'lib0/encoding.js'))
const decMod = await import(path.join(nodeDir, 'lib0/decoding.js'))

const iters = 2000
let totalBytes = 0n
let totalLen = 0n
let lastText = ''

for (let i = 0; i < iters; i++) {
  const d1 = new yjsMod.Doc()
  d1.clientID = 1
  const d2 = new yjsMod.Doc()
  d2.clientID = 2

  d1.getText('body').insert(0, `doc-${i}-a `)
  d2.getText('body').insert(0, `doc-${i}-b`)

  // Step 1: d1 -> d2 -> d1
  const e1a = encMod.createEncoder()
  syncMod.writeSyncStep1(e1a, d1)
  const s1a = encMod.toUint8Array(e1a)
  totalBytes += BigInt(s1a.length)

  const e2b = encMod.createEncoder()
  syncMod.readSyncMessage(decMod.createDecoder(s1a), e2b, d2, 'p1')
  const s2b = encMod.toUint8Array(e2b)
  totalBytes += BigInt(s2b.length)

  syncMod.readSyncMessage(decMod.createDecoder(s2b), encMod.createEncoder(), d1, 'p2')

  // Step 2: d2 -> d1 -> d2
  const e1b = encMod.createEncoder()
  syncMod.writeSyncStep1(e1b, d2)
  const s1b = encMod.toUint8Array(e1b)
  totalBytes += BigInt(s1b.length)

  const e2a = encMod.createEncoder()
  syncMod.readSyncMessage(decMod.createDecoder(s1b), e2a, d1, 'p2')
  const s2a = encMod.toUint8Array(e2a)
  totalBytes += BigInt(s2a.length)

  syncMod.readSyncMessage(decMod.createDecoder(s2a), encMod.createEncoder(), d2, 'p1')

  // Live update
  let liveUpd = null
  d1.once('update', (u) => { liveUpd = u })
  d1.transact(() => {
    d1.getText('body').insert(d1.getText('body').length, ' +live')
  }, 'local')
  const elive = encMod.createEncoder()
  syncMod.writeUpdate(elive, liveUpd)
  const live = encMod.toUint8Array(elive)
  totalBytes += BigInt(live.length)
  syncMod.readSyncMessage(decMod.createDecoder(live), encMod.createEncoder(), d2, 'live')

  lastText = d2.getText('body').toString()
  totalLen += BigInt(lastText.length)
}

console.log(`sync iters=${iters} bytes=${totalBytes} len=${totalLen} last=${lastText}`)
