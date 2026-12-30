use std::{env, error::Error, fs, hint::black_box};

fn main() -> Result<(), Box<dyn Error>> {
    let args: Vec<_> = env::args().collect();
    let source = fs::read(&args[2])?;
    let count: usize = args[3].parse()?;
    let gids: Vec<u16> = args[5..]
        .iter()
        .map(|arg| arg.parse())
        .collect::<Result<_, _>>()?;
    let mut map = subsetter::GlyphRemapper::new();
    for &gid in &gids {
        map.remap(gid);
    }
    let mut output = Vec::new();
    for _ in 0..count {
        output = black_box(subsetter::subset(black_box(&source), 0, &map)?);
    }
    if args[4] != "-" {
        fs::write(&args[4], &output)?;
    }
    let face = ttf_parser::Face::parse(&output, 0)?;
    for gid in gids {
        let new_gid = ttf_parser::GlyphId(map.get(gid).ok_or("missing GID mapping")?);
        let width = face.glyph_hor_advance(new_gid).ok_or("missing advance")?;
        let lsb = face.glyph_hor_side_bearing(new_gid).ok_or("missing bearing")?;
        println!("{gid} {width} {lsb}");
    }
    Ok(())
}
