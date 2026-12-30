// Reference for bench/pion_fmt: ECMAScript Number::toString over the same values.
const kind = process.argv[2];
const f = new Float64Array(1);
const w = new Uint32Array(f.buffer);
let s = 2463534242;
const next = () => {
  s ^= s << 13;
  s ^= s >>> 17;
  s ^= s << 5;
  return s >>> 0;
};
const vs = [];
while (vs.length < 100000) {
  const hi = next();
  const lo = next();
  let d;
  if (kind === "int") d = hi % 1000000;
  else if (kind === "milli") d = (hi % 1000000000) / 1000;
  else {
    w[0] = lo;
    w[1] = hi;
    d = f[0];
  }
  if (Number.isFinite(d)) vs.push(d);
}
let total = 0;
for (let r = 0; r < 10; r++) for (const d of vs) total += String(d).length;
console.log(vs.slice(0, 1000).map(String).join("\n") + "\n" + total);
