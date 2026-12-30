const chunk = "Hello, world! 你好世界 — 🚀🔥✨ café naïve résumé Ω≈ç√∫ 0123456789\n";
const text = chunk.repeat(32);
const u16Len = text.length;
const utf8Buf = Buffer.from(text, "utf8");

function toUtf8Off(s, targetU16) {
  let u16 = 0;
  let u8 = 0;
  const n = s.length;
  while (u16 < n && u16 < targetU16) {
    const cp = s.codePointAt(u16);
    if (cp > 0xffff) {
      if (u16 + 2 > targetU16) break;
      u16 += 2;
      u8 += 4;
    } else if (cp >= 0x800) {
      u16 += 1;
      u8 += 3;
    } else if (cp >= 0x80) {
      u16 += 1;
      u8 += 2;
    } else {
      u16 += 1;
      u8 += 1;
    }
  }
  return u8;
}

function fromUtf8Off(buf, targetU8) {
  let u8 = 0;
  let u16 = 0;
  const n = buf.length;
  while (u8 < n && u8 < targetU8) {
    const b = buf[u8];
    if (b < 0x80) {
      u8 += 1;
      u16 += 1;
    } else if ((b & 0xe0) === 0xc0) {
      u8 += 2;
      u16 += 1;
    } else if ((b & 0xf0) === 0xe0) {
      u8 += 3;
      u16 += 1;
    } else {
      u8 += 4;
      u16 += 2;
    }
  }
  return u16;
}

const rounds = 2000;
let unitSum = 0;
let offSum = 0;
for (let r = 0; r < rounds; r++) {
  for (let i = 0; i < text.length; i++) {
    unitSum = (unitSum + text.charCodeAt(i)) >>> 0;
  }
  for (let pos = 0; pos <= u16Len; pos += 64) {
    const u8Off = toUtf8Off(text, pos);
    const back = fromUtf8Off(utf8Buf, u8Off);
    offSum = (offSum + u8Off + back) >>> 0;
  }
}
process.stdout.write(`u16_len=${u16Len} unit_sum=${unitSum} off_sum=${offSum}\n`);
