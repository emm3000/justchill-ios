extension Ledger {
    /// What a new install holds. `docs/product/amount-pad.md`, "Seed".
    /// The migration writes its own copy of these rows, because a migration never changes and this list could.
    public static let seeded = Ledger(
        accounts: [
            Account(id: AccountID("ec1cf1d3-48e3-4237-9aa0-1dd9be3e6da3"), name: "Efectivo", type: .cash)
        ],
        categories: [
            .seeded("9d2a0c6e-9d3b-4a2e-9d71-1a3e8d5a6b02", "Comida", "food", "orange", .spend),
            .seeded("a1b2c3d4-5f6a-4e9a-b1c2-3d4e5f6a7b06", "Transporte", "car", "blue", .spend),
            .seeded("c3c1d0a2-8f12-4b9e-9a36-1c4d2f0b2f01", "Mercado", "groceries", "green", .spend),
            .seeded("f31e1909-e932-43a7-a2fc-e0557451aac5", "Salidas", "party", "pink", .spend),
            .seeded("09c7773a-a191-42b2-9417-a9b995ab6f3d", "Casa", "home", "purple", .spend),
            .seeded("10b3cefe-2596-4d83-b7d3-78d0a635c23a", "Salud", "hospital", "red", .spend),
            .seeded("a7b8c9d1-2e3f-4b4c-f5a6-b7c8d9e10c", "Servicios", "utilities", "yellow", .spend),
            .seeded("1ba72ee1-415e-4a08-bae4-a14a007a0da8", "Ropa", "clothes", "teal", .spend),
            .seeded("75cb7353-7497-4654-a4d0-f1aa9f6cf791", "Estudios", "education", "brown", .spend),
            .seeded("af82f121-30f3-4331-bb7f-c726f2a4af3c", "Regalos", "gift", "pink", .spend),
            .seeded("22055941-7de6-43f4-97ed-0d0bcb305b39", "Otros", "wallet", "gray", .spend),
            .seeded("e2f3a4b5-6c7d-4f8a-d9e1-f2a3b4c501", "Sueldo", "salary", "green", .income),
            .seeded("08aa808c-0165-4bdc-a15d-8b49a073dee0", "Ventas", "shopping", "blue", .income),
            .seeded("b9625963-dbb7-4c76-8393-e0bd15f12b3c", "Propinas", "tips", "yellow", .income),
            .seeded("ee8698c7-5c11-419d-a6bb-0242e931c6b0", "Otros", "wallet", "gray", .income),
        ],
        movements: [],
        loans: [],
        payments: [],
        monthlyLimits: []
    )

    /// Nobody has written anything of their own in it. `docs/product/copies.md`, "Untouched ledger".
    public var isUntouched: Bool {
        Set(accounts) == Set(Ledger.seeded.accounts)
            && Set(categories) == Set(Ledger.seeded.categories)
            && movements.isEmpty
            && loans.isEmpty
            && monthlyLimits.allSatisfy { $0.amount == nil }
    }
}

extension LedgerCategory {
    fileprivate static func seeded(
        _ id: String, _ name: String, _ iconID: String, _ colorID: String, _ type: CategoryType
    ) -> LedgerCategory {
        LedgerCategory(id: CategoryID(id), name: name, iconID: iconID, colorID: colorID, type: type)
    }
}
