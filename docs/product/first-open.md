# The first open

## What it is for

One page, before anything else, that says what the app does and leaves the person one tap away from their first Spend. It asks for nothing: no name, no permission, no setting. It is also the door for whoever already has a copy.

## What the person sees

| | Text |
|---|---|
| The name | "JustChill" |
| Title | "Anota lo que gastas y relájate" |
| Under it | "Escribe cuánto fue, toca en qué, y listo." |
| Main action | "Anotar mi primer gasto" |
| Quiet action | "Ya tengo una copia" |
| At the foot | "Sin cuenta ni anuncios. Funciona sin internet." |

A drawing of the app's mark goes with them, only as decoration. With large text and no room, the drawing goes first and then the page scrolls. The two actions can always be reached.

There are no tabs, no Anotar and no Ajustes on it. It loads nothing the person waits for: until the app knows whether to show it, there is only the launch screen, never Inicio for an instant. If the database cannot be opened, the app says so as it does today, and there is no welcome.

## The rules

**When it shows.** Both at once:

1. The phone has no note that the welcome was seen.
2. The ledger is an Untouched ledger (`copies.md`).

With a ledger that is not untouched, the app notes it as seen and opens on Inicio: "Anotar mi primer gasto" would not be true. If the ledger opened but this could not be read, the welcome does not show, nothing is noted, and Inicio says what it could not read. (Different from Android on purpose: there only the note counts. The builds before this page left ledgers with Movements and no note.)

**What ends it.** Only these, and it never comes back:

| What | When it is noted as seen | Where the person lands |
|---|---|---|
| "Anotar mi primer gasto" | At the tap, before the pad opens | The pad of a Spend, with Inicio under it |
| A Restore that lands | Right after it | Inicio, with "Volvió tu copia del 15 de diciembre, con 5 movimientos y 2 deudas" |

- **Closing that pad without saving** lands on Inicio with nothing noted (`home.md`), not on the welcome. Saving in it is as always (`amount-pad.md`).
- A second quick tap on the action opens nothing more.
- **Closing the app on the welcome** ends nothing: it shows again on the next open.

**"Ya tengo una copia"** opens "Traer una copia" (`copies.md`) over the welcome, the same page as from Ajustes.

- Going back, closing the dialog of the files, a file that is refused or a Restore that fails leave the welcome under it, still not seen.
- With the ledger as the app creates it, the Restore asks nothing, except when a row of the file could not be read (`copies.md`).
- **If the app goes to the background** while it lands, the message waits for the person on Inicio. **If the app closes** right after it landed and before it was noted, the next open finds a ledger that is not untouched, and goes to Inicio. The message is not said again.
- A file with nothing but the seed leaves the ledger untouched. It is noted as seen all the same, because it landed.

**What it does not do.** It writes nothing in the ledger: the seed was written when the database was created. It asks for no permission.

## The note that it was seen

A yes or no in the settings of the app on the phone, outside the database. It is not in a copy and a Restore does not change it.

| What happens | What the next open shows |
|---|---|
| The app is updated | Inicio, if it was seen |
| The app is deleted and installed again | The welcome: the ledger and the note are both gone |
| A new phone is set up with the copy of the old one | Inicio: both come back together |
| Everything in the ledger is deleted by hand | Inicio |

## Worked examples

- New install → the welcome. "Anotar mi primer gasto", `18`, Comida → Inicio with "Guardaste S/ 18.00 en Comida". Open again → Inicio.
- New install, "Anotar mi primer gasto", and the pad is closed → Inicio with nothing noted. Open again → Inicio.
- New install, and the app is closed → the welcome again.
- "Anotar mi primer gasto", `18`, and the system closes the app → the pad with `18` comes back over Inicio (`amount-pad.md`).
- "Ya tengo una copia", and the example file of `copy-file.md` on 28 December 2026 → nothing is asked, and Inicio says "Volvió tu copia del 15 de diciembre, con 5 movimientos y 2 deudas".
- "Ya tengo una copia", and a photo is chosen → the refusal of `copies.md`. Going back → the welcome.
- A phone with an earlier build, 40 Movements and no note → Inicio, and the note is written.

## VoiceOver

- The title is a heading, and it is the first thing read after the name. The drawing is not read.
- "Anotar mi primer gasto" and "Ya tengo una copia" are read as they are written.
- When the pad closes, the focus is on Inicio.

## Left out

- **A tour, tips or questions** about who the person is.
- **Sign-in**: there are no accounts.
