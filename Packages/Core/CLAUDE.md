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

- **A stored value is taken as it was.** The `init` of a Movement, a Loan, a Payment or a Person that takes every field, `Interest(stored:)` and `PersonKey(stored:)` refuse nothing, because a copy can bring what no screen lets in: an Interest out of range, a Total due that does not match, a Loan with "Tú". What a person asks to save goes through one that checks, such as `init(recording:now:in:)`, `Movement(saving:over:today:)`, `Person(typed:)` or `Interest(basisPoints:)`.
- **In `CategoryChanges`, `LoanChanges`, `PaymentChanges` and `MovementChange`, nil is a value left as it is stored.** To leave a Movement Uncategorized, its `filing` is there, with a nil `categoryID`.
- **A nil `category` beside what is read** is an Uncategorized Movement, or one whose Category was deleted. The Account is always there: a deleted one keeps its name on its Movements.
- **With nothing noted in the whole ledger**, `MonthLedger.span` is nil, and so are its `MonthAnswer`, `MonthLine` and `MonthReport`. The page of a Category still has its `CategoryReport`.
- An extension of `[Account]` or `[Category]` works on the live ones. Two need an order: `startingAccount` that of creation, and `inPadPlaces` that of the pad. `matching` keeps the one it gets.

## Order

- Oldest first: what `AccountRepository` and `CategoryRepository.categories` give, the Accounts and Categories of a `Ledger`, the Loans of a `LoanLedger` and the Payments of each.
- Latest first: the Movements, Loans and Payments of a `Ledger`. Its limits go by Month.
- In no order: `MonthLedger.listed`, `movementsOfMonthBefore` and `limitChanges`, `MonthReportLedger.earlier` and `categories`, `categoryUses`, `listedMovements()` and `FoundMovements.categories`. Whoever needs an order sorts them.

## Repositories

- **Each write is one transaction**: it refuses whole, or it is stored whole.
- **Each sequence follows every write by itself**, also one to another table that it shows, such as the Movements that an Account counts.
- What one value brings was read at one moment, so a total never disagrees with its list. In `CoreDatabase`, every part of it is read through the same `db`.
- `changedSinceShown` means that what is stored is not what the caller had on screen or had written, or that something was written since the delete that it would undo.
- `Ledger.seeded` and the migration each have the seed written out, because a migration that shipped never changes and that list could.

## Fakes and examples, in `CoreTesting`

- The `InMemory…` repositories refuse and undo as the database does.
- A failure given to the `init` of one holds until `stopFailing()`. What waits for a gate goes on when its stream is finished.
- Where one takes both, `accounts` needs the Account of each Movement, deleted ones too, and `categories` are only the live ones.
- What is particular to one of them is a `//` beside its switch.
- `AnaLoans`, `ReportExample` and `SearchExample` are the worked examples of `debts.md`, `report.md` and `search.md`. `EditableLedger.example()` is the file of `copy-file.md`, written by hand from its tables.
