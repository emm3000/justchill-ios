# FeatureSettings

`Settings/` is Ajustes and `Privacy/` is Privacidad, both from `docs/product/settings.md`. `Accounts/` is "Con qué pagas" and its form, from `docs/product/accounts.md`. `Categories/` is the list, the page of a Category, new or not, and deleting, from `docs/product/categories.md`. `Copies/` is saving a copy, `Export/`, and bringing one back, `Restore/`, from `docs/product/copies.md`.

- A row of Ajustes is not shown until the page behind it exists.
- Each row of Ajustes is read alone: one that fails says so in its second line, and a later failure says nothing.
- `AccountsContents` decides what the list shows. While a suggestion is marked as tapped, its Account stays out of the list, so that no suggestion moves.
- The taps on the suggested Accounts follow one rule here and on the pad, `SuggestionTaps`, in `CoreUI/Suggestions/` with `SuggestionsSection`.
- `AccountsModel.accountToPick` says when a page opened from a Movement closes, and with which Account.
- The form has its own model, `AccountFormModel`, and follows the ledger, because a Movement can arrive between a tap on "Borrar" and the write.
- What the forms share is at the root: `LastTry`, `AnswerLine`, `SaveBar` and `CountedRow`. So are `SettingsRow` and `readingAloud`, which the pages share.
- `CategoryFormModel` keeps only what the person touched, in `TouchedValues`, so a change made elsewhere is taken for the rest. What the page shows comes from its `phase`.
- Its own delete reaches the page while it leaves. `phase` shows it as gone only when nothing is being written.
- The question before deleting a Category is a sheet, because the system's dialog closes with any tap.
- What refuses a name or a delete is in `CoreDomain/Account/` and `CoreDomain/Category/`. Here there are only its words.
- `ExportModel` lives as long as the app, in `AppContainer`: a copy goes on being made when Ajustes is left, and its failure waits there. It makes one file at a time, for the `CopiesPage` that asked: Ajustes can stay under "Traer una copia", which also opens from Inicio and from the welcome, so a dialog, an answer or a page that leaves is always of one of the two.
- `RestoreModel` lives as long as the app too, so that a second file waits when the page is opened again. It only writes with the ledger that the question shows, `RestoreQuestion.phone`. When the phone holds another one, the database refuses and the question opens again with it. Never try again alone.
- The system opens no dialog from under a sheet, nor while one closes. That is what `isSheetGone` waits for.
- The feature sees no file: `SnapshotFiles` makes and reads them, and `CoreSnapshot` has the real one.
- A screen starts `observe()` again each time `readAttempt` changes. `answersGiven` goes up with each answer, so that one equal to the last is read aloud too.
- No form or page closes itself after it wrote: whoever gives it `onAdded`, `onCreated`, `onSaved`, `onDeleted`, `onFinished` or `onRestored` closes it there. `onRestored` has to leave every page, because the whole ledger is another one. `onCopySaved` comes when a copy was saved after its question was closed, and only has to say it.
- If a note of `PrivacyScreen` stops being true, `docs/product/settings.md` says what changes with it.
