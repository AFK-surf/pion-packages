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
@fragment
fn fs_main(@builtin(position) frag : vec4f) -> @location(0) vec4f {
  let N = normalize(face_direction(p.a.x, (frag.xy - p.b.xy) / p.a.y));
  let roughness = p.a.z;
  let source_lod = p.a.w;
  let source_size = i32(p.b.z);
  let alpha = roughness * roughness;
  let alpha2 = alpha * alpha;
  let texel_size = 2.0 / f32(source_size);
  var prefiltered = vec3f(0.0);
  var total_weight = 0.0;
  for (var face = 0; face < 3; face = face + 1) {
    for (var y = 0; y < source_size; y = y + 1) {
      for (var x = 0; x < source_size; x = x + 1) {
        let uv = (vec2f(f32(x), f32(y)) + 0.5) * texel_size - 1.0;
        var texel_direction = vec3f(uv, 1.0);
        if (face == 0) {
          texel_direction = vec3f(1.0, uv);
        } else if (face == 1) {
          texel_direction = vec3f(uv.x, 1.0, uv.y);
        }
        let inv_distance = inverseSqrt(1.0 + dot(uv, uv));
        var NdotL = dot(N, texel_direction);
        if (NdotL < 0.0) {
          texel_direction = texel_direction * -1.0;
        }
        NdotL = abs(NdotL) * inv_distance;
        let d = 1.0 + alpha2 + (alpha2 - 1.0) * NdotL;
        let weight = NdotL * inv_distance * inv_distance * inv_distance / (d * d);
        prefiltered = prefiltered + src_lod(texel_direction, source_lod) * weight;
        total_weight = total_weight + weight;
      }
    }
  }
  return vec4f(prefiltered / total_weight, 1.0);
}
