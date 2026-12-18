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

struct VsIn {
  @location(0) position : vec3f,
  @location(1) normal : vec3f,
};

struct VsOut {
  @builtin(position) position : vec4f,
  @location(0) v_view_position : vec3f,
  @location(1) v_normal : vec3f,
};

@vertex
fn vs_main(i : VsIn) -> VsOut {
  var o : VsOut;
  let object_normal = i.normal;
  let normal_matrix = mat3x3f(object.normal_matrix[0].xyz, object.normal_matrix[1].xyz, object.normal_matrix[2].xyz);
  var transformed_normal = object_normal;
  transformed_normal = normal_matrix * transformed_normal;
  o.v_normal = safe_normalize(transformed_normal);
  let transformed = i.position;
  var mv_position = vec4f(transformed, 1.0);
  mv_position = object.model_view * mv_position;
  o.position = frame.projection * mv_position;
  o.v_view_position = -mv_position.xyz;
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
// colorspace_pars_fragment
fn sRGBTransferOETF(value : vec4f) -> vec4f {
  let c = value.rgb;
  return vec4f(select(pow(c, vec3f(0.41666)) * 1.055 - vec3f(0.055), c * 12.92, c <= vec3f(0.0031308)), value.a);
}
@fragment
fn fs_main(i : VsOut) -> @location(0) vec4f {
  var diffuse_color = vec4f(object.diffuse.rgb, object.diffuse.a);
  var direct_diffuse = vec3f(0.0);
  var direct_specular = vec3f(0.0);
  var indirect_diffuse = vec3f(0.0);
  var total_emissive_radiance = object.emissive.rgb;
  var face_direction = -1.0;
  var normal = safe_normalize(i.v_normal);
  let non_perturbed_normal = normal;
  let material_diffuse_color = diffuse_color.rgb;
  let material_specular_color = object.specular.rgb;
  let material_specular_shininess = object.specular.w;
  let geometry_position = -i.v_view_position;
  let geometry_normal = normal;
  var geometry_view_dir = safe_normalize(i.v_view_position);
  if (frame.flags.x > 0.5) {
    geometry_view_dir = vec3f(0.0, 0.0, 1.0);
  }
  {
    let l_position = frame.lights[64].xyz;
    let l_distance = frame.lights[64].w;
    let l_color = frame.lights[65].xyz;
    let l_decay = frame.lights[65].w;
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
    let l_position = frame.lights[66].xyz;
    let l_distance = frame.lights[66].w;
    let l_color = frame.lights[67].xyz;
    let l_decay = frame.lights[67].w;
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
    let l_position = frame.lights[68].xyz;
    let l_distance = frame.lights[68].w;
    let l_color = frame.lights[69].xyz;
    let l_decay = frame.lights[69].w;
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
    let l_position = frame.lights[70].xyz;
    let l_distance = frame.lights[70].w;
    let l_color = frame.lights[71].xyz;
    let l_decay = frame.lights[71].w;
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
    let l_position = frame.lights[72].xyz;
    let l_distance = frame.lights[72].w;
    let l_color = frame.lights[73].xyz;
    let l_decay = frame.lights[73].w;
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
    let l_position = frame.lights[74].xyz;
    let l_distance = frame.lights[74].w;
    let l_color = frame.lights[75].xyz;
    let l_decay = frame.lights[75].w;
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
    let l_position = frame.lights[76].xyz;
    let l_distance = frame.lights[76].w;
    let l_color = frame.lights[77].xyz;
    let l_decay = frame.lights[77].w;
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
    let l_position = frame.lights[78].xyz;
    let l_distance = frame.lights[78].w;
    let l_color = frame.lights[79].xyz;
    let l_decay = frame.lights[79].w;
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
    let l_position = frame.lights[80].xyz;
    let l_distance = frame.lights[80].w;
    let l_color = frame.lights[81].xyz;
    let l_decay = frame.lights[81].w;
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
    let l_position = frame.lights[82].xyz;
    let l_distance = frame.lights[82].w;
    let l_color = frame.lights[83].xyz;
    let l_decay = frame.lights[83].w;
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
    let l_position = frame.lights[84].xyz;
    let l_distance = frame.lights[84].w;
    let l_color = frame.lights[85].xyz;
    let l_decay = frame.lights[85].w;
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
    let l_position = frame.lights[86].xyz;
    let l_distance = frame.lights[86].w;
    let l_color = frame.lights[87].xyz;
    let l_decay = frame.lights[87].w;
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
    let l_position = frame.lights[88].xyz;
    let l_distance = frame.lights[88].w;
    let l_color = frame.lights[89].xyz;
    let l_decay = frame.lights[89].w;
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
    let l_position = frame.lights[90].xyz;
    let l_distance = frame.lights[90].w;
    let l_color = frame.lights[91].xyz;
    let l_decay = frame.lights[91].w;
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
    let l_position = frame.lights[92].xyz;
    let l_distance = frame.lights[92].w;
    let l_color = frame.lights[93].xyz;
    let l_decay = frame.lights[93].w;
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
    let l_position = frame.lights[94].xyz;
    let l_distance = frame.lights[94].w;
    let l_color = frame.lights[95].xyz;
    let l_decay = frame.lights[95].w;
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
    let l_position = frame.lights[96].xyz;
    let l_distance = frame.lights[96].w;
    let l_color = frame.lights[97].xyz;
    let l_decay = frame.lights[97].w;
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
    let l_position = frame.lights[98].xyz;
    let l_distance = frame.lights[98].w;
    let l_color = frame.lights[99].xyz;
    let l_decay = frame.lights[99].w;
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
    let l_position = frame.lights[100].xyz;
    let l_distance = frame.lights[100].w;
    let l_color = frame.lights[101].xyz;
    let l_decay = frame.lights[101].w;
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
    let l_position = frame.lights[102].xyz;
    let l_distance = frame.lights[102].w;
    let l_color = frame.lights[103].xyz;
    let l_decay = frame.lights[103].w;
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
    let l_position = frame.lights[104].xyz;
    let l_distance = frame.lights[104].w;
    let l_color = frame.lights[105].xyz;
    let l_decay = frame.lights[105].w;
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
    let l_position = frame.lights[106].xyz;
    let l_distance = frame.lights[106].w;
    let l_color = frame.lights[107].xyz;
    let l_decay = frame.lights[107].w;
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
    let l_position = frame.lights[108].xyz;
    let l_distance = frame.lights[108].w;
    let l_color = frame.lights[109].xyz;
    let l_decay = frame.lights[109].w;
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
    let l_position = frame.lights[110].xyz;
    let l_distance = frame.lights[110].w;
    let l_color = frame.lights[111].xyz;
    let l_decay = frame.lights[111].w;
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
    let l_position = frame.lights[112].xyz;
    let l_distance = frame.lights[112].w;
    let l_color = frame.lights[113].xyz;
    let l_decay = frame.lights[113].w;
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
    let l_position = frame.lights[114].xyz;
    let l_distance = frame.lights[114].w;
    let l_color = frame.lights[115].xyz;
    let l_decay = frame.lights[115].w;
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
    let l_position = frame.lights[116].xyz;
    let l_distance = frame.lights[116].w;
    let l_color = frame.lights[117].xyz;
    let l_decay = frame.lights[117].w;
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
    let l_position = frame.lights[118].xyz;
    let l_distance = frame.lights[118].w;
    let l_color = frame.lights[119].xyz;
    let l_decay = frame.lights[119].w;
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
    let l_position = frame.lights[120].xyz;
    let l_distance = frame.lights[120].w;
    let l_color = frame.lights[121].xyz;
    let l_decay = frame.lights[121].w;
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
    let l_position = frame.lights[122].xyz;
    let l_distance = frame.lights[122].w;
    let l_color = frame.lights[123].xyz;
    let l_decay = frame.lights[123].w;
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
    let l_position = frame.lights[124].xyz;
    let l_distance = frame.lights[124].w;
    let l_color = frame.lights[125].xyz;
    let l_decay = frame.lights[125].w;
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
    let l_position = frame.lights[126].xyz;
    let l_distance = frame.lights[126].w;
    let l_color = frame.lights[127].xyz;
    let l_decay = frame.lights[127].w;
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
    let l_position = frame.lights[128].xyz;
    let l_distance = frame.lights[128].w;
    let l_direction = frame.lights[129].xyz;
    let l_decay = frame.lights[129].w;
    let l_color = frame.lights[130].xyz;
    let l_cone_cos = frame.lights[130].w;
    let l_penumbra_cos = frame.lights[131].x;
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
    let l_position = frame.lights[132].xyz;
    let l_distance = frame.lights[132].w;
    let l_direction = frame.lights[133].xyz;
    let l_decay = frame.lights[133].w;
    let l_color = frame.lights[134].xyz;
    let l_cone_cos = frame.lights[134].w;
    let l_penumbra_cos = frame.lights[135].x;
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
    let l_position = frame.lights[136].xyz;
    let l_distance = frame.lights[136].w;
    let l_direction = frame.lights[137].xyz;
    let l_decay = frame.lights[137].w;
    let l_color = frame.lights[138].xyz;
    let l_cone_cos = frame.lights[138].w;
    let l_penumbra_cos = frame.lights[139].x;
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
    let l_position = frame.lights[140].xyz;
    let l_distance = frame.lights[140].w;
    let l_direction = frame.lights[141].xyz;
    let l_decay = frame.lights[141].w;
    let l_color = frame.lights[142].xyz;
    let l_cone_cos = frame.lights[142].w;
    let l_penumbra_cos = frame.lights[143].x;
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
    let l_position = frame.lights[144].xyz;
    let l_distance = frame.lights[144].w;
    let l_direction = frame.lights[145].xyz;
    let l_decay = frame.lights[145].w;
    let l_color = frame.lights[146].xyz;
    let l_cone_cos = frame.lights[146].w;
    let l_penumbra_cos = frame.lights[147].x;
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
    let l_position = frame.lights[148].xyz;
    let l_distance = frame.lights[148].w;
    let l_direction = frame.lights[149].xyz;
    let l_decay = frame.lights[149].w;
    let l_color = frame.lights[150].xyz;
    let l_cone_cos = frame.lights[150].w;
    let l_penumbra_cos = frame.lights[151].x;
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
    let l_position = frame.lights[152].xyz;
    let l_distance = frame.lights[152].w;
    let l_direction = frame.lights[153].xyz;
    let l_decay = frame.lights[153].w;
    let l_color = frame.lights[154].xyz;
    let l_cone_cos = frame.lights[154].w;
    let l_penumbra_cos = frame.lights[155].x;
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
    let l_position = frame.lights[156].xyz;
    let l_distance = frame.lights[156].w;
    let l_direction = frame.lights[157].xyz;
    let l_decay = frame.lights[157].w;
    let l_color = frame.lights[158].xyz;
    let l_cone_cos = frame.lights[158].w;
    let l_penumbra_cos = frame.lights[159].x;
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
    let l_position = frame.lights[160].xyz;
    let l_distance = frame.lights[160].w;
    let l_direction = frame.lights[161].xyz;
    let l_decay = frame.lights[161].w;
    let l_color = frame.lights[162].xyz;
    let l_cone_cos = frame.lights[162].w;
    let l_penumbra_cos = frame.lights[163].x;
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
    let l_position = frame.lights[164].xyz;
    let l_distance = frame.lights[164].w;
    let l_direction = frame.lights[165].xyz;
    let l_decay = frame.lights[165].w;
    let l_color = frame.lights[166].xyz;
    let l_cone_cos = frame.lights[166].w;
    let l_penumbra_cos = frame.lights[167].x;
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
    let l_position = frame.lights[168].xyz;
    let l_distance = frame.lights[168].w;
    let l_direction = frame.lights[169].xyz;
    let l_decay = frame.lights[169].w;
    let l_color = frame.lights[170].xyz;
    let l_cone_cos = frame.lights[170].w;
    let l_penumbra_cos = frame.lights[171].x;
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
    let l_position = frame.lights[172].xyz;
    let l_distance = frame.lights[172].w;
    let l_direction = frame.lights[173].xyz;
    let l_decay = frame.lights[173].w;
    let l_color = frame.lights[174].xyz;
    let l_cone_cos = frame.lights[174].w;
    let l_penumbra_cos = frame.lights[175].x;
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
    let l_position = frame.lights[176].xyz;
    let l_distance = frame.lights[176].w;
    let l_direction = frame.lights[177].xyz;
    let l_decay = frame.lights[177].w;
    let l_color = frame.lights[178].xyz;
    let l_cone_cos = frame.lights[178].w;
    let l_penumbra_cos = frame.lights[179].x;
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
    let l_position = frame.lights[180].xyz;
    let l_distance = frame.lights[180].w;
    let l_direction = frame.lights[181].xyz;
    let l_decay = frame.lights[181].w;
    let l_color = frame.lights[182].xyz;
    let l_cone_cos = frame.lights[182].w;
    let l_penumbra_cos = frame.lights[183].x;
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
    let l_position = frame.lights[184].xyz;
    let l_distance = frame.lights[184].w;
    let l_direction = frame.lights[185].xyz;
    let l_decay = frame.lights[185].w;
    let l_color = frame.lights[186].xyz;
    let l_cone_cos = frame.lights[186].w;
    let l_penumbra_cos = frame.lights[187].x;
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
    let l_position = frame.lights[188].xyz;
    let l_distance = frame.lights[188].w;
    let l_direction = frame.lights[189].xyz;
    let l_decay = frame.lights[189].w;
    let l_color = frame.lights[190].xyz;
    let l_cone_cos = frame.lights[190].w;
    let l_penumbra_cos = frame.lights[191].x;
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
    {
      let light_color = frame.lights[1].xyz;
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
  {
    {
      let light_color = frame.lights[5].xyz;
      let light_direction = frame.lights[4].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[7].xyz;
      let light_direction = frame.lights[6].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[9].xyz;
      let light_direction = frame.lights[8].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[11].xyz;
      let light_direction = frame.lights[10].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[13].xyz;
      let light_direction = frame.lights[12].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[15].xyz;
      let light_direction = frame.lights[14].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[17].xyz;
      let light_direction = frame.lights[16].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[19].xyz;
      let light_direction = frame.lights[18].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[21].xyz;
      let light_direction = frame.lights[20].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[23].xyz;
      let light_direction = frame.lights[22].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[25].xyz;
      let light_direction = frame.lights[24].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[27].xyz;
      let light_direction = frame.lights[26].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[29].xyz;
      let light_direction = frame.lights[28].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[31].xyz;
      let light_direction = frame.lights[30].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[33].xyz;
      let light_direction = frame.lights[32].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[35].xyz;
      let light_direction = frame.lights[34].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[37].xyz;
      let light_direction = frame.lights[36].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[39].xyz;
      let light_direction = frame.lights[38].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[41].xyz;
      let light_direction = frame.lights[40].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[43].xyz;
      let light_direction = frame.lights[42].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[45].xyz;
      let light_direction = frame.lights[44].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[47].xyz;
      let light_direction = frame.lights[46].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[49].xyz;
      let light_direction = frame.lights[48].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[51].xyz;
      let light_direction = frame.lights[50].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[53].xyz;
      let light_direction = frame.lights[52].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[55].xyz;
      let light_direction = frame.lights[54].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[57].xyz;
      let light_direction = frame.lights[56].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[59].xyz;
      let light_direction = frame.lights[58].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[61].xyz;
      let light_direction = frame.lights[60].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  {
    {
      let light_color = frame.lights[63].xyz;
      let light_direction = frame.lights[62].xyz;
      let dot_nl = saturate(dot(geometry_normal, light_direction));
      var irradiance = dot_nl * light_color;
      direct_diffuse = direct_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
      direct_specular = direct_specular + irradiance * BRDF_BlinnPhong(light_direction, geometry_view_dir, geometry_normal, material_specular_color, material_specular_shininess) * 1.0;
    }
  }
  var irradiance = frame.ambient.rgb;
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[192].xyz, frame.lights[193].xyz, frame.lights[194].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[195].xyz, frame.lights[196].xyz, frame.lights[197].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[198].xyz, frame.lights[199].xyz, frame.lights[200].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[201].xyz, frame.lights[202].xyz, frame.lights[203].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[204].xyz, frame.lights[205].xyz, frame.lights[206].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[207].xyz, frame.lights[208].xyz, frame.lights[209].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[210].xyz, frame.lights[211].xyz, frame.lights[212].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[213].xyz, frame.lights[214].xyz, frame.lights[215].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[216].xyz, frame.lights[217].xyz, frame.lights[218].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[219].xyz, frame.lights[220].xyz, frame.lights[221].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[222].xyz, frame.lights[223].xyz, frame.lights[224].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[225].xyz, frame.lights[226].xyz, frame.lights[227].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[228].xyz, frame.lights[229].xyz, frame.lights[230].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[231].xyz, frame.lights[232].xyz, frame.lights[233].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[234].xyz, frame.lights[235].xyz, frame.lights[236].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[237].xyz, frame.lights[238].xyz, frame.lights[239].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[240].xyz, frame.lights[241].xyz, frame.lights[242].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[243].xyz, frame.lights[244].xyz, frame.lights[245].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[246].xyz, frame.lights[247].xyz, frame.lights[248].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[249].xyz, frame.lights[250].xyz, frame.lights[251].xyz, geometry_normal);
  irradiance = irradiance + getHemisphereLightIrradiance(frame.lights[252].xyz, frame.lights[253].xyz, frame.lights[254].xyz, geometry_normal);
  indirect_diffuse = indirect_diffuse + irradiance * BRDF_Lambert(material_diffuse_color);
  let outgoing_light = direct_diffuse + indirect_diffuse + direct_specular + vec3f(0.0) + total_emissive_radiance;
  diffuse_color.a = 1.0;
  var frag = vec4f(outgoing_light, diffuse_color.a);
  frag = sRGBTransferOETF(frag);
  return frag;
}
