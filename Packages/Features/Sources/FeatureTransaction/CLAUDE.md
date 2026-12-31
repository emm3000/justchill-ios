# FeatureTransaction

`AmountPad/` is Anotar, rebuilt for ADR 022 from `docs/product/amount-pad.md`: the example the next screens copy. The Month list (`Month*.swift` and `Components/`) is still the one of September. **#38 replaces it whole**; do not copy it.

- The tests need a simulator: `JUSTCHILL_SIMULATOR=justchill-agent scripts/gate`.
- They wait with `Observations` on the model, never by sampling, and a one-minute `timeLimit` turns a missed change into a failure instead of a hang.
- The Month list works out its Month once. Left open past midnight it shows the wrong one (#10).
- To hold a save half way, a test gives `InMemoryMovementRepository` an `addGate` and finishes it.
- A save cancelled half way arrives as `DomainError.storageFailure`. The pad drops it when its task is cancelled, and keeps the Amount.
- What the pad holds is one value, `UnsavedMovement`. Each change writes it to a file and saving or closing deletes it, so a new field of the pad goes there and in `StoredMovement`.
- The month's rows come from the database in no order. They are sorted in memory, ties by id.
- SwiftUI builds no accessibility tree for a unit test: a hold and a VoiceOver action are checked on the simulator.
