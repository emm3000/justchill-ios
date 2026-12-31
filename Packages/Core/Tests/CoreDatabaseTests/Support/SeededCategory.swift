import GRDB

/// A row of the Seed table in `docs/product/amount-pad.md`.
struct SeededCategory: Equatable {
    let name: String
    let type: String
    let icon: String
    let color: String
    let id: String

    static let inCreationOrder = [
        SeededCategory("Comida", "Spend", "food", "orange", "9d2a0c6e-9d3b-4a2e-9d71-1a3e8d5a6b02"),
        SeededCategory("Transporte", "Spend", "car", "blue", "a1b2c3d4-5f6a-4e9a-b1c2-3d4e5f6a7b06"),
        SeededCategory("Mercado", "Spend", "groceries", "green", "c3c1d0a2-8f12-4b9e-9a36-1c4d2f0b2f01"),
        SeededCategory("Salidas", "Spend", "party", "pink", "f31e1909-e932-43a7-a2fc-e0557451aac5"),
        SeededCategory("Casa", "Spend", "home", "purple", "09c7773a-a191-42b2-9417-a9b995ab6f3d"),
        SeededCategory("Salud", "Spend", "hospital", "red", "10b3cefe-2596-4d83-b7d3-78d0a635c23a"),
        SeededCategory("Servicios", "Spend", "utilities", "yellow", "a7b8c9d1-2e3f-4b4c-f5a6-b7c8d9e10c"),
        SeededCategory("Ropa", "Spend", "clothes", "teal", "1ba72ee1-415e-4a08-bae4-a14a007a0da8"),
        SeededCategory("Estudios", "Spend", "education", "brown", "75cb7353-7497-4654-a4d0-f1aa9f6cf791"),
        SeededCategory("Regalos", "Spend", "gift", "pink", "af82f121-30f3-4331-bb7f-c726f2a4af3c"),
        SeededCategory("Otros", "Spend", "wallet", "gray", "22055941-7de6-43f4-97ed-0d0bcb305b39"),
        SeededCategory("Sueldo", "Income", "salary", "green", "e2f3a4b5-6c7d-4f8a-d9e1-f2a3b4c501"),
        SeededCategory("Ventas", "Income", "shopping", "blue", "08aa808c-0165-4bdc-a15d-8b49a073dee0"),
        SeededCategory("Propinas", "Income", "tips", "yellow", "b9625963-dbb7-4c76-8393-e0bd15f12b3c"),
        SeededCategory("Otros", "Income", "wallet", "gray", "ee8698c7-5c11-419d-a6bb-0242e931c6b0"),
    ]

    private init(_ name: String, _ type: String, _ icon: String, _ color: String, _ id: String) {
        self.name = name
        self.type = type
        self.icon = icon
        self.color = color
        self.id = id
    }

    static func stored(in db: Database) throws -> [SeededCategory] {
        try Row.fetchAll(
            db,
            sql: """
                SELECT name, categoryType, icon, color, categoryId FROM categories
                WHERE isDefault = 1 AND deletedAt IS NULL ORDER BY createdAt
                """
        )
        .map { row in SeededCategory(row["name"], row["categoryType"], row["icon"], row["color"], row["categoryId"]) }
    }
}
