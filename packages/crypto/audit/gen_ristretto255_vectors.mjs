// Writes `packages/crypto/ristretto255_noble_test.pion`: cross-implementation vectors for the ristretto255
// (RFC 9496) and expand_message_xmd SHA-512 (RFC 9380) primitives, computed by `@noble/curves` 2.4.0.
//
//   mkdir -p /tmp/noble && cd /tmp/noble && npm init -y && npm install --ignore-scripts @noble/curves@2.4.0 @noble/hashes@2
//   NODE_PATH=/tmp/noble/node_modules node packages/crypto/audit/gen_ristretto255_vectors.mjs
//   pionc fmt packages/crypto
//
// Every input comes from a SHA-512 chain over a fixed label, so the output is the same on every run.
import { createHash } from "node:crypto";
import { writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";

const req = createRequire(process.env.NODE_PATH ? process.env.NODE_PATH + "/" : import.meta.url);
const { ristretto255, ristretto255_hasher } = await import(req.resolve("@noble/curves/ed25519.js"));
const { expand_message_xmd } = await import(req.resolve("@noble/curves/abstract/hash-to-curve.js"));
const { sha512 } = await import(req.resolve("@noble/hashes/sha2.js"));

const P = ristretto255.Point;
const Fn = P.Fn;
const L = Fn.ORDER;
const hex = (b) => Buffer.from(b).toString("hex");
const utf8 = (s) => new TextEncoder().encode(s);
const leToBig = (b) => { let x = 0n; for (let i = b.length - 1; i >= 0; i--) x = (x << 8n) | BigInt(b[i]); return x; };
const bigToLe32 = (x) => { const o = new Uint8Array(32); for (let i = 0; i < 32; i++) { o[i] = Number(x & 255n); x >>= 8n; } return o; };
function stream(label) {
  let ctr = 0;
  return (n) => {
    const out = new Uint8Array(n);
    let off = 0;
    while (off < n) {
      const h = createHash("sha512").update(`${label}/${ctr++}`).digest();
      const k = Math.min(h.length, n - off);
      out.set(h.subarray(0, k), off);
      off += k;
    }
    return out;
  };
}
const mulBy = (pt, k) => { const r = k % L; return r === 0n ? P.ZERO : pt.multiply(r); };
const pstr = (s) => JSON.stringify(s);

const out = [];
out.push("///| Cross-implementation vectors for ristretto255 (RFC 9496) and expand_message_xmd SHA-512 (RFC 9380) made by");
out.push("///| `@noble/curves` 2.4.0 and written by `audit/gen_ristretto255_vectors.mjs`; do not edit by hand.");
out.push("");

// Points: [k]B by the comb and by the ladder, round trips, add / sub / negate, and [k']P for any 256-bit k'.
{
  const rnd = stream("ristretto255/points");
  const rows = [];
  for (let i = 0; i < 24; i++) {
    const k = Fn.create(leToBig(rnd(64)));
    const kraw = rnd(32);
    rows.push({ k: bigToLe32(k), p: P.BASE.multiply(k === 0n ? 1n : k), kraw });
  }
  out.push('test "noble ristretto255: [k]B, round trip, add, sub, negate, [k]P for 256-bit k" {');
  out.push("  let rows : Array[(String, String, String, String, String, String, String)] = [");
  for (let i = 0; i < rows.length; i++) {
    const a = rows[i], b = rows[(i + 1) % rows.length];
    const kp = mulBy(a.p, leToBig(a.kraw));
    out.push(`    (${pstr(hex(a.k))}, ${pstr(hex(a.p.toBytes()))}, ${pstr(hex(b.p.toBytes()))}, ${pstr(hex(a.p.add(b.p).toBytes()))}, ${pstr(hex(a.p.subtract(b.p).toBytes()))}, ${pstr(hex(a.kraw))}, ${pstr(hex(kp.toBytes()))}),`);
  }
  out.push("  ]");
  out.push("  for r in rows {");
  out.push("    r255n_check_point_row(r.0, r.1, r.2, r.3, r.4, r.5, r.6)");
  out.push("  }");
  out.push("}\n");
  out.push("///|");
  out.push(`test "noble ristretto255: negate of every row" {`);
  out.push("  let rows : Array[(String, String)] = [");
  for (const a of rows) out.push(`    (${pstr(hex(a.p.toBytes()))}, ${pstr(hex(a.p.negate().toBytes()))}),`);
  out.push("  ]");
  out.push("  for r in rows {");
  out.push("    let p = r255n_point(r.0)");
  out.push("    r255n_eq(\"negate\", p.negate().encode(), r.1)");
  out.push("    if !p.add(p.negate()).is_identity() {");
  out.push("      panic(\"P + -P\")");
  out.push("    }");
  out.push("  }");
  out.push("}\n");
}

// Decoding random and nearly valid strings: noble and Pion must accept the same ones and re-encode them identically.
{
  const rnd = stream("ristretto255/decode");
  const rows = [];
  for (let i = 0; i < 48; i++) rows.push(rnd(32));
  for (let i = 0; i < 24; i++) {
    const b = P.BASE.multiply(Fn.create(leToBig(rnd(64))) || 1n).toBytes();
    const bit = rnd(1)[0];
    b[bit >> 3] ^= 1 << (bit & 7);
    rows.push(b);
  }
  // even field elements < p with bit 255 clear: half of them encode points
  for (let i = 0; i < 24; i++) { const b = rnd(32); b[0] &= 0xfe; b[31] &= 0x7f; rows.push(b); }
  out.push("///|");
  out.push('test "noble ristretto255: decode accepts and refuses the same strings" {');
  out.push("  let rows : Array[(String, String)] = [");
  let ok = 0;
  for (const b of rows) {
    let enc = "";
    try { enc = hex(P.fromBytes(b).toBytes()); ok++; } catch { enc = ""; }
    out.push(`    (${pstr(hex(b))}, ${pstr(enc)}),`);
  }
  out.push("  ]");
  out.push("  let mut accepted = 0");
  out.push("  for r in rows {");
  out.push("    match Ristretto255Point::decode(r255n_hex(r.0)) {");
  out.push("      Ok(p) => {");
  out.push("        r255n_eq(\"re-encode \" + r.0, p.encode(), r.1)");
  out.push("        accepted = accepted + 1");
  out.push("      }");
  out.push("      Err(_) => if r.1 != \"\" {");
  out.push("        panic(\"refused \" + r.0)");
  out.push("      }");
  out.push("    }");
  out.push("  }");
  out.push(`  if accepted != ${ok} {`);
  out.push(`    panic("accepted " + accepted.to_string() + ", noble ${ok}")`);
  out.push("  }");
  out.push("}\n");
}

// Element derivation (RFC 9496 §4.3.4) on random 64-byte strings.
{
  const rnd = stream("ristretto255/uniform");
  out.push("///|");
  out.push('test "noble ristretto255: from_uniform_bytes" {');
  out.push("  let rows : Array[(String, String)] = [");
  for (let i = 0; i < 24; i++) {
    const b = rnd(64);
    if (i === 0) b.fill(0);
    if (i === 1) b.fill(0xff);
    out.push(`    (${pstr(hex(b))}, ${pstr(hex(ristretto255_hasher.deriveToCurve(b).toBytes()))}),`);
  }
  out.push("  ]");
  out.push("  for r in rows {");
  out.push("    match Ristretto255Point::from_uniform_bytes(r255n_hex(r.0)) {");
  out.push("      Ok(p) => r255n_eq(\"uniform \" + r.0, p.encode(), r.1)");
  out.push("      Err(_) => panic(\"from_uniform_bytes refused 64 bytes\")");
  out.push("    }");
  out.push("  }");
  out.push("}\n");
}

// expand_message_xmd SHA-512: lengths around the block edges and up to 255 blocks, DSTs of 1, 255, 256 and 300 bytes.
{
  const msgs = ["", "abc", "abcdef0123456789", "q128_" + "q".repeat(128), "a512_" + "a".repeat(512), "中文 emoji 🙂"];
  const dsts = ["QUUX-V01-CS02-with-expander-SHA512-256", "D", "E".repeat(255), "F".repeat(256), "G".repeat(300)];
  const lens = [1, 32, 63, 64, 65, 127, 128, 129, 255, 256, 1000];
  out.push("///|");
  out.push('test "noble expand_message_xmd SHA-512: lengths and DST sizes" {');
  out.push("  let rows : Array[(String, String, Int, String)] = [");
  const rnd = stream("xmd/pick");
  for (const m of msgs) for (const d of dsts) {
    const picks = [lens[rnd(1)[0] % lens.length], lens[rnd(1)[0] % lens.length]];
    for (const n of picks) out.push(`    (${pstr(m)}, ${pstr(d)}, ${n}, ${pstr(hex(expand_message_xmd(utf8(m), utf8(d), n, sha512)))}),`);
  }
  out.push("  ]");
  out.push("  for r in rows {");
  out.push("    match expand_message_xmd_sha512(r.0.to_bytes(), r.1.to_bytes(), r.2) {");
  out.push("      Ok(u) => r255n_eq(\"xmd \" + r.2.to_string(), u, r.3)");
  out.push("      Err(_) => panic(\"xmd refused a valid length\")");
  out.push("    }");
  out.push("  }");
  out.push("}\n");
  out.push("///|");
  out.push('test "noble expand_message_xmd SHA-512: the longest output (255 blocks), by its SHA-512" {');
  for (const [m, d, n] of [["abc", "QUUX-V01-CS02-with-expander-SHA512-256", 16320], ["", "G".repeat(300), 16320], ["x", "D", 16257]]) {
    const u = expand_message_xmd(utf8(m), utf8(d), n, sha512);
    out.push(`  match expand_message_xmd_sha512(${pstr(m)}.to_bytes(), ${pstr(d)}.to_bytes(), ${n}) {`);
    out.push(`    Ok(u) => {`);
    out.push(`      if u.length() != ${n} {`);
    out.push(`        panic("length")`);
    out.push(`      }`);
    out.push(`      r255n_eq("xmd ${n}", sha512(u), ${pstr(hex(sha512(u)))})`);
    out.push(`    }`);
    out.push(`    Err(_) => panic("xmd refused ${n}")`);
    out.push("  }");
  }
  out.push("}\n");
}

// hash_to_ristretto255 (RFC 9380 Appendix B).
{
  const cases = [["", "QUUX-V01-CS02-with-ristretto255_XMD:SHA-512_R255MAP_RO_"], ["abc", "QUUX-V01-CS02-with-ristretto255_XMD:SHA-512_R255MAP_RO_"],
    ["abcdef0123456789", "QUUX-V01-CS02-with-ristretto255_XMD:SHA-512_R255MAP_RO_"], ["a512_" + "a".repeat(512), "QUUX-V01-CS02-with-ristretto255_XMD:SHA-512_R255MAP_RO_"],
    ["", "ristretto255_XMD:SHA-512_R255MAP_RO_"], ["hello noble", "ristretto255_XMD:SHA-512_R255MAP_RO_"], ["中文 emoji 🙂", "stillfail-pair/1"],
    ["x", "D"], ["x", "E".repeat(255)], ["x", "F".repeat(256)], ["y", "G".repeat(300)]];
  out.push("///|");
  out.push('test "noble ristretto255_hasher.hashToCurve" {');
  out.push("  let rows : Array[(String, String, String)] = [");
  for (const [m, d] of cases) out.push(`    (${pstr(m)}, ${pstr(d)}, ${pstr(hex(ristretto255_hasher.hashToCurve(utf8(m), { DST: d }).toBytes()))}),`);
  out.push("  ]");
  out.push("  for r in rows {");
  out.push("    match ristretto255_hash_to_group(r.0.to_bytes(), r.1.to_bytes()) {");
  out.push("      Ok(p) => r255n_eq(\"h2g \" + r.0, p.encode(), r.2)");
  out.push("      Err(_) => panic(\"hash_to_group refused\")");
  out.push("    }");
  out.push("  }");
  out.push("}\n");
}

// Scalars mod l: reduction of 64 and 32 bytes, add, sub, mul, negate, canonical check.
{
  const rnd = stream("ristretto255/scalars");
  const ff32 = new Uint8Array(32).fill(0xff);
  const specials32 = [new Uint8Array(32), bigToLe32(1n), bigToLe32(L - 1n), bigToLe32(L), bigToLe32(L + 1n), bigToLe32(2n * L), ff32];
  const s32 = specials32.concat(Array.from({ length: 17 }, () => rnd(32)));
  out.push("///|");
  out.push('test "noble scalars mod l: mod_l, add, sub, mul, negate, canonical" {');
  out.push("  let rows : Array[(String, String, String, String, String, String, String, Bool)] = [");
  for (let i = 0; i < s32.length; i++) {
    const a = s32[i], b = s32[(i * 7 + 3) % s32.length];
    const A = leToBig(a), B = leToBig(b);
    out.push(`    (${pstr(hex(a))}, ${pstr(hex(b))}, ${pstr(hex(bigToLe32(A % L)))}, ${pstr(hex(bigToLe32((A + B) % L)))}, ${pstr(hex(bigToLe32(((A - B) % L + L) % L)))}, ${pstr(hex(bigToLe32((A * B) % L)))}, ${pstr(hex(bigToLe32((L - A % L) % L)))}, ${A < L}),`);
  }
  out.push("  ]");
  out.push("  for r in rows {");
  out.push("    r255n_check_scalar_row(r.0, r.1, r.2, r.3, r.4, r.5, r.6, r.7)");
  out.push("  }");
  out.push("}\n");
  const s64 = [new Uint8Array(64), new Uint8Array(64).fill(0xff)].concat(Array.from({ length: 22 }, () => rnd(64)));
  out.push("///|");
  out.push('test "noble scalars mod l: scalar_reduce_64" {');
  out.push("  let rows : Array[(String, String)] = [");
  for (const b of s64) out.push(`    (${pstr(hex(b))}, ${pstr(hex(bigToLe32(Fn.create(leToBig(b)))))}),`);
  out.push("  ]");
  out.push("  for r in rows {");
  out.push("    match ristretto255_scalar_reduce_64(r255n_hex(r.0)) {");
  out.push("      Ok(s) => r255n_eq(\"reduce_64\", s, r.1)");
  out.push("      Err(_) => panic(\"reduce_64 refused 64 bytes\")");
  out.push("    }");
  out.push("  }");
  out.push("}");
}
writeFileSync(fileURLToPath(new URL("../ristretto255_noble_test.pion", import.meta.url)), out.join("\n") + "\n");
