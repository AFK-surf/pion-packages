# threep_renderer

Pure-Pion WebGLRenderer state machine, shader pipeline, PMREM and pluggable GpuBackend interface.

Part of the ThreeP pure-Pion 3D engine packages (MIT license, ported from three.js r187).

## Backend boundary

`threep_renderer` is pure Pion with zero external GPU driver dependency.
Callers supply a `GpuBackend` implementation to `WebGLRenderer::new_with_backend(backend, width, height, antialias~)`.
Native GPU device adapters belong in downstream bridge packages.
