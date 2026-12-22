# ecma_string

Pure Pion string operations defined by ECMAScript, with no library dependencies.

- `to_lower_case(s)` applies Unicode 17.0.0 default lowercase, including the
  expansion of `İ` to `i\u{0307}` and contextual Greek final sigma.
- `is_white_space(cp)` recognizes ECMAScript WhiteSpace and LineTerminator.
  U+FEFF is included. U+0085 is excluded.
- `trim(s)`, `trim_start(s)` and `trim_end(s)` remove that whitespace from
  both ends, the start and the end, respectively.

All operations preserve malformed UTF-8 bytes. For lowercase, each malformed
byte breaks the surrounding casing context. Unchanged strings are returned
directly.

Regenerate the read-only tables with `python3 -B tools/gen_tables.py` from this
package directory. The generator reads losslessly compressed snapshots of the
[Unicode 17.0.0 UCD](https://www.unicode.org/Public/17.0.0/ucd/) and verifies each
input against its pinned digest.
