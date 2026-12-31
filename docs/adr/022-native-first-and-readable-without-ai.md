# ADR 022 — Native first, and readable by a person with no AI

- **Status**: Accepted
- **Date**: 2026-12-30
- **Deciders**: Edgardo Muñoz
- **Supersedes**: [ADR 016](016-no-linter-the-gate-compiles-and-tests.md);
  [ADR 017](017-the-app-is-a-spending-keypad.md), with [ADR 021](021-ios-resumes-on-the-product-android-is-today.md)
- **Amends**: [ADR 018](018-ios-rebuild-swiftui-observable-spm-grdb.md) Decisions 2 and 3;
  [ADR 012](012-typed-form-input-dies-with-the-process.md) Decision 2; ADR 019 (fewer places to wire)

## Context

ADR 018 set out to leave Android's idioms behind and kept several with Swift names: every screen split
in a stateful half and a stateless half, which on the pad took eleven parameters, a type for each operation, a ban
on system controls, a type written on every local. The owner knows software and little iOS, and wants
code that a person with no AI can read.

What the sources say, read on 2026-12-30:

- **Apple prescribes no architecture.** Its SwiftUI engineers call the framework "architecture
  agnostic" and say a very small app probably does not need an elaborate one
  ([WWDC26 group lab](https://developer.apple.com/videos/play/wwdc2026/8006/)). Their advice is a view
  that is a projection of the data, and data that is robust and testable.
- **Apple separates data from views** with `@Observable`, owned by a view through `@State` and passed to
  the views that need it
  ([Managing model data](https://developer.apple.com/documentation/swiftui/managing-model-data-in-your-app)).
- **Apple favours standard components**, which take the system's look by themselves, and asks to reduce
  custom backgrounds in controls and navigation
  ([Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)).
- **Airbnb's guide** says: "Don't include types where they can be easily inferred"
  ([Swift style guide](https://swift.airbnb.tech/)).
- **Swift's own guidelines** ask for a documentation comment on every declaration
  ([API Design Guidelines](https://swift.org/documentation/api-design-guidelines/)). This repo does not
  follow that: it publishes no library, and a name has to carry the meaning.

Everything below that no source prescribes is a house choice, and says so.

## Decision

1. **Readability comes first**, with two tests a reviewer runs: the tree test and the reader test
   (`.claude/rules/principles.md`). *House choice.*
2. **A view uses its model directly.** There is no `Content` half. A view splits into subviews when a
   part has a name of its own. A preview builds the model on fakes.
3. **A model exists when the screen has logic, async work or a rule worth testing.** Otherwise the view
   keeps its own `@State`. A sheet or alert flag is `@State` in the screen that shows it: the model is
   held by that same screen, so both live and die together, which is what ADR 012 wanted. *House choice.*
4. **The domain has named functions, not use-case types.** A rule lives on the type it is about; a value
   that breaks a rule cannot be built. Repositories stay behind protocols because the tests pass fakes.
   *House choice.*
5. **System controls first.** `TabView`, `NavigationStack`, `List`, `Form`, `Toggle`, `Picker`, sheets
   and materials as the system draws them. A custom control has to earn its place; today two do, the
   amount keypad and the month line.
6. **Noche is the identity, in four colours.** They start from Android's palette and live in one file:

   | Token | Dark | Light | Means |
   |---|---|---|---|
   | `accent` | `#C9F24B` | the same, as a fill under dark text or a line with a dark edge | What the user does, and this Month |
   | `onAccent` | `#14160A` | the same | Text over the accent |
   | `income` | `#7BE3BC` | `#0A6647` | Money that came in, always with `+` |
   | `attention` | `#FFB454` | `#854800` | Over the limit, no Amount yet |

   Everything else is a system colour, Category hues included: the ten names Android stores (`red` to
   `gray`) are ten SwiftUI colours. Text uses the system font and Dynamic Type; Amounts add
   `.monospacedDigit()`. The app stays dark, as `project.yml` sets today and as the owner chose in
   Android ADR 028; a light option is a later ticket. *House choice.*
7. **Types are inferred when the right side makes them obvious**, and written when they help the reader.
   A comment is short and gives a reason the code cannot show. *House choice, on Airbnb's side.*
8. **`swift-format` formats and lints.** It ships with Xcode, so there is nothing to install. ADR 016
   feared a tool that cost more than it caught; this one needs one file, `.swift-format`, and no
   baseline. That file lists every rule, because a rule left out of it is off. *House choice.*
9. **Two names change.** `Transaction` becomes `Movement` and `Clock` becomes `WallClock`: SwiftUI and
   Swift own the old ones, and the files that used both paid for it with `CoreDomain.` prefixes. The table
   `transactions` and the names in the file do not change. *House choice.*
10. **Two local packages in place of one per feature**: `Packages/Core`, all that has no screen, and
    `Packages/Features`, all that has one. Each module is a target. *House choice.*

## Why two packages and an import check

Tried with Swift 6.4.4 on 2026-12-30, in throwaway packages:

- **A target can import a sibling it does not declare.** When the sibling is already built, `swift build`
  prints a warning and succeeds; an import that arrives through another dependency prints nothing. With
  `--explicit-target-dependency-import-check error` the first case fails and the second still passes.
  So the manifest alone does not hold the borders inside a package, and `.claude/rules/architecture.md`
  has a text check that does. `xcodebuild` was not tried.
- **One package for everything would lose the fast tests.** `swift test` on the Mac builds every target,
  filtered or not, and fails on the first one that imports UIKit. Core apart keeps the domain and
  database tests on the Mac, in seconds, with no simulator.

## Consequences

- The app will not look like Android. It looks like an iPhone app with JustChill's colours.
- A new iOS design arrives with a rebuild instead of a redesign.
- Feature targets link `CoreTesting` for their previews, inside `#if DEBUG`. The cost is a few small
  fakes that the release build has no reference to.
- The code on `trunk` follows none of this until step 1 of ADR 021.

## Considered options

| Option | Why not |
|---|---|
| Keep `Screen` plus `Content` | Eleven parameters and five copies of them in previews, to protect a view from a model it could simply use |
| No models at all, everything in views | The save, the undo and the live queries have rules that deserve tests |
| The Composable Architecture | Rejected in ADR 018; the reason stands |
| Android's fonts and full palette | Two bundled families and about thirty colours to keep right in every iOS version |
| One package for everything | Loses the tests on the Mac |
| One package per feature | A manifest and three edits in `project.yml` for each screen family, for one developer |
| SwiftLint | A second tool to install and configure for what Xcode already brings |
