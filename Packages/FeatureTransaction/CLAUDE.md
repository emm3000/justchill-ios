# FeatureTransaction

The amount pad and the month list, as built in September for ADR 017. **Step 1 of ADR 021 replaces this package whole**; do not copy it. What follows is only what the rebuild should not learn twice.

- The tests need a simulator: `xcodebuild test -scheme FeatureTransaction -destination id=<udid>` from this folder, or `scripts/gate`.
- They wait with `Observations` on the model, never by sampling, and a one-minute `timeLimit` turns a missed change into a failure instead of a hang. `AmountPadMonthSpendTests.monthSpendFollowsSave` is flaky on a new simulator (#21).
- The pad works out the Month once. Left open past midnight it shows the wrong one (#10).
- A digit that would overflow `Int64` cents, a third decimal and a second separator are ignored.
- A second save while one runs is ignored, so a double tap records one movement.
- A save cancelled half way arrives as `DomainError.storageFailure`. The model drops it when its task is cancelled, and keeps the Amount.
- SwiftUI has its own `Transaction`: until the rename, write `CoreDomain.Transaction`.
- The month's rows come from the database in no order. They are sorted in memory, ties by id.
