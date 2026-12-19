// Node.js reference implementation for `seep_s3` head-to-head benchmark (stdout SHA-256 parity).
import crypto from "node:crypto";

const ACCESS_KEY = "AKIDEXAMPLE";
const SECRET_KEY = "wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY";
const REGION = "us-east-1";
const SERVICE = "s3";
const AMZ_DATE = "20261219T120000Z";
const DATE_STAMP = "20261219";

function sha256Hex(buf) {
  return crypto.createHash("sha256").update(buf).digest("hex");
}

function hmacSha256(key, msg) {
  return crypto.createHmac("sha256", key).update(msg).digest();
}

function signPut(key, payload) {
  const path = "/bench-bucket/" + key;
  const payloadHash = sha256Hex(payload);
  const headers = [
    ["content-length", String(payload.length)],
    ["content-type", "application/octet-stream"],
    ["host", "storage.example.net"],
    ["if-none-match", "*"],
    ["x-amz-content-sha256", payloadHash],
    ["x-amz-date", AMZ_DATE],
  ];
  const canonHdrs = headers.map(([k, v]) => `${k}:${v}\n`).join("");
  const signedHdrs = headers.map(([k]) => k).join(";");
  const canonReq = `PUT\n${path}\n\n${canonHdrs}\n${signedHdrs}\n${payloadHash}`;
  const scope = `${DATE_STAMP}/${REGION}/${SERVICE}/aws4_request`;
  const sts = `AWS4-HMAC-SHA256\n${AMZ_DATE}\n${scope}\n${sha256Hex(Buffer.from(canonReq))}`;
  const kDate = hmacSha256(Buffer.from("AWS4" + SECRET_KEY), DATE_STAMP);
  const kRegion = hmacSha256(kDate, REGION);
  const kService = hmacSha256(kRegion, SERVICE);
  const kSigning = hmacSha256(kService, "aws4_request");
  const sig = crypto.createHmac("sha256", kSigning).update(sts).digest("hex");
  return `AWS4-HMAC-SHA256 Credential=${ACCESS_KEY}/${scope}, SignedHeaders=${signedHdrs}, Signature=${sig}`;
}

function parseListSizes(xml) {
  let sum = 0n;
  const re = /<Contents>[\s\S]*?<Key>([^<]+)<\/Key>[\s\S]*?<Size>(\d+)<\/Size>[\s\S]*?<\/Contents>/g;
  let m;
  while ((m = re.exec(xml)) !== null) {
    if (!m[1].startsWith("snap/")) throw new Error("out of prefix");
    sum += BigInt(m[2]);
  }
  return sum;
}

const xmlBody =
  '<?xml version="1.0" encoding="UTF-8"?>' +
  '<ListBucketResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/">' +
  "<Name>bench-bucket</Name><Prefix>snap/</Prefix><KeyCount>3</KeyCount><IsTruncated>false</IsTruncated>" +
  "<Contents><Key>snap/001.bin</Key><Size>1024</Size><ETag>&quot;e1&quot;</ETag></Contents>" +
  "<Contents><Key>snap/002.bin</Key><Size>2048</Size><ETag>&quot;e2&quot;</ETag></Contents>" +
  "<Contents><Key>snap/003.bin</Key><Size>4096</Size><ETag>&quot;e3&quot;</ETag></Contents>" +
  "</ListBucketResult>";

const payload = Buffer.from("benchmark-payload-bytes-0123456789");
let totalSize = 0n;
let lastAuth = "";
for (let i = 0; i < 2000; i++) {
  lastAuth = signPut(`snap/obj-${i}.bin`, payload);
  totalSize += parseListSizes(xmlBody);
}
console.log(`total_size=${totalSize}`);
console.log(`last_auth=${lastAuth}`);
