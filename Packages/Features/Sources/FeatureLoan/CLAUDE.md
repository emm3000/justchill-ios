# FeatureLoan

`Debts/` is Deudas and `PersonDebts/` is the page of a Person, both from `docs/product/debts.md`.

- The figures, the order and who is paid come from `LoanLedger` and `PersonLoans` in `CoreDomain`. Here there are only words and views.
- The words are plain values with tests: the two `FigureText+…` files, `LoanEventText`, `OtherDirectionText`, and the extensions of `PersonLoans` and `LoanName`. The two ways of each word, by direction, are in `LoanDirection+Words.swift`.
- `PersonDebtsModel` reads both directions at once and changes only which one it shows, so the other direction is never a second page.
- A later read that fails keeps what is on screen, unless it had no debts: then it is the same as a first read that failed.
- The actions of these pages are not shown until their pads and pages exist.
