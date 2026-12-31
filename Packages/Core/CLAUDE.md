# Core

What is true of more than one file here. What only concerns the database is in `Sources/CoreDatabase/CLAUDE.md`.

## Where each rule comes from

| Folder of `CoreDomain`, and its tests | `docs/product/` |
|---|---|
| `Account/` | `accounts.md` |
| `Category/` | `categories.md`, and `amount-pad.md` for the order and the places of the pad |
| `Loan/` | `debts.md` |
| `MonthAnswer/`, `MonthLedger/`, `MonthLine/` | `home.md` |
| `MonthReport/` | `report.md` |
| `MonthlyLimit/` | `monthly-limit.md` |
| `Movement/` | `amount-pad.md`, `edit-movement.md` and `search.md` |
| `Snapshot/`, and `CoreSnapshot` | `copies.md` and `copy-file.md` |
| `Split/` | `split.md` |
| `LedgerVersion` | `undo.md` |

## Values

- **A stored value is taken as it was.** The `init` that takes every field, `Interest(stored:)` and `PersonKey(stored:)` check nothing, because a copy can bring what no screen lets in: an Interest out of range, a Total due that does not match, a Loan with "Tú". What a person asks to save goes through the ones that check: `init(recording:now:in:)`, `Movement(saving:over:today:)`, `Person(typed:)`, `Interest(basisPoints:)`.
- **In a `…Changes` and in `MovementChange`, nil is a value that nobody touched**, never an empty one. `differing(from:)` takes out what is already stored.
- **A nil Category** is an Uncategorized Movement, or one whose Category was deleted. An Account is never nil: a deleted one keeps its name on its Movements.
- **With nothing noted in the whole ledger** there is no `span`, and so no `MonthAnswer`, `MonthLine` or `MonthReport`: they are nil.
- An extension of `[Account]` or `[Category]` works on the live ones, in the order they were created. Only `inPadPlaces` takes them in the order of the pad.

## Order

- Accounts and Categories: oldest first. The Loans of a `LoanLedger`, and the Payments of each: oldest first. In a `Ledger`, Movements, Loans and Payments go latest first, and the limits by Month.
- With no order: `MonthLedger.listed`, `movementsOfMonthBefore`, `MonthReportLedger.earlier`, `categoryUses`, `listedMovements()` and `FoundMovements.categories`. Whoever shows them sorts them.

## Repositories

- **Each write is one transaction**: it refuses whole, or it is stored whole.
- **Each sequence follows every write by itself**, also one to another table that it shows, such as the Movements that an Account counts.
- What one value brings was read at one moment, so a total never disagrees with its list. In `CoreDatabase`, every part of it is read through the same `db`.
- `changedSinceShown` means that what is stored is not what the caller had on screen, or what it wrote.
- `Ledger.seeded` and the migration each write the seed on their own, because a migration that shipped never changes and that list could.

## Fakes and examples, in `CoreTesting`

- The fakes refuse, undo and compare as the database does.
- A `writeFailure`, a `readFailure` or a `ledgerFailure` makes each write or read fail until `stopFailing()`.
- `failReads` and `failLedgerReads` end the reads already running, and one asked for later works. `failNextReads` and `failNextLedgerReads` fail the ones asked for later, and leave the running ones alone. In `InMemoryMonthReportRepository`, `failReads` does both.
- With a `writeGate`, each write waits until that stream is finished.
- `withholdsReads` and `withholdsLedger` leave a read with no answer: for good in the fakes of the Accounts, the Categories and the Loans; only the first answer in those of the limit and of the Movements; until `answerReads()` in that of the report.
- `accounts` has to hold the Account of each Movement, deleted ones too, and `categories` only the live ones.
- A Movement carries no save time, so `InMemoryMovementRepository` is given `categoryUses` and `lastUsedAccountID`, and `add` leaves them alone.
- In `ScriptedAccountRepository` only `accounts` is scripted: the counted read and every write fail.
- `AnaLoans`, `ReportExample` and `SearchExample` are the worked examples of `debts.md`, `report.md` and `search.md`, and `EditableLedger.example()` is the file of `copy-file.md`. The ids of `SearchExample` are the numbers of the rows in its document. All were written by hand from the documents, never from what the code prints.
