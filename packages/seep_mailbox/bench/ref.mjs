// Node.js reference of the mailbox write path. It also recomputes the README
// vector with WebCrypto, the API a serverless relay verifies with.
import assert from "node:assert";
import crypto from "node:crypto";

const NOW = 1767225600000;
const NS = "01".repeat(32);
const sha256Hex = (data) => crypto.createHash("sha256").update(data).digest("hex");
const message = (ns, key, body, ts) => Buffer.from(`seep/4/mailbox-put\0${ns}\0${key}\0${sha256Hex(body)}\0${ts}`);
const pkcs8 = (seed) => Buffer.concat([Buffer.from("302e020100300506032b657004220420", "hex"), seed]);

async function checkVector() {
  const { subtle } = globalThis.crypto;
  const seed = Buffer.from("9d61b19deffd5a60ba844af492ec2cc444449c5697b326919703bac031cae7f6", "hex");
  const pub = Buffer.from("cda9d2503fd8175d8657d6e4a35704a880e63cdff81d182ee14fd5d4842fa947", "hex");
  const text = message(NS, "frames/001.bin", Buffer.from("0001feff", "hex"), NOW);
  const priv = await subtle.importKey("pkcs8", pkcs8(seed), "Ed25519", false, ["sign"]);
  const sig = Buffer.from(await subtle.sign("Ed25519", priv, text));
  assert.equal(
    sig.toString("hex"),
    "9a187b77e2725adcf14e464a8ce512159eda468619a9255fcdf91a0f37bf91da1a5db9a77aaac462f4857b88b650c4745f966a4cfa3dd026cf4151f68e5ebb02",
  );
  assert(await subtle.verify("Ed25519", await subtle.importKey("raw", pub, "Ed25519", false, ["verify"]), sig, text));
}

const filled = (size, value) => Buffer.from(Uint8Array.from({ length: size }, (_, i) => value + i));

await checkVector();
const priv = crypto.createPrivateKey({ key: pkcs8(filled(32, 3)), format: "der", type: "pkcs8" });
const pub = crypto.createPublicKey(priv);
const shelf = new Map();
const hash = crypto.createHash("sha256");
for (let i = 0; i < 1000; i++) {
  const key = `w/${100000 + i}`;
  const body = filled(4096, i);
  const sig = crypto.sign(null, message(NS, key, body, NOW), priv);
  assert(crypto.verify(null, message(NS, key, body, NOW), pub, sig) && !shelf.has(key));
  shelf.set(key, body);
  hash.update(sig);
}
console.log(`signatures ${hash.copy().digest("hex")}`);
const names = [...shelf.keys()].sort();
for (const name of names) hash.update(name);
console.log(`listed ${names.length} ${hash.digest("hex")}`);
