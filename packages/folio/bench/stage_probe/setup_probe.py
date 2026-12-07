#!/usr/bin/env python3
"""Prepare an isolated out-of-repo 5-stage FNV-1a instrumented build of rust-oracle.

Copies `packages/folio/bench/rust-oracle` plus pinned `vello_common 0.3.0` and
`vello_cpu 0.3.0` from the local Cargo registry into an external working directory
so the git tree stays untouched, inserts zero-perturbation FNV-1a probes at:
  1. image_input  (vello_cpu PaintType::Image / push_mask_layer)
  2. outline      (vello_common StripGenerator::fill / stroke / rect fast path)
  3. line         (vello_common flatten::{fill, stroke} output line buffer)
  4. strip_alpha  (vello_common render_with_clip strip metadata + alpha bytes)
  5. image_sample (vello_cpu fine/common/image.rs bilinear sample indices + RGBA)
"""
import argparse
import glob
import os
import pathlib
import shutil
import sys


PROBE_HOOKS_RS = """

pub mod probe_hooks {
    use core::sync::atomic::{AtomicU64, Ordering};
    const FNV_INIT: u64 = 0xcbf29ce484222325;
    const FNV_PRIME: u64 = 0x100000001b3;

    pub struct ProbeState {
        pub image_input: AtomicU64,
        pub image_input_n: AtomicU64,
        pub outline: AtomicU64,
        pub outline_n: AtomicU64,
        pub line: AtomicU64,
        pub line_n: AtomicU64,
        pub strip_alpha: AtomicU64,
        pub strip_alpha_n: AtomicU64,
        pub image_sample: AtomicU64,
        pub image_sample_n: AtomicU64,
    }

    pub static STATE: ProbeState = ProbeState {
        image_input: AtomicU64::new(FNV_INIT),
        image_input_n: AtomicU64::new(0),
        outline: AtomicU64::new(FNV_INIT),
        outline_n: AtomicU64::new(0),
        line: AtomicU64::new(FNV_INIT),
        line_n: AtomicU64::new(0),
        strip_alpha: AtomicU64::new(FNV_INIT),
        strip_alpha_n: AtomicU64::new(0),
        image_sample: AtomicU64::new(FNV_INIT),
        image_sample_n: AtomicU64::new(0),
    };

    #[inline(always)]
    pub fn reset() {
        for a in [&STATE.image_input, &STATE.outline, &STATE.line, &STATE.strip_alpha, &STATE.image_sample] {
            a.store(FNV_INIT, Ordering::Relaxed);
        }
        for c in [&STATE.image_input_n, &STATE.outline_n, &STATE.line_n, &STATE.strip_alpha_n, &STATE.image_sample_n] {
            c.store(0, Ordering::Relaxed);
        }
    }

    #[inline(always)]
    pub fn snapshot() -> [u64; 10] {
        [
            STATE.image_input.load(Ordering::Relaxed),
            STATE.image_input_n.load(Ordering::Relaxed),
            STATE.outline.load(Ordering::Relaxed),
            STATE.outline_n.load(Ordering::Relaxed),
            STATE.line.load(Ordering::Relaxed),
            STATE.line_n.load(Ordering::Relaxed),
            STATE.strip_alpha.load(Ordering::Relaxed),
            STATE.strip_alpha_n.load(Ordering::Relaxed),
            STATE.image_sample.load(Ordering::Relaxed),
            STATE.image_sample_n.load(Ordering::Relaxed),
        ]
    }

    #[inline(always)]
    pub fn mix_bytes(acc: &AtomicU64, cnt: &AtomicU64, bytes: &[u8]) {
        let mut h = acc.load(Ordering::Relaxed);
        for &b in bytes {
            h ^= b as u64;
            h = h.wrapping_mul(FNV_PRIME);
        }
        acc.store(h, Ordering::Relaxed);
        cnt.fetch_add(1, Ordering::Relaxed);
    }

    #[inline(always)]
    pub fn mix_u64(acc: &AtomicU64, v: u64) {
        let mut h = acc.load(Ordering::Relaxed);
        for b in v.to_le_bytes() {
            h ^= b as u64;
            h = h.wrapping_mul(FNV_PRIME);
        }
        acc.store(h, Ordering::Relaxed);
    }
}
"""


def replace_once(text, old, new, label):
    if old not in text:
        raise RuntimeError(f"expected marker not found: {label}")
    return text.replace(old, new, 1)


def find_crate(cargo_home, pattern):
    matches = sorted(glob.glob(os.path.join(cargo_home, "registry", "src", "index.crates.io-*", pattern)))
    if not matches:
        raise FileNotFoundError(f"crate {pattern} not found under {cargo_home}/registry/src")
    return pathlib.Path(matches[-1])


def setup(rust_oracle_dir, workdir, cargo_home):
    p = pathlib.Path(workdir).resolve()
    if p.exists():
        if not p.is_dir():
            raise SystemExit(f"refusing non-directory workdir: {p}")
        if any(p.iterdir()):
            raise SystemExit(f"refusing to reuse non-empty workdir: {p}")
    (p / "patched").mkdir(parents=True, exist_ok=True)
    shutil.copytree(rust_oracle_dir, p / "rust-oracle")
    shutil.copytree(find_crate(cargo_home, "vello_common-0.3.0"), p / "patched/vello_common")
    shutil.copytree(find_crate(cargo_home, "vello_cpu-0.3.0"), p / "patched/vello_cpu")

    # 1. Add probe_hooks to vello_common/src/lib.rs
    vc_lib = p / "patched/vello_common/src/lib.rs"
    vc_lib.write_text(vc_lib.read_text(encoding="utf-8") + PROBE_HOOKS_RS, encoding="utf-8")

    # 2. Instrument vello_common/src/strip_generator.rs
    sg_path = p / "patched/vello_common/src/strip_generator.rs"
    sg = sg_path.read_text(encoding="utf-8")
    sg = replace_once(
        sg,
        """        let cull_bbox = clip_path
            .map(|clip_path| clip_path.bbox)
            .unwrap_or(RectU16::new(0, 0, self.width, self.height));
        flatten::fill(
            self.level,
            path,
            transform,
            &mut self.line_buf,
            &mut self.flatten_ctx,
            cull_bbox,
        );

        self.generate_with_clip(aliasing_threshold, strip_storage, fill_rule, clip_path);""",
        """        let cull_bbox = clip_path
            .map(|clip_path| clip_path.bbox)
            .unwrap_or(RectU16::new(0, 0, self.width, self.height));
        let path_vec: Vec<PathEl> = path.into_iter().collect();
        {
            use crate::probe_hooks::{STATE, mix_u64};
            use core::sync::atomic::Ordering;
            STATE.outline_n.fetch_add(1, Ordering::Relaxed);
            mix_u64(&STATE.outline, 1);
            mix_u64(&STATE.outline, match fill_rule { Fill::NonZero => 0, Fill::EvenOdd => 1 });
            for c in transform.as_coeffs() { mix_u64(&STATE.outline, c.to_bits()); }
            for el in &path_vec {
                match *el {
                    PathEl::MoveTo(pt) => { mix_u64(&STATE.outline, 10); mix_u64(&STATE.outline, pt.x.to_bits()); mix_u64(&STATE.outline, pt.y.to_bits()); }
                    PathEl::LineTo(pt) => { mix_u64(&STATE.outline, 11); mix_u64(&STATE.outline, pt.x.to_bits()); mix_u64(&STATE.outline, pt.y.to_bits()); }
                    PathEl::QuadTo(p1, p2) => { mix_u64(&STATE.outline, 12); mix_u64(&STATE.outline, p1.x.to_bits()); mix_u64(&STATE.outline, p1.y.to_bits()); mix_u64(&STATE.outline, p2.x.to_bits()); mix_u64(&STATE.outline, p2.y.to_bits()); }
                    PathEl::CurveTo(p1, p2, p3) => { mix_u64(&STATE.outline, 13); for pt in [p1, p2, p3] { mix_u64(&STATE.outline, pt.x.to_bits()); mix_u64(&STATE.outline, pt.y.to_bits()); } }
                    PathEl::ClosePath => { mix_u64(&STATE.outline, 14); }
                }
            }
        }
        flatten::fill(
            self.level,
            path_vec,
            transform,
            &mut self.line_buf,
            &mut self.flatten_ctx,
            cull_bbox,
        );
        {
            use crate::probe_hooks::{STATE, mix_u64};
            use core::sync::atomic::Ordering;
            STATE.line_n.fetch_add(1, Ordering::Relaxed);
            mix_u64(&STATE.line, self.line_buf.len() as u64);
            for l in &self.line_buf {
                mix_u64(&STATE.line, l.p0.x.to_bits() as u64);
                mix_u64(&STATE.line, l.p0.y.to_bits() as u64);
                mix_u64(&STATE.line, l.p1.x.to_bits() as u64);
                mix_u64(&STATE.line, l.p1.y.to_bits() as u64);
            }
        }

        self.generate_with_clip(aliasing_threshold, strip_storage, fill_rule, clip_path);""",
        "strip_generator fill",
    )
    sg = replace_once(
        sg,
        """        let cull_bbox = clip_path
            .map(|clip_path| clip_path.bbox)
            .unwrap_or(RectU16::new(0, 0, self.width, self.height));
        flatten::stroke(
            self.level,
            path,
            stroke,
            transform,
            &mut self.line_buf,
            &mut self.flatten_ctx,
            &mut self.stroke_ctx,
            cull_bbox,
        );
        self.generate_with_clip(aliasing_threshold, strip_storage, Fill::NonZero, clip_path);""",
        """        let cull_bbox = clip_path
            .map(|clip_path| clip_path.bbox)
            .unwrap_or(RectU16::new(0, 0, self.width, self.height));
        let path_vec: Vec<PathEl> = path.into_iter().collect();
        {
            use crate::probe_hooks::{STATE, mix_u64};
            use core::sync::atomic::Ordering;
            STATE.outline_n.fetch_add(1, Ordering::Relaxed);
            mix_u64(&STATE.outline, 2);
            mix_u64(&STATE.outline, stroke.width.to_bits());
            for c in transform.as_coeffs() { mix_u64(&STATE.outline, c.to_bits()); }
            for el in &path_vec {
                match *el {
                    PathEl::MoveTo(pt) => { mix_u64(&STATE.outline, 10); mix_u64(&STATE.outline, pt.x.to_bits()); mix_u64(&STATE.outline, pt.y.to_bits()); }
                    PathEl::LineTo(pt) => { mix_u64(&STATE.outline, 11); mix_u64(&STATE.outline, pt.x.to_bits()); mix_u64(&STATE.outline, pt.y.to_bits()); }
                    PathEl::QuadTo(p1, p2) => { mix_u64(&STATE.outline, 12); mix_u64(&STATE.outline, p1.x.to_bits()); mix_u64(&STATE.outline, p1.y.to_bits()); mix_u64(&STATE.outline, p2.x.to_bits()); mix_u64(&STATE.outline, p2.y.to_bits()); }
                    PathEl::CurveTo(p1, p2, p3) => { mix_u64(&STATE.outline, 13); for pt in [p1, p2, p3] { mix_u64(&STATE.outline, pt.x.to_bits()); mix_u64(&STATE.outline, pt.y.to_bits()); } }
                    PathEl::ClosePath => { mix_u64(&STATE.outline, 14); }
                }
            }
        }
        flatten::stroke(
            self.level,
            path_vec,
            stroke,
            transform,
            &mut self.line_buf,
            &mut self.flatten_ctx,
            &mut self.stroke_ctx,
            cull_bbox,
        );
        {
            use crate::probe_hooks::{STATE, mix_u64};
            use core::sync::atomic::Ordering;
            STATE.line_n.fetch_add(1, Ordering::Relaxed);
            mix_u64(&STATE.line, self.line_buf.len() as u64);
            for l in &self.line_buf {
                mix_u64(&STATE.line, l.p0.x.to_bits() as u64);
                mix_u64(&STATE.line, l.p0.y.to_bits() as u64);
                mix_u64(&STATE.line, l.p1.x.to_bits() as u64);
                mix_u64(&STATE.line, l.p1.y.to_bits() as u64);
            }
        }
        self.generate_with_clip(aliasing_threshold, strip_storage, Fill::NonZero, clip_path);""",
        "strip_generator stroke",
    )
    sg = replace_once(
        sg,
        """        render_with_clip(
            level,
            &mut self.temp_storage,
            strip_storage,
            clip_path,
            |strips, alphas| {
                strip::render(
                    level,
                    tiles,
                    strips,
                    alphas,
                    fill_rule,
                    aliasing_threshold,
                    line_buf,
                );
            },
        );
    }""",
        """        let prev_alphas = strip_storage.alphas.len();
        let prev_strips = match strip_storage.generation_mode {
            GenerationMode::Replace => 0,
            GenerationMode::Append => strip_storage.strips.len(),
            GenerationMode::ReplaceAfter(n) => n,
        };
        render_with_clip(
            level,
            &mut self.temp_storage,
            strip_storage,
            clip_path,
            |strips, alphas| {
                strip::render(
                    level,
                    tiles,
                    strips,
                    alphas,
                    fill_rule,
                    aliasing_threshold,
                    line_buf,
                );
            },
        );
        {
            use crate::probe_hooks::{STATE, mix_bytes, mix_u64};
            let new_strips = &strip_storage.strips[prev_strips..];
            mix_u64(&STATE.strip_alpha, new_strips.len() as u64);
            for s in new_strips {
                mix_u64(&STATE.strip_alpha, ((s.x as u64) << 48) | ((s.y as u64) << 32) | (s.alpha_idx() as u64));
                mix_u64(&STATE.strip_alpha, s.fill_gap() as u64);
            }
            mix_bytes(&STATE.strip_alpha, &STATE.strip_alpha_n, &strip_storage.alphas[prev_alphas..]);
        }
    }""",
        "strip_generator generate_with_clip",
    )
    sg = replace_once(
        sg,
        """        let level = self.level;
        render_with_clip(
            level,
            &mut self.temp_storage,
            strip_storage,
            complex_clip,
            |strips, alphas| {
                rect::render(level, clamped, strips, alphas);
            },
        );

        shape""",
        """        let level = self.level;
        {
            use crate::probe_hooks::{STATE, mix_u64};
            use core::sync::atomic::Ordering;
            STATE.outline_n.fetch_add(1, Ordering::Relaxed);
            mix_u64(&STATE.outline, 3);
            for c in [rect.x0, rect.y0, rect.x1, rect.y1] { mix_u64(&STATE.outline, c.to_bits()); }
        }
        let prev_alphas = strip_storage.alphas.len();
        let prev_strips = match strip_storage.generation_mode {
            GenerationMode::Replace => 0,
            GenerationMode::Append => strip_storage.strips.len(),
            GenerationMode::ReplaceAfter(n) => n,
        };
        render_with_clip(
            level,
            &mut self.temp_storage,
            strip_storage,
            complex_clip,
            |strips, alphas| {
                rect::render(level, clamped, strips, alphas);
            },
        );
        {
            use crate::probe_hooks::{STATE, mix_bytes, mix_u64};
            let new_strips = &strip_storage.strips[prev_strips..];
            mix_u64(&STATE.strip_alpha, new_strips.len() as u64);
            for s in new_strips {
                mix_u64(&STATE.strip_alpha, ((s.x as u64) << 48) | ((s.y as u64) << 32) | (s.alpha_idx() as u64));
                mix_u64(&STATE.strip_alpha, s.fill_gap() as u64);
            }
            mix_bytes(&STATE.strip_alpha, &STATE.strip_alpha_n, &strip_storage.alphas[prev_alphas..]);
        }

        shape""",
        "strip_generator fast rect",
    )
    sg_path.write_text(sg, encoding="utf-8")

    # 3. Instrument vello_cpu/src/render.rs (PaintType::Image + push_mask_layer)
    # and expose Mask::data(&self) -> &[u8] in vello_common/src/mask.rs.
    mask_path = p / "patched/vello_common/src/mask.rs"
    mask_src = mask_path.read_text(encoding="utf-8")
    mask_src = replace_once(
        mask_src,
        "    pub fn height(&self) -> u16 {\n        self.0.height\n    }",
        "    pub fn height(&self) -> u16 {\n        self.0.height\n    }\n\n    /// Return the raw alpha bytes of the mask.\n    #[inline(always)]\n    pub fn data(&self) -> &[u8] {\n        &self.0.data\n    }",
        "mask.rs height/data",
    )
    mask_path.write_text(mask_src, encoding="utf-8")

    r_path = p / "patched/vello_cpu/src/render.rs"
    r_src = r_path.read_text(encoding="utf-8")
    r_src = replace_once(
        r_src,
        "            PaintType::Image(i) => {\n                let transform = self",
        """            PaintType::Image(i) => {
                if let vello_common::paint::ImageSource::Pixmap(ref pm) = i.image {
                    use vello_common::probe_hooks::{STATE, mix_bytes, mix_u64};
                    mix_u64(&STATE.image_input, ((pm.width() as u64) << 16) | (pm.height() as u64));
                    mix_bytes(&STATE.image_input, &STATE.image_input_n, pm.data_as_u8_slice());
                }
                let transform = self""",
        "render.rs PaintType::Image",
    )
    r_src = replace_once(
        r_src,
        "    pub fn push_mask_layer(&mut self, mask: Mask) {",
        """    pub fn push_mask_layer(&mut self, mask: Mask) {
        {
            use vello_common::probe_hooks::{STATE, mix_bytes, mix_u64};
            mix_u64(&STATE.image_input, 0xA5A5_0001u64 ^ (((mask.width() as u64) << 16) | (mask.height() as u64)));
            mix_bytes(&STATE.image_input, &STATE.image_input_n, mask.data());
        }""",
        "render.rs push_mask_layer",
    )
    r_path.write_text(r_src, encoding="utf-8")

    # 4. Instrument vello_cpu/src/fine/common/image.rs::sample
    ci_path = p / "patched/vello_cpu/src/fine/common/image.rs"
    ci_src = ci_path.read_text(encoding="utf-8")
    ci_src = replace_once(
        ci_src,
        """    u32x4::from_slice(
        simd,
        &[
            data.pixmap.sample_idx(idx[0]).to_u32(),
            data.pixmap.sample_idx(idx[1]).to_u32(),
            data.pixmap.sample_idx(idx[2]).to_u32(),
            data.pixmap.sample_idx(idx[3]).to_u32(),
        ],
    )
    .to_bytes()""",
        """    let arr = [
        data.pixmap.sample_idx(idx[0]).to_u32(),
        data.pixmap.sample_idx(idx[1]).to_u32(),
        data.pixmap.sample_idx(idx[2]).to_u32(),
        data.pixmap.sample_idx(idx[3]).to_u32(),
    ];
    {
        use vello_common::probe_hooks::{STATE, mix_u64};
        use core::sync::atomic::Ordering;
        STATE.image_sample_n.fetch_add(1, Ordering::Relaxed);
        mix_u64(&STATE.image_sample, ((idx[0] as u64) << 32) | (idx[1] as u64));
        mix_u64(&STATE.image_sample, ((idx[2] as u64) << 32) | (idx[3] as u64));
        mix_u64(&STATE.image_sample, ((arr[0] as u64) << 32) | (arr[1] as u64));
        mix_u64(&STATE.image_sample, ((arr[2] as u64) << 32) | (arr[3] as u64));
    }
    u32x4::from_slice(simd, &arr).to_bytes()""",
        "fine/common/image.rs sample",
    )
    ci_path.write_text(ci_src, encoding="utf-8")

    # 5. Patch Cargo.toml manifests cleanly under [dependencies] + [patch.crates-io]
    patch_sec = f"""
[patch.crates-io]
vello_common = {{ path = "{p}/patched/vello_common" }}
vello_cpu = {{ path = "{p}/patched/vello_cpu" }}
"""
    for ct in (p / "rust-oracle/Cargo.toml", p / "rust-oracle/monoid-pdf-wasm/Cargo.toml"):
        txt = replace_once(ct.read_text(encoding="utf-8"), "[dependencies]\n", '[dependencies]\nvello_common = "0.3.0"\n', ct.name)
        ct.write_text(txt + patch_sec, encoding="utf-8")

    # 6. Export probe symbols in monoid-pdf-wasm/src/lib.rs and allow --offline build
    wlib = p / "rust-oracle/monoid-pdf-wasm/src/lib.rs"
    wsrc = wlib.read_text(encoding="utf-8").replace("#![deny(unsafe_code)]", "// #![deny(unsafe_code)]")
    wsrc = replace_once(
        wsrc,
        "let (logical_w, logical_h) = page.render_dimensions();",
        "vello_common::probe_hooks::reset();\n    let (logical_w, logical_h) = page.render_dimensions();",
        "monoid-pdf-wasm lib.rs reset",
    )
    wlib.write_text(
        wsrc
        + """
#[unsafe(no_mangle)]
pub extern "C" fn probe_reset() {
    vello_common::probe_hooks::reset();
}
#[unsafe(no_mangle)]
pub extern "C" fn probe_slot_lo(idx: u32) -> u32 {
    vello_common::probe_hooks::snapshot()[idx as usize] as u32
}
#[unsafe(no_mangle)]
pub extern "C" fn probe_slot_hi(idx: u32) -> u32 {
    (vello_common::probe_hooks::snapshot()[idx as usize] >> 32) as u32
}
""",
        encoding="utf-8",
    )

    bsh = p / "rust-oracle/monoid-pdf-wasm/build.sh"
    bsh.write_text(bsh.read_text(encoding="utf-8").replace('locked="--locked"', 'locked="--offline"'), encoding="utf-8")

    # 7. Hook FOLIO_PROBE_DIR RGBA + probe snapshot dump in rust-oracle/src/main.rs
    mpath = p / "rust-oracle/src/main.rs"
    msrc = replace_once(
        mpath.read_text(encoding="utf-8"),
        "let rgba = hex(&sha256(&frame[17..]));",
        """let rgba = hex(&sha256(&frame[17..]));
                    if let Ok(pdir) = std::env::var("FOLIO_PROBE_DIR") {
                        let s = vello_common::probe_hooks::snapshot();
                        let out_rgba = format!("{pdir}/nat_{w}x{h}_{page}.rgba");
                        std::fs::write(&out_rgba, &frame[17..]).unwrap();
                        eprintln!(
                            "probe\\t{page}\\t{w}\\t{h}\\t{rgba}\\t{:016x}:{}\\t{:016x}:{}\\t{:016x}:{}\\t{:016x}:{}\\t{:016x}:{}",
                            s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7], s[8], s[9]
                        );
                    }""",
        "main.rs probe hook",
    )
    mpath.write_text(msrc, encoding="utf-8")


def main():
    here = pathlib.Path(__file__).resolve().parent
    bench_dir = here.parent
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rust-oracle", default=str(bench_dir / "rust-oracle"))
    parser.add_argument("--workdir", default=os.path.expanduser("~/.cache/folio-stage-probe"))
    parser.add_argument("--cargo-home", default=os.environ.get("CARGO_HOME") or os.path.expanduser("~/.cargo"))
    args = parser.parse_args()
    setup(args.rust_oracle, args.workdir, args.cargo_home)
    print(f"Prepared stage probe workspace at {args.workdir}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
