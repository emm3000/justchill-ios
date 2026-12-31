# JustChill

Local-first personal finance app for one person in Peru: manual capture of income and spending in
soles in seconds, a monthly limit, a month report, informal loans kept apart from the ledger, and a
copy saved as a file. The device is the source of truth; there is no account and no network.

These are the words for code, docs and issues. They match the Android app's glossary except for
**Movement**, which Android calls Transaction (ADR 022).

## Language

### Ledger

**Movement**:
One recorded movement of money on an Account: an Income or a Spend with an Amount, an optional
Category, a description and the local date and time it occurred.
_Avoid_: transaction (only the table and the file say it), entry, record, expense row, item, recurring
movement, period, pending
_UI term_: "movimiento"

**Income**:
A Movement type: money that came in. Its Amount is tinted positive on screen.
_Avoid_: credit, earning, deposit
_UI term_: "Ingreso"

**Spend**:
A Movement type: money that went out. Its Amount stays neutral on screen, never red.
_Avoid_: expense, debit, outflow
_UI term_: "Gasto"

**Amount**:
A quantity of soles held in cents, always a magnitude. The Movement type carries the sign.
_Avoid_: value, price, sum, total (reserved for Loans)

**Occurred at**:
The local wall-clock date and time the user says a Movement happened. It carries no time zone, so
"which day" never depends on where the reader is.
_Avoid_: timestamp, created at, date, instant

**Account**:
A named place money sits: bank, cash, credit card, investment or wallet. It has no opening balance,
so it has no lifetime balance; an amount per Account is always for one Month.
_Avoid_: wallet (as the generic), balance, user account (the app has none)
_UI term_: "Con qué pagas" for the list, "Con qué" on a Spend, "Dónde entró" on an Income

**Category**:
A named label with an icon and a colour name, typed Income or Spend. A Movement carries one
Category of its own type, or none.
_Avoid_: tag, label, group, class

**Uncategorized**:
A Movement carrying no Category. It is a normal state, not an error.
_Avoid_: other, misc, unfiled
_UI term_: "Sin categoría"

**Amount pad**:
Where a Movement is typed: the Amount first, then the Category, whose tap saves it. The type,
Account and date take defaults the user can change before that tap.
_Avoid_: calculator, add screen, entry form, capture form
_UI term_: "Anotar"

**Month**:
A calendar year-month, the window every total, report and Account figure is scoped to.
_Avoid_: period, cycle, range

**Filter**:
Free text, a set of Categories and an optional amount range that narrow the Movement list. Empty means everything.
_Avoid_: search, query, criteria

**Monthly limit**:
The Amount of Spends the user wants a Month to stay under. It is optional, and it informs: it blocks
nothing and sends nothing. A Month keeps the limit it had, whatever is chosen later.
_Avoid_: budget, cap, goal, allowance
_UI term_: "Límite del mes"

**Left to spend**:
The Monthly limit minus the Month's Spends so far. Below zero, the Month is over its limit.
_Avoid_: remaining (reserved for Loans), available, balance
_UI term_: "Te quedan", "Te pasaste"

**Month line**:
The drawing of a Month's Running spend, up to today or to the last day of a closed Month.
_Avoid_: trend, projection, forecast, curve

### Loans

**Loan**:
Money lent to a Person or borrowed from one, kept in a parallel ledger: it never posts a Movement,
moves no Account and never appears in the Month report. The user records the cash movement separately if
they choose; a Split is the one step that writes both, and it links nothing afterwards.
_Avoid_: debt (in code), credit, movement, advance
_UI term_: "Deuda", under "Te deben" or "Debes"

**Direction**:
Which way a Loan went: Lent or Borrowed. It is chosen when the Loan is noted and never edited.
_Avoid_: type (reserved for Movements), side, sign
_UI term_: "Presté", "Me prestaron"

**Split**:
Turning one saved Spend, paid for everyone, into the user's own Share and one Loan for each other
Person who took part. The Spend's Amount goes down to that Share. It is a step, not a thing kept:
afterwards the Spend and the Loans know nothing of each other.
_Avoid_: divide, shared expense, group, bill
_UI term_: "¿Pagaste por todos?", "Repartir"

**Share**:
The part of a split Spend that one participant bears, the user included. Shares start equal, any
Person's can be changed, and together they are the original Amount to the cent.
_Avoid_: portion, quota, percentage
_UI term_: "Parte"

**Person**:
The other side of a Loan, who owes it or is owed it, identified by the name the user typed. There is no
contact record.
_Avoid_: contact, borrower, debtor, client, counterparty

**Person key**:
The normalized form of a Person's name (case, accents and spacing folded) that groups every Loan to
the same Person. Two people whose names fold alike share one row; that cost is accepted.
_Avoid_: id, slug, handle

**Principal**:
The Amount lent or borrowed.
_Avoid_: amount (ambiguous here), capital, base

**Interest**:
A flat percentage of the Principal, in basis points. It never accrues and produces no schedule: only the
user changes it, by editing the Loan.
_Avoid_: rate, APR, yield

**Total due**:
Principal plus Interest, stored. It is computed again only when the user edits one of the two (on
purpose: Android does it on every edit).
_Avoid_: total, balance, amount owed

**Payment**:
A partial or full repayment of one Loan, in cash or by transfer. It is a return of capital, never an
Income or a Spend. What the user types for a Person covers the oldest Loan first, and is kept as one
Payment for each Loan it reaches.
_Avoid_: movement, income, instalment, refund, abono (in code)
_UI term_: "Pago"

**Remaining**:
Total due minus the Payments so far, for one Loan.
_Avoid_: balance, outstanding, debt, left

**Person balance**:
The sum of Remaining across every Loan with one Person in one direction. What they owe and what they are
owed are two balances, never netted.
_Avoid_: debt, total owed, exposure
_UI term_: "Te debe", "Le debes"

**Settled**:
A Person balance with nothing left to pay. It is worked out from the Payments, never stored.
_Avoid_: closed, finished, cancelled, status
_UI term_: "Al día", "Terminó de pagarte", "Terminaste de pagarle"

**Payment request**:
A ready message that asks a Person, as tú, for their Person balance, and names the Loans it comes from when
they are three or fewer. The user sends it from another app through the phone's share sheet; the app sends nothing and keeps
nothing. A Person with nothing left to pay has none, and neither does money the user borrowed.
_Avoid_: reminder, invoice, charge, notification, share (a Share is a part of a Split)
_UI term_: "Pedirle la plata"

### Report

**Monthly totals**:
Income, Spend and Net for one Month.
_Avoid_: summary, stats, figures

**Running spend**:
The Spend of a Month added up day by day: each day holds its own Spend plus that of every day before
it, and a day with none keeps the total of the day before. An Income never changes it.
_Avoid_: balance, cumulative, trend

**Net**:
Income minus Spend for one Month, signed. Positive is tinted; zero or negative stays neutral.
_Avoid_: balance, savings, profit, result

**Monthly comparison**:
A Month's Spend against the previous Month's, as an Amount. The current Month is compared up to the
same day, a closed one whole against whole.
_Avoid_: trend, delta, variation

### Copies

**Snapshot**:
One complete, versioned copy of the ledger at a point in time, in a single file. Android and iOS read
the same format.
_Avoid_: backup, sync, dump, diff, delta
_UI term_: "Copia"

**Export**:
Producing a Snapshot's content from the local database.
_Avoid_: sync, upload, dump
_UI term_: "Guardar en un archivo"

**Restore**:
Replacing the whole ledger with a Snapshot from a file, and reporting how many rows of each kind
landed.
_Avoid_: sync, import (in prose), merge, download
_UI term_: "Traer una copia"

**Untouched ledger**:
What a new install holds until the user writes something of their own: the seeded Account and
Categories as they came, and no Movement, Loan or Monthly limit. What was written and is already
deleted does not count. It has nothing to lose, so a Restore over it asks nothing, unless part of
the Snapshot could not be read.
_Avoid_: empty database, fresh install, first run
