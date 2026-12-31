# Buscar, finding a Movement in any Month

## What it is for

Finding a Movement without knowing its Month, and seeing how much a word, a Category or a range of Amounts adds up to. It looks in the whole ledger of Movements. Debts are not in it.

It opens from Inicio, with the action "Buscar" beside the title, which is there in every state of Inicio, also with nothing noted. In every example today is Sunday 27 December 2026.

## What the person sees

- A way back, and the search field, "Buscar". The keyboard opens the first time the page shows, and not when coming back to it.
- Two filters, "Categoría" and "Monto".
- What was found: a summary, then the Months, latest first, each with its rows.

| State | What is shown |
|---|---|
| Nothing asked: no word and no filter | "Busca en todos tus meses" and "Escribe una palabra o un monto, o elige una categoría." |
| Reading for the first time | An indicator, if the wait is noticeable, as in `home.md` |
| Reading something else, with results on screen | Those results stay until the new ones arrive |
| Found | The summary and the Months |
| Nothing found | A title, a line and, with a filter on, a button. Below |
| Could not be read | "No pudimos buscar en tus movimientos", "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla." and "Reintentar" |
| Read before, and now the same search fails | What was found, or that nothing was, stays. Above it: "Puede que falte lo último", "No pudimos volver a leer tus movimientos." and "Reintentar" |

The word, the filters and "Reintentar" always work. A failure never leaves the results of one search under another. Coming back to the page after a failure also reads again.

## The filters

Each one opens its own choice, which takes the keyboard away from the search field. While it is on, it looks chosen and says by what:

| Filter | Off | On |
|---|---|---|
| Categories | "Categoría" | "Transporte" for one, "2 categorías" for more |
| Amounts | "Monto" | "S/ 10 a S/ 50", "Desde S/ 10", "Hasta S/ 50", or "S/ 10" when both ends are the same |

Here and in the texts of nothing found, an Amount leaves out its cents when they are zero: "S/ 10", "S/ 10.50", "S/ 1,234".

**"Categorías"** has:

- A search, "Buscar una categoría", which waits for a tap before the keyboard opens and works as the one on the pad. With none found: "Ninguna categoría se llama así."
- Every live Category in two groups, "Gastos" and then "Ingresos", each in the pad's order. A group with none is not shown.
- A tap chooses one, and another takes it out. Several can be chosen, of either type. Each tap searches by itself, with the choice still open.
- "Listo", which closes it, and "Quitar", only with one chosen, which takes them all out and closes it.
- If they cannot be read: "No pudimos leer tus categorías", the same advice as above, and "Reintentar".

**"Monto"** has:

- Two fields, "Desde" ("Sin mínimo" when empty) and "Hasta" ("Sin máximo" when empty). The keyboard opens on the first. "S/ " shows before what is typed, and leaves with the last digit.
- "Listo", and "Quitar", only with something typed, which takes the range out and closes it.
- **It applies when it closes**, in whatever way: "Listo", the keyboard's own key or closing it. It opens again with the range that is on.

## The rules

**What the word finds.** A Movement is found when any of these is true:

1. Its note contains the word.
2. The name of its live Category contains the word.
3. The word is an Amount, and the Movement has exactly that Amount.

Capitals and accents do not matter, and `n` and `ñ` are the same. (Android ignores the marks of `á é í ó ú ü ñ` only; here every mark is ignored, as in the search of Categories.) Spaces at the ends do not count. Everything else is looked for as typed, as one piece and not word by word, signs like `%` and `_` included. It finds an Income as well as a Spend. It does not look in the name of the Account, in the date, or in the words "Sin categoría".

**When a word is an Amount.** In this order:

1. Take away the spaces at the ends, and an `S/` or `s/` at the start with the spaces after it.
2. If there is no point, and the last comma has one or two digits after it and nothing more, that comma is the decimal point.
3. Take away every other comma: they separate thousands.
4. What is left has to be digits, with nothing else or with a point and one or two decimals.

Then the note and the Category are searched for both spellings: as typed, and as these steps leave it. A number too big to be an Amount is only text. (In Android `s/` does not count and every comma is taken away, so there `1,5` finds S/ 15.00.)

**The Categories.** A Movement passes when its Category is any of those chosen. One with no Category passes only when none is chosen. A chosen Category that is deleted leaves the filter, and with none left the filter is off. A new name shows by itself.

**The Amounts.** Both ends are included, and either can be left open.

- Up to 7 whole digits and 2 decimals. The point can be typed as a comma: `10,5` is S/ 10.50. Here a comma is always the point and never separates thousands, unlike in the word. What does not fit is refused and the field stays as it was. A pasted Amount can bring `S/` and spaces around it.
- With the ends the wrong way round they are put in order. That comes first, and the rule of zero applies to the ends already in order.
- "Desde" at zero is the same as empty. "Hasta" at zero stays, and finds nothing. A point alone is zero.

**All together.** A Movement has to pass the word, the Categories and the Amounts. What is empty lets everything pass.

**When it searches.** By itself, with no button. With a word there is a pause of 0.25 seconds after the last change, so typing quickly searches once. With only filters, at once. When everything is cleared, the results leave at once. A space added at the end does not search again. An answer to an earlier search never shows under a later one.

**The most it shows** is 200 Movements, the latest ones that pass. Older ones are left out, and the summary says it: "Solo cuenta los 200 movimientos más recientes." It never stops looking before it has 200 or has read the whole ledger.

**Order.** Latest Occurred at first; on the same second, by the Movement's id, ascending, as in `home.md`. (Android leaves the tie to the database.)

**The summary** counts what is shown and adds up Spends and Incomes apart. They are never subtracted.

| What was found | Text |
|---|---|
| Only Spends | "3 movimientos, S/ 56.50" |
| Only Incomes | "2 movimientos, +S/ 6,400.00", the Amount in the income colour |
| Both | Three lines: "3 movimientos", "Gastaste S/ 20.00", "Entró +S/ 3,200.00", the last Amount in the income colour |
| One | "1 movimiento, S/ 18.00" |

**A Month** has a title and a total, both only of what was found in it.

- The title: "Diciembre, 2 movimientos", "Noviembre, 1 movimiento", or "Noviembre 2025, 1 movimiento" in another year.
- In the Month where the 200 stop, if more of that same Month were left out: "Noviembre, los 2 más recientes", or "Noviembre, el más reciente" when only one is shown.
- The total: what was spent, "S/ 30.50". With no Spend in it, what came in, "+S/ 3,200.00" in the income colour. With both, only what was spent.

**A row** is the one of `home.md`, with the day at the start of its second line: "Martes 22 · Transporte · Efectivo". The day is "Hoy", "Ayer, sábado 26" or "Martes 22". The Category is left out when it equals the title, as there, and also when exactly one Category is chosen. The second line is never cut. A tap opens the Movement (`edit-movement.md`).

**Nothing found.** The title is "Nada" and what was asked, in this order: the word, the Categories, the Amounts.

| Asked | In the title |
|---|---|
| A word | "con «gimnasio»" |
| Categories | "en Transporte" or "en 2 categorías" |
| Amounts | "entre S/ 10 y S/ 50", "desde S/ 10", "hasta S/ 50" or "de S/ 10" |

| Filters on | Line with a word | Line with no word | Button |
|---|---|---|---|
| None | "Prueba con otra palabra o con el monto exacto." | — | None |
| Categories | "Prueba con otra palabra o busca en todas las categorías." | "Busca en todas las categorías." | "Quitar el filtro" |
| Amounts | "Prueba con otra palabra o busca en todos los montos." | "Busca en todos los montos." | "Quitar el filtro" |
| Both | "Prueba con otra palabra o busca en todas las categorías y todos los montos." | "Busca en todas las categorías y todos los montos." | "Quitar los filtros" |

The button takes out every filter and keeps the word.

**It follows the ledger.** A Movement changed, deleted or brought back shows by itself, also in the count and the totals. The names of the days change at local midnight.

**Coming back** from a Movement, the word, the filters and the place in the list are as they were, also if it was deleted. A different search starts at the top.

**What it forgets.** Everything, when the page is left or the app closes. It does not remember past searches.

## What is stored

Nothing. It reads the live rows of `transactions`, with the name, icon and colour of their live Category and the name of their Account, deleted or not. What was found and whether something was left out come from the same read.

## Worked examples

The ledger, from now on:

| | Type | Amount | Note | Category | Account | Day |
|---|---|---|---|---|---|---|
| 1 | Spend | S/ 12.50 | "Taxi al centro" | Transporte | Efectivo | 27 Dec |
| 2 | Spend | S/ 18.00 | "Café con Ana" | Comida | Yape | 22 Dec |
| 3 | Income | S/ 3,200.00 | None | Sueldo | BCP | 3 Dec |
| 4 | Spend | S/ 26.00 | "taxi" | Transporte | Yape | 6 Nov |
| 5 | Spend | S/ 15.50 | "Piso 18" | None | Efectivo | 5 Nov |
| 6 | Spend | S/ 40.00 | "Taxi y peaje" | Its Category "Viajes" was deleted | Yape | 6 Nov 2025 |

**The word**

- `taxi` → 1, 4 and 6. "3 movimientos, S/ 78.50". "Diciembre, 1 movimiento", S/ 12.50; "Noviembre, 1 movimiento", S/ 26.00; "Noviembre 2025, 1 movimiento", S/ 40.00. Left out: 2, 3 and 5.
- `TAXI ` → the same. `taxi centro` → nothing: 1 says "Taxi al centro".
- `cafe` → 2. `transp` → 1 and 4, by their Category. `viajes` → nothing: that Category was deleted. `yape` → nothing. `sin cat` → nothing.
- `18` → 2, by its Amount, and 5, by its note. Left out: 1, with S/ 12.50.
- `18.00` → 2 only: the note of 5 does not say "18.00". `S/ 18` and `s/ 18` → 2 and 5.
- `15` → nothing: S/ 15.50 is not S/ 15.00. `15.5` → 5. `15.` → nothing: it is text.
- `3,200` → 3, "1 movimiento, +S/ 3,200.00". A note "pago 3200" or "pago 3,200" would be found too. `3200` finds the first of those notes and not the second.
- `3.200,00` → nothing: it is text. `15,5` and `15,50` → 5, by its Amount. `1,5` → what is S/ 1.50, not S/ 15.00: here, nothing. `3,200,50` → what is S/ 3,200.50: here, nothing.
- `nino` finds "Niño", and `niño` finds "Nino". `10%` finds "descuento 10%" and not "descuento 10".

**The filters**

- Transporte → 1 and 4, "2 movimientos, S/ 38.50". The second line of 1: "Hoy · Efectivo". Left out: 6, whose Category is another.
- Transporte and Comida → 1, 2 and 4, and 1 says "Hoy · Transporte · Efectivo". Left out: 5, with no Category.
- Comida and Sueldo → 2 and 3: "2 movimientos", "Gastaste S/ 18.00", "Entró +S/ 3,200.00". December's total is S/ 18.00.
- Sueldo → 3, titled "Sueldo", with "Jueves 3 · BCP". December's total is +S/ 3,200.00.
- Desde `18`, Hasta `26` → 2 and 4. Left out: 5, with S/ 15.50, and 6, with S/ 40.00.
- Desde `26`, Hasta `18` → the same, "S/ 18 a S/ 26". Desde `15,5`, Hasta `15.50` → 5, "S/ 15.50".
- Desde `0`, Hasta `18` → "Hasta S/ 18": 1, 2 and 5. Desde `0` alone → no filter. Hasta `0` → "Nada hasta S/ 0". Desde `10`, Hasta `0` → "Hasta S/ 10".
- In a field: `12.34` and then `5` → `12.34`. `1,234` → `1,23`, S/ 1.23. `1.234` pasted → refused.

**Together**

- `taxi` with Transporte → 1 and 4. Left out: 6. And Desde `20` → 4 only. Left out: 1.
- `18` with Comida → 2. Left out: 5.
- `gimnasio`, Transporte, Desde `10`, Hasta `50` → "Nada con «gimnasio» en Transporte entre S/ 10 y S/ 50", "Prueba con otra palabra o busca en todas las categorías y todos los montos." and "Quitar los filtros". That button → "Nada con «gimnasio»" and "Prueba con otra palabra o con el monto exacto.", with no button.
- Only Desde `5000` → "Nada desde S/ 5,000", "Busca en todos los montos." and "Quitar el filtro".
- Transporte is deleted with `taxi` typed and that filter on → the filter is off: 1, 4 and 6.

**The most it shows**

- 205 Movements with "pollo" → the 200 latest, "200 movimientos, …" and "Solo cuenta los 200 movimientos más recientes." Exactly 200 → all, and nothing is said.
- The last two shown are of November, and the next one left out is of 5 November → "Noviembre, los 2 más recientes". If the next one left out is of 31 October → "Noviembre, 2 movimientos", and the summary still says that it counts the 200 latest.
- One old Movement with "pollo", and 205 later ones with "taxi" → `pollo` finds it.

**Coming back.** `taxi`, a tap on 4, and its Amount changes to S/ 30.00 → back in Buscar with `taxi`, "3 movimientos, S/ 82.50", in the same place. Deleted instead → "2 movimientos, S/ 52.50", and with "Deshacer" the three again.

## VoiceOver

- A filter says its name and, when it is on, its value: "Categoría", "Categoría: Transporte", "Monto: S/ 10 a S/ 50".
- The summary is one stop: "3 movimientos, gastaste S/ 20.00, entró S/ 3,200.00", followed by ". Solo cuenta los 200 movimientos más recientes." when it applies. It is read aloud when it has not changed for 1.5 seconds, and so is the title of nothing found. While typing, nothing is read.
- A Month is a heading: its title, then "gastaste S/ 30.50" or "entró S/ 3,200.00".
- A row is one stop, as in `home.md`, with the action "Ver el movimiento".
- In "Categorías", each one says whether it is chosen, with the action "Elegir" or "Quitar". The button "Quitar" says "Quitar el filtro" in both choices.
- A failure is read aloud, and so is "Puede que falte lo último" with its line.

## Later

- Nothing is planned. Searching by Account, by date or for Movements with no Category is not in the app.
