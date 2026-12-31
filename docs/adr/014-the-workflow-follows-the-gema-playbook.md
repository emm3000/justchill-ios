Ported from the Android repo on 2026-09-22; the decision stands for iOS.

# ADR 014 — The Claude workflow follows the Gema playbook

- **Status**: Accepted, trimmed on 2026-12-30: the dispatch log is one short table with no totals
  (`docs/agents/dispatch-log.md`), and agents share one simulator that is kept, instead of one per
  peer (`docs/agents/multi-session.md`)
- **Date**: 2026-09-17
- **Supersedes**: ADR 007 (entirely), ADR 013 point 3

ADR 007 fixed a way of working that the repo outgrew: an Opus reviewer on every unit, Haiku running
the gate, a main thread that never read raw output, a `## Gotchas` list in `CLAUDE.md` as the trap
list and line citations into a progress doc. ADR 013 point 3 then made review risk-tiered, with a
gate-only tier that shipped UI, docs and wiring unreviewed. The Gema repo runs the same writer and
reviewer loop on GitHub Issues with a simpler set of rules, and it has the dispatch history to back
them.

## Decision

The Claude workflow is Gema's playbook, adapted to this repo's packages, `trunk`, the
agents' simulator and the `justchill-*` scripts. `docs/agents/multi-session.md` is the procedure; the model
table in `.claude/skills/wave/SKILL.md` is the only place a model and effort per kind of work is
written.

- Every PR gets a fresh `pr-reviewer`. Mechanical slices (restyles, docs, renames) are reviewed by
  Sonnet medium; screens, logic, migrations, backup/restore, auth and the composition root by Opus
  high. Post-review fixes run Sonnet low. The orchestrator passes `model` on every Agent call.
- The orchestrator reads at most one or two files inline to decide and delegates the rest.
- Fable is used for design decisions only, never for reviews, implementation or doc checks.

## Consequences

ADR 007 is deleted; its evidence lives in git history. ADR 013 points 1 and 2 stand. A docs-only PR
costs a Sonnet review it did not cost under the gate-only tier, and a review model is chosen per PR
instead of fixed at Opus. When the playbook and this ADR disagree, the playbook is updated and this
ADR is amended in the same change.
