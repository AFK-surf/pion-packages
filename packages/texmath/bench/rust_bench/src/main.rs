use math_core::{LatexToMathML, MathCoreConfig, MathDisplay, UnicodeSubstitution};
use std::error::Error;
use std::io::{self, Write};

fn main() -> Result<(), Box<dyn Error>> {
    let mut args = std::env::args().skip(1);
    let path = args
        .next()
        .ok_or("usage: texmath-rust-bench <corpus> <iters>")?;
    let iters: usize = args.next().ok_or("missing iteration count")?.parse()?;
    if iters == 0 {
        return Err("iteration count must be positive".into());
    }
    let raw = std::fs::read_to_string(path)?;
    let formulas: Vec<_> = raw
        .split('\n')
        .filter(|line| line.len() >= 2)
        .map(|line| {
            if let Some(tex) = line.strip_prefix("D ") {
                Ok((MathDisplay::Block, tex))
            } else if let Some(tex) = line.strip_prefix("I ") {
                Ok((MathDisplay::Inline, tex))
            } else {
                Err("invalid corpus row")
            }
        })
        .collect::<Result<_, _>>()?;
    let converter = LatexToMathML::new(
        MathCoreConfig {
            annotation: true,
            xml_namespace: true,
            unicode_substitution: UnicodeSubstitution::Never,
            ..MathCoreConfig::default()
        },
        vec![],
    )
    .map_err(|err| format!("{err:?}"))?;
    let mut output = io::BufWriter::new(io::stdout().lock());
    let mut total_bytes = 0;
    for i in 0..iters {
        for (index, &(display, tex)) in formulas.iter().enumerate() {
            let mathml = converter
                .convert_with_local_state(tex, display)
                .map_err(|err| format!("parse error on #{}: {err:?}", index + 1))?
                .mathml;
            total_bytes += mathml.len();
            if i == 0 {
                writeln!(output, "{mathml}")?;
            }
        }
    }
    writeln!(
        output,
        "COUNT={} BYTES={total_bytes}",
        formulas.len() * iters
    )?;
    output.flush()?;
    Ok(())
}
