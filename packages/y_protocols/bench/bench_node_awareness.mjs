import path from 'node:path'

const nodeDir = process.env.YPROTO_NODE_DIR
const yjsMod = await import(path.join(nodeDir, 'yjs/dist/yjs.mjs'))
const awMod = await import(path.join(nodeDir, 'y-protocols/awareness.js'))

const numClients = 50
const iters = 500

const hubDoc = new yjsMod.Doc()
hubDoc.clientID = 9999
const hub = new awMod.Awareness(hubDoc)
hub.setLocalState(null)

const peers = []
const peerIds = []
for (let c = 0; c < numClients; c++) {
  const doc = new yjsMod.Doc()
  doc.clientID = c + 1
  const aw = new awMod.Awareness(doc)
  peers.push(aw)
  peerIds.push(c + 1)
}

let totalBytes = 0n
let totalAdded = 0n
let totalUpdated = 0n
hub.on('update', ({ added, updated }) => {
  totalAdded += BigInt(added.length)
  totalUpdated += BigInt(updated.length)
})

let lastAll = new Uint8Array(0)
for (let r = 0; r < iters; r++) {
  for (let p = 0; p < numClients; p++) {
    const x = (p * 7 + r) % 1000
    peers[p].setLocalState({ u: p + 1, r, x })
    const frame = awMod.encodeAwarenessUpdate(peers[p], [p + 1])
    totalBytes += BigInt(frame.length)
    awMod.applyAwarenessUpdate(hub, frame, 'remote')
  }
  const active = Array.from(hub.getStates().keys()).sort((a, b) => a - b)
  lastAll = awMod.encodeAwarenessUpdate(hub, active)
  totalBytes += BigInt(lastAll.length)
}

hub.destroy()
for (const aw of peers) aw.destroy()

console.log(
  `awareness clients=${numClients} iters=${iters} bytes=${totalBytes} added=${totalAdded} updated=${totalUpdated} final_hex=${lastAll.length * 2}`
)
