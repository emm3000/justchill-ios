# The copy file

## What it is for

One file that holds the whole ledger, so it can leave the phone and come back. Android and iOS read and write the same format, payload schema 6. This document says what is in it and what each app does with a row it cannot use. Saving it, picking it and every text on screen are in `copies.md`.

## The file

- JSON in UTF-8, written without a byte order mark. Not compressed, not encrypted, nothing beside it.
- A byte order mark at the start of a file is ignored when reading: some editors add one when they save, and the rest of the file is sound. Android refuses that file as damaged.
- Written with line breaks and indentation, so a person can read it. Spaces, line breaks and the order of the names inside an object mean nothing when reading.
- A name the reader does not know is ignored, at any level.
- iOS reads with the system's JSON reader, which is looser than this page in three things: `1850.0` and `1e3` are whole numbers, and so is one with a fraction too small for it to see, such as `1000000000000.00001`; a comma before a closing bracket is allowed, and of two equal names in one object the first one counts. No app writes any of them, so this is not a fault to fix.
- **Every name in the tables below is always written, also when its value is `null` or `[]`.** Android refuses the whole file if one is missing, except `currency`.
- Only live rows travel, with one exception in "What iOS writes". `createdAt`, `updatedAt` and `deletedAt` never do.
- Amounts are whole numbers of cents: S/ 18.50 is `1850`. Never a decimal point, never quotes.
- A whole number fits in 64 bits, and `interestBps` in 32, as in Android.
- Ids are text and are copied letter by letter. Many are not UUIDs, the seeded Servicios and Sueldo among them, so nothing checks their shape.
- Names, notes, icons and colours are kept as they are: not trimmed, not shortened, not checked, except for a NUL ("A NUL in a text"). A note over 120 characters lands whole.

## The top level

In the order in which they are written:

| Name | Type | Meaning |
|---|---|---|
| `schemaVersion` | Whole number | Always `6` |
| `exportedAt` | Whole number | When the file was made, in milliseconds since 1970. It is the day and time shown for the copy. It is not checked |
| `appVersion` | Text | The version of the app that wrote it, such as `1.0.0`. Nobody uses the value |
| `accounts` | List | |
| `categories` | List | |
| `transactions` | List | The Movements |
| `recurringMovements` | List | iOS writes `[]` and does not read it. See below |
| `loans` | List | |
| `loanPayments` | List | The Payments |
| `monthlyLimits` | List | See `monthly-limit.md`, "In the file" |

None can be `null`. Except for `recurringMovements`, none can be missing.

## Each row

"Text" can be empty. "Date and time" and "One of" are texts too, with the rules under the tables. Only what the last column says can be `null` or missing.

**`accounts`**, in the order they were created:

| Name | Type | Meaning | `null` or missing |
|---|---|---|---|
| `accountId` | Text | Id | No |
| `name` | Text | | No |
| `type` | One of `Bank`, `Cash`, `CreditCard`, `Investment`, `Wallet` | | No |
| `currency` | Text | Always written as `PEN`. Any text will do and its value is not used: the ledger is in soles only, and every Account is stored as `PEN` | Can be missing, not `null` |

**`categories`**, in the order they were created:

| Name | Type | Meaning | `null` or missing |
|---|---|---|---|
| `categoryId` | Text | Id | No |
| `name` | Text | | No |
| `icon` | Text | A name, such as `food` | No |
| `color` | Text | A name, such as `orange` | No |
| `categoryType` | One of `Spend`, `Income` | | No |

**`transactions`**, latest Occurred at first:

| Name | Type | Meaning | `null` or missing |
|---|---|---|---|
| `transactionId` | Text | Id | No |
| `type` | One of `Spend`, `Income` | | No |
| `amountCents` | Whole number | Above zero. The type carries the sign | No |
| `description` | Text | The note. No note is `""` | No |
| `occurredAt` | Date and time | Occurred at | No |
| `accountId` | Text | An Account of this file | No |
| `categoryId` | Text | A Category of this file, of the same type | `null` when Uncategorized. Never missing |

**`loans`**, latest first:

| Name | Type | Meaning | `null` or missing |
|---|---|---|---|
| `loanId` | Text | Id | No |
| `personName` | Text | The Person's name, as typed | No |
| `personKey` | Text | The Person key. Kept as written, not worked out again | No |
| `principalCents` | Whole number | Principal, above zero | No |
| `interestBps` | Whole number | Interest in basis points: `1000` is 10% | No |
| `totalDueCents` | Whole number | Total due, above zero. Kept as written, not worked out again | No |
| `note` | Text | No note is `""` | No |
| `lentAt` | Date and time | When it was lent or borrowed | No |
| `direction` | One of `Lent`, `Borrowed` | | No |

**`loanPayments`**, latest first:

| Name | Type | Meaning | `null` or missing |
|---|---|---|---|
| `paymentId` | Text | Id | No |
| `loanId` | Text | A Loan of this file | No |
| `amountCents` | Whole number | Above zero | No |
| `method` | One of `Cash`, `Transfer` | | No |
| `paidAt` | Date and time | | No |
| `note` | Text | No note is `""` | No |

**`monthlyLimits`**, in order of Month:

| Name | Type | Meaning | `null` or missing |
|---|---|---|---|
| `month` | Text, `YYYY-MM`, with the rule under the tables | The first Month the limit holds for | No |
| `amountCents` | Whole number | The limit | `null` when it was removed. Never missing |

**Date and time** is local time with no zone, `2026-12-14T13:05:20`: four, two, two, two, two and two digits. That is how it is always written. When reading, the seconds can be missing (`2026-12-14T13:05` is `13:05:00`), and a fraction of a second is dropped. Anything else cannot be read: a zone or a `Z` at the end, a space instead of the `T`, one digit where two go, a day or an hour that does not exist. A date after today is fine.

**A Month** is exactly four digits, a dash and two digits from `01` to `12`: `2026-07`. `2026-7`, `2026-13` and `2026-07-01` are not Months, as in Android.

**One of** compares letter by letter: `spend` is not `Spend`.

**The order of the lists** means something in two cases only: a repeated id, below, and the order in which Accounts and Categories are listed after a Restore (`copies.md`). Rows with the same date and time, or created at the same instant, are written by id, ascending.

The orders given above each table are a promise of the files iOS writes. Android keeps only those of `transactions` and `monthlyLimits`. It leaves to chance the ties, and the order of `accounts`, `categories`, `loans` and `loanPayments`.

## What iOS writes

Everything is read from the database at one instant, in one read, so the file never mixes two states of the ledger. Then:

- A Movement whose Category was deleted is written with `categoryId` `null`.
- An Account that was deleted is written if a live Movement names it, and comes back live. The app does not let anyone delete an Account with live Movements, so this should never happen. Android would write the Movement without its Account.
- A Payment whose Loan is not live is not written.
- `recurringMovements` is `[]` (ADR 021, decision 6).

An empty ledger is a valid file, with every list as `[]`.

## The version

**6 and nothing else.** Android converts files 1 to 5; iOS refuses them and asks for a new copy. A higher number comes from a newer app and is refused too. Changing the format is a change in both apps.

The version is looked at before anything else in the object, so a file of another version is never called damaged for having another shape. A file of version 1 can come without `schemaVersion`, so an object that has `exportedAt` and no `schemaVersion` counts as older.

## When the whole file is refused

These are checked in this order, and the first that applies wins. Nothing on the phone changes. The text of each is in `copies.md`.

| Refusal | When |
|---|---|
| Cannot be opened | The system does not give the file, or stops half way |
| Too large | Over 64 MiB: 67,108,864 bytes. A file of exactly that size is accepted |
| Empty | No bytes, or only spaces and line breaks |
| From a newer app | A JSON object whose `schemaVersion` is a whole number above 6 |
| From an older app | A JSON object whose `schemaVersion` is 1 to 5, or that has `exportedAt` and no `schemaVersion` |
| Damaged | Any other file that cannot be read as this document says, and whose bytes contain `"schemaVersion"` or `"exportedAt"`, quotes included |
| Not a copy | Any other file that cannot be read, with neither of the two |

**What makes a file damaged** is its shape:

- It is not whole JSON, it is not UTF-8, or it is not one object.
- `schemaVersion` is not a whole number, or is below 1.
- A top-level name is missing, `null`, or not the type of the table. `recurringMovements` is the exception: iOS does not look at it.
- A row of any other list lacks a name, except `currency`, or has a value of another type, `currency` included: a text where a number goes, `18.5` cents, a number that does not fit, a `null` where the table does not allow one.
- The `direction` of a Loan is not `Lent` or `Borrowed`.

One row with the wrong shape refuses the whole file, on purpose. No app has ever written such a row, so the file was changed or broken on the way, and the rest cannot be trusted either. It is not a silent loss: the person is told, and the phone keeps what it had. A wrong `direction` is here, and not among the rows left out, because Android does so. Android is looser in one case: it reads a number between quotes.

**Why 64 MiB.** It is Android's limit. A Movement takes about 350 bytes, so it holds almost two hundred thousand: no ledger written by hand gets near it, and a video picked by mistake is refused before it fills the memory. The size is checked while reading, so a larger file is never held whole.

## Rows that are left out

A file with the right shape can still hold a row that means nothing. That row is left out and the others land. **One bad row never stops the others, and nothing is left out without being counted**, except for what "Not counted" lists.

The steps go in this order:

1. **Rows that cannot be read** are left out. Each counts one:

   | List | When |
   |---|---|
   | `categories` | `categoryType` is not one of its words |
   | `transactions` | `type` is not one of its words, `occurredAt` cannot be read, or `amountCents` is zero or less, or too large |
   | `loans` | `lentAt` cannot be read, or `principalCents` or `totalDueCents` is zero or less, or too large |
   | `loanPayments` | `method` is not one of its words, `paidAt` cannot be read, or `amountCents` is zero or less, or too large |
   | `monthlyLimits` | `month` is not a Month, or `amountCents` is below zero, or too large |

   A row of `accounts`, `categories`, `transactions`, `loans` or `loanPayments` cannot be read either when its own id has a NUL. See "A NUL in a text" below.

   *Too large* is above `1000000000000`, S/ 10,000,000,000.00. That Amount itself lands.

2. **Repeated ids.** Of the rows of one list with the same id, the last one in the file stays. Each of the others counts one. In `monthlyLimits` the id is the `month`.
3. **Movements without their Account.** A Movement whose `accountId` is not in `accounts` is left out and counts one.
4. **Payments without their Loan.** A Payment whose Loan did not stay is left out. It counts one if no row of `loans` has that `loanId`. If one has it, that row was left out and already counted, and its Payments go with it.
5. **Movements without their Category.** A Movement whose `categoryId` is not among the Categories that stayed, or is of the other type, lands Uncategorized.

Only the file decides. A deleted Account, Category or Loan that is still stored on the phone never completes a row of the file, so the same file gives the same ledger on every phone.

**A NUL in a text**, `\u0000`. The database keeps a text only up to its first one, so what follows would be lost with nobody told, and two ids that are equal up to it would be one. No app is known to write one. It is decided here, before anything is written:

- In a name, a Person key, a note, an icon or a colour, it is dropped and the rest is kept. It is not counted.
- A row whose own id has one cannot be read: step 1.
- An id that names another row and has one names nothing: steps 3 to 5.

**Not counted**, because the row lands or nobody can miss it:

- A Movement that lands Uncategorized. Its Amount, day and note are there, and it reads "Sin categoría".
- An Account whose `type` is not one of its words. It lands as `Bank`: losing an Account would take its Movements with it.
- The Payments of a Loan that was left out. The Loan is counted.
- Anything in `recurringMovements`. ADR 021 accepts that loss: no screen of either app shows those rows.

**Why an Amount has a top.** The app adds Amounts, and a sum that does not fit in 64 bits stays at the largest Amount: a file with two huge Amounts would leave totals that are wrong with nobody knowing. The top is a thousand times the largest Amount the pad takes, so no real one reaches it, and a file of 64 MiB full of Amounts at the top adds up to less than a tenth of what fits. The database of iOS holds the same top: it neither writes nor reads an Amount above it.

**Not checked.** The Restore stores as written: an `interestBps` out of range, a Total due that is not Principal plus Interest, Payments that add up to more than the Total due, a limit that is zero or not in whole soles, two Accounts or Categories with the same name.

**Why these rules.** They are the cases Android leaves to chance:

| Case | Android | iOS, and why |
|---|---|---|
| Account missing from the file | The whole Restore fails, or the Movement lands on an Account that was deleted on that phone | Left out and counted. An invented Account would be a lie, and one bad row must not cost the ledger |
| Loan missing from the file | The Payment is lost and nobody says so | Left out and counted |
| Category missing from the file, or of the other type | Uncategorized. If the phone still stores that Category as deleted, the Movement keeps pointing at it | Uncategorized always |
| Zero or negative Amount | Stored. A negative Spend would lower what was spent | Left out and counted. An Amount is a magnitude, and no screen of either app saves zero |
| An Amount above the top | Stored | Left out and counted, for the reason above |
| Same id twice | The last one stays, but both are counted as landed | The last one stays, and the other is counted as left out |

So a file that no app would write can give other counts on Android. A file written by either app gives the same ledger on both, except for the recurring rows.

## The example file

Synthetic, made on 15 December 2026 at 21:40 in Lima. Everything in it lands.

```json
{
    "schemaVersion": 6,
    "exportedAt": 1797388800000,
    "appVersion": "1.0.0",
    "accounts": [
        {
            "accountId": "ec1cf1d3-48e3-4237-9aa0-1dd9be3e6da3",
            "name": "Efectivo",
            "type": "Cash",
            "currency": "PEN"
        },
        {
            "accountId": "acc-yape",
            "name": "Yape",
            "type": "Wallet",
            "currency": "PEN"
        }
    ],
    "categories": [
        {
            "categoryId": "9d2a0c6e-9d3b-4a2e-9d71-1a3e8d5a6b02",
            "name": "Comida",
            "icon": "food",
            "color": "orange",
            "categoryType": "Spend"
        },
        {
            "categoryId": "e2f3a4b5-6c7d-4f8a-d9e1-f2a3b4c501",
            "name": "Sueldo",
            "icon": "salary",
            "color": "green",
            "categoryType": "Income"
        },
        {
            "categoryId": "cat-mascotas",
            "name": "Mascotas",
            "icon": "gift",
            "color": "teal",
            "categoryType": "Spend"
        }
    ],
    "transactions": [
        {
            "transactionId": "mov-5",
            "type": "Spend",
            "amountCents": 700,
            "description": "Taxi, \"ida\"",
            "occurredAt": "2026-12-15T08:15:00",
            "accountId": "ec1cf1d3-48e3-4237-9aa0-1dd9be3e6da3",
            "categoryId": null
        },
        {
            "transactionId": "mov-4",
            "type": "Spend",
            "amountCents": 4590,
            "description": "",
            "occurredAt": "2026-12-14T19:30:00",
            "accountId": "acc-yape",
            "categoryId": "cat-mascotas"
        },
        {
            "transactionId": "mov-3",
            "type": "Spend",
            "amountCents": 1850,
            "description": "Menú con Ana",
            "occurredAt": "2026-12-14T13:05:20",
            "accountId": "ec1cf1d3-48e3-4237-9aa0-1dd9be3e6da3",
            "categoryId": "9d2a0c6e-9d3b-4a2e-9d71-1a3e8d5a6b02"
        },
        {
            "transactionId": "mov-2",
            "type": "Income",
            "amountCents": 320000,
            "description": "",
            "occurredAt": "2026-12-01T09:00:00",
            "accountId": "acc-yape",
            "categoryId": "e2f3a4b5-6c7d-4f8a-d9e1-f2a3b4c501"
        },
        {
            "transactionId": "mov-1",
            "type": "Spend",
            "amountCents": 125050,
            "description": "Cena de la oficina",
            "occurredAt": "2026-11-27T20:00:00",
            "accountId": "ec1cf1d3-48e3-4237-9aa0-1dd9be3e6da3",
            "categoryId": "9d2a0c6e-9d3b-4a2e-9d71-1a3e8d5a6b02"
        }
    ],
    "recurringMovements": [],
    "loans": [
        {
            "loanId": "loan-beto",
            "personName": "Beto",
            "personKey": "beto",
            "principalCents": 40000,
            "interestBps": 0,
            "totalDueCents": 40000,
            "note": "",
            "lentAt": "2026-11-20T18:00:00",
            "direction": "Borrowed"
        },
        {
            "loanId": "loan-rosa",
            "personName": "Rosa",
            "personKey": "rosa",
            "principalCents": 30000,
            "interestBps": 1000,
            "totalDueCents": 33000,
            "note": "Pasaje",
            "lentAt": "2026-10-05T10:30:00",
            "direction": "Lent"
        }
    ],
    "loanPayments": [
        {
            "paymentId": "pay-3",
            "loanId": "loan-rosa",
            "amountCents": 8000,
            "method": "Transfer",
            "paidAt": "2026-12-05T12:00:00",
            "note": ""
        },
        {
            "paymentId": "pay-2",
            "loanId": "loan-beto",
            "amountCents": 7000,
            "method": "Transfer",
            "paidAt": "2026-12-02T09:00:00",
            "note": "Primera parte"
        },
        {
            "paymentId": "pay-1",
            "loanId": "loan-rosa",
            "amountCents": 5000,
            "method": "Cash",
            "paidAt": "2026-11-05T17:45:00",
            "note": ""
        }
    ],
    "monthlyLimits": [
        {
            "month": "2026-10",
            "amountCents": 150000
        },
        {
            "month": "2026-11",
            "amountCents": null
        },
        {
            "month": "2026-12",
            "amountCents": 200000
        }
    ]
}
```

| What lands | |
|---|---|
| Rows | 2 Accounts, 3 Categories, 5 Movements, 2 Loans, 3 Payments, 3 limits. None left out |
| November 2026 | Spent S/ 1,250.50. No limit |
| December 2026 | Spent S/ 71.40, received S/ 3,200.00. Limit S/ 2,000 |
| Rosa | Owes S/ 200.00: 330.00 − 80.00 − 50.00 |
| Beto | Is owed S/ 330.00: 400.00 − 70.00 |

## Worked examples: one row changed

Each line changes only this in the example file.

| Change | Left out and counted | What lands |
|---|---|---|
| `occurredAt` of `mov-3` is `2026-8-1 12:00` | 1 | 4 Movements |
| `occurredAt` of `mov-3` is `2026-02-30T10:00:00` | 1 | 4 Movements |
| `type` of `mov-3` is `Transfer` | 1 | 4 Movements |
| `amountCents` of `mov-3` is `0`, or `-1850` | 1 | 4 Movements |
| `amountCents` of `mov-3` is `1000000000001` | 1 | 4 Movements |
| `amountCents` of `mov-3` is `1000000000000` | 0 | Everything. `mov-3` is S/ 10,000,000,000.00 |
| `accountId` of `mov-3` is `acc-gone` | 1 | 4 Movements |
| Yape is not in `accounts` | 2 | 1 Account and 3 Movements: `mov-2` and `mov-4` go |
| A sixth row in `transactions`, last, with id `mov-1` and `amountCents` `999` | 1 | 5 Movements. `mov-1` is S/ 9.99 |
| `categoryType` of Comida is `Ambos` | 1 | 2 Categories and 5 Movements. `mov-1` and `mov-3` are Uncategorized |
| Comida is not in `categories` | 0 | 2 Categories and 5 Movements. `mov-1` and `mov-3` are Uncategorized |
| `categoryId` of `mov-3` is the one of Sueldo | 0 | Everything. `mov-3` is a Spend, Uncategorized |
| `type` of Yape is `Crypto` | 0 | Everything. Yape is a `Bank` |
| `lentAt` of `loan-rosa` is `ayer` | 1 | 1 Loan and 1 Payment: `pay-1` and `pay-3` go with it |
| `principalCents` of `loan-rosa` is `0`, or its `totalDueCents` is `1000000000001` | 1 | 1 Loan and 1 Payment |
| `loan-rosa` is not in `loans` | 2 | 1 Loan and 1 Payment |
| `method` of `pay-1` is `Card` | 1 | 2 Payments |
| `loanId` of `pay-1` is `loan-gone` | 1 | 2 Payments |
| `amountCents` of `pay-1` is `-5000`, or `1000000000001` | 1 | 2 Payments |
| The `month` that was `2026-12` is `2026-13`, `2026-7` or `2026-07-01` | 1 | 2 limits. December has none |
| `amountCents` of the limit of `2026-12` is `-1`, or `1000000000001` | 1 | 2 limits. December has none |
| `month` of the second limit is `2026-10` | 1 | 2 limits. October has none, because the last row stays |
| `occurredAt` of `mov-3` is `2026-12-14T13:05`, or `2026-12-14T13:05:20.900` | 0 | Everything. The time is `13:05:00`, or `13:05:20` |
| `recurringMovements` has any rows, or is not there | 0 | Everything |
| Yape has no `currency`, or has `USD` | 0 | Everything. Yape is in `PEN` |

Several at once add up: `mov-3` without a readable date, `loan-rosa` without one and the limit of `2026-13` are 3 left out, and 2 Accounts, 3 Categories, 4 Movements, 1 Loan, 1 Payment and 2 limits land.

## Worked examples: the whole file

| The file | Refusal |
|---|---|
| Nothing inside, or a space and a line break | Empty |
| `%PDF-1.7`, `{"contacts":[]}`, `[]`, a photo | Not a copy |
| The example, cut half way or without its last brace | Damaged |
| The example without `loans`, with `"loans": null`, or with `"loans": 7` | Damaged |
| The example with `mov-3` lacking `categoryId`, or with its `amountCents` as `"1850"`, `18.5` or `10000000000000000000` | Damaged |
| The example with the `currency` of Yape as `7` or `null` | Damaged |
| The example with the `interestBps` of `loan-rosa` as `3000000000` | Damaged |
| The example with the `direction` of `loan-rosa` as `lent`, `Gifted` or `null` | Damaged |
| The example with `"schemaVersion": "seis"`, or with `0` | Damaged |
| The example inside a list | Damaged |
| `{"schemaVersion":7,"ledger":{}}` | From a newer app |
| The example with `"schemaVersion": 5`, or without `schemaVersion` | From an older app |
| 67,108,865 bytes of anything | Too large |
| The example after a byte order mark | None. Everything lands |
| A file in the cloud, not downloaded, with no internet | Cannot be opened |
| `{"schemaVersion":6,"exportedAt":0,"appVersion":"","accounts":[],"categories":[],"transactions":[],"recurringMovements":[],"loans":[],"loanPayments":[],"monthlyLimits":[]}` | None. It is an empty ledger |
