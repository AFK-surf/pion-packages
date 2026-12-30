use std::{borrow::Cow, env, fs, hint::black_box};
use unicode_normalization::{
    is_nfc_quick, is_nfd_quick, is_nfkc_quick, is_nfkd_quick, IsNormalized, UnicodeNormalization,
};

fn normalize(input: &str, form: usize) -> Cow<'_, str> {
    let quick = match form {
        0 => is_nfc_quick,
        1 => is_nfd_quick,
        2 => is_nfkc_quick,
        3 => is_nfkd_quick,
        _ => unreachable!(),
    };
    if quick(input.chars()) == IsNormalized::Yes {
        return Cow::Borrowed(input);
    }
    Cow::Owned(match form {
        0 => input.nfc().collect(),
        1 => input.nfd().collect(),
        2 => input.nfkc().collect(),
        3 => input.nfkd().collect(),
        _ => unreachable!(),
    })
}

fn main() {
    assert_eq!(unicode_normalization::UNICODE_VERSION, (16, 0, 0));
    let args: Vec<_> = env::args().collect();
    let input = fs::read_to_string(&args[1]).unwrap();
    let iterations: usize = args[2].parse().unwrap();
    let mut total = 0;
    for _ in 0..iterations {
        let input = black_box(input.as_str());
        for form in 0..4 {
            total += normalize(input, form).len();
        }
    }
    println!("{total}");
    for form in 0..4 {
        println!("{}", normalize(&input, form));
    }
}
