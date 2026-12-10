// pico-args 0.5.0 side of the argp benchmark: the same declaration and output as ../pion_argp.
use std::ffi::OsString;

fn render(words: Vec<OsString>) -> String {
    let mut a = pico_args::Arguments::from_vec(words);
    let tags: Vec<String> = match a.values_from_str("--tag") {
        Ok(v) => v,
        Err(_) => return "ERR".to_string(),
    };
    let name: Option<String> = match a.opt_value_from_str("--name") {
        Ok(v) => v,
        Err(_) => return "ERR".to_string(),
    };
    let count: Option<i32> = match a.opt_value_from_str("--count") {
        Ok(v) => v,
        Err(_) => return "ERR".to_string(),
    };
    let verbose = a.contains("--verbose");
    let rest = a.finish();
    let mut args = Vec::new();
    for r in rest {
        let s = r.into_string().unwrap();
        if s.starts_with('-') {
            return "ERR".to_string();
        }
        args.push(s);
    }
    format!(
        "n={} c={} v={} t={} a={}",
        name.unwrap_or_else(|| "-".to_string()),
        count.map(|c| c.to_string()).unwrap_or_else(|| "-".to_string()),
        if verbose { "1" } else { "0" },
        tags.join(","),
        args.join(",")
    )
}

fn main() {
    let argv: Vec<String> = std::env::args().collect();
    let text = std::fs::read_to_string(&argv[1]).unwrap();
    let iters: usize = argv[2].parse().unwrap_or(1);
    let lines: Vec<Vec<String>> = text
        .lines()
        .map(|l| l.split(' ').filter(|w| !w.is_empty()).map(|w| w.to_string()).collect())
        .collect();
    let mut first = String::new();
    let mut total: i64 = 0;
    for it in 0..iters {
        for words in &lines {
            let r = render(words.iter().map(OsString::from).collect());
            total += r.len() as i64;
            if it == 0 {
                first.push_str(&r);
                first.push('\n');
            }
        }
    }
    print!("{}", first);
    println!("checksum={}", total);
}
