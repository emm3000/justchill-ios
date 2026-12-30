# Working with several sessions

How the owner runs several Claude Code sessions on this repo at once. The orchestrator reads this before it dispatches a ticket. Issues and pull requests as the board: ADR 013. This way of working: ADR 014.

A single change does not need any of this: one session, one branch, one pull request.

## The unit

One GitHub issue labelled `ready-for-agent`, with a short list of conditions that can be shown false. The open work is `gh issue list --label ready-for-agent`, never a list in a doc. Read an issue as `docs/agents/issue-tracker.md` says, comments included. A rule that outlives the issue goes to `.claude/rules/`; the story stays in git and in the issue. New issues come from the `ticket-writer` agent.

## The loop

```
1. The orchestrator scopes the issue and picks a row of the model table
2. /wave opens one peer per ticket: own worktree, own simulator, own branch, one PR that closes the issue
3. CI runs scripts/gate on the PR
4. A pr-reviewer subagent answers MERGE or FIX FIRST
5. The orchestrator merges, writes the log row and cleans up
```

## Who does what

- **The owner** approves the first wave of a session. After a wave is merged, the orchestrator starts the next one. A session is written with an `@` in chat (`@loans`), so it is not confused with a feature.
- **The orchestrator** dispatches, reads verdicts and merges. It reads one or two files to decide and delegates the rest. It tells the owner one or two lines, and asks only what is the owner's to decide. Merging a clean PR is not a question.
- **A peer** does one ticket and ends. It never gets a second one.

## Model and effort

- The table in `.claude/skills/wave/SKILL.md` gives one model and one effort for each kind of work. State both, with a one-line reason to leave the table. Pass `model` in every Agent call: without it, a default runs in silence.
- The orchestrator runs opus:medium. A session cannot see its own effort: the owner checks it with `/model`.
- Fable is for design decisions, an adversarial audit, and a peer that failed the same ticket twice.
- A bug with no known cause starts with `mattpocock-skills:diagnosing-bugs`. New behaviour uses `mattpocock-skills:tdd`. A decision on the domain uses `mattpocock-skills:domain-modeling`.

## Slices and waves

- One slice is one small PR that leaves the app working. More than two screens, or a migration and a screen, is more than one slice. Moving files is its own ticket.
- Two tickets run at once only when they touch different modules and neither shares `project.yml`, `App/` or a `Package.swift` with the other. A schema change runs alone.
- A wave starts when the one before it is merged. Check a finding from an audit against today's `trunk` before dispatching it.

## What a dispatch says

- The issue, the branch, the peer's **own** worktree and **own** simulator, and what to read first: the ADRs and rule files the ticket turns on. Not this file.
- *"The issue's conditions are the contract and win over any file list here; run every check before opening the PR."*
- The tests of what it touches before each commit, and `JUSTCHILL_SIMULATOR=<udid> scripts/gate` green once, before the PR.
- For any screen-touching ticket, a visual check on the peer's own simulator: build for it with `JUSTCHILL_SIMULATOR=<udid> scripts/build build -derivedDataPath build/DerivedData`, install with `xcrun simctl install <udid> build/DerivedData/Build/Products/Debug-iphonesimulator/justchill.app`, launch with `xcrun simctl launch <udid> com.emm.justchill`, screenshot every changed screen and state with `xcrun simctl io <udid> screenshot <file>`, and compare against `.claude/rules/ui.md`. Never `booted` as the device argument: more than one simulator is booted at a time. The dispatch overrides a ticket body that still names the owner's simulator. Publish the screenshots on a branch named `assets/<N>-visual-check`, with the PR head short SHA in every file name (`home-<sha>.png`), and link them in the PR body with `raw.githubusercontent.com` URLs; the `gh` CLI cannot attach images to a PR. Add the image files explicitly, never `git add -A`: `git checkout --orphan` leaves the previous branch's working files on disk, so a sweep drags the whole repo onto the assets branch. The assets branch is deleted when the cycle closes. Evidence a criterion turns on goes in the PR body in full, not summarised there and pasted to the orchestrator: the reviewer reads the PR. When a criterion is a measurement, such as a frame from the view hierarchy, quote the lines rather than the conclusion drawn from them.
- Keep the slice small. If it has to grow, stop and report.
- Open the PR with `Closes #N`, do not merge it, do not watch CI, and send the orchestrator the URL in one or two lines. The peer pushes its own branches without asking the owner. It never pushes `trunk`.

## Launching peers

- `/wave <issue numbers>` is the only entry point, whether the owner types it or the orchestrator invokes it for the next wave: it classifies each ticket with the skill table, states `@<name> #<n> <model>:<effort>` to the owner before booting (deviations from the table carry a one-line reason), runs `scripts/justchill-wave`, waits for the peers in `ListAgents` and dispatches. The skill lives in `.claude/skills/wave/SKILL.md`.
- `scripts/justchill-wave name:model:effort [...]` writes `~/.warp/tab_configs/justchill-wave.toml` with one pane per peer in a horizontal split and opens it with `open "warp://tab_config/justchill-wave"`. A Tab Config opens as a new tab in the active Warp window; Launch Configurations (`warp://launch/`) always open a new window, so they are not used.
- `scripts/justchill-session name model effort` creates the detached worktree `../justchill-<name>` from `origin/trunk` when missing, then runs `claude -n <name> --model <model> --effort <effort> --permission-mode bypassPermissions` inside it. The peer creates its ticket branch with `git switch -c`.

## Isolation: worktrees

- Every peer works in its own git worktree (`../justchill-<name>`, branched off `origin/trunk`), never in the owner's main checkout, which holds owner-only uncommitted files. All sessions open in the same folder by default, so a checkout there changes the branch under every other session.
- Each worktree generates its own `justchill.xcodeproj` and gets its own DerivedData folder, so two peers never share build products. Never open another session's worktree in Xcode.
- Before changing the state of any checkout, find out who is using it; an unexpected branch may be a live peer, not a leftover.
- Review and verification prompts are read-only on every existing checkout. If the gate must run on a branch, or a red/green check needs a source edit, use a throwaway worktree under the session scratchpad and remove it afterward.
- `git checkout trunk` fails inside a worktree while the primary worktree is already on `trunk`; use `git fetch` + `git switch -c <branch> origin/trunk` instead.
- Cleanup is part of closing the cycle, not a later chore (see Closing a ticket).

## Isolation: simulators

- The owner's `iPhone 17` on iOS 27.0 holds the dev app's data and is where the restore drill in `.claude/rules/grdb.md` runs. Never seed a database into it, never erase it, never recreate it, and never install a peer's build on it. `scripts/gate` without `JUSTCHILL_SIMULATOR` targets it by name, which is why a peer always sets the variable.
- Each peer creates its own simulator, one per session, the same device on the same runtime: `xcrun simctl create justchill-<name> "iPhone 17" "iOS27.0"` prints the udid, `xcrun simctl boot <udid>` starts it. Every `simctl` call and every build names that udid. Never two sessions on one simulator: two `xcodebuild test` runs on one device fight over the test runner, and an install lands on whatever the other session is showing. *Why: on 2026-09-18 four peers queued on the owner's emulator in the predecessor repo, then a second read-only instance failed because the first boot lacked the flag; the owner: one device per agent.*
- A peer's simulator carries no sample data: create what the screen needs through the app.
- The Xcode MCP bridge (`claude mcp add --transport stdio xcode -- xcrun mcpbridge`) is for the owner's interactive session only: it drives the Xcode GUI, which must be open, and it sees one workspace. Peers use `xcrun simctl` and `scripts/*`.
- When the review cycle closes, the peer shuts its own simulator down and deletes it with `xcrun simctl delete <udid>`, together with the worktree cleanup. Never `delete all` or `erase all` (both denied), never another session's udid. Several simulators plus several `xcodebuild` runs is where the Mac saturates: the orchestrator staggers the boots instead of queueing the checks.

## Review

- Every PR gets a new `pr-reviewer` subagent, with the model passed in the call. It is told the PR, the issue and what to look at. It is never told what the peer or the orchestrator thinks of it: a reviewer who knows what to expect finds it.
- It does not build and does not run the gate, because CI does. It reads the diff, the issue, `gh pr checks` and the screenshots, whose names must carry the SHA of the PR.
- Merging is by rebase, with CI green. A base behind `trunk` is not a defect. `gh pr merge <N> --rebase` when `gh pr view <N> --json mergeStateStatus` says CLEAN; `--auto` only while checks are pending.
- Waiting on CI has a limit and runs in the background: check first that the run exists for that SHA, then `gh run watch <id> --exit-status`. If the limit passes, report instead of waiting more.

## Closing a ticket

In this order:

1. The PR is merged.
2. The peer leaves its worktree clean, deletes its simulator and says so. It never runs git against the owner's checkout.
3. The orchestrator runs `git worktree remove <path>`, `git branch -D <branch>` and `git worktree prune`, deletes the assets branch, and closes the pane by its PID. If the peer is gone, it first makes sure no live session uses those files.
4. It adds a row to `docs/agents/dispatch-log.md`. The rows of a wave go in one commit, which the orchestrator pushes to `trunk` by itself when every unpushed commit is of that kind.
5. If the work decided something about the domain or the architecture, it files a small ticket for the ADR or `CONTEXT.md`.

The session is free when `git worktree list` and `xcrun simctl list devices` show nothing left behind.
