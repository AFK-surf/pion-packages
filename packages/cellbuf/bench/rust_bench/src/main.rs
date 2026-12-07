use std::env;
use std::fmt::Write as _;
use unicode_width::UnicodeWidthChar;

#[derive(Clone, Copy, PartialEq, Eq)]
struct Style {
    fg: i32,
    bg: i32,
    attrs: i32,
}

impl Style {
    const fn plain() -> Self {
        Self { fg: -1, bg: -1, attrs: 0 }
    }
}

#[derive(Clone, PartialEq, Eq)]
struct Cell {
    glyph: String,
    width: u8,
    style: Style,
}

impl Cell {
    fn blank() -> Self {
        Self { glyph: " ".to_string(), width: 1, style: Style::plain() }
    }
}

struct ScreenBuf {
    cols: usize,
    rows: usize,
    prev: Vec<Cell>,
    next: Vec<Cell>,
    fresh: bool,
}

impl ScreenBuf {
    fn new(cols: usize, rows: usize) -> Self {
        let size = cols * rows;
        Self {
            cols,
            rows,
            prev: vec![Cell::blank(); size],
            next: vec![Cell::blank(); size],
            fresh: true,
        }
    }

    fn erase_glyph(&mut self, i: usize) {
        let start = if self.next[i].width == 0 && i > 0 { i - 1 } else { i };
        let w = self.next[start].width as usize;
        for j in start..(start + w).min(self.next.len()) {
            self.next[j] = Cell::blank();
        }
    }

    fn draw(&mut self, x: usize, y: usize, end: usize, text: &str, style: Style) -> usize {
        if y >= self.rows {
            return x;
        }
        let max_end = end.min(self.cols);
        let mut col = x;
        for ch in text.chars() {
            let w = ch.width().unwrap_or(0);
            if w == 0 {
                continue;
            }
            if col + w > max_end {
                break;
            }
            let i = y * self.cols + col;
            for j in i..i + w {
                self.erase_glyph(j);
            }
            self.next[i] = Cell { glyph: ch.to_string(), width: w as u8, style };
            if w == 2 {
                self.next[i + 1] = Cell { glyph: String::new(), width: 0, style };
            }
            col += w;
        }
        col
    }

    fn draw_box(&mut self, x: usize, y: usize, w: usize, h: usize, title: &str, border: Style, title_style: Style) {
        let x1 = x + w - 1;
        let y1 = y + h - 1;
        self.draw(x, y, x + 1, "┌", border);
        self.draw(x1, y, x1 + 1, "┐", border);
        self.draw(x, y1, x + 1, "└", border);
        self.draw(x1, y1, x1 + 1, "┘", border);
        for cx in (x + 1)..x1 {
            self.draw(cx, y, cx + 1, "─", border);
            self.draw(cx, y1, cx + 1, "─", border);
        }
        for cy in (y + 1)..y1 {
            self.draw(x, cy, x + 1, "│", border);
            self.draw(x1, cy, x1 + 1, "│", border);
        }
        let titled = format!(" {} ", title);
        self.draw(x + 2, y, x1 - 1, &titled, title_style);
    }

    fn diff(&mut self, sync: bool) -> String {
        let size = self.cols * self.rows;
        let mut i = 0;
        if !self.fresh {
            while i < size && self.prev[i] == self.next[i] {
                i += 1;
            }
        }
        if i == size {
            return String::new();
        }
        let first = i;
        let mut out = String::new();
        if sync {
            out.push_str("\x1b[?2026h");
        }
        if self.fresh {
            out.push_str("\x1b[0m\x1b[2J");
            self.fresh = false;
        }
        let mut cursor: Option<usize> = None;
        let mut fg = -1;
        let mut bg = -1;
        let mut attrs = 0;
        while i < size {
            if self.prev[i] == self.next[i] || self.next[i].width == 0 {
                i += 1;
                continue;
            }
            if cursor != Some(i) {
                let _ = write!(out, "\x1b[{};{}H", i / self.cols + 1, i % self.cols + 1);
            }
            let st = self.next[i].style;
            if st.fg != fg || st.bg != bg || st.attrs != attrs {
                fg = st.fg;
                bg = st.bg;
                attrs = st.attrs;
                out.push_str("\x1b[0");
                if (attrs & 1) != 0 { out.push_str(";1"); }
                if (attrs & 2) != 0 { out.push_str(";2"); }
                if (attrs & 4) != 0 { out.push_str(";3"); }
                if (attrs & 8) != 0 { out.push_str(";4"); }
                if (attrs & 16) != 0 { out.push_str(";7"); }
                if fg >= 0 {
                    let _ = write!(out, ";38;2;{};{};{}", (fg >> 16) & 255, (fg >> 8) & 255, fg & 255);
                }
                if bg >= 0 {
                    let _ = write!(out, ";48;2;{};{};{}", (bg >> 16) & 255, (bg >> 8) & 255, bg & 255);
                }
                out.push('m');
            }
            let row_end = (i / self.cols + 1) * self.cols;
            if self.next[i].glyph == " " && fg < 0 && bg < 0 && attrs == 0 {
                let mut end = i + 1;
                while end < row_end
                    && self.next[end].glyph == " "
                    && self.next[end].style == Style::plain()
                    && self.prev[end] != self.next[end]
                {
                    end += 1;
                }
                if end - i >= 5 {
                    let _ = write!(out, "\x1b[{}X", end - i);
                    cursor = None;
                } else {
                    for _ in i..end { out.push(' '); }
                    cursor = if end < row_end { Some(end) } else { None };
                }
                i = end;
                continue;
            }
            let glyph_len = self.next[i].glyph.len();
            out.push_str(&self.next[i].glyph);
            i += self.next[i].width as usize;
            cursor = if i < row_end { Some(i) } else { None };
            if glyph_len > 1 {
                if let Some(c) = cursor {
                    let _ = write!(out, "\x1b[{};{}H", c / self.cols + 1, c % self.cols + 1);
                }
            }
        }
        if fg >= 0 || bg >= 0 || attrs != 0 {
            out.push_str("\x1b[0m");
        }
        if sync {
            out.push_str("\x1b[?2026l");
        }
        for j in first..size {
            if self.prev[j] != self.next[j] {
                self.prev[j] = self.next[j].clone();
            }
        }
        std::mem::swap(&mut self.prev, &mut self.next);
        out
    }
}

fn fnv1a_bytes(mut h: u64, data: &[u8]) -> u64 {
    for &b in data {
        h = (h ^ b as u64).wrapping_mul(1099511628211);
    }
    h
}

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 2 {
        eprintln!("usage: rust_cellbuf <frames>");
        std::process::exit(2);
    }
    let frames: usize = args[1].parse().expect("invalid frames");
    let mut buf = ScreenBuf::new(120, 40);
    let plain = Style::plain();
    let header = Style { fg: 0xE3E8F3, bg: 0x1A2130, attrs: 1 };
    let accent = Style { fg: 0xAAB9FF, bg: -1, attrs: 0 };

    let mut total_bytes: usize = 0;
    let mut h: u64 = 14695981039346656037;

    buf.draw_box(0, 0, 120, 40, "CellBuf Bench", plain, header);
    for r in 1..39 {
        let line = format!("Row {}: status=OK throughput=123.4MB/s 中文状态", r);
        buf.draw(2, r, 118, &line, accent);
    }
    let f0 = buf.diff(true);
    total_bytes += f0.len();
    h = fnv1a_bytes(h, f0.as_bytes());

    for f in 0..frames {
        let row = 1 + (f % 38);
        let col = 10 + ((f * 7) % 60);
        let text = format!("tick={}", f);
        buf.draw(col, row, 118, &text, header);
        let diff = buf.diff(true);
        total_bytes += diff.len();
        h = fnv1a_bytes(h, diff.as_bytes());
    }

    println!("frames={} bytes={} fnv64={}", frames, total_bytes, h);
}
