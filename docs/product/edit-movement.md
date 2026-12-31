# The page of a Movement

## What it is for

Seeing one saved Movement whole, correcting it, or deleting it. It opens with a tap on its row, in Inicio or in Buscar (`search.md`), and later in Resumen.

The Amount, the keypad, the note, the choice of a day and the order of the Categories are those of `amount-pad.md`. In every example today is Monday 28 December 2026, and the Movement is a Spend of S/ 18.00, "Almuerzo", in Comida, paid with Yape on 27 December at 13:45:10.

## What the person sees

- The title, "Gasto" or "Ingreso", a way back, and "Borrar". The page has no tab bar: a tap on the open tab would leave without asking.
- The Amount, the big figure: "S/ 18.00" and neutral for a Spend, "+S/ 18.00" in the income colour for an Income.
- Four rows, each with its label and its value. A tap on a row, or on the Amount, opens its choice.
- For a Spend, the offer to split it, as `split.md` says.
- Only when something is different from what is stored: "Guardar cambios" and "Dejar como estaba".

| Row | Spend | Income | Value | With nothing |
|---|---|---|---|---|
| Category | "En qué" | "De dónde vino" | Its name, icon and colour | "Sin categoría", the `wallet` icon and no colour |
| Account | "Con qué" | "Dónde entró" | Its name | "Sin cuenta" |
| Day | "Cuándo" | "Cuándo" | "Hoy", "Ayer", "Domingo 22 de noviembre", or "Miércoles 31 de diciembre de 2025" in another year | It always has one |
| Note | "Nota" | "Nota" | The note | "Sin nota" |

The hour is not shown and cannot be changed.

| State | What is shown |
|---|---|
| Loading | The title "Movimiento". An indicator appears if the wait is noticeable, as in `home.md`. No "Borrar" |
| Could not be read | "Movimiento", "No pudimos leer este movimiento", "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla." and "Reintentar", which goes back to loading. No "Borrar" |
| It is no longer there | "Movimiento", "Este movimiento ya no está", "Lo borraste, o trajiste una copia que no lo tenía." and "Volver". No "Borrar". What was changed on the page is lost |
| A later read fails | The page stays, and nothing is said. The next thing the person does reads again |
| Saving or deleting | Everything is disabled, and leaving waits. The first tap wins |

## What each action does

Every choice changes the page and nothing else: nothing is written until "Guardar cambios".

- **The Amount**: "¿Cuánto fue?" with the keypad and "Listo". It opens with the Amount as it would be typed: `18` for S/ 18.00, `18.50` for S/ 18.50. "Listo" is disabled at zero. Closing it any other way keeps what was typed, and at zero what there was.
- **Category**: "¿En qué fue?" or "¿De dónde vino?", by the type on the page.
  - The search "Buscar o crear", which waits for a tap before the keyboard opens. It looks in both types, and the word is forgotten when the choice closes.
  - Every live Category in two groups, "Gastos" and "Ingresos", the type on the page first, each in the pad's order. The one the Movement has is marked. The group of the other type is not shown when the search finds nothing in it; when neither finds anything, the system's own message for a search with no results.
  - "Nueva", or "Crear «Mascotas»" with a new name typed, at the end of the group of the type on the page, which always shows. It opens the page of a new Category of that type, with the button "Crear «Mascotas»", and comes back with it picked and not saved. What was created stays, also when the change is not saved. `categories.md` says the rest.
  - "Dejar sin categoría", only when the page shows a Category.
  - A tap picks and closes.
- **Account**: "¿Con qué pagaste?" or "¿Dónde entró?", with the live Accounts in the order they were created, and the one it has marked. A tap picks and closes. "Agregar otra cuenta" opens "Con qué pagas" and comes back with the one added picked and not saved (`accounts.md`).
- **Day**: "¿Cuándo fue?", as on the pad: "Hoy", "Ayer" and "Elegir otro día". Future days cannot be picked.
- **Note**: "Nota", as on the pad. Any way of closing it keeps the text. A copy can bring a note of more than 120 characters: there, a text that is still over 120 is accepted when it is shorter than what the field had, and refused when it is not. (No such note can reach the pad.) A copy can also bring a note with line breaks: they stay, and only one that was just typed means "Listo".
- **"Guardar cambios"**: writes, goes back to where the page was opened from and says "Cambios guardados", with no "Deshacer". Inicio stays on the Month it showed, also when the Movement moved to another one.
- **"Dejar como estaba"**: puts every value back as it is stored. It asks nothing.
- **"Borrar"**: asks nothing. It deletes, goes back to where the page was opened from, and offers "Deshacer" (`undo.md`).
- **Going back**, by any means, a swipe included: with nothing changed it leaves at once. With changes it asks "¿Salir sin guardar?": "Se pierde lo que cambiaste en este gasto." or "Se pierde lo que cambiaste en este ingreso.", with "Salir sin guardar" and "Seguir editando".

One line above the buttons answers the last try. It is in the failure tone, read aloud, and shows also when there is nothing to save. It leaves with the next change or the next try:

| When | Text |
|---|---|
| The day is after today | "Ese día aún no llega. Elige otro" |
| Any other failure of a save | "No se guardó. Prueba otra vez" |
| The delete failed | "No se borró. Prueba otra vez" |

After a failure everything changed on the page stays.

With changes and no Account, and no failure to say, the same place says "Elige una cuenta primero", or "Crea una cuenta primero" when there is no live Account to pick. Its tone is attention, and it is read aloud. It leaves when an Account is picked or nothing is left to save.

## The rules

**What can be changed**: the Amount, the Category, the Account, the day and the note. The hour stays, to the second, also when the day changes.

**The type** has no control of its own. It changes by picking a Category of the other type, and with it the title, the labels, the sign of the Amount and the offer to split. "Dejar sin categoría" keeps the type the page shows at that moment. So a Movement and its Category never disagree (ADR 008).

**What is a change.** A value counts only while it is different from what is stored. Picking what it already had, or typing the same Amount, is no change, and putting a value back by hand takes the buttons away. A note that was only opened and closed is no change, even if it is stored with spaces at its ends.

**When it can be saved**: with at least one change and an Account. The Amount can never be zero here. The day is checked against today when saving.

**A Movement dated after today**, which only a clock that was moved back can leave, opens and can be deleted. No change to it can be saved until its day is today or before.

**A deleted Category.** The page reads "Sin categoría". That is not a change, and "Dejar sin categoría" is not offered. Saving another change keeps the old link in the row, which nobody sees. Picking a live Category and then "Dejar sin categoría" is a change, and saving it clears that link.

**A deleted Account.** An Account with live Movements cannot be deleted, so only a copy can bring this. The row reads "Sin cuenta", and "Guardar cambios" stays disabled until another is picked, with the line above that says so. (Android disables it and says nothing. Inicio still shows the name of that Account.)

**It changed elsewhere while the page is open.** The values not touched take the new ones, and the touched ones stay. If the Category or the Account just picked was deleted meanwhile, that pick is dropped and the stored one shows again. If the Movement was deleted, the page says it is no longer there; if it comes back, the page shows it as it is stored.

**A save goes over what is stored at that moment**, not over what the page read. Only the values that were changed are written, so a change made elsewhere to another value survives. (A debt or a Payment refuses instead, because their Amounts depend on each other: `debts.md`.)

**The text after deleting** names the Movement as it was stored, without the changes on the page:

| The Movement has | Text |
|---|---|
| A note that is not only spaces | "Borraste Almuerzo, S/ 18.00" |
| No note, but a live Category | "Borraste Comida, S/ 18.00" |
| Neither | "Borraste un gasto de S/ 18.00" or "Borraste un ingreso de S/ 18.00" |

**At midnight** "Hoy" and "Ayer" change with the page open. The day itself does not.

**If the system closes the app**, the changes not saved are lost, and the Movement is as it was (ADR 012).

## What is stored

A Movement is a row of `transactions`. The page follows its row, the Accounts and the Categories by itself. Each of these is one database transaction; if any part fails, nothing changes:

| Action | Inside the transaction |
|---|---|
| Save | Read the live row again; with none, the page says it is no longer there. Write the changed values over it, `type` and `categoryId` together, and `updatedAt`. `createdAt` stays |
| Delete | Read the live row again; with none, the same. Write `deletedAt` and `updatedAt`, with the same time |

(Android reads and writes a save in separate steps, so another write could slip in between. Here it cannot.)

## Worked examples

**Changes**

- Amount to S/ 25.00 → "Guardar cambios" and "Dejar como estaba" appear. Back to S/ 18.00 by hand → they leave. "Dejar como estaba" does the same.
- Amount opened, everything deleted, closed without "Listo" → S/ 18.00 stays. `25` typed and closed without "Listo" → S/ 25.00 on the page.
- Day to 22 November, saved → 22 November 13:45:10. Inicio stays on December, and the Movement is no longer in its list.
- Category to Sueldo → the title is "Ingreso", the Amount "+S/ 18.00", the rows "De dónde vino" and "Dónde entró", and the offer to split is gone. Saved → an Income in Sueldo. Then "Dejar sin categoría" → an Income with no Category.
- Category search `sueld` on a Spend → "Gastos" with only "Crear «Sueld»", and "Ingresos" with Sueldo. `otros` → both groups, each with its "Otros", "Gastos" first.
- Note to "  Menú con Ana " → "Menú con Ana". Note with only spaces → "Sin nota".
- A note of 130 characters, from a copy. One is deleted → 129. One is typed → refused, "Caben 120 caracteres. Lo último no entró."
- A note of two lines, from a copy. A letter is typed → it is added, and the two lines stay. Return → the note closes, still with two lines.
- "Guardar cambios" tapped twice → written once.

**What is no longer as it was**

- Comida was deleted → "Sin categoría", and no buttons. Amount to S/ 20.00, saved → S/ 20.00, still "Sin categoría".
- Comida was deleted, Transporte is picked, and then "Dejar sin categoría" → "Sin categoría" again, but now it is a change. Saved → the old link is cleared.
- Its Account was deleted, from a copy → "Sin cuenta". Amount to S/ 20.00 → "Guardar cambios" disabled and "Elige una cuenta primero". Efectivo is picked → the line leaves, and it can be saved.
- Amount changed to S/ 25.00 on the page, and the note changed to "Cena" elsewhere → the page shows S/ 25.00 and "Cena". Saved → both.
- Transporte is picked and deleted elsewhere → the page shows Comida again, and that change is gone.
- The clock was moved back and the Movement is dated 29 December. Note to "Cena", saved → nothing is written, "Ese día aún no llega. Elige otro". Day to "Hoy", saved → written with both changes.

**Leaving and deleting**

- Nothing changed, going back → leaves. Amount at S/ 25.00, going back → "¿Salir sin guardar?". "Salir sin guardar" → S/ 18.00 stays stored.
- Amount at S/ 25.00 on the page and not saved, then "Borrar" → "Borraste Almuerzo, S/ 18.00". "Deshacer" → the Movement is back with S/ 18.00.
- Opened from Buscar and deleted → back in Buscar, without that row, with the message and "Deshacer".

## VoiceOver

- In Inicio and in Buscar, the action of a row is "Ver el movimiento".
- Each row reads its label and its value, with the action "Cambiar". The Amount: "Cambiar el monto".
- "Borrar" says "Borrar gasto" or "Borrar ingreso".
- A Category and an Account say whether they are the chosen one.
- The line with "Elige una cuenta primero" is read when it appears.
- The failures are read aloud, and the same one is read again after each new try.

## Later

- Step 5: "Repartir" (`split.md`). Until then the offer is not shown.
- Step 6: the page also opens from the page of a Category in Resumen.
