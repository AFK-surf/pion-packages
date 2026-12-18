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
@group(0) @binding(2) var t_f0 : texture_2d<f32>;
@group(0) @binding(3) var t_f1 : texture_2d<f32>;
@group(0) @binding(4) var t_f2 : texture_2d<f32>;
@group(0) @binding(5) var t_f3 : texture_2d<f32>;
@group(0) @binding(6) var t_f4 : texture_2d<f32>;
@group(0) @binding(7) var t_f5 : texture_2d<f32>;
const SIZE : i32 = 256;
const MAX_LEVEL : i32 = 5;
fn fetch(face : i32, level : i32, ij_in : vec2i) -> vec4f {
  let s = SIZE >> u32(level);
  let ij = clamp(ij_in, vec2i(0), vec2i(s - 1));
  if (face == 0) {
    return textureLoad(t_f0, ij, level);
  }
  if (face == 1) {
    return textureLoad(t_f1, ij, level);
  }
  if (face == 2) {
    return textureLoad(t_f2, ij, level);
  }
  if (face == 3) {
    return textureLoad(t_f3, ij, level);
  }
  if (face == 4) {
    return textureLoad(t_f4, ij, level);
  }
  if (face == 5) {
    return textureLoad(t_f5, ij, level);
  }
  return vec4f(0.0);
}
// The texel next to (i, j) of `face` across an edge: the face and texel the GL
// direction of that texel centre selects.
fn fetch_dir(face : i32, level : i32, ij : vec2i) -> vec4f {
  let s = f32(SIZE >> u32(level));
  let dir = face_direction(f32(face), (vec2f(ij) + 0.5) / s);
  let fst = cube_face(dir);
  let t = vec2i(floor(fst.yz * s));
  return fetch(i32(fst.x), level, t);
}
@fragment
fn fs_main(@builtin(position) frag : vec4f) -> @location(0) vec4f {
  let px = vec2i(floor(frag.xy));
  var y0 = 0;
  var level = -1;
  for (var l = 0; l <= MAX_LEVEL; l = l + 1) {
    let h = (SIZE >> u32(l)) + 2;
    if (level < 0 && px.y < y0 + h) {
      level = l;
    } else if (level < 0) {
      y0 = y0 + h;
    }
  }
  if (level < 0) {
    return vec4f(0.0);
  }
  let s = SIZE >> u32(level);
  let face = px.x / (s + 2);
  if (face > 5) {
    return vec4f(0.0);
  }
  let ij = vec2i(px.x - face * (s + 2) - 1, px.y - y0 - 1);
  let out_i = ij.x < 0 || ij.x >= s;
  let out_j = ij.y < 0 || ij.y >= s;
  if (!out_i && !out_j) {
    return fetch(face, level, ij);
  }
  if (out_i && out_j) {
    // Corner: the average of the three texels that meet there.
    let ci = clamp(ij, vec2i(0), vec2i(s - 1));
    let a = fetch(face, level, ci);
    let b = fetch_dir(face, level, vec2i(ij.x, ci.y));
    let c = fetch_dir(face, level, vec2i(ci.x, ij.y));
    return (a + b + c) / 3.0;
  }
  return fetch_dir(face, level, ij);
}
