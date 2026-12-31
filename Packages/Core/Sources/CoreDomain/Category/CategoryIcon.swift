import Foundation

/// An icon a person can choose. Its symbol is drawn by `CoreUI`. `docs/product/categories.md`, "Icons".
public struct CategoryIcon: Hashable, Sendable {
    /// What is stored.
    public let id: String
    public let name: String
    public let words: [String]

    private init(_ id: String, _ name: String, _ words: [String]) {
        self.id = id
        self.name = name
        self.words = words
    }

    /// Those whose name or words hold `text`, ignoring case and accents, so `n` also finds `ñ`.
    public static func matching(_ text: String) -> [CategoryIcon] {
        let word = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !word.isEmpty else { return all }
        return all.filter { icon in
            ([icon.name] + icon.words).contains {
                $0.range(of: word, options: [.caseInsensitive, .diacriticInsensitive]) != nil
            }
        }
    }

    /// In the order they are offered.
    public static let all = [
        CategoryIcon("food", "Restaurante", ["comida", "almuerzo", "cena", "menú", "restaurant"]),
        CategoryIcon("fast_food", "Comida rápida", ["hamburguesa", "fast food", "pollo broaster", "salchipapa"]),
        CategoryIcon("coffee", "Cafetería", ["café", "cafecito", "capuccino", "latte"]),
        CategoryIcon("bar", "Bar", ["bar", "cerveza", "trago", "alcohol"]),
        CategoryIcon("pizza", "Pizzería", ["pizza", "italiano"]),
        CategoryIcon("ice_cream", "Heladería", ["helado", "postre", "paleta"]),
        CategoryIcon("bakery", "Panadería", ["pan", "panadería", "pastelería", "keke"]),
        CategoryIcon("groceries", "Supermercado", ["supermercado", "mercado", "bodega", "víveres"]),
        CategoryIcon("water", "Agua", ["agua", "botella", "bidón"]),
        CategoryIcon("home", "Hogar", ["hogar", "casa", "departamento"]),
        CategoryIcon("rent", "Alquiler", ["alquiler", "renta", "cuarto"]),
        CategoryIcon("mortgage", "Hipoteca", ["hipoteca", "banco", "crédito hipotecario"]),
        CategoryIcon("furniture", "Muebles", ["muebles", "sillón", "mesa"]),
        CategoryIcon("repairs", "Reparaciones", ["reparaciones", "arreglos", "maestro"]),
        CategoryIcon("cleaning", "Limpieza", ["limpieza", "aseo"]),
        CategoryIcon("utilities", "Luz", ["luz", "electricidad", "recibo"]),
        CategoryIcon("water_service", "Agua potable", ["agua", "sedapal", "servicio"]),
        CategoryIcon("internet", "Internet", ["internet", "wifi", "movistar", "claro"]),
        CategoryIcon("car", "Auto", ["auto", "carro", "vehículo"]),
        CategoryIcon("taxi", "Taxi", ["taxi", "uber", "cabify", "indrive"]),
        CategoryIcon("bus", "Transporte público", ["bus", "micro", "combi", "corredor"]),
        CategoryIcon("train", "Metro", ["metro", "tren eléctrico"]),
        CategoryIcon("bike", "Bicicleta", ["bicicleta", "bici"]),
        CategoryIcon("fuel", "Gasolina", ["gasolina", "grifo", "combustible"]),
        CategoryIcon("parking", "Estacionamiento", ["estacionamiento", "cochera"]),
        CategoryIcon("flight", "Vuelo", ["vuelo", "avión", "pasaje"]),
        CategoryIcon("ship", "Barco", ["barco", "lancha"]),
        CategoryIcon("shopping", "Compras", ["compras", "tienda", "mall"]),
        CategoryIcon("clothes", "Ropa", ["ropa", "polos", "pantalón"]),
        CategoryIcon("shoes", "Calzado", ["zapatos", "zapatillas"]),
        CategoryIcon("electronics", "Electrónica", ["electrónica", "gadgets", "tecnología"]),
        CategoryIcon("phone", "Celular", ["celular", "móvil"]),
        CategoryIcon("computer", "Computadora", ["laptop", "pc", "computadora"]),
        CategoryIcon("gift", "Regalos", ["regalo", "cumpleaños"]),
        CategoryIcon("games", "Videojuegos", ["juegos", "play", "xbox"]),
        CategoryIcon("movies", "Cine", ["cine", "película"]),
        CategoryIcon("music", "Música", ["música", "spotify", "concierto"]),
        CategoryIcon("concert", "Conciertos", ["concierto", "festival"]),
        CategoryIcon("books", "Libros", ["libros", "lectura"]),
        CategoryIcon("streaming", "Streaming", ["netflix", "prime", "streaming"]),
        CategoryIcon("party", "Fiestas", ["fiesta", "reunión"]),
        CategoryIcon("hospital", "Hospital", ["hospital", "emergencia", "clínica"]),
        CategoryIcon("pharmacy", "Farmacia", ["farmacia", "medicina", "botica"]),
        CategoryIcon("fitness", "Gimnasio", ["gym", "ejercicio"]),
        CategoryIcon("mental_health", "Salud mental", ["psicólogo", "terapia"]),
        CategoryIcon("dental", "Dentista", ["dentista", "odontólogo"]),
        CategoryIcon("salary", "Sueldo", ["sueldo", "salario", "pago"]),
        CategoryIcon("freelance", "Freelance", ["freelance", "independiente"]),
        CategoryIcon("business", "Trabajo", ["trabajo", "empresa", "oficina"]),
        CategoryIcon("bonus", "Bonos", ["bono", "extra"]),
        CategoryIcon("tips", "Propinas", ["propina", "tips"]),
        CategoryIcon("taxes", "Impuestos", ["impuestos", "sunat", "tributos"]),
        CategoryIcon("credit_card", "Tarjeta de crédito", ["tarjeta", "visa", "mastercard"]),
        CategoryIcon("savings", "Ahorros", ["ahorros", "guardar"]),
        CategoryIcon("investment", "Inversiones", ["inversión", "acciones", "crypto"]),
        CategoryIcon("loan", "Préstamo", ["préstamo", "banco", "crédito"]),
        CategoryIcon("insurance", "Seguro", ["seguro", "aseguradora"]),
        CategoryIcon("wallet", "Billetera", ["billetera", "yape", "plin"]),
        CategoryIcon("family", "Familia", ["familia", "hogar"]),
        CategoryIcon("baby", "Bebé", ["bebé", "niño"]),
        CategoryIcon("pets", "Mascotas", ["mascotas", "perro", "gato"]),
        CategoryIcon("beauty", "Belleza", ["belleza", "spa", "salón"]),
        CategoryIcon("education", "Educación", ["educación", "colegio", "universidad"]),
        CategoryIcon("dating", "Citas", ["citas", "pareja", "amor"]),
        CategoryIcon("tools", "Herramientas", ["herramientas", "arreglos"]),
        CategoryIcon("subscriptions", "Suscripciones", ["suscripción", "mensual"]),
        CategoryIcon("cloud", "Nube", ["nube", "cloud", "drive"]),
        CategoryIcon("security", "Seguridad", ["seguridad", "protección"]),
        CategoryIcon("documents", "Documentos", ["documentos", "archivos"]),
        CategoryIcon("settings", "Ajustes", ["ajustes", "configuración"]),
    ]
}
