---
paths:
  - "**"
---

# Proof

Look at the whole change, new files included. Each thing it touches owes its row. How to write a test is in `testing.md`.

## What each change owes

| Changed | Proof |
|---|---|
| A rule in `CoreDomain` | A test, seen red. `swift test`, on the Mac |
| A repository | A test on a real temporary database. `swift test`, on the Mac |
| A migration, Restore or Export | All of `grdb.md`, in the same ticket |
| A model | A test with fakes |
| A screen | Its previews, and a screenshot of each changed state |
| A module, `project.yml` | The checks in `architecture.md`, and the new tests seen running |
| A script or a workflow | `zsh -n`, or `actionlint`. A `justchill-*` script: `scripts/justchill-tests/run` |
| A doc, or anything in `.claude/` | Its facts, paths and commands checked against the repo. `settings.json`: `jq .` reads it |

## Saying it

- Report the command and the line that decides it, from a run made after the last edit.
- What did not run is **not run**, with the reason. Never "should pass".
- "It works", "it was reviewed" and "it can be merged" are three facts. State each one.
- A failure that was there before is reported, never fixed in silence.
