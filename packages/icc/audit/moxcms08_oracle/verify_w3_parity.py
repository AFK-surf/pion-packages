#!/usr/bin/env python3
"""Reproducible byte-exact parity and mutation harness for Folio W3-ICC-InPlace (`packages/icc`).

Compares `moxcms 0.8.1` (wasm32 +simd128 via `moxcms08_oracle`) against Folio Native and Folio Wasm32
(`packages/icc/audit` `moxcmp` / `batch-moxcmp`):
  1. Fixed pinned base corpus (37 synthetic/adversarial profiles from `audit/diff/gen.py` + 18 W3 seeds
     covering AppleRGB-like, duplicate/v3.4/high-gain/para-g-min/UTF-8 text desc and CICP overrides),
     plus optional real PDF ICCs via `--extra-icc-dir DIR` or `--from-folio-corpus [CACHE_DIR]`.
  2. Full 17^3 RGB grid + edge pixels (4,916 px = 14,748 bytes) across `convert` (mode 0),
     `inplace` (mode 1), and `hayro` fallback (mode 4: in-place first, convert fallback).
  3. 1,000,000 random RGB triplets across 8 pinned RGB matrix-shaper seeds (+ any extra RGB matrix-shaper
     profiles passed via `--extra-icc-dir` or `--from-folio-corpus`).
  4. 1,200+ deterministic mutated ICC profiles across `inplace`, `convert`, and `hayro`:
     - Any oracle `trap:` or unknown status, subprocess non-zero exit, parse mismatch, or unexpected
       transform/byte mismatch fails immediately with non-zero exit code.
     - Known non-standard PCS quirks in `moxcms 0.8.1` `convert`/`hayro` are pinned strictly by
       exact full SHA-256 + profile PCS + expected verdict (never generic `Lab` allowlisting).

Extracting & running real PDF ICCs:
  - 2 core PDF ICCs (`pdfjs_freeculture` `b56c21ee` + `issue_missing_jpeg_image` `eddaf344`):
      # 1) Fetch & extract pdfjs_freeculture (`753441c6...`):
      python3 packages/folio/bench/corpus/fetch.py
      # 2) Fetch issue_missing_jpeg_image from pinned upstream hayro commit & extract all /ICCBased streams:
      curl -fsSL https://raw.githubusercontent.com/LaurenzV/hayro/3f3825c3e50bb41ed6ec6c3f4b6007978bd13def/tests/pdfs/custom/issue_missing_jpeg_image.pdf -o /tmp/issue_missing_jpeg_image.pdf
      python3 packages/icc/audit/moxcms08_oracle/verify_w3_parity.py --from-folio-corpus --extra-pdf /tmp/issue_missing_jpeg_image.pdf --require-real-pdf-iccs
  - 4-profile extended real ICC set (adds `color_space_icc_same_dict` `624fa921` + `ProPhoto-v2-micro.icc` `00b0ac58`):
      curl -fsSL https://raw.githubusercontent.com/LaurenzV/hayro/3f3825c3e50bb41ed6ec6c3f4b6007978bd13def/tests/pdfs/custom/color_space_icc_same_dict.pdf -o /tmp/color_space_icc_same_dict.pdf
      curl -fsSL https://raw.githubusercontent.com/LaurenzV/hayro/3f3825c3e50bb41ed6ec6c3f4b6007978bd13def/hayro-jpeg2000/assets/ProPhoto-v2-micro.icc -o /tmp/ProPhoto-v2-micro.icc
      python3 packages/icc/audit/moxcms08_oracle/verify_w3_parity.py --from-folio-corpus --extra-pdf /tmp/issue_missing_jpeg_image.pdf --extra-pdf /tmp/color_space_icc_same_dict.pdf --extra-icc-file /tmp/ProPhoto-v2-micro.icc --require-extended-iccs
  - Or from any pre-extracted ICC directory:
      python3 packages/icc/audit/moxcms08_oracle/verify_w3_parity.py --extra-icc-dir /path/to/iccs [--require-real-pdf-iccs | --require-extended-iccs]

Environment variables:
  - `PION_WASM_RT`: override path to `pion_wasm_rt.mjs` (default: `~/.pion/share/pion/pion_wasm_rt.mjs`).
"""
import argparse
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
AUDIT_DIR = os.path.dirname(SCRIPT_DIR)
PKG_DIR = os.path.dirname(AUDIT_DIR)

sys.path.insert(0, os.path.join(AUDIT_DIR, "diff"))
import gen  # noqa: E402

VALID_ORACLE_ERRORS = {
    "err:parse": "parse",
    "err:layout": "layout",
    "err:transform": "transform",
    "err:run": "run",
}

# Pinned 55-member deterministic base manifest (name -> sha256).
PINNED_BASE_MANIFEST = {
    "adobe_v2_gamma.icc": "450d3b663f3959bcdce09369ed016f5032cfc0757858b99f2a2f6f8c9b8a6b4a",
    "ap0_linear_negative_xyz.icc": "32004de21f2fe7eae84a9e986c218e702d88fc37b1a5d43e4904ff363ede7e01",
    "gray_curv256.icc": "c34de59535e8dd2fa217d11bf74e32e4b2ad18c62fb01a529c18ebcf17d84771",
    "gray_gamma22.icc": "ef6e59a5a38ceddf183026bb105105c7c7e5f799e33b979e4efa5c5fe8905851",
    "gray_identity.icc": "6a269937d187d6266c3dd31f058e21a33542f02ded35fe54f0a8fbb302bcf882",
    "gray_para0_g18.icc": "2a08864175b9ee4a44853d3c6e3888cfca1c02cb6258515a5bb31638a431b1da",
    "gray_para4_flare.icc": "17dc86ec728a33992121c764f94f1b09b692c44a5ca3c869c0dccd340ca63197",
    "gray_srgb_para3.icc": "e0ae3736438e15cb6a23b06700bcf2208c8772407156f08924f895b07da23809",
    "p3_curv256_monotone.icc": "6b0c4bbd9fc0ee90e3164c7b1896d43eb4a3472983da0afe94bb5c88de69401e",
    "p3_curv2_half.icc": "c117765d41b1b20ba1f7629292890a61a4a111567b8ce228c38f4be31b4b488a",
    "p3_curv2_inverted.icc": "c79f91660c60dfeb62f3fbbe6b4f3f6386f6011d5571b0ca55f6f8e2b1b45704",
    "p3_curv2_linear.icc": "b0c5053a7df4561ce5e6e85f532ca2c4b792d999674929555ffa1d6bbfe9be8a",
    "p3_gamma05.icc": "58a07a8a8ea410ecf8d95dfcb4a39c6e65a34447d012619e33e01e9ca3cdd697",
    "p3_gamma1.icc": "7247f2d9cf5015ca045500290564d9ce2eeca80931acd5449742066d74108099",
    "p3_gamma3.icc": "2dbee29190a5d334e611e27bb905b57d359f1e8b32d626d0412d8a46bddc4367",
    "p3_mixed_trcs.icc": "e2fa30bd158ea26e6e12fc31ccfa9ecea3586cb39fe69f2cf5bc7be2b879cc25",
    "p3_para0_g045.icc": "56d36bf0f6335acae9379b4c6bde62397b9aa59177fd13f258419d8fd5ab6180",
    "p3_para0_g22.icc": "21f7d73be38649a024016005f3721d7077275e4b221b3eda37395a56b0ab1edc",
    "p3_para1_crush.icc": "4be61a9bea392c4ce0b477030e156ada61164ed7c2dc2a664f263ea3671848c7",
    "p3_para2_negb.icc": "9d52556e66a52b8c9164087ff1de9e3ca9f1fbbd51eca684e9d2e561d2059f14",
    "p3_para2_offset.icc": "067e24ba2e1db74088ff689f4df2e30d35b7046e55e535cab7698de5236035a0",
    "p3_para3_d0.icc": "cfb5f93400ebef6a2eb3a1dd2fe3e364897be7808f6e324c4359aea7c0e95388",
    "p3_para3_d1.icc": "3b1ed11814f50738b53dc510c5f67ad91f12fc5371b4f874bd066f1db4a9ffc3",
    "p3_para4_discontinuous.icc": "f629c45a1581e0f73bff1580af003b2cba67374bfbb58507f17c9537a7be0187",
    "p3_para4_flare.icc": "1fe9cde6f21d48dc9296e0e8165159fb3cd0894684c7d575790dea854ed9dda9",
    "p3_v4_para3.icc": "9f8231703bc28b9587e9d3f15cd207a2932710c5743e0d582ddd62719f1e8af1",
    "prophoto_gamma18.icc": "af9d495ab286ff88cc38e1d5016bcee69a3cf9a5c3476f32f3fcfa9c643207cb",
    "rec2020_para3_709.icc": "01b18ed219b0f31d7f549abba85d2d8144bfb76996e0c0e44a7060ecd2ee4361",
    "rec709_linear_curv0.icc": "79a9a151b86407dca05e37d8fc9be568fb9fa82149362f3fe27827c57ef804c8",
    "seed_cicp_bt470bg.icc": "37725f0116c2f01ce7b4d09bdb33f82ad766eaf12e8e3708219393397d63d944",
    "seed_cicp_bt709.icc": "eb95b219a98c28acdb522f76765e5dd968872b2585497806655d00a92070d5b0",
    "seed_cicp_control.icc": "2dd3a06a191586e3004661b5a55942560cc224209a0d85d1808ff6ca196f69a6",
    "seed_cicp_hetero_override.icc": "644d0886ccfcfed4e9b8269001043b7727f6a4b11b5064effdef82b037494845",
    "seed_cicp_hlg.icc": "fd594429b67a3ba97cf296bec66ae9c74de666876c9d5e0f68409ff809fb2b2d",
    "seed_cicp_linear.icc": "bc0384682dd7775f1702d00e859a4a084b13e97ef01c7d7920e891b2a11a2a91",
    "seed_cicp_pq.icc": "8ac85bb726cb6d14408058fe2e241e88d24f58c2b2985d61a8ee44b8470e17e6",
    "seed_cicp_smpte240.icc": "fac19ac8edb5e4d6ff8c321d853541ca0b7bdb1eaea9d364459bb6bb5c968b92",
    "seed_cicp_srgb.icc": "83699cf79a738f41b5e6e68f86dee28bff2fea869d0338b7606f2fc6ca938608",
    "seed_dup_rtrc.icc": "c52efb2239ef6eef66bd5e00837c8104dc9fda05552ec38171b316705d56d31e",
    "seed_freeculture_equiv.icc": "6a2a3d94a460661e996e62778af93d1def8345f7f5d0621009454cf0aa08f72c",
    "seed_hetero_rg_eq_b.icc": "e58f347bf80d1247ec9a0e553a52efa2093b6276d1e16af138b64264de1a7a4f",
    "seed_high_gain.icc": "64ef63007f377ec0ee53df77c17bfd3e3d3a0a9929d8951d22e4b03cc069a91d",
    "seed_missing_jpeg_equiv.icc": "186ca2153ac65703b9745e99b91e16fdd038531e7bc3d2f8c28415e865a6f89d",
    "seed_para_g_min.icc": "21b5b310be392c312dd0b1b5ca26b53850a5ae5a7fb8db51a75cc1a59b053986",
    "seed_same_dict_equiv.icc": "3478226d08b31218f32b47d5c70667edc38e22ea02e303be6e1cf71bfac51914",
    "seed_text_desc_utf8.icc": "9ca42a4f7839a738ca5335adc199d51adf3b110162962e4ab665ad6b0c253fae",
    "seed_v3_4_intent77.icc": "51dda560ceb6b451c192b081266345465edcf77f1017f63cb71a14e732580899",
    "singular_matrix.icc": "5b512750da02762dc03c71e912eb7b114973257d859a3ca5ee81e61ac0a7d056",
    "srgb_offdiag_0010.icc": "b19ea3bb19dcf346662fed1a1efbd96d6ea5c43e38408868889ba1e4b5df769b",
    "srgb_offdiag_0019.icc": "c129f10b759ced9c243c32589427eadb35155d908ecea783507608dc358fe730",
    "srgb_prims_gamma22.icc": "c6fbfdddbacc5ae2ee360e90b5a9d8ba2d798210fded34092ead3013f35bc2fd",
    "srgb_v2_curv1024.icc": "6c726bd2e8b7e6eb15c3223520fa156f91050883557d47e0584b727052183fa9",
    "srgb_v2_curv4096.icc": "6154f819d780e69d53f3827854b1d5152d7445ddec0db45f5a1c454e9bf6003b",
    "srgb_v4_para3.icc": "695f4cd284d44e3365938cf31ccf9fd83d310f1c96866df44a2eccdc4c3c53f7",
    "zero_matrix.icc": "9a9ce8316fa9ba6180151b6d6e913a46b6c3444ac7117bdf4eba2dd4c9d6ae9a",
}

# Pinned 8-member 1M-pixel RGB matrix-shaper base list.
PINNED_1M_RGB_SEEDS = [
    "seed_freeculture_equiv.icc",
    "seed_missing_jpeg_equiv.icc",
    "seed_same_dict_equiv.icc",
    "seed_hetero_rg_eq_b.icc",
    "seed_cicp_control.icc",
    "seed_cicp_linear.icc",
    "seed_cicp_srgb.icc",
    "seed_cicp_bt709.icc",
]

# Pinned 2 core real PDF ICC SHA-256 references (`--require-real-pdf-iccs`).
CORE_PDF_ICC_REFS = {
    "pdfjs_freeculture_obj1478": "b56c21ee323695d940cba8f753411dc5d0499a6d88cef6b215014fb72a23e20b",
    "issue_missing_jpeg_image_obj4": "eddaf344b5edea13269e0d20055f335610e5e0b6e33e6e536f2701bc18c5f7d5",
}

# Extended 2 real ICC references (`--require-extended-iccs` validates all 4 = CORE + EXTENDED).
EXTENDED_ICC_REFS = {
    "color_space_icc_same_dict": "624fa92179585ab58c528ba0d166cbd76689589efe7335be71e2dbd060a6f007",
    "ProPhoto-v2-micro.icc": "00b0ac58f99189b071bfca63b5434fd9f48ad08c92b17e6ce525e54b9d1a8319",
}

# Pinned synthetic mutant non-standard PCS quirks in `moxcms 0.8.1` (`convert` / `hayro` only):
# moxcms's trailing fallback calls `make_lut_transform` even when header PCS != XYZ/Lab or
# when an XYZ/Lab matrix-shaper without A2B has PCS='Lab ', whereas Folio strictly rejects
# unsupported non-XYZ matrix-shapers in `convert` with `TERR UnsupportedProfile`.
# Every allowed case MUST match exact SHA-256, PCS 4CC, oracle='ok', and Folio='TERR UnsupportedProfile'.
PINNED_MUTANT_PCS_ALLOWLIST = {
    "1148d4483fed7778ea448852af692a1c6025166593128d5e6a704426c9c8af40": {"folio": "TERR UnsupportedProfile", "pcs": "GRAY"},
    "18ee393fd228e648c2a1eb3c2c9d12871af29bc7700c891b9a4d501057b5b5a7": {"folio": "TERR UnsupportedProfile", "pcs": "Lab "},
    "2b06dcc597b6a9afba411fb50c3359cca319d9a318eb6ca66e19ff6fe792f7d0": {"folio": "TERR UnsupportedProfile", "pcs": "Yxy "},
    "38e666df1eec8a857fc26ae7bf5f9de41289d2610da9cd9951bfcad4e722fba6": {"folio": "TERR UnsupportedProfile", "pcs": "RGB "},
    "47646b9f035033446256a269f7e265b54805af0c967bc234708399deb682fcf4": {"folio": "TERR UnsupportedProfile", "pcs": "GRAY"},
    "5bc2a6eff8adb658a89fc3c6ac10a53520788b050b914e8d42bd5f11a42bba32": {"folio": "TERR UnsupportedProfile", "pcs": "RGB "},
    "68c570267ef62746ab8a5fae021baa26840ad226c23ed919155dcab85c7f7cc0": {"folio": "TERR UnsupportedProfile", "pcs": "RGB "},
    "755a10aa8b30ee56a944a1760d87200ad7be0d0a9b036e879038a390e4c36636": {"folio": "TERR UnsupportedProfile", "pcs": "Lab "},
    "817a8784a1339447dfbc23e1d317ce594caf84cd6b33964b84a600ae9787cdcb": {"folio": "TERR UnsupportedProfile", "pcs": "Yxy "},
    "89edb8099100a4e16170e409b07c55b2b9a4bcf3387c44ce9007a3ce291b741b": {"folio": "TERR UnsupportedProfile", "pcs": "GRAY"},
    "9d94bace1d7d7f3dd4c259de08f97069ceefbc171d93258b0d45bcd33613b1fa": {"folio": "TERR UnsupportedProfile", "pcs": "RGB "},
    "a0e2c16e7a2f3be7cb987da9404d9e05a6f17334f9bcfb2956e526d151c406c5": {"folio": "TERR UnsupportedProfile", "pcs": "RGB "},
    "b2f7fb418c1bcebe923f212d03db9c349e05d8586557e0dc96c7d5e4e0bcb6a8": {"folio": "TERR UnsupportedProfile", "pcs": "Yxy "},
    "b94fd5214d66e5178eedfdc664f84405288c3774a0b4454fff3a4b5e28b0e511": {"folio": "TERR UnsupportedProfile", "pcs": "GRAY"},
    "bdbef028873aa6883123351d8a016fe3129f86764f12dab3dbd27378951242c7": {"folio": "TERR UnsupportedProfile", "pcs": "RGB "},
    "c7908832321f5467c2a78c25da3e8ebf08e7a739bd02ebe7e520d07ce5132ce7": {"folio": "TERR UnsupportedProfile", "pcs": "Lab "},
    "e008e3801251883cc21c464b5083ac17b940e9e5e5ff6005a83aaabd74f01e90": {"folio": "TERR UnsupportedProfile", "pcs": "RGB "},
    "e69d598bc86e67bc7d2b5bb8e88c47a8236047360d7f8397a7c987a40a84a722": {"folio": "TERR UnsupportedProfile", "pcs": "Yxy "},
    "e8d00a1f27c79b7f627ccee7aaf5f3c973ce0b40847fe73ec4a95925edd60989": {"folio": "TERR UnsupportedProfile", "pcs": "RGB "},
    "f657265d2d4b2066ca6d30acade646476f19cda3503b320cc5f20dd143427aac": {"folio": "TERR UnsupportedProfile", "pcs": "Lab "},
    "f961435e7fa787c765a30cc871103f09b0bd9dc61cc5872b308bb80107da721c": {"folio": "TERR UnsupportedProfile", "pcs": "RGB "},
    "fcb913fadcade9092107c7f6433d4f528c35e3484403cd79d800cac13409295a": {"folio": "TERR UnsupportedProfile", "pcs": "Lab "},
}


def sha256_bytes(data):
    return hashlib.sha256(data).hexdigest()


def resolve_wasm_rt(require_exists=True):
    env_rt = os.environ.get("PION_WASM_RT", "").strip()
    wasm_rt = os.path.expanduser(env_rt) if env_rt else os.path.expanduser("~/.pion/share/pion/pion_wasm_rt.mjs")
    if (env_rt or require_exists) and not os.path.isfile(wasm_rt):
        raise FileNotFoundError(
            f"Pion Wasm runtime not found at {wasm_rt!r}; set PION_WASM_RT to a valid pion_wasm_rt.mjs"
        )
    return wasm_rt


def build_binaries(out_dir):
    bin_dir = os.path.join(out_dir, "bin")
    os.makedirs(bin_dir, exist_ok=True)
    target_dir = os.path.join(out_dir, "rust-target")
    env = dict(os.environ)
    env["CARGO_TARGET_DIR"] = target_dir
    env["RUSTFLAGS"] = "-C target-feature=+simd128"
    cmd_cargo = [
        "cargo", "build", "--release", "--target", "wasm32-unknown-unknown",
        "--manifest-path", os.path.join(SCRIPT_DIR, "Cargo.toml"),
    ]
    if subprocess.run(cmd_cargo + ["--offline"], env=env, capture_output=True).returncode != 0:
        subprocess.check_call(cmd_cargo, env=env)
    oracle_wasm = os.path.join(target_dir, "wasm32-unknown-unknown", "release", "moxcms08_oracle.wasm")
    native_bin = os.path.join(bin_dir, "icc_audit_rel")
    wasm_bin = os.path.join(bin_dir, "icc_audit_rel.wasm")
    subprocess.check_call(["pionc", "build", "--release", "-o", native_bin, AUDIT_DIR])
    subprocess.check_call(["pionc", "build", "--release", "--target", "wasm32", "-o", wasm_bin, AUDIT_DIR])
    return oracle_wasm, native_bin, wasm_bin


def extract_iccs_from_pdf(pdf_bytes):
    """Best-effort pure-Python FlateDecode ICCBased stream extractor for real PDF verification."""
    extracted = []
    for m in re.finditer(rb"<<(.*?)>>\s*stream\r?\n", pdf_bytes, re.S):
        dict_raw = m.group(1)
        if b"/FlateDecode" not in dict_raw and b"/N" not in dict_raw:
            continue
        start = m.end()
        end = pdf_bytes.find(b"endstream", start)
        if end < 0:
            continue
        raw = pdf_bytes[start:end].rstrip(b"\r\n")
        if b"/FlateDecode" in dict_raw:
            try:
                raw = zlib.decompress(raw)
            except Exception:
                continue
        if len(raw) >= 128 and raw[36:40] == b"acsp":
            extracted.append(raw)
    return extracted


def load_iccs_from_folio_corpus(cache_dir, out_dir):
    manifest_path = os.path.join(PKG_DIR, "..", "folio", "bench", "corpus", "manifest.json")
    if not os.path.isfile(manifest_path):
        raise FileNotFoundError(f"folio corpus manifest not found at {manifest_path}")
    sha_dir = os.path.join(os.path.expanduser(cache_dir), "sha256")
    if not os.path.isdir(sha_dir):
        raise FileNotFoundError(
            f"folio corpus cache not found at {sha_dir}; run `python3 packages/folio/bench/corpus/fetch.py` first"
        )
    data = json.load(open(manifest_path, "r"))
    entries = data if isinstance(data, list) else data.get("documents", data.get("entries", []))
    out_iccs = []
    fc_sha = None
    for e in entries:
        if isinstance(e, dict) and e.get("id") == "pdfjs_freeculture":
            fc_sha = e.get("sha256")
        if isinstance(e, dict) and any(k in e.get("id", "") for k in ("freeculture", "icc")):
            s = e.get("sha256")
            fp = os.path.join(sha_dir, s)
            if not os.path.isfile(fp):
                raise FileNotFoundError(f"missing cached PDF {e.get('id')} at {fp}")
            for idx, icc in enumerate(extract_iccs_from_pdf(open(fp, "rb").read())):
                dst = os.path.join(out_dir, f"{e.get('id')}_{idx}_{sha256_bytes(icc)[:8]}.icc")
                open(dst, "wb").write(icc)
                out_iccs.append(dst)
    if not out_iccs:
        raise RuntimeError(f"no ICC streams extracted from folio corpus at {sha_dir}")
    found_shas = {sha256_bytes(open(p, "rb").read()) for p in out_iccs}
    want_fc = CORE_PDF_ICC_REFS["pdfjs_freeculture_obj1478"]
    if want_fc not in found_shas:
        raise RuntimeError(f"missing pinned pdfjs_freeculture ICC sha256={want_fc} in extracted folio corpus")
    return out_iccs


def build_seeds_and_mutants(
    out_dir,
    mutant_count,
    extra_dirs,
    print_manifests=False,
    from_folio_corpus=None,
    require_real_pdf_iccs=False,
    require_extended_iccs=False,
    extra_pdfs=None,
    extra_icc_files=None,
):
    corpus_dir = os.path.join(out_dir, "corpus")
    subprocess.check_call(
        ["python3", os.path.join(AUDIT_DIR, "diff", "gen.py"), corpus_dir, str(max(mutant_count // 3, 200))],
        stdout=subprocess.DEVNULL,
    )

    w3_dir = os.path.join(out_dir, "w3_seeds")
    os.makedirs(w3_dir, exist_ok=True)

    def xyz_raw_i32(x, y, z):
        return b"XYZ \0\0\0\0" + struct.pack(">3i", x, y, z)

    def cicp_tag(cp, tc, mc, fr):
        return b"cicp\0\0\0\0" + struct.pack(">4B", cp, tc, mc, fr)

    astra_r = xyz_raw_i32(28574, 14549, 1222)
    astra_g = xyz_raw_i32(25231, 46989, 6357)
    astra_b = xyz_raw_i32(9372, 3998, 46729)
    g22_u16 = b"curv\0\0\0\0" + struct.pack(">IH", 1, 0x0233) + b"\0\0"
    srgb_curv = gen.curv([int(round((i / 255.0) ** 2.2 * 65535.0)) for i in range(256)])
    fc_tags = [
        (b"rXYZ", xyz_raw_i32(28593, 16436, 1678)),
        (b"gXYZ", xyz_raw_i32(24452, 40853, 6287)),
        (b"bXYZ", xyz_raw_i32(10146, 8274, 46087)),
        (b"wtpt", xyz_raw_i32(62290, 65536, 71375)),
        (b"rTRC", gen.curv_gamma(1.80078125)),
        (b"gTRC", gen.curv_gamma(1.80078125)),
        (b"bTRC", gen.curv_gamma(1.80078125)),
        (b"desc", gen.desc_v2(b"AppleRGB_FreeCulture")),
    ]
    base_cicp_tags = [
        (b"rXYZ", astra_r),
        (b"gXYZ", astra_g),
        (b"bXYZ", astra_b),
        (b"rTRC", g22_u16),
        (b"gTRC", g22_u16),
        (b"bTRC", g22_u16),
    ]
    named_seeds = [
        ("seed_freeculture_equiv.icc", gen.profile(fc_tags, ver=(2, 0))),
        ("seed_missing_jpeg_equiv.icc", gen.profile([
            (b"rXYZ", astra_r), (b"gXYZ", astra_g), (b"bXYZ", astra_b),
            (b"wtpt", xyz_raw_i32(62290, 65536, 71375)),
            (b"rTRC", g22_u16), (b"gTRC", g22_u16), (b"bTRC", g22_u16),
            (b"desc", gen.desc_v2(b"MissingJpeg_Equiv")),
        ], ver=(2, 0x10))),
        ("seed_same_dict_equiv.icc", gen.profile([
            (b"rXYZ", astra_r), (b"gXYZ", astra_g), (b"bXYZ", astra_b),
            (b"rTRC", srgb_curv), (b"gTRC", srgb_curv), (b"bTRC", srgb_curv),
            (b"desc", gen.desc_v2(b"SameDict_Equiv")),
        ], ver=(2, 0))),
        ("seed_v3_4_intent77.icc", gen.profile(fc_tags, ver=(3, 0x40), intent=77)),
        ("seed_dup_rtrc.icc", gen.profile(fc_tags + [(b"rTRC", gen.curv([]))], ver=(2, 0x10))),
        ("seed_high_gain.icc", gen.profile([
            (b"rXYZ", gen.xyz_tag(4.0, 0.2, 0.0)),
            (b"gXYZ", gen.xyz_tag(0.3, 0.7, 0.1)),
            (b"bXYZ", gen.xyz_tag(0.1, 0.1, 0.7)),
            (b"rTRC", gen.curv_gamma(2.2)),
            (b"gTRC", gen.curv_gamma(2.2)),
            (b"bTRC", gen.curv_gamma(2.2)),
        ])),
        ("seed_hetero_rg_eq_b.icc", gen.profile([
            (b"rXYZ", gen.xyz_tag(0.436, 0.222, 0.014)),
            (b"gXYZ", gen.xyz_tag(0.385, 0.717, 0.097)),
            (b"bXYZ", gen.xyz_tag(0.143, 0.061, 0.714)),
            (b"rTRC", gen.curv_gamma(1.8)),
            (b"gTRC", gen.curv_gamma(1.8)),
            (b"bTRC", srgb_curv),
            (b"chad", gen.sf32([1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0])),
        ])),
        ("seed_para_g_min.icc", gen.profile([
            (b"rXYZ", xyz_raw_i32(28593, 16436, 1678)),
            (b"gXYZ", xyz_raw_i32(24452, 40853, 6287)),
            (b"bXYZ", xyz_raw_i32(10146, 8274, 46087)),
            (b"rTRC", b"para\0\0\0\0" + gen.u16(0) + gen.u16(0) + gen.u32(0x80000000)),
            (b"gTRC", b"para\0\0\0\0" + gen.u16(0) + gen.u16(0) + gen.u32(0x80000000)),
            (b"bTRC", b"para\0\0\0\0" + gen.u16(0) + gen.u16(0) + gen.u32(0x80000000)),
        ])),
        ("seed_cicp_control.icc", gen.profile(base_cicp_tags, ver=(4, 0x30))),
        ("seed_cicp_linear.icc", gen.profile(base_cicp_tags + [(b"cicp", cicp_tag(1, 8, 0, 1))], ver=(4, 0x30))),
        ("seed_cicp_srgb.icc", gen.profile(base_cicp_tags + [(b"cicp", cicp_tag(1, 13, 0, 1))], ver=(4, 0x30))),
        ("seed_cicp_bt709.icc", gen.profile(base_cicp_tags + [(b"cicp", cicp_tag(1, 1, 0, 1))], ver=(4, 0x30))),
        ("seed_cicp_pq.icc", gen.profile(base_cicp_tags + [(b"cicp", cicp_tag(9, 16, 9, 1))], ver=(4, 0x30))),
        ("seed_cicp_hlg.icc", gen.profile(base_cicp_tags + [(b"cicp", cicp_tag(9, 18, 9, 1))], ver=(4, 0x30))),
        ("seed_cicp_smpte240.icc", gen.profile(base_cicp_tags + [(b"cicp", cicp_tag(6, 7, 6, 1))], ver=(4, 0x30))),
        ("seed_cicp_bt470bg.icc", gen.profile(base_cicp_tags + [(b"cicp", cicp_tag(5, 5, 5, 1))], ver=(4, 0x30))),
        ("seed_cicp_hetero_override.icc", gen.profile([
            (b"rXYZ", astra_r), (b"gXYZ", astra_g), (b"bXYZ", astra_b),
            (b"rTRC", g22_u16), (b"gTRC", srgb_curv), (b"bTRC", gen.curv([])),
            (b"cicp", cicp_tag(1, 13, 0, 1)),
        ], ver=(4, 0x30))),
        ("seed_text_desc_utf8.icc", gen.profile(base_cicp_tags + [
            (b"desc", b"text\0\0\0\0" + "Display P3 · 色彩 🎨\0\0".encode("utf-8")),
        ], ver=(4, 0x30))),
    ]

    base_seeds = []
    for name, blob in named_seeds:
        fp = os.path.join(w3_dir, name)
        with open(fp, "wb") as f:
            f.write(blob)
        base_seeds.append(fp)

    with open(os.path.join(corpus_dir, "diff.lst"), "r") as f:
        all_diff = [line for line in f.read().splitlines() if line]
    base_profiles = base_seeds + all_diff

    def read_bytes(path):
        with open(path, "rb") as f:
            return f.read()

    # Verify pinned base manifest (member names + exact SHA-256)
    actual_manifest = {os.path.basename(p): sha256_bytes(read_bytes(p)) for p in base_profiles}
    if print_manifests:
        print("# PINNED_BASE_MANIFEST (" + str(len(actual_manifest)) + " entries):")
        print("PINNED_BASE_MANIFEST = " + json.dumps(actual_manifest, indent=4, sort_keys=True))
    elif PINNED_BASE_MANIFEST:
        missing = sorted(set(PINNED_BASE_MANIFEST.keys()) - set(actual_manifest.keys()))
        extra_u = sorted(set(actual_manifest.keys()) - set(PINNED_BASE_MANIFEST.keys()))
        bad_sha = [
            (k, PINNED_BASE_MANIFEST[k], actual_manifest[k])
            for k in sorted(PINNED_BASE_MANIFEST.keys() & actual_manifest.keys())
            if PINNED_BASE_MANIFEST[k] != actual_manifest[k]
        ]
        if missing or extra_u or bad_sha:
            raise AssertionError(
                f"Base manifest drift: missing={missing} unexpected={extra_u} sha_mismatch={bad_sha[:3]}"
            )

    extra_profiles = []
    for d in extra_dirs:
        if not os.path.isdir(d):
            raise FileNotFoundError(f"--extra-icc-dir does not exist or is not a directory: {d!r}")
        found = [os.path.join(d, fn) for fn in sorted(os.listdir(d)) if fn.endswith(".icc")]
        if not found:
            raise FileNotFoundError(f"--extra-icc-dir contains no .icc files: {d!r}")
        extra_profiles.extend(found)

    if from_folio_corpus is not None:
        folio_dir = os.path.join(out_dir, "folio_corpus_iccs")
        os.makedirs(folio_dir, exist_ok=True)
        extra_profiles.extend(load_iccs_from_folio_corpus(from_folio_corpus, folio_dir))

    if extra_pdfs:
        pdf_dir = os.path.join(out_dir, "extra_pdf_iccs")
        os.makedirs(pdf_dir, exist_ok=True)
        for p_idx, pdf_path in enumerate(extra_pdfs):
            if not os.path.isfile(pdf_path):
                raise FileNotFoundError(f"--extra-pdf does not exist: {pdf_path!r}")
            extracted = extract_iccs_from_pdf(read_bytes(pdf_path))
            if not extracted:
                raise RuntimeError(f"no ICC streams extracted from --extra-pdf {pdf_path!r}")
            stem = os.path.splitext(os.path.basename(pdf_path))[0]
            for s_idx, icc in enumerate(extracted):
                dst = os.path.join(pdf_dir, f"{stem}_{p_idx}_{s_idx}_{sha256_bytes(icc)[:8]}.icc")
                with open(dst, "wb") as f:
                    f.write(icc)
                extra_profiles.append(dst)

    if extra_icc_files:
        for icc_fp in extra_icc_files:
            if not os.path.isfile(icc_fp):
                raise FileNotFoundError(f"--extra-icc-file does not exist: {icc_fp!r}")
            extra_profiles.append(icc_fp)

    if require_real_pdf_iccs or require_extended_iccs:
        all_shas = {sha256_bytes(read_bytes(p)) for p in extra_profiles}
        required_refs = dict(CORE_PDF_ICC_REFS)
        if require_extended_iccs:
            required_refs.update(EXTENDED_ICC_REFS)
        for label, want_sha in required_refs.items():
            if want_sha not in all_shas:
                raise AssertionError(
                    f"Missing required real PDF/asset ICC {label!r} (sha256={want_sha}); "
                    "pass `--extra-icc-dir`, `--extra-pdf`, `--extra-icc-file`, or `--from-folio-corpus`"
                )

    all_well_formed = base_profiles + extra_profiles

    # Deterministic 1,200+ mutants derived strictly from base_profiles (so SHAs are reproducible!)
    mut_dir = os.path.join(out_dir, "mutants")
    os.makedirs(mut_dir, exist_ok=True)
    mut_seed_blobs = [read_bytes(s) for s in base_profiles if len(read_bytes(s)) >= 132]
    rng = 0x5DEECE66D1234567
    mutants = []
    target_n = max(mutant_count, 1200)
    for i in range(target_n):
        rng = (rng * 6364136223846793005 + 1442695040888963407) & ((1 << 64) - 1)
        base = bytearray(mut_seed_blobs[rng % len(mut_seed_blobs)])
        kind = (rng >> 8) % 10
        rng = (rng * 6364136223846793005 + 1442695040888963407) & ((1 << 64) - 1)
        if kind == 0:
            for _ in range(1 + (rng % 3)):
                rng = (rng * 6364136223846793005 + 1) & ((1 << 64) - 1)
                pos = rng % len(base)
                base[pos] ^= 1 << ((rng >> 16) % 8)
        elif kind == 1:
            base[8] = [0, 2, 3, 4, 5][rng % 5]
        elif kind == 2:
            base[0:4] = struct.pack(">I", [0, 42, len(base) + 100, len(base) - 1, 0xFFFFFFFF][rng % 5])
        elif kind == 3:
            base[64:68] = struct.pack(">I", [0, 1, 2, 3, 4, 99, 0xFFFFFFFF][rng % 7])
        elif kind == 4 and len(base) > 144:
            tc = struct.unpack(">I", base[128:132])[0]
            if tc > 0 and 132 + tc * 12 <= len(base):
                ti = rng % tc
                off = 132 + ti * 12
                sub = (rng >> 12) % 4
                if sub == 0:
                    base[off + 8:off + 12] = struct.pack(">I", [0, 4, 11, 12, 19, 1000000][rng % 6])
                elif sub == 1:
                    base[off + 4:off + 8] = struct.pack(">I", max(0, len(base) - 8))
                elif sub == 2:
                    base[off:off + 4] = [b"XXXX", b"lumi", b"tech", b"cicp", b"view", b"meas", b"rXYZ"][rng % 7]
                else:
                    base[off + rng % 12] ^= (rng >> 20) & 0xFF
        elif kind == 5:
            field = [12, 16, 20][rng % 3]
            base[field:field + 4] = [b"mntr", b"scnr", b"BAD!", b"RGB ", b"XYZ ", b"Lab ", b"GRAY", b"Yxy "][rng % 8]
        elif kind == 6:
            if (rng & 1) == 0:
                base.extend(b"\x00\x01\x02\x03")
            elif len(base) > 140:
                base = base[:len(base) - (1 + (rng % min(32, len(base) - 132)))]
        elif kind == 7:
            if len(base) > 200:
                p = 140 + (rng % (len(base) - 144))
                base[p:p + 4] = struct.pack(">I", [0, 1, 40001, 0x80000000, 0x7FFF0000][rng % 5])
        else:
            base.extend(b"\x00" * 16)
            tc = struct.unpack(">I", base[128:132])[0]
            if tc > 0 and 132 + (tc + 1) * 12 <= len(base):
                base[132 + tc * 12:132 + (tc + 1) * 12] = base[132:144]
                base[128:132] = struct.pack(">I", tc + 1)
        mp = os.path.join(mut_dir, f"mut_{i:04d}.icc")
        with open(mp, "wb") as f:
            f.write(base)
        mutants.append(mp)

    return corpus_dir, all_well_formed, mutants


def channels_for_header(prof_bytes):
    if len(prof_bytes) < 20:
        return 3
    cs = prof_bytes[16:20]
    if cs == b"GRAY":
        return 1
    if cs in (b"CMYK", b"4CLR"):
        return 4
    return 3


def parse_oracle_status(st_o):
    if st_o.startswith("trap:"):
        raise AssertionError(f"Oracle Wasm trapped: {st_o!r}")
    if st_o.startswith("ok "):
        return "ok"
    if st_o in VALID_ORACLE_ERRORS:
        return VALID_ORACLE_ERRORS[st_o]
    raise AssertionError(f"Unknown oracle status: {st_o!r}")


def parse_folio_status(line, context):
    if "\t" not in line:
        raise AssertionError(f"Malformed Folio output line ({context}): {line!r}")
    st = line.split("\t", 1)[1]
    if st.startswith("OK "):
        parts = st.split()
        if len(parts) < 3 or not parts[1].startswith("fnv="):
            raise AssertionError(f"Malformed Folio OK line ({context}): {line!r}")
        return "ok", st
    if st.startswith("PERR "):
        return "parse", st
    if st.startswith("TERR "):
        return "transform", st
    if st.startswith("BERR "):
        return "run", st
    raise AssertionError(f"Unknown Folio verdict ({context}): {line!r}")


def evaluate_pair_verdict(
    kind,
    label,
    prof_path,
    st_o,
    line_n,
    line_w,
    o_out_path,
    n_out_path=None,
    w_out_path=None,
    allowlist=None,
    collect_quirks=None,
):
    o_stage = parse_oracle_status(st_o)
    f_stage, st_n = parse_folio_status(line_n, f"{kind} native {label}")
    f_stage_w, st_w = parse_folio_status(line_w, f"{kind} wasm {label}")
    if st_n != st_w or f_stage != f_stage_w:
        raise AssertionError(f"[{kind} {label}] Native vs Wasm divergence: {st_n} vs {st_w}")
    if o_stage == "ok":
        if f_stage == "ok":
            with open(o_out_path, "rb") as f:
                bo = f.read()
            if n_out_path is not None and w_out_path is not None:
                with open(n_out_path, "rb") as f:
                    bn = f.read()
                with open(w_out_path, "rb") as f:
                    bw = f.read()
                if not (bo == bn == bw):
                    raise AssertionError(f"[{kind} {label}] Byte diff across Oracle/Native/Wasm")
            else:
                bo_h = fnv64_hex(bo)
                bn_h = st_n.split()[1].split("=")[1]
                if bo_h != bn_h:
                    raise AssertionError(f"[{kind} {label}] Output FNV64 diff: oracle={bo_h} folio={bn_h}")
            return "ok"
        with open(prof_path, "rb") as f:
            raw = f.read()
        h = sha256_bytes(raw)
        pcs = raw[20:24].decode("latin1")
        if collect_quirks is not None and kind in ("convert", "hayro") and st_n == "TERR UnsupportedProfile":
            collect_quirks[h] = {"pcs": pcs, "folio": st_n}
            return "pinned_quirk"
        pin = allowlist.get(h) if allowlist is not None else None
        if (
            allowlist is not None
            and kind in ("convert", "hayro")
            and pin is not None
            and pin["pcs"] == pcs
            and pin["folio"] == st_n
        ):
            return "pinned_quirk"
        raise AssertionError(
            f"[{kind} {label}] Verdict mismatch (sha={h[:16]} pcs={pcs!r}): oracle={st_o} vs folio={st_n}"
        )
    if o_stage != f_stage:
        raise AssertionError(
            f"[{kind} {label}] Failure stage mismatch: oracle={st_o} (stage={o_stage}) vs folio={st_n} (stage={f_stage})"
        )
    return "err"


def run_oracle(oracle_wasm, icc_list, rgb_path, mode, out_dir, auto_n=False):
    os.makedirs(out_dir, exist_ok=True)
    jobs = []
    for idx, p in enumerate(icc_list):
        n = channels_for_header(open(p, "rb").read()) if auto_n else 3
        jobs.append({
            "profile": p,
            "inputs": rgb_path,
            "n": n,
            "mode": mode,
            "out": os.path.join(out_dir, f"{idx}.out"),
        })
    jp = os.path.join(out_dir, f"jobs_m{mode}.json")
    with open(jp, "w") as f:
        json.dump(jobs, f)
    proc = subprocess.run(
        ["node", os.path.join(SCRIPT_DIR, "orc.js"), oracle_wasm, jp],
        text=True, capture_output=True,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"Oracle process failed (exit {proc.returncode}): {proc.stderr.strip()}")
    return proc.stdout.splitlines()


def run_folio_batch(runner_cmd, kind, list_path, rgb_path, out_dir=None):
    cmd = runner_cmd + ["batch-moxcmp", kind, list_path, rgb_path]
    if out_dir is not None:
        os.makedirs(out_dir, exist_ok=True)
        cmd.append(out_dir)
    proc = subprocess.run(cmd, text=True, capture_output=True)
    if proc.returncode != 0:
        raise RuntimeError(f"Folio batch command {cmd!r} crashed/failed (exit {proc.returncode}): {proc.stderr.strip()}")
    return proc.stdout.splitlines()


def fnv64_hex(data):
    h = 0xCBF29CE484222325
    for b in data:
        h ^= b
        h = (h * 0x100000001B3) & 0xFFFFFFFFFFFFFFFF
    return f"{h:016x}"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--extra-icc-dir", action="append", default=[])
    ap.add_argument("--extra-pdf", action="append", default=[])
    ap.add_argument("--extra-icc-file", action="append", default=[])
    ap.add_argument("--from-folio-corpus", nargs="?", const="~/.cache/folio-corpus", default=None)
    ap.add_argument("--require-real-pdf-iccs", action="store_true")
    ap.add_argument("--require-extended-iccs", action="store_true")
    ap.add_argument("--mutants", type=int, default=1200)
    ap.add_argument("--rand-pixels", type=int, default=1000000)
    ap.add_argument("--print-manifests", action="store_true")
    args = ap.parse_args()

    tmp = tempfile.mkdtemp(prefix="w3_icc_parity_")
    try:
        oracle_wasm, native_bin, wasm_bin = build_binaries(tmp)
        wasm_rt = resolve_wasm_rt(require_exists=os.path.isfile(wasm_bin))
        wasm_cmd = ["node", wasm_rt, wasm_bin]
        if (
            args.print_manifests
            or args.from_folio_corpus is not None
            or args.require_real_pdf_iccs
            or args.require_extended_iccs
            or args.extra_pdf
            or args.extra_icc_file
        ):
            _, well_formed, mutants = build_seeds_and_mutants(
                tmp,
                args.mutants,
                args.extra_icc_dir,
                print_manifests=args.print_manifests,
                from_folio_corpus=args.from_folio_corpus,
                require_real_pdf_iccs=args.require_real_pdf_iccs,
                require_extended_iccs=args.require_extended_iccs,
                extra_pdfs=args.extra_pdf,
                extra_icc_files=args.extra_icc_file,
            )
        else:
            _, well_formed, mutants = build_seeds_and_mutants(
                tmp,
                args.mutants,
                args.extra_icc_dir,
            )

        # Build 17^3 RGB grid + 3 extra edge pixels (4,916 px = 14,748 bytes: divisible by 1, 3, and 4)
        grid17 = bytearray()
        vals17 = [min(255, i * 16 if i < 16 else 255) for i in range(17)]
        for r in vals17:
            for g in vals17:
                for b in vals17:
                    grid17.extend((r, g, b))
        grid17.extend((0, 0, 0, 128, 128, 128, 255, 255, 255))
        grid17_path = os.path.join(tmp, "grid17.rgb")
        with open(grid17_path, "wb") as f:
            f.write(grid17)

        # Build 1,000,000 random RGB triplets
        rng = 0x9E3779B97F4A7C15
        rand_buf = bytearray(args.rand_pixels * 3)
        for k in range(0, len(rand_buf), 3):
            rng = (rng * 6364136223846793005 + 1) & ((1 << 64) - 1)
            rand_buf[k] = (rng >> 56) & 0xFF
            rand_buf[k + 1] = (rng >> 48) & 0xFF
            rand_buf[k + 2] = (rng >> 40) & 0xFF
        rand_path = os.path.join(tmp, "rand1m.rgb")
        with open(rand_path, "wb") as f:
            f.write(rand_buf)

        # 1. Check 17^3 parity across all well_formed profiles (convert, inplace, hayro)
        wf_list = os.path.join(tmp, "wf.lst")
        with open(wf_list, "w") as f:
            f.write("\n".join(well_formed) + "\n")

        base_wf_status = {}
        for kind, mode in [("convert", 0), ("inplace", 1), ("hayro", 4)]:
            auto_n = kind in ("convert", "hayro")
            o_res = run_oracle(oracle_wasm, well_formed, grid17_path, mode, os.path.join(tmp, f"o_{kind}"), auto_n=auto_n)
            n_res = run_folio_batch([native_bin], kind, wf_list, grid17_path, os.path.join(tmp, f"n_{kind}"))
            w_res = run_folio_batch(wasm_cmd, kind, wf_list, grid17_path, os.path.join(tmp, f"w_{kind}"))
            assert len(o_res) == len(n_res) == len(w_res) == len(well_formed), (
                f"[{kind}] Line count mismatch: oracle={len(o_res)} native={len(n_res)} wasm={len(w_res)} expected={len(well_formed)}"
            )
            ok_cnt = 0
            err_cnt = 0
            for idx, p in enumerate(well_formed):
                verdict = evaluate_pair_verdict(
                    kind,
                    os.path.basename(p),
                    p,
                    o_res[idx],
                    n_res[idx],
                    w_res[idx],
                    os.path.join(tmp, f"o_{kind}", f"{idx}.out"),
                    os.path.join(tmp, f"n_{kind}", f"{idx}.out"),
                    os.path.join(tmp, f"w_{kind}", f"{idx}.out"),
                )
                if kind == "inplace":
                    base_wf_status[p] = verdict == "ok"
                if verdict == "ok":
                    ok_cnt += 1
                else:
                    err_cnt += 1
            print(f"[17^3 well-formed {kind}] total={len(well_formed)} ok={ok_cnt} byte-exact 0-diff, err-matched={err_cnt}, Native==Wasm32 100%")

        # 2. Check 1,000,000 random RGB triplets across ALL pinned 8 base RGB seeds + all extra in-place RGB profiles
        by_name = {os.path.basename(p): p for p in well_formed}
        rgb_big = []
        seen_paths = set()
        for req_name in PINNED_1M_RGB_SEEDS:
            if req_name in by_name:
                rgb_big.append(by_name[req_name])
                seen_paths.add(by_name[req_name])
        for p in well_formed:
            if p not in seen_paths and base_wf_status.get(p) and (
                p.endswith("_RGB.icc")
                or os.path.dirname(p) not in (os.path.join(tmp, "w3_seeds"), os.path.join(tmp, "corpus", "diff"))
            ):
                rgb_big.append(p)
                seen_paths.add(p)

        if len(well_formed) > 1 and not all(n in by_name for n in PINNED_1M_RGB_SEEDS):
            missing_1m = [n for n in PINNED_1M_RGB_SEEDS if n not in by_name]
            raise AssertionError(f"Missing pinned 1M-pixel RGB seeds: {missing_1m}")

        big_list = os.path.join(tmp, "big.lst")
        with open(big_list, "w") as f:
            f.write("\n".join(rgb_big) + "\n")
        if rgb_big:
            for kind, mode in [("inplace", 1), ("hayro", 4)]:
                o_big = run_oracle(oracle_wasm, rgb_big, rand_path, mode, os.path.join(tmp, f"o_big_{kind}"))
                n_big = run_folio_batch([native_bin], kind, big_list, rand_path, os.path.join(tmp, f"n_big_{kind}"))
                w_big = run_folio_batch(wasm_cmd, kind, big_list, rand_path, os.path.join(tmp, f"w_big_{kind}"))
                assert len(o_big) == len(n_big) == len(w_big) == len(rgb_big)
                for idx, p in enumerate(rgb_big):
                    verdict = evaluate_pair_verdict(
                        f"1M-rand-{kind}",
                        os.path.basename(p),
                        p,
                        o_big[idx],
                        n_big[idx],
                        w_big[idx],
                        os.path.join(tmp, f"o_big_{kind}", f"{idx}.out"),
                        os.path.join(tmp, f"n_big_{kind}", f"{idx}.out"),
                        os.path.join(tmp, f"w_big_{kind}", f"{idx}.out"),
                    )
                    assert verdict == "ok", f"[1M rand {kind}] expected ok on {p}"
            print(f"[1M random RGB inplace+hayro] {len(rgb_big)}/{len(rgb_big)} profiles x {args.rand_pixels} px: 0 byte diffs, Native==Wasm32 100%")

        # 3. Check 1,200+ mutants across inplace, convert, hayro
        mut_list = os.path.join(tmp, "mut.lst")
        with open(mut_list, "w") as f:
            f.write("\n".join(mutants) + "\n")
        actual_pcs_exceptions = {}
        for kind, mode in [("inplace", 1), ("convert", 0), ("hayro", 4)]:
            auto_n = kind in ("convert", "hayro")
            o_res = run_oracle(oracle_wasm, mutants, grid17_path, mode, os.path.join(tmp, f"om_{kind}"), auto_n=auto_n)
            n_res = run_folio_batch([native_bin], kind, mut_list, grid17_path)
            w_res = run_folio_batch(wasm_cmd, kind, mut_list, grid17_path)
            assert len(o_res) == len(n_res) == len(w_res) == len(mutants), (
                f"[{kind} mutants] Line count mismatch: oracle={len(o_res)} native={len(n_res)} wasm={len(w_res)} expected={len(mutants)}"
            )
            both_ok = 0
            both_err = 0
            pinned_err = 0
            quirks_sink = actual_pcs_exceptions if args.print_manifests else None
            allowlist = None if args.print_manifests else PINNED_MUTANT_PCS_ALLOWLIST
            for idx, p in enumerate(mutants):
                verdict = evaluate_pair_verdict(
                    kind,
                    f"mutant-{idx}",
                    p,
                    o_res[idx],
                    n_res[idx],
                    w_res[idx],
                    os.path.join(tmp, f"om_{kind}", f"{idx}.out"),
                    allowlist=allowlist,
                    collect_quirks=quirks_sink,
                )
                if verdict == "ok":
                    both_ok += 1
                elif verdict == "pinned_quirk":
                    pinned_err += 1
                else:
                    both_err += 1
            print(
                f"[mutants {kind}] {len(mutants)} mutants: {both_ok} ok byte-exact, "
                f"{both_err} stage-matched err (parse/transform/run), {pinned_err} pinned non-standard PCS quirks, "
                "0 mismatches, 0 traps, Native==Wasm32 100%"
            )

        if args.print_manifests:
            print("# PINNED_MUTANT_PCS_ALLOWLIST (" + str(len(actual_pcs_exceptions)) + " entries):")
            print("PINNED_MUTANT_PCS_ALLOWLIST = " + json.dumps(actual_pcs_exceptions, indent=4, sort_keys=True))

        print("ALL W3 PARITY AND MUTATION CHECKS PASSED!")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main()
