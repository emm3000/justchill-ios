# Copias, saving a copy and bringing one back

## What it is for

A person who loses or changes the phone gets the ledger back. They save a file wherever they want, and later bring it back whole. A second file, a table, is for reading the Movements in a spreadsheet and never comes back.

What the full copy holds, which rows are left out and when a file is refused are in `copy-file.md`. This document says what the person sees, and what a Restore writes.

## What the person sees

**Three doors.** All of them lead to the same two places:

| Where | What | Second line |
|---|---|---|
| Ajustes, under "Tus datos" | "Guardar en un archivo" | When the last full copy was saved, below |
| Ajustes, under "Tus datos" | "Traer una copia" | "Desde un archivo que guardaste" |
| Inicio, when nothing was ever noted | "Traer una copia" | |
| The welcome (step 8) | "Ya tengo una copia" | |

The second line of "Guardar en un archivo": "No tenemos registro de uno"; "La última vez, hoy"; "La última vez, ayer"; "La última vez, hace 3 días"; and "Preparando…" while a file is being made. It counts calendar days on the phone, never below zero. Only a full copy that was saved counts: not the table, not a save that was cancelled or failed. A full copy saved from the question below counts too. The date is kept outside the ledger, so it never travels, and a Restore does not change it.

**"Guardar en un archivo"** opens a sheet with that title and "Tú eliges dónde queda. No sale de tu teléfono si no lo envías." It has two rows:

| Row | Second line | What it does |
|---|---|---|
| "Copia completa" | "Para volver a traerla a JustChill" | Closes the sheet, makes the file and opens the system's dialog to choose where it goes |
| "Tabla para Excel" | "Todos tus movimientos, en CSV" | Makes the table with the sheet open, then closes it and opens the system's share sheet |

**"Traer una copia"** opens a page with that title, "Tus movimientos vuelven tal como los dejaste." and one row: "Desde un archivo", with "El que guardaste antes". The row opens the system's dialog to choose a file. From the moment a file is chosen until it has been read and compared, the row says "Trayendo tu copia…" and cannot be tapped.

Any file can be chosen, whatever its name or type: what it is comes from its content.

## Saving the full copy

- The name offered is `justchill-backup-2026-12-15.json`, with today's date on the phone. The person can change it.
- It holds the ledger at the moment of the tap. What is written while the dialog is open is not in it.
- While a file is being made or its place is being chosen, no other can start, and "Traer una copia" in Ajustes cannot be tapped: replacing the ledger before its file is whole could lose it.

| How it ends | Text |
|---|---|
| Saved | "Listo, tu copia quedó guardada." |
| The person closed the dialog | Nothing is said |
| It could not be saved | "No pudimos guardar tu copia. Prueba otra vez." |
| The ledger could not be read | "No pudimos leer tu data" |
| A tap that opens something while a file is being made, inside the sheet and on "Desde un archivo" too | "Espera a que termine la operación en curso." |

If the person left Ajustes before the file was made, the dialog does not open, and "No pudimos guardar tu copia. Prueba otra vez." waits for them there. Android also has a text for a file that was cut half way; the system's dialog on iOS only answers saved, cancelled or failed, so iOS does not use it.

That text waits in Ajustes whatever failed, the reading of the ledger too, and also when the copy was asked for in the question and "Traer una copia" was left. A failure is a line under the rows of the page that asked for the file, and goes away with the next tap or when the page is left. A saved copy is a message of the app.

## The table for a spreadsheet

The name is `justchill-movimientos-2026-12-15.csv`, with today's date on the phone. It has every live Movement of every Month. No Loans, Payments or limits.

- UTF-8 with a byte order mark, which is what makes Excel show the accents. Fields separated by a comma. Every line ends in CR and LF, the last one too.
- The first line is `fecha,tipo,monto,cuenta,categoría,nota`. An empty ledger is that line alone.
- Oldest first, by Occurred at with its time; on a tie, by id, ascending.

| Field | What it has |
|---|---|
| `fecha` | The day, `2026-12-14`. No time |
| `tipo` | `Gasto` or `Ingreso` |
| `monto` | Soles with a point and two decimals: `1250.50`, `0.05`. No sign, no symbol, no thousands |
| `cuenta` | The name of the Account, also if it was deleted |
| `categoría` | The name of the Category. Empty when Uncategorized or when the Category was deleted |
| `nota` | The note, or empty |

A field with a comma, a quote, a CR or an LF goes between quotes, with each quote inside doubled. The other fields never have quotes.

If the table cannot be made, the sheet stays open and says under its rows "No pudimos armar la tabla. Prueba otra vez." If the sheet is no longer open, Ajustes says it. If the person left Ajustes, the share sheet does not open, and the same text waits for them there. The file stays in the temporary folder until another table is made or the system empties it.

## Bringing a copy

1. The file is read and checked in memory. If it is refused, a sheet says why.
2. The ledger of the phone is read and compared with what will land from the file.
3. **If the phone holds an Untouched ledger and no row of the file was left out, the Restore runs without asking.** Otherwise the question opens.
4. After the Restore, the app closes every other page, an open pad included, and forgets what was typed there. It shows Inicio, and says what came back. Inicio keeps the Month it was showing, as after any other change (`home.md`).

Closing the dialog without choosing says nothing. A second file waits until the first one is finished with. Leaving the page while a file is being read writes nothing. If the page is left once an unasked Restore has begun and it does not land, nothing is said, unless the page is open again by then. If the phone's ledger cannot be read in step 2, or an unasked Restore fails: "No pudimos traer la copia. Lo de este teléfono no cambió."

**What came back.** "Volvió tu copia del 15 de diciembre, con 5 movimientos y 2 deudas". The day is the one of `exportedAt`, in the phone's time zone; with another year than today's, "del 15 de diciembre de 2025". A figure that is zero is not named, and with both at zero the text ends after the day: "Volvió tu copia del 15 de diciembre". One is "1 movimiento", "1 deuda". Thousands have a comma: "1,399 movimientos". The figures are what landed, not what the file held.

## When the file is refused

Every text ends with "Lo que tienes en este teléfono no cambió." When each one applies is in `copy-file.md`.

| Refusal | Title | Text before that ending | Button |
|---|---|---|---|
| Cannot be opened, or the dialog gives no file | "No pudimos leer ese archivo" | "Si está en la nube, revisa tu internet y vuelve a elegirlo." | "Elegir otro archivo" |
| Too large | "Ese archivo es demasiado grande" | "Este teléfono no puede abrirlo." | "Elegir otro archivo" |
| Empty | "Ese archivo está vacío" | "Busca uno que empiece con «justchill-backup»." | "Elegir otro archivo" |
| Not a copy | "Ese archivo no es una copia de JustChill" | "Busca uno que empiece con «justchill-backup»." | "Elegir otro archivo" |
| Damaged | "Esa copia está dañada" | "Prueba con otra que hayas guardado." | "Elegir otro archivo" |
| From a newer app | "Esa copia es de una versión más nueva" | "Actualiza JustChill y vuelve a traerla." | "Actualizar JustChill" |
| From an older app | "Esa copia es de una versión anterior" | "Actualiza JustChill en el teléfono donde la guardaste, guarda otra copia y tráela." | "Elegir otro archivo" |

All have "Cancelar", which returns to the page. "Elegir otro archivo" opens the dialog again. "Actualizar JustChill" opens the app's page in the App Store; while it has none, "Elegir otro archivo" takes its place.

The last row is only on iOS, because Android reads those files, so its text is new. It asks for a new copy and does not suggest opening the old file in Android: that would replace the ledger there.

## The question

A sheet titled "¿Reemplazar todo lo de este teléfono?". From top to bottom:

**1. The two sides**, "La copia" and "Este teléfono", each with its moment and its figures.

- The moment of the copy is the one of `exportedAt`, in the phone's time zone: "15 dic, 21:40", "15 dic, 9:05", or "15 dic 2025, 21:40" with another year than today's. Short months are those of `amount-pad.md`. The phone's is "Ahora".
- The figures are the Movements and the Loans of each side, over their word: "movimientos" or "movimiento", "deudas" or "deuda". Loans count in both directions, paid or not. The copy's figures are what will land. If neither side has a Loan, that figure is not shown.

**2. What was left out of the file**, only when it is not zero: "No pudimos leer 1 cosa de esta copia. No vas a traerla." or "No pudimos leer 3 cosas de esta copia. No vas a traerlas."

**3. What is only on this phone** and will be lost.

**4. "Guardar antes en un archivo"**, with "Así puedes volver a como está ahora".

**5. "Reemplazar todo"**, marked as destructive, and "Cancelar", which closes the sheet and changes nothing.

Android shows one more block for copies older than Loans or limits. iOS refuses those files, so it has none.

### What is only on this phone

It is counted by id among what will land, never by subtracting: a copy can hold rows that the phone no longer has. A row that both have with other content is not "only here".

The counts, in this order, leaving out the zeros:

- **Movements** whose id will not land.
- **Loans** whose id will not land.
- **Payments** whose id will not land, only those of a Loan that will land. The Payments of a lost Loan are part of it and are not told apart. The word is "pago" or "pagos"; when Loans are lost too, "pago de otra deuda" or "pagos de otras deudas". (Android's question still says "abono".)

They are joined with commas and a last "y", and make one sentence:

| When | Sentence |
|---|---|
| The counts add up to one | "1 movimiento solo está aquí. Se borra y no se puede recuperar." |
| More than one | "2 movimientos y 1 deuda solo están aquí. Se borran y no se pueden recuperar." |
| No counts, but one of the lines below | "Esto solo está aquí. Se borra y no se puede recuperar." |
| Nothing at all | "Nada de lo que tienes aquí falta en esa copia. Lo que cambiaste después vuelve a como estaba." |

Under the sentence come up to three lines. When there are counts too, "También solo está aquí:" goes before them.

- **The limit.** Two facts decide it. *In force* is the limit of the phone's latest live row, when it has one and it is not the same Amount as that of the copy's latest row. *Months* are those with a limit on the phone and none in the copy: a row without an Amount does not set one.

  | In force | Months | Line |
  |---|---|---|
  | Yes | Two or more | "Límite del mes: S/ 1,500, y los de antes" |
  | Yes | None or one | "Límite del mes: S/ 1,500" |
  | No | One or more | "Límite del mes: el que pusiste antes" |
  | No | None | No line |

- **Accounts** made by hand whose id will not land: "Cuenta: BCP", or "Cuentas: BCP y Yape".
- **Categories** made by hand whose id will not land: "Categoría: Gato", or "Categorías: Gato e Hijos".

*Made by hand* is any live one that is not in the seed of `amount-pad.md` exactly as it came, so a renamed seeded one counts. Up to three names are written whole: "BCP, Yape y Plin". With four or more, two and the rest: "BCP, Yape y 2 más". The "y" becomes "e" before a name that starts with "i" or "hi", accent or not, unless an "e" follows: "e Hijos", "y Hielo".

The limit is in whole soles, and a cent part is cut off. The space after "S/" does not break.

### Saving the phone first

"Guardar antes en un archivo" saves a full copy, with the same name and dialog as above, and returns to the question. Meanwhile "Reemplazar todo" does nothing.

When it was saved and the phone still holds what is in that file, the row says "Listo, ya guardaste lo de ahora" and the sentence changes its ending: "Se borra de este teléfono y queda en el archivo que guardaste." or "Se borran de este teléfono y quedan en el archivo que guardaste." The row can be used again. A second save that is cancelled or fails keeps this state, if the phone still holds what the first file has.

If the person taps "Cancelar" while the file is being saved, the question does not come back. How the save ended is said on the page, with the texts of "Saving the full copy".

### When something goes wrong

The sheet stays open, with one of these over its buttons, and the person can try again:

| When | Text |
|---|---|
| The ledger is no longer the one shown | "Algo cambió en este teléfono mientras tanto. Mira otra vez antes de reemplazar." |
| The file could not be saved | "No pudimos guardar el archivo. Lo de este teléfono no cambió." |
| The file was saved or cancelled, but the phone could not be compared again | "No pudimos volver a revisar este teléfono. No cambió nada." |
| "Reemplazar todo" finds another ledger, and the phone cannot be read again | "No se pudo reemplazar. Lo de este teléfono no cambió." |
| The Restore failed | "No se pudo reemplazar. Lo de este teléfono no cambió." |

The text goes away with the next tap on "Reemplazar todo" or "Guardar antes en un archivo". After the last four, unless the phone was compared again, the row goes back to "Así puedes volver a como está ahora".

While the Restore runs, nothing in the sheet can be tapped and it cannot be closed. A second tap on "Reemplazar todo" does nothing.

## If the ledger changed meanwhile

The question is about the ledger whose figures it shows. **The Restore compares again, in the same database transaction that writes, and writes nothing if the live ledger is not that one.** It compares every live row and every field that the file carries, not the figures: an Amount corrected from 18.00 to 9.90 is a change with the same counts. The order of the rows and the times when they were written do not matter, so a Movement deleted and brought back as it was is not a change.

- **After "Reemplazar todo"**: the question comes back with the new figures and "Algo cambió en este teléfono mientras tanto. Mira otra vez antes de reemplazar." It no longer says that the phone was saved. A second tap goes through if nothing else changed.
- **After saving first**: the ledger is compared when the dialog closes. If it is not the one the question showed, the new figures and the same text appear. If it is the one in the file, the row still says it was saved. If the save itself failed, its text is shown instead.
- **When the Restore ran without asking**: the question opens with the new figures and no text.

## What a Restore writes

One database transaction. If anything fails, or the app is closed half way, the ledger is as it was. In that second case the app says nothing when it opens. Once the writing has begun it finishes, even if the person leaves the page.

1. The clock is read once. That instant is *now* for every row.
2. The live ledger is compared with the one shown. If it is another, nothing is written.
3. Every live row of the six tables is marked as deleted, with *now* as `deletedAt` and `updatedAt`. No row is ever removed.
4. A Category of the file can already be stored with the other type. The stored Movements that name it, all deleted by now, lose their Category first: otherwise the database refuses the change.
5. The rows of the file are written, those that stay after the steps of `copy-file.md`, in this order, so that each one finds what it names: Accounts, Categories, Movements, Loans, Payments, limits.

**A row whose id is already stored**, live or deleted, is reused: every field of the file replaces the one it had, `updatedAt` is *now*, `deletedAt` is emptied, and `createdAt` stays. **A row that was not** is added with *now* in both.

- Accounts and Categories that were not stored take *now* plus one millisecond for each one before them in the file, in `updatedAt` too. Both are listed by when they were created, so the new ones keep the order of the file among themselves. Those already stored keep their place. Android gives them all the same instant.
- Movements that were not stored all share *now* exactly. That is how the amount pad knows that a Restore wrote them (`amount-pad.md`, "Order of Categories").
- `isDefault` of a Category becomes `0`. The file does not carry it and no rule reads it.
- An empty list empties its table. A file with no Accounts leaves the ledger with none, and the pad says "Crea una cuenta primero".

**What it reports**: how many Accounts, Categories, Movements, Loans, Payments and limits landed. The screen names only Movements and Loans.

**What it does not touch**: anything that is not the ledger, such as the date of the last saved copy.

## Untouched ledger

All of these at once:

- The live Accounts are exactly the seeded one, with the same id, name and type.
- The live Categories are exactly the fifteen seeded ones, with the same id, name, icon, colour and type.
- There is no live Movement and no live Loan.
- No live row of the limits has an Amount.

What was written and then deleted does not count, and neither does the order. A renamed or deleted seeded Category, or one more Account, makes it touched.

Android also knows two older seeds of its own. iOS never had them: with a copy of one of those, iOS asks where Android would not, and names those Categories as made by hand.

## Worked examples

Today is 28 December 2026 in Lima, and the file is the example of `copy-file.md`.

**A new phone.** Nothing is asked. "Volvió tu copia del 15 de diciembre, con 5 movimientos y 2 deudas". Landed: 2 Accounts, 3 Categories, 5 Movements, 2 Loans, 3 Payments, 3 limits. Efectivo, Comida and Sueldo were stored and keep their `createdAt`; Yape and Mascotas are new. The other thirteen seeded Categories are deleted.

**A new phone, and the file has one Movement with a date that cannot be read.** It asks: 4 movimientos and 2 deudas against 0 and 0, "No pudimos leer 1 cosa de esta copia. No vas a traerla." and "Nada de lo que tienes aquí falta en esa copia. Lo que cambiaste después vuelve a como estaba." After "Reemplazar todo": "Volvió tu copia del 15 de diciembre, con 4 movimientos y 2 deudas".

**A phone in use**, with:

- Accounts Efectivo and Interbank; the seeded Categories, Gato and Hijos.
- Six Movements: `mov-1` to `mov-4`, `mov-3` with another Amount, and two more.
- `loan-rosa`, with `pay-1` and one more Payment; and one Loan to Carla, with one Payment.
- Limits of S/ 1,000 from November and S/ 1,800 from December.

The question reads:

> La copia, 15 dic, 21:40: 5 movimientos, 2 deudas. Este teléfono, Ahora: 6 movimientos, 2 deudas.
>
> 2 movimientos, 1 deuda y 1 pago de otra deuda solo están aquí. Se borran y no se pueden recuperar.
>
> También solo está aquí:
> Límite del mes: S/ 1,800
> Cuenta: Interbank
> Categorías: Gato e Hijos

The changed Amount of `mov-3` is not told apart, and Carla's Payment goes with her Loan. The limit has no "y los de antes": of its two Months only November is missing from the copy.

**What is only here**, other phones:

| Only on the phone | Sentence and lines |
|---|---|
| 1 Movement | "1 movimiento solo está aquí. Se borra y no se puede recuperar." |
| 1,300 Movements and 1 Loan | "1,300 movimientos y 1 deuda solo están aquí. Se borran y no se pueden recuperar." |
| 1 Loan with 3 Payments | "1 deuda solo está aquí. Se borra y no se puede recuperar." |
| 1 Payment of a Loan that lands | "1 pago solo está aquí. Se borra y no se puede recuperar." |
| 1 Loan, and 2 Payments of Loans that land | "1 deuda y 2 pagos de otras deudas solo están aquí. Se borran y no se pueden recuperar." |
| A limit of S/ 1,500 | "Esto solo está aquí. Se borra y no se puede recuperar.", "Límite del mes: S/ 1,500" |
| Limits set in September and November, removed in December, and the copy has none | "Esto solo está aquí. Se borra y no se puede recuperar.", "Límite del mes: el que pusiste antes" |
| 2 Movements, already saved in a file | "2 movimientos solo están aquí. Se borran de este teléfono y quedan en el archivo que guardaste." |

**While the question is open**:

- `mov-1` changes from 1,250.50 to 9.90, then "Reemplazar todo" → nothing is written, the same figures and "Algo cambió en este teléfono mientras tanto. Mira otra vez antes de reemplazar." Again "Reemplazar todo" → it lands.
- Saved first, then a Movement is noted, then "Reemplazar todo" → nothing is written, one more Movement in the figures, the same text, and the row says "Así puedes volver a como está ahora".

**The table of the example file**, after it landed, saved as `justchill-movimientos-2026-12-28.csv`:

```csv
fecha,tipo,monto,cuenta,categoría,nota
2026-11-27,Gasto,1250.50,Efectivo,Comida,Cena de la oficina
2026-12-01,Ingreso,3200.00,Yape,Sueldo,
2026-12-14,Gasto,18.50,Efectivo,Comida,Menú con Ana
2026-12-14,Gasto,45.90,Yape,Mascotas,
2026-12-15,Gasto,7.00,Efectivo,,"Taxi, ""ida"""
```

**There and back.** Bringing the example file to a new phone and saving a copy gives the same rows with the same values and in the same order, except for `exportedAt` and `appVersion`. A new install saved and brought back over itself is still an Untouched ledger.

## VoiceOver

- Each side of the question is one stop, with its name, moment and figures. What was left out is read after the two sides and before what is lost.
- The texts of "When something goes wrong" and the failure of the table are read aloud when they appear, also when the same one appears again.
- What each row does: "Elegir qué guardar", "Buscar una copia en un archivo", "Guardar la copia", "Enviar la tabla", "Elegir el archivo", "Guardar".

## Left out

- **Google Drive, automatic copies and the notice that they stopped.** Android has them. A cloud copy on iOS needs its own ADR (ADR 021, decision 3).
- **Accounts and sign-in.** There are none.
- **Merging** a copy with what is on the phone. A Restore always replaces everything.
- **Files older than version 6.** Android converts them.

## Later

- Step 8: the welcome (`first-open.md`).
