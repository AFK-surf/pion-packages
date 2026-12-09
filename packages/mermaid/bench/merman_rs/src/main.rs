//! merman (Rust) side of the mermaid head-to-head benchmark.
//!
//! Usage: merman_bench <corpus> [--iters N] [--timings]
//!
//! The corpus holds cases, each starting with a `%%CASE <name>` line (not part of the
//! case). Every iteration renders every case end to end (parse + layout + SVG). stdout is one `<name>\t<kind>\t<status>`
//! line per case, identical for both implementations when both accept the same diagrams
//! as the same kind. With `--timings`, stderr gets `T\t<case>\t<stage>\t<ns_per_iter>`
//! lines (stage = parse | layout | render | e2e; median of 5 batches).
use merman::svg::{LayoutOptions, RenderResourcePolicy, SvgDebugOptions, SvgRenderOptions};
use merman_core::{MermaidEngine, ParseOptions};
use merman_render::environment::RenderEnvironment;
use std::hint::black_box;
use std::time::Instant;

fn split_cases(text: &str) -> Vec<(String, String)> {
    let mut cases = Vec::new();
    let mut name: Option<String> = None;
    let mut body = String::new();
    for line in text.split('\n') {
        if let Some(rest) = line.strip_prefix("%%CASE ") {
            if let Some(n) = name.take() {
                cases.push((n, body.trim().to_string()));
            }
            name = Some(rest.trim().to_string());
            body.clear();
        } else if name.is_some() {
            body.push_str(line);
            body.push('\n');
        }
    }
    if let Some(n) = name {
        cases.push((n, body.trim().to_string()));
    }
    cases
}

fn kind_of(diagram_type: &str) -> &'static str {
    match diagram_type {
        "flowchart" | "flowchart-v2" | "flowchart-elk" | "graph" => "flowchart",
        "sequence" => "sequence",
        "state" | "stateDiagram" => "state",
        "class" | "classDiagram" => "class",
        "er" => "er",
        "pie" => "pie",
        "gantt" => "gantt",
        "mindmap" => "mindmap",
        "gitGraph" => "gitgraph",
        "timeline" => "timeline",
        "quadrantChart" => "quadrant",
        "journey" => "journey",
        "xychart" => "xychart",
        "block" => "block",
        "sankey" => "sankey",
        _ => "other",
    }
}

struct Ctx {
    engine: MermaidEngine,
    parse_opts: ParseOptions,
    layout: LayoutOptions,
    env: RenderEnvironment,
}

impl Ctx {
    /// Parse + layout + SVG; returns the diagram kind and the SVG length.
    fn e2e(&self, name: &str, src: &str) -> (&'static str, usize) {
        let parsed = self
            .engine
            .parse_diagram_for_render_model_sync(src, self.parse_opts)
            .unwrap_or_else(|e| panic!("{name}: parse: {e}"))
            .unwrap_or_else(|| panic!("{name}: no render model"));
        let kind = kind_of(&parsed.metadata().diagram_type);
        let artifact = merman_render::family::prepare(
            parsed.presentation(),
            &self.layout,
            self.env.begin_session().expect("session"),
        )
        .unwrap_or_else(|e| panic!("{name}: layout: {e}"));
        let svg = artifact
            .render_svg(&SvgRenderOptions::default(), &SvgDebugOptions::default())
            .unwrap_or_else(|e| panic!("{name}: render: {e}"));
        (kind, svg.svg().len())
    }
}

fn median_ns<F: FnMut()>(iters: usize, mut f: F) -> f64 {
    f(); // warm-up
    let per = (iters / 5).max(1);
    let mut batches = Vec::with_capacity(5);
    for _ in 0..5 {
        let t = Instant::now();
        for _ in 0..per {
            f();
        }
        batches.push(t.elapsed().as_nanos() as f64 / per as f64);
    }
    batches.sort_by(|a, b| a.partial_cmp(b).unwrap());
    batches[2]
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.len() < 2 {
        eprintln!("usage: merman_bench <corpus> [--iters N] [--timings]");
        std::process::exit(1);
    }
    let mut iters = 1usize;
    let mut timings = false;
    let mut i = 2;
    while i < args.len() {
        match args[i].as_str() {
            "--iters" if i + 1 < args.len() => {
                iters = args[i + 1].parse().unwrap_or(1).max(1);
                i += 2;
            }
            "--timings" => {
                timings = true;
                i += 1;
            }
            _ => i += 1,
        }
    }
    let text = std::fs::read_to_string(&args[1]).expect("read corpus");
    let cases = split_cases(&text);
    let ctx = Ctx {
        engine: MermaidEngine::new(),
        parse_opts: ParseOptions::strict(),
        layout: LayoutOptions::headless_svg_defaults(),
        env: RenderEnvironment::deterministic()
            .with_resource_policy(RenderResourcePolicy::trusted_native()),
    };

    let mut kinds: Vec<&'static str> = Vec::with_capacity(cases.len());
    if timings {
        for (name, src) in &cases {
            let ctx = &ctx;
            let parse = median_ns(iters, || {
                black_box(
                    ctx.engine
                        .parse_diagram_for_render_model_sync(black_box(src), ctx.parse_opts)
                        .unwrap()
                        .unwrap(),
                );
            });
            let parsed = ctx
                .engine
                .parse_diagram_for_render_model_sync(src, ctx.parse_opts)
                .unwrap()
                .unwrap();
            let layout = median_ns(iters, || {
                black_box(
                    merman_render::family::prepare(
                        parsed.presentation(),
                        &ctx.layout,
                        ctx.env.begin_session().unwrap(),
                    )
                    .unwrap(),
                );
            });
            // render consumes the prepared artifact: prepare it outside the timed window.
            let render = {
                let run = |n: usize| -> f64 {
                    let mut ns = 0u128;
                    for _ in 0..n {
                        let a = merman_render::family::prepare(
                            parsed.presentation(),
                            &ctx.layout,
                            ctx.env.begin_session().unwrap(),
                        )
                        .unwrap();
                        let t = Instant::now();
                        black_box(
                            a.render_svg(&SvgRenderOptions::default(), &SvgDebugOptions::default())
                                .unwrap()
                                .svg()
                                .len(),
                        );
                        ns += t.elapsed().as_nanos();
                    }
                    ns as f64 / n as f64
                };
                run(1);
                let per = (iters / 5).max(1);
                let mut b: Vec<f64> = (0..5).map(|_| run(per)).collect();
                b.sort_by(|x, y| x.partial_cmp(y).unwrap());
                b[2]
            };
            let e2e = median_ns(iters, || {
                black_box(ctx.e2e(name, black_box(src)));
            });
            kinds.push(kind_of(&parsed.metadata().diagram_type));
            eprintln!("T\t{name}\tparse\t{parse:.0}");
            eprintln!("T\t{name}\tlayout\t{layout:.0}");
            eprintln!("T\t{name}\trender\t{render:.0}");
            eprintln!("T\t{name}\te2e\t{e2e:.0}");
        }
    } else {
        // The kinds come from the first iteration's renders: no extra parse.
        let mut total = 0usize;
        for it in 0..iters {
            for (name, src) in &cases {
                let (kind, len) = ctx.e2e(name, src);
                if it == 0 {
                    kinds.push(kind);
                }
                total += len;
            }
        }
        black_box(total);
    }

    let mut out = String::new();
    for ((name, _), kind) in cases.iter().zip(kinds.iter()) {
        out.push_str(name);
        out.push('\t');
        out.push_str(kind);
        out.push_str("\tok\n");
    }
    print!("{out}");
}
