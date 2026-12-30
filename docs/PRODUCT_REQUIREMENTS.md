# PRODUCT REQUIREMENTS — scope limits and non-functional criteria

This doc does not describe what is built: `docs/product/` does that, one document per place. What is left are the two things the
code cannot show — **what is out of scope** and **which criteria judge what gets in**.

**The row ids in §1 are immutable**: ADRs amend this doc by citing them (ADR 001 → W-02 / W-03 /
W-11; ADR 009 → W-04, W-08; ADR 021 → W-02, W-03, W-05, W-11, W-13). Renumbering breaks those
references. The ids are shared with the Android app.

---

## 1. Won't have — explicitly out of scope

These are not built. If one moves into scope, the positioning is renegotiated first and the
decision is signed in an ADR.

| ID | Not built | Reason |
|---|---|---|
| W-01 | **Bank connection / bank sync** | The app is manual capture; bank sync drags in permissions, credentials and support that a one-person side project cannot sustain. |
| W-02 | **A server of our own** | The app sends nothing the person writes down. It leaves the phone only in a file they save, or inside the phone's own backup if they have it on. A copy in the cloud is undecided on iOS (ADR 021). |
| W-03 | **Accounts, sign-in** | Nothing needs one. |
| W-04 | **Shared multi-user ledgers (couples, teams)** | The product is individual. ADR 009 rests on this row: with one writer, copying row by row does not pay. |
| W-05 | **Budgets that block, notify or split by Category** | The app observes; it does not police. ADR 021 admits one optional limit for the whole month: it says how much is left, and it does not block, notify or scold. |
| W-06 | **Multiple currencies** | Soles only. |
| W-07 | **Financial education courses or lessons** | It is not a content app. |
| W-08 | **Daily push notifications / gamification / badges** | Anti-complexity. The app speaks when it is opened. |
| W-09 | **Premium subscription / paywall** | Free, no paywall. A wall over basic features betrays the positioning. |
| W-10 | **Ads** | No ads. The App Store privacy label declares no tracking, and the app never asks for App Tracking Transparency. |
| W-11 | **Sync between devices** | One phone, one ledger. Moving to another phone is a copy brought back whole. |
| W-12 | **OCR / automatic reading of Yape notifications** | The radical message (manual, 30 seconds) was chosen over the bold integration. |
| W-13 | **Recurring movements, scheduled charges** | A monthly template that still had to be confirmed by hand saved no time. Android removed it, and iOS never builds it. |

---

## 2. Non-functional criteria

| Area | Requirement |
|---|---|
| **Launch** | <3s first launch (cold), <1s warm, on a mid-range iPhone. |
| **Recording one movement** | <15s end to end for the regular user: Anotar, the Amount, the Category, whose tap saves. Any change that adds a tap to the main flow is rejected. |
| **First use** | The first movement is saved with nothing to create before: no Account, Category or limit. |
| **App size** | Download size target <15MB, hard limit 25MB. |
| **Minimum iOS** | iOS 27.0, set once as `deploymentTarget` in `project.yml` and repeated in each package's `platforms`. |
| **Language** | Spanish only. No English fallback, no language picker. |
| **Accessibility** | Dynamic Type without breakage, WCAG AA contrast, labels on interactive elements. Every screen works with VoiceOver; capture, undo and the month's summary are also checked by hand. |
| **Offline** | The app makes no network request at all. |
| **Persistence** | The local GRDB database is the single source of truth. A crash or a force quit loses no data. Every migration preserves the user's data. |
| **Battery** | No background work. |
| **Crashes** | Crash telemetry, if it is ever added, reports from Release builds only. Debug builds never report. |

---

## 3. Acceptance criterion

A feature gets in only if it meets **all** of this:

- It is not in §1.
- It saves the user time or gives them clarity. "It looks nice" and "every app has it" are not
  reasons.
- It does not slow down recording a movement.
- It is discoverable: it needs no onboarding or tutorial to be found.
- It asks for no user data the app does not need to work.
