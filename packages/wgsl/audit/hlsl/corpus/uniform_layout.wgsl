struct Inner { a : vec3f, b : f32, }
struct U {
  m3 : mat3x3f,
  f : f32,
  v3 : vec3f,
  g : f32,
  v2 : vec2f,
  @align(16) h : f32,
  @size(32) s : vec4f,
  inner : Inner,
  arr : array<vec4f, 2>,
  m4 : mat4x4f,
  arr3 : array<mat3x3f, 2>,
  tail : f32,
  m43 : mat4x3f,
  t2 : vec2f,
}
@group(0) @binding(0) var<uniform> u : U;
@group(0) @binding(1) var<uniform> plain : mat4x4f;
@group(1) @binding(0) var<uniform> arr : array<vec4f, 3>;
@fragment fn fs_main() -> @location(0) vec4f {
  let x = u.m3 * u.v3 + vec3f(u.f, u.g, u.h) + u.inner.a * u.inner.b + u.arr3[1] * vec3f(u.tail);
  let y = vec4f(u.m43 * u.m4[1], 0.0) + u.s + u.arr[1] + vec4f(u.v2, u.t2) + plain[2] + arr[2];
  return vec4f(x, 1.0) + vec4f(y.xyz, 0.0);
}
