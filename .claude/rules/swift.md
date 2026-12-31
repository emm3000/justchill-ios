---
paths:
  - "App/**/*.swift"
  - "Packages/**/*.swift"
---

# Swift

`swift-format` owns the layout. This file is what a tool cannot decide.

## Names

The Swift API Design Guidelines, and these:

- **The name says what it is for**: `dueDate`, not `date2`. A name that needs a comment is the wrong name.
- **One word for one thing**, the one in `CONTEXT.md`, in every module: `loan` is never `debt` in another file.
- **Types are nouns, functions are verbs, booleans are statements**: `Loan`, `add(_:)`, `isSaving`.
- **`loanID`, `urlString`**: an acronym is all upper or all lower case.
- **No number or text without a name** when it carries a rule: `Month.longestLength`, not `31`.
- Spanish is a value, never a name: `name: "Sueldo"`, never `let sueldo`.

| Thing | Name |
|---|---|
| Domain value, its id, what a form collects | `Loan`, `LoanID`, `LoanDraft` |
| Repository and its implementation | `LoanRepository`, `GRDBLoanRepository` |
| Database row | `LoanRecord` |
| A whole screen and its model | `LoanDetailScreen`, `LoanDetailModel` |
| A part of a screen | what it shows: `PaymentRow`, `MonthLine` |
| What a view calls to leave or to report | `onSaved`, `onOpenLoan` |
| A test | `@Test("a payment covers the oldest loan first")` |

## Files

- One screen, one folder, one prefix: `LoanDetail/LoanDetailScreen.swift`, `LoanDetailModel.swift`.
- One main type per file, and the file has its name. A small helper type only it uses may sit below, `private`.
- What two screens of a feature share sits at the feature's root, with a name for what it does.
- An extension file is `Type+Purpose.swift`.

## Types

Let Swift infer what the line already says; write the type when the reader would have to look it up.

```swift
let clock = SystemClock()
let days = month.days
let balance: Amount = loans.reduce(.zero) { $0 + $1.remaining }
private let movements: any MovementRepository
```

A stored property with no initial value and every function result carry their type, because Swift asks for it. In a closure, `$0` is fine on one short line; on more, name the parameter.

## Comments

The code explains itself. `///` and `/* */` are not used, in code or in tests, and `scripts/check-comments` fails on each one.

A piece that needs one is made plainer first. What it said goes to the first of these that can hold it:

1. **A name or a type**: `remainingAfterPayments`, or an `enum` where nil had a meaning.
2. **A test**, whose name says the rule and which fails when somebody breaks it.
3. **The module's `CLAUDE.md`** or an ADR, for what is true of more than one file.

`//` stays only for a reason that the code cannot show and that somebody would break without knowing it: a trap of the system, an order that matters, or what makes an `@unchecked Sendable` safe. It goes beside the line it protects, one or two lines, in the present tense:

```swift
// Not a `Group`, which would start its modifiers again with each phase.
```

Never what the line does, never history, never code left commented out. `// MARK:` is a sign that the file holds two things.

## Habits

- `struct` and `enum` first. A `class` is for a model or something with identity, and it is `final`.
- `let` first. `private` first; `public` only for what another module uses.
- No `!`, `try!` or `as!` outside tests. In a test, `try #require(...)`.
- A conversion is an `init` on the result: `Loan(record)`.
- A long function or file is a hint, not a fault. Past about 60 lines, ask whether it does two things.

## Concurrency

Swift 6 checks this at compile time. The settings are in each `Package.swift`.

- Screens, models and `App` run on the main actor by default, with nothing to write. `App` gets it from `project.yml`.
- A button that starts async work: `Button("Guardar") { Task { await model.save() } }`.
- `CoreDomain` and `CoreDatabase` belong to no actor. Their values are `Sendable`.
- `async`/`await`, `async let` and `.task`. No Combine, `DispatchQueue` or `Task.detached`.
- Work heavy enough to freeze the screen, such as reading a big file, is `@concurrent` and lives in Core, never in a model.
- `@unchecked Sendable` needs a comment that says what makes it safe.
