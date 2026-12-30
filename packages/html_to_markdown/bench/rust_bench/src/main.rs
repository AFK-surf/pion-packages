use htmd::options::{BrStyle, BulletListMarker, Options};
use htmd::HtmlToMarkdown;

fn main() -> std::io::Result<()> {
    let path = std::env::args_os().nth(1).expect("usage: htmd_bench INPUT");
    let source = std::fs::read_to_string(path)?;
    let converter = HtmlToMarkdown::builder()
        .options(Options {
            br_style: BrStyle::Backslash,
            bullet_list_marker: BulletListMarker::Dash,
            ul_bullet_spacing: 1,
            ol_number_spacing: 1,
            pad_table_cells: false,
            preformatted_code: true,
            ..Options::default()
        })
        .skip_tags(vec!["head", "title", "script", "style", "noscript", "template"])
        .build();
    let mut output = String::new();
    for _ in 0..20 {
        output = converter.convert(std::hint::black_box(source.as_str()))?;
    }
    assert!(!output.is_empty());
    println!("{output}");
    Ok(())
}
