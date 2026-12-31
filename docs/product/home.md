# Inicio, home with the Month

## What it is for

It answers "how am I doing this Month" before anything else: what was spent, and how that compares with a month ago. Below, it lists the Month's days with their Movements.

## What the person sees

- The Month's name as the title: "Diciembre", or "Diciembre 2025" when it is not this year. It opens the choice of Month.
- The answer: a label, one big figure, one sentence.
- Only when money came in: "Entró" and "Diferencia" (the Net).
- The days, newest first, each with its name, what was spent that day, and its Movements.
- Anotar, the main action, always at hand. It opens the amount pad.

| State | What is shown |
|---|---|
| Nothing noted ever | "Todavía no anotas nada" and "Empieza con lo último que gastaste. Aquí verás cuánto llevas en el mes y en qué se va." No figure. The title does not open the choice of Month |
| With data | The answer and the days |
| Nothing this Month, but Movements in others | The answer stays, with S/ 0.00 and its comparison. Below: "Aún no hay nada en diciembre" and "Lo que anotes este mes aparecerá aquí, día por día." |
| Nothing in a closed Month | The same, with "No anotaste nada en noviembre" and "Elige otro mes para ver tus gastos día por día." |
| Loading | The title only. An indicator appears if the wait is noticeable (Android waits 0.3 s). Never a zero, nor one of the empty texts |
| Could not be read | "No pudimos leer tus movimientos", "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla." and "Reintentar". No figure |
| Read before, and now it fails | What was on screen stays. Above it: "Puede que falte lo último", "No pudimos volver a leer tus movimientos." and "Reintentar" |

"Nothing noted ever" means no live Movement in the whole ledger. Loans do not count.

## What each action does

- **Title**: opens the choice of Month, headed with month and year ("Diciembre 2026"). It offers the Months from the first Movement to the current one, and a calendar of the Month shown with what was spent under each day.
- **A Month**: Inicio shows it, and the choice stays open. The current Month is always among the options, and it is the way back from a closed one.
- **A day**: closes the choice and takes the list to that day. Only days with a Movement can be tapped, also when it is only an Income or is dated after today.
- **"Reintentar"**: reads again. With nothing on screen it goes back to loading; with a Month on screen, that Month and its notice stay until the answer comes. Coming back to Inicio after a failure also reads again.
- **After a save on the pad**: Inicio shows the Month of that Movement, closed or current, at the top. The message is in `amount-pad.md`.

Text under the calendar: "Debajo de cada día, lo que gastaste. Toca uno para ir a él." In a Month with nothing, its empty title takes that place. If the Month chosen cannot be read, the calendar's place says "No pudimos leer este mes" with "Reintentar", and another Month can still be chosen.

## The rules

**The answer.** The label is "Gastaste" for the current Month and "Gastaste en noviembre" for a closed one. The figure is all the Spends of the Month. A Month is closed from the day after its last one. The figure includes Movements dated after today, which only a clock that was moved back can leave. So the days always add up to the figure. Uncategorized Spends count like any other. An Income never changes the figure.

**The sentence, current Month.** The first row that applies:

| When | Sentence |
|---|---|
| The ledger already existed a month ago: its first Movement, Spend or Income, is dated on or before the same day of the Month before | "S/ 142.50 menos que hace un mes", "S/ 0.01 más que hace un mes" or "Lo mismo que hace un mes" |
| Every Movement in the ledger is dated today | "Contando desde el 27 de diciembre" |
| Otherwise | "En lo que va de diciembre" |

The comparison is Spends from day 1 to today against day 1 to the same day of the Month before. If that Month is shorter, it counts whole, and its last day stands for "the same day". Movements dated after today stay out of it. A Month before with nothing spent is still compared.

**The sentence, closed Month.** Whole against whole: "S/ 110.00 más que en octubre", "… menos que en octubre" or "Lo mismo que en octubre". It is compared when the first Movement of the ledger is dated in the Month before or earlier. Otherwise there is no sentence.

**Entró and Diferencia.** Both appear only when the Month has an Income. Diferencia is Income minus Spend for the whole Month. Above zero it has `+` and the income colour; at zero, no sign; below zero, `−` and a neutral colour.

**Days.** Newest first. A day dated after today goes above today. Names: "Hoy"; "Ayer, sábado 26"; otherwise "Viernes 25". A day's total is its Spends only, and a day with only Incomes shows no total. Days without Movements are not listed.

**Rows in a day.** Latest Occurred at first; on the same second, by the Movement's id, ascending, so the order never changes between reads.

**A row:**

- Title: the note, without spaces at its ends; with no note, the Category's name; with neither, "Sin categoría".
- Second line: the Category, then the Account, as "Comida · Efectivo". The Category is left out when it equals the title, ignoring case. An Account with no name is left out. With nothing to say there is no second line.
- Icon and colour are the Category's. With no Category: the `wallet` icon and no colour.
- Amount: a Spend has no sign and is neutral; an Income has `+` and the income colour.

**Deleted.** A deleted Movement counts nowhere. A Movement whose Category was deleted stays, still counts, and reads "Sin categoría". The name of its Account is shown even if the Account was deleted. When the last Movement of the ledger is deleted, Inicio returns to the current Month and the choice of Month closes.

**Midnight.** Today, the day names, the comparison and the figure change together at local midnight, and also when the app comes back to the front. If the current Month was shown, Inicio moves to the new one. A closed Month that was chosen stays.

**One Month at a time.** The figures of one Month never appear under the title of another, not even while the new one is being read. The ledger's age and its rows are read together, so no comparison flashes and then changes. When a Movement is written, the Month stays on screen and its figures update.

**Months offered.** Every Month, including those with nothing, from the earliest to the latest of these: the first Movement's Month (earliest only), the one shown, the current one. A later Month that holds a Movement does not extend the list. Names have three letters: "Dic" or "Sep" this year, "Dic 2025" otherwise.

**Calendar.** Weeks start on Monday. The Amount under a day is short, rounded to the nearest and with halves up: under one sol, "<1"; under a thousand, whole soles; then `k` and `M`, with one decimal under ten and none from ten on, and never ".0".

**Money** is written "S/ 1,234.56": comma for thousands, always two decimals, the sign before the symbol, and a space that does not break.

## Worked examples

Today is Sunday 27 December 2026, and the ledger is old, unless the example says otherwise.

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

## VoiceOver

The Android product requirements commit to the Month's summary; the rest is what the app says.

- The answer is one stop: label, figure, sentence. "Entró" with its Amount is one stop, and so is "Diferencia".
- A day is a heading with its total. A row is one stop with its title, second line, type and Amount: "Gasto S/ 18.00", "Ingreso S/ 3,200.00".
- Calendar days: "jueves 24 de diciembre, gastaste S/ 1,234.56"; "Hoy, domingo 27 de diciembre, …"; "…, no gastaste nada" (only Incomes); "…, nada anotado"; and only the name for a day still to come. The action is "Ir a este día".
- The title's action is "Cambiar de mes". A Month is read in full, "Noviembre 2026". Anotar says "Anotar movimiento", and loading says "Cargando".

## Later

- Step 2: "Traer una copia" when nothing was ever noted.
- Step 3: a tap on a row opens the Movement (`edit-movement.md`); "Buscar", beside the title (`search.md`).
- Step 4: the monthly limit, which changes the answer; the card that offers it; the month line and its spoken sentence.
- Steps 5, 6 and 7: Deudas, Resumen, "Ajustes".
- Step 8: the welcome before the first Movement.
