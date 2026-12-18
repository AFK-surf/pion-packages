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
@group(0) @binding(4) var t_ao_map : texture_2d<f32>;
@group(2) @binding(2) var s_ao_map : sampler;
@group(0) @binding(5) var t_emissive_map : texture_2d<f32>;
@group(2) @binding(3) var s_emissive_map : sampler;
@group(0) @binding(6) var t_normal_map : texture_2d<f32>;
@group(2) @binding(4) var s_normal_map : sampler;
@group(0) @binding(7) var t_roughness_map : texture_2d<f32>;
@group(2) @binding(5) var s_roughness_map : sampler;
@group(1) @binding(0) var t_metalness_map : texture_2d<f32>;
@group(2) @binding(6) var s_metalness_map : sampler;
@group(1) @binding(1) var t_shadow_0 : texture_depth_2d;
@group(2) @binding(7) var s_shadow_0 : sampler_comparison;
@group(1) @binding(2) var t_shadow_1 : texture_depth_2d;
@group(2) @binding(8) var s_shadow_1 : sampler_comparison;

struct VsIn {
  @location(0) position : vec3f,
  @location(1) normal : vec3f,
  @location(2) uv : vec2f,
  @location(6) instance_matrix0 : vec4f,
  @location(7) instance_matrix1 : vec4f,
  @location(8) instance_matrix2 : vec4f,
  @location(9) instance_matrix3 : vec4f,
  @location(10) instance_color : vec3f,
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
  let map_transform = mat3x3f(object.map_transform[0].xyz, object.map_transform[1].xyz, object.map_transform[2].xyz);
  o.v_map_uv = (map_transform * vec3f(i.uv, 1.0)).xy;
  o.v_uv_a = vec4f((mat3x3f(object.alpha_map_transform[0].xyz, object.alpha_map_transform[1].xyz, object.alpha_map_transform[2].xyz) * vec3f(i.uv, 1.0)).xy, (mat3x3f(object.ao_map_transform[0].xyz, object.ao_map_transform[1].xyz, object.ao_map_transform[2].xyz) * vec3f(i.uv, 1.0)).xy);
  o.v_uv_b = vec4f((mat3x3f(object.emissive_map_transform[0].xyz, object.emissive_map_transform[1].xyz, object.emissive_map_transform[2].xyz) * vec3f(i.uv, 1.0)).xy, (mat3x3f(object.normal_map_transform[0].xyz, object.normal_map_transform[1].xyz, object.normal_map_transform[2].xyz) * vec3f(i.uv, 1.0)).xy);
  o.v_uv_c = vec4f((mat3x3f(object.roughness_map_transform[0].xyz, object.roughness_map_transform[1].xyz, object.roughness_map_transform[2].xyz) * vec3f(i.uv, 1.0)).xy, (mat3x3f(object.metalness_map_transform[0].xyz, object.metalness_map_transform[1].xyz, object.metalness_map_transform[2].xyz) * vec3f(i.uv, 1.0)).xy);
  var v_color = vec4f(1.0);
  v_color = vec4f(v_color.rgb * i.instance_color.xyz, v_color.a);
  o.v_color = v_color;
  let object_normal = i.normal;
  let normal_matrix = mat3x3f(object.normal_matrix[0].xyz, object.normal_matrix[1].xyz, object.normal_matrix[2].xyz);
  var transformed_normal = object_normal;
  let im = mat3x3f(instance_matrix[0].xyz, instance_matrix[1].xyz, instance_matrix[2].xyz);
  transformed_normal = transformed_normal / max(vec3f(dot(im[0], im[0]), dot(im[1], im[1]), dot(im[2], im[2])), vec3f(1e-30));
  transformed_normal = im * transformed_normal;
  transformed_normal = normal_matrix * transformed_normal;
  o.v_normal = safe_normalize(transformed_normal);
  let transformed = i.position;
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
// bsdfs
fn D_BlinnPhong(shininess : f32, dot_nh : f32) -> f32 {
  return RECIPROCAL_PI * (shininess * 0.5 + 1.0) * pow(dot_nh, shininess);
}
fn BRDF_BlinnPhong(light_dir : vec3f, view_dir : vec3f, normal : vec3f, specular_color : vec3f, shininess : f32) -> vec3f {
  let half_dir = safe_normalize(light_dir + view_dir);
  let dot_nh = saturate(dot(normal, half_dir));
  let dot_vh = saturate(dot(view_dir, half_dir));
  let F = F_Schlick(specular_color, 1.0, dot_vh);
  let G = 0.25;
  let D = D_BlinnPhong(shininess, dot_nh);
  return F * (G * D);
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
  let emissive_color = textureSample(t_emissive_map, s_emissive_map, vec2f(i.v_uv_b.xy.x, 1.0 - i.v_uv_b.xy.y));
  total_emissive_radiance = total_emissive_radiance * emissive_color.rgb;
  let material_diffuse_color = diffuse_color.rgb;
  let material_specular_color = object.specular.rgb;
  let material_specular_shininess = object.specular.w;
  let geometry_position = -i.v_view_position;
  let geometry_normal = normal;
  var geometry_view_dir = safe_normalize(i.v_view_position);
  if (frame.flags.x > 0.5) {
    geometry_view_dir = vec3f(0.0, 0.0, 1.0);
  }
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
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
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
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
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
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[3].xyz;
      let light_direction = frame.lights[2].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  var irradiance = frame.ambient.rgb;
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[10].xyz, frame.lights[11].xyz, frame.lights[12].xyz, geometry_normal);
  indirect_diffuse = indirect_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
  indirect_diffuse = indirect_diffuse * ((textureSample(t_ao_map, s_ao_map, i.v_uv_a.zw).r - 1.0) * object.pbr.z + 1.0);
  let outgoing_light = direct_diffuse + indirect_diffuse + direct_specular + vec3f(0.0) + total_emissive_radiance;
  diffuse_color.a = 1.0;
  var frag = vec4f(outgoing_light, diffuse_color.a);
  frag = sRGBTransferOETF(frag);
  return frag;
}
