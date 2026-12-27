# threep

Three.js r187-style pure-Pion 3D engine facade re-exporting math, scene, shaders, loaders and renderer.

Part of the ThreeP pure-Pion 3D engine packages (MIT license, converged from `AFK-surf/threep`).

The facade exports all `threep_renderer` GPU descriptor and error types as well as `MAX_BATCH_PIPELINES`; the renderer texture format enum is exported as `GpuTextureFormat` to avoid colliding with `threep_textures::TextureFormat`.

## Benchmarks

See [BENCHMARKS.md](BENCHMARKS.md) and [bench/run_bench.sh](bench/run_bench.sh) for reproducible pure-Pion CPU measurements (scene traversal, WGSL PBR shader generation, and recording-backend draw submission).

## Third-party notices

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for attributions (`AFK-surf/threep` MIT, `AFK-surf/pion-native` `gpu` MIT, three.js r187 MIT, and mapbox/earcut 3.0.2 ISC).
