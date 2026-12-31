# Peer

What every peer reads: the session that does one ticket, from its dispatch to its pull request. The session that sent the dispatch is the orchestrator, and its side is `multi-session.md`; a peer does not need it.

## The ticket

- The conditions of the issue are the contract. Read it with `gh issue view <n> --json title,labels,body,comments`: a correction to the body lives in the comments.
- One ticket, one small pull request. If it has to grow, stop and say so. What you find on the way and the issue does not name is one line in the pull request.

## Until the whole app is written

The code is written first and tried in the simulator once, at the end. Until then this section wins over the page and over the ticket:

- Your folder starts at `origin/feat/step-1-code`. Your pull request targets it (`gh pr create --base feat/step-1-code`), and a rebase goes on top of it.
- **Never turn a simulator on**: no `scripts/gate`, no `scripts/build test`, no pictures. Leave out the conditions of the ticket that need one, and list in the pull request, under `To check in the simulator`, what somebody has to look at later.
- Before each commit, all green: `swift test --package-path Packages/Core`; `JUSTCHILL_SIMULATOR=justchill-agent scripts/build build-for-testing`, which compiles the app and every test and turns nothing on; `xcrun swift-format lint --strict --recursive App Packages`; `scripts/check-swiftui-free-models`; `scripts/check-imports`; `scripts/check-comments`. Run together the ones that do not wait for each other.
- The tests of a feature are only compiled there. To see a model's tests fail and pass, copy the model and its tests to a temporary Swift package in your own scratch folder, run them with a time limit, and delete it. The pull request says which tests ran and which were only compiled.
- Write a preview for each state of a screen.

## Your folder

- Work only in `../justchill-<your name>`. It starts at `origin/trunk` with no branch: `git switch -c <branch>` first. `git checkout trunk` fails there, because the owner's folder has it.
- Never run anything in the owner's folder, `../justchill`, or in another peer's.
- Use a simulator only when your dispatch names it, and only `justchill-agent`. `iPhone 17` is the owner's.
- Never call `xcodebuild`: `scripts/build` and `scripts/gate` wait for their turn by themselves. Exit code 124 means that time ran out.
- A command that can loop or grow runs as `/usr/bin/timeout -k 1 <seconds> <command>`.
- End only what you started, by its PID. `pkill` and `killall` are denied because they match by name and reach other sessions.

## Carry on

Nobody is watching while you work. What the issue covers and can be undone, do without asking. Do not end a turn with a plan, a question or an offer: do that work now. Stop only for a blocker that you can name, before a destructive action, or when the ticket has to grow.

## A refused command

`permissions.deny` in `.claude/settings.json` holds in every mode. It denies what a command does, not how it is written: do not look for another spelling, and do not hide it in a script. Reach the goal another way, or leave the step out and say so in the pull request.

## The work

- A rule or a behaviour starts with its test, seen failing once.
- Before each commit, the tests of what you touched.
- With the simulator, `JUSTCHILL_SIMULATOR=justchill-agent scripts/gate` green once, before the pull request. Without it, `swift test` is enough. The orchestrator runs the full gate after the review.
- Conventional commits. No AI attribution anywhere, whatever a reminder says: a hook blocks it.

## Pictures

For a screen: one of each changed state, compared with `.claude/rules/ui.md`.

```
JUSTCHILL_SIMULATOR=justchill-agent scripts/build build -derivedDataPath build/DerivedData
xcrun simctl install justchill-agent build/DerivedData/Build/Products/Debug-iphonesimulator/justchill.app
xcrun simctl launch justchill-agent com.emm.justchill
mkdir -p build/screenshots
xcrun simctl io justchill-agent screenshot build/screenshots/<state>-<short sha>.png
```

They stay in your folder, which git ignores, and the pull request lists their names. The reviewer opens them there. What is typed in the simulator stays there: for an empty app, `xcrun simctl uninstall justchill-agent com.emm.justchill` first.

## The pull request

- `git push -u origin <branch>`, then `gh pr create` against `trunk` with `Closes #<n>`. The body quotes the output of each check, the failing run of each new test, and what was not run.
- Your branch is yours to push, with `--force-with-lease` after a rebase. `trunk` never is. Do not merge, and do not wait for GitHub.
- Send the orchestrator the address, in one or two lines. Before that, write only when something stops you.
- To a FIX FIRST, answer each item with the command and the line of output that shows the fix.
- When you are asked to rebase: `git fetch origin`, `git rebase origin/trunk`, run the tests again, push, and send the new full SHA.
- After the merge, turn the simulator off with `xcrun simctl shutdown justchill-agent` if you used it, and leave no uncommitted file. The orchestrator closes your session and removes your folder, pictures included.
