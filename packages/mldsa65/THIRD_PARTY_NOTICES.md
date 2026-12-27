# Third-Party Notices (`mldsa65`)

This package (`packages/mldsa65`) is a clean-room pure Pion implementation licensed under the MIT License, written from scratch from the public specification:

- **NIST FIPS 204 — Module-Lattice-Based Digital Signature Standard (ML-DSA-65)**
  - Source: National Institute of Standards and Technology (NIST), https://csrc.nist.gov/pubs/fips/204/final
  - Includes NIST's 2026-07-31 proposed Appendix C Table 3 correction (`signing_attempt_limit = 821`).
  - License / status: Public domain (U.S. Government work, 17 U.S.C. § 105).

## Test Vectors (`acvp_test.pion`)

- **NIST ACVP-Server ML-DSA FIPS 204 Test Vectors**
  - Source: `usnistgov/ACVP-Server` at commit `c719d09ba78c58c8a2083f0967c23fafb2e088bc`
  - Files:
    - `gen-val/json-files/ML-DSA-keyGen-FIPS204/internalProjection.json` (25 ML-DSA-65 vectors)
    - `gen-val/json-files/ML-DSA-sigGen-FIPS204/internalProjection.json` (15 deterministic + 15 hedged pure external ML-DSA-65 vectors)
    - `gen-val/json-files/ML-DSA-sigVer-FIPS204/internalProjection.json` (15 pure external ML-DSA-65 vectors)
  - License / status: Public domain (NIST / U.S. Government work; see upstream notice at https://github.com/usnistgov/ACVP-Server/blob/c719d09ba78c58c8a2083f0967c23fafb2e088bc/README.md#L290-L297):

  > ## License 
  >
  > NIST-developed software is provided by NIST as a public service. You may use, copy, and distribute copies of the software in any medium, provided that you keep intact this entire notice. You may improve, modify, and create derivative works of the software or any portion of the software, and you may copy and distribute such modifications or works. Modified works should carry a notice stating that you changed the software and should note the date and nature of any such change. Please explicitly acknowledge the National Institute of Standards and Technology as the source of the software. 
  >
  > NIST-developed software is expressly provided "AS IS." NIST MAKES NO WARRANTY OF ANY KIND, EXPRESS, IMPLIED, IN FACT, OR ARISING BY OPERATION OF LAW, INCLUDING, WITHOUT LIMITATION, THE IMPLIED WARRANTY OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, NON-INFRINGEMENT, AND DATA ACCURACY. NIST NEITHER REPRESENTS NOR WARRANTS THAT THE OPERATION OF THE SOFTWARE WILL BE UNINTERRUPTED OR ERROR-FREE, OR THAT ANY DEFECTS WILL BE CORRECTED. NIST DOES NOT WARRANT OR MAKE ANY REPRESENTATIONS REGARDING THE USE OF THE SOFTWARE OR THE RESULTS THEREOF, INCLUDING BUT NOT LIMITED TO THE CORRECTNESS, ACCURACY, RELIABILITY, OR USEFULNESS OF THE SOFTWARE.
  >
  > You are solely responsible for determining the appropriateness of using and distributing the software and you assume all risks associated with its use, including but not limited to the risks and costs of program errors, compliance with applicable laws, damage to or loss of data, programs or equipment, and the unavailability or interruption of operation. This software is not intended to be used in any situation where a failure could cause risk of injury or damage to property. The software developed by NIST employees is not subject to copyright protection within the United States.
  >

  - Conversion note (2026-12-27): Converted into Pion tests in `acvp_test.pion`; generated outputs (`pk`, `sk`, `signature`) are pinned by SHA3-256 digests while verifier inputs retain the original bytes.

## Benchmark Reference (`bench/noble.mjs`)

- **`@noble/post-quantum@0.7.1`**
  - Source: https://github.com/paulmillr/noble-post-quantum
  - License: MIT License (Copyright (c) 2024 Paul Miller).
  - Usage: Referenced solely as an external Node.js benchmark comparison baseline in `bench/noble.mjs`; no code is copied or bundled into the `mldsa65` library.
