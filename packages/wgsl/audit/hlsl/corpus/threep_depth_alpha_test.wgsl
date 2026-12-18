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
@group(0) @binding(2) var t_map : texture_2d<f32>;
@group(2) @binding(0) var s_map : sampler;
@group(0) @binding(3) var t_alpha_map : texture_2d<f32>;
@group(2) @binding(1) var s_alpha_map : sampler;

struct VsIn {
  @location(0) position : vec3f,
  @location(2) uv : vec2f,
  @location(6) instance_matrix0 : vec4f,
  @location(7) instance_matrix1 : vec4f,
  @location(8) instance_matrix2 : vec4f,
  @location(9) instance_matrix3 : vec4f,
};

struct VsOut {
  @builtin(position) position : vec4f,
  @location(0) v_map_uv : vec2f,
  @location(1) v_uv_a : vec4f,
};

@vertex
fn vs_main(i : VsIn) -> VsOut {
  var o : VsOut;
  let instance_matrix = mat4x4f(i.instance_matrix0, i.instance_matrix1, i.instance_matrix2, i.instance_matrix3);
  let map_transform = mat3x3f(object.map_transform[0].xyz, object.map_transform[1].xyz, object.map_transform[2].xyz);
  o.v_map_uv = (map_transform * vec3f(i.uv, 1.0)).xy;
  o.v_uv_a = vec4f((mat3x3f(object.alpha_map_transform[0].xyz, object.alpha_map_transform[1].xyz, object.alpha_map_transform[2].xyz) * vec3f(i.uv, 1.0)).xy, vec2f(0.0));
  let transformed = i.position;
  var mv_position = vec4f(transformed, 1.0);
  mv_position = instance_matrix * mv_position;
  mv_position = object.model_view * mv_position;
  o.position = frame.projection * mv_position;
  return o;
}

@fragment
fn fs_main(i : VsOut) {
  var alpha = object.diffuse.a;
  alpha = alpha * textureSample(t_map, s_map, vec2f(i.v_map_uv.x, 1.0 - i.v_map_uv.y)).a;
  alpha = alpha * textureSample(t_alpha_map, s_alpha_map, i.v_uv_a.xy).g;
  if (alpha < object.params.z) {
    discard;
  }
}
