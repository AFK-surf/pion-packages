# Third-Party Notices for `icc`

This package (`packages/icc`) includes algorithms, constants, and test vectors adapted from third-party open-source projects:

1. **moxcms** (`v0.8.1`)
   - Copyright (c) Radzivon Bartoshyk 2025
   - License: `BSD-3-Clause OR Apache-2.0`
   - Repository: https://github.com/awxkee/moxcms
   - Used for: Wasm32 canonical non-FMA IEEE 754 `f32` LUT evaluation (`mft1`/`mft2`/`mAB `), `Lab ` v2/v4 PCS to D50 XYZ conversion (`StageLabToXyz`), `ColorProfile::new_srgb()` inverse matrix & 4096-entry sRGB gamma table constants, and 3D/4D/ND LUT interpolation (`Cube`/`Hypercube`/`MultidimensionalLut` and barycentric runtime executors).

2. **Compact-ICC-Profiles & LCMS2 Test Vectors** (`hayro-interpret v0.9.0` assets)
   - `CGATS001Compat-v2-micro.icc` (SauceControl Compact-ICC-Profiles) and `LAB.icc` (LCMS2)
   - License: `CC0-1.0` (Public Domain)
   - Used as embedded test vectors in `src/clut_test.pion` and `wasm_smoke/`.
