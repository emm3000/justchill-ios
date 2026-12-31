# Con qué pagas, the Accounts

## What it is for

The list of what the person pays with, and where money comes in: Efectivo, Yape, a bank, a card. It is there to say with what each Movement was paid, never to show how much there is: the app cannot know a balance.

## What the person sees

**The page "Con qué pagas"**, from top to bottom:

- "JustChill anota con qué pagaste. No ve tus saldos ni entra a tu banco."
- One row for each live Account: the icon of its type, its name, and how many Movements it has: "214 movimientos", "1 movimiento" or "Sin movimientos".
- "Agregar con un toque", with the suggested ones that are missing, and "Otra".
- "Recién agregadas", only after adding one with a tap: the same rows, for those.

| State | What is shown |
|---|---|
| Loading | The title only. An indicator appears if the wait is noticeable, as in `home.md` |
| No Account, which only a copy without them can leave | "¿Con qué pagas?", "Agrega al menos una para poder anotar. JustChill no ve tus saldos ni entra a tu banco.", and the suggested ones |
| The same, after adding one with a tap | The text is "Listo, ya puedes anotar con qué pagaste. JustChill no ve tus saldos ni entra a tu banco." The suggested ones stay where they are, and there is no "Recién agregadas" |
| Could not be read | "No pudimos leer con qué pagas", "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla." and "Reintentar". No suggestions: nobody knows which ones are missing |
| Read before with some Account, and now it fails | The rows stay. Above them: "Puede que falte lo último", "No pudimos volver a leer con qué pagas." and "Reintentar" |
| Read before with none, and now it fails | "Could not be read", as in `categories.md`. (Android keeps the empty page and says nothing) |

Coming back to the page after a failure also reads again. With rows on screen, they and the notice stay until the answer comes.

**The types**, in this order wherever they are chosen:

| Type | Name | Symbol |
|---|---|---|
| `Cash` | "Efectivo" | `banknote.fill` |
| `Bank` | "Banco" | `building.columns.fill` |
| `CreditCard` | "Tarjeta" | `creditcard.fill` |
| `Wallet` | "Billetera" | `smartphone` |
| `Investment` | "Inversión" | `chart.line.uptrend.xyaxis` |

These symbols are the same on the pad, on the page of a Movement and in Resumen. The generic icon that `report.md` gives to a deleted Account is `wallet.bifold.fill`. How they were checked is in `categories.md`. An Account has no colour, and no mark of a bank or a wallet is ever drawn.

## Adding one

**With a tap.** The suggested ones, in this order, without those whose name is already taken:

| Name | Type |
|---|---|
| "Efectivo" | `Cash` |
| "Yape", "Plin" | `Wallet` |
| "Tarjeta de crédito" | `CreditCard` |
| "BCP", "Interbank", "BBVA", "Scotiabank" | `Bank` |

- One tap creates it, with that name and type. Nothing else is asked.
- **No suggestion moves.** The one that was tapped stays in its place, marked and disabled, and its Account appears under them, in "Recién agregadas". Two different ones can be tapped at once, and both are added. A second tap on the same one does nothing.
- They join the list, and leave the suggestions, the next time the page opens, or when an Account is saved or deleted in the form.
- If it fails, "No se agregó. Prueba otra vez" takes the place of "Agregar con un toque" until the next tap on a suggestion or until the form opens. The suggestion can be tapped again.
- If the name was taken meanwhile, nothing is added and nothing is said: it is already there.

**"Otra"** opens the form.

## The form

One sheet to add an Account or to change one. A tap on a row opens it with that Account.

| | New | Existing |
|---|---|---|
| Title | "¿Con qué más pagas?" | Its name, as stored |
| "Nombre" | Empty, with the example "Caja Arequipa" | Its name |
| Type | "Banco" | Its type |
| Main action | "Agregar", always enabled | "Guardar cambios", enabled only with a change |
| Delete | None | "Borrar BCP", or the line that says why not |

- **A change** is another name, leaving out the spaces at the ends, or another type. Putting it back by hand is no change.
- **Saving** closes the form, with no message: the list shows it.
- **Closing the form** in any other way asks nothing and loses what was typed.
- **While it saves or deletes** the form cannot be closed and nothing in it can be tapped. The first tap wins.

What is said under the name, or over the main action when it is not about the name:

| When | Text | Where |
|---|---|---|
| Saved with no name, or with only spaces | "Escribe un nombre" | Under the name |
| Another live Account has that name | "Ya tienes una con ese nombre" | Under the name |
| A letter that does not fit | "Caben 30 caracteres. Lo último no entró." | Under the name |
| It could not be added | "No se agregó. Prueba otra vez" | Over the action |
| It could not be changed | "No se guardó. Prueba otra vez" | Over the action |
| It could not be deleted | "No se borró. Prueba otra vez" | Over the action |
| The Account being changed is no longer there | "Esta cuenta ya no está" (new) | Over the action |

All are in the failure tone and read aloud. They leave when the name changes or with the next try. What was typed stays. (Different from Android on purpose: there the three failures say "Hubo un problema guardando tu data", and the last case "No encontré eso".)

## The rules

**The name.** Spaces at its ends are removed on saving, and the rest is kept as typed: the keyboard does not correct it. Up to 30 characters, counting those spaces while typing. What would pass it is refused whole, and the field stays as it was. A longer name, which only a copy brings, stays as it is: it can be shortened little by little, and the type can be changed without touching it.

**No two alike.** Two live Accounts cannot share a name, ignoring case and accents but not ñ, the rule that `amount-pad.md` has for Categories. (Different from Android on purpose: there accents make another name, but only in Accounts.) A deleted Account does not count, and its name can be used again: it makes a new Account, and does not bring the old one back.

**Keeping its own name is always allowed**, also with other capitals or accents, and also when a copy brought two alike. So the type of either can still be changed. (Different from Android on purpose: there, with two alike, only the name exactly as stored is kept, and changing its capitals is refused.)

**The type** changes only the icon. No rule and no figure looks at it.

**The order** is that of creation, everywhere; on a tie, by id, ascending. Changing an Account does not move it. (Android leaves the order to the database.)

**The count** is of the live Movements of the Account, of both types and of every Month. Thousands have a comma: "1,399 movimientos".

**Deleting.** The first row that applies:

| When | What the form shows |
|---|---|
| It is the only live Account | "No se puede borrar: es la única que tienes. Agrega otra antes." |
| It has one live Movement | "No se puede borrar: 1 movimiento dice que pagaste con BCP." |
| It has more | "No se puede borrar: 214 movimientos dicen que pagaste con Yape." |
| Otherwise | "Borrar BCP", marked as destructive |

- It asks nothing and has no "Deshacer": no Movement uses it, so nothing is lost. It closes the form and says nothing.
- A Movement that was deleted does not stop it, and neither does a Loan or a Payment: they name no Account.
- The line and the button follow the ledger. If a Movement or another delete arrives between the tap and the write, nothing is deleted, and the line that applies takes the place of the button. It is read aloud.
- Undoing afterwards the delete of a Movement that named it is refused, as `undo.md` says.

**An Account that is deleted while the pad has it picked** gives way to the next one: `amount-pad.md`, "Defaults".

## From the pad and from the page of a Movement

| Where | What | What it does |
|---|---|---|
| The pad, in the choice of the Account | "Agregar con un toque" | As `amount-pad.md` says: one tap creates it, picks it and closes the choice. From that tap until the choice is gone, other taps on them do nothing, unless it was not added |
| | "Otra" | Closes the choice and opens the form for a new one. "Agregar" returns to the pad with it picked |
| The page of a Movement, in the choice of the Account | "Agregar otra cuenta" | Closes the choice and opens the page "Con qué pagas" over it. Adding one there, with a tap or with the form, closes the page and picks it |

- **Picking is not saving.** The pad still waits for a Category, and the page of the Movement for "Guardar cambios".
- Leaving without adding returns to the pad or to the page of the Movement, as it was, and not to the choice.
- What was added stays, also if the Movement is never saved.
- Everything else on the page opened from a Movement works as from Ajustes: changing or deleting an Account there does not close it.
- With two quick taps the page closes once, after both were added, and the last one added is picked. If either fails, the page stays to say it, and nothing is picked.

(Android's "Otra" on the pad opens the whole page first, with the suggestions just seen. Here it goes straight to the form, on purpose.)

**With no Account at all** the pad saves nothing and says "Crea una cuenta primero". Its detail reads "Crear cuenta" and opens the same choice, with no Account in it, "Agregar con un toque" and "Otra". (Different from Android on purpose: there it opens the whole page.)

**If the system closes the app** with the form open, what was typed there is lost (ADR 012). The pad under it comes back, as `amount-pad.md` says.

## What is stored

An Account is a row of `accounts`. Each action is one database transaction; if any part fails, nothing changes:

| Action | Inside the transaction |
|---|---|
| Add | Read the live Accounts; with the name taken, refuse. Write a new row with a new random id, the name without spaces at its ends, the type, `currency` `PEN`, and the same time in `createdAt` and `updatedAt` |
| Change | Read the live row; with none, it is no longer there. Unless the new name is its own, ignoring case and accents, read the others; with the name taken, refuse. Write `name`, `type` and `updatedAt` |
| Delete | Read the live Accounts; with only this one, refuse. Count the live Movements that name it; with any, refuse. Write `deletedAt` and `updatedAt`, with the same time. If it was already deleted, write nothing and close the form as if it had been deleted now |

(Android checks the name and counts the Movements before the write, in separate steps. Here nothing can slip in between.)

## Worked examples

The ledger has Efectivo (141 Movements), Yape (214) and BCP (none), created in that order.

**The list and adding**

- The rows → "Efectivo", "141 movimientos"; "Yape", "214 movimientos"; "BCP", "Sin movimientos". Suggested: Plin, Tarjeta de crédito, Interbank, BBVA, Scotiabank, and "Otra".
- Tap on Plin → Plin stays in its place, marked. "Recién agregadas": "Plin", "Sin movimientos". On opening the page again → Plin is the fourth row, and is not suggested.
- Quick taps on Plin and BBVA → both added. Two quick taps on Plin → one Plin.
- The database cannot write, tap on Plin → "No se agregó. Prueba otra vez". Another tap, and now it can → added, and "Agregar con un toque" is back.
- An Account called "yape" → Yape is not suggested.

**The form**

- "Otra", "Agregar" with nothing typed → "Escribe un nombre". Then `C` → the text leaves.
- "  Caja Arequipa " → "Caja Arequipa", a Banco.
- "YAPE" or "Yapé" → "Ya tienes una con ese nombre". With "Año" stored, "Ano" is free.
- 30 letters → fit. One more → refused, "Caben 30 caracteres. Lo último no entró." The 30 stay.
- A name of 40 letters from a copy → opens whole. Its type can be changed. One letter less → 39, accepted. One more → refused.
- BCP opened → "Guardar cambios" disabled. Type to Tarjeta → enabled. Back to Banco → disabled. "BCP " → disabled.
- "Yape" to "YAPE" on its own row → saved.
- Two called "Yape", from a copy: one changes only its type, or its name to "YAPE" → saved. BCP to "Yape" → "Ya tienes una con ese nombre".
- Something typed, and the form is closed → nothing is asked and nothing is saved.

**Deleting**

- BCP → "Borrar BCP". One tap → gone, with no question and no message.
- Yape → "No se puede borrar: 214 movimientos dicen que pagaste con Yape."
- Only Efectivo is left, with 141 Movements → "No se puede borrar: es la única que tienes. Agrega otra antes."
- BCP had one Movement, and it was deleted → "Borrar BCP". After deleting BCP, there is nothing to undo.

**From another place**

- Pad with S/ 18.00, Account, "Otra", "Caja Arequipa", "Agregar" → the pad with S/ 18.00 and "Con qué: Caja Arequipa". Then a tap on Comida saves.
- The page of a Movement paid with Yape, "Agregar otra cuenta", tap on Plin → the page of the Movement, with Plin and "Guardar cambios". Going back and "Salir sin guardar" → the Movement is still paid with Yape, and Plin exists.

## VoiceOver

- A row is one stop, "Yape, 214 movimientos", and its action is "Cambiar Yape".
- "Agregar Plin", "Agregar otra". One just added: "Plin, ya agregada".
- "Agregar con un toque" and "Recién agregadas" are headings, and so is the title of the form.
- A type says its name and whether it is the chosen one.
- The refusals and the failures are read aloud, and the same one again after each new try. The sentence that starts with "Listo" is read when it appears.
