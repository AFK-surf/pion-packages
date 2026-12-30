use moxcms::{ColorProfile, Layout, TransformOptions, Xyzd};

#[no_mangle]
pub extern "C" fn alloc(n: usize) -> *mut u8 {
    let mut v = Vec::<u8>::with_capacity(n.max(1));
    let p = v.as_mut_ptr();
    std::mem::forget(v);
    p
}

/// Mirrors hayro-interpret 0.9.0 `color/icc.rs`: sRGB destination, default options, 8-bit transforms.
/// mode 0: `convert` (create_transform_8bit to Layout::Rgb); 1: `convert_in_place` (RGB only);
/// 2: mode 0 after overriding `white_point` the way `color/lab.rs` does; 3: gray `to_luma`;
/// 4: `hayro` (for n == 3, try `create_in_place_transform_8bit`, fall back to `create_transform_8bit`).
#[no_mangle]
pub unsafe extern "C" fn run(pp: *const u8, pl: usize, n: u32, mode: u32, ip: *const u8, il: usize, op: *mut u8) -> i32 {
    let profile = std::slice::from_raw_parts(pp, pl);
    let input = std::slice::from_raw_parts(ip, il);
    let mut src = match ColorProfile::new_from_slice(profile) {
        Ok(p) => p,
        Err(_) => return -1,
    };
    let layout = match n {
        1 => Layout::Gray,
        3 => Layout::Rgb,
        4 => Layout::Rgba,
        _ => return -2,
    };
    if mode == 2 {
        src.white_point = Xyzd::new(0.9505, 1.0, 1.089);
    }
    let dest = ColorProfile::new_srgb();
    let px = il / n as usize;
    if mode == 1 {
        if n != 3 {
            return -2;
        }
        let t = match src.create_in_place_transform_8bit(layout, &dest, TransformOptions::default()) {
            Ok(t) => t,
            Err(_) => return -3,
        };
        let out = std::slice::from_raw_parts_mut(op, px * 3);
        out.copy_from_slice(&input[..px * 3]);
        if t.transform(out).is_err() {
            return -4;
        }
        return (px * 3) as i32;
    }
    if mode == 3 {
        if n != 1 {
            return -2;
        }
        let mut luma = ColorProfile::new_gray_with_gamma(1.0);
        luma.gray_trc = dest.red_trc.clone();
        let t = match src.create_in_place_transform_8bit(layout, &luma, TransformOptions::default()) {
            Ok(t) => t,
            Err(_) => return -3,
        };
        let out = std::slice::from_raw_parts_mut(op, px);
        out.copy_from_slice(&input[..px]);
        if t.transform(out).is_err() {
            return -4;
        }
        return px as i32;
    }
    if mode == 4 {
        if n == 3 {
            if let Ok(t) = src.create_in_place_transform_8bit(layout, &dest, TransformOptions::default()) {
                let out = std::slice::from_raw_parts_mut(op, px * 3);
                out.copy_from_slice(&input[..px * 3]);
                if t.transform(out).is_err() {
                    return -4;
                }
                return (px * 3) as i32;
            }
        }
        let t = match src.create_transform_8bit(layout, &dest, Layout::Rgb, TransformOptions::default()) {
            Ok(t) => t,
            Err(_) => return -3,
        };
        let out = std::slice::from_raw_parts_mut(op, px * 3);
        if t.transform(input, out).is_err() {
            return -4;
        }
        return (px * 3) as i32;
    }
    let t = match src.create_transform_8bit(layout, &dest, Layout::Rgb, TransformOptions::default()) {
        Ok(t) => t,
        Err(_) => return -3,
    };
    let out = std::slice::from_raw_parts_mut(op, px * 3);
    if t.transform(input, out).is_err() {
        return -4;
    }
    (px * 3) as i32
}
