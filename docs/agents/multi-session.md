# Working with several sessions

How the owner runs more than one Claude Code session on this repo. The session that starts the others is the **orchestrator**, and this is its guide; each of the others is a **peer**, does one ticket, and reads `peer.md`. A single change needs none of this: one session, one branch, one pull request.

**Three peers at once is the maximum, and two when one of them has the simulator.** `scripts/justchill-wave` refuses a fourth.

## The loop

1. The orchestrator picks issues labelled `ready-for-agent` and tells the owner the plan, one line per ticket. The owner approves the first wave; a wave is the set of tickets that run at once.
2. `/wave` opens one peer per ticket, each in its own folder.
3. The peer writes the code, checks it and opens a pull request that closes the issue.
4. A `pr-reviewer` answers MERGE or FIX FIRST. The peer fixes what it finds.
5. After a MERGE, the orchestrator runs the gate on that commit, merges it and closes the peer.

When every pull request of this one is merged, the orchestrator starts the next wave by itself. Merging a clean pull request is normal practice, not a question. Tell the owner one or two lines, and ask only what is theirs to decide.

## What can run together

- **One peer with a simulator, and one without.** The one without does work that `swift test` proves on the Mac: the domain, the database, a doc. Never start a second simulator: on 2026-12-30 two new ones starting together, beside an Android build, left the Mac without answering for most of a minute.
- Two tickets never share a module, `App/`, `project.yml` or a `Package.swift`. A schema change runs alone.
- A ticket is one small change that leaves the app working.

## Peers live in herdr

- `scripts/justchill-wave` runs from a session inside herdr and opens the peers there, in a tab of the same workspace, without taking the focus. Outside herdr it refuses.
- A peer works in its own copy of the repo, a git worktree in `../justchill-<name>`, and never in the owner's folder. The script makes it from `origin/trunk`.
- Before writing to a peer that went quiet, look at it: `herdr agent get <name>` and `herdr agent read <name>`. `blocked` means that it is asking something: show it to the owner, never answer for them.
- A peer that goes idle with no pull request and no named blocker gets one message with the conditions still open. After three, tell the owner.
- Nobody changes the state of a folder that another session uses. An unexpected branch may be somebody's work.

## Simulators

| Simulator | Whose |
|---|---|
| `iPhone 17` | The owner's. Agents never build for it, install on it or erase it |
| `justchill-agent` | The peer whose dispatch names it, and the gate before a merge. One at a time |

- Before the gate, make sure that the peer with the simulator is not taking pictures.
- It is kept, not made for each ticket: a new simulator spends its first minutes preparing itself and takes half the Mac with it. If Xcode removes it, make it again: `xcrun simctl create justchill-agent "iPhone 17"`. Agents cannot erase or delete a simulator: a broken one is for the owner to delete first.
- Turn it off when nobody uses it: `xcrun simctl shutdown justchill-agent`.

**One build at a time.** `scripts/build` and `scripts/gate` wait for their turn by themselves, and stop after 45 minutes counting the wait (exit code 124). So call them, never `xcodebuild` directly. `swift test` on the Mac takes no turn.

## What a dispatch says

`peer.md` holds for every ticket, so a dispatch does not repeat it. It says:

- The issue, the branch, the folder, and the simulator if it needs one.
- What to read first: `docs/agents/peer.md`, then the documents this ticket turns on. Not this one.
- What this ticket needs beyond that: the extra instruction of its row in `/wave`, or a known problem in a file it will copy from.

## Review

- A new `pr-reviewer` for each pull request, told the number, the issue and the peer's folder. Never what the peer or the orchestrator thinks of it: a reviewer who knows what to expect finds it.
- Every Agent call passes `model` and `effort` from the table in `/wave`: without them the reviewer runs at its own opus:high.
- It reads; it does not build. It answers with the full SHA it read, and only that commit can be merged.
- FIX FIRST: send the peer the blocking items as they are, and nothing else.

## Gate and merge

```
scripts/justchill-local-gate <peer>
scripts/justchill-merge <pull request> <full SHA the reviewer read>
```

- **The gate on this Mac decides.** The first command runs `scripts/gate` on `justchill-agent`, in the peer's folder, and posts the result on that commit as the status `local-gate`. The folder must be clean, pushed and on top of the current `origin/trunk`. A gate that was killed or ran out of time posts nothing. Run it in the background; it ends within 50 minutes.
- The second refuses unless the pull request is open, targets `trunk`, is at the SHA that was reviewed, contains the current `origin/trunk`, and has `local-gate` in success.
- **Only documents:** a pull request that changes nothing but `.md` files needs no `local-gate`. The rest still holds.
- **When `trunk` moved**, the peer rebases. That is a new commit: tell a new `pr-reviewer` the SHA already reviewed, so that it only compares the two, and run the gate again. So review both peers, merge one, then rebase the other.
- A red gate goes back to the peer with the lines that failed.
- Nothing waits for GitHub on a pull request. Its run on `trunk` after the merge is the second check: a red one becomes a ticket.
- A pull request with no peer, such as Dependabot's: `git worktree add ../justchill-<name> <its branch>`, and then the same commands with that name.

## Closing a ticket

1. `scripts/justchill-wave-close <peer>` ends the session, closes its pane, and removes its folder, its Xcode build and its branch, here and on GitHub. It refuses, and removes nothing, when there is uncommitted work or a commit no merged pull request carries. Never do it by hand to get past a refusal: settle what it names and run it again.
2. `scripts/justchill-orphans` reports what is left: folders with no session, branches gone on GitHub, processes in folders that are gone, and `justchill-agent` still on. It removes nothing. Before ending or removing what it names, find out whose it is: a subagent works in a folder without a session there.
3. A decision on the domain or the architecture gets its ADR or its line in `CONTEXT.md`.
4. Each merged pull request gets its row in `dispatch-log.md`. One pull request of documents per wave carries them, and it needs no `pr-reviewer`. Before the next wave, apply the log's rule.

The wave is closed when it says `orphans: none`.
