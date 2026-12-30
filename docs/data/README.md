# Documentation data

Keep newly structured benchmark, gate and audit records here. Reference existing
catalogs and raw evidence in place. Use UTF-8 JSON with an integer
`schema_version` or UTF-8 CSV with a fixed header and a declared primary key.
Record the revision, units and evidence for measured values. Store canonical
repository-relative paths and keep machine-local paths out of committed data.

Add `scripts/doc_views/<scope>.py` for each independent scope. Declare
`OUTPUTS` and `SOURCES` as sequences of repository-relative paths. Implement
`validate(root)` for source schema and evidence checks and `render(root)` to
return a mapping from each output path to its Markdown body. Sort records by
their primary keys. Shared validators live in `scripts/doc_lib/schema.py`.
Views run in both modes and must stay offline and read-only.
Every JSON or CSV file under this directory must appear in at least one scope's
`SOURCES`. Scopes can share sources.

Put a single marker pair in each owned Markdown file, on lines of its own.

```html
<!-- docs:begin:<scope> -->
<!-- docs:end:<scope> -->
```

- `python3 -B scripts/docs.py --write --scope <scope>` updates that scope's blocks.
- `python3 -B scripts/docs.py --check` checks all scopes and Markdown policy.
  Owned documents use the target size limits. Existing oversize paths and
  existing heading, result table and link occurrences are recorded in
  `scripts/doc_lib/markdown_baseline.json`. A table allowance identifies the
  complete table. Reduce or remove allowances in the same change as the fix.
- `python3 -B scripts/docs.py import --report report.json --metadata metadata.json`
  accepts two JSON objects and emits a versioned envelope to stdout. Each
  scope defines how accepted records map to its data files.
