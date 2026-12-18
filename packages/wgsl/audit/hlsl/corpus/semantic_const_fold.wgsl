struct Pair { a : f32, b : vec3f, }
fn helper_ptr(p : ptr<function, vec4f>) { (*p).y = (*p).y + 10.0; }
fn first_m() -> mat4x4f { return mat4x4f(vec4f(1.0, 2.0, 3.0, 4.0), vec4f(5.0, 6.0, 7.0, 8.0), vec4f(9.0, 10.0, 11.0, 12.0), vec4f(13.0, 14.0, 15.0, 16.0)); }
@fragment fn t_mat_vec() -> @location(0) vec4f { return first_m() * vec4f(1.0, 0.5, 0.25, 2.0); }
@fragment fn t_vec_mat() -> @location(0) vec4f { return vec4f(1.0, 0.5, 0.25, 2.0) * first_m(); }
@fragment fn t_mat_mat() -> @location(0) vec4f {
  let b = mat4x4f(vec4f(1.0, 0.0, 0.0, 1.0), vec4f(0.0, 2.0, 0.0, 0.0), vec4f(1.0, 0.0, 3.0, 0.0), vec4f(0.0, 0.0, 0.0, 1.0));
  return (first_m() * b) * vec4f(1.0, 1.0, 1.0, 1.0);
}
@fragment fn t_index() -> @location(0) vec4f { let m = first_m(); return vec4f(m[2].xy, m[1][2], m[3].w); }
@fragment fn t_transpose() -> @location(0) vec4f { return transpose(first_m())[0]; }
@fragment fn t_mat3() -> @location(0) vec4f {
  let m = mat3x3f(2.0, 0.0, 1.0, 1.0, 3.0, 0.0, 0.0, 1.0, 4.0);
  return vec4f(m[1], determinant(m));
}
@fragment fn t_mat2x3() -> @location(0) vec4f {
  let m = mat2x3f(vec3f(1.0, 2.0, 3.0), vec3f(4.0, 5.0, 6.0));
  let r = m * vec2f(1.0, 2.0);
  let s = vec3f(1.0, 0.0, 1.0) * m;
  return vec4f(r.xz, s);
}
@fragment fn t_compound() -> @location(0) vec4f {
  var m = first_m();
  m *= mat4x4f(vec4f(0.0, 1.0, 0.0, 0.0), vec4f(1.0, 0.0, 0.0, 0.0), vec4f(0.0, 0.0, 1.0, 0.0), vec4f(0.0, 0.0, 0.0, 1.0));
  var v = vec4f(1.0, 2.0, 3.0, 4.0);
  v *= first_m();
  return vec4f(m[0].x, m[1].x, v.x, v.w);
}
@fragment fn t_int_div() -> @location(0) vec4f {
  var a = -7;
  var z = 0;
  let q = a / 2;
  let r = a % 2;
  let dz = a / z;
  let mz = a % z;
  return vec4f(f32(q), f32(r), f32(dz), f32(mz));
}
@fragment fn t_int_min() -> @location(0) vec4f {
  var a = -2147483647 - 1;
  var m1 = -1;
  var u = 9u;
  var uz = 0u;
  return vec4f(f32(a / m1 == a), f32(a % m1), f32(u / uz), f32(u % uz));
}
@fragment fn t_math() -> @location(0) vec4f {
  return vec4f(fract(-1.25), round(2.5), sign(-3.0), -7.5 % 2.0);
}
@fragment fn t_math2() -> @location(0) vec4f {
  return vec4f(round(3.5), round(-2.5), inverseSqrt(4.0), mix(2.0, 4.0, 0.25));
}
@fragment fn t_splat() -> @location(0) vec4f {
  let a = vec3f(2.0);
  let b = vec2<f32>();
  return vec4f(a.x + a.y + a.z, b, select(1.0, 5.0, a.x > 1.0));
}
@fragment fn t_select_vec() -> @location(0) vec4f {
  return select(vec4f(1.0, 2.0, 3.0, 4.0), vec4f(10.0, 20.0, 30.0, 40.0), vec4<bool>(true, false, true, false));
}
@fragment fn t_bits() -> @location(0) vec4f {
  return vec4f(f32(countLeadingZeros(1u)), f32(countTrailingZeros(8u)), f32(firstLeadingBit(-1i)), f32(extractBits(0xF0u, 4u, 4u)));
}
@fragment fn t_bits2() -> @location(0) vec4f {
  return vec4f(f32(insertBits(0u, 5u, 4u, 3u)), f32(extractBits(-16i, 2u, 4u)), f32(countOneBits(255u)), f32(bitcast<u32>(1.0) >> 16u));
}
@fragment fn t_pack() -> @location(0) vec4f {
  let p = pack4x8unorm(vec4f(1.0, 0.0, 0.5, 1.0));
  let u = unpack4x8snorm(0x7f81u);
  return vec4f(f32(p & 0xffffu), f32(p >> 16u), u.x, u.y);
}
@fragment fn t_modf() -> @location(0) vec4f {
  let m = modf(-2.5);
  let f = frexp(12.0);
  return vec4f(m.fract, m.whole, f.fract, f32(f.exp));
}
@fragment fn t_loop() -> @location(0) vec4f {
  var s = 0;
  var i = 0;
  loop {
    if i >= 6 { break; }
    if i == 2 { continue; }
    s += i;
    continuing { i += 1; }
  }
  var t = 0;
  for (var k = 0; k < 4; k++) { if k == 1 { continue; } t += k * 10; }
  var w = 0;
  switch (s) { case 13: { w = 1; } case 1, 2, default: { w = 2; } }
  return vec4f(f32(s), f32(i), f32(t), f32(w));
}
@fragment fn t_struct() -> @location(0) vec4f {
  let p = Pair(1.5, vec3f(2.0, 3.0, 4.0));
  var q = vec4f(1.0);
  helper_ptr(&q);
  let r = &q;
  (*r).z = 7.0;
  return vec4f(p.a + p.b.z, q.y, q.z, f32(Pair().a));
}
@fragment fn t_array() -> @location(0) vec4f {
  let arr = array<vec2f, 3>(vec2f(1.0, 2.0), vec2f(3.0, 4.0), vec2f(5.0, 6.0));
  var z : array<f32, 4>;
  z[2] = arr[1].y + arr[2].x;
  return vec4f(z[0], z[2], arr[0].y, f32(arrayLength_dummy()));
}
fn arrayLength_dummy() -> i32 { return 3; }
@fragment fn t_loop_scope() -> @location(0) vec4f {
  var i = 0;
  var s = 0;
  loop {
    let done = i >= 4;
    var t = i * 2;
    s += t;
    continuing { i += 1; break if done; }
  }
  var j = 0;
  var c = 0;
  loop {
    let k = j + 1;
    if k == 3 { j = k; continue; }
    switch k { case 5: { c += 100; } default: { c += k; } }
    continuing { j = k; break if k >= 6; }
  }
  return vec4f(f32(s), f32(i), f32(j), f32(c));
}
@fragment fn t_int_vec_div() -> @location(0) vec4f {
  var a = vec4i(-7, 7, -2147483647 - 1, 9);
  var b = vec4i(2, 0, -1, -4);
  let q = a / b;
  return vec4f(f32(q.x), f32(q.y), f32(q.z == a.z), f32(q.w));
}
@fragment fn t_int_vec_mod() -> @location(0) vec4f {
  var a = vec4i(-7, 7, -2147483647 - 1, 9);
  var b = vec4i(2, 0, -1, -4);
  let r = a % b;
  return vec4f(r);
}
