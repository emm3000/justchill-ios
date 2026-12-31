# CoreDatabase

GRDB over the ledger's tables: migrations, records and repositories. `.claude/rules/grdb.md` binds every change.

- `swift test --package-path Packages/Core` runs the tests on the Mac, in seconds. It writes a `Package.resolved`; do not commit it. The GRDB version is written once, `exact:`, in `Packages/Core/Package.swift`.
- `AppDatabase.open(at:)` is the only public way in: it opens the file and migrates it. Tests use it too, so they run with the app's settings.
- `Migrations/` holds one file set per version. Reads go through `TableRecord.live()`, the one place that leaves deleted rows out. Three kinds of read include them: the Account that a Movement names (`MonthLedger+Reading.swift`, `ListedMovement+Reading.swift`, `Ledger+Reading.swift`), a write that looks for a stored row with its same id or Month, and the sum of every `updatedAt` (`LedgerVersion+Reading.swift`).

## Traps

- **The file name is permanent**: `Application Support/justchill.sqlite`. Another name leaves the owner's data behind.
- A parent key needs its unique index inside the same migration that adds the child, or the whole migration fails with "foreign key mismatch".
- A record reads an `Amount` with `Amount(storedCents:)` and writes it with `storedCents()`, which hold the top. `Amount(cents:)` and `.cents` have none.
- A migration reads no clock. The seed starts at the fixed time `1790035200000`: the Account and the first Category carry it, and each Category after that is one millisecond later, which is what keeps their order.
- A refused foreign key arrives as `DomainError.storageFailure`. `DomainError(translating:)` lets a `DomainError` through as it is.
- `DomainFailingSequence` ends on `CancellationError` instead of failing: leaving a screen is not a storage failure.
- Every write sets `updatedAt` and no row is ever removed: `LedgerVersion` adds them up to refuse a late undo of a delete.
- `Row` is not `Sendable`: build the value inside GRDB's `read` or `write` closure.
- `Tests/CoreDatabaseTests/Fixtures/v1.sqlite` came from a throwaway test on an empty file plus raw `INSERT`s, one of them a deleted movement. It was replaced once, when ADR 021 rewrote `v1`. Never edit or rebuild it.
