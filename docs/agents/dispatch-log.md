# Dispatch log

How each pull request came out of its first review, by row of the table in `.claude/skills/wave/SKILL.md`. It answers one question: does a row need a stronger model?

When the first review says FIX FIRST, the row gets a cause:

- `checklist`: something written was missed. The model was fine: improve the dispatch or add a check.
- `spec`: the issue was wrong or thin.
- `judgment`: the model took a wrong decision.

**The rule.** Two `judgment` in one row of the table raise that row one step. Change the table, and add a dated line under Changes that says why.

Model:effort is what ran. When the log passes about 40 rows, the oldest go. The first waves of ADR 021, #43, #46 and #47, were not recorded.

| PR | Issue | Row | Model:effort | First review | Cause |
|---|---|---|---|---|---|
| #6 | #2 | 3 | opus:medium | MERGE | — |
| #7 | #3 | 3 | opus:medium | MERGE | — |
| #8 | #4 | 4 | opus:high | MERGE | — |
| #9 | #5 | 4 | opus:high | MERGE | — |
| #19 | #12 | 2 | sonnet:medium | FIX FIRST | judgment |
| #20 | #11 | 3 | opus:medium | FIX FIRST | checklist |
| #48 | #30 | 2 | sonnet:medium | MERGE | — |
| #49 | #31 | 2 | sonnet:medium | FIX FIRST | checklist |
| #50 | #32 | 4 | opus:high | FIX FIRST | checklist |
| #51 | #34 | 2 | sonnet:medium | FIX FIRST | checklist |
| #52 | #33 | 2 | sonnet:medium | MERGE | — |
| #53 | #36 | 2 | sonnet:medium | MERGE | — |

## Changes

- 2026-12-30: the table was rebuilt after #20. #19 still counts as the first `judgment` of row 2.
