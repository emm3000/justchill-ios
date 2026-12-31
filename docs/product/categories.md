# Categorías

## What it is for

The names under which Movements are kept, each with an icon and a colour. A new install already has fifteen (`amount-pad.md`, "Seed"), so nobody has to come here before noting. It is for adding one's own, renaming, and taking out what is not used.

Three pages: the list, the one for a new Category, and the one of a Category that exists.

## The list

- The title "Categorías", a way back, and "Nueva".
- The choice "Gastos" or "Ingresos". It opens on "Gastos", and shows one type at a time.
- One row for each live Category of that type: its icon and colour, its name, and how many Movements it has: "142 movimientos", "1 movimiento" or "Sin movimientos". A tap opens its page.
- Only in "Gastos", and only when there is any: at the end, "Sin categoría" with its count, the `wallet` icon and no colour. It cannot be tapped.

| State | What is shown |
|---|---|
| Loading | The title, "Nueva" and the choice of type. An indicator appears if the wait is noticeable, as in `home.md` |
| No Category of that type, "Gastos" | "Sin categorías de gasto", "Crea una y sabrás en qué se va tu plata." and "Crear una categoría". The row "Sin categoría", if there is one, stays above |
| No Category of that type, "Ingresos" | "Sin categorías de ingreso", "Crea una y sabrás de dónde viene tu plata." and "Crear una categoría" |
| Could not be read | "No pudimos leer tus categorías", "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla." and "Reintentar" |
| Read before, and now it fails | The rows stay. Above them: "Puede que falte lo último", "No pudimos volver a leer tus categorías." and "Reintentar". A type with no rows shows "Could not be read" instead |

"Nueva" and "Crear una categoría" open the page for a new one, of the type on screen. Coming back to the list after a failure also reads again. The type chosen stays while the page is open.

**Order**: the one with most Movements first; on a tie, by name, ignoring case and accents, and then by id, ascending. It is not the order of the pad, which looks only at the last Months. (Android leaves equal names to chance.)

**The count** is of live Movements of every Month. "Sin categoría" counts the live Spends with no Category or with a deleted one. Thousands have a comma: "1,399 movimientos".

## A new Category

"Categoría nueva", from top to bottom:

- How it will look: the icon in its colour, and the name, or "Tu categoría" while there is none.
- "Nombre", with the example "ej. Comida", or "ej. Sueldo" for an Income. The keyboard opens by itself when the page comes with no name.
- "Color": the ten, below. It starts at `blue`.
- "Dibujo": the icons, below. It starts at `food`.
- The main action.

The type is that of the place it was opened from. It is not shown as a choice, and it never changes, not even later.

| Opened from | The name comes | Main action | After it is created |
|---|---|---|---|
| Categorías | Empty | "Crear «Mascotas»" | Back to the list, and "Categoría «Mascotas» creada" |
| The pad, with an Amount | From the search | "Crear y guardar S/ 18.00" | Back to the pad, and it acts as a tap on the new Category: the Movement is saved |
| The pad, with no Amount | From the search | "Crear «Mascotas»" | The same tap, so nothing is saved and the pad asks "¿Cuánto fue?" in attention |
| The page of a Movement | From the search | "Crear «Mascotas»" | Back to that page, with it picked and not saved |

Going back without creating returns to the pad or to the page of the Movement, and not to "Más" or to the choice.

- With no name, the action reads "Escribe un nombre" and is disabled.
- **The name that comes from the search** is the word typed, without spaces at its ends and with its first letter as a capital, when it can be created. If the word is empty, is taken in that type or is reserved, the search shows "Nueva" and the page opens with no name.
- What fails in the pad after creating leaves the Category there: `amount-pad.md`, "New Category". On that second try it is one more Category in the list, and is not created again.

## The page of a Category

It is the same page with what is stored:

- The title is its name, and so is the example of "Nombre".
- The icon it has goes first among the icons.
- "Guardar cambios", enabled only with a change, or "Escribe un nombre", disabled, with the name empty. It goes back to the list and says "Cambios guardados", with no "Deshacer".
- "Borrar categoría", marked as destructive.

| State | What is shown |
|---|---|
| Loading | The title "Categoría". An indicator as in the list |
| Could not be read | "Categoría", "No pudimos leer esta categoría", "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla." and "Reintentar" |
| It is no longer there | "Categoría", "Esta categoría ya no está", "La borraste, o trajiste una copia que no la tenía." and "Ver mis categorías", which goes back. What was changed on the page is lost |
| A later read fails | The page stays, and nothing is said. The question before deleting says that the Movements could not be counted |

**If it changes elsewhere while the page is open**, what was not touched takes the new value and what was touched stays.

## The rules of both pages

**What is a change.** On a new one: a name other than the one it came with, or another icon or colour. A name of only spaces is no name, so on one that came empty it is no change. On an existing one: another name, leaving out the spaces at the ends, another icon or another colour. Putting it back by hand is no change.

**Going back**, by any means, a swipe included: with no change it leaves at once. With changes it asks "¿Salir sin guardar?":

| Page | Text |
|---|---|
| New | "La categoría no se crea y se pierde lo que elegiste." |
| Existing | "Se pierde lo que cambiaste en «Comida»." The name is the stored one |

with "Salir sin guardar" and "Seguir editando".

**While it saves or deletes**, nothing on the page can be changed, and going back does nothing. The first tap wins.

**The refusals:**

| When | Text | Where |
|---|---|---|
| The name is only spaces | "Escribe un nombre" | On the main action, which is disabled |
| Another live Category of the same type has that name | "Ya tienes una categoría con ese nombre" | Under the name |
| The name is "Sin categoría" | "«Sin categoría» es para lo que no tiene una. Prueba con otro nombre" | Under the name |
| Any other failure | "No se guardó. Prueba otra vez" | Over the main action |

They are in the failure tone and read aloud. When it is about the name, the page goes up to it. They leave with the next change of name, icon or colour, or with the next try. Searching for an icon does not take them away. What was chosen stays.

**The name.** Spaces at the ends are removed on saving, and the rest is kept as typed: the keyboard does not correct it, here or in "Buscar o crear". There is no limit to its length, as in Android. (An Account has one.)

**Two of the same type cannot share a name**, ignoring case and accents but not ñ. The other type does not matter: "Otros" is in both. "Sin categoría" is compared in the same way, so "sin categoria" is refused too, in both types. A deleted one does not count.

**Keeping its own name is always allowed**, also with other capitals or accents. So one that a copy brought repeated, or called "Sin categoría", can still change its icon and its colour.

**A new Category on the pad.** It is the last one created, so it goes after the others. Saving in it gives it the last place, as `amount-pad.md` says.

**If the system closes the app**, what was typed and not saved is lost (ADR 012). The pad under it comes back.

## Deleting

"Borrar categoría" asks "¿Borrar «Comida»?", with the stored name. What was changed on the page does not matter and is not asked apart. The text says what is lost:

| Movements in it | Text |
|---|---|
| None | "Ningún movimiento la usa. No se puede deshacer." |
| One | "1 movimiento se queda sin categoría. Su monto no cambia. No se puede deshacer." |
| More | "142 movimientos se quedan sin categoría. Sus montos no cambian. No se puede deshacer." |
| They could not be counted | "No pudimos contar sus movimientos. Los que tenga se quedan sin categoría y sus montos no cambian. No se puede deshacer." |

- "Borrar categoría" deletes, goes back to the list and says "Categoría «Comida» borrada". "Cancelar" changes nothing, and what was changed on the page is still there.
- While it deletes, the question cannot be closed. If it fails it stays open, with "No se borró. Prueba otra vez" over its buttons, in the failure tone and read aloud.
- The count follows the ledger while the question is open.
- **Any Category can be deleted**, seeded ones and the last one too. With none left, the pad has "Más", with "Nueva" and "Guardar sin categoría".

**What happens to its Movements.** They stay, with their Amount, type, day, Account and note, and read "Sin categoría" everywhere. Their rows are not written: they keep the link, which nobody sees (`edit-movement.md`, "A deleted Category"). In a copy they travel with no Category (`copy-file.md`). A new Category with the same name is another one, and does not take them back.

## What is stored

A Category is a row of `categories`. Each action is one database transaction; if any part fails, nothing changes:

| Action | Inside the transaction |
|---|---|
| Create | Read the live names of that type; with the name taken or reserved, refuse. Write a new row with a new random id, the name without spaces at its ends, `icon`, `color`, `categoryType`, `isDefault` `0`, and the same time in `createdAt` and `updatedAt` |
| Change | Read the live row; with none, it is no longer there. Unless the new name is its own, check it as above. Write `name`, `icon`, `color` and `updatedAt`. Never `categoryType` (ADR 008) |
| Delete | Read the live row; with none, it is no longer there. Write `deletedAt` and `updatedAt`, with the same time |

A change writes only the values that were touched, over what is stored at that moment. (Android writes the three, and checks the name in a separate step before.)

**From the pad there are two transactions**: the Category, and then the Movement. That is why the first can stay when the second fails.

## Colours

`color` holds one of these names. They are shown in this order, each with the system colour of the same name:

| Id | Name |
|---|---|
| `red` | "Rojo" |
| `orange` | "Naranja" |
| `yellow` | "Amarillo" |
| `green` | "Verde" |
| `teal` | "Turquesa" |
| `blue` | "Azul" |
| `purple` | "Morado" |
| `pink` | "Rosado" |
| `brown` | "Marrón" |
| `gray` | "Gris" |

A name that is not here is shown as `gray`, as in Android.

## Icons

`icon` holds one of these ids. They are shown in this order. The name is what VoiceOver says, and the words are what the search looks at, with the name.

| Id | Name | Words | Symbol |
|---|---|---|---|
| `food` | "Restaurante" | comida, almuerzo, cena, menú, restaurant | `fork.knife` |
| `fast_food` | "Comida rápida" | hamburguesa, fast food, pollo broaster, salchipapa | `takeoutbag.and.cup.and.straw.fill` |
| `coffee` | "Cafetería" | café, cafecito, capuccino, latte | `cup.and.saucer.fill` |
| `bar` | "Bar" | bar, cerveza, trago, alcohol | `wineglass.fill` |
| `pizza` | "Pizzería" | pizza, italiano | `oven.fill` |
| `ice_cream` | "Heladería" | helado, postre, paleta | `snowflake` |
| `bakery` | "Panadería" | pan, panadería, pastelería, keke | `birthday.cake.fill` |
| `groceries` | "Supermercado" | supermercado, mercado, bodega, víveres | `cart.fill` |
| `water` | "Agua" | agua, botella, bidón | `waterbottle.fill` |
| `home` | "Hogar" | hogar, casa, departamento | `house.fill` |
| `rent` | "Alquiler" | alquiler, renta, cuarto | `key.fill` |
| `mortgage` | "Hipoteca" | hipoteca, banco, crédito hipotecario | `building.columns.fill` |
| `furniture` | "Muebles" | muebles, sillón, mesa | `sofa.fill` |
| `repairs` | "Reparaciones" | reparaciones, arreglos, maestro | `wrench.adjustable.fill` |
| `cleaning` | "Limpieza" | limpieza, aseo | `bubbles.and.sparkles.fill` |
| `utilities` | "Luz" | luz, electricidad, recibo | `bolt.fill` |
| `water_service` | "Agua potable" | agua, sedapal, servicio | `spigot.fill` |
| `internet` | "Internet" | internet, wifi, movistar, claro | `wifi` |
| `car` | "Auto" | auto, carro, vehículo | `car.fill` |
| `taxi` | "Taxi" | taxi, uber, cabify, indrive | `car.side.fill` |
| `bus` | "Transporte público" | bus, micro, combi, corredor | `bus.fill` |
| `train` | "Metro" | metro, tren eléctrico | `tram.fill` |
| `bike` | "Bicicleta" | bicicleta, bici | `bicycle` |
| `fuel` | "Gasolina" | gasolina, grifo, combustible | `fuelpump.fill` |
| `parking` | "Estacionamiento" | estacionamiento, cochera | `parkingsign.circle.fill` |
| `flight` | "Vuelo" | vuelo, avión, pasaje | `airplane` |
| `ship` | "Barco" | barco, lancha | `ferry.fill` |
| `shopping` | "Compras" | compras, tienda, mall | `bag.fill` |
| `clothes` | "Ropa" | ropa, polos, pantalón | `tshirt.fill` |
| `shoes` | "Calzado" | zapatos, zapatillas | `shoe.fill` |
| `electronics` | "Electrónica" | electrónica, gadgets, tecnología | `headphones` |
| `phone` | "Celular" | celular, móvil | `smartphone` |
| `computer` | "Computadora" | laptop, pc, computadora | `desktopcomputer` |
| `gift` | "Regalos" | regalo, cumpleaños | `gift.fill` |
| `games` | "Videojuegos" | juegos, play, xbox | `gamecontroller.fill` |
| `movies` | "Cine" | cine, película | `movieclapper.fill` |
| `music` | "Música" | música, spotify, concierto | `music.note` |
| `concert` | "Conciertos" | concierto, festival | `music.microphone` |
| `books` | "Libros" | libros, lectura | `book.fill` |
| `streaming` | "Streaming" | netflix, prime, streaming | `play.tv.fill` |
| `party` | "Fiestas" | fiesta, reunión | `party.popper.fill` |
| `hospital` | "Hospital" | hospital, emergencia, clínica | `cross.case.fill` |
| `pharmacy` | "Farmacia" | farmacia, medicina, botica | `pills.fill` |
| `fitness` | "Gimnasio" | gym, ejercicio | `dumbbell.fill` |
| `mental_health` | "Salud mental" | psicólogo, terapia | `brain.fill` |
| `dental` | "Dentista" | dentista, odontólogo | `mouth.fill` |
| `salary` | "Sueldo" | sueldo, salario, pago | `banknote.fill` |
| `freelance` | "Freelance" | freelance, independiente | `laptopcomputer` |
| `business` | "Trabajo" | trabajo, empresa, oficina | `briefcase.fill` |
| `bonus` | "Bonos" | bono, extra | `star.fill` |
| `tips` | "Propinas" | propina, tips | `hand.thumbsup.fill` |
| `taxes` | "Impuestos" | impuestos, sunat, tributos | `receipt.fill` |
| `credit_card` | "Tarjeta de crédito" | tarjeta, visa, mastercard | `creditcard.fill` |
| `savings` | "Ahorros" | ahorros, guardar | `tray.and.arrow.down.fill` |
| `investment` | "Inversiones" | inversión, acciones, crypto | `chart.line.uptrend.xyaxis` |
| `loan` | "Préstamo" | préstamo, banco, crédito | `arrow.left.arrow.right` |
| `insurance` | "Seguro" | seguro, aseguradora | `umbrella.fill` |
| `wallet` | "Billetera" | billetera, yape, plin | `wallet.bifold.fill` |
| `family` | "Familia" | familia, hogar | `figure.2.and.child.holdinghands` |
| `baby` | "Bebé" | bebé, niño | `stroller.fill` |
| `pets` | "Mascotas" | mascotas, perro, gato | `pawprint.fill` |
| `beauty` | "Belleza" | belleza, spa, salón | `comb.fill` |
| `education` | "Educación" | educación, colegio, universidad | `graduationcap.fill` |
| `dating` | "Citas" | citas, pareja, amor | `heart.fill` |
| `tools` | "Herramientas" | herramientas, arreglos | `hammer.fill` |
| `subscriptions` | "Suscripciones" | suscripción, mensual | `repeat` |
| `cloud` | "Nube" | nube, cloud, drive | `cloud.fill` |
| `security` | "Seguridad" | seguridad, protección | `shield.fill` |
| `documents` | "Documentos" | documentos, archivos | `document.fill` |
| `settings` | "Ajustes" | ajustes, configuración | `gearshape.fill` |
| Any other | "Otro dibujo" (new) | | `tag.fill` |

**An id that nobody knows** comes from a copy made by a newer app. It shows `tag.fill`, which cannot be chosen, and keeps the colour of its Category: an unknown icon does not take the colour away, nor the reverse. The id stays as it is stored, and travels in the next copy, until the person picks another icon. On its page no icon is marked as the chosen one, and `tag.fill` is seen only in how the Category looks. (Different from Android on purpose: there it shows the fork and knife of `food`, which says something that is not true.)

**How the symbols were checked.** On 31 December 2026, on a Mac with macOS 27.3.1, against the list of symbols that the system carries, which names the iOS version each one arrived in. The 71 of this table and the five of `accounts.md` are there and can be drawn. The newest, `receipt.fill`, arrived in iOS 18.2, and the app asks for iOS 27. None is among those that Apple keeps for its own products; `iphone` is, so `phone` uses `smartphone`. The 14 of the seed keep the one they had. No simulator was used.

**The search.** Beside the title "Dibujo", "Buscar un dibujo" opens a field with that name and the example "ej. perro", with the keyboard open.

- It looks inside the name and the words, ignoring case and accents, and `n` also finds `ñ`. Spaces at the ends do not count. (Android looks only at the words, so there `restaurante` finds nothing.)
- With nothing typed, every icon is there.
- With nothing found: "No hay dibujos para «dinosaurio». Prueba con otra palabra."
- "Cerrar la búsqueda" forgets the word and brings every icon back. What was picked stays picked.

## Worked examples

**The list**

- Comida 142, Transporte 80, Ropa and Éxitos with none → Comida, Transporte, Éxitos, Ropa.
- Two Spends with no Category and one whose Category was deleted → "Sin categoría", "3 movimientos", at the end of "Gastos". Incomes with no Category → nothing in "Ingresos".
- Every Category of Income deleted → "Sin categorías de ingreso" and "Crear una categoría".

**A new one**

- From "Gastos", "Mascotas", colour Turquesa, icon Mascotas → "Crear «Mascotas»", and then "Categoría «Mascotas» creada". It is a Spend, last in the list with "Sin movimientos" among those with none, by name.
- Pad with S/ 18.00, "Más", `mascotas`, "Crear «Mascotas»", "Crear y guardar S/ 18.00" → Inicio, with "Guardaste S/ 18.00 en Mascotas". "Deshacer" → the pad comes back, and Mascotas exists.
- The same, and the Movement cannot be saved → the pad with "No se guardó. Toca la categoría otra vez", and Mascotas can be tapped.
- Pad with nothing typed, `mascotas` created → Mascotas exists, nothing is saved, "¿Cuánto fue?".
- `comida` searched on a Spend → "Nueva", not "Crear «Comida»". On an Income → "Crear «Comida»".
- `sin categoria` searched → "Nueva".
- Opened with "Mascotas" from the search and nothing touched, going back → leaves at once. Colour to Rojo, going back → "¿Salir sin guardar?".
- Page of a Movement that is an Income, "Crear «Mesada»" → an Income called Mesada, picked. "Guardar cambios" is still to be tapped.

**Changing**

- Comida to "Almuerzos" → "Cambios guardados". Its Movements read "Almuerzos" in Inicio, Buscar and Resumen, in closed Months too.
- Comida to "transporte" → "Ya tienes una categoría con ese nombre". To "sueldo" → saved, because Sueldo is an Income. To "COMIDA" → saved.
- "Año" is stored, and Ropa changes to "Ano" → saved. To "AÑO" → refused.
- The name to `comida ` → no change.
- Two called "Viajes", from a copy: one changes only its colour → saved.
- The name is changed on the page, and a copy that does not have it lands → "Esta categoría ya no está".
- Icon `spaceship`, from a copy, in `teal` → `tag.fill` in turquoise. Its name is changed → `spaceship` is still stored.

**Icons**

- `perro` → Mascotas. `agua` → Agua and Agua potable. `restaurante` → Restaurante. `nino` → Bebé.

**Deleting**

- Comida with 142 → "142 movimientos se quedan sin categoría. Sus montos no cambian. No se puede deshacer." After it, December has the same figures, and Resumen has them under "Sin categoría".
- Ropa with none → "Ningún movimiento la usa. No se puede deshacer."
- Comida is deleted and created again → the new one has "Sin movimientos".

## VoiceOver

- A row is one stop, "Comida, 142 movimientos", and its action is "Editar". "Sin categoría" has no action.
- "Nueva" says "Nueva categoría". The titles "Color" and "Dibujo" are headings.
- A colour and an icon say their name and whether they are the chosen one: "Turquesa", "Mascotas".
- How it will look is not read: the fields under it already say it.
- When the search finds nothing, its text is read aloud.
