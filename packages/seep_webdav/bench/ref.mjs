// Node.js reference implementation for `seep_webdav` head-to-head benchmark (stdout SHA-256 parity).

const BASE_PATH = "/remote.php/dav/files/alice/";
const ORIGIN = "https://dav.example.net";
const AUTH = "Basic " + Buffer.from("alice:app-pass-01").toString("base64");

function parsePropfindBytes(xml) {
  let sum = 0n;
  const re = /<d:response><d:href>([^<]+)<\/d:href>[\s\S]*?<d:status>HTTP\/1\.1 200 OK<\/d:status>[\s\S]*?<\/d:response>/g;
  let m;
  while ((m = re.exec(xml)) !== null) {
    const href = decodeURIComponent(m[1]);
    if (!href.startsWith(BASE_PATH)) throw new Error("traversal");
    const rel = href.slice(BASE_PATH.length).replace(/\/$/, "");
    if (rel === "snap") continue;
    const lenMatch = /<d:getcontentlength>(\d+)<\/d:getcontentlength>/.exec(m[0]);
    if (lenMatch) sum += BigInt(lenMatch[1]);
  }
  return sum;
}

const xmlBody =
  '<?xml version="1.0"?>' +
  '<d:multistatus xmlns:d="DAV:">' +
  "<d:response><d:href>/remote.php/dav/files/alice/snap/</d:href><d:propstat><d:prop><d:resourcetype><d:collection/></d:resourcetype></d:prop><d:status>HTTP/1.1 200 OK</d:status></d:propstat></d:response>" +
  "<d:response><d:href>/remote.php/dav/files/alice/snap/a.bin</d:href><d:propstat><d:prop><d:resourcetype/><d:getcontentlength>1024</d:getcontentlength></d:prop><d:status>HTTP/1.1 200 OK</d:status></d:propstat></d:response>" +
  "<d:response><d:href>/remote.php/dav/files/alice/snap/b.bin</d:href><d:propstat><d:prop><d:resourcetype/><d:getcontentlength>2048</d:getcontentlength></d:prop><d:status>HTTP/1.1 200 OK</d:status></d:propstat></d:response>" +
  "</d:multistatus>";

let totalBytes = 0n;
let lastDest = "";
for (let i = 0; i < 2000; i++) {
  totalBytes += parsePropfindBytes(xmlBody);
  const _auth = AUTH;
  lastDest = `${ORIGIN}${BASE_PATH}snap/item-${i}.bin`;
}
console.log(`total_bytes=${totalBytes}`);
console.log(`last_dest=${lastDest}`);
