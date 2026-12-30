# Límite del mes, what is stored

## What it is for

One optional Amount for the Spends of a whole Month. This document says what is kept, which limit a Month has, and how the file writes it. The card that offers the limit, the pad that sets it, the month line and the sentences are written in step 4.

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

**Range.** From S/ 1 to S/ 9,999,999, in whole soles: `100` to `999999900`, always a multiple of 100. Zero is refused, because removing is its own action. This is checked when the person sets the limit. The table and a Restore do not check it.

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
