# WebGPU WGSL output

The compiler follows the [WGSL specification](https://www.w3.org/TR/WGSL/). Check `wgsl_error` before passing `wgsl_source` to `createShaderModule`. A WGSL-only failure leaves that string empty and preserves the older outputs. Diagnostics identify the stage and the first matching source spelling (line and column, approximate for macros or repeated tokens). Binding-option errors use the start of the program.

- Both entry points share group 0. The uniform buffer uses `uniform_binding` when nonempty. Upload the same std140 bytes as for GL. Each 16-byte register is a `vec4u`, with typed loads for matrix columns, array elements, nested fields and integer-backed booleans. Texture and sampler bindings are `16 + slot` and `32 + slot`. Slots 0–15 are available.

- Vertex attributes use the reflected locations. With `uses_point_coord`, supply an extra `float32x2` corner UV at the first location after all attributes (0 if none), top left (0,0), bottom right (1,1). WebGPU has no programmable point size. The host must expand sprites to quads and supply expanded positions. Point size writes are ignored. Clip z, point UV orientation, fragment y and vertical derivatives follow the Metal options.

- `diagnostic(off, derivative_uniformity)` retains implicit LOD and derivative operations after branches and discard. Derivatives in divergent control flow remain implementation-dependent. Shader authors should use explicit gradients when the result must be portable.

- Target restrictions include assignment or prefix increment used as a value, calls with output parameters inside expressions, aggregate equality, `modf`, `isnan` and `isinf`. The emitter does not replace device validation. Check device limits and pipeline state when creating a pipeline.

## WebGPU compiler and pixel checks

With Node, resolvable `playwright-core` and `CHROME` set to a Chromium executable, run from the repository root using an empty dump directory.

```sh
dump=$(mktemp -d)
PION_GLSL_WGSL_DUMP="$dump" pionc test packages/glsl --filter wgsl_programs
node packages/glsl/audit/wgsl/check.cjs "$dump"
```

The audit requests SwiftShader, checks module diagnostics and pipeline creation for 47 programs (21 general, 8 ThreeP, 10 shared with the HLSL audit and 8 synthetic), then compares seven 64×64 RGBA8 draws with WebGL2 after row reversal. The draws cover a gradient, shared std140 bytes, parameter shadowing, argument order, indexed writes and derivative negation. It reports the maximum channel delta and counts pixels exceeding one code value.
