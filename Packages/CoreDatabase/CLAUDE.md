# CoreDatabase

GRDB over the ledger's tables: migrations, records and repositories. `.claude/rules/grdb.md` binds every change. Step 1 of ADR 021 moves this module to `Packages/Core` and rewrites `v1`.

- `swift test --package-path Packages/CoreDatabase` runs the tests on the Mac, in seconds. It writes a `Package.resolved`; do not commit it. The GRDB version is written once, `exact:`, in `Package.swift`.
- `AppDatabase.open(at:)` is the only public way in: it opens the file and migrates it. Tests use it too, so they run with the app's settings.
- `Migrations/` holds one file set per version. Reads go through `TableRecord.live()`, the one place that leaves deleted rows out.

## Traps

- **The file name is permanent**: `Application Support/justchill.sqlite`. Another name leaves the owner's data behind.
- A parent key needs its unique index inside the same migration that adds the child, or the whole migration fails with "foreign key mismatch".
- A migration reads no clock. Seeded rows carry the fixed time `1790035200000`.
- A refused foreign key arrives as `DomainError.storageFailure`. `DomainError(translating:)` lets a `DomainError` through as it is.
- `DomainFailingSequence` ends on `CancellationError` instead of failing: leaving a screen is not a storage failure.
- `Row` is not `Sendable`: build the value inside GRDB's `read` or `write` closure.
- Until the rename, write `any CoreDomain.Clock`: Swift has its own `Clock`.
- `Tests/Fixtures/v1.sqlite` came from a throwaway test on an empty file plus raw `INSERT`s, one of them a deleted movement. It is replaced once, with `v1`, and never edited after that.
