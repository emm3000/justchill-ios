---
description: Self-review pending changes against the repo rules
allowed-tools: Bash(git status:*) Bash(git diff:*) Bash(rg:*) Read Grep
disable-model-invocation: true
---

Review the pending changes, staged and not, against `CLAUDE.md` and the files in `.claude/rules/` that cover them. Start with `git status`, `git diff` and `git diff --cached`.

In this order:

1. **Readable.** The tree test on each new path, then the reader test on each new file (`principles.md`).
2. **In its place.** The checks in `architecture.md` print nothing. A rule about money or dates is in `CoreDomain`. A model exists only where there is something to manage.
3. **Native.** A system control where one exists. No colour outside the tokens. Spanish as tú.
4. **Safe with data.** No shipped migration edited. The proof in `grdb.md` is there. No ambient date or time zone.
5. **Proven.** Each new rule has a test that was seen red. `project.yml` lists each new test target.
6. **Clean.** No old path kept beside the new one, no unrelated change, no secret, no `justchill.xcodeproj`.

One line for each finding: `file:line`, the rule, the fix. If there are none, answer **"clean"**. Edit nothing in this turn.
