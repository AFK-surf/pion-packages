# Third-Party Notices and Clean-Room Provenance

`packages/djvu` is an original, clean-room MIT implementation of the DjVu v3 decoder
in pure Pion.

## Clean-Room Provenance (Dual-Room Isolation)

This package was developed under a strict two-room clean-room protocol:

1. **Specification Room (M0)**:
   - Normative basis: the publicly published *DjVu v3* specification
     ("Release Copy", November 2005, 71 pages) and public format change notes.
   - Where the published specification contained printing defects or ambiguities,
     behaviour was settled strictly via black-box input/output experiments using
     original synthetic files rendered by an external command-line renderer.
   - Deliverables handed to the Implementation Room were limited to:
     - an independently authored semantic specification (`djvu_m0_cleanroom_spec.md`,
       SHA-256 `a72194f51fefa3fe322ee64e2a91338c33622d4e5884a507bec921bd47a272b0`),
     - mechanically extracted specification tables (`djvu_v3_tables.json`), and
     - original synthetic test fixtures with SHA-256 ground-truth hashes
       (`fixtures/` and `fixtures/fixtures_manifest.json`).
   - No source code, comments, internal identifiers, or original test suites from
     any license-incompatible implementation were read or transferred.

2. **Implementation Room (M1 — Container, DIRM, Z'-Coder, BZZ, JB2)**:
   - Executed in a completely isolated session with no access to any external
     DjVu decoder source code, reference repositories, original test suites, or
     derivative ports.
   - Implemented entirely in pure Pion from the M0 clean-room specification,
     table JSON, and synthetic black-box fixtures.
   - Verified via Red → Green test-driven development against all M1 unit vectors,
     positive fixtures, negative fixtures, and mutation tests.

3. **Implementation Room (M2 — IW44 Wavelets, `FGbz` Palette, 3-Layer Composition)**:
   - Executed in a fresh isolated session with no access to any license-incompatible
     source code, headers, tests, change logs, or derivative ports.
   - Implemented entirely in pure Pion from `djvu_m0_cleanroom_spec.md` (§9–§11)
     and the existing M1 codebase in `packages/djvu/`.
   - Verified via Red → Green test-driven development against all 21/21 M2 positive
     fixtures (byte-exact RGBA/PPM and mask SHA-256), all 53/53 negative fixtures,
     adversarial tests (including `Int64` pre-allocation bounds, D5 overlapping
     palette blits, multi-`BG44` incremental merge, orientation rotation, and gamma),
     Native + Wasm32 (dev & `--release`), and deterministic `wasm_smoke`.

## Bundled Test Fixtures and Tables

- `tools/djvu_v3_tables.json`: Tables extracted from the published *DjVu v3*
  specification (Tables 2–5, 8, 9) and hand-transcribed record/template definitions.
- `fixtures/`: Original synthetic DjVu/BZZ test files and SHA-256 manifest
  created specifically for black-box clean-room verification.
