---
paths:
  - "App/**/*.swift"
  - "Packages/**/*.swift"
---

# Principles

One developer, one local app, no public API. When two of these collide, the higher one wins. A review finding names the test it fails; without a test it is taste, and taste is dropped.

## 1. Readable by a person with no AI

**The tree test.** Before opening a new file, look at its path only. Say what it holds and where the next one like it would go. Then open it. A wrong guess means the name or the place is wrong.

**The reader test.** Open the file alone, with no other file, issue or ADR. Say in one sentence what it does and why the app needs it. Mark every line you would delete as odd. If the sentence does not come, or an odd line has no reason in a name or in a test, the file is not done. Fix it in this order: delete the piece, make it simpler, name it better.

A finding names the line and the fix. The same problem in a file the change does not touch is another ticket.

## 2. Flat

A function reads top to bottom with the normal case at the left margin. Refusals leave first, with `guard`. No `else` after a branch that already left. A closed set is a `switch` with no `default`. When nesting hides the normal case, the inner part becomes a function with a name.

A function either does one step or calls named steps, not both.

## 3. YAGNI

Build for today's requirement. No protocol, option or layer for a second case that does not exist; the exceptions are a repository and `WallClock`, whose second implementation is the fake in the tests. This app once had a sync engine that ran ten minutes and was deleted (ADR 009).

**A rare case earns code only when** it touches stored data or something the person typed, or it crashes or traps them, or a person met it by hand. Otherwise tell the owner in one line and leave it.

**The brake:** when a fix needs a second exception to a rule, ask whether the rule should go.

## 4. KISS

The simplest thing that works. Clever wins nothing.

## 5. Wrong states cannot be built

- An id or an amount is a small struct, never a bare `String` or `Int`.
- States that exclude each other are one `enum`, never two booleans.
- A value that breaks a rule fails in its `init`. It is never built and checked later.
- What the database can guarantee, it guarantees (ADR 008).
- Two things with the same text are not the same thing. Identity is an id.

## 6. One source for each rule

DRY is about rules, not about shapes. The same due-date sum in two places is a defect. A domain value and a database record with the same fields are not: they change for different reasons. Repeat twice, extract on the third. Duplication costs less than the wrong abstraction.

## Rejected on sight

- `Utils`, `Helpers`, `Common`, `Manager`: names that say nothing. A function lives beside the type it serves.
- A silent fallback: a missing amount is a failure or a typed absence, never a zero that reads as data.
- Speed work with no measurement.
- Cleaning up unrelated files in the same change.
- A design pattern with no problem behind it.
