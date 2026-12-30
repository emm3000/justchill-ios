---
paths:
  - "Packages/**/*.swift"
  - "Packages/**/Tests/**"
  - "project.yml"
---

# Tests and proof

Swift Testing, with `@Test("a sentence that names the rule")`, `#expect` and `#require`. One UI test at most, later: open the app and record a movement.

## A good test

- It names one rule. A name with "and" is two tests.
- It checks what a caller sees: the value returned, the model's state, the row written. Never which private function ran.
- **It has failed once.** Break the rule, watch it go red, put it back. A test that nobody saw fail proves nothing.
- Its expected value comes from the rule, not from what the code prints today.
- It passes a hand-written fake from `CoreTesting`, a fixed `WallClock` and a fixed `TimeZone`. A fake that needs setting up in every test means the protocol is too wide.
- When it waits, it starts listening before it acts, and checks what arrived. It never sleeps.
- Names in a fixture say the role: `cashAccount`, not `account1`.

Not worth a test: what the compiler already enforces, a stored property, a state nobody can reach. Removing a test is said in the pull request, with the reason.

## What each change owes

| Changed | Proof |
|---|---|
| A rule in `CoreDomain` | A test, seen red. `swift test`, on the Mac |
| A repository | A test on a real temporary database. `swift test`, on the Mac |
| A migration, Restore or Export | All of `grdb.md`, in the same ticket |
| A model | A test with fakes |
| A screen | Its previews, and a screenshot of each changed state |
| A module, `project.yml` | The checks in `architecture.md`, and the new tests seen running |
| A script or a workflow | `zsh -n`, or `actionlint` |
| A doc | Its facts, paths and commands checked against the repo |

## Saying it

- Report the command and the line that decides it, from a run made after the last edit.
- What did not run is **not run**, with the reason. Never "should pass".
- "It works", "it was reviewed" and "it can be merged" are three facts. State each one.
- A failure that was there before is reported, never fixed in silence.
