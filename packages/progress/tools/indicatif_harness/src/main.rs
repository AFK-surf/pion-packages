// Renders progress-bar states with indicatif into an in-memory terminal.
// Input: JSON list of {template, chars?, ticks?, len (null = spinner), pos,
// width, msg, prefix, finish?}; output: the same list with "lines" added.
use indicatif::{InMemoryTerm, ProgressBar, ProgressDrawTarget, ProgressStyle, TermLike};
use serde_json::{json, Value};
use std::io::Read;

fn main() {
    let mut input = String::new();
    std::io::stdin().read_to_string(&mut input).unwrap();
    let v: Value = serde_json::from_str(&input).unwrap();
    let mut out = Vec::new();
    for c in v.as_array().unwrap() {
        let width = c["width"].as_u64().unwrap() as u16;
        let term = InMemoryTerm::new(10, width);
        let pb = match c["len"].as_u64() {
            Some(len) => ProgressBar::with_draw_target(Some(len), ProgressDrawTarget::term_like(Box::new(term.clone()))),
            None => ProgressBar::with_draw_target(None, ProgressDrawTarget::term_like(Box::new(term.clone()))),
        };
        let mut style = ProgressStyle::with_template(c["template"].as_str().unwrap()).unwrap();
        if let Some(chars) = c["chars"].as_str() { style = style.progress_chars(chars); }
        if let Some(t) = c["tick_chars"].as_str() { style = style.tick_chars(t); }
        pb.set_style(style);
        pb.set_message(c["msg"].as_str().unwrap_or("").to_string());
        pb.set_prefix(c["prefix"].as_str().unwrap_or("").to_string());
        let ticks = c["ticks"].as_u64().unwrap_or(0);
        for _ in 0..ticks { pb.tick(); }
        pb.set_position(c["pos"].as_u64().unwrap());
        if c["finish"].as_bool().unwrap_or(false) { pb.finish(); } else { pb.tick(); }
        let _ = term.width();
        out.push(json!({"case": c, "screen": term.contents()}));
    }
    println!("{}", serde_json::to_string(&out).unwrap());
}
