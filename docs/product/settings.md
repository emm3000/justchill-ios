# Ajustes

## What it is for

The page behind Inicio with what is changed now and then: the limit, the Categories, the Accounts, the copies, and what the app does with the data. Nothing in it is needed to note a Movement.

It opens from Inicio, with "Ajustes" beside the title of the Month, next to "Buscar". It is there in every state of Inicio, also while loading and when the Movements could not be read.

## What the person sees

The title "Ajustes", a way back, three sections, and the version at the end.

| Section | Row | Second line | Where it goes |
|---|---|---|---|
| "Tu mes" | "Límite del mes" | "S/ 1,800" or "Sin límite" | The pad of `monthly-limit.md` |
| | "Categorías" | "15 categorías" | `categories.md` |
| | "Con qué pagas" | "Yape, Efectivo y 2 más" | `accounts.md` |
| "Tus datos" | "Guardar en un archivo" | When the last full copy was saved | The sheet of `copies.md` |
| | "Traer una copia" | "Desde un archivo que guardaste" | The page of `copies.md` |
| "La app" | "Privacidad" | "Tu plata vive en tu teléfono" | The page below |

Under the last section: "Versión 1.0.0", with the version of the app as the App Store shows it, and no build number.

**The second lines of "Tu mes":**

| Row | While it is read the first time | Read | Could not be read |
|---|---|---|---|
| "Límite del mes" | None | The limit of the current Month in whole soles, or "Sin límite" | "No pudimos leer tu límite" |
| "Categorías" | None | "15 categorías", "1 categoría" or "Todavía no tienes ninguna" | "No pudimos leer tus categorías" |
| "Con qué pagas" | None | The names, or "Todavía no tienes ninguna" | "No pudimos leer con qué pagas" |

## The rules

**Each row is read alone.** One that fails says so in its second line, and the others are not touched. No message appears. (Android also shows a message when the Categories fail, and only then.)

**A later read that fails** leaves the value that was there, and nothing is said. Coming back to Ajustes reads again whatever failed.

**A row can always be tapped**, also while its second line is read or says that it could not be read: the page behind has its own "Reintentar". The one exception is "Traer una copia" while a file is being saved, as `copies.md` says.

**The limit** is the one in force in the current Month (`monthly-limit.md`), and it changes by itself when a new Month starts. A limit that was removed reads "Sin límite". Cents are cut off.

**The number of Categories** counts the live ones of both types.

**The names of the Accounts** go in the order in which they were created, joined as in `copies.md`: up to three are written whole, and with four or more go two and the rest. The "y" becomes "e" as there.

**Everything follows the ledger.** What is changed on a page behind is already right on coming back.

**Nothing is written here.** Each page behind says what it writes.

**The theme is left out.** Android offers light and dark; this app stays dark, and a light option is a later ticket (ADR 022, decision 6).

## Privacidad

A page with the title "Privacidad", a way back, five notes and one action. The notes are always there: nothing is read, so nothing can fail.

| | Title | Text |
|---|---|---|
| 1 | "Tu plata vive en tu teléfono" | "Lo que anotas se guarda aquí. Nosotros no lo recibimos." |
| 2 | "La copia de tu iPhone" (new) | "Si tienes activada la copia en iCloud, o guardas una en tu computadora, ahí va también lo que anotas. Esa copia es tuya. Nosotros no la vemos." (new) |
| 3 | "No miramos ni vendemos" | "No hay anuncios ni seguimiento. La app no se conecta a internet ni nos manda nada. Si en los ajustes de tu iPhone aceptas compartir datos con los desarrolladores, Apple puede pasarnos informes de uso y de fallas, nunca lo que anotaste." (new) |
| 4 | "Los archivos son tuyos" | "Cuando guardas una copia en un archivo, tú decides dónde queda y a quién se la das." |
| 5 | "Si cambias de teléfono" | "Guarda antes una copia en un archivo. Sin ella no podemos recuperar lo que anotaste. Al configurar el teléfono nuevo puedes traer también la copia de tu iPhone, pero a esa le puede faltar lo último." (new) |

**Why the new texts.** Android's name its own copy and the crash reports it sends. This app sends none. The three facts behind the notes have to stay true:

- The app makes no network request (`docs/PRODUCT_REQUIREMENTS.md`, Offline).
- The database goes in the phone's own copy, which is the system's default (ADR 021, Consequences).
- Apple can give the developer the reports of people who accepted to share them. So **no text the app writes for a failure has an Amount, a note or a name in it**.

If one stops being true, its note, the privacy answers and the policy change in the same release (`app-store.md`).

**"Leer la política completa"** opens the privacy policy in the browser. If nothing can open it: "No encontramos un navegador en tu teléfono." The address does not exist yet, and only the owner can publish it (`app-store.md`). Until then the button is not shown, and the app is not sent to review: the link has to be inside it.

## Worked examples

- A new install → "Sin límite", "15 categorías", "Efectivo", "No tenemos registro de uno".
- Limit of S/ 1,800 set in November and nothing since → "S/ 1,800" in December. Removed in December → "Sin límite". A limit of S/ 1,800.50 from a Restore → "S/ 1,800". Of zero → "S/ 0".
- A limit set for the first time in December, and the clock moved back to November → "Sin límite".
- Accounts Yape, Efectivo → "Yape y Efectivo". Then BCP → "Yape, Efectivo y BCP". Then Plin → "Yape, Efectivo y 2 más". Yape and Interbank → "Yape e Interbank".
- A copy with no Accounts was brought → "Todavía no tienes ninguna".
- 11 Categories of Gasto and 4 of Ingreso → "15 categorías". One is deleted → "14 categorías" on coming back.
- The Categories cannot be read → "No pudimos leer tus categorías", and the limit and the Accounts as always. The row still opens Categorías.
- "15 categorías" on screen and a later read fails → "15 categorías" stays.
- The limit is changed to S/ 2,000 on its pad → back in Ajustes, "S/ 2,000", with no message.

## VoiceOver

- "Tu mes", "Tus datos", "La app" and the title of each note are headings.
- A row is one stop: its name, its second line, and what it does: "Cambiar el límite del mes", "Ver tus categorías", "Ver con qué pagas", "Elegir qué guardar", "Buscar una copia en un archivo", "Leer cómo cuidamos tus datos".
- A note is its title and its text, in that order.

## Left out

- **"Copia en Google Drive"** and automatic copies (ADR 021, decision 3).
- **Sign-in, and deleting an old account.** This app never had any.
- **The theme**, above.
