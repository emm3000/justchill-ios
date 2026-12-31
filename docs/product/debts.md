# Deudas, who owes whom

## What it is for

Informal money between people: what somebody owes the user and what the user owes. It answers "how much, to whom, since when", and it writes the message that asks for it back. It is a ledger apart (ADR 010): nothing here creates a Movement, changes a Month or appears in Resumen.

On screen a Loan is "deuda" and a Payment is "pago". Every Loan has a direction, `Lent` ("te deben") or `Borrowed` ("debes").

Five places: **Deudas**, the list of people; the **page of a Person**; the **pad of a new debt**; the **pad of a Payment**; and the **pages that edit** one debt or one Payment. Money, the keypad, the note and the choice of a day work as in `amount-pad.md`, and loading as in `home.md`. In every example today is Monday 28 December 2026.

## Deudas

From top to bottom:

1. The title "Deudas" and the action "Anotar una deuda", which opens the pad of a new debt.
2. The totals:

| What is open | What is shown |
|---|---|
| Both directions | "Te deben" and S/ 365.00, the big figure. Under it "Y tú debes S/ 80.00" |
| Only what they owe the user | "Te deben" and the figure |
| Only what the user owes | "Debes" and the figure |
| Nothing, but there are debts already paid | "Cuentas claras" and "Nadie te debe y no debes nada." |

3. "Te deben", with "1 persona" or "2 personas": the people who owe.
4. "Debes", with the same count: the people the user owes.
5. "Al día", with no count: the people with nothing open in either direction.

A list with nobody is not shown, title included. A row has the name, a line with the date, and what is left. In "Al día" there is no amount.

| Row | Line |
|---|---|
| Open | "Desde el 22 de noviembre": the day of the oldest Loan with something left |
| Paid, `Lent` | "Terminó de pagarte el 20 de diciembre": the day of the last Payment |
| Paid, `Borrowed` | "Terminaste de pagarle el 20 de diciembre" |
| Paid with no Payment, which only a copy can bring | No line |

| State | What is shown |
|---|---|
| Loading | The title and "Anotar una deuda", which already works |
| No live Loan at all | "Cuentas claras", "Nadie te debe y no debes nada. Si prestas o te prestan, anótalo aquí. Si pagaste por todos, abre ese gasto y repártelo." and "Anotar una deuda", once on the screen |
| Could not be read | "No pudimos leer tus deudas", "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla." and "Reintentar" |
| Read before, and now it fails | The people stay. Above them: "Puede que falte lo último", "No pudimos volver a leer tus deudas." and "Reintentar". If what was read before had no debts, it is the row above instead |

A tap on a row opens the page of that Person, in the direction of that row.

## The page of a Person

The name is the first row of the page, also while loading, in as many lines as it needs. It scrolls away with the page, and the bar does not repeat it. The page shows one direction at a time. First, what is left:

| State of this direction | `Lent` | `Borrowed` |
|---|---|---|
| Open | "Te debe" and S/ 245.00 | "Le debes" and S/ 50.00 |
| Under it, with something paid | "Ya te dio S/ 55.00 de S/ 300.00" | "Ya le diste S/ 30.00 de S/ 80.00" |
| Under it, with nothing paid | "Desde el 12 de diciembre" | The same |
| Paid | "Terminó de pagarte" | "Terminaste de pagarle" |
| Under it | "El 20 de diciembre. Fueron S/ 150.00 en total." With no Payment, nothing | The same |
| No Loan left in this direction | "No te debe nada" and "Ya no hay deudas anotadas aquí." | "No le debes nada" and the same line |

Then:

- **The actions**, only while it is open. `Lent`: "Pedirle la plata" and "Me pagó". `Borrowed`: "Ya le pagué". "Me pagó" and "Ya le pagué" open the pad of a Payment.
- **The other direction**, one row, only if it has a live Loan. A tap shows that direction in place of this one, so going back leads to Deudas.

| Other direction | Title of the row | Line | Amount |
|---|---|---|---|
| Open, and this one is open too | "También le debes" or "También te debe" | "Desde el 14 de diciembre" | What is left |
| Open, and this one is not | "Le debes" or "Te debe" | The same | What is left |
| Paid | "Lo que le debías" or "Lo que te debía" | "Terminaste de pagarle el 3 de noviembre" or "Terminó de pagarte el 3 de noviembre" | None |

- **"Lo que pasó"**: every debt and Payment of this direction in one list, the latest first. At the same date and hour, a Payment goes above a debt, and then the lower id first. Not shown when there is none.

| Row | Title | Second line | Amount |
|---|---|---|---|
| A debt | Its note, whole and on one line. With no note, "Le prestaste" or "Te prestó" | "22 nov". When the Total due is not the Principal, "22 nov · con interés" | The Total due, with no sign |
| A Payment | "Te pagó" or "Le pagaste" | "20 dic". When this direction has more than one Loan, paid ones included, the debt goes first: "Entradas al concierto · 20 dic" | `−S/ 55.00`, in both directions |

Each row also marks whether the money came in or went out: a `Lent` debt and a `Borrowed` Payment went out, the other two came in. The note of a Payment is only on its own page. A tap opens the page that edits that debt or Payment.

| State | What is shown |
|---|---|
| Loading | The name |
| No Loan left in either direction | "No te debe nada" or "No le debes nada", by the direction shown, and "Ya no hay deudas anotadas aquí." |
| Could not be read | "No pudimos leer estas deudas", the same advice as in Deudas, and "Reintentar" |
| Read before, and now it fails | With no Loan read, the row above. Otherwise the page stays, with "Puede que falte lo último", "No pudimos volver a leer estas deudas." and "Reintentar". "Pedirle la plata" is disabled, because the amount may be old |

**What counts as already paid.** The two figures of "Ya te dio … de …" cover the Loans with something left, and those already paid whose last Payment is dated **after** the day of the oldest Loan with something left. The second figure is the Total due of those Loans, and the first is that total minus the Person balance; when it is zero or less, the line is "Desde …". A debt that ended before this one began is another story.

**The total of a paid direction** is the Total due of every live Loan in it.

## The pad of a new debt

- A way to close it, and the direction in words: "Presté" (chosen at first) or "Me prestaron".
- The Amount, as on the amount pad.
- Three details: the day ("Hoy"), the note ("Nota" when empty) and the Interest ("Interés" when there is none, otherwise "7.5%").
- The prompt.
- The people already known, and "Otra persona".
- The keypad.

**A tap on a person saves.** There is no save button. The debt is written, the pad closes to where it was opened from, and the message says "Guardaste S/ 50.00 que le prestaste a Ana Torres" or "Guardaste S/ 50.00 que te prestó Ana Torres", with "Deshacer". The Amount in it is the Principal.

| When | Prompt | Tone |
|---|---|---|
| No Amount | "¿Cuánto fue?" | Quiet |
| No Amount, after a tap on a person or on "Otra persona" | "¿Cuánto fue?" | Attention, read aloud |
| Amount typed | "¿A quién? Toca y queda guardado" or "¿Quién te prestó? Toca y queda guardado" | Normal |
| The pad that "Deshacer" brought back, with an Amount | "Ya no está guardado. ¿A quién fue?" or "Ya no está guardado. ¿Quién te prestó?" | Normal, read aloud |
| The save failed | "No se guardó. Toca a la persona otra vez" | Failure, read aloud. It stays until the next try or until a detail or "Otra persona" is opened. If the Amount is deleted, the quiet question shows instead |

- **Direction**: changes the prompt and the order of the people. All that was typed stays.
- **Interest**: "Interés", with the field "Porcentaje sobre el monto" (example "ej. 10") and "Listo". Any way of closing it keeps the percentage.
- **"Otra persona"**: with no Amount it does not open, and the question turns to attention. Its title is "¿A quién le prestaste?" or "¿Quién te prestó?". It has the field "Nombre" (example "ej. Ana"), the known people whose name contains what is typed (all of them with nothing typed), and the button "Guardar S/ 50.00", disabled while the name is blank. A tap on one of those people saves too. The refusals show under the field: "Tú no puedes ser la otra persona" and "No se guardó. Prueba otra vez". They leave when the name changes or the choice is opened again. Closing it keeps the name typed.
- **Close**: leaves at once, asks nothing, saves nothing. While it saves, leaving waits.

| State | What is shown |
|---|---|
| Reading the people | Amount, details and keypad work. The prompt and the people appear when read |
| The people could not be read | "No pudimos leer con quién tienes deudas" and "Reintentar", between the prompt and "Otra persona", which still saves |
| A later read fails | The people stay, and nothing is said |
| Saving | Keys, people and details are disabled, and leaving waits. The first tap wins |

**Who is offered.** Everybody with a live Loan, paid or not, once each: first those with a Loan in the direction chosen, then the rest. Each group has the most left first, then those already paid, the last to finish first. In the first group only the direction chosen counts: whoever is paid in it goes as paid, also when something is open the other way. On the pad that "Deshacer" brought back, the Person of that debt goes first, also when it was their only debt and they have no live Loan now. "Tú" is never offered.

## The pad of a Payment

One Payment is typed for the Person, not for one debt. The title is "Ana Torres te pagó" or "Le pagaste a Ana Torres". It has the Amount, one line under it, three details, where the money goes, two shortcuts, the keypad and "Guardar el pago".

The line under the Amount. The first row that applies:

| When | `Lent` | `Borrowed` |
|---|---|---|
| Nothing left to pay | "Ya no te debe nada" | "Ya no le debes nada" |
| No Amount | "¿Cuánto te pagó?" | "¿Cuánto le pagaste?" |
| More than what is left (failure tone) | "Es más de lo que te debe: S/ 245.00" | "Es más de lo que le debes: S/ 245.00" |
| Exactly what is left | "Con esto queda al día" | "Con esto quedas al día" |
| Less | "Le faltarían S/ 45.00" | "Te faltarían S/ 45.00" |

- **Details**: the method, "Efectivo" (at first) or "Transferencia", chosen under "¿Cómo se pagó?"; the day; the note.
- **Where it goes**, while the Amount can be saved. One debt: "Va a Entradas al concierto". More than one, a line each, oldest first: "S/ 125.00 a Entradas al concierto", "S/ 75.00 a Almuerzo de cumpleaños". A debt with no note reads "la deuda del 3 dic".
- **Shortcuts**: "Todo, S/ 245.00" and "La mitad". They fill in the Amount and do not save. With nothing left they are not shown.
- **"Guardar el pago"** is disabled until the Amount can be saved. It writes, closes to the page of the Person, and says "Guardaste S/ 200.00 que te pagó Ana Torres" or "Guardaste S/ 200.00 que le pagaste a Ana Torres", with "Deshacer".
- **Close**: leaves at once, asks nothing, saves nothing. While it saves, leaving waits.

One line beside the button answers the last try. With the largest text sizes it goes first under the Amount instead, where it is not cut. It is read aloud. The two failures leave when the Amount changes or with the next try:

| When | Text |
|---|---|
| The save failed | "No se guardó. Prueba otra vez" |
| The debts changed while the pad was open, so nothing was written. The pad already shows the new ones | "Las deudas cambiaron. Mira a dónde va", in attention |
| "Deshacer" brought the pad back, and none of the above | "Ya no está guardado" |

| State | What is shown |
|---|---|
| Reading what is left | The pad works, with no line, no destinations and no shortcuts, and the button is disabled |
| Could not be read | "No pudimos leer cuánto falta pagar", the usual advice and "Reintentar", in place of the pad. What was typed is kept |
| A later read fails | The pad stays as it was, and nothing is said |
| Saving | Everything is disabled, leaving waits, and the figures do not move until the pad closes |

## The pages that edit

Both work the same way. Each value is a row that opens its own choice. Nothing is written until "Guardar cambios", which appears with "Dejar como estaba" only when something is different from what is stored. Saving goes back and says "Cambios guardados", with no "Deshacer". "Dejar como estaba" puts every value back.

**A debt**, titled "Deuda":

| Row | Value | It opens |
|---|---|---|
| The Amount, the big figure | The Principal | "¿Cuánto fue?" with the keypad and "Listo", disabled at zero. Closing it any other way keeps what was typed, and at zero what there was |
| "A quién" or "Quién te prestó" | The name | "¿A quién le prestaste?" or "¿Quién te prestó?", with the known people, this one first, and "Otra persona". With something paid it says first "Los S/ 55.00 ya pagados se van con la deuda." |
| "Cuándo" | "Hoy", "Ayer", "Domingo 22 de noviembre", or "Miércoles 31 de diciembre de 2025" | "¿Cuándo fue?" |
| "Nota" | The note, or "Sin nota" | "Nota" |
| "Interés" | "7.5%", or "Sin interés" | "Interés", as on the pad |

"Otra persona" is the same as on the pad, always starts empty, and its button is "Listo". Here a tap chooses and does not save. The direction cannot be changed: a debt noted the wrong way is deleted and noted again.

**A Payment**, titled with the first word of the name, "Ana te pagó" or "Le pagaste a Ana", and "Pago" while there is nothing read:

| Row | Value | It opens |
|---|---|---|
| The Amount, the big figure | The Amount | The same as in a debt |
| "De qué deuda" | "Entradas al concierto", or "Deuda del 22 nov" with no note | Nothing: a Payment stays with its debt. It is always shown (Android's ADR 030 says only when the Person has several debts; its app does as here) |
| "Cómo" | "Efectivo" or "Transferencia" | "¿Cómo se pagó?" |
| "Cuándo", "Nota" | As in a debt | The same |

One line above the button. The two about a value disable it and show while the value is there, only if something on the page was changed and not right after a failed delete; the others show after a try and leave with the next change. With the largest text sizes it goes first on the page instead, where it scrolls. The first row that applies:

| When | Text |
|---|---|
| The delete failed | "No se borró. Prueba otra vez" |
| The Total due would be less than what was paid | "Ana ya te dio S/ 55.00. La deuda no puede ser menor" or "Ya le diste S/ 55.00 a Ana. La deuda no puede ser menor" |
| The Payment is more than its debt can take | "En Entradas al concierto caben S/ 180.00. Lo demás, anótalo como otro pago". With no note: "En la deuda del 22 nov caben …" |
| It changed since it was shown, or it no longer fits | "Algo cambió mientras editabas la deuda y no se guardó. Revisa y prueba otra vez", or "… editabas el pago …" |
| The day is after today | "Ese día aún no llega. Elige otro" |
| Any other failure | "No se guardó. Prueba otra vez" |

**"Borrar"** asks nothing: it deletes, goes back and offers "Deshacer":

- A debt: "Borraste Entradas al concierto, S/ 180.00", then ", y su pago" or ", y sus 2 pagos". The Amount is the Total due. With no note: "Borraste la deuda del 12 dic, S/ 180.00".
- A Payment: "Borraste el pago de S/ 55.00 de Entradas al concierto", or "… de la deuda del 12 dic".

**Leaving with changes** asks "¿Salir sin guardar?": "Se pierde lo que cambiaste en esta deuda." or "Se pierde lo que cambiaste en este pago.", with "Salir sin guardar" and "Seguir editando".

| State | What is shown |
|---|---|
| Loading | The title |
| Could not be read | "No pudimos leer esta deuda" or "No pudimos leer este pago", the usual advice and "Reintentar" |
| It no longer exists | "Esta deuda ya no está" and "La borraste, o trajiste una copia que no la tenía.", or "Este pago ya no está" and "Lo borraste, o trajiste una copia que no lo tenía.", with "Volver" |
| It changed elsewhere while open | The values not touched take the new ones; the touched ones stay |
| A later read fails | The page stays, and nothing is said. The next thing the person does reads again |
| Saving or deleting | Everything is disabled, and leaving waits |

## "Deshacer"

After saving a debt or a Payment, and after deleting one, the message carries "Deshacer".

| It undoes | What happens |
|---|---|
| A debt saved | It is deleted. Its pad comes back with direction, Amount, day, note and Interest, to ask for the Person again |
| A Payment saved | Every Payment that save wrote is deleted, or none. Its pad comes back with the whole Amount, method, day and note |
| A debt deleted | It comes back with the Payments deleted with it. One deleted before stays deleted. No page opens |
| A Payment deleted | It comes back. No page opens |

- **It lasts 10 seconds**, also with the app in the background. With VoiceOver on it does not end by time.
- It stays through a change of tab or of an ordinary page. It ends when a pad or a page that edits or splits opens, when the app closes, and with any other write to the ledger: what it would bring back might no longer fit.
- There is one at a time: the last one replaces the one before. A message with no button does not replace it.
- **It refuses** when what it would touch is not exactly as it was left: a debt saved and since edited or with a live Payment, a Payment since edited or deleted, or, after a delete, any write to the ledger since then. Nothing changes, and the message says "No se pudo deshacer. Prueba otra vez", with its 10 seconds again. If it is gone by then, a message with no button says only "No se pudo deshacer".
- The pad that comes back keeps the hour of what was deleted, not that of the new tap, also if another day is picked. **It saves under a new id**: the deleted row keeps the old one.

## "Pedirle la plata"

A message ready to send, only for what they owe the user. It opens with the title "Pídele la plata a Ana Torres", the line "Tú eliges por dónde mandarlo. Nada sale sin que lo envíes." and the text.

- **"Enviar por…"** opens the phone's share sheet with the text, which stays open behind it. The app sends nothing and does not know whether it was sent.
- **"Copiar"** copies it, closes, and says "Mensaje copiado". (Android leaves that message to its newer systems; iOS says nothing by itself.)
- **"Cambiar el texto"** turns it into a field, "Mensaje", that starts with the same words. The keyboard does not correct it, so what is sent is what is on screen. With nothing in it, neither action does anything and "Enviar por…" is disabled.
- Closing it forgets the change: the next time it is written again from the debts.
- Until the person changes it, the text follows the debts. If there is nothing left to pay, or the debts cannot be read again, it closes.

The text is made of these, joined by one space:

1. "Hola, Ana Torres. ¿Me puedes pagar los S/ 245.00 cuando tengas?", with the Person balance.
2. Where it comes from. It counts every Loan whose Remaining is not zero, also one with more paid than due, so the sentence always adds up to the balance:

| Loans counted | Nothing paid on them | Something paid on them |
|---|---|---|
| One | "Son de «Almuerzo de cumpleaños»." | "Son S/ 180.00 de «Entradas al concierto», menos los S/ 55.00 que ya me diste." |
| Two or three | "Son S/ 180.00 de «Entradas al concierto» y S/ 120.00 de «Almuerzo de cumpleaños»." | The same, ending ", menos los S/ 55.00 que ya me diste." |
| Four or more | Nothing | "Ya me diste S/ 55.00." |

3. "¡Gracias!"

The Amount of each is its Total due. They go oldest first, with commas and a "y" before the last. One with no note reads "del 3 de diciembre", or "del 31 de diciembre de 2025", in place of "de «…»".

## The rules

**Total due** is Principal plus Interest. The Interest is the Principal times the percentage, rounded to the cent with halves up. It is stored, and worked out again only when the person changes the Principal or the percentage. (Different from Android on purpose: there every edit works it out again. It only shows in a debt from a copy whose Total due does not match its Interest.) It never grows with time. ("Frozen when it is created", in ADR 010, means that.)

**Interest** goes from 0% to 100%, with up to two decimals after a point or a comma. Nothing typed, or 0, is no Interest. A change that does not fit is refused whole and the field keeps what it had; above 100 it also says "El interés llega hasta 100%", until the next change that fits. A `%` or spaces around are accepted only when pasted with a number. It is shown with no zeros at the end.

**Principal and Payment** are above zero; one cent is enough. The keypad reaches S/ 9,999,999.99, but "Todo" and "La mitad" can fill in more, because several debts, or one with Interest, can add up to more.

**Remaining** is Total due minus the live Payments. **Person balance** is the sum of Remaining in one direction. The two directions are never subtracted, for a Person or in the totals. A direction is open while its Person balance is above zero, and paid ("Al día") at zero or below. Only a copy can bring a Loan with more paid than due: its Remaining is below zero and lowers the balance.

**One Person** is one Person key, made from the name in this order: lower case; `á à â ä ã é è ê ë í ì î ï ó ò ô ö õ ú ù û ü ñ ç` without their mark, so `ñ` is `n`; any combining mark (U+0300 to U+036F) removed; each run of spaces made one; no spaces at the ends. A space is every code point with the Unicode property White_Space: U+0009 to U+000D, U+0020, U+0085, U+00A0, U+1680, U+2000 to U+200A, U+2028, U+2029, U+202F, U+205F and U+3000. No other letter changes. The key is stored and travels in the file, so both apps must make the same one.

**The name shown** is the one on the Person's Loan with the latest date, in either direction; on a tie, the one created first, and then the lower id. (Android leaves the tie to the database.) So correcting the name on an older debt can change nothing on screen. A name is stored without spaces at the ends. A new name whose key is already known is stored as that Person is already shown. On the page of a debt, writing its own Person in another way does change the spelling of that debt.

**"Tú" is never a Person.** The rule itself refuses a name whose key is `tu`: in a new debt, when editing one, and in a Split. (In Android only the screens did, and a Split could take it from the known people.) A copy from Android can bring a debt already stored that way: it opens, takes Payments and every other change, and can be deleted. Its name stays exactly as stored or changes to somebody else.

**The order of people.** In each list, the most left first. In "Al día", the one who finished last first, and those with no Payment at the end. On a tie, by Person key. (Android compares the names letter by letter, capitals first.) Somebody paid in both directions is one row, the direction that finished last, or `Lent` if both ended the same day. Somebody open in one direction is not in "Al día".

**Which debt a Payment covers.** The oldest Loan with something left, up to what it has left; the rest goes to the next. The oldest has the earliest date and hour, and on a tie the lower id. Each Loan reached gets a Payment of its own, all with the same method, day, hour and note, and no Payment is ever zero. Afterwards nothing joins them: each is a row, and is edited and deleted alone. Payments already stored never move to another Loan, whatever changes later.

**"La mitad"** is half of what is left, rounded up to the cent.

**How a debt is named** beside another thing. The note on one line; when it is longer than 40 characters, its first 40, without a space at the end, and "…". With no note, "Deuda del 2 dic", and "la deuda del 2 dic" inside a sentence. In a Payment's second line, where a Payment goes and the message that asks for the money, two debts with the same name in the set told add their day: "Almuerzo del 2 dic". That set is every Loan of the Person in that direction, and in the message only those it counts.

**Days.** In a sentence: "hoy", "ayer", "el 22 de noviembre", and "el 31 de diciembre de 2025" when it is another year. In a row: "22 nov", "31 dic 2025". At the start of a line they take a capital: "Ayer. Fueron S/ 150.00 en total." They change at local midnight, with the page open.

**Day and hour of a save.** On both pads, the same as on the amount pad: an untouched day is the day of the tap, and the hour is that of the tap, except on the pad that "Deshacer" brought back, which keeps the hour it had. Changing the day of something stored keeps its hour. A day after today cannot be picked, and is refused. Nothing checks that a Payment is dated after its debt.

**A debt edited** keeps its direction and its Payments, also when it changes to another Person. Its page then belongs to the new Person, and the one behind can be left with "Ya no hay deudas anotadas aquí.".

**What the app forgets.** If the system closes the app, what was typed on any of these pads and pages is lost: only the amount pad comes back (ADR 021, decision 11). (Android brings back these two pads too, and has two texts for one that had already been saved, "Ya la habías anotado" and "Ya lo habías anotado". They are not needed here.)

## What is stored

A Loan is a row of `loans`, and a Payment a row of `loan_payments`. Amounts are whole cents. The times that end in `At` are milliseconds since 1970, except `lentAt` and `paidAt`: local date and hour as text, `2026-11-22T12:00:00`, like `occurredAt`.

| `loans` | Holds |
|---|---|
| `direction` | `Lent` or `Borrowed`, letter by letter |
| `personName`, `personKey` | The name as shown, and its key |
| `principal`, `interestBps`, `totalDue` | The Principal; the percentage times 100, so 7.5% is `750`; the Total due |
| `note`, `lentAt` | The note, empty when there is none; when the money was lent or borrowed |

| `loan_payments` | Holds |
|---|---|
| `loanId`, `amount` | The Loan it belongs to; the Amount |
| `method` | `Cash` ("Efectivo") or `Transfer` ("Transferencia"), letter by letter |
| `paidAt`, `note` | When it was paid; the note, empty when there is none |

Whether a debt is paid is never stored: it comes from its Payments. A deleted row counts nowhere. Deudas reads both directions at once, and so does the page of a Person with its Payments, so a total never disagrees with its list. Both follow every write by themselves.

**Each of these is one database transaction.** If any part fails, nothing changes. Every write sets `updatedAt`.

| Action | Inside the transaction |
|---|---|
| Save a debt | One row in `loans` |
| Save a Payment | Read the Loans of that Person and direction again with what each has paid. If anything differs from what the pad showed, a paid Loan included, write nothing. Otherwise one row in `loan_payments` for each Loan reached |
| Edit a debt | Read it again and refuse if it differs from what the page showed. Check the new Total due against its live Payments. Write name, key, Principal, Interest, note and date, and the Total due if the Principal or the percentage changed |
| Edit a Payment | The same with the Payment. Check that it fits in the Total due minus the other live Payments. Write Amount, method, date and note |
| Delete a debt | Mark it and each of its live Payments as deleted, with the same time |
| Delete a Payment | Mark that one |
| Undo | Check that nothing changed, then mark as deleted, or clear the mark |

(Android reads, checks and writes an edit in separate steps, so another write could slip in between. Here it cannot.)

## Worked examples

Ana Torres owes two debts: "Entradas al concierto", S/ 180.00, 22 Nov, and "Almuerzo de cumpleaños", S/ 120.00, 12 Dec. She paid S/ 55.00 on 20 Dec, which went to the first.

**Totals and people**

- Ana's page → "Te debe", S/ 245.00, "Ya te dio S/ 55.00 de S/ 300.00". In Deudas, "Desde el 22 de noviembre". "Lo que pasó": "Te pagó", "Almuerzo de cumpleaños", "Entradas al concierto"; the first one's second line is "Entradas al concierto · 20 dic".
- Luis also owes S/ 120.00, and the user owes Rosa S/ 80.00 → "Te deben" S/ 365.00, "2 personas", Ana first; "Y tú debes S/ 80.00"; "Debes", "1 persona". Never S/ 285.00.
- The user also owes Ana S/ 40.00 since 14 Dec → Ana is in both lists, S/ 245.00 and S/ 40.00. On her page: "También le debes", "Desde el 14 de diciembre", S/ 40.00.
- Juan finished paying on 5 Nov, and the user finished paying Juan on 20 Dec → one row in "Al día": "Terminaste de pagarle el 20 de diciembre". Both on 20 Dec → "Terminó de pagarte el 20 de diciembre".
- Rosa finished paying what she owed, and the user owes her S/ 80.00 → she is only in "Debes".
- One cent left → open, S/ 0.01. A debt of S/ 10.00 with S/ 10.01 paid, from a copy → paid, "Fueron S/ 10.00 en total."
- Two people who owe S/ 50.00 each, "Luis" and "ana" → ana, Luis.

**What counts as already paid**, with only the S/ 120.00 of 12 Dec open and an older debt of S/ 80.00 paid whole: last Payment on 9 Nov or on 12 Dec → "Desde el 12 de diciembre". On 13 Dec → "Ya te dio S/ 80.00 de S/ 200.00".

**Interest**

- S/ 200.00 at 7.5% → Total due S/ 215.00, stored 20000, 750, 21500. The row says S/ 215.00 and "con interés"; the page that edits it, S/ 200.00 and "7.5%"; the message after saving, S/ 200.00; the one after deleting, S/ 215.00.
- S/ 0.02 at 25% is half a cent → S/ 0.03. S/ 0.03 at 20% → S/ 0.04. S/ 33.33 at 7.25% → S/ 35.75. S/ 50.00 at 0% → S/ 50.00. S/ 50.00 at 100% → S/ 100.00.
- S/ 0.01 at 10% → S/ 0.01, and its row does not say "con interés".
- Typed: `7.5`, `7,50` → "7.5%". `7.05` → "7.05%". `100` fits; `100.01` does not, and it says why. `12.345`, `1.2.3`, `a` do not, in silence. `10%` pasted in an empty field fits; `%` typed after `10` does not.

**A Payment by Ana, with S/ 245.00 left**

| Typed | Line | Where it goes |
|---|---|---|
| Nothing, `0`, `0.00` | "¿Cuánto te pagó?" | Nothing. The button is disabled |
| S/ 0.01 | "Le faltarían S/ 244.99" | "Va a Entradas al concierto" |
| S/ 125.00 | "Le faltarían S/ 120.00" | "Va a Entradas al concierto", which ends paid |
| S/ 125.01 | "Le faltarían S/ 119.99" | S/ 125.00 to the concert, S/ 0.01 to the lunch: two rows |
| S/ 200.00 | "Le faltarían S/ 45.00" | S/ 125.00 and S/ 75.00 |
| S/ 245.00 | "Con esto queda al día" | S/ 125.00 and S/ 120.00 |
| S/ 245.01 | "Es más de lo que te debe: S/ 245.00" | Nothing. The button is disabled |

- "La mitad" of S/ 245.00 → S/ 122.50; of S/ 245.01 → S/ 122.51; of S/ 0.01 → S/ 0.01.
- Two debts of the same day, 12:00 and 12:01 → the one of 12:00 first. Same second, ids `loan-1` and `loan-2`, S/ 50.00 each, a Payment of S/ 60.00 → S/ 50.00 to `loan-1`, S/ 10.00 to `loan-2`.
- From a copy, a debt of S/ 180.00 with S/ 185.00 paid and another of S/ 65.00 with nothing → S/ 60.00 left. S/ 60.00 is accepted, all to the second; S/ 60.01 is not.
- S/ 200.00 saved and "Deshacer" → both Payments are deleted, S/ 245.00 left, and the pad comes back with S/ 200.00. Without it, deleting later the one of S/ 75.00 leaves the one of S/ 125.00.
- The concert debt changes to S/ 170.00 while the pad shows S/ 180.00, then "Guardar el pago" → nothing is written, "Las deudas cambiaron. Mira a dónde va", and "Todo, S/ 235.00".

**Editing**

- The concert debt, with S/ 55.00 paid: to S/ 55.00 → saved, and paid. To S/ 54.99 → "Ana ya te dio S/ 55.00. La deuda no puede ser menor".
- S/ 200.00 at 10% with S/ 210.00 paid: with no Interest it is S/ 200.00 → refused.
- The Payment of S/ 55.00: to S/ 180.00 → saved. To S/ 180.01 → "En Entradas al concierto caben S/ 180.00. Lo demás, anótalo como otro pago". With another Payment of S/ 100.00 on that debt → S/ 80.00 fit.
- The Payment, stored as 20 Dec 12:00:00, moved to 21 Dec → 21 Dec 12:00:00.
- The concert debt changes to Luis → its S/ 55.00 goes with it. Ana is left with S/ 120.00, "Desde el 12 de diciembre".
- The page shows the concert debt at S/ 180.00. It changes to S/ 170.00 elsewhere, and "Guardar cambios" arrives before the page knows → nothing is written, "Algo cambió mientras editabas la deuda y no se guardó. Revisa y prueba otra vez", and the page shows S/ 170.00 with what was typed over it.
- The concert debt has two Payments and one is deleted. Then the debt is deleted → ", y su pago". "Deshacer" brings back the debt and that one.

**Names**

- "Juan Pérez", "juan perez" and "  Juan   Pérez " are one Person. So are "Muñoz" and "Munoz".
- "Ana Torres" is known and "ana torres" is typed on the pad → stored as "Ana Torres". On the page of one of her debts → stored as "ana torres".
- "Ana", a no-break space (U+00A0), "Torres" → the key `ana torres`, the same as with an ordinary space.
- "Tú", "tu", "TÚ" and " Tú " are refused. "Tulio" and "Tú Quispe" are not.
- A note "Pan", a line break, " y  queso " → "Pan y queso". A note of 40 characters names its debt whole; one of 41, with 40 and "…".
- Two debts noted "Almuerzo", of 2 and 12 Dec → "Almuerzo del 2 dic · 20 dic".

**The message**

- Ana → "Hola, Ana Torres. ¿Me puedes pagar los S/ 245.00 cuando tengas? Son S/ 180.00 de «Entradas al concierto» y S/ 120.00 de «Almuerzo de cumpleaños», menos los S/ 55.00 que ya me diste. ¡Gracias!"
- Only the lunch → "Hola, Ana Torres. ¿Me puedes pagar los S/ 120.00 cuando tengas? Son de «Almuerzo de cumpleaños». ¡Gracias!"
- One debt of S/ 90.00 of 3 Dec with no note → "… los S/ 90.00 cuando tengas? Son del 3 de diciembre. ¡Gracias!"
- Ana's two debts, S/ 90.00 and S/ 1.00 more → four debts: "… los S/ 336.00 cuando tengas? Ya me diste S/ 55.00. ¡Gracias!"
- From a copy, the concert debt of S/ 180.00 has S/ 185.00 paid, and the lunch is S/ 65.00 with nothing paid → "… los S/ 60.00 cuando tengas? Son S/ 180.00 de «Entradas al concierto» y S/ 65.00 de «Almuerzo de cumpleaños», menos los S/ 185.00 que ya me diste. ¡Gracias!"

**Who is offered.** Ana owes S/ 245.00, Luis owes S/ 120.00, Juan finished paying, and the user owes Rosa S/ 80.00 → with "Presté": Ana, Luis, Juan, Rosa. With "Me prestaron": Rosa, Ana, Luis, Juan. Another case: Luis owes S/ 20.00, Juan finished paying, and the user owes Juan S/ 80.00 → with "Presté": Luis, Juan. With "Me prestaron": Juan, Luis.

**"Deshacer"**

- S/ 50.00 lent to Ana at 13:45, and "Deshacer" 8 seconds later → the debt is deleted. The pad has S/ 50.00 and asks "Ya no está guardado. ¿A quién fue?". A tap on Luis at 13:47 → a new debt with a new id, dated 13:45.
- The same, 11 seconds later → "Deshacer" is no longer there. The debt is deleted from its page.
- A debt is deleted, and then a Movement is saved → "Deshacer" ends: the debt stays deleted.

**Day and hour.** The pad is opened on 28 Dec and saved on 29 Dec at 00:05:00 with the day untouched → 29 Dec 00:05:00. With 28 Dec picked → 28 Dec 00:05:00.

## VoiceOver

- The totals are one stop. So is what is left on the page of a Person.
- A row of Deudas: name, line, "te debe S/ 245.00" or "le debes S/ 80.00". Its action is "Ver sus deudas" (`Lent`) or "Ver tus deudas" (`Borrowed`). The row of the other direction: "Ver esas deudas".
- "Lo que pasó": a debt titled by its note says "le prestaste S/ 180.00" or "te prestó S/ 80.00"; with no note its title already says it, so only the Amount follows. A Payment says "S/ 55.00", without the minus. Actions: "Ver la deuda", "Ver el pago".
- On the pad of a debt, a person says what the tap does: "Guardar S/ 50.00 que le prestaste a Ana Torres" or "Guardar S/ 50.00 que te prestó Ana Torres". With no Amount, only the name.
- Details: "Cuándo: hoy" ("Cambiar el día"); "Nota: pasajes" ("Cambiar la nota") or "Agregar una nota"; "Interés: 7.5%" ("Cambiar el interés") or "Agregar interés"; "Cómo: Efectivo" ("Cambiar cómo se pagó"). "La mitad, S/ 122.50".
- On the pages that edit, each row reads its label and value, with the action "Cambiar". The Amount: "Cambiar el monto". "Borrar" says "Borrar deuda" or "Borrar pago".
- Read aloud when they appear: every refusal and failure, "Ya no te debe nada", "Es más de lo que te debe: …", and the message with "Deshacer", which does not take the focus and has the extra action "Descartar". The same answer is read again on each new tap.

## Later

- Splitting a Spend among people: `split.md`.
- What the file holds of debts and what a Restore does with them: `copy-file.md`, step 2.
