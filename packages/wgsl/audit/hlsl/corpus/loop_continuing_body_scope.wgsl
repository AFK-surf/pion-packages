@group(0) @binding(0) var<uniform> n : vec4i;
@fragment
fn fs_main() -> @location(0) vec4f {
  var i = 0;
  var s = 0;
  loop {
    let done = i >= n.x;
    var t = i * 2;
    s += t;
    continuing { i += 1; break if done; }
  }
  var j = 0;
  loop {
    let k = j + 1;
    if k == 3 { j += 1; continue; }
    switch (k) { case 5: { break; } default: { s += k; } }
    if k > n.y { break; }
    continuing { j = k; break if k > 10; }
  }
  return vec4f(f32(s), f32(i), f32(j), 0.0);
}
