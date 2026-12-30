# Folio Standard Security Handler

`src/decrypt.pion` ports `hayro-syntax 0.9.0` [`src/crypto/mod.rs`][hayro] and
[`src/crypto/rc4.rs`][rc4], Copyright The Hayro Authors, under the MIT option
of MIT OR Apache-2.0. The object, stream and cross-reference integration also
follows the same `hayro-syntax` release. See the repository's
[third-party notices](../../THIRD_PARTY_NOTICES.md) and [MIT license](../../LICENSE).

Hayro credits [Mozilla PDF.js][pdfjs] for the original cryptography code.
Copyright 2012 Mozilla Foundation, [Apache License 2.0](../../LICENSES/Apache-2.0.txt).
The hash and AES block primitives used here come from this repository's
[`crypto` package](../crypto).

[hayro]: https://github.com/LaurenzV/hayro/blob/3f3825c3e50bb41ed6ec6c3f4b6007978bd13def/hayro-syntax/src/crypto/mod.rs
[rc4]: https://github.com/LaurenzV/hayro/blob/3f3825c3e50bb41ed6ec6c3f4b6007978bd13def/hayro-syntax/src/crypto/rc4.rs
[pdfjs]: https://github.com/mozilla/pdf.js/blob/master/src/core/crypto.js
