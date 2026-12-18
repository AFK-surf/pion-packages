struct P { f : vec4f, u : vec4u, i : vec4i, }
@group(0) @binding(0) var<uniform> p : P;
@fragment
fn fs_main() -> @location(0) vec4f {
  let a = fma(p.f.x, p.f.y, p.f.z) + fma(p.f, p.f, p.f).w;
  let b = countOneBits(p.u.x) + countOneBits(p.u).y + reverseBits(p.u.x) + reverseBits(p.u).z;
  let c = countLeadingZeros(p.u.x) + countLeadingZeros(p.u).y + countTrailingZeros(p.u.x) + countTrailingZeros(p.u).w;
  let d = firstLeadingBit(p.u.x) + firstLeadingBit(p.u).y + firstTrailingBit(p.u.x) + firstTrailingBit(p.u).z;
  let e = firstLeadingBit(p.i.x) + firstLeadingBit(p.i).y + firstTrailingBit(p.i.x) + firstTrailingBit(p.i).z;
  let g = countOneBits(p.i.x) + reverseBits(p.i).w + countLeadingZeros(p.i.y) + countTrailingZeros(p.i).x;
  let q = vec4i(p.i.xy / p.i.zw, p.i.zw % p.i.xy) + p.i % p.i.wzyx + vec4i(p.i.x / p.i.y, p.i.x % p.i.z, 0, 0);
  return vec4f(a, f32(b + c + d), f32(e + g), f32(q.x + q.y + q.z + q.w));
}
@vertex
fn vs_main(@location(0) x : vec4f) -> @builtin(position) vec4f {
  return x * f32(countOneBits(p.u.x) + firstLeadingBit(p.u.y)) + vec4f(fma(x.x, x.y, x.z)) + vec4f(vec2f(p.i.xy / p.i.zw), 0.0, 1.0);
}
