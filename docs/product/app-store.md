# The App Store

What the store says about the app, ready to paste, and what the owner has to decide or do. The texts are in Spanish, as tú. They describe the whole app, with the eight steps of ADR 021 done: they are not published before what they name exists.

Every figure about Apple's rules is from its pages, read on 31 December 2026 and listed at the end.

## The texts

**Name**, up to 30 characters. It has 27.

```
JustChill: anota tus gastos
```

**Subtitle**, up to 30 characters. It has 28.

```
Tu mes en soles y tus deudas
```

**Promotional text**, up to 170 characters. It can change without a new version.

```
Escribe cuánto fue, toca en qué, y listo. Mira cómo va tu mes, en soles, sin crear una cuenta y sin internet.
```

**Keywords**, up to 100 bytes, where an accent counts as two. Commas and no spaces between them. They leave out the words already in the name and the subtitle, and the names of banks, wallets and other apps, which Apple does not accept.

```
plata,dinero,ingresos,registro,personal,control,límite,categorías,efectivo,repartir,cuentas,diario
```

**Description**, up to 4,000 characters, with no formatting.

```
Anota lo que gastas y relájate.

JustChill sirve para anotar tus gastos e ingresos en soles y saber cómo va tu mes. Escribes cuánto fue, tocas en qué, y listo.

Anotar es rápido
• Escribe el monto y toca la categoría: con ese toque queda guardado.
• Empiezas con «Efectivo» y quince categorías ya puestas, así que no hay nada que configurar. Después agregas las tuyas.
• ¿Te equivocaste al anotar? Toca Deshacer y corrige.

Mira cómo va tu mes
• Inicio te dice cuánto llevas gastado y lo compara con el mes anterior.
• Si quieres, ponle un límite al mes: verás cuánto te queda y cuánto es por día. No bloquea nada ni te manda avisos.
• Resumen te muestra en qué se fue tu plata, con qué pagaste y cuánto gastaste en los últimos meses.
• Busca un movimiento por texto, por categoría o por monto.

Cuentas claras con tu gente
• Anota quién te debe y a quién le debes. Las deudas van aparte: no se suman a tus gastos.
• Anota los pagos, completos o por partes.
• ¿Pagaste por todos? Reparte ese gasto: queda tu parte y lo que te debe cada uno.
• Arma un mensaje para pedir tu plata. Nada sale hasta que tú lo envías.

Tus datos se quedan contigo
• No tienes que crear una cuenta y funciona sin internet.
• Lo que anotas se guarda en tu teléfono. La app no se conecta a internet ni nos manda nada.
• Si tienes activada la copia de tu iPhone, en iCloud o en tu computadora, ahí va también lo que anotas. Esa copia es tuya.
• Guarda una copia en un archivo cuando quieras y tráela de vuelta, también en otro teléfono.
• Saca todos tus movimientos en una tabla CSV, para abrirla en una hoja de cálculo.
• Antes de cambiar de teléfono o borrar la app, guarda ese archivo: nosotros no podemos recuperar lo que anotaste.

Lo que no hace
• No se conecta a tu banco ni ve tus saldos.
• No tiene anuncios ni versión de pago.
• No te manda notificaciones.
• No maneja otras monedas: solo soles.
```

**What's new** is written for each release and is not kept here. The first version does not have it.

**What the texts never say**: another phone system, by name (guideline 2.3.10, which covers the texts, the pictures and the app itself, so no text on screen names one either); a price, or the name of another brand, in the name, the subtitle, the keywords or a picture (2.3.7); anything the app does not do yet; "presupuesto", because one limit that informs is not a budget (W-05).

## Counting

This prints characters and bytes of the five texts, in the order above:

```bash
python3 -c 'import re; t = open("docs/product/app-store.md", encoding="utf-8").read(); print([(len(b), len(b.encode())) for b in re.findall(r"^```\n(.*?)\n```$", t, re.S | re.M)][:5])'
```

## Privacy

**Does the app collect data?** The answer is "No, we do not collect data from this app". There are no more questions after it.

It is true because Apple calls collecting to send data off the phone, and says that what is processed only on the device is not collected. This app has no server, no analytics, no crash service and no network request (W-02, `docs/PRODUCT_REQUIREMENTS.md`). The files leave only when the person saves or shares them, and the copy of the iPhone is between the person and Apple.

**Tracking**: none. The app never asks for permission to track (W-10).

**The policy** is required, as a link in the store and inside the app (guideline 5.1.1). Its page has to exist first. What it must say, in Spanish:

- What the person writes stays on the phone, and the developer does not receive it.
- The app does not use the internet, and has no ads, no analytics and no third-party code that collects.
- The copy of the iPhone, in iCloud or on a computer, can include it. The person turns it on or off in the settings of the iPhone.
- The files and the messages go where the person sends them.
- To delete everything, delete the app. The copies and files saved apart are deleted by the person.
- Apple can give the developer reports of use and of failures from people who accepted to share them.
- Who is responsible, a contact address, and the date.

The policy of the Android app does not serve: it speaks of another system and of services that this app does not have.

**It agrees with the app.** These answers, the policy and the page "Privacidad" (`settings.md`) describe one app. If one changes, all change in the same release (`docs/release.md`).

## Other answers

| Question | Answer |
|---|---|
| Main language | Spanish (Mexico), which is the one Peru sees |
| Category | Finance |
| Price | Free, with nothing to buy inside |
| Age | "No" or "None" to everything the questionnaire asks: no violence, chance, web, messages between people, or content of others. 4+ is expected; App Store Connect gives the result |
| Sign-in for the review | Not needed |
| Encryption | The app has none of its own and does not use the network. `ITSAppUsesNonExemptEncryption` is `false` in the app's information, so that it is not asked with each version |
| Devices | iPhone, with iOS 27 or later |

**Notes for the review**, in English:

```
JustChill is a manual expense tracker in Spanish, for people in Peru. No account or sign-in is needed. The app makes no network requests: everything is stored on the device. "Deudas" is a personal notebook of informal debts between friends. The app does not lend, move or manage money, and does not connect to any bank. To try it: tap "Anotar mi primer gasto", type an amount and tap a category.
```

**What the app itself carries:**

- The key of the encryption answer, in `project.yml`.
- A privacy manifest (`App/PrivacyInfo.xcprivacy`) that says no tracking and no collected data. The note of the first open lives in the settings of the app (`UserDefaults`), which Apple asks to declare with a reason; `CA92.1` is the one for data that only the app itself reads. GRDB brings its own manifest, which declares nothing, so the app declares only its own use. The privacy report of the archive confirms it.

## Pictures

From 1 to 10, in JPEG or PNG with no transparency. Only one size is made: 1320 × 2868 upright, for the iPhone with the large screen. App Store Connect confirms that no other is missing.

| # | Page | What is on it | Words over it |
|---|---|---|---|
| 1 | Inicio | The current Month past its middle, with a limit and money left, and two days of Movements | "Mira cuánto te queda" |
| 2 | Anotar | A Spend with S/ 18.00 typed and the Categories in sight | "Escribe cuánto y toca en qué" |
| 3 | Inicio | Just after saving it, with "Guardaste S/ 18.00 en Comida" and "Deshacer" | "¿Te equivocaste? Deshacer" |
| 4 | Resumen | The current Month, with five or more Categories | "Entiende en qué se va" |
| 5 | Deudas | Two people who owe and one who is owed | "Quién te debe y a quién le debes" |
| 6 | Repartir | A dinner of S/ 120.00 among three, in equal parts | "¿Pagaste por todos? Reparte" |

- Everything in them is invented and typed in the app. The people are "Ana", "Luis" and "Rosa". Never the owner's phone, their data, or a real person.
- What it was paid with is "Efectivo", "Billetera" or "Tarjeta". No bank and no wallet is named.
- The whole screen, never cut or drawn again. The usual text size, and no notifications in the bar.
- No price, no ranking, no "nuevo" and no call to install. The figures agree from one to the next: 1, 3 and 4 are the same Month.

## What only the owner can decide or do

**Decide:**

- [ ] The name and the subtitle. Whether the name is free is known only when it is reserved in App Store Connect.
- [ ] The countries. Suggested: Peru first, as on Android.
- [ ] The address of the policy and of the support page, which is required too, and the contact address that will be public.
- [ ] The name shown as the seller, and the one of the copyright.
- [ ] Whether to publish as a person or as a company. **There is a risk here**: guideline 3.2.1 (viii) wants apps of money management sent by the financial institution that does it, and 5.1.1 (ix) wants those of regulated fields, such as financial services, sent by a legal entity and not by a person. This app only keeps notes and moves no money, and the notes for the review say so, but a reviewer can still ask.
- [ ] The first version number that is published.

**Do:**

- [ ] Be in the Apple Developer Program, and accept its agreements.
- [ ] Create the app in App Store Connect with `com.emm.justchill`.
- [ ] Publish the policy and the support page **before the review**. Guideline 5.1.1 (i) wants the link to the policy in the store and inside the app, so the build that is sent already shows "Leer la política completa" (`settings.md`) and it opens.
- [ ] Answer privacy, age and encryption, as above, and whatever the store asks by country about who sells.
- [ ] Take the pictures, and give the final icon.
- [ ] Read the texts once against the build that is sent.

## Where the rules come from

- Lengths of name, subtitle, texts and keywords: App Store Connect Help, "App information" and "Platform version information"; keywords with commas and no spaces, "Creating Your Product Page".
- "Collect", and the answer: "App privacy details on the App Store" and App Store Connect Help, "Manage app privacy".
- Names, prices and other systems in the texts, and the policy: App Review Guidelines 2.3.7, 2.3.10 and 5.1.1 (i). Who can send the app: 3.2.1 (viii) and 5.1.1 (ix).
- Sizes of the pictures: App Store Connect Help, "Screenshot specifications".
- Encryption and reasons: Apple's documentation of `ITSAppUsesNonExemptEncryption` and of the reasons for `UserDefaults`.

**Not verified:** that the answers give 4+, whether 1320 × 2868 alone is enough, and whether the name is free. Only App Store Connect tells.
