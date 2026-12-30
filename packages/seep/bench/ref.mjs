import assert from "node:assert/strict";

function decodeTcp(raw) {
  const [, , , , version, role, flags, reserved] = raw;
  assert.equal(raw.toString("ascii", 0, 4), "SEEP");
  assert.equal(version, 1);
  assert.ok(role === 108 || role === 100);
  assert.equal(reserved, 0);
  assert.ok(flags === 0 || flags === 1);
  assert.equal(raw.length, flags === 1 ? 56 : 40);
  return {
    role: String.fromCharCode(role),
    slot: raw.subarray(8, 40),
    mac: flags ? raw.subarray(40) : null,
  };
}

function decodePath(path) {
  const fields = /^[/]v1[/]meet[/]([\da-f]{64})[?]r=([ld])(?:&m=([\da-f]{32}))?$/.exec(path);
  assert.ok(fields);
  return {
    role: fields[2],
    slot: Buffer.from(fields[1], "hex"),
    mac: fields[3] ? Buffer.from(fields[3], "hex") : null,
  };
}

function encodeTcp({ role, slot, mac }) {
  const prefix = Buffer.from([83, 69, 69, 80, 1, role.charCodeAt(0), mac ? 1 : 0, 0]);
  return Buffer.concat(mac ? [prefix, slot, mac] : [prefix, slot]);
}

const output = [];
let length = 0;
for (let i = 0; i < 100_000; ++i) {
  const authenticated = i % 4 >= 2;
  const raw = Buffer.alloc(authenticated ? 56 : 40);
  raw.write("SEEP");
  raw[4] = 1;
  raw[5] = i % 2 === 0 ? 108 : 100;
  raw[6] = authenticated ? 1 : 0;
  for (let j = 8; j < raw.length; ++j) {
    raw[j] = (i * 17 + j * 31) & 255;
  }
  const { role, slot, mac } = decodeTcp(raw);
  const path = `/v1/meet/${slot.toString("hex")}?r=${role}${mac ? `&m=${mac.toString("hex")}` : ""}`;
  assert.ok(encodeTcp(decodePath(path)).equals(raw));
  length += path.length;
  if (i % 257 === 0) output.push(path);
}
output.push(String(length));
console.log(output.join("\n"));
