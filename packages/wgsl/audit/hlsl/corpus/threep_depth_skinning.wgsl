const PI : f32 = 3.141592653589793;
const RECIPROCAL_PI : f32 = 0.3183098861837907;
const EPSILON : f32 = 1e-6;

struct Frame {
  projection : mat4x4f,
  view : mat4x4f,
  flags : vec4f,
  fog_color : vec4f,
  fog_params : vec4f,
  ambient : vec4f,
  viewport : vec4f,
  target_size : vec4f,
  lights : array<vec4f, 256>,
  shadows : array<vec4f, 48>,
};

struct Object {
  model_view : mat4x4f,
  normal_matrix : mat4x4f,
  map_transform : mat4x4f,
  diffuse : vec4f,
  emissive : vec4f,
  specular : vec4f,
  params : vec4f,
  model : mat4x4f,
  alpha_map_transform : mat4x4f,
  ao_map_transform : mat4x4f,
  emissive_map_transform : mat4x4f,
  normal_map_transform : mat4x4f,
  roughness_map_transform : mat4x4f,
  metalness_map_transform : mat4x4f,
  env_rotation : mat4x4f,
  pbr : vec4f,
  physical : vec4f,
  sheen : vec4f,
  specular2 : vec4f,
};

@group(0) @binding(0) var<uniform> frame : Frame;
@group(0) @binding(1) var<uniform> object : Object;

// normalize() of a zero vector is NaN; degenerate input (zero normals, a light at
// the shaded point, opposite light and view directions) yields a zero vector.
fn safe_normalize(v : vec3f) -> vec3f {
  if (dot(v, v) > 0.0) {
    return normalize(v);
  }
  return vec3f(0.0);
}
// GLSL / WGSL smoothstep is undefined for edge0 >= edge1 (e.g. penumbra = 0 or
// fog near = far): equal edges become a step at the edge.
fn safe_smoothstep(edge0 : f32, edge1 : f32, x : f32) -> f32 {
  if (edge0 == edge1) {
    return select(0.0, 1.0, x >= edge0);
  }
  return smoothstep(edge0, edge1, x);
}
struct Skin {
  bind_matrix : mat4x4f,
  bind_matrix_inverse : mat4x4f,
  bones : array<vec4f, 64>,
};
@group(0) @binding(2) var<uniform> skin : Skin;
fn get_bone_matrix(i : f32) -> mat4x4f {
  let j = clamp(i32(i), 0, 15) * 4;
  return mat4x4f(skin.bones[j], skin.bones[j + 1], skin.bones[j + 2], skin.bones[j + 3]);
}

struct VsIn {
  @location(0) position : vec3f,
  @location(11) skin_index : vec4f,
  @location(12) skin_weight : vec4f,
};

struct VsOut {
  @builtin(position) position : vec4f,
};

@vertex
fn vs_main(i : VsIn) -> VsOut {
  var o : VsOut;
  let bone_mat_x = get_bone_matrix(i.skin_index.x);
  let bone_mat_y = get_bone_matrix(i.skin_index.y);
  let bone_mat_z = get_bone_matrix(i.skin_index.z);
  let bone_mat_w = get_bone_matrix(i.skin_index.w);
  var transformed = i.position;
  let skin_vertex = skin.bind_matrix * vec4f(transformed, 1.0);
  var skinned = vec4f(0.0);
  skinned = skinned + bone_mat_x * skin_vertex * i.skin_weight.x;
  skinned = skinned + bone_mat_y * skin_vertex * i.skin_weight.y;
  skinned = skinned + bone_mat_z * skin_vertex * i.skin_weight.z;
  skinned = skinned + bone_mat_w * skin_vertex * i.skin_weight.w;
  transformed = (skin.bind_matrix_inverse * skinned).xyz;
  var mv_position = vec4f(transformed, 1.0);
  mv_position = object.model_view * mv_position;
  o.position = frame.projection * mv_position;
  return o;
}

@fragment
fn fs_main(i : VsOut) {
}
