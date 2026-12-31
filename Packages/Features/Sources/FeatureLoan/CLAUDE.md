# FeatureLoan

`Debts/` is Deudas, `PersonDebts/` is the page of a Person, `NewLoan/` is the pad of a new debt and `NewPayment/` the pad of a Payment, all from `docs/product/debts.md`.

- The figures, the order and who is paid come from `LoanLedger` and `PersonLoans` in `CoreDomain`. Here there are only words and views.
- The words are plain values with tests: the two `FigureText+…` files, `LoanEventText`, `OtherDirectionText`, and the extensions of `PersonLoans` and `LoanName`. The two ways of each word, by direction, are in `LoanDirection+Words.swift`.
- `PersonDebtsModel` reads both directions at once and changes only which one it shows, so the other direction is never a second page.
- A later read that fails keeps what is on screen, unless it had no debts: then it is the same as a first read that failed.
- A pad shows and offers only what its phase allows, so nothing of a page that is still being read can be tapped.
- The pad that "Deshacer" brings back is given what was saved, and saves it under a new id with the hour it had. The app undoes it: a pad only answers with what it saved, and `SavedLoanText` says it.
- The actions that delete or change a debt or a Payment are not shown until their pages exist.
