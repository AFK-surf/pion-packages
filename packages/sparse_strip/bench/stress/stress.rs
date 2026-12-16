use sha2::{Digest, Sha256};
use vello_cpu::color::palette::css::{BLACK, RED};
use vello_cpu::kurbo::{Affine, BezPath, Cap, Join, Rect, Shape, Stroke};
use vello_cpu::{Pixmap, RenderContext, Resources};

const SIDE: u16 = 256;

fn is_long(mode: &str)->bool {matches!(mode,"long4095"|"long4098"|"moving"|"competing")}

fn draw(ctx: &mut RenderContext, path: &BezPath, clip: &BezPath, mode: &str, frame: usize) {
    if is_long(mode.as_ref()) {
        if mode=="competing" {
            for i in 0..3 {
                ctx.set_transform(Affine::translate((f64::from(i),f64::from(i))));
                ctx.fill_path(path);
            }
            return;
        }
        let dx=if mode=="moving" {frame as f64 / 64.0} else {0.0};
        ctx.set_transform(Affine::translate((dx,0.0)));
        ctx.fill_path(path);
        return;
    }
    for row in 0..8 {
        for col in 0..8 {
            let x = f64::from(col * 30 + 3);
            let y = f64::from(row * 30 + 3);
            if mode == "cold" {
                let mut fresh = BezPath::new();
                let dx = (frame * 64 + (row * 8 + col) as usize) as f64 / 65536.0;
                fresh.move_to((x + dx, y));
                fresh.curve_to((x, y + 22.0), (x + 20.0, y), (x + 24.0, y + 24.0));
                fresh.close_path();
                ctx.fill_path(&fresh);
                continue;
            }
            if mode == "affine" {
                let scale = 1.0 - frame as f64 / 4096.0;
                ctx.set_transform(Affine::new([scale, 0.0, 0.0, scale, x, y]));
            } else {
                ctx.set_transform(Affine::translate((x, y)));
            }
            match mode {
                "stroke" | "stroke-curves" => ctx.stroke_path(path),
                "clip" => {
                    ctx.push_clip_path(clip);
                    ctx.fill_path(path);
                    ctx.pop_clip();
                }
                _ => ctx.fill_path(path),
            }
        }
    }
}

fn main() {
    let mut args = std::env::args().skip(1);
    let mode = args.next().expect("mode");
    let rounds: usize = args
        .next()
        .expect("rounds")
        .parse()
        .expect("positive rounds");
    assert!(
        rounds > 0
            && matches!(
                mode.as_str(),
                "cold"
                    | "long4095" | "long4098" | "moving" | "competing"
                    | "affine"
                    | "alias"
                    | "blend"
                    | "fill"
                    | "stroke"
                    | "stroke-curves"
                    | "clip"
                    | "raster"
            )
    );
    let mut path = BezPath::new();
    path.move_to(if is_long(mode.as_ref()) { (0.0, 0.0) } else { (1.0, 13.0) });
    if is_long(mode.as_ref()) {
        for i in 1..match mode.as_str() {"long4095"=>4095,"long4098"=>4098,_=>4096} {
            let row = i / 128;
            let col = if row % 2 == 0 { i % 128 } else { 127 - i % 128 };
            path.line_to((f64::from(2 * col), f64::from(row * 8 + i % 3)));
        }
    } else if mode == "stroke" {
        path.line_to((26.0, 9.0));
        path.line_to((26.0, 25.0));
        path.line_to((1.0, 25.0));
    } else {
        path.curve_to((5.0, 1.0), (20.0, 0.0), (26.0, 9.0));
        path.curve_to((30.0, 21.0), (8.0, 28.0), (1.0, 13.0));
    }
    path.close_path();
    let clip = Rect::new(5.0, 3.0, 24.0, 22.0).to_path(0.0);
    let mut ctx = RenderContext::new(SIDE, SIDE);
    let mut resources = Resources::new();
    if mode == "raster" {
        ctx.set_paint(BLACK);
        draw(&mut ctx, &path, &clip, "clip", 0);
        ctx.flush();
    }
    let mut pixels = Pixmap::new(0, 0);
    for frame in 0..rounds {
        if mode != "raster" {
            ctx.reset();
            ctx.set_paint(BLACK);
            if mode == "alias" {
                ctx.set_aliasing_threshold(Some(128));
            }
            ctx.set_stroke(Stroke::new(2.0).with_join(Join::Bevel).with_caps(Cap::Butt));
            draw(&mut ctx, &path, &clip, &mode, frame as usize);
            if mode == "blend" {
                ctx.set_paint(RED.with_alpha(128.0 / 255.0));
                draw(&mut ctx, &path, &clip, &mode, frame as usize);
            }
            ctx.flush();
        }
        pixels = Pixmap::new(SIDE, SIDE);
        ctx.render(&mut pixels, &mut resources);
    }
    if let Some(path) = args.next() {
        std::fs::write(path, pixels.data_as_u8_slice()).expect("write RGBA");
    }
    println!("{:x}", Sha256::digest(pixels.data_as_u8_slice()));
}
