# FeatureSettings

`Settings/` is Ajustes and `Privacy/` is Privacidad, both from `docs/product/settings.md`. `Accounts/` is "Con qué pagas" and its form, from `docs/product/accounts.md`.

- A row of Ajustes is not shown until the page behind it exists.
- Each row of Ajustes is read alone: one that fails says so in its second line, and a later failure says nothing.
- `AccountsContents` decides what the list shows. While a suggestion is marked as tapped, its Account stays out of the list, so that no suggestion moves.
- The form has its own model, `AccountFormModel`, and follows the ledger, because a Movement can arrive between a tap on "Borrar" and the write.
- What refuses a name or a delete is in `CoreDomain/Account/`. Here there are only its words.
