#!/usr/bin/env python3
"""Measure stripped Linux ELF and optimized Wasm size for four getter sets.

Run with the CI-pinned PIONC and PION_WASM_RT, Linux binutils objcopy,
wasm-opt and Node.js. The probe checks .rodata and initialized Wasm memory
for the original TTF bytes.
"""

import os
from pathlib import Path
import subprocess
import tempfile

from verify_fonts import HASHES, PACKAGE, getter_name

# Names listed by texmath_outline::font_family_names().
CORE = (
    "Main-Regular", "Math-Italic", "Main-Bold", "Size1-Regular",
    "Size2-Regular", "Size3-Regular", "Size4-Regular", "AMS-Regular",
    "Caligraphic-Regular", "Fraktur-Regular", "SansSerif-Regular",
    "Typewriter-Regular", "Math-BoldItalic",
)
PROFILES = {"empty": (), "single": ("Main-Regular",), "core": CORE, "all": tuple(HASHES)}

# wasm-opt can split a data segment at runs of zeros. Instantiation restores
# the original bytes in linear memory.
READ_WASM_MEMORY = """
import { pathToFileURL } from "node:url";
const [wasm, runtime, expected] = process.argv.slice(1);
const { runWasmFile } = await import(pathToFileURL(runtime));
let output = "";
const { exitCode, instance } = await runWasmFile(wasm, [], {
  println: (line) => { output += line + "\\n"; },
});
if (exitCode !== 0 || output !== expected + "\\n") {
  throw new Error("Incorrect getter total: " + output);
}
process.stdout.write(Buffer.from(instance.exports.memory.buffer));
"""


def program(faces):
    imports = 'import "katex_fonts"\n\n' if faces else ""
    lines = [imports + "pub fn main(world : World) -> Int {"]
    if faces:
        lines.append("  let mut total = 0")
        for face in faces:
            lines.append(f"  total = total + black_box(katex_fonts::{getter_name(face)}()).length()")
    else:
        lines.append("  let total = 0")
    lines.extend(["  io_println(world, total.to_string())", "  0", "}", ""])
    return "\n".join(lines)


def measure(pionc, wasm_rt, directory, label, faces, fonts):
    (directory / "src" / "main.pion").write_text(program(faces), encoding="utf-8")
    elf = directory / (label + ".elf")
    wasm = directory / (label + ".wasm")
    rodata = directory / (label + ".rodata")
    build = [pionc, "build", "--release", "--strip"]
    subprocess.run([*build, "-o", elf, directory], check=True)
    subprocess.run([*build, "--target", "wasm32", "-o", wasm, directory], check=True)
    subprocess.run(
        ["objcopy", "--dump-section", f".rodata={rodata}", elf, directory / "copy.elf"],
        check=True,
    )
    payload_size = sum(len(fonts[face]) for face in faces)
    output = subprocess.check_output([elf], text=True)
    if output != f"{payload_size}\n":
        raise SystemExit(f"{label}: incorrect total returned by the getters: {output!r}")

    memory = subprocess.check_output([
        "node", "--input-type=module", "-e", READ_WASM_MEMORY, wasm, wasm_rt, str(payload_size),
    ])
    for segment, contents in [(".rodata", rodata.read_bytes()), ("Wasm memory", memory)]:
        for face, ttf in fonts.items():
            if (ttf in contents) != (face in faces):
                raise SystemExit(f"{label} {segment}: unexpected presence/absence of KaTeX_{face}.ttf")
    return payload_size, elf.stat().st_size, rodata.stat().st_size, wasm.stat().st_size


def main():
    pionc = os.environ.get("PIONC", "pionc")
    wasm_rt = os.environ.get("PION_WASM_RT")
    if not wasm_rt or not Path(wasm_rt).is_file():
        raise SystemExit("Set PION_WASM_RT to the compiler's runtime/pion_wasm_rt.mjs")
    fonts = {face: (PACKAGE / "fonts" / f"KaTeX_{face}.ttf").read_bytes() for face in HASHES}
    with tempfile.TemporaryDirectory(prefix="katex-sizes-") as temp:
        directory = Path(temp)
        (directory / "src").mkdir()
        (directory / "pion.toml").write_text(
            '[package]\nname = "katex_size_probe"\nversion = "0.1.0"\n\n'
            f'[dependencies]\nkatex_fonts = {{ path = "{PACKAGE.as_posix()}" }}\n',
            encoding="utf-8",
        )
        print("profile  TTF_bytes  stripped_ELF_bytes  ELF_rodata_bytes  Wasm_bytes", flush=True)
        for label, faces in PROFILES.items():
            sizes = measure(pionc, wasm_rt, directory, label, faces, fonts)
            print(f"{label:7}", *sizes, flush=True)


if __name__ == "__main__":
    main()
