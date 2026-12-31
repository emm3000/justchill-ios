# "Deshacer", taking back what was just done

## What it is for

A tap on the wrong Category, or a delete by mistake, costs one tap to repair. So saving and deleting ask nothing first: they do it, say it, and offer "Deshacer" for a moment.

It is one behaviour for the whole app. This document owns what all the places share. What is particular to a debt or a Payment, with its texts, is in `debts.md`.

In every example today is Monday 28 December 2026.

## Where it is offered

| What was done | The message | What "Deshacer" does |
|---|---|---|
| A Movement saved from the pad | "Guardaste S/ 18.00 en Comida" or "Guardaste S/ 18.00 sin categoría" | Deletes it, and its pad comes back to ask for the Category again |
| A Movement deleted | "Borraste Almuerzo, S/ 18.00" (`edit-movement.md`) | The same Movement comes back. No page opens |
| A debt or a Payment saved | In `debts.md` | Deletes what that save wrote, and its pad comes back |
| A debt or a Payment deleted | In `debts.md` | It comes back, a debt with the Payments that went with it. No page opens |

Nothing else offers it. A change to something stored, a Split, the monthly limit, an Account, a Category and bringing back a copy do not: each is put back by hand or asks before.

## What the person sees

The message with one button, "Deshacer", over the page they are on, whatever the tab. The text and "Deshacer" share a line when they fit, and go one over the other when they do not.

It sits over the bottom of the page, above "Anotar" and the tabs, and never covers a button that is fixed there. For its 10 seconds it may cover a part of the list, and with it what is in that part. The list scrolls past it.

| State | What is shown |
|---|---|
| Offered | The message and "Deshacer" |
| Undoing | The same. More taps do nothing |
| Done | The message leaves. After a save, the pad opens over the page the person is on |
| It failed or was refused | "No se pudo deshacer. Prueba otra vez" and "Deshacer", with its whole time again |
| It failed or was refused, and the message had already ended | A message with no button, "No se pudo deshacer". If a pad or a page that edits or splits is open by then, it waits and shows when that closes |

## The rules

**How long.** 10 seconds from when it appears. They keep running with the app in the background: coming back after 10 seconds, it is gone. A tap that arrives when the time is over undoes nothing. Once "Deshacer" was tapped, the time no longer cuts it.

**A message with no button said while the app is in the background** waits, and shows when the person returns. One that was already on screen keeps its time.

**With VoiceOver on it does not end by time.** If VoiceOver is turned on while the message shows, its clock stops. If it is turned off, the message has 10 whole seconds from then. (Android also gives longer when an accessibility setting of the phone asks for it. Here there are only these two cases.)

**What ends it**, besides its time:

| What happens | Is "Deshacer" still there |
|---|---|
| A change of tab, Buscar, the page of a Person, the choice of Month, or the pages of the Accounts (Android's ADR says that every page that edits ends it; its app leaves these out) | Yes, until something is written there |
| A pad opens: Anotar, a debt, a Payment or the monthly limit | No |
| A page opens that edits or splits: a Movement, a debt, a Payment, a Category, Repartir | No |
| Any other write to the ledger, wherever it comes from | No. What it would bring back might no longer fit |
| Something else is done that offers "Deshacer" | The new one takes its place, with 10 seconds of its own. The earlier one can no longer be undone |
| A message with no button | Yes. It shows without hiding or moving "Deshacer" |
| The app closes | No, and it never comes back. What was done stays done |

The ledger is the Accounts, Categories, Movements, Loans, Payments and monthly limits. The write of a "Deshacer" itself does not count as another write: it ends its own message, and never one that came after it.

**If its message ended while it was undoing**, because a pad was opened or something else was done, what was undone stays undone and no pad opens by itself.

**It is all or nothing.** It undoes everything that action wrote, or changes nothing.

**When it is refused.** Before writing, it checks that everything is as the action left it:

| It would undo | It is refused when |
|---|---|
| A Movement saved | It was deleted, or changed in any way since, even if it was put back by hand; or its Account or its Category was deleted |
| A Movement deleted | It is no longer exactly as the delete left it, or anything in the ledger was written since then, also with the phone's clock moved back |
| A debt or a Payment | In `debts.md` |

Another write also ends the message, so a refusal is rarely seen. The check is what protects the ledger if both arrive at once.

A pad that the system closed during its save can come back and save the same Movement again. `amount-pad.md`, "A repeated save", says when that replaces the first save and when it writes nothing. If it replaced it, "Deshacer" undoes the second, and that leaves no Movement. If it wrote nothing, there is no "Guardaste" and no "Deshacer".

## The pad that comes back

After undoing a save, the pad opens with what was saved: type, Amount, Account, day and note. The Category is not marked: it is the question.

- The Amount is as it would be typed: `18` for S/ 18.00, `3,200.50` for S/ 3,200.50.
- The day counts as picked, also if it was untouched before. It does not move at midnight.
- **It keeps the hour of the Movement**, to the second, not that of the new tap, also if another day is picked.
- With an Amount, the prompt says "Ya no está guardado. ¿En qué fue?" or, for an Income, "Ya no está guardado. ¿De dónde vino?". Its tone is normal, and it is read aloud. It follows the type if it is changed. The prompts for a missing Amount, a missing Account and a failed save win over it, as in `amount-pad.md`.
- Everything can be changed, and a tap on a Category saves, says "Guardaste …" and offers "Deshacer" again.
- **Saving on it leaves the person where they are**, also in another tab. Inicio takes the Month of the Movement, and they see it when they go there.
- **Closing it saves nothing and asks nothing.** The Movement stays deleted.
- A Category or an Account created on the way to the first save stays.

**Saving again really saves, because the pad comes back with a new id.** A deleted row is never written over: with its id, the save would write nothing and the pad would say "Ya lo habías anotado". So the deleted row keeps the old id. The new id is given once, when the pad comes back, and stays when the Amount changes, as `amount-pad.md` says, so repeated saves of that pad still make one Movement. After "Ya lo habías anotado", another Amount is another Movement: with its new id, the pad also forgets the hour it kept and "Ya no está guardado".

**If the system closes the app** with this pad open, it comes back as it was, as every amount pad does. That includes the hour it keeps, its new id and its prompt. (The pads of a debt and of a Payment do not: `debts.md`.)

## A Movement that comes back

After undoing a delete it is the same row: same id, type, Amount, Account, Category, day, hour and note. A Category it had already lost stays lost. If changes were typed on its page and not saved before deleting it, they are not brought back.

It returns to its place in every list and every total by itself, wherever the person is. The page they are on does not move.

## What is stored

There is no table for this. What a message can undo is kept only in memory. Each of these is one database transaction; if it is refused or fails, nothing changes:

| Action | Inside the transaction |
|---|---|
| Undo a save | Read the row, deleted or not. Go on only if it is live, each value is what the save wrote, `updatedAt` is equal to `createdAt`, and its Account and its Category, if it has one, are live. Write `deletedAt` and `updatedAt`, with the same time |
| Undo a delete | Read the row, deleted or not. Go on only if it is as the delete left it and nothing else in the ledger was written since, by the check below. Clear `deletedAt` and write `updatedAt`. `createdAt` stays |

**The check of the second** compares the sum of `updatedAt` over every row of the six tables, `accounts`, `categories`, `transactions`, `loans`, `loan_payments` and `monthly_limits`, deleted rows included. It is read right after the delete, in its same transaction, and again before undoing. If the two sums differ, something was written. It works because every write sets `updatedAt` and no row is ever removed. The latest `updatedAt` is not enough: with the clock moved back, a new write has an earlier time than one already stored.

## Worked examples

**Undoing a save**

- S/ 18.00, "Almuerzo", Yape, saved in Transporte at 13:45:10 with id `A`. "Deshacer" at 13:45:16 → `A` is deleted, and the pad shows `18`, Yape, "Hoy", "Almuerzo" and "Ya no está guardado. ¿En qué fue?". A tap on Comida at 13:47:00 → a new row with id `B`, in Comida, 28 December 13:45:10. The ledger has one live Movement, and the Month counts S/ 18.00 once. With id `A` again, nothing would have been written: "Ya lo habías anotado".
- The same, and Comida is tapped twice, quickly → one row, `B`.
- The same, and the pad is closed → no Movement. "Deshacer" is not offered for that.
- The same, but Ayer is picked before the tap on Comida → 27 December 13:45:10.
- Saved on 28 December at 23:59:58 with the day untouched, "Deshacer", and saved again on 29 December at 00:00:30 → 28 December 23:59:58. The day reads "Ayer".
- The pad came back, and all its digits are deleted → "¿Cuánto fue?". `20` → "Ya no está guardado. ¿En qué fue?" again.
- The pad came back and the system closes the app → on return, the same pad, with 13:45:10 kept.

**Undoing a delete**

- "Almuerzo" of 27 December is deleted, and "Deshacer" 5 seconds later → it is back, with the same id, in its place of 27 December. No page opens.
- Its Category had been deleted before → it comes back with "Sin categoría", as it was.

**Time and what ends it**

- "Deshacer" 9 seconds after the save → it works. At 11 seconds it is gone, and the Movement is deleted from its page.
- The app goes to the background 4 seconds after and returns 3 seconds later → 3 seconds left. It returns 8 seconds later → gone.
- A Movement is deleted, and the person goes to Deudas and to Buscar → still there. Then opens a Movement from Buscar → gone.
- A Movement is deleted, then another → only the second can be undone.
- Something else fails to be read and says so in a message with no button → both are in sight.
- With VoiceOver on, a minute later → still there. "Descartar" → gone, and nothing is undone.

**Refused**

- The database cannot write when "Deshacer" is tapped → nothing changes, "No se pudo deshacer. Prueba otra vez". Tapped again 8 seconds later, and it can → undone.
- A Movement saved in Comida, and Comida is deleted at the same moment as "Deshacer" → the Movement stays, without a pad. The message had ended with that other write, so "No se pudo deshacer".

## VoiceOver

- The message is read aloud when it appears, and it does not take the focus. It is one stop, with its text and "Deshacer".
- It has the extra action "Descartar", which ends it and changes nothing.
- The two texts of a failure are read aloud, and so is the prompt of the pad that comes back.

## Later

- Step 5: debts and Payments, with the texts and the checks of `debts.md`.
