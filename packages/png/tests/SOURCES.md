# Test Fixtures & Provenance (`packages/png/tests/`)

## `pngsuite.tar.gz` (176 PNG files: 162 valid + 14 corrupt)

- **Source**: Official [PngSuite](http://www.schaik.com/pngsuite/) (`PngSuite-2017jul19.tgz`) by Willem van Schaik.
- **License**: Permissive PngSuite license ("Permission to use, copy, modify and distribute these images for any purpose and without fee is hereby granted. (c) Willem van Schaik, Singapore, 1996, 1998, 2011, 2017").
- **Contents**: Repacked deterministically (USTAR format, sorted filenames, zeroed mtime/uid/gid, `gzip -9`, ~65 KiB) containing all 162 valid test images (covering all color types `0/2/3/4/6`, bit depths `1/2/4/8/16`, Adam7 interlacing, `tRNS`/`PLTE`/`gAMA`/`sRGB`/`cHRM`/`iCCP`/`pHYs`/`bKGD`/`sBIT`/`tEXt`/`zTXt`/`tIME`, odd sizes, filter types, chunk ordering, zlib compression levels) and all 14 corrupt `x*.png` test images.

## `pngsuite_sha256.txt`

- **Ground Truth**: Generated directly from Go standard library `image/png.Decode` normalized to straight-alpha 8-bit RGBA (`NRGBA` / 16-bit high-byte `>> 8`), recording `<filename> <width> <height> <sha256>` for all 162 valid images and `<filename> ERR` for all 14 corrupt images.
- **Automated Verification**: `src/pngsuite_test.pion` runs all 176 PngSuite images in pure Pion during `pionc test --only-pkg packages/png`, verifying byte-for-byte RGBA SHA-256 equality on all 162 valid images and strict `Err(_)` rejection on all 14 corrupt images.
