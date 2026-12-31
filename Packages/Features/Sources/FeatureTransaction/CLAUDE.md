# FeatureTransaction

`Home/` is Inicio, from `docs/product/home.md`. `AmountPad/` is Anotar, from `docs/product/amount-pad.md`. `EditMovement/` is the page of a Movement, from `docs/product/edit-movement.md`. `Search/` is Buscar, from `docs/product/search.md`. `LimitPad/` is the pad of the Monthly limit, from `docs/product/monthly-limit.md`. `Split/` is Repartir, from `docs/product/split.md`. They are examples for the next screens.

- What two of them share is at the root, such as the choice of an Account. What the pads of a debt also need is in `CoreUI/Pad/`: the Amount as it is typed, the details, the line that asks, and the choices of a day and a note.
- The page of a new Category, the form of an Account and "Con qué pagas" are in `FeatureSettings`. `App` hands them to `AmountPadScreen` and `EditMovementScreen` as view builders, and what they open and close is state of these two. On the page of a Movement nothing else is opened through the tab's path while one of them is up.
- `LiveList` holds what was just created until a read brings it, so a late read drops no pick.
- `EditMovementModel` keeps only what differs from the stored Movement, in a `MovementChange`, and compares again with each read. So a change made elsewhere is never lost, and there is nothing to reset.
- A page that edits asks before leaving with `askingBeforeLeaving`, in `CoreUI/Editing/`, with the Amount, the rows and the bar of its page. It hides the system's back button meanwhile, because SwiftUI has no way to stop a pop. Its swipe goes with it, so the page has its own. `AnswerVoice`, there too, reads its answers aloud, and a sheet and a pushed page cover it alike.
- `SplitModel` keeps the people and the changed Shares, and `CoreDomain` works out the rest: `SplitShares` for what is shown and `Split` for what can be saved. `SplitLine` is the one line above the button, the first row that applies.
- Inicio follows the current Month until another is chosen. `HomeModel.show(_:)` changes it, and choosing the current one follows it again.
- `readRequest`, or `readAttempt` where only a new try can change it, says what to read. The screen starts `observe()` again when it changes: another Month or Filter, or another try after a failure.
- A later read that fails leaves what was read before. Inicio and Buscar say it with a notice, the page of a Movement and Repartir read again with the next thing the person does, and the pads say nothing.
- `dayStartedAt` is when a page opened or its day last changed. "Today" and the pad's order are read from it, so they change together at midnight.
- A nil `Category` is "sin categoría": the Movement is Uncategorized, or its Category was deleted. A nil `Account` in `EditedMovement` is one that was deleted.
- `MonthLedger` brings the limits with the Movements, so Inicio and the pad of the limit never show one without the other. `MonthlyLimitRepository` only writes for them.
- The card that offers a limit follows one rule, `MonthLedger.offersLimit`, in `CoreDomain`. "Ahora no" is in `UserDefaults`, through `LimitOfferStore`: it is a setting of the phone, so no copy carries it.
- The month line: `MonthLine` in `CoreDomain` has its days, its reference and its top. `CoreUI/MonthLine/` draws it: `MonthLineShape` says where each piece goes, and `MonthLineText` has its words, with what VoiceOver reads in `spokenText`.
- `SearchModel` reads one Filter at a time, and each answer says which Filter it is of, so what is on screen is never taken for the answer to something else. What was found, its order and its sums are `FoundMovements`, in `CoreDomain`.
- Every search reads the whole ledger inside the database's own read, away from the main actor. Ten thousand Movements take about 0.2 seconds in a debug build.
- The tests need a simulator: `JUSTCHILL_SIMULATOR=justchill-agent scripts/gate`.
- They wait with `Observations` on the model, never by sampling, and a one-minute `timeLimit` turns a missed change into a failure instead of a hang.
- `open()` and `readLikeTheScreen()`, in the tests, return the task that reads, and the test cancels it.
- A second model over the same `UnsavedMovementStore` stands for the app starting again.
- To hold a save half way, a test gives `InMemoryMovementRepository` a `writeGate` and finishes it.
- A save cancelled half way arrives as `DomainError.storageFailure`. The pad drops it when its task is cancelled, and keeps the Amount.
- What the pad holds is one value, `UnsavedMovement`. Each change writes it to a file and saving or closing deletes it, so a new field of the pad goes there and in `StoredMovement`.
- The pad that "Deshacer" brings back is an `UnsavedMovement` too. It is handed to `AmountPadModel` as `undone`, and the file only matters if the system closes the app.
- The rows of a Month come from the database in no order. `[ListedMovement].days` in `CoreDomain` sorts them.
- SwiftUI builds no accessibility tree for a unit test: a hold and a VoiceOver action are checked on the simulator.
