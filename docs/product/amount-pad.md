# Anotar, the amount pad

## What it is for

Writing down one Movement in under fifteen seconds: Anotar, the digits, the Category. The tap on the Category saves; there is no save button.

## What the person sees

- A way to close it, and the type in words: "Gasto" or "Ingreso".
- The Amount being typed after "S/". With nothing typed it shows a quiet `0`.
- Three details with their current value: the Account, the day, the note ("Nota" when empty).
- One line that asks or answers (the prompt).
- The Categories of that type, most useful first, and "Más" for the rest.
- A keypad: the ten digits, a decimal point, delete.

| State | What is shown |
|---|---|
| First use | The same pad with the seed below. Nothing has to be created first |
| Reading Accounts and Categories | The Amount and the keypad already work. Details, prompt and Categories appear when read |
| Could not be read | "No pudimos leer tus cuentas y categorías", "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla." and "Reintentar". What was typed is kept. The type can still be changed |
| Past Movements could not be read | The pad opens anyway, with the Categories in the order they were created, and nothing is said |
| A later read fails | The pad stays as it was, and nothing is said |
| Saving | Keys are disabled. Every tap on a key, Category, type or detail is ignored |

The prompt. With no Amount, the first two rows win over all others:

| When | Text | Tone |
|---|---|---|
| No Amount | "¿Cuánto fue?" | Quiet |
| No Amount, after a tap that tried to save | "¿Cuánto fue?" | Attention, read aloud |
| Amount typed | Spend: "¿En qué? Toca y queda guardado". Income: "¿De dónde vino? Toca y queda guardado". Both except on the pad that "Deshacer" brought back: `undo.md` | Normal |
| The save failed | "No se guardó. Toca la categoría otra vez" | Failure, read aloud |
| There is no Account, after a tap that tried to save | "Crea una cuenta primero" | Attention, read aloud. The Account detail reads "Crear cuenta" |
| The Movement of this pad was already saved, and it was changed or deleted since. Below, "A repeated save" | "Ya lo habías anotado" | Attention, read aloud |

## What each action does

- **Category**: saves the Movement in it, closes the pad, shows Inicio on that Movement's Month, at the top, and says "Guardaste S/ 18.00 en Comida". The message leaves by itself after four seconds, or when Anotar is opened again.
- **"Más"**: titled "¿En qué?" or "¿De dónde vino?", plus " Toca y queda guardado" when there is an Amount. It has a search, "Buscar o crear", which waits for a tap before the keyboard opens; every Category of the type in the pad's order; "Nueva" (step 7); and "Guardar sin categoría", which saves and says "Guardaste S/ 18.00 sin categoría".
- **Search**: from step 7, a new name offers "Crear «Mascotas»" in place of "Nueva". The word is forgotten when "Más" closes.
- **New Category (step 7)**: "Categoría nueva" has a name (example "ej. Comida" or "ej. Sueldo"), an icon (starts at `food`) and a colour (starts at `blue`). Its type is the pad's and cannot be changed. The button reads "Escribe un nombre" while empty, then "Crear y guardar S/ 18.00", or "Crear «Mascotas»" with no Amount. It creates the Category, returns to the pad and acts as a tap on it. If the Movement then fails to save, the Category stays. Leaving with changes asks "¿Salir sin guardar?": "La categoría no se crea y se pierde lo que elegiste.", with "Salir sin guardar" and "Seguir editando".
- **Account**: "¿Con qué pagaste?" or "¿Dónde entró?". Accounts are listed in the order they were created. Picking one closes the list. From step 7, "Agregar con un toque" offers Efectivo (Cash), Yape and Plin (Wallet), Tarjeta de crédito (CreditCard), BCP, Interbank, BBVA and Scotiabank (Bank), without the ones already there. One tap creates it, picks it and closes the list; on failure the list stays with "No se agregó. Prueba otra vez". "Otra" creates one with another name and returns with it picked.
- **Day**: "¿Cuándo fue?" with "Hoy", "Ayer" and "Elegir otro día". Future days cannot be picked.
- **Note**: "Nota", example "Menú con Ana", button "Listo". Any way of closing it keeps the text.
- **Type**: changes the Categories and the question. Amount, Account, day and note stay.
- **Close**: leaves at once. It asks nothing, saves nothing and does not change the Month shown on Inicio.

## The rules

**Defaults.** Spend; today; no note. The Account is the first of these that exists: the one picked on this pad; the Account of the live Movement with the latest Occurred at (on a tie, the one saved last); the first Account created. If the last-used Account cannot be read, the pad opens anyway with the first one. A picked Account that is deleted meanwhile gives way to the next in that order.

**Typing.** At most 7 whole digits and 2 decimals, so the largest Amount is S/ 9,999,999.99. The point first writes `0.`. A digit replaces a lone zero. A key that does not fit changes nothing. Delete removes the last character; holding it clears everything. Thousands are grouped while typing, and decimals show as typed.
**Amount.** It must be above zero; one cent is enough. Without one, tapping a Category or "Guardar sin categoría" saves nothing, selects nothing, closes "Más" and turns the question to attention. It stays so until the Amount is above zero.

**One save per pad.** The first tap wins. Later taps do nothing while it runs, and after it succeeds until the pad is gone. **If the save fails**, everything typed stays: type, Amount, Account, day and note. Tapping any Category tries again. The failure text stays until that tap; if the Amount is deleted, the quiet question shows instead.

**Day and time.** An untouched day is the day of the tap that saves, not the day the pad was opened. A picked day stays picked over midnight. The time is always the time of that tap, to the second, also for a past day, except on the pad that "Deshacer" brought back: `undo.md`. A day after today is refused, as a failed save. Labels: "Hoy", "Ayer", else day and short month (`ene feb mar abr may jun jul ago sept oct nov dic`), with no year.

**If the system closes the app** with the pad open, the pad comes back as it was: type, Amount, Account, day and note. Saving or closing the pad forgets them. They are never part of the ledger or of a copy. The pad that "Deshacer" brought back keeps more than that: `undo.md`.

**A repeated save.** The app can close after a save was written and before its pad was forgotten. The pad then comes back, and the person taps a Category again. It is the same Movement, with the same id, and never makes a second one:

| The Movement already stored | The second tap |
|---|---|
| Nobody has touched it since the first save | Replaces it whole, with the values of this tap and its hour, and with a new `createdAt` and `updatedAt`. It says "Guardaste …" as any save, and can be undone |
| It was changed or deleted since | Writes nothing, closes "Más" and says "Ya lo habías anotado". The app never says "Guardaste" |

Nobody has touched it while it is live and its `updatedAt` is equal to its `createdAt`. The check and the write are one database transaction. "Ya lo habías anotado" stays, also if the system closes the app again, and each new tap says it again and writes nothing. It ends when the pad is closed or the Amount changes.

**The pad keeps its id when the Amount changes**, so correcting the Amount before the second tap still replaces the first save. Only after "Ya lo habías anotado" was shown does the next change of the Amount give the pad a new id: the person has been told, and the next tap adds another Movement and leaves the stored one alone. A key that leaves the Amount the same, such as the point after `18`, does not count. (Different from Android on purpose: there every change of the Amount gives a new id, so the first case would leave two Movements.)

**Note.** Up to 120 characters. Text that would pass it is refused: "Caben 120 caracteres. Lo último no entró." Spaces at the ends are removed on closing, and only spaces is no note.

**Order of Categories**, for one type, live ones only:

1. Most used first. A use is a live Movement dated in the three Months before this one **and** saved before this Month began, at local midnight. Movements that a Restore wrote together count whenever it ran: the pad knows them because two or more live Movements with a Category were saved at the same instant, and a person saves one at a time.
2. On a tie, the one whose latest such Movement is dated later.
3. Then the Category created first.
4. Then by name, ignoring case and accents.

So a Movement saved this Month never moves a Category. The order is worked out again when a new Month starts, even with the pad open.

**Which ones get a place.** With room for N beside "Más": if there are N or fewer, all of them in order. Otherwise the first N − 1, and in the last place the Category most recently saved in, whatever the Movement's date, among those without a place. If there is none, the next in order. Several Categories saved at the same instant (a Restore): the one with the latest-dated Movement. Android fits 9 on a common phone and 5 on the smallest.

**Names of Categories.** Spaces at the ends are removed, and the first letter of a searched word becomes a capital. Two of the same type cannot share a name, ignoring case and accents but not ñ: "Ya tienes una categoría con ese nombre". "Sin categoría" is reserved: "«Sin categoría» es para lo que no tiene una. Prueba con otro nombre". Any other failure: "No se guardó. Prueba otra vez". Search looks inside the name, and there `n` also finds `ñ`. A deleted Category or Account is never offered. An Account with live Movements, or the only one left, cannot be deleted.

**Seed.** Written once, when the database is created. One Account: "Efectivo", type `Cash`, id `ec1cf1d3-48e3-4237-9aa0-1dd9be3e6da3`. Fifteen Categories in this order, created one millisecond apart. Ids are plain text: Servicios and Sueldo are not valid UUIDs.

| Name | Type | Icon | Colour | Id |
|---|---|---|---|---|
| Comida | Spend | `food` | `orange` | `9d2a0c6e-9d3b-4a2e-9d71-1a3e8d5a6b02` |
| Transporte | Spend | `car` | `blue` | `a1b2c3d4-5f6a-4e9a-b1c2-3d4e5f6a7b06` |
| Mercado | Spend | `groceries` | `green` | `c3c1d0a2-8f12-4b9e-9a36-1c4d2f0b2f01` |
| Salidas | Spend | `party` | `pink` | `f31e1909-e932-43a7-a2fc-e0557451aac5` |
| Casa | Spend | `home` | `purple` | `09c7773a-a191-42b2-9417-a9b995ab6f3d` |
| Salud | Spend | `hospital` | `red` | `10b3cefe-2596-4d83-b7d3-78d0a635c23a` |
| Servicios | Spend | `utilities` | `yellow` | `a7b8c9d1-2e3f-4b4c-f5a6-b7c8d9e10c` |
| Ropa | Spend | `clothes` | `teal` | `1ba72ee1-415e-4a08-bae4-a14a007a0da8` |
| Estudios | Spend | `education` | `brown` | `75cb7353-7497-4654-a4d0-f1aa9f6cf791` |
| Regalos | Spend | `gift` | `pink` | `af82f121-30f3-4331-bb7f-c726f2a4af3c` |
| Otros | Spend | `wallet` | `gray` | `22055941-7de6-43f4-97ed-0d0bcb305b39` |
| Sueldo | Income | `salary` | `green` | `e2f3a4b5-6c7d-4f8a-d9e1-f2a3b4c501` |
| Ventas | Income | `shopping` | `blue` | `08aa808c-0165-4bdc-a15d-8b49a073dee0` |
| Propinas | Income | `tips` | `yellow` | `b9625963-dbb7-4c76-8393-e0bd15f12b3c` |
| Otros | Income | `wallet` | `gray` | `ee8698c7-5c11-419d-a6bb-0242e931c6b0` |

## Worked examples

- Keys → shown, cents: `18` → `18`, 1800. `.` → `0.`, 0. `05` → `5`, 500. `1250.5` → `1,250.5`, 125050. `18.05` → `18.05`, 1805. `18.` then delete → `18`.
  Refused keys: `0` after `0`; `.` after `18.5`; `9` after `18.50`; `8` after `1234567`; delete with nothing typed.
- Nothing typed, `0`, `0.` or `0.00`, then Comida → nothing saved. Then `0` → still attention. Then `5` → normal. Then delete → quiet.
- Two quick taps, Transporte then Comida → one Movement, in Transporte.
- S/ 18.00 saved in Comida at 13:45:10, and the app closes before the pad is forgotten. The pad comes back, and Transporte is tapped at 13:50:00 → one Movement, in Transporte, at 13:50:00, and "Guardaste S/ 18.00 en Transporte". If its note had been changed in between → it stays in Comida as it was, and "Ya lo habías anotado".
- The same, but the pad comes back and the Amount is corrected to S/ 20.00 before the tap on Transporte → one Movement, of S/ 20.00, in Transporte. The S/ 18.00 is not stored any more.
- "Ya lo habías anotado" is on screen, with S/ 18.00. `.` → it stays. Delete, and then `5` → `185`, the usual question, and a tap on Comida adds a second Movement, of S/ 185.00. The first stays as it was.
- Opened 31 Aug, day untouched, saved 1 Sep 00:05 → 1 Sep 00:05. With 31 Aug picked → 31 Aug 00:05, and the day reads "Ayer".
- In December the Months counted are September, October and November; in February 2027, November to January. 2026-08-31 23:59:59 is out, 2026-09-01 00:00:00 is in.
- A Movement dated 30 Nov counts in December if it was saved on 30 Nov, and does not if it was saved on 2 Dec.
- Comida 1 use (3 Nov), Ropa 2 (3 Oct) → Ropa, Comida. With 2 uses each → Comida, Ropa. Never used and created together: "comida", "Éxitos", "Ropa".
- Order Comida, Transporte, Mercado, Viajes, Mascotas, with N = 3. Saved in most recently, latest first: Mascotas, Viajes → Comida, Transporte, Mascotas. Comida, Mascotas → the same three. Mercado, Mascotas → Comida, Transporte, Mercado. Only Comida → Comida, Transporte, Mercado. With N = 5 → all, in order.
- With "Comida" as a Spend: "comida " is taken for a Spend and free for an Income. With "Año", "Ano" is free. Note "  Menú con Ana " → "Menú con Ana".

## VoiceOver

The Android product requirements commit to all of capture. Its ADR 028 spells out the Category and the missing Amount; the rest is what the app says.

- A Category says what it does before the tap: "Guardar S/ 18.00 en Comida". With no Amount it says only its name.
- The missing Amount is read aloud, and so are a failed save and a missing Account. The same answer is read again on each new tap. The quiet question is not announced.
- The Amount is read after each key: "S/ 1,250.5", "S/ 18, punto", "Sin monto". A refused key reads it again.
- Keys: the digit, "Punto decimal", "Borrar", with the extra action "Borrar todo".
- Details: "Con qué: Yape" (action "Cambiar con qué"), "Cuándo: hoy" ("Cambiar el día"), "Nota: menú con Ana" ("Cambiar la nota"), or "Agregar una nota".
- "Más categorías", "Nueva categoría", "Agregar Yape", "Agregar otra", "Cerrar".

## Later

- Step 3: "Deshacer" on the message after a save, which brings the pad back with everything but the Category, and with rules of its own for the hour, the id and the prompt: `undo.md`. From then on that message lasts 10 seconds, not four.
- Step 7: creating a Category or an Account from the pad, and the pages that manage them. Until then the seed is what there is, and the parts marked "step 7" are not shown. `accounts.md` and `categories.md` say the rest.
