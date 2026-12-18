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
@group(0) @binding(3) var t_map : texture_2d<f32>;
@group(2) @binding(0) var s_map : sampler;
@group(0) @binding(4) var t_dfg : texture_2d<f32>;
@group(2) @binding(1) var s_dfg : sampler;
@group(0) @binding(5) var t_alpha_map : texture_2d<f32>;
@group(2) @binding(2) var s_alpha_map : sampler;
@group(0) @binding(6) var t_ao_map : texture_2d<f32>;
@group(2) @binding(3) var s_ao_map : sampler;
@group(0) @binding(7) var t_emissive_map : texture_2d<f32>;
@group(2) @binding(4) var s_emissive_map : sampler;
@group(1) @binding(0) var t_normal_map : texture_2d<f32>;
@group(2) @binding(5) var s_normal_map : sampler;
@group(1) @binding(1) var t_roughness_map : texture_2d<f32>;
@group(2) @binding(6) var s_roughness_map : sampler;
@group(1) @binding(2) var t_metalness_map : texture_2d<f32>;
@group(2) @binding(7) var s_metalness_map : sampler;
@group(1) @binding(3) var t_env_map : texture_2d<f32>;
@group(2) @binding(8) var s_env_map : sampler;
@group(1) @binding(4) var t_shadow_0 : texture_depth_2d;
@group(2) @binding(9) var s_shadow_0 : sampler_comparison;
@group(1) @binding(5) var t_shadow_1 : texture_depth_2d;
@group(2) @binding(10) var s_shadow_1 : sampler_comparison;
struct Skin {
  bind_matrix : mat4x4f,
  bind_matrix_inverse : mat4x4f,
  bones : array<vec4f, 256>,
};
@group(0) @binding(2) var<uniform> skin : Skin;
fn get_bone_matrix(i : f32) -> mat4x4f {
  let j = clamp(i32(i), 0, 63) * 4;
  return mat4x4f(skin.bones[j], skin.bones[j + 1], skin.bones[j + 2], skin.bones[j + 3]);
}

struct VsIn {
  @location(0) position : vec3f,
  @location(1) normal : vec3f,
  @location(2) uv : vec2f,
  @location(6) instance_matrix0 : vec4f,
  @location(7) instance_matrix1 : vec4f,
  @location(8) instance_matrix2 : vec4f,
  @location(9) instance_matrix3 : vec4f,
  @location(10) instance_color : vec3f,
  @location(11) skin_index : vec4f,
  @location(12) skin_weight : vec4f,
};

struct VsOut {
  @builtin(position) position : vec4f,
  @location(0) v_view_position : vec3f,
  @location(1) v_normal : vec3f,
  @location(2) v_map_uv : vec2f,
  @location(3) v_color : vec4f,
  @location(4) v_uv_a : vec4f,
  @location(5) v_uv_b : vec4f,
  @location(6) v_uv_c : vec4f,
  @location(7) v_shadow_coord0 : vec4f,
  @location(8) v_shadow_coord1 : vec4f,
};

@vertex
fn vs_main(i : VsIn) -> VsOut {
  var o : VsOut;
  let instance_matrix = mat4x4f(i.instance_matrix0, i.instance_matrix1, i.instance_matrix2, i.instance_matrix3);
  let bone_mat_x = get_bone_matrix(i.skin_index.x);
  let bone_mat_y = get_bone_matrix(i.skin_index.y);
  let bone_mat_z = get_bone_matrix(i.skin_index.z);
  let bone_mat_w = get_bone_matrix(i.skin_index.w);
  let map_transform = mat3x3f(object.map_transform[0].xyz, object.map_transform[1].xyz, object.map_transform[2].xyz);
  o.v_map_uv = (map_transform * vec3f(i.uv, 1.0)).xy;
  o.v_uv_a = vec4f((mat3x3f(object.alpha_map_transform[0].xyz, object.alpha_map_transform[1].xyz, object.alpha_map_transform[2].xyz) * vec3f(i.uv, 1.0)).xy, (mat3x3f(object.ao_map_transform[0].xyz, object.ao_map_transform[1].xyz, object.ao_map_transform[2].xyz) * vec3f(i.uv, 1.0)).xy);
  o.v_uv_b = vec4f((mat3x3f(object.emissive_map_transform[0].xyz, object.emissive_map_transform[1].xyz, object.emissive_map_transform[2].xyz) * vec3f(i.uv, 1.0)).xy, (mat3x3f(object.normal_map_transform[0].xyz, object.normal_map_transform[1].xyz, object.normal_map_transform[2].xyz) * vec3f(i.uv, 1.0)).xy);
  o.v_uv_c = vec4f((mat3x3f(object.roughness_map_transform[0].xyz, object.roughness_map_transform[1].xyz, object.roughness_map_transform[2].xyz) * vec3f(i.uv, 1.0)).xy, (mat3x3f(object.metalness_map_transform[0].xyz, object.metalness_map_transform[1].xyz, object.metalness_map_transform[2].xyz) * vec3f(i.uv, 1.0)).xy);
  var v_color = vec4f(1.0);
  v_color = vec4f(v_color.rgb * i.instance_color.xyz, v_color.a);
  o.v_color = v_color;
  var object_normal = i.normal;
  var skin_matrix = mat4x4f(vec4f(0.0), vec4f(0.0), vec4f(0.0), vec4f(0.0));
  skin_matrix = skin_matrix + i.skin_weight.x * bone_mat_x;
  skin_matrix = skin_matrix + i.skin_weight.y * bone_mat_y;
  skin_matrix = skin_matrix + i.skin_weight.z * bone_mat_z;
  skin_matrix = skin_matrix + i.skin_weight.w * bone_mat_w;
  skin_matrix = skin.bind_matrix_inverse * skin_matrix * skin.bind_matrix;
  object_normal = (skin_matrix * vec4f(object_normal, 0.0)).xyz;
  let normal_matrix = mat3x3f(object.normal_matrix[0].xyz, object.normal_matrix[1].xyz, object.normal_matrix[2].xyz);
  var transformed_normal = object_normal;
  let im = mat3x3f(instance_matrix[0].xyz, instance_matrix[1].xyz, instance_matrix[2].xyz);
  transformed_normal = transformed_normal / max(vec3f(dot(im[0], im[0]), dot(im[1], im[1]), dot(im[2], im[2])), vec3f(1e-30));
  transformed_normal = im * transformed_normal;
  transformed_normal = normal_matrix * transformed_normal;
  o.v_normal = safe_normalize(transformed_normal);
  var transformed = i.position;
  let skin_vertex = skin.bind_matrix * vec4f(transformed, 1.0);
  var skinned = vec4f(0.0);
  skinned = skinned + bone_mat_x * skin_vertex * i.skin_weight.x;
  skinned = skinned + bone_mat_y * skin_vertex * i.skin_weight.y;
  skinned = skinned + bone_mat_z * skin_vertex * i.skin_weight.z;
  skinned = skinned + bone_mat_w * skin_vertex * i.skin_weight.w;
  transformed = (skin.bind_matrix_inverse * skinned).xyz;
  var mv_position = vec4f(transformed, 1.0);
  mv_position = instance_matrix * mv_position;
  mv_position = object.model_view * mv_position;
  o.position = frame.projection * mv_position;
  o.v_view_position = -mv_position.xyz;
  var world_position = vec4f(transformed, 1.0);
  world_position = instance_matrix * world_position;
  world_position = object.model * world_position;
  let shadow_world_normal = safe_normalize((vec4f(transformed_normal, 0.0) * frame.view).xyz);
  o.v_shadow_coord0 = mat4x4f(frame.shadows[0], frame.shadows[1], frame.shadows[2], frame.shadows[3]) * (world_position + vec4f(shadow_world_normal * frame.shadows[4].z, 0.0));
  o.v_shadow_coord1 = mat4x4f(frame.shadows[6], frame.shadows[7], frame.shadows[8], frame.shadows[9]) * (world_position + vec4f(shadow_world_normal * frame.shadows[10].z, 0.0));
  return o;
}

// common: BRDF_Lambert, F_Schlick
fn BRDF_Lambert(diffuse_color : vec3f) -> vec3f {
  return RECIPROCAL_PI * diffuse_color;
}
fn F_Schlick(f0 : vec3f, f90 : f32, dot_vh : f32) -> vec3f {
  let fresnel = exp2((-5.55473 * dot_vh - 6.98316) * dot_vh);
  return f0 * (1.0 - fresnel) + (f90 * fresnel);
}
// lights_pars_begin
fn getDistanceAttenuation(light_distance : f32, cutoff_distance : f32, decay_exponent : f32) -> f32 {
  var distance_falloff = 1.0 / max(pow(light_distance, decay_exponent), 0.01);
  if (cutoff_distance > 0.0) {
    let t = saturate(1.0 - pow4(light_distance / cutoff_distance));
    distance_falloff = distance_falloff * (t * t);
  }
  return distance_falloff;
}
fn pow4(x : f32) -> f32 {
  let x2 = x * x;
  return x2 * x2;
}
fn getSpotAttenuation(cone_cosine : f32, penumbra_cosine : f32, angle_cosine : f32) -> f32 {
  return safe_smoothstep(cone_cosine, penumbra_cosine, angle_cosine);
}
fn getHemisphereLightIrradiance(direction : vec3f, sky : vec3f, ground : vec3f, normal : vec3f) -> vec3f {
  let dot_nl = dot(normal, direction);
  let hemi_diffuse_weight = 0.5 * dot_nl + 0.5;
  return mix(ground, sky, hemi_diffuse_weight);
}
// lights_physical_pars_fragment
fn V_GGX_SmithCorrelated(alpha : f32, dot_nl : f32, dot_nv : f32) -> f32 {
  let a2 = alpha * alpha;
  let gv = dot_nl * sqrt(a2 + (1.0 - a2) * (dot_nv * dot_nv));
  let gl = dot_nv * sqrt(a2 + (1.0 - a2) * (dot_nl * dot_nl));
  return 0.5 / max(gv + gl, EPSILON);
}
fn D_GGX(alpha : f32, dot_nh : f32) -> f32 {
  let a2 = alpha * alpha;
  let denom = (dot_nh * dot_nh) * (a2 - 1.0) + 1.0;
  return RECIPROCAL_PI * a2 / (denom * denom);
}
fn BRDF_GGX(light_dir : vec3f, view_dir : vec3f, normal : vec3f, f0 : vec3f, f90 : f32, roughness_in : f32) -> vec3f {
  let roughness = max(roughness_in, 0.045);
  let alpha = roughness * roughness;
  let half_dir = safe_normalize(light_dir + view_dir);
  let dot_nl = saturate(dot(normal, light_dir));
  let dot_nv = saturate(dot(normal, view_dir));
  let dot_nh = saturate(dot(normal, half_dir));
  let dot_vh = saturate(dot(view_dir, half_dir));
  let F = F_Schlick(f0, f90, dot_vh);
  let V = V_GGX_SmithCorrelated(alpha, dot_nl, dot_nv);
  let D = D_GGX(alpha, dot_nh);
  return F * (V * D);
}
// lights_physical_pars_fragment: sheen (D_Charlie, V_Neubelt, BRDF_Sheen, IBLSheenBRDF)
fn max3(v : vec3f) -> f32 {
  return max(max(v.x, v.y), v.z);
}
fn D_Charlie(roughness : f32, dot_nh : f32) -> f32 {
  let alpha = roughness * roughness;
  let inv_alpha = 1.0 / alpha;
  let cos2h = dot_nh * dot_nh;
  let sin2h = max(1.0 - cos2h, 0.0078125);
  return (2.0 + inv_alpha) * pow(sin2h, inv_alpha * 0.5) / (2.0 * PI);
}
fn V_Neubelt(dot_nv : f32, dot_nl : f32) -> f32 {
  return saturate(1.0 / (4.0 * (dot_nl + dot_nv - dot_nl * dot_nv)));
}
fn BRDF_Sheen(light_dir : vec3f, view_dir : vec3f, normal : vec3f, sheen_color : vec3f, sheen_roughness : f32) -> vec3f {
  let half_dir = safe_normalize(light_dir + view_dir);
  let dot_nl = saturate(dot(normal, light_dir));
  let dot_nv = saturate(dot(normal, view_dir));
  let dot_nh = saturate(dot(normal, half_dir));
  let D = D_Charlie(sheen_roughness, dot_nh);
  let V = V_Neubelt(dot_nv, dot_nl);
  return sheen_color * (D * V);
}
fn IBLSheenBRDF(normal : vec3f, view_dir : vec3f, roughness : f32) -> f32 {
  let dot_nv = saturate(dot(normal, view_dir));
  let r2 = roughness * roughness;
  let r_inv = 1.0 / (roughness + 0.1);
  let a = -1.9362 + 1.0678 * roughness + 0.4573 * r2 - 0.8469 * r_inv;
  let b = -0.6014 + 0.5538 * roughness - 0.4670 * r2 - 0.1255 * r_inv;
  let DG = exp(a * dot_nv + b);
  return saturate(DG);
}
// normalmap_pars_fragment: getTangentFrame (WebGL dFdy = -dpdy here)
fn getTangentFrame(eye_pos : vec3f, surf_norm : vec3f, uv : vec2f) -> mat3x3f {
  let q0 = dpdx(eye_pos);
  let q1 = -dpdy(eye_pos);
  let st0 = dpdx(uv);
  let st1 = -dpdy(uv);
  let N = surf_norm;
  let q1perp = cross(q1, N);
  let q0perp = cross(N, q0);
  let T = q1perp * st0.x + q0perp * st1.x;
  let B = q1perp * st0.y + q0perp * st1.y;
  let det = max(dot(T, T), dot(B, B));
  var scale = 0.0;
  if (det != 0.0) {
    scale = inverseSqrt(det);
  }
  return mat3x3f(T * scale, B * scale, N);
}
// shadowmap_pars_fragment (PCF): interleavedGradientNoise, vogelDiskSample
fn interleavedGradientNoise(position : vec2f) -> f32 {
  return fract(52.9829189 * fract(dot(position, vec2f(0.06711056, 0.00583715))));
}
fn vogelDiskSample(sample_index : i32, samples_count : i32, phi : f32) -> vec2f {
  let golden_angle = 2.399963229728653;
  let r = sqrt((f32(sample_index) + 0.5) / f32(samples_count));
  let theta = f32(sample_index) * golden_angle + phi;
  return vec2f(cos(theta), sin(theta)) * r;
}
// common: transformDirectionByInverseViewMatrix / transformNormalByInverseViewMatrix
fn inverse_view_direction(dir : vec3f) -> vec3f {
  return safe_normalize((vec4f(dir, 0.0) * frame.view).xyz);
}
const ENV_SIZE : f32 = 256.0;
const ENVMAP_MAX_LOD : f32 = 5.0;
const ENV_ATLAS : vec2f = vec2f(1548.0, 516.0);
// GL cube face selection and (s, t) (OpenGL ES 3.0 section 3.8.10, table 3.21).
fn env_level(dir : vec3f, level : f32) -> vec3f {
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
  let size = ENV_SIZE * exp2(-level);
  // Rows above this level: sum of (ENV_SIZE >> k) + 2 for k < level.
  let y0 = ENV_SIZE * (2.0 - 2.0 * exp2(-level)) + 2.0 * level;
  let x0 = face * (size + 2.0);
  let uv = (vec2f(x0, y0) + 1.0 + st * size) / ENV_ATLAS;
  return textureSampleLevel(t_env_map, s_env_map, uv, 0.0).rgb;
}
fn env_sample(dir : vec3f, lod_in : f32) -> vec3f {
  let lod = clamp(lod_in, 0.0, ENVMAP_MAX_LOD);
  let l0 = floor(lod);
  let frac = lod - l0;
  let c0 = env_level(dir, l0);
  if (frac == 0.0) {
    return c0;
  }
  let c1 = env_level(dir, min(l0 + 1.0, ENVMAP_MAX_LOD));
  return mix(c0, c1, frac);
}
// envmap_common_pars_fragment: roughnessToMip
fn roughnessToMip(roughness : f32) -> f32 {
  let r = clamp(roughness, 0.0, 1.0);
  return ENVMAP_MAX_LOD * r * (2.0 - r);
}
// envmap_physical_pars_fragment
fn env_rotation() -> mat3x3f {
  return mat3x3f(object.env_rotation[0].xyz, object.env_rotation[1].xyz, object.env_rotation[2].xyz);
}
fn getIBLIrradiance(normal : vec3f) -> vec3f {
  let world_normal = inverse_view_direction(normal);
  let env_color = env_sample(env_rotation() * world_normal, ENVMAP_MAX_LOD);
  return PI * env_color * object.pbr.w;
}
fn getIBLRadiance(view_dir : vec3f, normal : vec3f, roughness : f32) -> vec3f {
  var reflect_vec = reflect(-view_dir, normal);
  reflect_vec = safe_normalize(mix(reflect_vec, normal, pow4(roughness)));
  reflect_vec = inverse_view_direction(reflect_vec);
  let env_color = env_sample(env_rotation() * reflect_vec, roughnessToMip(roughness));
  return env_color * object.pbr.w;
}
// colorspace_pars_fragment
fn sRGBTransferOETF(value : vec4f) -> vec4f {
  let c = value.rgb;
  return vec4f(select(pow(c, vec3f(0.41666)) * 1.055 - vec3f(0.055), c * 12.92, c <= vec3f(0.0031308)), value.a);
}
@fragment
fn fs_main(@builtin(front_facing) front_facing : bool, i : VsOut) -> @location(0) vec4f {
  let frag_coord = i.position;
  var diffuse_color = vec4f(object.diffuse.rgb, object.diffuse.a);
  var direct_diffuse = vec3f(0.0);
  var direct_specular = vec3f(0.0);
  var indirect_diffuse = vec3f(0.0);
  var total_emissive_radiance = object.emissive.rgb;
  let sampled_diffuse_color = textureSample(t_map, s_map, i.v_map_uv);
  diffuse_color = diffuse_color * sampled_diffuse_color;
  diffuse_color = vec4f(diffuse_color.rgb * i.v_color.rgb, diffuse_color.a);
  diffuse_color.a = diffuse_color.a * textureSample(t_alpha_map, s_alpha_map, vec2f(i.v_uv_a.xy.x, 1.0 - i.v_uv_a.xy.y)).g;
  var roughness_factor = object.params.x;
  let texel_roughness = textureSample(t_roughness_map, s_roughness_map, i.v_uv_c.xy);
  roughness_factor = roughness_factor * texel_roughness.g;
  var metalness_factor = object.params.y;
  let texel_metalness = textureSample(t_metalness_map, s_metalness_map, i.v_uv_c.zw);
  metalness_factor = metalness_factor * texel_metalness.b;
  var face_direction = -1.0;
  if (front_facing) {
    face_direction = 1.0;
  }
  var normal = safe_normalize(i.v_normal);
  normal = normal * face_direction;
  var tbn = getTangentFrame(-i.v_view_position, normal, i.v_uv_b.zw);
  tbn[0] = tbn[0] * face_direction;
  tbn[1] = tbn[1] * face_direction;
  let non_perturbed_normal = normal;
  var map_n = textureSample(t_normal_map, s_normal_map, i.v_uv_b.zw).xyz * 2.0 - 1.0;
  map_n = vec3f(map_n.xy * object.pbr.xy, map_n.z);
  normal = safe_normalize(tbn * map_n);
  let clearcoat_normal = non_perturbed_normal;
  let emissive_color = textureSample(t_emissive_map, s_emissive_map, vec2f(i.v_uv_b.xy.x, 1.0 - i.v_uv_b.xy.y));
  total_emissive_radiance = total_emissive_radiance * emissive_color.rgb;
  let material_diffuse_color = diffuse_color.rgb;
  let material_diffuse_contribution = diffuse_color.rgb * (1.0 - metalness_factor);
  let material_metalness = metalness_factor;
  let dxy = max(abs(dpdx(non_perturbed_normal)), abs(dpdy(non_perturbed_normal)));
  let geometry_roughness = max(max(dxy.x, dxy.y), dxy.z);
  var material_roughness = max(roughness_factor, 0.045);
  material_roughness = material_roughness + geometry_roughness;
  material_roughness = min(material_roughness, 1.0);
  let material_ior = object.physical.w;
  let specular_intensity_factor = object.sheen.w;
  let specular_color_factor = object.specular2.rgb;
  let material_specular_f90 = mix(specular_intensity_factor, 1.0, metalness_factor);
  let ior_f0 = (material_ior - 1.0) / (material_ior + 1.0);
  let material_specular_color = min(vec3f(ior_f0 * ior_f0) * specular_color_factor, vec3f(1.0)) * specular_intensity_factor;
  let material_specular_color_blended = mix(material_specular_color, diffuse_color.rgb, metalness_factor);
  var material_clearcoat = object.physical.x;
  var material_clearcoat_roughness = object.physical.y;
  let material_clearcoat_f0 = vec3f(0.04);
  let material_clearcoat_f90 = 1.0;
  material_clearcoat = saturate(material_clearcoat);
  material_clearcoat_roughness = max(material_clearcoat_roughness, 0.045);
  material_clearcoat_roughness = material_clearcoat_roughness + geometry_roughness;
  material_clearcoat_roughness = min(material_clearcoat_roughness, 1.0);
  var clearcoat_specular_direct = vec3f(0.0);
  var clearcoat_specular_indirect = vec3f(0.0);
  let material_sheen_color = object.sheen.rgb;
  let material_sheen_roughness = clamp(object.physical.z, 0.0001, 1.0);
  var sheen_specular_direct = vec3f(0.0);
  var sheen_specular_indirect = vec3f(0.0);
  let geometry_position = -i.v_view_position;
  let geometry_normal = normal;
  var geometry_view_dir = safe_normalize(i.v_view_position);
  if (frame.flags.x > 0.5) {
    geometry_view_dir = vec3f(0.0, 0.0, 1.0);
  }
  let geometry_clearcoat_normal = clearcoat_normal;
  let dot_nv_ms = saturate(dot(geometry_normal, geometry_view_dir));
  let material_dfg = textureSample(t_dfg, s_dfg, vec2f(material_roughness, dot_nv_ms)).rg;
  let ess_ms = material_dfg.x + material_dfg.y;
  let multi_scattering_compensation = 1.0 + material_specular_color_blended * (1.0 / ess_ms - 1.0);
  let frag_coord_gl = vec2f(frag_coord.x, frame.target_size.y - frag_coord.y);
  {
    let l_position = frame.lights[4].xyz;
    let l_distance = frame.lights[4].w;
    let l_color = frame.lights[5].xyz;
    let l_decay = frame.lights[5].w;
    let l_vector = l_position - geometry_position;
    let l_dir = safe_normalize(l_vector);
    let light_distance = length(l_vector);
    var lc = l_color;
    lc = lc * getDistanceAttenuation(light_distance, l_distance, l_decay);
    {
      let light_color = lc;
      let light_direction = l_dir;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      let dot_nl_cc = saturate(dot(geometry_clearcoat_normal, light_direction));
      let cc_irradiance = dot_nl_cc * light_color;
      clearcoat_specular_direct = clearcoat_specular_direct + cc_irradiance * BRDF_GGX(light_direction, geometry_view_dir, geometry_clearcoat_normal, material_clearcoat_f0, material_clearcoat_f90, material_clearcoat_roughness);
      sheen_specular_direct = sheen_specular_direct + irradiance * BRDF_Sheen(light_direction, geometry_view_dir, geometry_normal, material_sheen_color, material_sheen_roughness);
      let sheen_albedo_v = IBLSheenBRDF(geometry_normal, geometry_view_dir, material_sheen_roughness);
      let sheen_albedo_l = IBLSheenBRDF(geometry_normal, light_direction, material_sheen_roughness);
      let sheen_energy_comp = 1.0 - max3(material_sheen_color) * max(sheen_albedo_v, sheen_albedo_l);
      irradiance = irradiance * sheen_energy_comp;
      let specular_brdf = BRDF_GGX(light_direction, geometry_view_dir, geometry_normal, material_specular_color_blended, material_specular_f90, material_roughness);
      direct_specular = direct_specular + irradiance * specular_brdf * multi_scattering_compensation;
      let half_dir = safe_normalize(light_direction + geometry_view_dir);
      let dot_vh = saturate(dot(geometry_view_dir, half_dir));
      let F = F_Schlick(material_specular_color, material_specular_f90, dot_vh);
      let diffuse_brdf = BRDF_Lambert(material_diffuse_contribution);
      direct_diffuse = direct_diffuse + irradiance * diffuse_brdf * (1.0 - F);
    }
  }
  {
    let l_position = frame.lights[6].xyz;
    let l_distance = frame.lights[6].w;
    let l_direction = frame.lights[7].xyz;
    let l_decay = frame.lights[7].w;
    let l_color = frame.lights[8].xyz;
    let l_cone_cos = frame.lights[8].w;
    let l_penumbra_cos = frame.lights[9].x;
    let l_vector = l_position - geometry_position;
    let l_dir = safe_normalize(l_vector);
    let angle_cos = dot(l_dir, l_direction);
    let spot_attenuation = getSpotAttenuation(l_cone_cos, l_penumbra_cos, angle_cos);
    var lc = vec3f(0.0);
    if (spot_attenuation > 0.0) {
      let light_distance = length(l_vector);
      lc = l_color * spot_attenuation;
      lc = lc * getDistanceAttenuation(light_distance, l_distance, l_decay);
    }
    if (spot_attenuation > 0.0 && any(lc != vec3f(0.0)) && object.specular2.w > 0.5) {
      var shadow = 1.0;
      var shadow_coord = i.v_shadow_coord1;
      shadow_coord = vec4f(shadow_coord.xyz / shadow_coord.w, shadow_coord.w);
      shadow_coord.z = shadow_coord.z + frame.shadows[10].y;
      let in_frustum = shadow_coord.x >= 0.0 && shadow_coord.x <= 1.0 && shadow_coord.y >= 0.0 && shadow_coord.y <= 1.0;
      let frustum_test = in_frustum && shadow_coord.z <= 1.0;
      if (frustum_test) {
        let texel_size = vec2f(1.0) / frame.shadows[11].xy;
        let radius = frame.shadows[10].w * texel_size;
        let phi = interleavedGradientNoise(frag_coord_gl) * (2.0 * PI);
        shadow = (
          textureSampleCompareLevel(t_shadow_1, s_shadow_1, shadow_coord.xy + vogelDiskSample(0, 5, phi) * radius, shadow_coord.z) +
          textureSampleCompareLevel(t_shadow_1, s_shadow_1, shadow_coord.xy + vogelDiskSample(1, 5, phi) * radius, shadow_coord.z) +
          textureSampleCompareLevel(t_shadow_1, s_shadow_1, shadow_coord.xy + vogelDiskSample(2, 5, phi) * radius, shadow_coord.z) +
          textureSampleCompareLevel(t_shadow_1, s_shadow_1, shadow_coord.xy + vogelDiskSample(3, 5, phi) * radius, shadow_coord.z) +
          textureSampleCompareLevel(t_shadow_1, s_shadow_1, shadow_coord.xy + vogelDiskSample(4, 5, phi) * radius, shadow_coord.z)
        ) * 0.2;
      }
      lc = lc * mix(1.0, shadow, frame.shadows[10].x);
    }
    {
      let light_color = lc;
      let light_direction = l_dir;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      let dot_nl_cc = saturate(dot(geometry_clearcoat_normal, light_direction));
      let cc_irradiance = dot_nl_cc * light_color;
      clearcoat_specular_direct = clearcoat_specular_direct + cc_irradiance * BRDF_GGX(light_direction, geometry_view_dir, geometry_clearcoat_normal, material_clearcoat_f0, material_clearcoat_f90, material_clearcoat_roughness);
      sheen_specular_direct = sheen_specular_direct + irradiance * BRDF_Sheen(light_direction, geometry_view_dir, geometry_normal, material_sheen_color, material_sheen_roughness);
      let sheen_albedo_v = IBLSheenBRDF(geometry_normal, geometry_view_dir, material_sheen_roughness);
      let sheen_albedo_l = IBLSheenBRDF(geometry_normal, light_direction, material_sheen_roughness);
      let sheen_energy_comp = 1.0 - max3(material_sheen_color) * max(sheen_albedo_v, sheen_albedo_l);
      irradiance = irradiance * sheen_energy_comp;
      let specular_brdf = BRDF_GGX(light_direction, geometry_view_dir, geometry_normal, material_specular_color_blended, material_specular_f90, material_roughness);
      direct_specular = direct_specular + irradiance * specular_brdf * multi_scattering_compensation;
      let half_dir = safe_normalize(light_direction + geometry_view_dir);
      let dot_vh = saturate(dot(geometry_view_dir, half_dir));
      let F = F_Schlick(material_specular_color, material_specular_f90, dot_vh);
      let diffuse_brdf = BRDF_Lambert(material_diffuse_contribution);
      direct_diffuse = direct_diffuse + irradiance * diffuse_brdf * (1.0 - F);
    }
  }
  {
    var lc = frame.lights[1].xyz;
    if (true && object.specular2.w > 0.5) {
      var shadow = 1.0;
      var shadow_coord = i.v_shadow_coord0;
      shadow_coord = vec4f(shadow_coord.xyz / shadow_coord.w, shadow_coord.w);
      shadow_coord.z = shadow_coord.z + frame.shadows[4].y;
      let in_frustum = shadow_coord.x >= 0.0 && shadow_coord.x <= 1.0 && shadow_coord.y >= 0.0 && shadow_coord.y <= 1.0;
      let frustum_test = in_frustum && shadow_coord.z <= 1.0;
      if (frustum_test) {
        let texel_size = vec2f(1.0) / frame.shadows[5].xy;
        let radius = frame.shadows[4].w * texel_size;
        let phi = interleavedGradientNoise(frag_coord_gl) * (2.0 * PI);
        shadow = (
          textureSampleCompareLevel(t_shadow_0, s_shadow_0, shadow_coord.xy + vogelDiskSample(0, 5, phi) * radius, shadow_coord.z) +
          textureSampleCompareLevel(t_shadow_0, s_shadow_0, shadow_coord.xy + vogelDiskSample(1, 5, phi) * radius, shadow_coord.z) +
          textureSampleCompareLevel(t_shadow_0, s_shadow_0, shadow_coord.xy + vogelDiskSample(2, 5, phi) * radius, shadow_coord.z) +
          textureSampleCompareLevel(t_shadow_0, s_shadow_0, shadow_coord.xy + vogelDiskSample(3, 5, phi) * radius, shadow_coord.z) +
          textureSampleCompareLevel(t_shadow_0, s_shadow_0, shadow_coord.xy + vogelDiskSample(4, 5, phi) * radius, shadow_coord.z)
        ) * 0.2;
      }
      lc = lc * mix(1.0, shadow, frame.shadows[4].x);
    }
    {
      let light_color = lc;
      let light_direction = frame.lights[0].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      let dot_nl_cc = saturate(dot(geometry_clearcoat_normal, light_direction));
      let cc_irradiance = dot_nl_cc * light_color;
      clearcoat_specular_direct = clearcoat_specular_direct + cc_irradiance * BRDF_GGX(light_direction, geometry_view_dir, geometry_clearcoat_normal, material_clearcoat_f0, material_clearcoat_f90, material_clearcoat_roughness);
      sheen_specular_direct = sheen_specular_direct + irradiance * BRDF_Sheen(light_direction, geometry_view_dir, geometry_normal, material_sheen_color, material_sheen_roughness);
      let sheen_albedo_v = IBLSheenBRDF(geometry_normal, geometry_view_dir, material_sheen_roughness);
      let sheen_albedo_l = IBLSheenBRDF(geometry_normal, light_direction, material_sheen_roughness);
      let sheen_energy_comp = 1.0 - max3(material_sheen_color) * max(sheen_albedo_v, sheen_albedo_l);
      irradiance = irradiance * sheen_energy_comp;
      let specular_brdf = BRDF_GGX(light_direction, geometry_view_dir, geometry_normal, material_specular_color_blended, material_specular_f90, material_roughness);
      direct_specular = direct_specular + irradiance * specular_brdf * multi_scattering_compensation;
      let half_dir = safe_normalize(light_direction + geometry_view_dir);
      let dot_vh = saturate(dot(geometry_view_dir, half_dir));
      let F = F_Schlick(material_specular_color, material_specular_f90, dot_vh);
      let diffuse_brdf = BRDF_Lambert(material_diffuse_contribution);
      direct_diffuse = direct_diffuse + irradiance * diffuse_brdf * (1.0 - F);
    }
  }
  {
    {
      let light_color = frame.lights[3].xyz;
      let light_direction = frame.lights[2].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      let dot_nl_cc = saturate(dot(geometry_clearcoat_normal, light_direction));
      let cc_irradiance = dot_nl_cc * light_color;
      clearcoat_specular_direct = clearcoat_specular_direct + cc_irradiance * BRDF_GGX(light_direction, geometry_view_dir, geometry_clearcoat_normal, material_clearcoat_f0, material_clearcoat_f90, material_clearcoat_roughness);
      sheen_specular_direct = sheen_specular_direct + irradiance * BRDF_Sheen(light_direction, geometry_view_dir, geometry_normal, material_sheen_color, material_sheen_roughness);
      let sheen_albedo_v = IBLSheenBRDF(geometry_normal, geometry_view_dir, material_sheen_roughness);
      let sheen_albedo_l = IBLSheenBRDF(geometry_normal, light_direction, material_sheen_roughness);
      let sheen_energy_comp = 1.0 - max3(material_sheen_color) * max(sheen_albedo_v, sheen_albedo_l);
      irradiance = irradiance * sheen_energy_comp;
      let specular_brdf = BRDF_GGX(light_direction, geometry_view_dir, geometry_normal, material_specular_color_blended, material_specular_f90, material_roughness);
      direct_specular = direct_specular + irradiance * specular_brdf * multi_scattering_compensation;
      let half_dir = safe_normalize(light_direction + geometry_view_dir);
      let dot_vh = saturate(dot(geometry_view_dir, half_dir));
      let F = F_Schlick(material_specular_color, material_specular_f90, dot_vh);
      let diffuse_brdf = BRDF_Lambert(material_diffuse_contribution);
      direct_diffuse = direct_diffuse + irradiance * diffuse_brdf * (1.0 - F);
    }
  }
  var irradiance = frame.ambient.rgb;
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[10].xyz, frame.lights[11].xyz, frame.lights[12].xyz, geometry_normal);
  var ibl_irradiance = vec3f(0.0);
  ibl_irradiance = ibl_irradiance + getIBLIrradiance(geometry_normal);
  var radiance = vec3f(0.0);
  radiance = radiance + getIBLRadiance(geometry_view_dir, geometry_normal, material_roughness);
  var clearcoat_radiance = vec3f(0.0);
  clearcoat_radiance = clearcoat_radiance + getIBLRadiance(geometry_view_dir, geometry_clearcoat_normal, material_clearcoat_roughness);
  let fr = material_specular_color;
  let fss_ess = fr * material_dfg.x + material_specular_f90 * material_dfg.y;
  let ess = material_dfg.x + material_dfg.y;
  let ems = 1.0 - ess;
  let favg = fr + (1.0 - fr) * 0.047619;
  let fms = fss_ess * favg / (1.0 - ems * favg);
  let single_scattering = fss_ess;
  let multi_scattering = fms * ems;
  var diffuse_indirect = irradiance * BRDF_Lambert(material_diffuse_contribution) * (1.0 - single_scattering - multi_scattering);
  let sheen_albedo = IBLSheenBRDF(geometry_normal, geometry_view_dir, material_sheen_roughness);
  sheen_specular_indirect = sheen_specular_indirect + irradiance * material_sheen_color * sheen_albedo * RECIPROCAL_PI;
  let sheen_energy_comp_d = 1.0 - max3(material_sheen_color) * sheen_albedo;
  diffuse_indirect = diffuse_indirect * sheen_energy_comp_d;
  indirect_diffuse = indirect_diffuse + diffuse_indirect;
  var indirect_specular = vec3f(0.0);
  let dot_nv_cc = saturate(dot(geometry_clearcoat_normal, geometry_view_dir));
  let fab_cc = textureSample(t_dfg, s_dfg, vec2f(material_clearcoat_roughness, dot_nv_cc)).rg;
  clearcoat_specular_indirect = clearcoat_specular_indirect + clearcoat_radiance * (material_clearcoat_f0 * fab_cc.x + material_clearcoat_f90 * fab_cc.y);
  sheen_specular_indirect = sheen_specular_indirect + ibl_irradiance * material_sheen_color * IBLSheenBRDF(geometry_normal, geometry_view_dir, material_sheen_roughness) * RECIPROCAL_PI;
  let fss_ess_d = material_specular_color * material_dfg.x + material_specular_f90 * material_dfg.y;
  let favg_d = material_specular_color + (1.0 - material_specular_color) * 0.047619;
  let fms_d = fss_ess_d * favg_d / (1.0 - ems * favg_d);
  let single_d = vec3f(0.0) + fss_ess_d;
  let multi_d = vec3f(0.0) + fms_d * ems;
  let fss_ess_m = material_diffuse_color * material_dfg.x + material_specular_f90 * material_dfg.y;
  let favg_m = material_diffuse_color + (1.0 - material_diffuse_color) * 0.047619;
  let fms_m = fss_ess_m * favg_m / (1.0 - ems * favg_m);
  let single_m = vec3f(0.0) + fss_ess_m;
  let multi_m = vec3f(0.0) + fms_m * ems;
  let single_ibl = mix(single_d, single_m, material_metalness);
  let multi_ibl = mix(multi_d, multi_m, material_metalness);
  let total_scattering_dielectric = single_d + multi_d;
  let diffuse_ibl = material_diffuse_contribution * (1.0 - total_scattering_dielectric);
  let cosine_weighted_irradiance = ibl_irradiance * RECIPROCAL_PI;
  var ibl_specular = radiance * single_ibl;
  ibl_specular = ibl_specular + multi_ibl * cosine_weighted_irradiance;
  var ibl_diffuse = diffuse_ibl * cosine_weighted_irradiance;
  let sheen_albedo_s = IBLSheenBRDF(geometry_normal, geometry_view_dir, material_sheen_roughness);
  let sheen_energy_comp_s = 1.0 - max3(material_sheen_color) * sheen_albedo_s;
  ibl_specular = ibl_specular * sheen_energy_comp_s;
  ibl_diffuse = ibl_diffuse * sheen_energy_comp_s;
  indirect_specular = indirect_specular + ibl_specular;
  indirect_diffuse = indirect_diffuse + ibl_diffuse;
  let ambient_occlusion = (textureSample(t_ao_map, s_ao_map, i.v_uv_a.zw).r - 1.0) * object.pbr.z + 1.0;
  indirect_diffuse = indirect_diffuse * ambient_occlusion;
  clearcoat_specular_indirect = clearcoat_specular_indirect * ambient_occlusion;
  sheen_specular_indirect = sheen_specular_indirect * ambient_occlusion;
  let dot_nv_ao = saturate(dot(geometry_normal, geometry_view_dir));
  indirect_specular = indirect_specular * saturate(pow(dot_nv_ao + ambient_occlusion, exp2(-16.0 * material_roughness - 1.0)) - 1.0 + ambient_occlusion);
  var outgoing_light = (direct_diffuse + indirect_diffuse) + (direct_specular + indirect_specular) + total_emissive_radiance;
  outgoing_light = outgoing_light + sheen_specular_direct + sheen_specular_indirect;
  let dot_nv_cc_o = saturate(dot(geometry_clearcoat_normal, geometry_view_dir));
  let fcc = F_Schlick(material_clearcoat_f0, material_clearcoat_f90, dot_nv_cc_o);
  outgoing_light = outgoing_light * (1.0 - material_clearcoat * fcc) + (clearcoat_specular_direct + clearcoat_specular_indirect) * material_clearcoat;
  diffuse_color.a = 1.0;
  var frag = vec4f(outgoing_light, diffuse_color.a);
  frag = sRGBTransferOETF(frag);
  return frag;
}
