---
paths:
  - "Packages/**/*.swift"
  - "Packages/**/Tests/**"
  - "project.yml"
---

# Tests

Swift Testing, with `@Test("a sentence that names the rule")`, `#expect` and `#require`. One UI test at most, later: open the app and record a movement.

## A good test

- It names one rule. A name with "and" is two tests.
- It checks what a caller sees: the value returned, the model's state, the row written. Never which private function ran.
- **It has failed once.** Break the rule, watch it go red, put it back. A test that nobody saw fail proves nothing.
- Its expected value comes from the rule, not from what the code prints today.
- It passes a hand-written fake from `CoreTesting`, a fixed `WallClock` and a fixed `TimeZone`. A fake that needs setting up in every test means the protocol is too wide.
- When it waits, it starts listening before it acts, and checks what arrived. It never sleeps.
- Names in a fixture say the role: `cashAccount`, not `account1`.

Not worth a test: what the compiler already enforces, a stored property, a state nobody can reach. Removing a test is said in the pull request, with the reason.
