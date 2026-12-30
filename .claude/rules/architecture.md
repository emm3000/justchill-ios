---
paths:
  - "App/**/*.swift"
  - "Packages/**/*.swift"
  - "Packages/*/Package.swift"
  - "project.yml"
---

# Architecture

Data goes one way: **database → repository → model → view**. An action goes back the same way.

## Which module

| It is about | It goes in |
|---|---|
| A rule on money, dates, loans | `CoreDomain` |
| Reading or writing the database | `CoreDatabase` |
| The file a person saves or brings back | `CoreSnapshot` |
| A colour, a Spanish format, a control two features use | `CoreUI` |
| One screen | its `Feature<Name>` |
| Tabs, navigation, building dependencies | `App/` |

A type two features need goes down to `CoreDomain` or `CoreUI`. A feature never imports another.

SwiftPM does not fully hold these borders inside a package (ADR 022), so check them. Each command prints nothing:

```
rg -n 'import (\w+ )?(CoreDatabase|CoreSnapshot|GRDB|Feature\w+)' Packages/Features/Sources
rg -n 'import ' Packages/Core/Sources/CoreDomain | rg -v 'import Foundation$'
rg -n 'import (\w+ )?CoreSnapshot' Packages/Core/Sources/CoreDatabase
rg -n 'import (\w+ )?(CoreDatabase|GRDB)' Packages/Core/Sources/CoreSnapshot
rg -n 'Date(\.init)?\(\)|(Date|TimeZone|Calendar)\.(now|current|autoupdatingCurrent)\b|[\s(:=]\.(now|current|autoupdatingCurrent)\b' App Packages -g '!**/Tests/**' -g '!App/Composition/**'
```

They need `Packages/Core` and `Packages/Features`, so they work from step 1 of ADR 021, which puts them in the gate. A check that reads no file also prints nothing: prove it once by breaking the rule on purpose.

## The domain has named functions

A rule is a function, a property or an `init` on the type it is about. There are no `UseCase` types and no `callAsFunction`: the reader sees what runs.

```swift
let movement = try Movement(recording: draft, now: clock.now, in: timeZone)
try await movements.add(movement)

let spent = movements.totalSpend
```

- The `init` refuses a zero Amount or a day after today. Reading a stored row uses another `init`, because an old row is a fact and not a request.
- Work that must happen all or nothing is one repository method named for it, `split(_:into:)`, and runs in one database transaction. The arithmetic stays in the domain, where it is tested without a database.
- A repository is a protocol in `CoreDomain` (`MovementRepository`) and a type in `CoreDatabase` (`GRDBMovementRepository`). The protocol exists because the tests pass a fake. Nothing else gets one until it needs it.

## A model only where there is something to manage

A screen has a model when it has logic, waits for something or holds a rule worth a test. A screen that shows what it was given, or a small form, keeps its own `@State` and has none.

- It is one `@Observable final class <Name>Model`. The view reads its properties and calls its methods. Properties are `private(set)`, except what a form edits: that is a plain `var`, bound with `$model.note`. A method is named for what the person did: `save()`, `delete(_:)`.
- It receives repositories, the clock and the time zone in its `init`. It imports no SwiftUI, so its tests need no screen; `scripts/check-swiftui-free-models` enforces it.
- It keeps the id of what was chosen and looks the object up. A stored copy goes stale, and a movement gets saved under a deleted Category.
- It exposes values, never Spanish text. The view writes the words.

The screen owns it with `@State private var model` and hands it, or a value from it, to its subviews. A subview exists because it has a name, not to keep it away from the model.

- Live data: the model has `func observe() async` and the screen calls it in `.task`, which stops it when the screen leaves.
- Loading, loaded and failed exclude each other, so they are one `enum`, and the view has a `switch` over it:

```swift
@Observable
public final class AccountsModel {
    enum Phase: Equatable {
        case loading
        case loaded([Account])
        case failed(DomainError)
    }

    private(set) var phase = Phase.loading
    private let repository: any AccountRepository

    public init(repository: any AccountRepository) {
        self.repository = repository
    }

    func observe() async {
        do {
            for try await accounts in repository.accounts {
                phase = .loaded(accounts)
            }
        } catch {
            guard !Task.isCancelled else { return }
            phase = .failed(error)
        }
    }
}
```

- A sheet or an alert flag is `@State` in the screen that shows it, never in a subview, which can be rebuilt and lose it (ADR 012). One optional value for sheets that exclude each other: `.sheet(item:)`.
- After a save the screen calls the closure it was given (`onSaved`). A model never navigates.

## Building dependencies

`AppContainer` in `App/Composition/` creates the database, the repositories and the clock once, and has one `make<Name>Model()` per model. It is the only code that names a `GRDB…` type. No framework, no `shared` singletons.

## Navigation

- Each tab has its own `NavigationStack` with a typed path, `[Route]`. `Route` is an enum in `App/Root/`, and one `switch` with no `default` builds every destination, so a missing one does not compile.
- A screen asks to leave through a closure (`onOpenLoan`). It does not know `Route`.
- What is typed and not saved is lost when the system ends the app (ADR 012), except on the amount pad, which comes back as it was (ADR 021).

## A new feature target

Copy the shape of a screen that exists, then wire it in four places: the target, its `.library` product and its test target in `Packages/Features/Package.swift`; both in `project.yml`, the tests under `schemes.justchill.test.targets`, or they never run; `make<Name>Model()` in `AppContainer`; and a tab or a `Route` case in `App/Root/`.

## Errors

`DomainError` is the only error type: a new failure is a new case. The domain and the repositories throw it with typed throws, `CoreDatabase` translates GRDB's errors into it, and `CoreUI` has the Spanish sentence for each case.

Leaving a screen cancels its work, and that is not a failure. A `catch` in a model starts with `guard !Task.isCancelled else { return }`.

A screen that could not read its data says so in place of the data. A save that failed keeps the form and everything typed, and says it beside the action or in an `.alert`.
