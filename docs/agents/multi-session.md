# Working with several sessions

How the owner runs more than one Claude Code session on this repo. The session that starts the others is the **orchestrator**; each of the others is a **peer** and does one ticket. A single change needs none of this: one session, one branch, one pull request.

## The loop

1. The orchestrator picks issues labelled `ready-for-agent` and tells the owner the plan, one line per ticket. The owner approves the first wave; a wave is the set of tickets that run at once.
2. `/wave` opens one peer per ticket, each in its own folder.
3. The peer writes the code, checks it and opens a pull request that closes the issue.
4. A `pr-reviewer` answers MERGE or FIX FIRST. The peer fixes what it finds.
5. The orchestrator merges by rebase with CI green, and cleans up.

The next wave starts when every pull request of this one is merged.

## What can run together

- **One peer with a simulator, and one without.** The one without does work that `swift test` proves on the Mac: the domain, the database, a doc. Never start a second simulator: on 2026-12-30 two new ones starting together, beside an Android build, left the Mac without answering for most of a minute.
- Two tickets never share a module, `App/`, `project.yml` or a `Package.swift`. A schema change runs alone.
- A ticket is one small change that leaves the app working. If it has to grow, the peer stops and says so.

## Folders

- A peer works in its own copy of the repo, a git worktree in `../justchill-<name>`, and never in the owner's folder. `scripts/justchill-session` creates it from `origin/trunk`. The peer starts with `git switch -c <branch>`; `git checkout trunk` fails there, because the owner's folder has it.
- Nobody changes the state of a folder that another session uses. An unexpected branch may be somebody's work.

## Simulators

| Simulator | Whose |
|---|---|
| `iPhone 17` | The owner's. Agents never build for it, install on it or erase it |
| `justchill-agent` | The peer whose dispatch names it, one at a time |

- `JUSTCHILL_SIMULATOR=justchill-agent scripts/gate` runs the checks on that one. Without the variable, the scripts use the owner's.
- It is kept, not made for each ticket: a new simulator spends its first minutes preparing itself and takes half the Mac with it. If Xcode removes it, make it again: `xcrun simctl create justchill-agent "iPhone 17"`.
- Turn it off when you finish: `xcrun simctl shutdown justchill-agent`.
- What is typed in it stays there. A ticket that needs an empty app first runs `xcrun simctl uninstall justchill-agent com.emm.justchill`.

**One build at a time.** `scripts/build` and `scripts/gate` wait for their turn by themselves, and stop after 45 minutes counting the wait (exit code 124). So call them, never `xcodebuild` directly. `swift test` on the Mac takes no turn.

## What a dispatch says

- The issue, the branch, the folder, the simulator if it needs one, and which documents to read first. Not this one.
- The conditions of the issue are the contract.
- The tests of what it touches before each commit; `scripts/gate` green once, before the pull request. The peer without a simulator leaves that one to CI.
- For a screen: a picture of each changed state, compared with `.claude/rules/ui.md`.

  ```
  JUSTCHILL_SIMULATOR=justchill-agent scripts/build build -derivedDataPath build/DerivedData
  xcrun simctl install justchill-agent build/DerivedData/Build/Products/Debug-iphonesimulator/justchill.app
  xcrun simctl launch justchill-agent com.emm.justchill
  mkdir -p build/screenshots
  xcrun simctl io justchill-agent screenshot build/screenshots/<state>-<short sha>.png
  ```

  They stay in the peer's folder, which git ignores, and the pull request lists their names. The reviewer opens them there.
- Open the pull request with `Closes #<n>`, do not merge it, and send its address in one or two lines.

## Review

- A new `pr-reviewer` for each pull request, told the number, the issue and the peer's folder. Never what the peer or the orchestrator thinks of it: a reviewer who knows what to expect finds it.
- It reads; it does not build. CI does.
- Wait for CI in the background and with a limit. If the limit passes, say so instead of waiting more.

## Closing a ticket

1. The pull request is merged.
2. The peer turns the simulator off and leaves its folder clean.
3. The orchestrator checks that nobody uses the folder, then `git worktree remove <path>`, `git branch -D <branch>`, and closes the pane.
4. A decision on the domain or the architecture gets its ADR or its line in `CONTEXT.md`.

Nothing is left when `git worktree list` shows only the owner's folder and `justchill-agent` is off.
