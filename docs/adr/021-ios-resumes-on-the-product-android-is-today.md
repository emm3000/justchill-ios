# ADR 021 — iOS resumes, on the product Android is today

- **Status**: Accepted
- **Date**: 2026-12-30
- **Deciders**: Edgardo Muñoz
- **Supersedes**: [ADR 020](020-build-order-and-the-android-handover.md);
  [ADR 017](017-the-app-is-a-spending-keypad.md), with [ADR 022](022-native-first-and-readable-without-ai.md)
- **Supersedes in part**: [ADR 009](009-backup-is-a-snapshot-not-row-replication.md) (where copies
  live, the account, the daily cycle, and the sync columns of its Decision 9)
- **Amends**: [ADR 010](010-loans-are-a-parallel-ledger.md) (a Loan gains a direction, and a Split
  writes Loans); [ADR 012](012-typed-form-input-dies-with-the-process.md) Decision 1 (the amount pad comes
  back); rows W-02, W-03, W-05, W-11 and W-13 of `docs/PRODUCT_REQUIREMENTS.md`

Android decisions are cited as "Android ADR NNN". The two repos number theirs apart since 018, so
Android's 021 is not this one.

## Context

This repo stopped on 2026-09-23, with an amount pad and a month screen. The Android app did not: it
went through more than a thousand commits, changed its home, its look and its data, and dropped a
feature. The plan in ADR 020 describes an app that no longer exists.

Android ADR 025, of 2026-12-24, says that iOS returns when ten people other than the author have used
the app four weeks in a row. **That condition is not met.** On 2026-12-30 the owner chose to continue
with iOS anyway. The reason that ADR gave still holds and is accepted as the cost: a second app makes
every experiment more expensive and does not show that anybody wants the first one.

## Decision

1. **The product is the one Android ships on 2026-12-30.** What it does and its rules come from there;
   how it looks and how it is built do not (ADR 022).

   | Area | What it is | Decided in |
   |---|---|---|
   | Home | "Inicio" answers how the Month is going, then lists its days | Android ADR 022, 028 |
   | Capture | "Anotar": the Amount, then the Category, whose tap saves | Android ADR 028 |
   | Undo | Saving from a pad and deleting offer "Deshacer" | Android ADR 028 |
   | Monthly limit | Optional, one for the whole Month; it informs and never blocks | Android ADR 029 |
   | Loans | Lent or borrowed, never netted; a Payment covers the oldest first | Android ADR 030 |
   | Split | A Spend paid for everyone becomes the user's Share and one Loan per Person | Android ADR 027 |
   | Report | "Resumen": the Month by Category and by Account | Android ADR 028 |
   | Recurring movements | Gone (row W-13) | Android ADR 023 |
   | Frequent combos, Savings rate, manifesto | Gone | Android ADR 028 |

2. **No server and no account.** Supabase and the sign-in never enter this repo. Android is leaving
   them for the person's Google Drive (its ADR 034, still an open pull request on this date).
3. **A cloud copy on iOS is undecided.** Until an ADR decides it, a copy is a file the user saves and
   picks through the system's file dialogs.
4. **The file is Android's: payload schema 6, plain JSON, no manifest.** iOS reads and writes that
   version and refuses any other with a `DomainError`. To convert an older file, open it and save it
   again in Android on an emulator or a spare phone, **never on the daily phone: opening a file there
   replaces its ledger**. Changing the format is a change in both apps.
5. **Restore replaces the ledger** in one database transaction and reports how many rows of each kind
   landed. It asks first, with figures, unless the ledger is untouched. Rows that could not be read are
   counted and said before anything is replaced, also over an untouched ledger.
6. **iOS keeps no recurring table.** The file has a section for it that no screen of either app reads.
   iOS ignores it on Restore and writes it empty on Export, so those old rows do not survive a trip
   through iOS: an Android phone that opens a file saved by iOS loses its own too. Only files saved by
   Android before that still hold them.
7. **Migration `v1` is rewritten once.** It carries the old seed, a recurring table and neither
   `monthly_limits` nor `loans.direction`. Only simulators have ever run it, and GRDB does not run a
   migration twice, so **the owner deletes the app from any simulator that has it, and loses what was
   typed there**. The new `v1` leaves out `userId` and `syncState`, which only a sync engine would read;
   `deletedAt` and text ids stay. From the first install on a phone, a shipped migration is never edited
   again (`.claude/rules/grdb.md`).
8. **No export of the owner's data enters git.** The repo is public; test files are synthetic.
9. **Android stays the daily driver**, and iOS is checked on the simulator, until the owner decides to
   install it on a phone.
10. **Whoever writes Swift does not open the Android repo.** Reading Kotlin and writing Swift ends in
    Kotlin with Swift syntax. What the app does is written first in `docs/product/`, one document per
    place, as behaviour, rules, texts and worked examples, with no class, file or layout from Android.
    One session reads Android and writes the document; the owner checks it; another session writes the
    Swift from it. A gap is closed in the document, never by looking at the Kotlin. Each document is
    written just before its step, and the Android ADRs in the table above are its sources.
11. **The amount pad survives the system closing the app.** People leave it to look up an amount in
    another app, and iOS may close ours meanwhile. Every other form still loses what was not saved.

## Amendment, 2026-12-31: the code first, the simulator once

The owner chose to write steps 1 to 8 on one branch with up to three sessions at a time, and to try the
app in the simulator once, when all of it is written.

- Decision 10: a second agent checks each document against Android, and the Swift starts. The owner reads
  the document when they can. The cost is accepted: a rule the owner corrects later is written twice.
- Build order: a step no longer waits for the one before it to reach `trunk`. It waits only for the code it uses.
- The cost of the second point: nobody sees the reference screens working before the others copy them.

## Build order

A step starts when the one before it is merged. Tickets are written per step, not all at once.

| Step | What | Done when |
|---|---|---|
| 1 | **Reference screens.** First a ticket that only moves and renames: the two packages, `Movement`, `WallClock`, `swift-format` and the import check in the gate. Then `v1` rewritten, alone, because the pad and Inicio read its seed. Then the pad. Then Inicio with the Month | Both screens follow ADR 022 and are the example every later screen copies |
| 2 | **Real data.** The file format written down, then Restore from a file and Export to a file | The owner's Android file opens on the simulator and its counts agree |
| 3 | Edit, delete and undo a movement; search | |
| 4 | Monthly limit and the month line | |
| 5 | Loans in both directions, Payments, then Split | |
| 6 | Resumen | |
| 7 | Ajustes: Accounts, Categories, copies | |
| 8 | First open, App Store texts and privacy | |
| — | Cloud copy | Needs its own ADR |

Issues #13 to #18 were written for ADR 020. They are closed or rewritten before step 1 is dispatched.

## Consequences

- A rule fixed in one app is fixed by hand in the other. The file format is the only contract.
- The code on `trunk` today implements ADR 017 and 018. Step 1 rebuilds it; nothing is adapted.
- The app sends nothing, but the phone's own backup, to iCloud or to a computer, includes the database
  when the person has it on. That is the system's default and it stays. Without it, losing the phone
  loses everything after the last saved file.

## Considered options

| Option | Why not |
|---|---|
| Wait for the ten users | The rule Android set; the owner decided otherwise on 2026-12-30 |
| Continue ADR 020 from #13 | It builds a home, a ranking and a file version Android already dropped |
| Bring back the Kotlin Multiplatform app (Android tag `kmp-ios-final`) | Two toolchains, Kotlin at the Swift border, and code an iOS reader cannot follow |
| Read schemas 1 to 5 too | Android already converts them; iOS would carry five dead formats |
