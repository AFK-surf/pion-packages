use docx_rs::{DocumentChild, ParagraphChild, RunChild, TableCellContent, TableChild, TableRowChild};
use std::env;
use std::fs;

fn fnv1a64(s: &str) -> u64 {
    let mut h: u64 = 0xcbf29ce484222325;
    for &b in s.as_bytes() {
        h ^= b as u64;
        h = h.wrapping_mul(0x100000001b3);
    }
    h
}

fn push_paragraph_text(p: &docx_rs::Paragraph, out: &mut String) {
    for child in &p.children {
        match child {
            ParagraphChild::Run(r) => {
                for rc in &r.children {
                    match rc {
                        RunChild::Text(t) => out.push_str(&t.text),
                        RunChild::Tab(_) => out.push('\t'),
                        RunChild::Break(_) => out.push('\n'),
                        _ => {}
                    }
                }
            }
            ParagraphChild::Hyperlink(h) => {
                for hc in &h.children {
                    if let ParagraphChild::Run(r) = hc {
                        for rc in &r.children {
                            match rc {
                                RunChild::Text(t) => out.push_str(&t.text),
                                RunChild::Tab(_) => out.push('\t'),
                                RunChild::Break(_) => out.push('\n'),
                                _ => {}
                            }
                        }
                    }
                }
            }
            _ => {}
        }
    }
}

fn push_table_text(t: &docx_rs::Table, out: &mut String, first: &mut bool) {
    for row_child in &t.rows {
        let TableChild::TableRow(row) = row_child;
        if !*first {
            out.push('\n');
        }
        *first = false;
        for (ci, cell_child) in row.cells.iter().enumerate() {
            if ci > 0 {
                out.push('\t');
            }
            let TableRowChild::TableCell(cell) = cell_child;
            let mut cell_first = true;
            for content in &cell.children {
                match content {
                    TableCellContent::Paragraph(p) => {
                        if !cell_first {
                            out.push('\n');
                        }
                        cell_first = false;
                        push_paragraph_text(p, out);
                    }
                    TableCellContent::Table(inner) => {
                        push_table_text(inner, out, &mut cell_first);
                    }
                    _ => {}
                }
            }
        }
    }
}

fn doc_to_plain_text(doc: &docx_rs::Docx) -> String {
    let mut out = String::new();
    let mut first = true;
    for child in &doc.document.children {
        match child {
            DocumentChild::Paragraph(p) => {
                if !first {
                    out.push('\n');
                }
                first = false;
                push_paragraph_text(p, &mut out);
            }
            DocumentChild::Table(t) => {
                push_table_text(t, &mut out, &mut first);
            }
            _ => {}
        }
    }
    out
}

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 3 {
        eprintln!("usage: docx_rust_bench <file.docx> <iters>");
        std::process::exit(2);
    }
    let raw = fs::read(&args[1]).expect("read docx");
    let iters: usize = args[2].parse().unwrap_or(1);

    let mut total_blocks: i64 = 0;
    let mut total_paras: i64 = 0;
    let mut total_tables: i64 = 0;
    let mut total_text_bytes: i64 = 0;
    let mut last_hash: u64 = 0;

    for _ in 0..iters {
        let doc = docx_rs::read_docx(&raw).expect("parse docx");
        for child in &doc.document.children {
            match child {
                DocumentChild::Paragraph(_) => {
                    total_blocks += 1;
                    total_paras += 1;
                }
                DocumentChild::Table(_) => {
                    total_blocks += 1;
                    total_tables += 1;
                }
                _ => {}
            }
        }
        let plain = doc_to_plain_text(&doc);
        total_text_bytes += plain.len() as i64;
        last_hash = fnv1a64(&plain);
    }

    println!(
        "blocks={} paras={} tables={} text_bytes={} fnv1a64={}",
        total_blocks, total_paras, total_tables, total_text_bytes, last_hash
    );
}
