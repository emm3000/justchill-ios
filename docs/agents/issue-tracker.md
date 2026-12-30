# Issues

Work lives in GitHub Issues, repo `emm3000/justchill-ios`, through the `gh` CLI.

- **Read**: `gh issue view <n> --json title,labels,body,comments`. Never the short forms: without `--comments` the body comes alone, and with it, in a session with no terminal, the comments come alone. A correction to an old body lives in the comments.
- **Create**: `gh issue create --title "..." --body-file <file>`.
- **List**: `gh issue list --label ready-for-agent`.

Outside pull requests are not a source of work. "Publish to the issue tracker" in a skill means: create an issue.

## Labels

| Label | Means |
|---|---|
| `needs-triage` | Nobody has judged it yet |
| `needs-info` | Waiting for an answer |
| `ready-for-agent` | Complete enough for an agent to do alone |
| `ready-for-human` | Only a person can do it |
| `wontfix` | It will not be done |

## Words and decisions

One glossary, `CONTEXT.md`, and one folder of decisions, `docs/adr/`. Use the glossary's words in issues, tests and code. When a proposal goes against an ADR, say which one and why.
