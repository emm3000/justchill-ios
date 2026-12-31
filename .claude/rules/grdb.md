---
paths:
  - "Packages/Core/Sources/CoreDatabase/**"
  - "Packages/Core/Sources/CoreSnapshot/**"
  - "Packages/Core/Tests/**"
---

# Changing the database

The database on the phone is the only copy of the ledger. A mistake here loses real data, so a schema change is a ticket of its own and never shares one with a screen.

## A migration

A migration is a named step that takes the database from one version to the next. A new install runs them all, in order.

- **Add one, never touch the old ones.** `migrator.registerMigration("v2-add-loan-note") { db in … }`. GRDB remembers names: an edited step does not run again on a phone that has it, and a renamed one runs twice.
- One exception, once: ADR 021 rewrites `v1` before any phone has the app. From the first install on a phone it is closed.
- **Add, do not reshape.** A new column is nullable or has a default. A column is renamed with `RENAME COLUMN`; a new constraint means a new table and a copy, with the data repaired before the copy. When a movement and its Category disagree on the type, clear the movement's `categoryId`. Never change a `type`, the movement's or the Category's: the movement's gives the Amount its sign, and the Category's holds for every other movement in it (ADR 008).
- Never set `eraseDatabaseOnSchemaChange`: it deletes the ledger. Never call `disablingDeferredForeignKeyChecks()`: it hides broken rows.

## The tables

`accounts`, `categories`, `transactions`, `loans`, `loan_payments`, `monthly_limits`. The code says `Movement`; its table stays `transactions`, as in Android and in the file.

- A delete marks `deletedAt`, and every read leaves those rows out, except the ones that `CoreDatabase/CLAUDE.md` names, such as the Account of a Movement, which is read even when deleted (`home.md`, Deleted). That is why undo can bring a row back. A foreign key only reacts to a real `DELETE`, so the repository checks what depends on a row.
- `occurredAt` is local time as text, with no zone. `createdAt`, `updatedAt` and `deletedAt` are milliseconds since 1970.
- The words in `type` (`Spend`, `Income`) and in `direction` (`Lent`, `Borrowed`) are stored letter by letter. Renaming one is a schema change.

## The proof

1. **A database from each old version.** `Packages/Core/Tests/CoreDatabaseTests/Fixtures/v<N>.sqlite` is what version N left on disk, with a few rows. Add the one you migrate from if it is missing. Never edit or rebuild a committed one.
2. **One test per old version.** Copy the file to a temporary folder, open it as the app does, migrate to the latest, and check the rows. Use raw SQL for the old shape: the app's records only know the new one.
3. **See it fail.** Point the test at a database that is already up to date and watch it miss the change.
4. **A copy from before still comes back.** Below.

All but the last run with `swift test`, on the Mac.

## The restore drill

The tests prove that a migration keeps the rows on the phone. They do not prove that a file saved before it still opens after it. Before shipping a schema change, run this on the owner's `iPhone 17` simulator, never on a peer's simulator and never with a seeded database file:

1. Build `trunk` before the change and install it: `scripts/build build -derivedDataPath build/DerivedData`, then `xcrun simctl install "iPhone 17" build/DerivedData/Build/Products/Debug-iphonesimulator/justchill.app`. Bring back the owner's newest file through the app and write down the counts it reports for each kind of row.
2. The owner deletes the app from the simulator. Agents never uninstall or erase anything on the owner's simulator, so this step is always the owner's.
3. Install the build with the change, bring back the same file, and compare. Any count that moved is a failure.

The file never enters git (ADR 021).

## The file

It is Android's format, payload schema 6, as plain JSON. `docs/product/copy-file.md` has it field by field, and that document is what the code follows. iOS refuses another version with a `DomainError`. A new version is a change in both apps, decided in an ADR.
