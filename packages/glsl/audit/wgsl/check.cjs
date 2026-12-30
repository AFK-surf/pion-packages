const { chromium } = require("playwright-core"),
  fs = require("fs");
(async () => {
  let browser = await chromium.launch({
    executablePath: process.env.CHROME,
    args: [
      "--enable-unsafe-webgpu",
      "--enable-unsafe-swiftshader",
      "--use-angle=swiftshader",
      "--use-webgpu-adapter=swiftshader",
    ],
  });
  try {
    let page = await browser.newPage();
    await page.goto(require("node:url").pathToFileURL(__filename).href);
    let dir = process.argv[2];
    let files = Object.fromEntries(
      fs
        .readdirSync(dir)
        .filter((n) => /\.(wgsl|vert|frag)$/.test(n))
        .map((n) => [n, fs.readFileSync(dir + "/" + n, "utf8")]),
    );
    page.on("console", (m) => {
      if (m.type() == "log") console.log(m.text());
    });
    await page.evaluate(async (files) => {
      let d = await (await navigator.gpu.requestAdapter()).requestDevice();
      let ok = 0,
        bad = 0;
      for (let [name, code] of Object.entries(files)) {
        if (!name.endsWith(".wgsl")) continue;
        d.pushErrorScope("validation");
        let module = d.createShaderModule({ code });
        let errors = (await module.getCompilationInfo()).messages.filter(
          (e) => e.type === "error",
        );
        let attrs = [
          ...code
            .match(/@vertex fn vertex_main\((.*)\) ->/)[1]
            .matchAll(/@location\((\d+)\) \w+: (vec(\d))?<?([fiu])/g),
        ];
        let buffers = attrs.length
          ? [
              {
                arrayStride: attrs.length * 16,
                attributes: attrs.map(([_, l, v, n, t], i) => ({
                  shaderLocation: +l,
                  offset: i * 16,
                  format:
                    { f: "float32", i: "sint32", u: "uint32" }[t] +
                    (v ? "x" + n : ""),
                })),
              },
            ]
          : [];
        let pipe = d.createRenderPipeline({
          layout: "auto",
          depthStencil:
            code.includes("frag_depth") || !code.includes("struct FragmentOut")
              ? {
                  format: "depth24plus",
                  depthWriteEnabled: true,
                  depthCompare: "always",
                }
              : undefined,
          vertex: { module, entryPoint: "vertex_main", buffers },
          fragment: {
            module,
            entryPoint: "fragment_main",
            targets: Array.from(
              {
                length: (
                  code
                    .match(/struct FragmentOut [^}]*/)?.[0]
                    .match(/@location/g) || []
                ).length,
              },
              () => ({ format: "rgba8unorm" }),
            ),
          },
        });
        let err = await d.popErrorScope();
        if (errors.length || err) {
          bad++;
          console.log(
            name,
            errors.length
              ? errors
                  .slice(0, 2)
                  .map((e) => e.message + " " + code.split("\n")[e.lineNum - 1])
                  .join(" ")
              : err.message,
          );
          continue;
        }
        ok++;
        if (
          [
            "gradient",
            "packed",
            "shadow",
            "order",
            "indexed",
            "scope_index",
            "derivative",
          ].includes(name.split(".")[0])
        ) {
          const packed = name == "packed.wgsl";
          // Shared std140 bytes: two padded columns, two scalar array elements,
          // a boolean register and a final vec3 with a scalar in its fourth lane.
          const uniforms = new Float32Array([
            1, 0, 0, 0, 0, 1, 0, 0, 0.75, 0, 0, 0, 0.25, 0, 0, 0, 0, 0, 0, 0, 1,
            0.5, 1, 0.75,
          ]);
          new Uint32Array(uniforms.buffer)[16] = 1;
          d.pushErrorScope("validation");

          let data = new Float32Array([-1, -1, 0, 0, 3, -1, 0, 0, -1, 3, 0, 0]);
          let vb = d.createBuffer({ size: data.byteLength, usage: 40 });
          d.queue.writeBuffer(vb, 0, data);
          let tex = d.createTexture({
            size: [64, 64],
            format: "rgba8unorm",
            usage: 17,
          });
          let read = d.createBuffer({ size: 16384, usage: 9 });
          let enc = d.createCommandEncoder(),
            pass = enc.beginRenderPass({
              colorAttachments: [
                { view: tex.createView(), loadOp: "clear", storeOp: "store" },
              ],
            });
          pass.setPipeline(pipe);
          if (packed) {
            let buffer = d.createBuffer({
              size: uniforms.byteLength,
              usage: GPUBufferUsage.UNIFORM | GPUBufferUsage.COPY_DST,
            });
            d.queue.writeBuffer(buffer, 0, uniforms);
            pass.setBindGroup(
              0,
              d.createBindGroup({
                layout: pipe.getBindGroupLayout(0),
                entries: [{ binding: 0, resource: { buffer } }],
              }),
            );
          }
          pass.setVertexBuffer(0, vb);
          pass.draw(3);
          pass.end();
          enc.copyTextureToBuffer(
            { texture: tex },
            { buffer: read, bytesPerRow: 256 },
            [64, 64],
          );
          d.queue.submit([enc.finish()]);
          await read.mapAsync(1);
          let a = new Uint8Array(read.getMappedRange());
          let canvas = document.createElement("canvas");
          canvas.width = canvas.height = 64;
          let gl = canvas.getContext("webgl2", { antialias: false }),
            p = gl.createProgram();
          for (let [t, s] of [
            [35633, "vert"],
            [35632, "frag"],
          ]) {
            let sh = gl.createShader(t);
            gl.shaderSource(sh, files[name.replace(/wgsl$/, s)]);
            gl.compileShader(sh);
            gl.attachShader(p, sh);
          }
          gl.linkProgram(p);
          if (!gl.getProgramParameter(p, 35714))
            throw Error(gl.getProgramInfoLog(p));
          gl.useProgram(p);
          if (packed) {
            gl.uniformBlockBinding(
              p,
              gl.getUniformBlockIndex(p, "Uniforms"),
              0,
            );
            gl.bindBufferBase(gl.UNIFORM_BUFFER, 0, gl.createBuffer());
            gl.bufferData(gl.UNIFORM_BUFFER, uniforms, gl.STATIC_DRAW);
          }
          gl.bindBuffer(34962, gl.createBuffer());
          gl.bufferData(34962, data, 35044);
          gl.enableVertexAttribArray(0);
          gl.vertexAttribPointer(0, 2, 5126, false, 16, 0);
          gl.drawArrays(4, 0, 3);
          let b = new Uint8Array(16384);
          gl.readPixels(0, 0, 64, 64, 6408, 5121, b);
          let max = 0,
            count = 0;
          for (let i = 0; i < 4096; i++) {
            let diff = 0;
            for (let j = 0; j < 4; j++)
              diff = Math.max(
                diff,
                Math.abs(a[i * 4 + j] - b[(i ^ 4032) * 4 + j]),
              );
            max = Math.max(diff, max);
            if (diff > 1) count++;
          }
          console.log(
            name,
            "max channel delta (8-bit)",
            max,
            "pixels >1/255",
            count,
          );
          const drawError = await d.popErrorScope();
          if (
            drawError ||
            gl.getError() !== gl.NO_ERROR ||
            count ||
            a[2] === 0 ||
            a[0] === a[1]
          )
            throw Error(drawError?.message || "pixel comparison failed");
        }
      }
      console.log("pass", ok, "fail", bad);
      if (bad || ok !== 47)
        throw Error("incomplete corpus or validation error");
    }, files);
  } finally {
    await browser.close();
  }
})();
