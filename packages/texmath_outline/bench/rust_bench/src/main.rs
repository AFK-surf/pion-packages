use std::env;
use std::fs;
use std::io::{self, Write};
use ttf_parser::{Face, OutlineBuilder};

struct Formula {
    width: f64,
    height: f64,
    depth: f64,
    ops: Vec<Op>,
}

enum Op {
    Glyph {
        cp: char,
        x: f64,
        y: f64,
        scale: f64,
        color: String,
    },
    Rule {
        x: f64,
        y: f64,
        w: f64,
        h: f64,
        color: String,
    },
}

enum PathCmd {
    MoveTo(f64, f64),
    LineTo(f64, f64),
    QuadTo(f64, f64, f64, f64),
    Close,
}

struct OutlinePath {
    cmds: Vec<PathCmd>,
    color: String,
}

struct RuleRect {
    x: f64,
    y: f64,
    w: f64,
    h: f64,
    color: String,
}

struct Collector {
    origin_x: f64,
    baseline_y: f64,
    scale: f64,
    cmds: Vec<PathCmd>,
}

impl OutlineBuilder for Collector {
    fn move_to(&mut self, x: f32, y: f32) {
        self.cmds.push(PathCmd::MoveTo(
            self.origin_x + (x as f64) * self.scale,
            self.baseline_y - (y as f64) * self.scale,
        ));
    }
    fn line_to(&mut self, x: f32, y: f32) {
        self.cmds.push(PathCmd::LineTo(
            self.origin_x + (x as f64) * self.scale,
            self.baseline_y - (y as f64) * self.scale,
        ));
    }
    fn quad_to(&mut self, x1: f32, y1: f32, x: f32, y: f32) {
        self.cmds.push(PathCmd::QuadTo(
            self.origin_x + (x1 as f64) * self.scale,
            self.baseline_y - (y1 as f64) * self.scale,
            self.origin_x + (x as f64) * self.scale,
            self.baseline_y - (y as f64) * self.scale,
        ));
    }
    fn curve_to(&mut self, _x1: f32, _y1: f32, _x2: f32, _y2: f32, _x: f32, _y: f32) {}
    fn close(&mut self) {
        self.cmds.push(PathCmd::Close);
    }
}

fn fmt_num(v: f64) -> String {
    if !v.is_finite() {
        return "0".to_string();
    }
    let scale = 1000.0_f64;
    let scaled = v * scale;
    let rounded = if scaled >= 0.0 {
        (scaled + 0.5) as i64
    } else {
        (scaled - 0.5) as i64
    };
    if rounded == 0 {
        return "0".to_string();
    }
    let neg = rounded < 0;
    let abs_v = if neg { -rounded } else { rounded };
    let int_part = abs_v / 1000;
    let frac_part = abs_v % 1000;
    if frac_part == 0 {
        return if neg {
            format!("-{}", int_part)
        } else {
            int_part.to_string()
        };
    }
    let mut frac = format!("{:03}", frac_part);
    while frac.ends_with('0') {
        frac.pop();
    }
    if neg {
        format!("-{}.{}", int_part, frac)
    } else {
        format!("{}.{}", int_part, frac)
    }
}

fn quad_extremum(p0: f64, c: f64, p1: f64) -> Option<f64> {
    let denom = p0 - 2.0 * c + p1;
    if denom == 0.0 {
        return None;
    }
    let t = (p0 - c) / denom;
    if t > 0.0 && t < 1.0 {
        let mt = 1.0 - t;
        Some(mt * mt * p0 + 2.0 * mt * t * c + t * t * p1)
    } else {
        None
    }
}

fn render_formula(face: &Face<'_>, f: &Formula, font_size: f64) -> String {
    let upem = face.units_per_em() as f64;
    let root_h = f.height;
    let mut paths: Vec<OutlinePath> = Vec::new();
    let mut rects: Vec<RuleRect> = Vec::new();

    for op in &f.ops {
        match op {
            Op::Glyph {
                cp,
                x,
                y,
                scale,
                color,
            } => {
                if let Some(gid) = face.glyph_index(*cp) {
                    let s = (*scale * font_size) / upem;
                    let mut col = Collector {
                        origin_x: *x * font_size,
                        baseline_y: (root_h - *y) * font_size,
                        scale: s,
                        cmds: Vec::new(),
                    };
                    let _ = face.outline_glyph(gid, &mut col);
                    if !col.cmds.is_empty() {
                        paths.push(OutlinePath {
                            cmds: col.cmds,
                            color: color.clone(),
                        });
                    }
                }
            }
            Op::Rule { x, y, w, h, color } => {
                if *w > 0.0 && *h > 0.0 {
                    rects.push(RuleRect {
                        x: *x * font_size,
                        y: (root_h - (*y + *h)) * font_size,
                        w: *w * font_size,
                        h: *h * font_size,
                        color: color.clone(),
                    });
                }
            }
        }
    }

    let mut min_x = 0.0_f64;
    let mut min_y = 0.0_f64;
    let mut max_x = (f.width * font_size).max(0.0);
    let mut max_y = ((f.height + f.depth) * font_size).max(0.0);
    let mut has_any = false;
    let mut bmin_x = 0.0_f64;
    let mut bmin_y = 0.0_f64;
    let mut bmax_x = 0.0_f64;
    let mut bmax_y = 0.0_f64;

    let mut push_pt = |px: f64, py: f64| {
        if !has_any {
            bmin_x = px;
            bmax_x = px;
            bmin_y = py;
            bmax_y = py;
            has_any = true;
        } else {
            if px < bmin_x {
                bmin_x = px;
            }
            if px > bmax_x {
                bmax_x = px;
            }
            if py < bmin_y {
                bmin_y = py;
            }
            if py > bmax_y {
                bmax_y = py;
            }
        }
    };

    for p in &paths {
        let mut cur_x = 0.0_f64;
        let mut cur_y = 0.0_f64;
        for c in &p.cmds {
            match *c {
                PathCmd::MoveTo(x, y) | PathCmd::LineTo(x, y) => {
                    push_pt(x, y);
                    cur_x = x;
                    cur_y = y;
                }
                PathCmd::QuadTo(cx, cy, x, y) => {
                    push_pt(x, y);
                    if let Some(ex) = quad_extremum(cur_x, cx, x) {
                        push_pt(ex, y);
                    }
                    if let Some(ey) = quad_extremum(cur_y, cy, y) {
                        push_pt(x, ey);
                    }
                    cur_x = x;
                    cur_y = y;
                }
                PathCmd::Close => {}
            }
        }
    }
    for r in &rects {
        push_pt(r.x, r.y);
        push_pt(r.x + r.w, r.y + r.h);
    }
    if has_any {
        if bmin_x < min_x {
            min_x = bmin_x;
        }
        if bmin_y < min_y {
            min_y = bmin_y;
        }
        if bmax_x > max_x {
            max_x = bmax_x;
        }
        if bmax_y > max_y {
            max_y = bmax_y;
        }
    }

    let pad = 2.0;
    let vx = min_x - pad;
    let vy = min_y - pad;
    let vw = (max_x - min_x + pad * 2.0).max(1.0);
    let vh = (max_y - min_y + pad * 2.0).max(1.0);

    let mut out = String::with_capacity(2048);
    out.push_str("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"");
    out.push_str(&fmt_num(vw));
    out.push_str("\" height=\"");
    out.push_str(&fmt_num(vh));
    out.push_str("\" viewBox=\"");
    out.push_str(&fmt_num(vx));
    out.push(' ');
    out.push_str(&fmt_num(vy));
    out.push(' ');
    out.push_str(&fmt_num(vw));
    out.push(' ');
    out.push_str(&fmt_num(vh));
    out.push_str("\">");

    for r in &rects {
        let fill = if r.color.is_empty() {
            "currentColor"
        } else {
            &r.color
        };
        out.push_str("<rect x=\"");
        out.push_str(&fmt_num(r.x));
        out.push_str("\" y=\"");
        out.push_str(&fmt_num(r.y));
        out.push_str("\" width=\"");
        out.push_str(&fmt_num(r.w));
        out.push_str("\" height=\"");
        out.push_str(&fmt_num(r.h));
        out.push_str("\" fill=\"");
        out.push_str(fill);
        out.push_str("\"/>");
    }

    for p in &paths {
        let fill = if p.color.is_empty() {
            "currentColor"
        } else {
            &p.color
        };
        out.push_str("<path d=\"");
        for (i, c) in p.cmds.iter().enumerate() {
            if i > 0 {
                out.push(' ');
            }
            match *c {
                PathCmd::MoveTo(x, y) => {
                    out.push('M');
                    out.push_str(&fmt_num(x));
                    out.push(' ');
                    out.push_str(&fmt_num(y));
                }
                PathCmd::LineTo(x, y) => {
                    out.push('L');
                    out.push_str(&fmt_num(x));
                    out.push(' ');
                    out.push_str(&fmt_num(y));
                }
                PathCmd::QuadTo(cx, cy, x, y) => {
                    out.push('Q');
                    out.push_str(&fmt_num(cx));
                    out.push(' ');
                    out.push_str(&fmt_num(cy));
                    out.push(' ');
                    out.push_str(&fmt_num(x));
                    out.push(' ');
                    out.push_str(&fmt_num(y));
                }
                PathCmd::Close => out.push('Z'),
            }
        }
        out.push_str("\" fill=\"");
        out.push_str(fill);
        out.push_str("\"/>");
    }

    out.push_str("</svg>");
    out
}

fn parse_formulas(text: &str) -> Vec<Formula> {
    let mut formulas = Vec::new();
    let mut cur: Option<Formula> = None;
    for line in text.lines() {
        if line.is_empty() {
            continue;
        }
        let parts: Vec<&str> = line.split('\t').collect();
        match parts[0] {
            "F" => {
                if let Some(f) = cur.take() {
                    formulas.push(f);
                }
                cur = Some(Formula {
                    width: parts[1].parse().unwrap(),
                    height: parts[2].parse().unwrap(),
                    depth: parts[3].parse().unwrap(),
                    ops: Vec::new(),
                });
            }
            "G" => {
                if let Some(f) = cur.as_mut() {
                    let cp_u32: u32 = parts[1].parse().unwrap();
                    let cp = char::from_u32(cp_u32).unwrap();
                    f.ops.push(Op::Glyph {
                        cp,
                        x: parts[2].parse().unwrap(),
                        y: parts[3].parse().unwrap(),
                        scale: parts[4].parse().unwrap(),
                        color: parts.get(5).copied().unwrap_or("").to_string(),
                    });
                }
            }
            "R" => {
                if let Some(f) = cur.as_mut() {
                    f.ops.push(Op::Rule {
                        x: parts[1].parse().unwrap(),
                        y: parts[2].parse().unwrap(),
                        w: parts[3].parse().unwrap(),
                        h: parts[4].parse().unwrap(),
                        color: parts.get(5).copied().unwrap_or("").to_string(),
                    });
                }
            }
            _ => {}
        }
    }
    if let Some(f) = cur.take() {
        formulas.push(f);
    }
    formulas
}

fn main() {
    let args: Vec<String> = env::args().collect();
    let font_path = &args[1];
    let ops_path = &args[2];
    let iters: usize = args[3].parse().unwrap();

    let font_bytes = fs::read(font_path).expect("read font");
    let ops_text = fs::read_to_string(ops_path).expect("read ops");
    let formulas = parse_formulas(&ops_text);
    let face = Face::parse(&font_bytes, 0).expect("parse font");

    let mut total_bytes: usize = 0;
    let mut sample_svgs: Vec<String> = Vec::with_capacity(formulas.len());
    for r in 0..iters {
        for f in &formulas {
            let svg = render_formula(&face, f, 16.0);
            total_bytes += svg.len();
            if r == 0 {
                sample_svgs.push(svg);
            }
        }
    }

    let stdout = io::stdout();
    let mut out = io::BufWriter::new(stdout.lock());
    for svg in &sample_svgs {
        writeln!(out, "{}", svg).unwrap();
    }
    writeln!(out, "total_svg_bytes={}", total_bytes).unwrap();
}
