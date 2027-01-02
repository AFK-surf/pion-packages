# Provenance

The code, tests, and synthetic fixtures in `packages/rar` are original and
licensed under MIT.

The container parser is implemented from scratch strictly from the public
RAR 4.x and RAR 5.0 binary archive container format specifications
([RAR 5.0 archive format](https://www.rarlab.com/technote.htm#rarsign)).
No `unrar`, GPL, or proprietary RAR implementation source code or test suites
were consulted, copied, or incorporated.

`bsdtar` (libarchive, BSD-2-Clause) is invoked only as an external black-box
command-line executable by `bench/run_bench.py` for interoperability and
head-to-head benchmarking.
