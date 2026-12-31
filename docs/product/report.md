# Resumen, the Month report

## What it is for

It answers "where did my money go this Month": what was spent, in which Categories, how the last Months compare, and with what it was paid. It only reads: nothing here changes the ledger. Loans never appear.

Two places: **Resumen**, one Month at a time, and the **page of a Category** in one Month. Money, the names of the days, loading and what makes a Month closed are as in `home.md`.

## What the person sees

- The Month's name as the title: "Diciembre", or "Diciembre 2025" when it is not this year. It opens the choice of Month.
- "Compartir el resumen", an action.
- The answer: a label, one big figure, and the comparison.
- "Entró" and "Salió", only when the Month has an Income.
- One closing sentence, only in a closed Month with an Income.
- "En qué se fue": the Categories.
- The last Months.
- "Con qué pagaste": the Accounts.

A section with nothing in it is not shown, title included.

| State | What is shown |
|---|---|
| Nothing noted ever | "Aún no hay qué resumir" and "Con tu primer gasto verás aquí en qué se va tu plata y cómo cambia de un mes a otro." No figure, nothing to share |
| With data | All of the above |
| Nothing this Month, but Movements in others | The answer with S/ 0.00 and its comparison. In place of the Categories: "Aún no hay nada en diciembre" and "Con tu primer gasto del mes verás aquí en qué se va tu plata." Then the last Months |
| Nothing in a closed Month | The same, with "No anotaste nada en noviembre" and "Elige otro mes para ver en qué se fue tu plata." |
| Only Incomes | S/ 0.00 with its comparison, "Entró", "Salió" at S/ 0.00, and the last Months. No Categories and no Accounts |
| Loading | The title only. Nothing to share |
| Could not be read | "No pudimos leer este mes", "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla." and "Reintentar". No figure, nothing to share |
| Read before, and now it fails | What was on screen stays, and can be shared. Above it: "Puede que falte lo último", "No pudimos volver a leer este mes." and "Reintentar" |

"Nothing noted ever" means no live Movement in the whole ledger. If that is what was read before and now it fails, it is "Could not be read", as in `debts.md`. The limits and the Accounts are read with the Movements: if any of them fails, the Month could not be read.

## What each action does

- **Title**: opens the choice of Month, headed with month and year ("Diciembre 2026"). It offers the same Months, with the same names, as Inicio. There is no calendar.
- **A Month**: Resumen shows it, from its top, and the choice closes. (On Inicio it stays open.)
- **A Category**: opens its page, for the Month on screen.
- **"Compartir el resumen"**: opens the system's share sheet with the text below. The app sends nothing and keeps nothing.
- **"Reintentar"**: reads again. With no figures on screen it goes back to loading; with figures, they and the notice stay until the answer comes. Coming back to Resumen after a failure also reads again.
- The last Months and the Accounts do nothing when tapped.

**Which Month is shown.** The current one when the app opens. After that Resumen keeps its own: choosing a Month here does not change Inicio, nor the reverse, and it is still there on coming back from another place, at the same height of the page. It is forgotten when the app closes.

**While another Month is read**, the one on screen stays, with its own title, and the title and the figures change together. If the new one cannot be read, its title comes with "No pudimos leer este mes". From loading or from a failure, the title changes at once and the page is loading. If two Months are chosen quickly, the last one wins.

**The choice of Month when things fail.** If the first Movement cannot be read, it offers from the one that was read before; if none was, from the Month on screen to the current one. With nothing noted ever, it offers only the current Month.

## The rules

**One set of figures.** The answer, the Categories, the Accounts and the text that is shared come from the same reading, so they always add up. When something is written, the figures update.

**The answer.** "Gastaste" in the current Month, "Gastaste en noviembre" in any other. The figure is all the Spends of the Month, the same as on Inicio with no limit: Movements dated after today and Uncategorized ones count, an Income never does. It never says what is left of the limit.

**The comparison** is the Monthly comparison of `home.md`, with the same rule for when there is one:

| Month | When | Text |
|---|---|---|
| Current | The ledger already existed a month ago | "S/ 142.50 menos que hace un mes", "S/ 0.01 más que hace un mes" or "Lo mismo que hace un mes" |
| Closed | The first Movement of the ledger is dated in the Month before or earlier | "S/ 110.00 más que en octubre", "… menos que en octubre" or "Lo mismo que en octubre" |
| Any | Otherwise | None. "Contando desde…" and "En lo que va de…" belong to Inicio |

**Entró and Salió.** "Entró" is the Incomes of the Month, with `+` and the income colour. "Salió" is its Spends, neutral. Each has a bar, and the larger of the two is the whole width.

**The closing sentence.** Only in a closed Month with an Income:

| When | Text |
|---|---|
| Spends above Incomes | "Gastaste S/ 110.00 más de lo que entró." |
| The same | "Gastaste todo lo que entró." |
| Spends below Incomes | "De cada S/ 100 que entraron, gastaste S/ 50 y te quedaron S/ 50." |

In the last one, the first number is Spends × 100 ÷ Incomes, rounded to the nearest whole, halves up, and the second is 100 minus it. If anything was spent it is at least 1, and it is never above 99. With nothing spent: "gastaste S/ 0 y te quedaron S/ 100".

**En qué se fue.** One row for each Category with Spends in the Month: its icon and colour, its name, its percentage, its Amount, and a bar. The Spends with no Category, or whose Category was deleted, are one row, "Sin categoría", in its place by Amount like the rest. It has the `wallet` icon and no colour, as in `home.md`, and its bar is neutral. (Android has another icon here. Different on purpose.)

- **Order**: the largest Amount first. On a tie, by name, ignoring case and accents, as in the pad; then by id, ascending. (Different from Android on purpose: it compares character by character, and leaves equal names to chance.)
- **Bar**: the largest Category is the whole width, and the others are measured against it.

**Percentages** are of the Spends of the Month, and always add up to 100:

1. For each Category, Amount × 100 ÷ Spends of the Month, dropping the fraction.
2. What is missing to reach 100 is given out one by one, to the Categories that dropped the largest fraction. On a tie, to the one higher in the list.

They are written "65 %". A Category left with 0 says "< 1 %", never "0 %", so what is read can add up to a little more than 100.

**The last Months.** Six Months ending in the one shown, oldest first, each with a bar and what was spent in it, whole.

- Months before the first Movement of the ledger, Spend or Income, are left out. Later ones stay, also with nothing.
- The section shows only with two Months or more and something spent in at least one of them.
- **Title**: "Tus últimos seis meses" in the current Month, "Los seis meses hasta noviembre" in any other. The number in words: dos, tres, cuatro, cinco, seis.
- **Under each bar**: the short name, "Dic" or "Sep", never with the year, and the Amount in whole soles, "1,158", rounded to the nearest and with halves up, as in the calendar of Inicio. (Different from Android on purpose: there an exact half goes to the even sol.)
- **When those do not fit** side by side, as with a large text size, each Month is a row with its full name and its exact Amount: "Diciembre", "S/ 1,157.50". Under them it keeps its bar, which lies, and the dotted mark of its limit.
- The Month shown stands out from the others. It is in `accent` only when it is the current one.

**The limit in the last Months.** A dotted line crosses the bar of each Month at the limit that Month had. Neighbouring Months with the same limit share one line; a Month with none has none. Beside the title, about the Months on screen:

| When | Text |
|---|---|
| No Month had a limit | Nothing |
| The Month shown has none, and another had | "Límite en puntos" |
| The Month shown has one, and every other limit is the same | "Límite S/ 1,800" |
| The Month shown has one, and another was different | "Límite de diciembre S/ 1,800" |

The tallest thing, bar or limit, takes the whole height.

**Any bar on this page**: nothing spent has no bar, and anything above zero has one that can be seen (Android: at least 3 % of the longest).

**Con qué pagaste.** One row for each Account with Spends in the Month: the icon of its type, its name, "17 movimientos" or "1 movimiento", and its Amount. Only Spends are counted. The largest first; on a tie, by name and then by id, as above. An Account that was deleted and still has Spends keeps its name, with a generic icon. It is what was spent with it, never a balance.

**Midnight.** The Month shown never moves by itself. If it was the current one, it becomes a closed one where it is: "Gastaste en diciembre", the comparison whole against whole, the closing sentence, and "Los seis meses hasta diciembre". It is so also when the figures cannot be read again.

**A Month after the current one**, which only a clock moved back can leave on screen, reads like a closed one, without comparison and without closing sentence.

## Sharing as text

Plain text, with every figure to the cent. The parts are separated by an empty line, and a part with nothing is left out:

```
Resumen de diciembre 2026
Gastaste S/ 1,157.50
S/ 142.50 menos que hace un mes

Entró: +S/ 3,200.00
Salió: S/ 1,157.50

En qué se fue:
– Comida: S/ 752.50 (65 %)
– Transporte: S/ 400.00 (35 %)
– Sin categoría: S/ 5.00 (< 1 %)

Tus últimos seis meses:
– Julio: S/ 1,640.00
– Agosto: S/ 1,520.00
– Septiembre: S/ 1,710.00
– Octubre: S/ 1,480.00
– Noviembre: S/ 1,590.00
– Diciembre: S/ 1,157.50

Con qué pagaste:
– Yape: S/ 757.50 (17 movimientos)
– Efectivo: S/ 400.00 (1 movimiento)

— JustChill
```

- The first line always has the year.
- The second is the label and the figure: "Gastaste en noviembre S/ 1,590.00".
- With no comparison, the third line is not there.
- The closing sentence goes under "Salió".
- With no Income there is no "Entró" and no "Salió".
- In a Month with nothing noted, "Aún no hay nada en diciembre" or "No anotaste nada en noviembre" takes the place of "Entró" and "Salió".
- A Month that had a limit adds it: "– Diciembre: S/ 1,157.50 (límite S/ 1,800)".
- Each row starts with `–`, and the last line with `—`.

## The page of a Category

The Spends of one Category in the Month it was opened from. The Month cannot be changed here. The title is its name, or "Sin categoría". From top to bottom:

- "En diciembre", or "En diciembre 2025" when it is not this year; what was spent in it that Month; and one line with its share and its comparison: "65 % de lo que gastaste. S/ 52.50 más que hace un mes."
- The last Months, as in Resumen, with what was spent in this Category. No limit is drawn: a Category has none.
- "Diciembre" (or "Diciembre 2025") with "2 movimientos", and one row for each Spend.

| State | What is shown |
|---|---|
| Nothing in it that Month | S/ 0.00, the comparison without the share, the last Months, and in place of the title and the rows: "Aún no hay gastos aquí en diciembre." or, in a closed Month, "No hay gastos aquí en noviembre." With the year when it is not this one |
| Loading | The title, with the name it had in Resumen |
| Could not be read | "No pudimos leer esta categoría", "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla." and "Reintentar" |
| Read before, and now it fails | What was on screen stays. Above it: "Puede que falte lo último", "No pudimos volver a leer esta categoría." and "Reintentar" |
| The Category was deleted meanwhile | The title with the name it had, "Esta categoría ya no existe" and "Lo que gastaste en ella sigue en Resumen, en «Sin categoría»." |

**The share** is the percentage of its row in Resumen, "< 1 % de lo que gastaste." included. With nothing spent in it there is none.

**The comparison** follows the rule of the Month, with the Spends of this Category. What counts is the age of the ledger, not of the Category: one used for the first time this Month is compared with zero. With neither share nor comparison there is no line.

**The last Months** leave out those before the first Movement of the ledger, not of the Category. If nothing was spent in it in any of them, the section is not shown.

**The rows.** Only Spends, in the order of the rows of Inicio, the latest first.

- Title: the note; with no note, the name of the Category.
- Second line: the day and the Account. "Hoy · Yape", "Ayer · Yape", otherwise "Viernes 25 · Yape", also for a day after today.
- The Amount has no sign.
- A tap opens the Movement.

**If something changes while it is open**, the page changes too: a new name, a new Amount, a Movement moved to another Category. When the last one leaves, the page stays, with nothing in it. At midnight "Hoy" and "Ayer" move, and a Month that ends becomes a closed one, as in Resumen.

## Worked examples

Today is Sunday 27 December 2026, and the ledger is old, unless the example says otherwise.

- The Month of the text above → "Gastaste", S/ 1,157.50, "S/ 142.50 menos que hace un mes". Comida 65 %, Transporte 35 %, Sin categoría "< 1 %": 65.01, 34.55 and 0.43 give 65, 34 and 0, and the one missing goes to Transporte.
- Three Categories with S/ 1.00 each, Casa, Comida and Ropa → 34 %, 33 %, 33 %, in that order.
- S/ 5.00, S/ 3.32 and S/ 1.68 → 50 %, 33 %, 17 %. S/ 6.00 and S/ 4.00 → 60 %, 40 %. Only one Category → 100 %.
- "Ropa" and "comida" with the same Amount → "comida" first.
- Spends 18.00 on 27 Dec and 9.00 on 28 Dec, after today → S/ 27.00; the comparison uses 18.00.
- November, closed: Incomes 3,200.00 and Spends 1,590.00 → "Gastaste en noviembre", S/ 1,590.00, "S/ 110.00 más que en octubre", "Entró" +S/ 3,200.00, "Salió" S/ 1,590.00, "De cada S/ 100 que entraron, gastaste S/ 50 y te quedaron S/ 50." (49.69).
- The same Incomes with other Spends → 3,199.99: "… gastaste S/ 99 y te quedaron S/ 1." 0.01: "… gastaste S/ 1 y te quedaron S/ 99." None: "… gastaste S/ 0 y te quedaron S/ 100." 3,200.00: "Gastaste todo lo que entró." 3,200.01: "Gastaste S/ 0.01 más de lo que entró."
- Incomes 200.00, Spends 3.00 → 1.5 → "gastaste S/ 2 y te quedaron S/ 98".
- December with only an Income of 3,200.00 → S/ 0.00, "Entró" +S/ 3,200.00, "Salió" S/ 0.00, no closing sentence because the Month is not closed, no Categories, no Accounts.
- Yape with Spends of 1.00 and 2.00 and an Income of 50.00 → "Yape", "2 movimientos", S/ 3.00.
- First Movement ever in October, an Income → "Tus últimos tres meses": Oct, Nov, Dic. First in December → no last Months. Only Incomes in every Month → no last Months.
- Movements in May and December only → "Tus últimos seis meses", July to December, five of them at `0`: May is out of the six, but the ledger is older than July.
- Under a bar: 1,157.50 → `1,158`; 270.49 → `270`; 270.50 → `271`; 0.40 → `0`.
- 1,500 set in September and 1,800 in December → "Límite de diciembre S/ 1,800": a line at 1,500 from September to November, another at 1,800 in December, none in July and August. November shown → "Límite S/ 1,500". 1,800 set for the first time in December → "Límite S/ 1,800". 1,500 in September, removed in December → "Límite en puntos".
- 31 December with December on screen, and midnight comes → "Diciembre 2026", "Gastaste en diciembre", compared with the whole of November. Inicio shows January.
- Comida, December: 752.50; November: 700.00 up to the 27th and 90.00 after → "En diciembre", S/ 752.50, "65 % de lo que gastaste. S/ 52.50 más que hace un mes."
- Comida with nothing in December and 338.00 in November up to the 27th → S/ 0.00, "S/ 338.00 menos que hace un mes.", "Aún no hay gastos aquí en diciembre."
- Mascotas used for the first time today, 40.00 → "… de lo que gastaste. S/ 40.00 más que hace un mes."
- The page of Comida for December, open on 2 January 2027 → "En diciembre 2026", and the rows under "Diciembre 2026".
- Rows in Comida: note "Almuerzo", today, Yape, 18.00 → "Almuerzo" / "Hoy · Yape", S/ 18.00. No note, 25 Dec, Efectivo → "Comida" / "Viernes 25 · Efectivo".

## VoiceOver

- The title's action is "Cambiar de mes", a Month in the choice is read in full, "Noviembre 2026", and loading says "Cargando".
- The answer is one stop and a heading: label, figure, comparison. On the page of a Category, the same with its line.
- "Entró" with its Amount is one stop, and so is "Salió". The bars are not read.
- A Category is one stop: "Comida, 65 %, S/ 752.50". Its action is "Ver sus gastos".
- A Month of the last ones is one stop, to the cent: "Diciembre: gastaste S/ 1,157.50", and with a limit "Diciembre: gastaste S/ 1,157.50, límite S/ 1,800".
- The titles of the sections are headings, with the text beside them.
- An Account is one stop: "Yape, 17 movimientos, S/ 757.50".
- A row on the page of a Category is one stop: title, second line, Amount. Its action is "Ver el movimiento".

## Later

- The tap that opens a Movement uses the page of step 3.
- Renaming or deleting a Category or an Account comes with step 7 (`categories.md`, `accounts.md`). Until then only a Restore changes them.
