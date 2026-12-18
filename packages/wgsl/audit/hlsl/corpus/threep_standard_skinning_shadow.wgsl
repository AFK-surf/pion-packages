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
@group(0) @binding(3) var t_dfg : texture_2d<f32>;
@group(2) @binding(0) var s_dfg : sampler;
@group(0) @binding(4) var t_shadow_0 : texture_depth_2d;
@group(2) @binding(1) var s_shadow_0 : sampler_comparison;
struct Skin {
  bind_matrix : mat4x4f,
  bind_matrix_inverse : mat4x4f,
  bones : array<vec4f, 128>,
};
@group(0) @binding(2) var<uniform> skin : Skin;
fn get_bone_matrix(i : f32) -> mat4x4f {
  let j = clamp(i32(i), 0, 31) * 4;
  return mat4x4f(skin.bones[j], skin.bones[j + 1], skin.bones[j + 2], skin.bones[j + 3]);
}

struct VsIn {
  @location(0) position : vec3f,
  @location(1) normal : vec3f,
  @location(11) skin_index : vec4f,
  @location(12) skin_weight : vec4f,
};

struct VsOut {
  @builtin(position) position : vec4f,
  @location(0) v_view_position : vec3f,
  @location(1) v_normal : vec3f,
  @location(2) v_shadow_coord0 : vec4f,
};

@vertex
fn vs_main(i : VsIn) -> VsOut {
  var o : VsOut;
  let bone_mat_x = get_bone_matrix(i.skin_index.x);
  let bone_mat_y = get_bone_matrix(i.skin_index.y);
  let bone_mat_z = get_bone_matrix(i.skin_index.z);
  let bone_mat_w = get_bone_matrix(i.skin_index.w);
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
  mv_position = object.model_view * mv_position;
  o.position = frame.projection * mv_position;
  o.v_view_position = -mv_position.xyz;
  var world_position = vec4f(transformed, 1.0);
  world_position = object.model * world_position;
  let shadow_world_normal = safe_normalize((vec4f(transformed_normal, 0.0) * frame.view).xyz);
  o.v_shadow_coord0 = mat4x4f(frame.shadows[0], frame.shadows[1], frame.shadows[2], frame.shadows[3]) * (world_position + vec4f(shadow_world_normal * frame.shadows[4].z, 0.0));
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
  var roughness_factor = object.params.x;
  var metalness_factor = object.params.y;
  var face_direction = -1.0;
  if (front_facing) {
    face_direction = 1.0;
  }
  var normal = safe_normalize(i.v_normal);
  let non_perturbed_normal = normal;
  let material_diffuse_color = diffuse_color.rgb;
  let material_diffuse_contribution = diffuse_color.rgb * (1.0 - metalness_factor);
  let material_metalness = metalness_factor;
  let dxy = max(abs(dpdx(non_perturbed_normal)), abs(dpdy(non_perturbed_normal)));
  let geometry_roughness = max(max(dxy.x, dxy.y), dxy.z);
  var material_roughness = max(roughness_factor, 0.045);
  material_roughness = material_roughness + geometry_roughness;
  material_roughness = min(material_roughness, 1.0);
  let material_specular_color = vec3f(0.04);
  let material_specular_color_blended = mix(material_specular_color, diffuse_color.rgb, metalness_factor);
  let material_specular_f90 = 1.0;
  let geometry_position = -i.v_view_position;
  let geometry_normal = normal;
  var geometry_view_dir = safe_normalize(i.v_view_position);
  if (frame.flags.x > 0.5) {
    geometry_view_dir = vec3f(0.0, 0.0, 1.0);
  }
  let dot_nv_ms = saturate(dot(geometry_normal, geometry_view_dir));
  let material_dfg = textureSample(t_dfg, s_dfg, vec2f(material_roughness, dot_nv_ms)).rg;
  let ess_ms = material_dfg.x + material_dfg.y;
  let multi_scattering_compensation = 1.0 + material_specular_color_blended * (1.0 / ess_ms - 1.0);
  let frag_coord_gl = vec2f(frag_coord.x, frame.target_size.y - frag_coord.y);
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
  let fr = material_specular_color;
  let fss_ess = fr * material_dfg.x + material_specular_f90 * material_dfg.y;
  let ess = material_dfg.x + material_dfg.y;
  let ems = 1.0 - ess;
  let favg = fr + (1.0 - fr) * 0.047619;
  let fms = fss_ess * favg / (1.0 - ems * favg);
  let single_scattering = fss_ess;
  let multi_scattering = fms * ems;
  var diffuse_indirect = irradiance * BRDF_Lambert(material_diffuse_contribution) * (1.0 - single_scattering - multi_scattering);
  indirect_diffuse = indirect_diffuse + diffuse_indirect;
  var indirect_specular = vec3f(0.0);
  var outgoing_light = (direct_diffuse + indirect_diffuse) + (direct_specular + indirect_specular) + total_emissive_radiance;
  diffuse_color.a = 1.0;
  var frag = vec4f(outgoing_light, diffuse_color.a);
  frag = sRGBTransferOETF(frag);
  return frag;
}
