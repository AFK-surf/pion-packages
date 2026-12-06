//! Folio W0 Rust oracle (native side).
//!
//! Compiles the pinned product worker source as a module and drives it through the same ABI v1 calls the
//! browser worker makes (`prepare` / `invoke` / `output_ptr`), so opening and
//! rendering are the product code path byte for byte: white background, a
//! fresh `RenderCache` per render, default long edge 1024, maximum 4096.
//!
//! stdout: one tab-separated line per page, byte-stable across runs:
//!   file_sha256  page  width  height  logical_w_bits  logical_h_bits  rgba_sha256  status
//! stderr (only with `--timing`): monotonic wall times in nanoseconds:
//!   timing  file_sha256  copy_in  -     0     ns   request copy into the worker (the document)
//!   timing  file_sha256  open     -     0     ns   `invoke` of the open request (parse, page tree)
//!   timing  file_sha256  render   page  iter  ns   `invoke` of a render request (includes building the frame)
//!   timing  file_sha256  copy     page  iter  ns   copying the frame out of the worker
//! There is no compile or instantiate phase natively (see `run_wasm.mjs` for those).
//! `--repeat N` renders the page range N times in this one process (iter 0 is the cold one).
//! Every iteration is checked: a render whose outcome (status, size) differs from iteration 0 ends
//! the run with a message naming the page and the iteration and exit status 4. Page phases are
//! reported for successful renders only; a reported time is at least 1 ns.

use std::io::Write;
use std::time::Instant;

// The product worker source, unmodified.
#[path = "../monoid-pdf-wasm/src/lib.rs"]
#[allow(dead_code)]
mod worker;

use worker::{abi_version, invoke, output_ptr, prepare};

const OPCODE_OPEN: u8 = 1;
const OPCODE_RENDER: u8 = 2;

/// Wall time of the phases of one ABI call, in nanoseconds.
struct Phases {
    /// `prepare` plus copying the request into the worker (the document bytes for an open).
    copy_in: u128,
    /// `invoke`: parse for an open; interpret, rasterize and build the response frame for a render.
    invoke: u128,
    /// Copying the response frame out of the worker's output buffer.
    copy_out: u128,
}

fn call(opcode: u8, payload: &[u8]) -> (Result<Vec<u8>, String>, Phases) {
    let mut phases = Phases { copy_in: 0, invoke: 0, copy_out: 0 };
    let total = 1 + payload.len();
    let Ok(total_u32) = u32::try_from(total) else {
        return (Err("request too large".to_string()), phases);
    };
    let started = Instant::now();
    let ptr = prepare(total_u32);
    if ptr.is_null() {
        return (Err("request too large".to_string()), phases);
    }
    // SAFETY: `prepare` returned a buffer of exactly `total` writable bytes.
    unsafe {
        *ptr = opcode;
        std::ptr::copy_nonoverlapping(payload.as_ptr(), ptr.add(1), payload.len());
    }
    phases.copy_in = started.elapsed().as_nanos();
    let started = Instant::now();
    let len = invoke() as usize;
    phases.invoke = started.elapsed().as_nanos();
    let started = Instant::now();
    // SAFETY: `output_ptr` points at the `len` bytes written by `invoke`.
    let frame = unsafe { std::slice::from_raw_parts(output_ptr(), len) }.to_vec();
    phases.copy_out = started.elapsed().as_nanos();
    let result = match frame.first() {
        Some(1) => Ok(frame),
        Some(_) => Err(String::from_utf8_lossy(&frame[1..]).into_owned()),
        None => Err("empty pdf worker response".to_string()),
    };
    (result, phases)
}

/// Maps a product error message to a stable category.
fn category(msg: &str) -> String {
    if let Some(rest) = msg.strip_prefix("pdf open failed: ") {
        let name: String = rest
            .chars()
            .take_while(|c| c.is_ascii_alphanumeric() || *c == '_')
            .collect();
        return format!("open_failed:{name}");
    }
    for (needle, cat) in [
        ("out of range", "page_out_of_range"),
        ("invalid pdf page dimensions", "invalid_dimensions"),
        ("empty pdf input", "empty_input"),
        ("request too large", "request_too_large"),
    ] {
        if msg.contains(needle) {
            return cat.to_string();
        }
    }
    "other".to_string()
}

fn u32_at(frame: &[u8], at: usize) -> u32 {
    u32::from_le_bytes([frame[at], frame[at + 1], frame[at + 2], frame[at + 3]])
}

fn usage() -> ! {
    eprintln!(
        "usage: folio-rust-oracle [--px N] [--pages A-B|A-|A] [--timing] [--repeat N] <file.pdf>\n\
         pages are 0-based and inclusive; the default is every page"
    );
    std::process::exit(2);
}

fn main() {
    let mut px: u32 = 0;
    let mut first: usize = 0;
    let mut last: usize = usize::MAX;
    let mut timing = false;
    let mut repeat: u32 = 1;
    let mut path: Option<String> = None;
    let mut args = std::env::args().skip(1);
    while let Some(arg) = args.next() {
        match arg.as_str() {
            "--px" => px = args.next().and_then(|v| v.parse().ok()).unwrap_or_else(|| usage()),
            "--repeat" => {
                repeat = args.next().and_then(|v| v.parse().ok()).unwrap_or_else(|| usage());
            }
            "--timing" => timing = true,
            "--pages" => {
                let spec = args.next().unwrap_or_else(|| usage());
                let (a, b) = match spec.split_once('-') {
                    Some((a, "")) => (a.parse().ok(), Some(usize::MAX)),
                    Some((a, b)) => (a.parse().ok(), b.parse().ok()),
                    None => (spec.parse().ok(), spec.parse().ok()),
                };
                match (a, b) {
                    (Some(a), Some(b)) if a <= b => (first, last) = (a, b),
                    _ => usage(),
                }
            }
            _ if arg.starts_with("--") => usage(),
            _ => path = Some(arg),
        }
    }
    let Some(path) = path else { usage() };
    if abi_version() != 1 {
        eprintln!("unexpected worker ABI version {}", abi_version());
        std::process::exit(2);
    }
    let bytes = match std::fs::read(&path) {
        Ok(bytes) => bytes,
        Err(err) => {
            eprintln!("cannot read {path}: {err}");
            std::process::exit(2);
        }
    };
    let file_sha = hex(&sha256(&bytes));
    let stdout = std::io::stdout();
    let mut out = stdout.lock();

    let (opened, phases) = call(OPCODE_OPEN, &bytes);
    drop(bytes);
    if timing {
        eprintln!("timing\t{file_sha}\tcopy_in\t-\t0\t{}", phases.copy_in.max(1));
        eprintln!("timing\t{file_sha}\topen\t-\t0\t{}", phases.invoke.max(1));
    }
    let count = match opened {
        Ok(frame) => u32_at(&frame, 1) as usize,
        Err(msg) => {
            writeln!(out, "{file_sha}\t-\t0\t0\t-\t-\t-\terror:{}", category(&msg)).unwrap();
            return;
        }
    };
    // A first page past the end is still requested once so it is counted as an error.
    let end = if count == 0 || first >= count { first } else { last.min(count - 1) };

    // What iteration 0 produced for each page: every later iteration must produce the same.
    let mut cold: Vec<String> = Vec::new();
    for iter in 0..repeat {
        for page in first..=end {
            let mut req = [0u8; 8];
            req[..4].copy_from_slice(&(page as u32).to_le_bytes());
            req[4..].copy_from_slice(&px.to_le_bytes());
            let (rendered, phases) = call(OPCODE_RENDER, &req);
            let outcome = match &rendered {
                Ok(frame) => format!("ok {}x{} {} bytes", u32_at(frame, 1), u32_at(frame, 5), frame.len()),
                Err(msg) => format!("error:{}", category(msg)),
            };
            // Page phases are reported for successful renders only.
            if timing && rendered.is_ok() {
                eprintln!("timing\t{file_sha}\trender\t{page}\t{iter}\t{}", phases.invoke.max(1));
                eprintln!("timing\t{file_sha}\tcopy\t{page}\t{iter}\t{}", phases.copy_out.max(1));
            }
            if iter > 0 {
                let expected = &cold[page - first];
                if &outcome != expected {
                    out.flush().unwrap();
                    eprintln!(
                        "folio-rust-oracle: page {page} iteration {iter}: {outcome}, but iteration 0 was {expected}"
                    );
                    std::process::exit(4);
                }
                continue;
            }
            cold.push(outcome);
            match rendered {
                Ok(frame) => {
                    let (w, h) = (u32_at(&frame, 1), u32_at(&frame, 5));
                    let (lw, lh) = (u32_at(&frame, 9), u32_at(&frame, 13));
                    let rgba = hex(&sha256(&frame[17..]));
                    writeln!(out, "{file_sha}\t{page}\t{w}\t{h}\t{lw:08x}\t{lh:08x}\t{rgba}\tok")
                }
                Err(msg) => {
                    writeln!(out, "{file_sha}\t{page}\t0\t0\t-\t-\t-\terror:{}", category(&msg))
                }
            }
            .unwrap();
            // Flush per page: a driver attributes a crash or timeout to the first missing page.
            out.flush().unwrap();
        }
    }
}

fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|b| format!("{b:02x}")).collect()
}

/// FIPS 180-4 SHA-256, kept local so the lock file adds no crate to the product's.
fn sha256(data: &[u8]) -> [u8; 32] {
    const K: [u32; 64] = [
        0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4,
        0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe,
        0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f,
        0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
        0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc,
        0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
        0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070, 0x19a4c116,
        0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
        0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7,
        0xc67178f2,
    ];
    let mut h: [u32; 8] = [
        0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab,
        0x5be0cd19,
    ];
    let mut block = |chunk: &[u8]| {
        let mut w = [0u32; 64];
        for (i, word) in chunk.chunks_exact(4).enumerate() {
            w[i] = u32::from_be_bytes([word[0], word[1], word[2], word[3]]);
        }
        for i in 16..64 {
            let s0 = w[i - 15].rotate_right(7) ^ w[i - 15].rotate_right(18) ^ (w[i - 15] >> 3);
            let s1 = w[i - 2].rotate_right(17) ^ w[i - 2].rotate_right(19) ^ (w[i - 2] >> 10);
            w[i] = w[i - 16]
                .wrapping_add(s0)
                .wrapping_add(w[i - 7])
                .wrapping_add(s1);
        }
        let mut v = h;
        for i in 0..64 {
            let s1 = v[4].rotate_right(6) ^ v[4].rotate_right(11) ^ v[4].rotate_right(25);
            let ch = (v[4] & v[5]) ^ (!v[4] & v[6]);
            let t1 = v[7]
                .wrapping_add(s1)
                .wrapping_add(ch)
                .wrapping_add(K[i])
                .wrapping_add(w[i]);
            let s0 = v[0].rotate_right(2) ^ v[0].rotate_right(13) ^ v[0].rotate_right(22);
            let maj = (v[0] & v[1]) ^ (v[0] & v[2]) ^ (v[1] & v[2]);
            let t2 = s0.wrapping_add(maj);
            v = [t1.wrapping_add(t2), v[0], v[1], v[2], v[3].wrapping_add(t1), v[4], v[5], v[6]];
        }
        for (state, add) in h.iter_mut().zip(v) {
            *state = state.wrapping_add(add);
        }
    };
    let mut chunks = data.chunks_exact(64);
    for chunk in &mut chunks {
        block(chunk);
    }
    let mut tail = chunks.remainder().to_vec();
    tail.push(0x80);
    while tail.len() % 64 != 56 {
        tail.push(0);
    }
    tail.extend_from_slice(&((data.len() as u64) * 8).to_be_bytes());
    for chunk in tail.chunks_exact(64) {
        block(chunk);
    }
    let mut out = [0u8; 32];
    for (i, word) in h.iter().enumerate() {
        out[i * 4..i * 4 + 4].copy_from_slice(&word.to_be_bytes());
    }
    out
}
