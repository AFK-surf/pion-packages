#!/usr/bin/env node
// Reference 5-level charset sniffer & decoder using Node.js WHATWG TextDecoder (V8/ICU)
// Produces byte-identical stdout to `charset_sniff_bench_pion` for SHA-256 verification.

import fs from "node:fs";

const decUtf8Fatal = new TextDecoder("utf-8", { fatal: true, ignoreBOM: true });
const decCache = new Map();

function getDecoder(label, fatal) {
  const key = `${label}:${fatal ? 1 : 0}`;
  let d = decCache.get(key);
  if (!d) {
    d = new TextDecoder(label, { fatal, ignoreBOM: false });
    decCache.set(key, d);
  }
  return d;
}

function hashStr(s) {
  const b = Buffer.from(s, "utf8");
  let h = 216613626;
  for (let i = 0; i < b.length; i++) {
    h = ((h ^ b[i]) * 31) & 0x7fffffff;
  }
  return h;
}

function sniffBom(buf) {
  if (buf.length >= 3 && buf[0] === 0xef && buf[1] === 0xbb && buf[2] === 0xbf) return "utf-8";
  if (buf.length >= 2 && buf[0] === 0xff && buf[1] === 0xfe) return "utf-16le";
  if (buf.length >= 2 && buf[0] === 0xfe && buf[1] === 0xff) return "utf-16be";
  return null;
}

function parseHttpCharset(ct) {
  if (!ct) return null;
  const idx = ct.indexOf(";");
  if (idx < 0) return null;
  const parts = ct.slice(idx + 1).split(";");
  for (const raw of parts) {
    const eq = raw.indexOf("=");
    if (eq <= 0) continue;
    const name = raw.slice(0, eq).trim().toLowerCase();
    if (name !== "charset") continue;
    let val = raw.slice(eq + 1).trim();
    if ((val.startsWith('"') && val.endsWith('"')) || (val.startsWith("'") && val.endsWith("'"))) {
      val = val.slice(1, -1).trim();
    }
    const lower = val.toLowerCase();
    if (lower) return lower;
  }
  return null;
}

function extractHtmlMetaCharset(buf) {
  const head = buf.subarray(0, Math.min(buf.length, 4096)).toString("latin1");
  const m1 = /<meta\b[^>]*\bcharset\s*=\s*["']?\s*([A-Za-z0-9._-]+)\s*["']?/i.exec(head);
  if (m1) return m1[1].toLowerCase();
  const m2 = /<meta\b[^>]*\bcontent\s*=\s*["']([^"']*)["']/i.exec(head);
  if (m2) return parseHttpCharset(m2[1]);
  return null;
}

function scoreText(s) {
  let score = 0;
  for (let i = 0; i < s.length && i < 8192; i++) {
    const cp = s.charCodeAt(i);
    if (cp >= 0x4e00 && cp <= 0x9fff) score += 2;
    else if ((cp >= 0x3040 && cp <= 0x30ff)) score += 3;
    else if (cp >= 0x3000 && cp <= 0x303f) score += 2;
    else if (cp === 0xfffd) score -= 50;
  }
  return score;
}

function decodeWithDetection(buf, header) {
  const bom = sniffBom(buf);
  if (bom) {
    return { label: bom, text: getDecoder(bom, false).decode(buf) };
  }
  const httpCs = parseHttpCharset(header);
  if (httpCs) {
    return { label: httpCs, text: getDecoder(httpCs, false).decode(buf) };
  }
  const metaCs = extractHtmlMetaCharset(buf);
  if (metaCs) {
    try {
      const text = getDecoder(metaCs, true).decode(buf);
      return { label: metaCs, text };
    } catch {
      // fall through
    }
  }
  try {
    const text = decUtf8Fatal.decode(buf);
    return { label: "utf-8", text };
  } catch {
    // heuristic CJK
  }
  let bestLabel = "gb18030";
  let bestScore = -1e9;
  let bestText = "";
  for (const cand of ["gb18030", "big5", "shift_jis"]) {
    try {
      const text = getDecoder(cand, true).decode(buf);
      const sc = scoreText(text);
      if (sc > bestScore) {
        bestScore = sc;
        bestLabel = cand;
        bestText = text;
      }
    } catch {
      // not lossless
    }
  }
  if (!bestText) {
    bestText = getDecoder("gb18030", false).decode(buf);
  }
  return { label: bestLabel, text: bestText };
}

const args = process.argv.slice(2);
if (args.length < 1) {
  console.error("usage: node_bench.mjs <corpus.bin> [iters]");
  process.exit(2);
}
const raw = fs.readFileSync(args[0]);
const iters = Math.max(1, parseInt(args[1] || "1", 10) || 1);

const count = raw.readUInt32BE(0);
const headers = [];
const payloads = [];
let pos = 4;
for (let i = 0; i < count; i++) {
  const hlen = raw.readUInt32BE(pos);
  pos += 4;
  headers.push(hlen > 0 ? raw.subarray(pos, pos + hlen).toString("utf8") : null);
  pos += hlen;
  const plen = raw.readUInt32BE(pos);
  pos += 4;
  payloads.push(raw.subarray(pos, pos + plen));
  pos += plen;
}

let totalChars = 0;
let totalHash = 0;
let lastLabels = [];
for (let it = 0; it < iters; it++) {
  const labels = [];
  for (let k = 0; k < count; k++) {
    const rep = decodeWithDetection(payloads[k], headers[k]);
    totalChars += Buffer.byteLength(rep.text, "utf8");
    totalHash = (totalHash ^ hashStr(rep.text)) & 0x7fffffff;
    if (it === iters - 1) labels.push(rep.label);
  }
  if (it === iters - 1) lastLabels = labels;
}

const sample = lastLabels.slice(0, 7).join(",");
console.log(
  `records=${count} iters=${iters} bytes=${totalChars} hash=${totalHash} sample=${sample}`
);
