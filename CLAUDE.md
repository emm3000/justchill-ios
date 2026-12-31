# CLAUDE.md

Loaded in every session. What holds everywhere is here; the detail is in `.claude/rules/`.

## The product

JustChill for iOS: write down income and spending in soles by hand, in under fifteen seconds, and see how the month is going. Also a monthly limit, and informal loans kept apart. Spanish only, free, no ads, no bank connection. What it does is what the Android app does today (ADR 021); how it looks and is built is iOS (ADR 022).

- What each place does, with its rules and examples: `docs/product/`.
- What is out of scope, and what gets in: `docs/PRODUCT_REQUIREMENTS.md`.
- The words to use: `CONTEXT.md`.
- Why things are as they are, and the build order: `docs/adr/`, starting with 021 and 022.

It is **local-first**: the database on the phone is the only source of truth, and there is no server, no account and no network. The ledger is real money data. A screen is cheap to redo; a migration that loses rows is not. The `iPhone 17` simulator is the owner's: agents use `justchill-agent`.

## Today's code is not the target yet

**The Swift code on `trunk` predates these rules.** The packages and the names are already the new ones; `UseCase` types, `Content` views, a black keypad home and types written everywhere are not. Step 1 of ADR 021 rebuilds them. Until then: do not copy that code as an example and do not adapt it. After step 1, delete this section.

## Where things live

```
App/                 The app target: start-up, tabs, navigation, and the one place that builds dependencies
Packages/Core/       Everything with no screen. Its tests run on the Mac, with no simulator
  CoreDomain         The rules: Movement, Amount, Month, Loan. Imports Foundation and nothing else
  CoreDatabase       Storage with GRDB: migrations, records, repositories
  CoreSnapshot       The file a person saves and brings back (step 2 creates it)
  CoreTesting        Fakes and fixtures, for tests and previews
Packages/Features/   Everything with a screen
  CoreUI             Colours, Spanish formats and the few controls the system does not have
  Feature<Name>      One family of screens
```

`App` may import all of them. A feature imports `CoreUI` and `CoreDomain`, plus `CoreTesting` inside `#if DEBUG` for its previews; never another feature and never storage. Everything in `Core` may import `CoreDomain`, and `CoreDomain` imports nobody. `project.yml` generates the Xcode project (ADR 019); never edit or commit `justchill.xcodeproj`.

## Rules that always bind

1. **A person with no AI can read it.** They find a file by its path and understand it with only that file open. This comes before every other principle.
2. **Rebuild, never adapt.** What does not fit the target is replaced. No shims, no wrappers, no old path kept alive beside the new one. The same for Android: whoever writes Swift works from `docs/product/` and does not open the Android repo (ADR 021).
3. **The system's way first.** A native control, a native container, plain Swift. Something of our own has to earn its place.
4. **`CoreDomain` stays pure.** A rule about money or dates lives there, tested, never in a view.
5. **No ambient dates.** Whatever asks what day it is receives a `WallClock` and a `TimeZone`, with no defaults.
6. **A shipped migration is never edited.** A schema change adds one and tests it (`.claude/rules/grdb.md`).
7. **English in code and docs; Spanish only in what the user reads**, as tú, never vos.
8. **Conventional commits, linear history, no AI attribution.** Not in a commit, a pull request, an issue or a comment; `scripts/justchill-attribution-check` blocks it. Never push `trunk` without being asked.

## Rule files

| File in `.claude/rules/` | Answers |
|---|---|
| `principles.md` | How to judge a design, and the two readability tests |
| `architecture.md` | Which module, when a model, where a rule goes, navigation, errors |
| `swift.md` | Names, types, comments, concurrency |
| `ui.md` | Controls, colours, text, accessibility |
| `testing.md` | What to test and how |
| `verification.md` | What proof each change owes, and how to report it |
| `grdb.md` | How to change the database |
| `github-workflows.md` | CI and releases |

Each loads when a file it covers is touched. A module with facts of its own has a `CLAUDE.md` beside it.

## Commands

- `swift test --package-path Packages/Core` — the rules and the database, on the Mac, in seconds.
- `scripts/build` — generates the project when needed and builds the app.
- `scripts/gate` — the full check: the style, `scripts/check-imports`, the build and every test, on the owner's `iPhone 17`. An agent always runs `JUSTCHILL_SIMULATOR=justchill-agent scripts/gate`. Both scripts wait when another build is running, so never call `xcodebuild` directly.
- `xcrun swift-format format --in-place <files>` and `xcrun swift-format lint --strict <files>` — the style in `.swift-format`.

**Before a commit**: the tests of what you touched. **Before a merge**: a review, then `scripts/gate` green on that exact commit, on this Mac: `scripts/justchill-local-gate` posts it as `local-gate` and `scripts/justchill-merge` checks it. Nothing waits for GitHub on a pull request; its run on `trunk` is the second check. A test target runs on the gate only when `project.yml` lists it under `schemes.justchill.test.targets`; a missing one is green because nobody ran it.

Stack: Xcode 27, Swift 6.4, iOS 27.0, SwiftUI, Observation, GRDB, Swift Testing, XcodeGen. No analytics and no third-party UI.

## Work

- Issues are the work, in GitHub `emm3000/justchill-ios`: `gh issue list --label ready-for-agent`. Commands, labels and how skills use the glossary and the ADRs: `docs/agents/issue-tracker.md`.
- A bug of unknown cause: `mattpocock-skills:diagnosing-bugs`. New or changed behaviour: `mattpocock-skills:tdd`.
- A decision on the domain, or a term: `mattpocock-skills:domain-modeling`.
- `/agents-review` reviews the pending diff, `/release` tags a version.
- `/wave <issues>` opens one session per ticket, three at most. Read `docs/agents/multi-session.md` first. A session that got its ticket that way reads `docs/agents/peer.md` instead.
- `docs/release.md` before a release or a privacy change.

If a doc and the code disagree on what exists, the code is right and the doc gets fixed. The section above on today's code is the one exception.
