# Third-party notices

The `threep*` packages converge the pure-Pion core from `AFK-surf/threep` and
mirror the GPU descriptor and backend interface of `AFK-surf/pion-native`'s
`gpu` package. They also port formulas, constants, data and algorithms from
three.js `0.187.0` (r187) and mapbox/earcut `3.0.2`. Direct and upstream licenses
follow.

- Direct source: `AFK-surf/threep` at commit
  `89dbd05ae416da4aff9ed7047e62f8d6d4e3ec29` (MIT license below, ThreeP
  contributors).
- GPU descriptor / backend interface mirror
  (`packages/threep_renderer/src/gpu_backend.pion`): `AFK-surf/pion-native` at
  tag `gpu-v0.10.0` (MIT license below, AFK AI, Inc.).
- `threep_shaders`: shading code following the r187 `ShaderChunk` sources
  (`lights_pars_begin`, `bsdfs`, `lights_physical_pars_fragment`,
  `tonemapping_pars_fragment`, `colorspace_pars_fragment`, `packing`, `fog_*`,
  `points` and the `meshbasic` / `meshlambert` / `meshphong` / `meshphysical` /
  `meshnormal` / `depth` programs), and the 16x16 DFG lookup table copied
  verbatim from `src/renderers/shaders/DFGLUTData.js`
  (`packages/threep_shaders/src/dfg_lut.pion`).
- `threep_math`, `threep_core`, `threep_geometries`, `threep_textures`,
  `threep_materials`, `threep_lights`, `threep_animation`, `threep_loaders`,
  `threep_controls`, `threep_postprocessing`, `threep_renderer`: the algorithms
  of the corresponding r187 classes and passes (math types, `Object3D`,
  `BufferGeometry`, `Raycaster`, `Bone` / `Skeleton` / `SkinnedMesh`, geometry
  generators, `Texture`, materials, lights, `KeyframeTrack` / `AnimationClip` /
  `AnimationAction` / `AnimationMixer`, `GLTFLoader`, `OrbitControls`,
  `EffectComposer` / `UnrealBloomPass`, `WebGLRenderer` / `PMREMGenerator` /
  `WebGLShadowMap` and the GLSL chunks in
  `packages/threep_renderer/src/glsl_chunks.pion`).
- `packages/threep_geometries/src/earcut.pion`: a port of the earcut copy r187
  bundles (`src/extras/lib/earcut.js`, mapbox/earcut 3.0.2, ISC license below).

## AFK-surf/threep

Source: https://github.com/AFK-surf/threep (commit `89dbd05ae416da4aff9ed7047e62f8d6d4e3ec29`)

```text
MIT License

Copyright (c) 2026 ThreeP contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## AFK-surf/pion-native (`gpu`)

Source: https://github.com/AFK-surf/pion-native (tag `gpu-v0.10.0`, `packages/gpu`)

```text
MIT License

Copyright (c) 2026 AFK AI, Inc.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## three.js

Source: https://github.com/mrdoob/three.js (npm package `three@0.187.0`)

```text
The MIT License

Copyright (c) 2010-2026 three.js authors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in
all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY AND
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
```

## earcut

Source: https://github.com/mapbox/earcut (version 3.0.2, as bundled by three.js r187)

```text
ISC License

Copyright (c) 2024, Mapbox

Permission to use, copy, modify, and/or distribute this software for any purpose
with or without fee is hereby granted, provided that the above copyright notice
and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH
REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND
FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT,
INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS
OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER
TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF
THIS SOFTWARE.
```
