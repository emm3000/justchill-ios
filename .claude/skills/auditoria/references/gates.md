# Per-target gates

Read the row for the target before opening any source file.

| Target | Read first | File budget |
|---|---|---|
| Feature / screen flow | `.claude/rules/ui.md`, then the screen, its model if it has one, and the domain functions it calls | 15 |
| Architecture / module | `CLAUDE.md` `## Where things live`, `.claude/rules/architecture.md`, then the `Package.swift` and the module's `CLAUDE.md` if it has one | 20 |
| Copies: Export, Restore | `docs/adr/021-ios-resumes-on-the-product-android-is-today.md` and `.claude/rules/grdb.md` BEFORE any source file | 20 |
| GRDB migrations | `.claude/rules/grdb.md`, then the migrations, the fixtures in `Tests/Fixtures/` and the file format in `CoreSnapshot`. Flag any drift between the schema and the file: in the Android app it broke production for two months | 15 |
| Dates | `.claude/rules/architecture.md` `## Which module`: a `WallClock` and a `TimeZone` are passed in, with no defaults, and an `rg` check finds the rest | 15 |
| `.github/` pipelines | `.claude/rules/github-workflows.md` — SHA-pinned actions, the `xcode-27` runner, the `git describe --match "v[0-9]*"` filter, secrets via `env:` | 10 |
| Project generation | `docs/adr/019-xcodegen-owns-the-project-file.md`, then `project.yml` against the two manifests: every test target listed under the scheme's `test.targets` | 10 |
| Docs vs code | the code is the truth, the doc is the suspect | 20 |
| Whole project | do not attempt exhaustively. Sample the rows above, declare the sample, and emit `## Coverage` | 30 |

## Scope budget

- The budget counts source files opened, not the docs in the `Read first` column.
- On hitting the budget, stop and emit `## Coverage`. Never silently truncate.
