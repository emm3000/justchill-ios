# FeatureLoan

`Debts/` is Deudas, `PersonDebts/` is the page of a Person, `NewLoan/` is the pad of a new debt, `NewPayment/` the pad of a Payment, `EditLoan/` and `EditPayment/` the pages that change and delete them, and `PaymentRequest/` is "Pedirle la plata", all from `docs/product/debts.md`.

- The figures, the order and who is paid come from `LoanLedger` and `PersonLoans` in `CoreDomain`. Here there are only words and views.
- The words are plain values with tests: the two `FigureText+…` files, `LoanEventText`, `OtherDirectionText`, and the extensions of `PersonLoans` and `LoanName`. The two ways of each word, by direction, are in `LoanDirection+Words.swift`.
- `PersonDebtsModel` reads both directions at once and changes only which one it shows, so the other direction is never a second page.
- A later read that fails keeps what is on screen, unless it had no debts: then it is the same as a first read that failed.
- A pad shows and offers only what its phase allows, so nothing of a page that is still being read can be tapped.
- The pad that "Deshacer" brings back is given what was saved, and saves it under a new id with the hour it had. The app undoes it: a pad only answers with what it saved, and `SavedLoanText` says it.
- A choice that a pad and a page share is at the root: `InterestSheet`, `MethodSheet` and `OtherPersonForm`. What every page that edits has, also outside this module, is in `CoreUI/Editing/`.
- A page that edits keeps only what differs from the stored value, and works it out again with each read. `EditTry` is its last try: from the tap until the page is gone it keeps what was on screen, so its own save or delete is no news to it.
- `PaymentRequest` in `CoreDomain` says what the message counts, and `PaymentRequest+Text.swift` writes it.
- A screen starts `observe()` again each time `readAttempt` changes. `failedReads` and `answersGiven` go up with each one, so that one equal to the last is told too.
- No screen closes itself after a save or a delete: whoever gives it `onSaved` and `onDeleted` closes it there.
