use comfy_table::*;
use serde_json::{json, Value};
use std::io::Read;

fn preset(name: &str) -> TableStyle {
    match name {
        "ASCII_FULL" => presets::ASCII_FULL,
        "ASCII_FULL_CONDENSED" => presets::ASCII_FULL_CONDENSED,
        "UTF8_FULL" => presets::UTF8_FULL,
        "UTF8_FULL_CONDENSED" => presets::UTF8_FULL_CONDENSED,
        "ASCII_MARKDOWN" => presets::ASCII_MARKDOWN,
        "NOTHING" => presets::NOTHING,
        _ => panic!("preset {name}"),
    }
}

fn strs(v: &Value) -> Vec<String> {
    v.as_array().unwrap().iter().map(|x| x.as_str().unwrap().to_string()).collect()
}

fn cells(v: &Value) -> Vec<Cell> {
    v.as_array().unwrap().iter().map(|x| {
        if let Some(s) = x.as_str() { return Cell::new(s); }
        let c = Cell::new(x["t"].as_str().unwrap());
        match x["a"].as_str().unwrap_or("l") {
            "r" => c.set_alignment(CellAlignment::Right),
            "c" => c.set_alignment(CellAlignment::Center),
            _ => c.set_alignment(CellAlignment::Left),
        }
    }).collect()
}

fn width(v: &Value) -> Width {
    let a = v.as_array().unwrap();
    let n = a[1].as_u64().unwrap() as u16;
    if a[0].as_str().unwrap() == "p" { Width::Percentage(n) } else { Width::Fixed(n) }
}

fn constraint(v: &Value) -> ColumnConstraint {
    match v["kind"].as_str().unwrap() {
        "content" => ColumnConstraint::ContentWidth,
        "abs" => ColumnConstraint::Absolute(width(&v["w"])),
        "lower" => ColumnConstraint::LowerBoundary(width(&v["w"])),
        "upper" => ColumnConstraint::UpperBoundary(width(&v["w"])),
        _ => ColumnConstraint::Boundaries { lower: width(&v["lo"]), upper: width(&v["hi"]) },
    }
}

pub fn render(s: &Value) -> String {
    let mut t = Table::new();
    let p = s["preset"].as_str().unwrap_or("ASCII_FULL");
    t.load_style(preset(p));
    if s["round"].as_bool().unwrap_or(false) {
        t.load_style(preset(p).top_border(LineStyle::new('╭', '─', '┬', '╮')).bottom_border(LineStyle::new('╰', '─', '┴', '╯')));
    }
    match s["arrangement"].as_str().unwrap_or("disabled") {
        "dynamic" => { t.set_content_arrangement(ContentArrangement::Dynamic); }
        "full" => { t.set_content_arrangement(ContentArrangement::DynamicFullWidth); }
        _ => {}
    }
    if let Some(w) = s["width"].as_u64() { t.set_width(w as u16); }
    if !s["header"].is_null() { t.set_header(strs(&s["header"])); }
    for r in s["rows"].as_array().unwrap() { t.add_row(cells(r)); }
    if let Some(cols) = s["columns"].as_array() {
        for (i, c) in cols.iter().enumerate() {
            let Some(col) = t.column_mut(i) else { continue };
            match c["align"].as_str().unwrap_or("l") {
                "r" => { col.set_cell_alignment(CellAlignment::Right); }
                "c" => { col.set_cell_alignment(CellAlignment::Center); }
                _ => {}
            }
            if !c["constraint"].is_null() { col.set_constraint(constraint(&c["constraint"])); }
        }
    }
    t.to_string()
}

fn main() {
    let mut input = String::new();
    std::io::stdin().read_to_string(&mut input).unwrap();
    let v: Value = serde_json::from_str(&input).unwrap();
    let mut out = Vec::new();
    for s in v.as_array().unwrap() {
        out.push(json!({"scenario": s, "output": render(s)}));
    }
    println!("{}", serde_json::to_string(&out).unwrap());
}
