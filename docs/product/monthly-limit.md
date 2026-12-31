# Límite del mes, the Monthly limit

## What it is for

One optional Amount for the Spends of a whole Month. It informs: it blocks nothing, sends nothing and scolds nobody. This document says what is kept, which limit a Month has, how the file writes it, the card that offers it and the pad that sets it. What the limit changes on Inicio, the month line included, is in `home.md`; in Resumen, in `report.md`.

## What one row holds

A row says "from this Month on, the limit is this". There is one only for a Month in which the person set, changed or removed the limit, not one for every Month. The table is `monthly_limits`:

| Column | Kept as | Required | Meaning |
|---|---|---|---|
| `month` | Text, `YYYY-MM`: `2026-12` | Yes. It is the primary key | The first Month this limit holds for |
| `amount` | Whole number, in cents: S/ 1,500.00 is `150000` | No | The limit. Empty means the person removed it from this Month on |
| `createdAt` | Milliseconds since 1970 | Yes | When the row of this Month was first written |
| `updatedAt` | Milliseconds since 1970 | Yes | When it was last written or deleted |
| `deletedAt` | Milliseconds since 1970 | No | When it was deleted. Empty means the row is live |

- **The Month identifies the row.** It has no id of its own, and no column has a default.
- **One row per Month, counting deleted ones.** Writing to a Month that has a row, live or deleted, reuses it: new `amount`, new `updatedAt`, `deletedAt` emptied, `createdAt` as it was.
- The year has four digits and the month two, so the order of the text is the order of the calendar.
- **An empty `amount` is not a deleted row.** The first says "no limit from here on" and is live. The second does not count at all, as if it had never been written.

## The rules

**Which limit a Month has.** Among the live rows, the one with the latest `month` that is not after that Month. If its `amount` is empty, or there is no such row, the Month has no limit.

**Setting or changing it** writes the row of the current Month, so it holds for that Month and the ones after. A second change in the same Month replaces the first. Closed Months keep what they had.

**"Quitar el límite"** writes the row of the current Month with an empty `amount`. It does not delete a row: without this one, the limit of an earlier Month would hold again.

**Rows of later Months.** Setting, changing or removing the limit also deletes every live row of a Month after the current one, in the same database transaction. Only a clock that was ahead leaves such a row. If the write fails, nothing changes. The cost is accepted: with a clock that is behind, a real row can be the one deleted.

**The current Month** is the one on the phone's clock, in its time zone, when the person saves.

**Range.** From S/ 1 to S/ 9,999,999, in whole soles: `100` to `999999900`, always a multiple of 100. Zero is refused, because removing is its own action. This is checked when the person sets the limit. The table and a Restore do not check it, so a Restore can bring a limit with cents, or of zero. Both are limits like any other: the calculations use them whole, and where the limit is written its cents are cut off.

**Untouched ledger.** A live row with an Amount means the ledger is not untouched. Rows with an empty `amount` do not count for this.

## Worked examples

A line that starts with "Then" follows the one above. The others start with no rows.

| What happened | Live rows | Limit of each Month |
|---|---|---|
| Nothing | None | None in any Month |
| 1,500 set in November | `2026-11` 150000 | October none; November, December and January 1,500 |
| Then 2,000 set in December | `2026-11` 150000, `2026-12` 200000 | November 1,500; December and January 2,000 |
| Then removed in January | The two above, `2027-01` empty | November 1,500; December 2,000; January and February none |
| 1,500 and then 2,000, both in November | `2026-11` 200000 | November 2,000 |
| 1,500 set and then removed, both in November | `2026-11` empty | None in any Month |
| 2,000 set with the clock in January, then 1,500 with the clock back in November | `2026-11` 150000. `2027-01` is deleted | November and January 1,500 |
| Then 2,000 set when January comes | `2026-11` 150000, `2027-01` 200000, the same row as before, live again | December 1,500; January 2,000 |

## In the file

Payload schema 6 has a section `monthlyLimits`, a list with one object for each live row, in order of Month:

```json
"monthlyLimits": [
    { "month": "2026-11", "amountCents": 150000 },
    { "month": "2027-01", "amountCents": null }
]
```

- `month` is the text of the table. `amountCents` is `amount`: a whole number of cents, or `null` when the limit was removed.
- **Both names are always written, also when the value is `null`.** Android refuses the whole file if `amountCents` is missing.
- **The section is always written**, as `[]` when there are no rows. A file of schema 6 without it is refused as damaged.
- Rows with an empty `amount` must travel. Without them, a removed limit comes back.
- Deleted rows and the three times do not travel.

**On a Restore**, every live row is deleted and the rows of the file are written, reusing the row of a Month that already has one. The time of the Restore is their `updatedAt`, and also the `createdAt` of a Month that had no row. So `[]` leaves no limit. A row whose `month` is not a real Month, such as `2026-13`, is left out and counted as a row that could not be read; the others land. The count of limits includes the rows with an empty `amount`. Neither app writes a Month twice; if a file does, the last one stays.

## The card that offers it

It is on Inicio, under the answer and above the days, or above the text of a Month with nothing:

- "¿Quieres saber cuánto te queda?"
- "Ponle un límite al mes. No bloquea nada ni te manda avisos."
- "Poner un límite" opens the pad. "Ahora no" takes the card away.

**It shows only when all of these are true:**

| Condition | So it does not show |
|---|---|
| The ledger has a live Movement, in any Month | Before the first Movement |
| The Month on screen is the current one | In a closed Month |
| `monthly_limits` has no live row | With a limit, and also after it was removed: that row is live, with an empty `amount` |
| "Ahora no" was never tapped on this phone | After it, for good |
| Inicio could be read the last time | Under the notice "Puede que falte lo último" |

**"Ahora no"** takes the card away at once and says nothing. It has no "Deshacer". It is a setting of the phone and not part of the ledger: no copy carries it, and a Restore does not change it. Only the card goes: a limit can still be set from Ajustes.

**A Restore** changes the third condition, because it replaces the rows. A copy without limits leaves none, so whoever never tapped "Ahora no" is offered the limit again.

**Leaving the pad without a limit** is not "Ahora no": the card is still there.

## The pad

One page to set the limit, change it or remove it. It opens from the card, and from Ajustes in step 7. From top to bottom:

- A way back.
- "¿Cuánto quieres gastar al mes?"
- A hint, sometimes none.
- The Amount being typed after "S/". With nothing typed it shows a quiet `0`.
- One note.
- The keypad of `amount-pad.md` without the decimal point, because a limit is in whole soles.
- "Usar este límite", the main action.
- "Seguir sin límite" when the current Month has no limit, "Quitar el límite" when it has one.

**It opens** with the limit of the current Month already typed, or with nothing typed. The digits go after what is there: over `1,800`, a `5` makes `18,005`. A limit with cents, which only a Restore brings, opens with its whole soles, and one under S/ 1, zero included, opens with nothing typed. Both offer "Quitar el límite". (Different from Android on purpose: it opens with the cents typed, and refuses them.)

**The hint.** The first row that applies:

| When | Text |
|---|---|
| The Month before has Spends | "En noviembre gastaste S/ 1,590.00." All its Spends, whole Month |
| It has none, and there is no limit | "Si no sabes cuánto, sigue sin límite: el próximo mes ya verás cuánto gastas." |
| It has none, and there is a limit | No hint |

**The note:**

| When | No limit yet | With a limit | Tone |
|---|---|---|---|
| Nothing was tried, or it is saving | "No bloquea nada ni te manda avisos." | "Vale desde diciembre. Los meses de antes no cambian." The name is the current Month's | Quiet |
| "Usar este límite" with zero or nothing typed | "El límite empieza en S/ 1. Si no quieres uno, sigue sin límite." | "El límite empieza en S/ 1. Si ya no quieres uno, quítalo." | Attention, read aloud |
| The limit could not be saved | "No se guardó. Prueba otra vez." | The same | Failure, read aloud |
| It could not be removed | Does not happen | "No se quitó. Prueba otra vez." | Failure, read aloud |

The last three stay until a key is tapped and the Amount is above zero after it, or until the next try. So a `0` typed after a refusal leaves it there.

| State | What is shown |
|---|---|
| Loading | The way back only. An indicator appears as in `home.md` |
| Could not be read | "No pudimos leer tu límite", "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla." and "Reintentar", which goes back to loading. No Amount and no keypad. It is the same when what failed is the Month before |
| A later read fails | The pad stays as it was, and nothing is said |
| Saving or removing | The keys and both buttons are disabled, and the way back is not. The first tap wins. The hint and the names of the buttons stay as they were, and the note is the quiet one, also when trying again after a failure |

**What each action does**

- **"Usar este límite"** can always be tapped, also with nothing typed. It saves, goes back to where the pad was opened from, and says nothing: the answer of Inicio, or the row of Ajustes, already shows it.
- **"Quitar el límite"** removes it at once, whatever is typed. It asks nothing and goes back, also with no message.
- **"Seguir sin límite"** and the way back leave at once, save nothing and ask nothing. What was typed is lost. The way back also works while the pad saves or removes: a write that has started finishes.
- None of them has a "Deshacer". The pad puts it back by hand.

**Typing.** Up to 7 digits, so the largest limit is S/ 9,999,999. A digit replaces a lone zero, a key that does not fit changes nothing, delete removes the last digit, and holding it clears everything. Thousands are grouped.

**A limit under what was already spent** is accepted, and Inicio says "Te pasaste".

**Midnight.** If the Month changes with the pad open, the hint and the note take the new Month and what was typed stays. The limit is written in the Month of the tap that saves.

**If the system closes the app**, what was typed is lost.

## Worked examples on screen

Today is 27 December 2026, and the ledger has Movements.

- No limit ever, nothing declined → the card. In November → no card. Back in December → the card.
- "Poner un límite", then "Seguir sin límite" → the card is still there. "Ahora no" → it is gone, and still gone when the app is opened again and after a Restore.
- A limit of 1,800 set and then removed → no limit and no card.
- Only an Income noted → the card.
- November with S/ 1,590.00 in Spends, no limit → "En noviembre gastaste S/ 1,590.00.", nothing typed, "No bloquea nada ni te manda avisos.", "Seguir sin límite".
- November with only Incomes, no limit → "Si no sabes cuánto, sigue sin límite: el próximo mes ya verás cuánto gastas."
- 1,800 set in November → opens with `1,800` typed, "Vale desde diciembre. Los meses de antes no cambian." and "Quitar el límite". In January, with S/ 1,157.50 spent in December: "En diciembre gastaste S/ 1,157.50." and "Vale desde enero. …"
- Nothing typed, "Usar este límite" → refused. Then `0` → still refused. Then `5` → the quiet note.
- `1` → a limit of S/ 1. `9999999` → S/ 9,999,999. An eighth digit changes nothing.
- 500 with S/ 1,157.50 already spent → saved. Inicio says "Te pasaste" S/ 657.50.
- `2500` and the save fails → "No se guardó. Prueba otra vez.", and `2,500` is still typed.
- A limit of 1,800.50 brought by a Restore → opens with `1,800`. Of zero → opens with nothing typed, and "Quitar el límite".
- `2500`, "Usar este límite" and the way back at once → the limit is saved.
- Two quick taps, "Usar este límite" and then "Quitar el límite" → the limit is saved, once.
- `1800` with `5` typed after it, and midnight brings January → still `18,005`, and "Vale desde enero. …"

## VoiceOver

- The question of the pad and the title of the card are headings.
- The Amount is read after each key: "S/ 1,800", or "Sin monto". A refused key reads it again. The keys are said as in `amount-pad.md`, without "Punto decimal".
- The note is one stop. A refusal and a failure are read aloud, again on each new try.

## Later

- Step 7: the row of Ajustes, which opens the pad. "Límite del mes", and under it "S/ 1,800", "Sin límite" or "No pudimos leer tu límite". While it is read there is no second line. Its action for VoiceOver is "Cambiar el límite del mes". The page is in `settings.md`.
