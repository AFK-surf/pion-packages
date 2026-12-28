# Format references

The fast RGBA encoder is an original MIT-licensed implementation of the
[DEFLATE block format](https://www.rfc-editor.org/rfc/rfc1951.html) and
[PNG Sub filter](https://www.rfc-editor.org/rfc/rfc2083.html). It uses this
package's existing [zlib framing](https://www.rfc-editor.org/rfc/rfc1950.html)
and the `flate` package's checksums. It incorporates no third-party code or
fixtures.
