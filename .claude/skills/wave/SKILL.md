---
name: wave
description: "Trigger: /wave, levantar wave, abrir peers, dispatch wave, lanzar sesiones. Boot one herdr pane per ticket and dispatch each ticket to its peer session."
argument-hint: <issue numbers>
allowed-tools: Bash(gh:*) Bash(scripts/justchill-wave:*) Bash(git worktree:*) ListAgents SendMessage Read
license: Apache-2.0
metadata:
  author: "emm3000"
  version: "2.0"
---

Open one session per issue and give each its ticket. Three peers at once is the maximum, and two when one has the simulator. Read `docs/agents/multi-session.md` first: it says what can run together, which peer gets the simulator and what a dispatch says.

Stop and report when a number is not an open `ready-for-agent` issue, when two tickets cannot run together, when more than one needs a simulator, or when a pull request of the last wave is not merged.

## Model and effort

A ticket that matches several rows takes the last one. Say the choice to the owner before opening anything; leaving the table needs a one-line reason.

| Row | Work | Model:effort | Extra instruction |
|---|---|---|---|
| 1 | `.md` edits, strings, renames, applying a diff already designed; every criterion is a command with empty output | sonnet:low | none: tests and the criteria fail loudly |
| 2 | Code where the compiler or a test catches the error: one screen, a model rule, a domain rule | sonnet:medium | load `mattpocock-skills:tdd` for behavior; pictures of each state for a screen |
| 3 | Code on the trap list, where nothing catches the error: a `Route` case and its door, an `AppContainer` factory, a `CoreUI` change that reaches many screens, `project.yml`, a `Package.swift`, `.github/` | opus:medium | pictures of every affected screen |
| 4 | What can lose the owner's data or shape every later screen: a migration, Export and Restore, a write to loans, the reference screens of ADR 021 | opus:high | the restore drill in `.claude/rules/grdb.md` when the schema moves |

Reviews: opus:high for row 4, sonnet:medium for docs and renames, opus:medium for the rest. Fixes after a review: sonnet:low. Raise a row one step when two of its tickets come back FIX FIRST for a wrong decision: `docs/agents/dispatch-log.md` keeps the count, and why a row moved.

Until step 1 of ADR 021 is merged, no file in this repo is an example to copy.

## Steps

1. `gh issue view <n> --json title,labels,body,comments` for each. Give each peer a short name, one lowercase word.
2. Tell the owner one line per ticket: `@<name> #<n> <model>:<effort> <simulator or none>`.
3. `scripts/justchill-wave <name>:<model>:<effort> ...`, once, with all of them. It opens them in this herdr workspace.
4. Look at `ListAgents` until every name is there, for 60 seconds at most. If one is missing, look at its pane with `herdr agent read <name>` and tell the owner.
5. Send each peer its dispatch. Then report in one or two lines.
