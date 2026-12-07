// Zero-dependency Node.js reference benchmark for `updater` (Ed25519 manifest verify & SFDELTA1 apply).
// Emits stdout byte-identical to `packages/updater/bench/pion_bench/src/main.pion`.

import crypto from "node:crypto";
import zlib from "node:zlib";

function makeBytes(len, salt) {
  const b = Buffer.alloc(len);
  for (let i = 0; i < len; i++) {
    b[i] = (i * 131 + (i >> 4) * 17 + salt) & 0xff;
  }
  return b;
}

function sha256(buf) {
  return crypto.createHash("sha256").update(buf).digest();
}

function sha256Hex(buf) {
  return crypto.createHash("sha256").update(buf).digest("hex");
}

function ed25519KeyPairFromSeed(seed) {
  // PKCS#8 DER prefix for 32-byte Ed25519 private seed
  const pkcs8Prefix = Buffer.from("302e020100300506032b657004220420", "hex");
  const priv = crypto.createPrivateKey({
    key: Buffer.concat([pkcs8Prefix, seed]),
    format: "der",
    type: "pkcs8",
  });
  const pub = crypto.createPublicKey(priv);
  const spki = pub.export({ format: "der", type: "spki" });
  const rawPub = spki.subarray(spki.length - 32);
  return { priv, pub, rawPub };
}

function runManifestBench() {
  const seed = Buffer.alloc(32);
  for (let i = 0; i < 32; i++) seed[i] = (i * 37 + 7) & 0xff;
  const { priv, pub, rawPub } = ed25519KeyPairFromSeed(seed);
  const keyId = sha256Hex(rawPub).slice(0, 16);
  const sha = sha256Hex(Buffer.from("release-payload-2.0.0"));
  const words = JSON.stringify({
    build: 200,
    channel: "stable",
    expires: 2000000000,
    file: "app-2.0.0.tar.gz",
    kind: "bench-app",
    min_os: "13.0",
    sha256: sha,
    size: 4096,
    version: "2.0.0",
  });
  const wordsBuf = Buffer.from(words, "utf8");
  const sig = crypto.sign(null, wordsBuf, priv);
  const feedText = JSON.stringify({
    version: "2.0.0",
    versionCode: 200,
    channel: "stable",
    file: "releases/app-2.0.0.tar.gz",
    sha256: sha,
    size: 4096,
    signed: {
      key: keyId,
      release: wordsBuf.toString("base64"),
      signature: sig.toString("base64"),
    },
  });

  let acc = 0;
  for (let iter = 0; iter < 1000; iter++) {
    const feed = JSON.parse(feedText);
    if (feed.signed.key !== keyId) throw new Error("untrusted key");
    const relBytes = Buffer.from(feed.signed.release, "base64");
    const sigBytes = Buffer.from(feed.signed.signature, "base64");
    if (!crypto.verify(null, relBytes, pub, sigBytes)) throw new Error("bad sig");
    const m = JSON.parse(relBytes.toString("utf8"));
    if (m.kind !== "bench-app" || m.channel !== "stable") throw new Error("mismatch");
    if (1800000000 > m.expires) throw new Error("expired");
    if (m.build <= 100) throw new Error("downgrade");
    acc += m.build;
  }
  console.log(`manifest_verify:ok count=1000 acc=${acc} key=${keyId}`);
}

function runDeltaBench() {
  const oldLen = 262144;
  const oldB = makeBytes(oldLen, 3);
  const newB = Buffer.from(oldB);
  for (let m = 0; m < 1024; m++) newB[4096 + m] ^= 0x5a;
  const wantSha = sha256Hex(newB);

  const rec = Buffer.alloc(24 + oldLen);
  rec.writeBigInt64LE(BigInt(oldLen), 0);
  rec.writeBigInt64LE(0n, 8);
  rec.writeBigInt64LE(0n, 16);
  for (let d = 0; d < oldLen; d++) rec[24 + d] = (newB[d] - oldB[d]) & 0xff;
  const packed = zlib.deflateRawSync(rec, { level: 6 });

  const hdr = Buffer.alloc(8 + 4 + 4 + 8 + 32 + 4 + 8);
  let p = 0;
  hdr.write("SFDELTA1", p, "ascii"); p += 8;
  hdr.writeUInt32LE(0, p); p += 4;
  hdr.writeUInt32LE(0, p); p += 4;
  hdr.writeBigUInt64LE(BigInt(oldLen), p); p += 8;
  sha256(oldB).copy(hdr, p); p += 32;
  hdr.writeUInt32LE(0, p); p += 4;
  hdr.writeBigUInt64LE(BigInt(oldLen), p); p += 8;

  const chunkHdr = Buffer.alloc(8);
  chunkHdr.writeUInt32LE(rec.length, 0);
  chunkHdr.writeUInt32LE(packed.length, 4);
  const endHdr = Buffer.alloc(8);
  const delta = Buffer.concat([hdr, chunkHdr, packed, endHdr]);

  let lastSha = "";
  for (let iter = 0; iter < 50; iter++) {
    if (delta.subarray(0, 8).toString("ascii") !== "SFDELTA1") throw new Error("bad magic");
    const oldSize = Number(delta.readBigUInt64LE(16));
    if (oldSize !== oldB.length) throw new Error("old size");
    if (delta.subarray(24, 56).toString("hex") !== sha256Hex(oldB)) throw new Error("old sha");
    const madeSize = Number(delta.readBigUInt64LE(60));
    const rawLen = delta.readUInt32LE(68);
    const packedLen = delta.readUInt32LE(72);
    const inf = zlib.inflateRawSync(delta.subarray(76, 76 + packedLen));
    if (inf.length !== rawLen) throw new Error("raw len");
    const x = Number(inf.readBigInt64LE(0));
    const out = Buffer.alloc(madeSize);
    for (let k = 0; k < x; k++) out[k] = (oldB[k] + inf[24 + k]) & 0xff;
    lastSha = sha256Hex(out);
    if (lastSha !== wantSha) throw new Error("new sha");
  }
  console.log(`delta_apply:ok count=50 size=${oldLen} sha=${lastSha}`);
}

const mode = process.argv[2] || "manifest";
if (mode === "delta") runDeltaBench();
else runManifestBench();
