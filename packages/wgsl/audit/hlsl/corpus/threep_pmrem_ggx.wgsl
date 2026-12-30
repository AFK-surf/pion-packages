const PI : f32 = 3.141592653589793;
struct P {
  a : vec4f,
  b : vec4f,
};
@group(0) @binding(0) var<uniform> p : P;
struct VsOut {
  @builtin(position) position : vec4f,
};
@vertex
fn vs_main(@location(0) position : vec2f) -> VsOut {
  var o : VsOut;
  o.position = vec4f(position, 0.0, 1.0);
  return o;
}
// Direction of the texel at (s, t) of a cube face (OpenGL ES 3.0 table 3.21 inverted).
fn face_direction(face : f32, st : vec2f) -> vec3f {
  let sc = st.x * 2.0 - 1.0;
  let tc = st.y * 2.0 - 1.0;
  if (face == 0.0) {
    return vec3f(1.0, -tc, -sc);
  }
  if (face == 1.0) {
    return vec3f(-1.0, -tc, sc);
  }
  if (face == 2.0) {
    return vec3f(sc, 1.0, tc);
  }
  if (face == 3.0) {
    return vec3f(sc, -1.0, -tc);
  }
  if (face == 4.0) {
    return vec3f(sc, -tc, 1.0);
  }
  return vec3f(-sc, -tc, -1.0);
}
// Face and (s, t) of a direction (OpenGL ES 3.0 table 3.21).
fn cube_face(dir : vec3f) -> vec3f {
  let a = abs(dir);
  var face = 0.0;
  var sc = 0.0;
  var tc = 0.0;
  var ma = 0.0;
  if (a.x >= a.y && a.x >= a.z) {
    ma = a.x;
    if (dir.x >= 0.0) {
      face = 0.0;
      sc = -dir.z;
    } else {
      face = 1.0;
      sc = dir.z;
    }
    tc = -dir.y;
  } else if (a.y >= a.z) {
    ma = a.y;
    sc = dir.x;
    if (dir.y >= 0.0) {
      face = 2.0;
      tc = dir.z;
    } else {
      face = 3.0;
      tc = -dir.z;
    }
  } else {
    ma = a.z;
    tc = -dir.y;
    if (dir.z >= 0.0) {
      face = 4.0;
      sc = dir.x;
    } else {
      face = 5.0;
      sc = -dir.x;
    }
  }
  var st = vec2f(0.5);
  if (ma > 0.0) {
    st = vec2f(sc, tc) * (0.5 / ma) + 0.5;
  }
  return vec3f(face, st);
}
@group(0) @binding(2) var t_src : texture_2d<f32>;
@group(2) @binding(0) var s_src : sampler;
const SRC_SIZE : f32 = 256.0;
const SRC_MAX : f32 = 5.0;
const SRC_ATLAS : vec2f = vec2f(1548.0, 516.0);
fn src_level(dir : vec3f, level : f32) -> vec3f {
  let fst = cube_face(dir);
  let size = SRC_SIZE * exp2(-level);
  let y0 = SRC_SIZE * (2.0 - 2.0 * exp2(-level)) + 2.0 * level;
  let x0 = fst.x * (size + 2.0);
  let uv = (vec2f(x0, y0) + 1.0 + fst.yz * size) / SRC_ATLAS;
  return textureSampleLevel(t_src, s_src, uv, 0.0).rgb;
}
fn src_lod(dir : vec3f, lod_in : f32) -> vec3f {
  let lod = clamp(lod_in, 0.0, SRC_MAX);
  let l0 = floor(lod);
  let frac = lod - l0;
  let c0 = src_level(dir, l0);
  if (frac == 0.0) {
    return c0;
  }
  let c1 = src_level(dir, min(l0 + 1.0, SRC_MAX));
  return mix(c0, c1, frac);
}
fn radicalInverse_VdC(bits_in : u32) -> f32 {
  var bits = bits_in;
  bits = (bits << 16u) | (bits >> 16u);
  bits = ((bits & 0x55555555u) << 1u) | ((bits & 0xAAAAAAAAu) >> 1u);
  bits = ((bits & 0x33333333u) << 2u) | ((bits & 0xCCCCCCCCu) >> 2u);
  bits = ((bits & 0x0F0F0F0Fu) << 4u) | ((bits & 0xF0F0F0F0u) >> 4u);
  bits = ((bits & 0x00FF00FFu) << 8u) | ((bits & 0xFF00FF00u) >> 8u);
  return f32(bits) * 2.3283064365386963e-10;
}
fn hammersley(i : u32, n : u32) -> vec2f {
  return vec2f(f32(i) / f32(n), radicalInverse_VdC(i));
}
@fragment
fn fs_main(@builtin(position) frag : vec4f) -> @location(0) vec4f {
  let N = normalize(face_direction(p.a.x, (frag.xy - p.b.xy) / p.a.y));
  let roughness = p.a.z;
  let lod_bias = p.a.w;
  if (roughness < 0.001) {
    return vec4f(src_lod(N, 0.0), 1.0);
  }
  let alpha = roughness * roughness;
  let alpha2 = alpha * alpha;
  var up = vec3f(1.0, 0.0, 0.0);
  if (abs(N.z) < 0.999) {
    up = vec3f(0.0, 0.0, 1.0);
  }
  let tangent = normalize(cross(up, N));
  let bitangent = cross(N, tangent);
  var prefiltered = vec3f(0.0);
  var total_weight = 0.0;
  for (var i = 0u; i < 256u; i = i + 1u) {
    let Xi = hammersley(i, 256u);
    let invQ = 1.0 / (1.0 - Xi.x + alpha2 * Xi.x);
    let NdotL = (1.0 - Xi.x - alpha2 * Xi.x) * invQ;
    if (NdotL > 0.0) {
      let phi = 2.0 * PI * Xi.y;
      let sinTheta = 2.0 * alpha * sqrt(Xi.x * (1.0 - Xi.x)) * invQ;
      let L = N * NdotL + (tangent * cos(phi) + bitangent * sin(phi)) * sinTheta;
      let d = alpha2 * invQ;
      let lod = max(log2(d) + lod_bias, 0.0);
      prefiltered = prefiltered + src_lod(L, lod) * NdotL;
      total_weight = total_weight + NdotL;
    }
  }
  return vec4f(prefiltered / total_weight, 1.0);
}
