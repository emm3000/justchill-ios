# Repartir, a Spend paid for everyone

## What it is for

The user pays S/ 80.00 for four people. That lunch cost them S/ 20.00, and S/ 60.00 is owed to them. A Split does both from the Spend already saved: its Amount goes down to the user's own Share, and each other person gets one debt with theirs. Afterwards the Spend and the debts know nothing of each other.

What a debt is, and how people are named, is in `debts.md`.

## Where it starts

On the page of a saved Spend, never on the amount pad:

| The Movement | What is shown |
|---|---|
| A Spend as it is stored | "¿Pagaste por todos?", "Repártelo y sabrás quién te debe." and "Repartir" |
| A Spend with changes not saved | "¿Pagaste por todos?", "Guarda los cambios y podrás repartirlo." and "Repartir", disabled. A Split works on what is stored |
| An Income, stored or only changed to one on the page and not saved | Nothing |

(Android's ADR calls the row "Pagué por todos". Its app says the texts above.)

## What the person sees

The page is titled "Repartir". From top to bottom:

- What is split: the note of the Spend, or its Category, or "Gasto compartido"; its Amount; and among whom: "¿Con quiénes fue?" with nobody yet, "Entre 4, en partes iguales", or "Entre 3, en partes distintas" once a Share was changed by hand. The number counts the user.
- "Agregar a alguien", a field (example "ej. María"), with "Agregar" while there is something typed.
- The people already known, to add with a tap.
- The Shares: "Tú" first, then each person in the order they were added. A person's Share can be changed, and the person taken out. The user's own cannot be changed: it is what the others leave.
- "Partes iguales", only when a Share was changed.
- The way back, only when the Split can be done: "No hay Deshacer. Para volver atrás, pon otra vez S/ 80.00 en el gasto y borra las 3 deudas." With one person it ends "… y borra la deuda."
- One line, always in sight with the button "Guardar el reparto". At the accessibility text sizes the line goes first on the page and scrolls with it, and only the button stays in sight.

The line. The first row that applies:

| When | Text | Button |
|---|---|---|
| Something is refused | The text of that refusal, below | Disabled |
| A name is typed, not added yet and not refused | "Falta agregar a María" | Disabled |
| The name under the field is refused, also with people already added | Nothing: the text is under the field | Disabled |
| Nobody was added | Nothing | Disabled |
| It can be done | "Te van a deber S/ 60.00. Tu gasto baja a S/ 20.00, aunque de Yape salieron S/ 80.00." When the Account cannot be named: "… aunque salieron S/ 80.00." | Enabled |

If the last save failed, "No se guardó. Prueba otra vez" shows too, until something changes, and the button still works.

| State | What is shown |
|---|---|
| Loading | The title |
| Could not be read | "No pudimos leer este gasto", "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla." and "Reintentar" |
| A later read fails | The page stays, and nothing is said. The next thing the person does reads again |
| The Spend was deleted | The page closes to Inicio, which says "Ese gasto ya no está" |
| Saving | Everything is disabled, and leaving waits. The first tap wins |

## What each action does

- **"Agregar"**, or the keyboard's own key: adds the name typed and empties the field. A name that is already known goes in as it is already written.
- **A known person**: a tap adds them, and another takes them out. Those already in are marked. Typing in the field leaves only the names that contain what is typed. Adding one this way empties the field.
- **A Share**: "¿Cuánto le toca a Ana?" with "El gasto fue de S/ 45.00.", the keypad and "Listo", disabled at zero. Closing it any other way keeps what was typed, and at zero what there was. Closed with the same Amount it opened with, an equal Share stays equal.
- **Taking a person out** gives their Share back to the rest. The other changed Shares stay.
- **"Partes iguales"** forgets every changed Share.
- **"Guardar el reparto"** writes, goes to Inicio, and says "Repartiste S/ 80.00. Te deben S/ 60.00". The page is the confirmation: nothing else is asked. The message has no "Deshacer".
- **Leaving** with somebody added, or with a name typed, asks "¿Salir sin guardar?": "Se pierde el reparto. El gasto queda como estaba.", with "Salir sin guardar" and "Seguir editando". Otherwise it leaves at once.

## The rules

**The Shares** are whole cents and always add up to the Amount of the Spend.

1. Start from the Amount and take away every Share changed by hand.
2. Divide what is left by the people whose Share was not changed, plus the user. Drop the fraction of a cent: that is the Share of each of those people.
3. The user's Share is the Amount minus everybody else's. So the spare cents are the user's.

They are worked out again with each change. While the user's Share would be below zero, the page shows it as S/ 0.00.

**What is refused**, in this order:

| When | Text |
|---|---|
| It is not a Spend, which only happens if it was changed elsewhere | "Solo puedes repartir un gasto" |
| Nobody else takes part | None on this page, only the button disabled |
| A name is blank | None on this page: a blank name is never added |
| A person is "Tú", by Person key | Under the field: "Tú ya estás en el reparto" |
| The same Person twice, by Person key | Under the field: "Esa persona ya está en el reparto" |
| The changed Shares add up to more than the Spend | "Las partes suman S/ 0.01 más que el gasto", with the difference |
| Somebody's Share is zero | "Cada parte debe ser mayor a cero" |
| The user's Share is zero | "Tu parte no puede quedar en cero". Money lent whole is a debt, not a Spend |
| The Spend is dated after today, known when saving | "No puedes registrar un movimiento con fecha futura". It stays, with the button disabled, until the person touches the Split, as in "If the Spend changes while the page is open" |

These belong to the rule, not only to the page: a Split that breaks one is never written. In Android "Tú" was refused only by the field.

**Who is offered.** Everybody with a live Loan, paid or not, once each: first those with a `Lent` one, then the rest, each group in the order that `debts.md` gives for its pad with "Presté". "Tú" is never offered. If the known people cannot be read, the whole page could not be read.

**If the Spend changes while the page is open**, the page takes the new one. With people already added it says "El gasto cambió mientras lo repartías. Revisa las partes", with the button disabled, until the person touches the Split: adds or takes out somebody, looks at a Share or changes it, or taps "Partes iguales". The people and the Shares changed by hand stay, and the equal ones are worked out from the new Amount. With nobody added, nothing is said. This text goes before every refusal in the table above.

**What each debt holds**

| Part of the Loan | Value |
|---|---|
| Direction | `Lent` |
| Person | The name, with its Person key |
| Principal and Total due | The Share. No Interest |
| Note | The note of the Spend without spaces at the ends; with no note, the name of its Category; with neither, "Gasto compartido" |
| Date and hour | Those of the Spend |

**The Spend** keeps its Account, Category, note and date. Only its Amount changes. So the Month and Resumen count what the user spent, not what left the Account, and the page says it before saving.

**Nothing links them.** Editing or deleting the Spend leaves the debts alone, and the reverse. What the others pay back is a Payment, never an Income. What is left of a Spend can be split again, on purpose.

**There is no "Deshacer"**, and opening this page ends the one that was showing. The way back is by hand, and only the page says the original Amount: afterwards nothing remembers it.

**If the system closes the app**, the people and the Shares are lost. The Spend is as it was.

## What is stored

There is no table and no column for a Split. **All of this is one database transaction**; if any part fails, nothing changes:

1. Read the Spend again from `transactions`. If it was deleted, or any of its fields differs from what the page showed, write nothing. The first is "Ese gasto ya no está", the second "El gasto cambió …". This is also what stops the same Split from being written twice.
2. Write the user's Share in its `amount`, and its `updatedAt`.
3. Write one row in `loans` for each person, with a new id, as in `debts.md`.

## Worked examples

A lunch of S/ 80.00, noted "Almuerzo", in Comida, paid with Yape on 20 Dec at 13:45.

| Amount | People | Shares | The user's |
|---|---|---|---|
| S/ 80.00 | Ana, Beto, Caro | S/ 20.00 each | S/ 20.00 |
| S/ 100.01 | Ana, Beto | S/ 33.33 each | S/ 33.35 |
| S/ 80.00 | Ana changed to S/ 10.00, Beto, Caro | S/ 10.00, S/ 23.33, S/ 23.33 | S/ 23.34 |
| S/ 80.00 | Ana changed to S/ 10.00, Beto changed to S/ 15.00 | S/ 10.00, S/ 15.00 | S/ 55.00 |
| S/ 45.00 | Ana changed to S/ 20.00, Luis | S/ 20.00, S/ 12.50 | S/ 12.50 |
| S/ 0.02 | Ana | S/ 0.01 | S/ 0.01 |
| S/ 0.02 | Ana, Beto | S/ 0.00 each | "Cada parte debe ser mayor a cero" |
| S/ 80.00 | Ana changed to S/ 80.00 | S/ 80.00 | "Tu parte no puede quedar en cero" |
| S/ 80.00 | Ana changed to S/ 79.99 | S/ 79.99 | S/ 0.01, and it can be saved |
| S/ 80.00 | Ana changed to S/ 80.00, Beto | S/ 80.00, S/ 0.00 | "Cada parte debe ser mayor a cero" |
| S/ 80.00 | Ana changed to S/ 80.01, Beto | S/ 80.01, S/ 0.00 | "Las partes suman S/ 0.01 más que el gasto" |

- The lunch among Ana, Beto and Caro, saved → the Spend is S/ 20.00, in Comida, Yape, 20 Dec 13:45. Three debts of S/ 20.00, "Almuerzo", 20 Dec 13:45. "Repartiste S/ 80.00. Te deben S/ 60.00". The Month's Spend goes down by S/ 60.00.
- The S/ 45.00 above, paid with Yape → "Entre 3, en partes distintas" and "Te van a deber S/ 32.50. Tu gasto baja a S/ 12.50, aunque de Yape salieron S/ 45.00."
- Ana changed to S/ 10.00, then Caro taken out → Ana S/ 10.00, Beto S/ 35.00, the user S/ 35.00. Then "Partes iguales" → S/ 26.66, S/ 26.66 and S/ 26.68.
- No note → the debts say "Comida". No note and no Category → "Gasto compartido".
- "Ana Torres" is known: "ana torres" typed → goes in as "Ana Torres". Typed again → "Esa persona ya está en el reparto". "tu" typed → "Tú ya estás en el reparto".
- With Ana added, the Spend changes to S/ 90.00 elsewhere → "El gasto cambió mientras lo repartías. Revisa las partes"; Ana S/ 45.00, the user S/ 45.00.
- Split once among four, S/ 20.00 left. Split again with Dana → S/ 10.00 and S/ 10.00: a fourth debt.
- Deleting the Spend later leaves the three debts. Deleting a debt later leaves the Spend at S/ 20.00.

## VoiceOver

- A Share: "S/ 20.00, cambiar la parte de Ana". Taking out: "Quitar a Ana". The user's row is one stop: "Tú, S/ 20.00".
- "Agregar" says "Agregar a María". The known people are a group, "Gente que ya conoces", and each says whether it is chosen.
- The line above the button is read each time it changes; while a name is typed, once the typing pauses. A refused name and a failed save are read aloud, again on each new try.
