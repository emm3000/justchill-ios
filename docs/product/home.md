# Inicio, home with the Month

## What it is for

It answers "how am I doing this Month" before anything else: what was spent, and how that compares with a month ago; or, with a Monthly limit, what is left of it. Below, it lists the Month's days with their Movements.

## What the person sees

- The Month's name as the title: "Diciembre", or "Diciembre 2025" when it is not this year. It opens the choice of Month.
- The answer: a label, one big figure, one sentence.
- The month line.
- Only when money came in: "Entró" and "Diferencia" (the Net). In the current Month with a limit: "Gastaste", and "Entró" when money came in.
- Sometimes, the card that offers a limit (`monthly-limit.md`).
- The days, newest first, each with its name, what was spent that day, and its Movements.
- Anotar, the main action, always at hand. It opens the amount pad.

| State | What is shown |
|---|---|
| Nothing noted ever | "Todavía no anotas nada" and "Empieza con lo último que gastaste. Aquí verás cuánto llevas en el mes y en qué se va." No figure. The title does not open the choice of Month |
| With data | The answer and the days |
| Nothing this Month, but Movements in others | The answer stays, with nothing spent (see the table of every case). Below: "Aún no hay nada en diciembre" and "Lo que anotes este mes aparecerá aquí, día por día." |
| Nothing in a closed Month | The same, with "No anotaste nada en noviembre" and "Elige otro mes para ver tus gastos día por día." |
| Loading | The title only. An indicator appears if the wait is noticeable (Android waits 0.3 s). Never a zero, nor one of the empty texts |
| Could not be read | "No pudimos leer tus movimientos", "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla." and "Reintentar". No figure |
| Read before, and now it fails | What was on screen stays. Above it: "Puede que falte lo último", "No pudimos volver a leer tus movimientos." and "Reintentar" |

"Nothing noted ever" means no live Movement in the whole ledger. Loans do not count, and neither does a limit.

The month line is there whenever the figure is. The limit is read together with the Movements: if either fails, the Month could not be read, with the texts above. So a Month is never shown first without its limit and then with it.

## What each action does

- **Title**: opens the choice of Month, headed with month and year ("Diciembre 2026"). It offers the Months from the first Movement to the current one, and a calendar of the Month shown with what was spent under each day.
- **A Month**: Inicio shows it, and the choice stays open. The current Month is always among the options, and it is the way back from a closed one.
- **A row**: opens the page of that Movement (`edit-movement.md`).
- **A day**: closes the choice and takes the list to that day. Only days with a Movement can be tapped, also when it is only an Income or is dated after today.
- **"Reintentar"**: reads again. With nothing on screen it goes back to loading; with a Month on screen, that Month and its notice stay until the answer comes. Coming back to Inicio after a failure also reads again.
- **After a save on the pad**: Inicio shows the Month of that Movement, closed or current, at the top. The message is in `amount-pad.md`.

Text under the calendar: "Debajo de cada día, lo que gastaste. Toca uno para ir a él." In a Month with nothing, its empty title takes that place. If the Month chosen cannot be read, the calendar's place says "No pudimos leer este mes" with "Reintentar", and another Month can still be chosen.

## The rules

**The answer, with no limit.** The label is "Gastaste" for the current Month and "Gastaste en noviembre" for a closed one. The figure is all the Spends of the Month. A Month is closed from the day after its last one. The figure includes Movements dated after today, which only a clock that was moved back can leave. So the days always add up to the figure. Uncategorized Spends count like any other. An Income never changes the figure.

**The sentence, current Month with no limit.** The first row that applies:

| When | Sentence |
|---|---|
| The ledger already existed a month ago: its first Movement, Spend or Income, is dated on or before the same day of the Month before | "S/ 142.50 menos que hace un mes", "S/ 0.01 más que hace un mes" or "Lo mismo que hace un mes" |
| Every Movement in the ledger is dated today | "Contando desde el 27 de diciembre" |
| Otherwise | "En lo que va de diciembre" |

The comparison is Spends from day 1 to today against day 1 to the same day of the Month before. If that Month is shorter, it counts whole, and its last day stands for "the same day". Movements dated after today stay out of it. A Month before with nothing spent is still compared.

**The sentence, closed Month with no limit.** Whole against whole: "S/ 110.00 más que en octubre", "… menos que en octubre" or "Lo mismo que en octubre". It is compared when the first Movement of the ledger is dated in the Month before or earlier. Otherwise there is no sentence.

**With a limit.** Which limit a Month has is in `monthly-limit.md`. Left to spend is that limit minus all the Spends of the Month, so Movements dated after today count, Uncategorized ones too, and an Income never does. A Month is over its limit from one cent above it; at exactly the limit it is not. The limit takes the place of the comparison with the Month before.

- **Current Month.** The label is "Te quedan", or "Te pasaste" when it is over, in `attention` and with a warning sign. The figure is Left to spend, without a sign: over the limit, it is by how much.
- **For each day**: Left to spend divided by the days left, today included, dropping the fraction of a cent.
- **Closed Month.** The label and the figure are those of a closed Month with no limit, never "Te quedan". The sentence compares the whole Month with the limit it had, and says nothing of the Month before.
- **How a limit is written**: in whole soles, "S/ 1,800". Every other Amount keeps its two decimals. A Restore can bring a limit with cents: they are cut off where the limit is written, and still count in every calculation.

**The answer in every case.** In each group, the first row that applies:

| Month | When | Label | Figure | Sentence |
|---|---|---|---|---|
| Current, no limit | The ledger already existed a month ago | "Gastaste" | Spends of the Month | "S/ 142.50 menos que hace un mes", "S/ 0.01 más que hace un mes" or "Lo mismo que hace un mes" |
| | Every Movement in the ledger is dated today | "Gastaste" | Spends of the Month | "Contando desde el 27 de diciembre" |
| | Otherwise | "Gastaste" | Spends of the Month | "En lo que va de diciembre" |
| Current, with a limit | Over the limit | "Te pasaste" | What went over | "Gastaste S/ 1,886.40 de S/ 1,800" |
| | Every Movement in the ledger is dated today | "Te quedan" | Left to spend | "Contando desde el 27 de diciembre" |
| | Nothing left, or less than one cent for each day | "Te quedan" | Left to spend | "Gastaste S/ 1,800.00 de S/ 1,800" |
| | Today is the last day of the Month | "Te quedan" | Left to spend | "Para hoy, el último día del mes" |
| | Otherwise | "Te quedan" | Left to spend | "S/ 128.50 por día hasta el 31", with the number of the last day |
| Closed, no limit | The first Movement of the ledger is dated in the Month before or earlier | "Gastaste en noviembre" | Spends of the Month | "S/ 110.00 más que en octubre", "… menos que en octubre" or "Lo mismo que en octubre" |
| | Otherwise | "Gastaste en noviembre" | Spends of the Month | None |
| Closed, with a limit | Always | "Gastaste en noviembre" | Spends of the Month | "S/ 210.00 menos que tu límite de S/ 1,800", "S/ 90.00 más que tu límite de S/ 1,500" or "Lo mismo que tu límite de S/ 1,590" |

A Month with nothing noted, or with only Incomes, follows the same table with S/ 0.00 spent. With nothing noted ever, or when the Month could not be read, there is no label, figure or sentence.

**The month line.** It is the Running spend: it starts at zero, rises on each day by what was spent that day, stays level on a day with no Spend, and never goes down. It ends in a dot, today or on the last day of a closed Month. It is never a projection. A Movement dated after today is in the figure and not in the line.

- **The days** take the whole width: day 15 of 30 is half way. The ends are named "1 dic" and "31 dic", with the short months of `amount-pad.md`.
- **It has one reference at a time**, with its name beside it:

| Month | Reference | Its name |
|---|---|---|
| With a limit, current or closed | A dotted level line at the limit | "Límite S/ 1,800" |
| No limit, and the sentence compares | The line of the Month before, in a quieter tone, whole: also the days after today's | "Noviembre" |
| No limit, no comparison | None | None |

- **The Month before**, when it is longer than this one: in the current Month its extra days are left out; in a closed Month its last point carries its whole figure. If it spent nothing in the days drawn, neither its line nor its name is there, and the sentence compares all the same.
- **Height.** Zero is the bottom. The top is the highest of what is drawn: the line up to today, and the limit or the last point of the Month before. So under the limit, the limit is the top.
- **Colour.** The current Month is in `accent`. Over the limit, the part of the line above the limit and the dot are in `attention`. At exactly the limit there is no such part. If only a Movement dated after today takes the Month over, the line does not cross and the dot is in `attention`. A closed Month is in one neutral colour, also when it went over.
- **The first day.** In the current Month, while every Movement in the ledger is dated today, there is only the dot, with "Tu línea empieza aquí". With a limit, its dotted line is there too. The dot leaves free room above, so it does not look like a full Month.
- The line stops a little before the dot. On day 1 with little or nothing spent there is no room for it, and only the dot is seen. With nothing spent the line lies on the bottom.
- The line does nothing when tapped.

**Under the line.** In the current Month with a limit: "Gastaste" with all the Spends of the Month, always, also at S/ 0.00; and "Entró" when the Month has an Income. "Diferencia" is not there. Every other Month follows the next rule.

**Entró and Diferencia.** With no limit, or in a closed Month, both appear only when the Month has an Income. Diferencia is Income minus Spend for the whole Month. Above zero it has `+` and the income colour; at zero, no sign; below zero, `−` and a neutral colour.

**Days.** Newest first. A day dated after today goes above today. Names: "Hoy"; "Ayer, sábado 26"; otherwise "Viernes 25". A day's total is its Spends only, and a day with only Incomes shows no total. Days without Movements are not listed.

**Rows in a day.** Latest Occurred at first; on the same second, by the Movement's id, ascending, so the order never changes between reads.

**A row:**

- Title: the note, without spaces at its ends; with no note, the Category's name; with neither, "Sin categoría".
- Second line: the Category, then the Account, as "Comida · Efectivo". The Category is left out when it equals the title, ignoring case. An Account with no name is left out. With nothing to say there is no second line.
- Icon and colour are the Category's. With no Category: the `wallet` icon and no colour.
- Amount: a Spend has no sign and is neutral; an Income has `+` and the income colour.

**Deleted.** A deleted Movement counts nowhere. A Movement whose Category was deleted stays, still counts, and reads "Sin categoría". The name of its Account is shown even if the Account was deleted. When the last Movement of the ledger is deleted, Inicio returns to the current Month and the choice of Month closes.

**Midnight.** Today, the day names, the comparison and the figure change together at local midnight, and also when the app comes back to the front. If the current Month was shown, Inicio moves to the new one. A closed Month that was chosen stays.

**One Month at a time.** The figures of one Month never appear under the title of another, not even while the new one is being read. The ledger's age and its rows are read together, so no comparison flashes and then changes. When a Movement or the limit is written, the Month stays on screen and its figures update.

**Months offered.** Every Month, including those with nothing, from the earliest to the latest of these: the first Movement's Month (earliest only), the one shown, the current one. A later Month that holds a Movement does not extend the list. Names have three letters: "Dic" or "Sep" this year, "Dic 2025" otherwise.

**Calendar.** Weeks start on Monday. The Amount under a day is short, rounded to the nearest and with halves up: under one sol, "<1"; under a thousand, whole soles; then `k` and `M`, with one decimal under ten and none from ten on, and never ".0".

**Money** is written "S/ 1,234.56": comma for thousands, always two decimals, the sign before the symbol, and a space that does not break.

## Worked examples

Today is Sunday 27 December 2026, the ledger is old and no Month has a limit, unless the example says otherwise.

- Spends 12.50 on 1 Dec and 18.00 on 27 Dec → figure S/ 30.50.
- Spends 18.00 on 27 Dec and 9.00 on 28 Dec → figure S/ 27.00; the comparison uses 18.00.
- November: 1,300.00 on the 27th and 290.00 on the 28th. December: 1,157.50 → "S/ 142.50 menos que hace un mes".
- November 10.00 on the 1st, December 10.01 → "S/ 0.01 más que hace un mes". December 10.00 → "Lo mismo que hace un mes".
- First Movement ever on 27 Nov → compared. On 28 Nov, and another today → "En lo que va de diciembre". An Income on 27 Nov counts as the first Movement too.
- Today 31 Dec, first Movement ever on 30 Nov → compared.
- Two Movements, both today, and no other → "Contando desde el 27 de diciembre". The next day → "En lo que va de diciembre". The only Movement dated 28 Dec, after today → "En lo que va de diciembre".
- Today 3 Feb 2027 → 1 to 3 Feb against 1 to 3 Jan. Today 1 Jan 2027 with nothing noted, and 24.00 spent on 1 Dec → "S/ 24.00 menos que hace un mes".
- November closed with 1,590.00, October 1,480.00 → "Gastaste en noviembre", S/ 1,590.00, "S/ 110.00 más que en octubre". With an Income of 3,200.00 → "Entró" +S/ 3,200.00, "Diferencia" +S/ 1,610.00.
- November closed, first Movement ever on 1 Nov → no sentence. First on 31 Oct → compared. On 30 November, November is still current; on 1 December it is closed.
- Income 3,200.00, Spends 1,157.50 → "Diferencia" +S/ 2,042.50. Income 50.00, Spends 1,000.00 → −S/ 950.00, neutral.
- Today: Spends 18.00 and 12.50, Income 3,200.00 → day total S/ 30.50. Only the Income → no total.
- Movements on 27 and 28 Dec → "Lunes 28", then "Hoy". On 26 Dec → "Ayer, sábado 26". On 25 Dec → "Viernes 25".
- 30 Nov 23:59:59 belongs to November; 1 Dec 00:00:00 to December.
- Same day, 08:00 and 20:00 → 20:00 first. Both at 08:00 with ids `a` and `b` → `a`, `b`.
- Note "Almuerzo", Comida, Efectivo → "Almuerzo" / "Comida · Efectivo". No note → "Comida" / "Efectivo". Note "comida " → "comida" / "Efectivo". "Almuerzo" with its Category deleted → "Almuerzo" / "Sin categoría · Efectivo".
- First Movement in January 2025 → Months offered from "Ene 2025" to "Dic".
- Under a day: 0.99 → `<1`; 270.49 → `270`; 270.50 → `271`; 999.50 → `1k`; 1,234.56 → `1.2k`; 9,950.00 → `10k`; 12,499.00 → `12k`; 1,234,567.89 → `1.2M`.

With a limit of S/ 1,800 in every Month, unless the example says otherwise:

- Spends 1,157.50 → "Te quedan", S/ 642.50, "S/ 128.50 por día hasta el 31": five days, from the 27th to the 31st. With an Income of 3,200.00, under the line: "Gastaste" S/ 1,157.50 and "Entró" +S/ 3,200.00.
- 1 January 2027, nothing spent → S/ 1,800.00, "S/ 58.06 por día hasta el 31" (58.0645…). 10 February 2027, 800.00 spent → S/ 1,000.00, "S/ 52.63 por día hasta el 28", for 19 days.
- 1,700.00 spent: on 30 Dec → S/ 100.00, "S/ 50.00 por día hasta el 31". On 31 Dec → S/ 100.00, "Para hoy, el último día del mes".
- The limit just reached, 1,800.00 → "Te quedan", S/ 0.00, "Gastaste S/ 1,800.00 de S/ 1,800". The same on 31 Dec.
- 1,799.96 → "Te quedan", S/ 0.04, "Gastaste S/ 1,799.96 de S/ 1,800": four cents do not make one for each of five days. 1,799.95 → "S/ 0.01 por día hasta el 31". One cent left on 31 Dec → "Para hoy, el último día del mes".
- One cent over, 1,800.01 → "Te pasaste", S/ 0.01. One sol over, 1,801.00 → "Te pasaste", S/ 1.00, "Gastaste S/ 1,801.00 de S/ 1,800". 1,886.40 → S/ 86.40.
- A Month with only Incomes, 3,200.00 → "Te quedan", S/ 1,800.00, "S/ 360.00 por día hasta el 31". Under the line: "Gastaste" S/ 0.00 and "Entró" +S/ 3,200.00.
- Only one Spend, 100.00 on 28 Dec, after today → "Te quedan", S/ 1,700.00, "S/ 340.00 por día hasta el 31". The line lies on the bottom.
- Limit 100: 100.00 on 1 Dec and 300.00 on 28 Dec, after today → "Te pasaste", S/ 300.00, "Gastaste S/ 400.00 de S/ 100". The line ends at the limit without crossing it, and its dot is in `attention`.
- First Movement ever today, 12.00 → "Te quedan", S/ 1,788.00, "Contando desde el 27 de diciembre", the dot and "Tu línea empieza aquí". First ever today, 1,801.00 → "Te pasaste", S/ 1.00, "Gastaste S/ 1,801.00 de S/ 1,800".
- November closed with 1,590.00 → "Gastaste en noviembre", S/ 1,590.00, "S/ 210.00 menos que tu límite de S/ 1,800". With 1,500 → "S/ 90.00 más que tu límite de S/ 1,500". With 1,590 → "Lo mismo que tu límite de S/ 1,590". With 1,800.50, from a Restore → "S/ 210.50 menos que tu límite de S/ 1,800". With an Income, "Entró" and "Diferencia" as with no limit.
- 1,800 set for the first time in December → November is compared with October, as with no limit. 2,000 set in December over the 1,800 of November → November still says 1,800.
- 31 December, 1,700.00 spent, and midnight comes → January: "Te quedan", S/ 1,800.00, "S/ 58.06 por día hasta el 31".

The line, with no limit:

- November 1,300.00 on the 27th and 290.00 on the 28th, December 1,157.50 → the line of November ends higher, on its day 30, at 1,590.00, which is the top.
- 3 February 2027; January spent 10.00 on the 28th and 90.00 on the 29th → its line has 28 days and ends at 10.00. With February closed, it ends at 100.00.
- 27 February 2027; January spent only on the 31st → no line and no name for January. The sentence still compares.

## VoiceOver

The Android product requirements commit to the Month's summary; the rest is what the app says.

- The answer is one stop: label, figure, sentence. "Entró" with its Amount is one stop, and so is "Diferencia". With a limit, "Gastaste" under the line with its Amount is one too.
- The month line is one stop, with one sentence and nothing else. Its ends and its names are not read apart:

| Month | When | What it says |
|---|---|---|
| Current, no limit | The sentence compares | "Llevas S/ 1,157.50 gastados al 27 de diciembre, S/ 142.50 menos que hace un mes", "…, S/ 0.01 más que hace un mes" or "…, lo mismo que hace un mes" |
| | Every Movement is dated today | "Llevas S/ 12.00 gastados al 27 de diciembre, contando desde el 27 de diciembre" |
| | Otherwise | "Llevas S/ 62.00 gastados al 27 de diciembre" |
| Current, with a limit | Over it | "Llevas S/ 1,886.40 gastados en diciembre. Tu límite es S/ 1,800 y te pasaste S/ 86.40" |
| | Otherwise, also on the first day | "Llevas S/ 1,157.50 gastados en diciembre. Tu límite es S/ 1,800 y te quedan S/ 642.50" |
| Closed, no limit | The sentence compares | "Gastaste S/ 1,590.00 en noviembre, S/ 110.00 más que en octubre", "…, S/ 110.00 menos que en octubre" or "…, lo mismo que en octubre" |
| | Otherwise | "Gastaste S/ 1,590.00 en noviembre" |
| Closed, with a limit | Always | "Gastaste S/ 1,590.00 en noviembre, S/ 210.00 menos que tu límite de S/ 1,800", "…, S/ 90.00 más que tu límite de S/ 1,500" or "…, lo mismo que tu límite de S/ 1,590" |

With "al 27 de diciembre" the Amount is what the line draws, up to today. With "en diciembre" it is the whole Month, with Movements dated after today.
- A day is a heading with its total. A row is one stop with its title, second line, type and Amount: "Gasto S/ 18.00", "Ingreso S/ 3,200.00". Its action is "Ver el movimiento".
- Calendar days: "jueves 24 de diciembre, gastaste S/ 1,234.56"; "Hoy, domingo 27 de diciembre, …"; "…, no gastaste nada" (only Incomes); "…, nada anotado"; and only the name for a day still to come. The action is "Ir a este día".
- The title's action is "Cambiar de mes". A Month is read in full, "Noviembre 2026". Anotar says "Anotar movimiento", and loading says "Cargando".

## Later

- Step 2: "Traer una copia" when nothing was ever noted.
- Step 3: "Buscar", beside the title (`search.md`).
- Step 4: all that this document says of the limit and of the month line, and the card in `monthly-limit.md`. Until then Inicio shows the states with no limit, without the line.
- Steps 5, 6 and 7: Deudas, Resumen, "Ajustes" (`settings.md`).
- Step 8: the welcome before the first Movement (`first-open.md`).
