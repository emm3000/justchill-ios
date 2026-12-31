# FeatureTransaction

`Home/` is Inicio, from `docs/product/home.md`. `AmountPad/` is Anotar, from `docs/product/amount-pad.md`. `EditMovement/` is the page of a Movement, from `docs/product/edit-movement.md`. They are examples for the next screens.

- What two of them share is at the root: the choices of Account, day and note, and `QuestionHeader` and `CloseButton`.
- `EditMovementModel` keeps only what differs from the stored Movement, in a `MovementChange`, and compares again with each read. So a change made elsewhere is never lost, and there is nothing to reset.
- The page hides the system's back button while there is something to ask, because SwiftUI has no way to stop a pop. Its swipe goes with it, so the page has its own.
- Inicio follows the current Month until another is chosen. `HomeModel.show(_:)` changes it, and choosing the current one follows it again.
- `HomeModel.readRequest` says what to read. The screen starts `observe()` again when it changes: a new Month, or another try after a failure.
- The tests need a simulator: `JUSTCHILL_SIMULATOR=justchill-agent scripts/gate`.
- They wait with `Observations` on the model, never by sampling, and a one-minute `timeLimit` turns a missed change into a failure instead of a hang.
- To hold a save half way, a test gives `InMemoryMovementRepository` a `writeGate` and finishes it.
- A save cancelled half way arrives as `DomainError.storageFailure`. The pad drops it when its task is cancelled, and keeps the Amount.
- What the pad holds is one value, `UnsavedMovement`. Each change writes it to a file and saving or closing deletes it, so a new field of the pad goes there and in `StoredMovement`.
- The pad that "Deshacer" brings back is an `UnsavedMovement` too. It is handed to `AmountPadModel` as `undone`, and the file only matters if the system closes the app.
- The rows of a Month come from the database in no order. `[ListedMovement].days` in `CoreDomain` sorts them.
- SwiftUI builds no accessibility tree for a unit test: a hold and a VoiceOver action are checked on the simulator.
